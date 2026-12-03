import { Injectable, Logger, OnApplicationBootstrap } from '@nestjs/common';
import { InjectDataSource } from '@nestjs/typeorm';
import { DataSource } from 'typeorm';

/**
 * Проверка соответствия схемы коду при старте.
 *
 * Миграции применяет Flyway, а не само приложение.
 *
 * Код и схема выкатываются разными шагами, и порядок иногда нарушается:
 * контейнер с новым кодом поднимается на старой базе. Приложение при этом
 * стартует и отвечает 200, а падать начинает на конкретных запросах —
 * «нет колонки organization_id» в середине рабочего дня, уже с частично
 * записанными данными. Лучше не стартовать вовсе: оркестратор увидит
 * упавший контейнер и не переключит на него трафик.
 *
 * Проверку можно отключить (SCHEMA_CHECK=false) — например, чтобы
 * подняться и выполнить миграции руками после неудачного обновления.
 */
@Injectable()
export class SchemaVersionService implements OnApplicationBootstrap {
  private readonly logger = new Logger(SchemaVersionService.name);

  constructor(@InjectDataSource() private readonly dataSource: DataSource) {}

  async onApplicationBootstrap(): Promise<void> {
    if (process.env.SCHEMA_CHECK === 'false') {
      this.logger.warn('Проверка версии схемы отключена (SCHEMA_CHECK=false)');
      return;
    }

    // Таблицы нет, если Flyway ещё не запускался: запрос падает, история пуста
    const history: { version: string; success: boolean }[] =
      await this.dataSource
        .query(
          `SELECT version, success FROM flyway_schema_history
            WHERE version IS NOT NULL ORDER BY installed_rank DESC`,
        )
        .catch(() => []);
    if (history.length === 0 || history.some((row) => !row.success)) {
      throw new Error(
        'Схема базы данных не готова: Flyway не применял миграции или одна ' +
          'из них завершилась с ошибкой. Выполните «docker compose run --rm ' +
          'flyway» (при docker compose up он запускается сам) или временно ' +
          'снимите проверку переменной SCHEMA_CHECK=false.',
      );
    }

    this.logger.log(`Схема актуальна, версия Flyway: ${history[0].version}`);
  }
}
