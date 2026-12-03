--
-- PostgreSQL database dump
--


-- Dumped from database version 17.11
-- Dumped by pg_dump version 17.11

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: pg_trgm; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;


--
-- Name: activities_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.activities_status_enum AS ENUM (
    'planned',
    'done',
    'canceled'
);


--
-- Name: activities_type_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.activities_type_enum AS ENUM (
    'call',
    'meeting',
    'email'
);


--
-- Name: audit_log_action_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.audit_log_action_enum AS ENUM (
    'create',
    'update',
    'delete',
    'login',
    'export'
);


--
-- Name: clients_source_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.clients_source_enum AS ENUM (
    'website',
    'call',
    'exhibition',
    'partner',
    'advertising',
    'recommendation'
);


--
-- Name: clients_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.clients_status_enum AS ENUM (
    'lead',
    'in_work',
    'active',
    'archived'
);


--
-- Name: commercial_offers_status_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.commercial_offers_status_enum AS ENUM (
    'draft',
    'sent',
    'accepted',
    'rejected'
);


--
-- Name: contacts_preferred_channel_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.contacts_preferred_channel_enum AS ENUM (
    'phone',
    'email',
    'messenger'
);


--
-- Name: deal_loss_reason; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.deal_loss_reason AS ENUM (
    'price',
    'competitor',
    'no_budget',
    'no_need',
    'no_response',
    'timing',
    'other'
);


--
-- Name: deal_stage_history_from_stage_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.deal_stage_history_from_stage_enum AS ENUM (
    'new',
    'qualification',
    'proposal',
    'negotiation',
    'won',
    'lost'
);


--
-- Name: deal_stage_history_to_stage_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.deal_stage_history_to_stage_enum AS ENUM (
    'new',
    'qualification',
    'proposal',
    'negotiation',
    'won',
    'lost'
);


--
-- Name: deals_currency_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.deals_currency_enum AS ENUM (
    'RUB',
    'USD',
    'EUR'
);


--
-- Name: deals_stage_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.deals_stage_enum AS ENUM (
    'new',
    'qualification',
    'proposal',
    'negotiation',
    'won',
    'lost'
);


--
-- Name: users_role_enum; Type: TYPE; Schema: public; Owner: -
--

CREATE TYPE public.users_role_enum AS ENUM (
    'manager',
    'head',
    'admin'
);


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: activities; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.activities (
    activity_id integer NOT NULL,
    client_id integer NOT NULL,
    deal_id integer,
    type public.activities_type_enum NOT NULL,
    subject character varying(255) NOT NULL,
    planned_at timestamp with time zone NOT NULL,
    done_at timestamp with time zone,
    status public.activities_status_enum DEFAULT 'planned'::public.activities_status_enum NOT NULL,
    result text,
    comment text,
    owner_user_id integer,
    organization_id integer NOT NULL,
    recurrence character varying(16),
    recurrence_until timestamp with time zone,
    CONSTRAINT ck_activities_recurrence CHECK (((recurrence IS NULL) OR ((recurrence)::text = ANY ((ARRAY['daily'::character varying, 'weekly'::character varying, 'monthly'::character varying])::text[])))),
    CONSTRAINT ck_activities_recurrence_until CHECK (((recurrence_until IS NULL) OR (recurrence IS NOT NULL)))
);


--
-- Name: activities_activity_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.activities_activity_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: activities_activity_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.activities_activity_id_seq OWNED BY public.activities.activity_id;


--
-- Name: audit_log; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.audit_log (
    id integer NOT NULL,
    user_id integer,
    entity character varying(64) NOT NULL,
    entity_id character varying(64),
    action public.audit_log_action_enum NOT NULL,
    payload jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    organization_id integer
);


--
-- Name: audit_log_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.audit_log_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: audit_log_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.audit_log_id_seq OWNED BY public.audit_log.id;


--
-- Name: checklist_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.checklist_items (
    item_id integer NOT NULL,
    organization_id integer NOT NULL,
    entity_type character varying(16) NOT NULL,
    entity_id integer NOT NULL,
    text character varying(255) NOT NULL,
    is_done boolean DEFAULT false NOT NULL,
    "position" integer DEFAULT 0 NOT NULL,
    done_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT checklist_items_entity_type_check CHECK (((entity_type)::text = ANY ((ARRAY['client'::character varying, 'deal'::character varying])::text[]))),
    CONSTRAINT checklist_items_text_check CHECK ((length(TRIM(BOTH FROM text)) > 0))
);


--
-- Name: checklist_items_item_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.checklist_items_item_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: checklist_items_item_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.checklist_items_item_id_seq OWNED BY public.checklist_items.item_id;


--
-- Name: client_tags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.client_tags (
    client_id integer NOT NULL,
    tag_id integer NOT NULL,
    organization_id integer NOT NULL
);


--
-- Name: clients; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.clients (
    client_id integer NOT NULL,
    name character varying(255) NOT NULL,
    inn character varying(12),
    industry character varying(120),
    status public.clients_status_enum DEFAULT 'lead'::public.clients_status_enum NOT NULL,
    source public.clients_source_enum,
    address character varying(255),
    owner_user_id integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    organization_id integer NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    custom_fields jsonb DEFAULT '{}'::jsonb NOT NULL
);


--
-- Name: clients_client_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.clients_client_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: clients_client_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.clients_client_id_seq OWNED BY public.clients.client_id;


--
-- Name: comments; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.comments (
    comment_id integer NOT NULL,
    organization_id integer NOT NULL,
    entity_type character varying(16) NOT NULL,
    entity_id integer NOT NULL,
    author_user_id integer,
    body text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT comments_body_check CHECK (((length(TRIM(BOTH FROM body)) > 0) AND (length(body) <= 2000))),
    CONSTRAINT comments_entity_type_check CHECK (((entity_type)::text = ANY ((ARRAY['client'::character varying, 'deal'::character varying])::text[])))
);


--
-- Name: comments_comment_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.comments_comment_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: comments_comment_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.comments_comment_id_seq OWNED BY public.comments.comment_id;


