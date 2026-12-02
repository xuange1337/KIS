-- Журнал событий, которые принимает второе приложение (worker) по каналу
-- PostgreSQL LISTEN/NOTIFY. API отправляет NOTIFY внутри транзакции смены
-- стадии сделки, worker записывает полученное сюда.
CREATE TABLE public.integration_events (
    event_id    bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    channel     text        NOT NULL,
    payload     jsonb       NOT NULL,
    received_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_integration_events_received_at
    ON public.integration_events (received_at DESC);
