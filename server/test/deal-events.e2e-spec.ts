import { INestApplication } from '@nestjs/common';
import { DealStage } from '@crm/shared';
import { DataSource } from 'typeorm';
import type { PostgresDriver } from 'typeorm/driver/postgres/PostgresDriver';
import request from 'supertest';
import { bearer, createTestApp, login } from './setup';

/**
 * Асинхронное взаимодействие: смена стадии сделки отправляет NOTIFY,
 * по которому второе приложение (worker/) получает событие.
 */
describe('События сделок: PostgreSQL LISTEN/NOTIFY', () => {
  let app: INestApplication;
  let token: string;
  // Соединение pg: типов драйвера в проекте нет, как и в самом TypeORM
  let listener: any; // eslint-disable-line @typescript-eslint/no-explicit-any
  let release: () => void;
  let clientId: number;
  let dealId: number;
  const received: { channel: string; payload: string }[] = [];

  beforeAll(async () => {
    app = await createTestApp();
    token = await login(app, 'manager', 'manager123');

    // Отдельное соединение из пула TypeORM: LISTEN привязан к соединению
    const [connection, done] = await (
      app.get(DataSource).driver as PostgresDriver
    ).obtainMasterConnection();
    listener = connection;
    release = done as () => void;
    listener.on(
      'notification',
      (message: { channel: string; payload?: string }) =>
        received.push({
          channel: message.channel,
          payload: message.payload ?? '',
        }),
    );
    await listener.query('LISTEN deal_stage_changed');

    const server = request(app.getHttpServer());
    const client = await server
      .post('/api/clients')
      .set('Authorization', bearer(token))
      .send({ name: 'ООО «События»', inn: '7712345678' })
      .expect(201);
    clientId = client.body.clientId;
    const deal = await server
      .post('/api/deals')
      .set('Authorization', bearer(token))
      .send({ clientId, title: 'Сделка для события', amount: 1000 })
      .expect(201);
    dealId = deal.body.dealId;
  });

  afterAll(async () => {
    await request(app.getHttpServer())
      .delete(`/api/deals/${dealId}?force=true`)
      .set('Authorization', bearer(token));
    await request(app.getHttpServer())
      .delete(`/api/clients/${clientId}?force=true`)
      .set('Authorization', bearer(token));
    await listener.query('UNLISTEN *');
    release();
    await app.close();
  });

  it('отправляет событие при смене стадии, и оно содержит стадии перехода', async () => {
    await request(app.getHttpServer())
      .patch(`/api/deals/${dealId}/stage`)
      .set('Authorization', bearer(token))
      .send({ stage: DealStage.QUALIFICATION })
      .expect(200);

    // Уведомление приходит асинхронно, после коммита транзакции API
    await new Promise<void>((resolve, reject) => {
      const startedAt = Date.now();
      const timer = setInterval(() => {
        if (received.length > 0) {
          clearInterval(timer);
          resolve();
        } else if (Date.now() - startedAt > 5000) {
          clearInterval(timer);
          reject(new Error('NOTIFY не получен за 5 секунд'));
        }
      }, 50);
    });

    expect(received).toHaveLength(1);
    expect(received[0].channel).toBe('deal_stage_changed');
    expect(JSON.parse(received[0].payload)).toMatchObject({
      dealId,
      fromStage: DealStage.NEW,
      toStage: DealStage.QUALIFICATION,
    });
  });

  it('не отправляет событие, если стадия не изменилась', async () => {
    await request(app.getHttpServer())
      .patch(`/api/deals/${dealId}/stage`)
      .set('Authorization', bearer(token))
      .send({ stage: DealStage.QUALIFICATION })
      .expect(400);
    await new Promise((resolve) => setTimeout(resolve, 300));
    expect(received).toHaveLength(1);
  });
});