--
-- Name: commercial_offers; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.commercial_offers (
    offer_id integer NOT NULL,
    deal_id integer NOT NULL,
    number character varying(64) NOT NULL,
    date date NOT NULL,
    total_amount numeric(14,2) DEFAULT '0'::numeric NOT NULL,
    status public.commercial_offers_status_enum DEFAULT 'draft'::public.commercial_offers_status_enum NOT NULL,
    file_ref character varying(255),
    organization_id integer NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    currency character varying(3) NOT NULL,
    CONSTRAINT ck_offers_amount CHECK ((total_amount >= (0)::numeric)),
    CONSTRAINT ck_offers_currency CHECK (((currency)::text = ANY ((ARRAY['RUB'::character varying, 'USD'::character varying, 'EUR'::character varying])::text[])))
);


--
-- Name: commercial_offers_offer_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.commercial_offers_offer_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: commercial_offers_offer_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.commercial_offers_offer_id_seq OWNED BY public.commercial_offers.offer_id;


--
-- Name: contacts; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.contacts (
    contact_id integer NOT NULL,
    client_id integer NOT NULL,
    full_name character varying(160) NOT NULL,
    "position" character varying(120),
    phone character varying(32),
    email character varying(160),
    preferred_channel public.contacts_preferred_channel_enum,
    notes text,
    organization_id integer NOT NULL
);


--
-- Name: contacts_contact_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.contacts_contact_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: contacts_contact_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.contacts_contact_id_seq OWNED BY public.contacts.contact_id;


--
-- Name: custom_field_definitions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.custom_field_definitions (
    field_id integer NOT NULL,
    organization_id integer NOT NULL,
    entity character varying(16) NOT NULL,
    name character varying(80) NOT NULL,
    type character varying(16) NOT NULL,
    options jsonb DEFAULT '[]'::jsonb NOT NULL,
    "position" integer DEFAULT 0 NOT NULL,
    CONSTRAINT custom_field_definitions_entity_check CHECK (((entity)::text = ANY ((ARRAY['client'::character varying, 'deal'::character varying])::text[]))),
    CONSTRAINT custom_field_definitions_name_check CHECK ((length(TRIM(BOTH FROM name)) > 0)),
    CONSTRAINT custom_field_definitions_type_check CHECK (((type)::text = ANY ((ARRAY['text'::character varying, 'number'::character varying, 'date'::character varying, 'boolean'::character varying, 'select'::character varying])::text[])))
);


--
-- Name: custom_field_definitions_field_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.custom_field_definitions_field_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: custom_field_definitions_field_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.custom_field_definitions_field_id_seq OWNED BY public.custom_field_definitions.field_id;


--
-- Name: deal_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.deal_items (
    item_id integer NOT NULL,
    organization_id integer NOT NULL,
    deal_id integer NOT NULL,
    product_id integer NOT NULL,
    sku character varying(64) NOT NULL,
    name character varying(200) NOT NULL,
    unit character varying(32) NOT NULL,
    quantity numeric(10,3) NOT NULL,
    unit_price numeric(14,2) NOT NULL,
    total_amount numeric(14,2) NOT NULL,
    CONSTRAINT deal_items_quantity_check CHECK ((quantity > (0)::numeric)),
    CONSTRAINT deal_items_total_amount_check CHECK ((total_amount >= (0)::numeric)),
    CONSTRAINT deal_items_unit_price_check CHECK ((unit_price >= (0)::numeric))
);


--
-- Name: deal_items_item_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.deal_items_item_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: deal_items_item_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.deal_items_item_id_seq OWNED BY public.deal_items.item_id;


--
-- Name: deal_stage_history; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.deal_stage_history (
    id integer NOT NULL,
    deal_id integer NOT NULL,
    from_stage public.deal_stage_history_from_stage_enum,
    to_stage public.deal_stage_history_to_stage_enum NOT NULL,
    changed_by integer,
    changed_at timestamp with time zone DEFAULT now() NOT NULL,
    organization_id integer NOT NULL
);


--
-- Name: deal_stage_history_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.deal_stage_history_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: deal_stage_history_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.deal_stage_history_id_seq OWNED BY public.deal_stage_history.id;


--
-- Name: deals; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.deals (
    deal_id integer NOT NULL,
    client_id integer NOT NULL,
    title character varying(255) NOT NULL,
    stage public.deals_stage_enum DEFAULT 'new'::public.deals_stage_enum NOT NULL,
    amount numeric(14,2) DEFAULT '0'::numeric NOT NULL,
    currency public.deals_currency_enum DEFAULT 'RUB'::public.deals_currency_enum NOT NULL,
    probability smallint DEFAULT '0'::smallint NOT NULL,
    planned_close date,
    owner_user_id integer,
    closed_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    organization_id integer NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    loss_reason public.deal_loss_reason,
    loss_comment text,
    custom_fields jsonb DEFAULT '{}'::jsonb NOT NULL,
    pipeline_id integer,
    CONSTRAINT ck_deals_amount CHECK ((amount >= (0)::numeric)),
    CONSTRAINT ck_deals_loss_reason CHECK (((stage = 'lost'::public.deals_stage_enum) OR (loss_reason IS NULL))),
    CONSTRAINT ck_deals_probability CHECK (((probability >= 0) AND (probability <= 100)))
);


--
-- Name: deals_deal_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.deals_deal_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: deals_deal_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.deals_deal_id_seq OWNED BY public.deals.deal_id;


