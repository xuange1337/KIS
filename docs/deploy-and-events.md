# Развёртывание, миграции БД и события между приложениями

Документ описывает три вещи: как поднять систему, как менять схему базы
через Flyway и как приложения общаются между собой асинхронно.

## 1. Состав системы

Контейнеры в `docker-compose.yml`:

| Сервис | Что делает |
|---|---|
| `db` | PostgreSQL 17, данные в томе `db-data` |
| `flyway` | применяет миграции из `db/migration` и завершается |
| `api` | NestJS API; стартует после успешного `flyway` |
| `worker` | второе приложение: принимает события от `api` через LISTEN/NOTIFY |
| `web` | React SPA за nginx |

```mermaid
flowchart LR
    db[(db<br/>PostgreSQL 17)]
    flyway[flyway<br/>migrate]
    api[api<br/>NestJS]
    worker[worker<br/>Node.js]
    web[web<br/>nginx + SPA]
    user((Пользователь))

    flyway -- "1. миграции V1, V2, ..." --> db
    flyway -. "service_completed_successfully" .-> api
    flyway -. "service_completed_successfully" .-> worker
    api -- "2. SQL + NOTIFY" --> db
    db -- "3. LISTEN" --> worker
    worker -- "4. INSERT в integration_events" --> db
    user --> web --> api
```

## 2. Развёртывание

Нужны Docker и Docker Compose.

```bash
cp .env.example .env
printf 'JWT_ACCESS_SECRET=%s\nJWT_REFRESH_SECRET=%s\nPOSTGRES_PASSWORD=%s\n' "$(openssl rand -hex 32)" "$(openssl rand -hex 32)" "$(openssl rand -hex 16)" >> .env
docker compose up --build -d
```

Приложение откроется на <http://localhost:8080>. Порядок запуска
гарантирует compose: `db` (healthy) → `flyway` (завершился успешно) →
`api` и `worker`.

Проверка:

```bash
docker compose ps                       # flyway в состоянии Exited (0), остальные Up
docker compose logs flyway              # какие миграции применены
docker compose logs worker              # «слушаю канал deal_stage_changed»
curl http://localhost:3000/api/health/ready
```

Если `flyway` завершился с ошибкой, `api` не стартует. Причину видно в
`docker compose logs flyway`; после исправления миграции повторите
`docker compose up -d`.

### Обновление существующей базы

База, созданная раньше миграциями TypeORM, принимается Flyway как версия 1
(`baselineOnMigrate`, `baselineVersion=1`): `V1__baseline.sql` для неё
пропускается, применяются только `V2` и новее. Пустая база получает `V1`
целиком. Миграции TypeORM в `server/src/database/migrations` заморожены и
нужны только для обновления очень старых баз.

## 3. Миграции БД (Flyway)

Файлы лежат в `db/migration` и называются `V<номер>__<описание>.sql`.

| Файл | Содержимое |
|---|---|
| `V1__baseline.sql` | вся схема на момент перехода на Flyway (29 таблиц, получена из миграций TypeORM) |
| `V2__integration_events.sql` | таблица `integration_events` для второго приложения |

Как изменить схему:

1. Создайте файл с очередным номером, например `V3__add_deal_source.sql`.
2. Не правьте уже применённые файлы: Flyway сверяет контрольные суммы и
   откажется запускаться.
3. Примените: `docker compose run --rm flyway` (или просто `docker compose up -d`).
4. Состояние: `docker compose run --rm flyway info`.

Тесты (`npm run test:api`) создают базу теми же SQL-файлами, поэтому новая
миграция сразу попадает и в них.

API при старте проверяет таблицу `flyway_schema_history`: пустая история или
неудачная миграция — экземпляр не стартует, а `/api/health/ready` отвечает 503.
Проверку отключает `SCHEMA_CHECK=false`.

## 4. Асинхронное взаимодействие (PostgreSQL LISTEN/NOTIFY)

Два приложения — `api` и `worker`. Брокер не нужен: канал
`deal_stage_changed` обеспечивает сама PostgreSQL.

```mermaid
sequenceDiagram
    autonumber
    actor M as Менеджер
    participant API as api (NestJS)
    participant DB as PostgreSQL
    participant W as worker

    W->>DB: LISTEN deal_stage_changed
    M->>API: PATCH /api/deals/{id}/stage
    API->>DB: BEGIN
    API->>DB: UPDATE deals, INSERT deal_stage_history
    API->>DB: SELECT pg_notify('deal_stage_changed', json)
    API->>DB: COMMIT
    DB-->>W: NOTIFY (после коммита)
    W->>DB: INSERT INTO integration_events
    API-->>M: 200 OK, сделка с новой стадией
```

`pg_notify` вызывается внутри транзакции смены стадии: PostgreSQL доставляет
уведомление только после `COMMIT`. Если транзакция откатилась, событие не
уходит.

Формат сообщения (JSON):

```json
{
  "dealId": 12,
  "organizationId": 1,
  "fromStage": "new",
  "toStage": "qualification",
  "changedBy": 3
}
```

Просмотр принятых событий:

```bash
docker compose exec db psql -U crm -d crm -c \
  "SELECT event_id, channel, payload, received_at FROM integration_events ORDER BY event_id DESC LIMIT 5"
```

Ограничения LISTEN/NOTIFY, о которых нужно знать:

- уведомление не хранится: если `worker` выключен, событие теряется
  (для гарантированной доставки нужен брокер — RabbitMQ или Kafka);
- размер сообщения не больше 8000 байт, поэтому передаются идентификаторы,
  а не сами записи;
- `worker` держит одно соединение и при его обрыве завершается, а compose
  перезапускает контейнер (`restart: unless-stopped`).

## 5. Схема данных (основные таблицы)

```mermaid
erDiagram
    organizations ||--o{ clients : "organization_id"
    organizations ||--o{ deals : "organization_id"
    organizations ||--o{ pipelines : "organization_id"
    organizations ||--o{ organization_members : "organization_id"
    users ||--o{ organization_members : "user_id"
    users ||--o{ clients : "owner_user_id"
    users ||--o{ deals : "owner_user_id"
    clients ||--o{ contacts : "client_id"
    clients ||--o{ deals : "client_id"
    pipelines ||--o{ pipeline_stages : "pipeline_id"
    pipelines ||--o{ deals : "pipeline_id"
    deals ||--o{ deal_stage_history : "deal_id"
    deals ||--o{ commercial_offers : "deal_id"
    deals ||--o{ activities : "deal_id"
    clients ||--o{ activities : "client_id"

    organizations {
        int organization_id PK
        text name
        text status
    }
    users {
        int user_id PK
        text login
        text full_name
    }
    clients {
        int client_id PK
        int organization_id FK
        int owner_user_id FK
        text name
        text inn
        int version
    }
    deals {
        int deal_id PK
        int client_id FK
        int pipeline_id FK
        text title
        text stage
        numeric amount
        int version
    }
    deal_stage_history {
        int id PK
        int deal_id FK
        text from_stage
        text to_stage
        timestamptz changed_at
    }
    activities {
        int activity_id PK
        int client_id FK
        int deal_id FK
        text type
        text status
    }
    integration_events {
        bigint event_id PK
        text channel
        jsonb payload
        timestamptz received_at
    }
```

Полная структура с комментариями — в `docs/schema.sql`. Таблица
`integration_events` не связана внешними ключами: это журнал событий.
