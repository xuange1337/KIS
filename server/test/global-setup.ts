import 'reflect-metadata';
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { DataSource } from 'typeorm';
import type { PostgresConnectionOptions } from 'typeorm/driver/postgres/PostgresConnectionOptions';
import { buildDataSourceOptions } from '../src/database/data-source';
import { seed } from '../src/database/seeds/seed';

/**
 * Подготовка изолированной базы для e2e-тестов.
 *
 * Тесты создают, изменяют и удаляют записи, поэтому работать в одной базе
 * с приложением нельзя: незавершённый прогон оставлял бы мусор, который
 * искажает отчёты и скриншоты. База пересоздаётся перед каждым прогоном,
 * что заодно делает тесты независимыми от порядка выполнения.
 */
// V2 раньше V10: сравниваем номера версий, а не строки
const byVersion = (a: string, b: string): number =>
  parseInt(a.slice(1), 10) - parseInt(b.slice(1), 10);

export default async function globalSetup(): Promise<void> {
  // Конфигурация заведомо postgres-овая; уточнение типа нужно, чтобы
  // спред не упирался в объединение вариантов всех драйверов TypeORM
  const options = buildDataSourceOptions() as PostgresConnectionOptions;
  const testDatabase = String(options.database);

  if (!testDatabase.endsWith('_test')) {
    throw new Error(
      `Тесты должны работать с базой, имя которой оканчивается на _test, ` +
        `а получено «${testDatabase}». Запустите: POSTGRES_DB=crm_test npm run test:e2e`,
    );
  }

  // Подключение к служебной базе: удалить и создать целевую можно
  // только не будучи к ней подключённым
  const admin = new DataSource({ ...options, database: 'postgres' });
  await admin.initialize();
  try {
    await admin.query(
      `SELECT pg_terminate_backend(pid) FROM pg_stat_activity
       WHERE datname = $1 AND pid <> pg_backend_pid()`,
      [testDatabase],
    );
    await admin.query(`DROP DATABASE IF EXISTS "${testDatabase}"`);
    await admin.query(`CREATE DATABASE "${testDatabase}"`);
  } finally {
    await admin.destroy();
  }

  const target = new DataSource({ ...options, migrationsRun: false });
  await target.initialize();
  try {
    // Те же файлы, что применяет Flyway в production
    const dir = join(__dirname, '../../db/migration');
    // Минимальная копия таблицы Flyway: по ней схему читают проверка при
    // старте, диагностика и скрипты копирования
    await target.query(
      `CREATE TABLE flyway_schema_history (
         installed_rank int PRIMARY KEY, version varchar(50), script varchar(1000),
         success boolean NOT NULL)`,
    );
    for (const file of readdirSync(dir).sort(byVersion)) {
      await target.query(readFileSync(join(dir, file), 'utf8'));
      await target.query(
        `INSERT INTO flyway_schema_history
           SELECT count(*) + 1, $1, $2, true FROM flyway_schema_history`,
        [file.slice(1).split('__')[0], file],
      );
    }
    await seed(target, true);
  } finally {
    await target.destroy();
  }
}