--
-- Name: email_verifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.email_verifications (
    verification_id integer NOT NULL,
    user_id integer NOT NULL,
    email character varying(254) NOT NULL,
    token_hash character(64) NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    used_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: email_verifications_verification_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.email_verifications_verification_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: email_verifications_verification_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.email_verifications_verification_id_seq OWNED BY public.email_verifications.verification_id;


--
-- Name: export_jobs; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.export_jobs (
    export_job_id integer NOT NULL,
    organization_id integer NOT NULL,
    user_id integer NOT NULL,
    report character varying(64) NOT NULL,
    format character varying(8) NOT NULL,
    params jsonb NOT NULL,
    status character varying(16) DEFAULT 'pending'::character varying NOT NULL,
    file_name character varying(255),
    content_type character varying(128),
    size_bytes integer,
    row_count integer,
    error text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    finished_at timestamp with time zone,
    expires_at timestamp with time zone,
    CONSTRAINT ck_export_jobs_status CHECK (((status)::text = ANY ((ARRAY['pending'::character varying, 'running'::character varying, 'done'::character varying, 'failed'::character varying])::text[])))
);


--
-- Name: export_jobs_export_job_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.export_jobs_export_job_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: export_jobs_export_job_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.export_jobs_export_job_id_seq OWNED BY public.export_jobs.export_job_id;


--
-- Name: favorites; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.favorites (
    favorite_id integer NOT NULL,
    organization_id integer NOT NULL,
    user_id integer NOT NULL,
    entity_type character varying(16) NOT NULL,
    entity_id integer NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT favorites_entity_type_check CHECK (((entity_type)::text = ANY ((ARRAY['client'::character varying, 'deal'::character varying])::text[])))
);


--
-- Name: favorites_favorite_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.favorites_favorite_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: favorites_favorite_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.favorites_favorite_id_seq OWNED BY public.favorites.favorite_id;


--
-- Name: idempotency_keys; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.idempotency_keys (
    idempotency_id integer NOT NULL,
    idempotency_key character varying(128) NOT NULL,
    user_id integer NOT NULL,
    organization_id integer NOT NULL,
    endpoint character varying(255) NOT NULL,
    request_hash character(64) NOT NULL,
    status_code integer,
    response jsonb,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: idempotency_keys_idempotency_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.idempotency_keys_idempotency_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: idempotency_keys_idempotency_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.idempotency_keys_idempotency_id_seq OWNED BY public.idempotency_keys.idempotency_id;


--
-- Name: notifications; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.notifications (
    notification_id integer NOT NULL,
    organization_id integer NOT NULL,
    user_id integer NOT NULL,
    type character varying(32) NOT NULL,
    title character varying(255) NOT NULL,
    body character varying(500),
    link character varying(255),
    dedupe_key character varying(120) NOT NULL,
    read_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: notifications_notification_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.notifications_notification_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: notifications_notification_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.notifications_notification_id_seq OWNED BY public.notifications.notification_id;


--
-- Name: offer_items; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.offer_items (
    item_id integer NOT NULL,
    organization_id integer NOT NULL,
    offer_id integer NOT NULL,
    product_id integer NOT NULL,
    sku character varying(64) NOT NULL,
    name character varying(200) NOT NULL,
    unit character varying(32) NOT NULL,
    quantity numeric(10,3) NOT NULL,
    unit_price numeric(14,2) NOT NULL,
    total_amount numeric(14,2) NOT NULL,
    CONSTRAINT offer_items_quantity_check CHECK (((quantity > (0)::numeric) AND (quantity <= (1000000)::numeric))),
    CONSTRAINT offer_items_total_amount_check CHECK (((total_amount >= (0)::numeric) AND (total_amount <= 999999999999.99))),
    CONSTRAINT offer_items_unit_price_check CHECK (((unit_price >= (0)::numeric) AND (unit_price <= 999999999999.99)))
);


--
-- Name: offer_items_item_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.offer_items_item_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: offer_items_item_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.offer_items_item_id_seq OWNED BY public.offer_items.item_id;


--
-- Name: organization_invitations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organization_invitations (
    invitation_id integer NOT NULL,
    organization_id integer NOT NULL,
    role public.users_role_enum DEFAULT 'manager'::public.users_role_enum NOT NULL,
    token_hash character(64) NOT NULL,
    full_name character varying(160),
    expires_at timestamp with time zone NOT NULL,
    used_at timestamp with time zone,
    invited_by integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: organization_invitations_invitation_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.organization_invitations_invitation_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: organization_invitations_invitation_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.organization_invitations_invitation_id_seq OWNED BY public.organization_invitations.invitation_id;


--
-- Name: organization_members; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organization_members (
    membership_id integer NOT NULL,
    organization_id integer NOT NULL,
    user_id integer NOT NULL,
    role public.users_role_enum DEFAULT 'manager'::public.users_role_enum NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: organization_members_membership_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.organization_members_membership_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: organization_members_membership_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.organization_members_membership_id_seq OWNED BY public.organization_members.membership_id;


--
-- Name: organizations; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.organizations (
    organization_id integer NOT NULL,
    name character varying(255) NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    status character varying(16) DEFAULT 'active'::character varying NOT NULL,
    trial_ends_at timestamp with time zone,
    trial_notified_days smallint,
    owner_user_id integer,
    closed_at timestamp with time zone,
    CONSTRAINT ck_organizations_status CHECK (((status)::text = ANY ((ARRAY['trial'::character varying, 'active'::character varying, 'past_due'::character varying, 'suspended'::character varying, 'closed'::character varying])::text[])))
);


--
-- Name: organizations_organization_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.organizations_organization_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: organizations_organization_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.organizations_organization_id_seq OWNED BY public.organizations.organization_id;


--
-- Name: password_resets; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.password_resets (
    password_reset_id integer NOT NULL,
    user_id integer NOT NULL,
    token_hash character(64) NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    used_at timestamp with time zone,
    issued_by integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: password_resets_password_reset_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.password_resets_password_reset_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: password_resets_password_reset_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.password_resets_password_reset_id_seq OWNED BY public.password_resets.password_reset_id;


--
-- Name: pipeline_stages; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pipeline_stages (
    pipeline_id integer NOT NULL,
    stage character varying(32) NOT NULL,
    "position" integer NOT NULL,
    CONSTRAINT pipeline_stages_stage_check CHECK (((stage)::text = ANY ((ARRAY['new'::character varying, 'qualification'::character varying, 'proposal'::character varying, 'negotiation'::character varying, 'won'::character varying, 'lost'::character varying])::text[])))
);


--
-- Name: pipelines; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.pipelines (
    pipeline_id integer NOT NULL,
    organization_id integer NOT NULL,
    name character varying(80) NOT NULL,
    is_default boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT pipelines_name_check CHECK ((length(TRIM(BOTH FROM name)) > 0))
);


--
-- Name: pipelines_pipeline_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.pipelines_pipeline_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: pipelines_pipeline_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.pipelines_pipeline_id_seq OWNED BY public.pipelines.pipeline_id;


--
-- Name: products; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.products (
    product_id integer NOT NULL,
    organization_id integer NOT NULL,
    sku character varying(64) NOT NULL,
    name character varying(200) NOT NULL,
    description character varying(2000),
    unit character varying(32) DEFAULT 'шт.'::character varying NOT NULL,
    price numeric(14,2) NOT NULL,
    currency character varying(3) DEFAULT 'RUB'::character varying NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    CONSTRAINT products_currency_check CHECK (((currency)::text = ANY ((ARRAY['RUB'::character varying, 'USD'::character varying, 'EUR'::character varying])::text[]))),
    CONSTRAINT products_name_check CHECK ((length(TRIM(BOTH FROM name)) > 0)),
    CONSTRAINT products_price_check CHECK (((price >= (0)::numeric) AND (price <= 999999999999.99))),
    CONSTRAINT products_sku_check CHECK ((length(TRIM(BOTH FROM sku)) > 0)),
    CONSTRAINT products_unit_check CHECK ((length(TRIM(BOTH FROM unit)) > 0)),
    CONSTRAINT products_version_check CHECK ((version > 0))
);


--
-- Name: products_product_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.products_product_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: products_product_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.products_product_id_seq OWNED BY public.products.product_id;


--
-- Name: refresh_sessions; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.refresh_sessions (
    session_id uuid NOT NULL,
    user_id integer NOT NULL,
    token_hash character(64) NOT NULL,
    expires_at timestamp with time zone NOT NULL,
    revoked_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    last_used_at timestamp with time zone NOT NULL,
    organization_id integer NOT NULL
);


--
-- Name: saved_filters; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.saved_filters (
    saved_filter_id integer NOT NULL,
    organization_id integer NOT NULL,
    user_id integer NOT NULL,
    entity character varying(16) NOT NULL,
    name character varying(80) NOT NULL,
    filters jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT saved_filters_entity_check CHECK (((entity)::text = ANY ((ARRAY['clients'::character varying, 'deals'::character varying])::text[]))),
    CONSTRAINT saved_filters_name_check CHECK ((length(TRIM(BOTH FROM name)) > 0))
);


--
-- Name: saved_filters_saved_filter_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.saved_filters_saved_filter_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: saved_filters_saved_filter_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.saved_filters_saved_filter_id_seq OWNED BY public.saved_filters.saved_filter_id;


--
-- Name: tags; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.tags (
    tag_id integer NOT NULL,
    organization_id integer NOT NULL,
    name character varying(40) NOT NULL,
    color character varying(7) DEFAULT '#6B7280'::character varying NOT NULL,
    CONSTRAINT tags_color_check CHECK (((color)::text ~ '^#[0-9A-Fa-f]{6}$'::text)),
    CONSTRAINT tags_name_check CHECK ((length(TRIM(BOTH FROM name)) > 0))
);


--
-- Name: tags_tag_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.tags_tag_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: tags_tag_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.tags_tag_id_seq OWNED BY public.tags.tag_id;


--
-- Name: users; Type: TABLE; Schema: public; Owner: -
--

CREATE TABLE public.users (
    user_id integer NOT NULL,
    login character varying(64) NOT NULL,
    password_hash character varying(255) NOT NULL,
    full_name character varying(160) NOT NULL,
    is_active boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    email character varying(254),
    email_verified_at timestamp with time zone,
    terms_accepted_at timestamp with time zone
);


--
-- Name: users_user_id_seq; Type: SEQUENCE; Schema: public; Owner: -
--

CREATE SEQUENCE public.users_user_id_seq
    AS integer
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1;


--
-- Name: users_user_id_seq; Type: SEQUENCE OWNED BY; Schema: public; Owner: -
--

ALTER SEQUENCE public.users_user_id_seq OWNED BY public.users.user_id;


--
-- Name: activities activity_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities ALTER COLUMN activity_id SET DEFAULT nextval('public.activities_activity_id_seq'::regclass);


--
-- Name: audit_log id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log ALTER COLUMN id SET DEFAULT nextval('public.audit_log_id_seq'::regclass);


--
-- Name: checklist_items item_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.checklist_items ALTER COLUMN item_id SET DEFAULT nextval('public.checklist_items_item_id_seq'::regclass);


--
-- Name: clients client_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clients ALTER COLUMN client_id SET DEFAULT nextval('public.clients_client_id_seq'::regclass);


--
-- Name: comments comment_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comments ALTER COLUMN comment_id SET DEFAULT nextval('public.comments_comment_id_seq'::regclass);


--
-- Name: commercial_offers offer_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commercial_offers ALTER COLUMN offer_id SET DEFAULT nextval('public.commercial_offers_offer_id_seq'::regclass);


--
-- Name: contacts contact_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contacts ALTER COLUMN contact_id SET DEFAULT nextval('public.contacts_contact_id_seq'::regclass);


--
-- Name: custom_field_definitions field_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_field_definitions ALTER COLUMN field_id SET DEFAULT nextval('public.custom_field_definitions_field_id_seq'::regclass);


--
-- Name: deal_items item_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_items ALTER COLUMN item_id SET DEFAULT nextval('public.deal_items_item_id_seq'::regclass);


--
-- Name: deal_stage_history id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_stage_history ALTER COLUMN id SET DEFAULT nextval('public.deal_stage_history_id_seq'::regclass);


--
-- Name: deals deal_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deals ALTER COLUMN deal_id SET DEFAULT nextval('public.deals_deal_id_seq'::regclass);


--
-- Name: email_verifications verification_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_verifications ALTER COLUMN verification_id SET DEFAULT nextval('public.email_verifications_verification_id_seq'::regclass);


--
-- Name: export_jobs export_job_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.export_jobs ALTER COLUMN export_job_id SET DEFAULT nextval('public.export_jobs_export_job_id_seq'::regclass);


--
-- Name: favorites favorite_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.favorites ALTER COLUMN favorite_id SET DEFAULT nextval('public.favorites_favorite_id_seq'::regclass);


--
-- Name: idempotency_keys idempotency_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.idempotency_keys ALTER COLUMN idempotency_id SET DEFAULT nextval('public.idempotency_keys_idempotency_id_seq'::regclass);


--
-- Name: notifications notification_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications ALTER COLUMN notification_id SET DEFAULT nextval('public.notifications_notification_id_seq'::regclass);


--
-- Name: offer_items item_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.offer_items ALTER COLUMN item_id SET DEFAULT nextval('public.offer_items_item_id_seq'::regclass);


--
-- Name: organization_invitations invitation_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_invitations ALTER COLUMN invitation_id SET DEFAULT nextval('public.organization_invitations_invitation_id_seq'::regclass);


--
-- Name: organization_members membership_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_members ALTER COLUMN membership_id SET DEFAULT nextval('public.organization_members_membership_id_seq'::regclass);


--
-- Name: organizations organization_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organizations ALTER COLUMN organization_id SET DEFAULT nextval('public.organizations_organization_id_seq'::regclass);


--
-- Name: password_resets password_reset_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.password_resets ALTER COLUMN password_reset_id SET DEFAULT nextval('public.password_resets_password_reset_id_seq'::regclass);


--
-- Name: pipelines pipeline_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pipelines ALTER COLUMN pipeline_id SET DEFAULT nextval('public.pipelines_pipeline_id_seq'::regclass);


--
-- Name: products product_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products ALTER COLUMN product_id SET DEFAULT nextval('public.products_product_id_seq'::regclass);


--
-- Name: saved_filters saved_filter_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.saved_filters ALTER COLUMN saved_filter_id SET DEFAULT nextval('public.saved_filters_saved_filter_id_seq'::regclass);


--
-- Name: tags tag_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tags ALTER COLUMN tag_id SET DEFAULT nextval('public.tags_tag_id_seq'::regclass);


--
-- Name: users user_id; Type: DEFAULT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users ALTER COLUMN user_id SET DEFAULT nextval('public.users_user_id_seq'::regclass);


--
-- Name: audit_log PK_07fefa57f7f5ab8fc3f52b3ed0b; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log
    ADD CONSTRAINT "PK_07fefa57f7f5ab8fc3f52b3ed0b" PRIMARY KEY (id);


--
-- Name: commercial_offers PK_16080420f3a2343a841fdfccde3; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commercial_offers
    ADD CONSTRAINT "PK_16080420f3a2343a841fdfccde3" PRIMARY KEY (offer_id);


--
-- Name: activities PK_1ca2c10152039da7b4c08744ab9; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities
    ADD CONSTRAINT "PK_1ca2c10152039da7b4c08744ab9" PRIMARY KEY (activity_id);


--
-- Name: clients PK_49e91f1e368e3f760789e7764aa; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clients
    ADD CONSTRAINT "PK_49e91f1e368e3f760789e7764aa" PRIMARY KEY (client_id);


--
-- Name: deals PK_573b867184b86b67976b5b6b190; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deals
    ADD CONSTRAINT "PK_573b867184b86b67976b5b6b190" PRIMARY KEY (deal_id);


--
-- Name: deal_stage_history PK_92a1807e6b5c2694b06a430f77d; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_stage_history
    ADD CONSTRAINT "PK_92a1807e6b5c2694b06a430f77d" PRIMARY KEY (id);


--
-- Name: users PK_96aac72f1574b88752e9fb00089; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT "PK_96aac72f1574b88752e9fb00089" PRIMARY KEY (user_id);


--
-- Name: contacts PK_b85c417d6af2e06ff6ba8c8234d; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contacts
    ADD CONSTRAINT "PK_b85c417d6af2e06ff6ba8c8234d" PRIMARY KEY (contact_id);


--
-- Name: users UQ_2d443082eccd5198f95f2a36e2c; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.users
    ADD CONSTRAINT "UQ_2d443082eccd5198f95f2a36e2c" UNIQUE (login);


--
-- Name: checklist_items checklist_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.checklist_items
    ADD CONSTRAINT checklist_items_pkey PRIMARY KEY (item_id);


--
-- Name: client_tags client_tags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.client_tags
    ADD CONSTRAINT client_tags_pkey PRIMARY KEY (client_id, tag_id);


--
-- Name: comments comments_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comments
    ADD CONSTRAINT comments_pkey PRIMARY KEY (comment_id);


--
-- Name: custom_field_definitions custom_field_definitions_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_field_definitions
    ADD CONSTRAINT custom_field_definitions_pkey PRIMARY KEY (field_id);


--
-- Name: deal_items deal_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_items
    ADD CONSTRAINT deal_items_pkey PRIMARY KEY (item_id);


--
-- Name: favorites favorites_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.favorites
    ADD CONSTRAINT favorites_pkey PRIMARY KEY (favorite_id);


--
-- Name: notifications notifications_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_pkey PRIMARY KEY (notification_id);


--
-- Name: offer_items offer_items_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.offer_items
    ADD CONSTRAINT offer_items_pkey PRIMARY KEY (item_id);


--
-- Name: pipeline_stages pipeline_stages_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pipeline_stages
    ADD CONSTRAINT pipeline_stages_pkey PRIMARY KEY (pipeline_id, stage);


--
-- Name: pipelines pipelines_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pipelines
    ADD CONSTRAINT pipelines_pkey PRIMARY KEY (pipeline_id);


--
-- Name: email_verifications pk_email_verifications; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_verifications
    ADD CONSTRAINT pk_email_verifications PRIMARY KEY (verification_id);


--
-- Name: export_jobs pk_export_jobs; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.export_jobs
    ADD CONSTRAINT pk_export_jobs PRIMARY KEY (export_job_id);


--
-- Name: idempotency_keys pk_idempotency_keys; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.idempotency_keys
    ADD CONSTRAINT pk_idempotency_keys PRIMARY KEY (idempotency_id);


--
-- Name: organization_invitations pk_organization_invitations; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_invitations
    ADD CONSTRAINT pk_organization_invitations PRIMARY KEY (invitation_id);


--
-- Name: organization_members pk_organization_members; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_members
    ADD CONSTRAINT pk_organization_members PRIMARY KEY (membership_id);


--
-- Name: organizations pk_organizations; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organizations
    ADD CONSTRAINT pk_organizations PRIMARY KEY (organization_id);


--
-- Name: password_resets pk_password_resets; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.password_resets
    ADD CONSTRAINT pk_password_resets PRIMARY KEY (password_reset_id);


--
-- Name: refresh_sessions pk_refresh_sessions; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.refresh_sessions
    ADD CONSTRAINT pk_refresh_sessions PRIMARY KEY (session_id);


--
-- Name: products products_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_pkey PRIMARY KEY (product_id);


--
-- Name: saved_filters saved_filters_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.saved_filters
    ADD CONSTRAINT saved_filters_pkey PRIMARY KEY (saved_filter_id);


--
-- Name: tags tags_pkey; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tags
    ADD CONSTRAINT tags_pkey PRIMARY KEY (tag_id);


--
-- Name: commercial_offers uq_offers_id_organization; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commercial_offers
    ADD CONSTRAINT uq_offers_id_organization UNIQUE (offer_id, organization_id);


--
-- Name: products uq_products_id_organization; Type: CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT uq_products_id_organization UNIQUE (product_id, organization_id);


--
-- Name: idx_activities_client; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_activities_client ON public.activities USING btree (client_id);


--
-- Name: idx_activities_deal; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_activities_deal ON public.activities USING btree (deal_id);


--
-- Name: idx_activities_org_planned; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_activities_org_planned ON public.activities USING btree (organization_id, planned_at);


--
-- Name: idx_activities_organization; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_activities_organization ON public.activities USING btree (organization_id);


--
-- Name: idx_activities_owner; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_activities_owner ON public.activities USING btree (owner_user_id);


--
-- Name: idx_activities_planning; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_activities_planning ON public.activities USING btree (planned_at, owner_user_id, status);


--
-- Name: idx_activities_subject_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_activities_subject_trgm ON public.activities USING gin (subject public.gin_trgm_ops);


--
-- Name: idx_audit_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_audit_created ON public.audit_log USING btree (created_at);


--
-- Name: idx_audit_log_organization; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_audit_log_organization ON public.audit_log USING btree (organization_id);


--
-- Name: idx_audit_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_audit_user ON public.audit_log USING btree (user_id);


--
-- Name: idx_checklist_entity; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_checklist_entity ON public.checklist_items USING btree (entity_type, entity_id, "position");


--
-- Name: idx_client_tags_tag; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_client_tags_tag ON public.client_tags USING btree (tag_id);


--
-- Name: idx_clients_inn_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_clients_inn_trgm ON public.clients USING gin (inn public.gin_trgm_ops);


--
-- Name: idx_clients_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_clients_name ON public.clients USING btree (name);


--
-- Name: idx_clients_name_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_clients_name_trgm ON public.clients USING gin (name public.gin_trgm_ops);


--
-- Name: idx_clients_org_owner; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_clients_org_owner ON public.clients USING btree (organization_id, owner_user_id);


--
-- Name: idx_clients_organization; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_clients_organization ON public.clients USING btree (organization_id);


--
-- Name: idx_clients_owner; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_clients_owner ON public.clients USING btree (owner_user_id);


--
-- Name: idx_comments_entity; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_comments_entity ON public.comments USING btree (entity_type, entity_id, created_at);


--
-- Name: idx_commercial_offers_organization; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_commercial_offers_organization ON public.commercial_offers USING btree (organization_id);


--
-- Name: idx_contacts_client; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_contacts_client ON public.contacts USING btree (client_id);


--
-- Name: idx_contacts_organization; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_contacts_organization ON public.contacts USING btree (organization_id);


--
-- Name: idx_deal_items_deal; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_deal_items_deal ON public.deal_items USING btree (deal_id);


--
-- Name: idx_deal_items_organization; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_deal_items_organization ON public.deal_items USING btree (organization_id);


--
-- Name: idx_deal_stage_history_organization; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_deal_stage_history_organization ON public.deal_stage_history USING btree (organization_id);


--
-- Name: idx_deals_closed_at; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_deals_closed_at ON public.deals USING btree (closed_at);


--
-- Name: idx_deals_loss_reason; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_deals_loss_reason ON public.deals USING btree (organization_id, loss_reason);


--
-- Name: idx_deals_org_stage; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_deals_org_stage ON public.deals USING btree (organization_id, stage, owner_user_id);


--
-- Name: idx_deals_organization; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_deals_organization ON public.deals USING btree (organization_id);


--
-- Name: idx_deals_owner; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_deals_owner ON public.deals USING btree (owner_user_id);


--
-- Name: idx_deals_pipeline; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_deals_pipeline ON public.deals USING btree (pipeline_id);


--
-- Name: idx_deals_stage_owner; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_deals_stage_owner ON public.deals USING btree (stage, owner_user_id);


--
-- Name: idx_deals_title_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_deals_title_trgm ON public.deals USING gin (title public.gin_trgm_ops);


--
-- Name: idx_email_verifications_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_email_verifications_token ON public.email_verifications USING btree (token_hash);


--
-- Name: idx_email_verifications_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_email_verifications_user ON public.email_verifications USING btree (user_id);


--
-- Name: idx_export_jobs_expires; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_export_jobs_expires ON public.export_jobs USING btree (expires_at);


--
-- Name: idx_export_jobs_organization; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_export_jobs_organization ON public.export_jobs USING btree (organization_id);


--
-- Name: idx_export_jobs_status; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_export_jobs_status ON public.export_jobs USING btree (status);


--
-- Name: idx_idempotency_created; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_idempotency_created ON public.idempotency_keys USING btree (created_at);


--
-- Name: idx_idempotency_user_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_idempotency_user_key ON public.idempotency_keys USING btree (user_id, idempotency_key);


--
-- Name: idx_invitations_organization; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_invitations_organization ON public.organization_invitations USING btree (organization_id);


--
-- Name: idx_invitations_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_invitations_token ON public.organization_invitations USING btree (token_hash);


--
-- Name: idx_members_organization; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_members_organization ON public.organization_members USING btree (organization_id);


--
-- Name: idx_members_organization_user; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_members_organization_user ON public.organization_members USING btree (organization_id, user_id);


--
-- Name: idx_members_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_members_user ON public.organization_members USING btree (user_id);


--
-- Name: idx_notifications_user_unread; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_notifications_user_unread ON public.notifications USING btree (user_id, created_at DESC) WHERE (read_at IS NULL);


--
-- Name: idx_offer_items_offer; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_offer_items_offer ON public.offer_items USING btree (offer_id, item_id);


--
-- Name: idx_offer_items_product; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_offer_items_product ON public.offer_items USING btree (product_id, organization_id);


--
-- Name: idx_offers_deal; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_offers_deal ON public.commercial_offers USING btree (deal_id);


--
-- Name: idx_offers_number_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_offers_number_trgm ON public.commercial_offers USING gin (number public.gin_trgm_ops);


--
-- Name: idx_organizations_name; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_organizations_name ON public.organizations USING btree (name);


--
-- Name: idx_password_resets_token; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_password_resets_token ON public.password_resets USING btree (token_hash);


--
-- Name: idx_password_resets_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_password_resets_user ON public.password_resets USING btree (user_id);


--
-- Name: idx_products_name_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_products_name_trgm ON public.products USING gin (name public.gin_trgm_ops);


--
-- Name: idx_products_sku_trgm; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_products_sku_trgm ON public.products USING gin (sku public.gin_trgm_ops);


--
-- Name: idx_refresh_sessions_expires; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_refresh_sessions_expires ON public.refresh_sessions USING btree (expires_at);


--
-- Name: idx_refresh_sessions_user; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_refresh_sessions_user ON public.refresh_sessions USING btree (user_id);


--
-- Name: idx_stage_history_deal; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_stage_history_deal ON public.deal_stage_history USING btree (deal_id);


--
-- Name: idx_users_email; Type: INDEX; Schema: public; Owner: -
--

CREATE INDEX idx_users_email ON public.users USING btree (lower((email)::text));


--
-- Name: idx_users_email_verified; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_users_email_verified ON public.users USING btree (lower((email)::text)) WHERE (email_verified_at IS NOT NULL);


--
-- Name: idx_users_login; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX idx_users_login ON public.users USING btree (login);


--
-- Name: uq_custom_fields_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_custom_fields_name ON public.custom_field_definitions USING btree (organization_id, entity, lower((name)::text));


--
-- Name: uq_favorites_user_entity; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_favorites_user_entity ON public.favorites USING btree (user_id, entity_type, entity_id);


--
-- Name: uq_notifications_user_key; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_notifications_user_key ON public.notifications USING btree (user_id, dedupe_key);


--
-- Name: uq_pipelines_default; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_pipelines_default ON public.pipelines USING btree (organization_id) WHERE is_default;


--
-- Name: uq_pipelines_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_pipelines_name ON public.pipelines USING btree (organization_id, lower((name)::text));


--
-- Name: uq_products_organization_sku; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_products_organization_sku ON public.products USING btree (organization_id, sku);


--
-- Name: uq_saved_filters_user_entity_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_saved_filters_user_entity_name ON public.saved_filters USING btree (user_id, entity, name);


--
-- Name: uq_tags_organization_name; Type: INDEX; Schema: public; Owner: -
--

CREATE UNIQUE INDEX uq_tags_organization_name ON public.tags USING btree (organization_id, lower((name)::text));


--
-- Name: activities FK_04fa1883f5dc10f9a9661074ae0; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities
    ADD CONSTRAINT "FK_04fa1883f5dc10f9a9661074ae0" FOREIGN KEY (deal_id) REFERENCES public.deals(deal_id) ON DELETE CASCADE;


--
-- Name: deal_stage_history FK_073f62f53839beb06c39ee65b82; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_stage_history
    ADD CONSTRAINT "FK_073f62f53839beb06c39ee65b82" FOREIGN KEY (deal_id) REFERENCES public.deals(deal_id) ON DELETE CASCADE;


--
-- Name: deals FK_07c50a332fa40e891d2026a0319; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deals
    ADD CONSTRAINT "FK_07c50a332fa40e891d2026a0319" FOREIGN KEY (owner_user_id) REFERENCES public.users(user_id) ON DELETE SET NULL;


--
-- Name: clients FK_6a58aa554994437afe9d4dc4343; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clients
    ADD CONSTRAINT "FK_6a58aa554994437afe9d4dc4343" FOREIGN KEY (owner_user_id) REFERENCES public.users(user_id) ON DELETE SET NULL;


--
-- Name: contacts FK_72d1013c43a0198e905290831e5; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contacts
    ADD CONSTRAINT "FK_72d1013c43a0198e905290831e5" FOREIGN KEY (client_id) REFERENCES public.clients(client_id) ON DELETE CASCADE;


--
-- Name: deals FK_7a1770366da1de36b1efc628073; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deals
    ADD CONSTRAINT "FK_7a1770366da1de36b1efc628073" FOREIGN KEY (client_id) REFERENCES public.clients(client_id) ON DELETE RESTRICT;


--
-- Name: activities FK_8aa3b964a575c4eb670bbe0a89d; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities
    ADD CONSTRAINT "FK_8aa3b964a575c4eb670bbe0a89d" FOREIGN KEY (client_id) REFERENCES public.clients(client_id) ON DELETE CASCADE;


--
-- Name: activities FK_a5a928b05a4eced7627b766cf0f; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities
    ADD CONSTRAINT "FK_a5a928b05a4eced7627b766cf0f" FOREIGN KEY (owner_user_id) REFERENCES public.users(user_id) ON DELETE SET NULL;


--
-- Name: deal_stage_history FK_da17c3e8ee6f6e06e82b72e1c94; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_stage_history
    ADD CONSTRAINT "FK_da17c3e8ee6f6e06e82b72e1c94" FOREIGN KEY (changed_by) REFERENCES public.users(user_id) ON DELETE SET NULL;


--
-- Name: commercial_offers FK_e7fe8d4adc7501201784e27e74a; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commercial_offers
    ADD CONSTRAINT "FK_e7fe8d4adc7501201784e27e74a" FOREIGN KEY (deal_id) REFERENCES public.deals(deal_id) ON DELETE CASCADE;


--
-- Name: checklist_items checklist_items_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.checklist_items
    ADD CONSTRAINT checklist_items_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE CASCADE;


--
-- Name: client_tags client_tags_client_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.client_tags
    ADD CONSTRAINT client_tags_client_id_fkey FOREIGN KEY (client_id) REFERENCES public.clients(client_id) ON DELETE CASCADE;


--
-- Name: client_tags client_tags_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.client_tags
    ADD CONSTRAINT client_tags_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE CASCADE;


--
-- Name: client_tags client_tags_tag_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.client_tags
    ADD CONSTRAINT client_tags_tag_id_fkey FOREIGN KEY (tag_id) REFERENCES public.tags(tag_id) ON DELETE CASCADE;


--
-- Name: comments comments_author_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comments
    ADD CONSTRAINT comments_author_user_id_fkey FOREIGN KEY (author_user_id) REFERENCES public.users(user_id) ON DELETE SET NULL;


--
-- Name: comments comments_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.comments
    ADD CONSTRAINT comments_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE CASCADE;


--
-- Name: custom_field_definitions custom_field_definitions_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.custom_field_definitions
    ADD CONSTRAINT custom_field_definitions_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE CASCADE;


--
-- Name: deal_items deal_items_deal_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_items
    ADD CONSTRAINT deal_items_deal_id_fkey FOREIGN KEY (deal_id) REFERENCES public.deals(deal_id) ON DELETE CASCADE;


--
-- Name: deal_items deal_items_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_items
    ADD CONSTRAINT deal_items_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE RESTRICT;


--
-- Name: deal_items deal_items_product_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_items
    ADD CONSTRAINT deal_items_product_id_fkey FOREIGN KEY (product_id) REFERENCES public.products(product_id) ON DELETE RESTRICT;


--
-- Name: deals deals_pipeline_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deals
    ADD CONSTRAINT deals_pipeline_id_fkey FOREIGN KEY (pipeline_id) REFERENCES public.pipelines(pipeline_id) ON DELETE RESTRICT;


--
-- Name: favorites favorites_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.favorites
    ADD CONSTRAINT favorites_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE CASCADE;


--
-- Name: favorites favorites_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.favorites
    ADD CONSTRAINT favorites_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: activities fk_activities_organization; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.activities
    ADD CONSTRAINT fk_activities_organization FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE RESTRICT;


--
-- Name: audit_log fk_audit_log_organization; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.audit_log
    ADD CONSTRAINT fk_audit_log_organization FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE RESTRICT;


--
-- Name: clients fk_clients_organization; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.clients
    ADD CONSTRAINT fk_clients_organization FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE RESTRICT;


--
-- Name: commercial_offers fk_commercial_offers_organization; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.commercial_offers
    ADD CONSTRAINT fk_commercial_offers_organization FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE RESTRICT;


--
-- Name: contacts fk_contacts_organization; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.contacts
    ADD CONSTRAINT fk_contacts_organization FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE RESTRICT;


--
-- Name: deal_stage_history fk_deal_stage_history_organization; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deal_stage_history
    ADD CONSTRAINT fk_deal_stage_history_organization FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE RESTRICT;


--
-- Name: deals fk_deals_organization; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.deals
    ADD CONSTRAINT fk_deals_organization FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE RESTRICT;


--
-- Name: email_verifications fk_email_verifications_user; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.email_verifications
    ADD CONSTRAINT fk_email_verifications_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: export_jobs fk_export_jobs_organization; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.export_jobs
    ADD CONSTRAINT fk_export_jobs_organization FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE RESTRICT;


--
-- Name: export_jobs fk_export_jobs_user; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.export_jobs
    ADD CONSTRAINT fk_export_jobs_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: organization_invitations fk_invitations_inviter; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_invitations
    ADD CONSTRAINT fk_invitations_inviter FOREIGN KEY (invited_by) REFERENCES public.users(user_id) ON DELETE SET NULL;


--
-- Name: organization_invitations fk_invitations_organization; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_invitations
    ADD CONSTRAINT fk_invitations_organization FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE CASCADE;


--
-- Name: offer_items fk_items_offer; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.offer_items
    ADD CONSTRAINT fk_items_offer FOREIGN KEY (offer_id, organization_id) REFERENCES public.commercial_offers(offer_id, organization_id) ON DELETE CASCADE;


--
-- Name: offer_items fk_items_product; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.offer_items
    ADD CONSTRAINT fk_items_product FOREIGN KEY (product_id, organization_id) REFERENCES public.products(product_id, organization_id) ON DELETE RESTRICT;


--
-- Name: organization_members fk_members_organization; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_members
    ADD CONSTRAINT fk_members_organization FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE CASCADE;


--
-- Name: organization_members fk_members_user; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organization_members
    ADD CONSTRAINT fk_members_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: organizations fk_organizations_owner; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.organizations
    ADD CONSTRAINT fk_organizations_owner FOREIGN KEY (owner_user_id) REFERENCES public.users(user_id) ON DELETE SET NULL;


--
-- Name: password_resets fk_password_resets_issuer; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.password_resets
    ADD CONSTRAINT fk_password_resets_issuer FOREIGN KEY (issued_by) REFERENCES public.users(user_id) ON DELETE SET NULL;


--
-- Name: password_resets fk_password_resets_user; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.password_resets
    ADD CONSTRAINT fk_password_resets_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: refresh_sessions fk_refresh_sessions_organization; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.refresh_sessions
    ADD CONSTRAINT fk_refresh_sessions_organization FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE CASCADE;


--
-- Name: refresh_sessions fk_refresh_sessions_user; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.refresh_sessions
    ADD CONSTRAINT fk_refresh_sessions_user FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: notifications notifications_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE CASCADE;


--
-- Name: notifications notifications_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.notifications
    ADD CONSTRAINT notifications_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: pipeline_stages pipeline_stages_pipeline_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pipeline_stages
    ADD CONSTRAINT pipeline_stages_pipeline_id_fkey FOREIGN KEY (pipeline_id) REFERENCES public.pipelines(pipeline_id) ON DELETE CASCADE;


--
-- Name: pipelines pipelines_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.pipelines
    ADD CONSTRAINT pipelines_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE CASCADE;


--
-- Name: products products_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.products
    ADD CONSTRAINT products_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE RESTRICT;


--
-- Name: saved_filters saved_filters_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.saved_filters
    ADD CONSTRAINT saved_filters_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE CASCADE;


--
-- Name: saved_filters saved_filters_user_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.saved_filters
    ADD CONSTRAINT saved_filters_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.users(user_id) ON DELETE CASCADE;


--
-- Name: tags tags_organization_id_fkey; Type: FK CONSTRAINT; Schema: public; Owner: -
--

ALTER TABLE ONLY public.tags
    ADD CONSTRAINT tags_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES public.organizations(organization_id) ON DELETE CASCADE;


--
-- PostgreSQL database dump complete
--


