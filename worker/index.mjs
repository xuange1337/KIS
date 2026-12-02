import pg from 'pg';

/**
 * Второе приложение: получатель событий CRM.
 *
 * API отправляет NOTIFY при смене стадии сделки, а worker слушает канал
 * и записывает каждое событие в integration_events. Уведомление уходит
 * только после коммита транзакции API, поэтому откатившаяся смена стадии
 * событие не создаёт.
 */
const CHANNEL = 'deal_stage_changed';

const log = (message) =>
  process.stdout.write(`${new Date().toISOString()} ${message}\n`);

const client = new pg.Client({
  host: process.env.POSTGRES_HOST ?? 'localhost',
  port: Number(process.env.POSTGRES_PORT ?? 5432),
  database: process.env.POSTGRES_DB ?? 'crm',
  user: process.env.POSTGRES_USER ?? 'crm',
  password: process.env.POSTGRES_PASSWORD,
});

client.on('notification', async ({ channel, payload }) => {
  try {
    await client.query(
      'INSERT INTO integration_events (channel, payload) VALUES ($1, $2::jsonb)',
      [channel, payload],
    );
    log(`событие ${channel}: ${payload}`);
  } catch (error) {
    log(`не удалось записать событие: ${error.message}`);
  }
});

// shortcut: переподключения нет, при обрыве процесс завершается, а
// docker compose (restart: unless-stopped) поднимает его заново
client.on('error', (error) => {
  log(`ошибка соединения: ${error.message}`);
  process.exit(1);
});
client.on('end', () => process.exit(1));

await client.connect();
await client.query(`LISTEN ${CHANNEL}`);
log(`слушаю канал ${CHANNEL}`);

for (const signal of ['SIGINT', 'SIGTERM']) {
  process.on(signal, async () => {
    client.removeAllListeners('end');
    await client.end();
    process.exit(0);
  });
}
