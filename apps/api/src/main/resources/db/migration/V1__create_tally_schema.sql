-- ==========================================================
--  Flyway Migration: V1__create_tally_schema.sql
--  Description: Initializes the Tally schema for Mobile Menu Webapp
--  Author: Ninh Dang
--  Date: 2025-10-12
-- ==========================================================

-- ==========================================================
--  SCHEMA & EXTENSIONS
-- ==========================================================
CREATE SCHEMA IF NOT EXISTS tally AUTHORIZATION CURRENT_USER;
SET search_path TO tally;

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS citext;

-- ==========================================================
--  ENUM TYPES
-- ==========================================================
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'session_status') THEN
        CREATE TYPE tally.session_status AS ENUM ('active', 'closed', 'expired');
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'order_status') THEN
        CREATE TYPE tally.order_status AS ENUM ('placed', 'accepted', 'preparing', 'ready', 'served', 'closed');
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'payment_status') THEN
        CREATE TYPE tally.payment_status AS ENUM ('unpaid', 'pending', 'paid', 'failed', 'refunded');
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'user_role') THEN
        CREATE TYPE tally.user_role AS ENUM ('admin', 'staff', 'customer');
    END IF;
END
$$;

-- ==========================================================
--  CORE ENTITIES
-- ==========================================================
CREATE TABLE IF NOT EXISTS tally.restaurants (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name            TEXT NOT NULL,
    legal_name      TEXT,
    created_at      TIMESTAMPTZ DEFAULT now() NOT NULL,
    updated_at      TIMESTAMPTZ DEFAULT now() NOT NULL
);

CREATE TABLE IF NOT EXISTS tally.locations (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    restaurant_id   UUID NOT NULL REFERENCES tally.restaurants(id) ON DELETE CASCADE,
    name            TEXT NOT NULL,
    timezone        TEXT NOT NULL,
    address_json    JSONB,
    is_active       BOOLEAN DEFAULT TRUE,
    created_at      TIMESTAMPTZ DEFAULT now(),
    updated_at      TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS tally.tables (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    location_id     UUID NOT NULL REFERENCES tally.locations(id) ON DELETE CASCADE,
    label           TEXT NOT NULL,
    seats           INT,
    is_active       BOOLEAN DEFAULT TRUE,
    created_at      TIMESTAMPTZ DEFAULT now(),
    updated_at      TIMESTAMPTZ DEFAULT now()
);

-- ==========================================================
--  QR TOKENS & TABLE SESSIONS
-- ==========================================================
CREATE TABLE IF NOT EXISTS tally.qr_tokens (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    table_id        UUID NOT NULL REFERENCES tally.tables(id) ON DELETE CASCADE,
    token           UUID NOT NULL UNIQUE,
    expires_at      TIMESTAMPTZ NOT NULL,
    used_at         TIMESTAMPTZ,
    issued_by       UUID,
    created_at      TIMESTAMPTZ DEFAULT now()
);

CREATE TABLE IF NOT EXISTS tally.table_sessions (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    restaurant_id       UUID NOT NULL REFERENCES tally.restaurants(id) ON DELETE CASCADE,
    location_id         UUID NOT NULL REFERENCES tally.locations(id) ON DELETE CASCADE,
    table_id            UUID NOT NULL REFERENCES tally.tables(id) ON DELETE CASCADE,
    status              tally.session_status NOT NULL DEFAULT 'active',
    started_at          TIMESTAMPTZ DEFAULT now(),
    closed_at           TIMESTAMPTZ,
    client_fingerprint  TEXT
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_tally_active_session_per_table
    ON tally.table_sessions(table_id)
    WHERE status = 'active';

-- ==========================================================
--  MENU STRUCTURE
-- ==========================================================
CREATE TABLE IF NOT EXISTS tally.menu_categories (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    restaurant_id   UUID NOT NULL REFERENCES tally.restaurants(id) ON DELETE CASCADE,
    name            TEXT NOT NULL,
    description     TEXT,
    sort_order      INT DEFAULT 0,
    is_active       BOOLEAN DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS tally.menu_items (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    restaurant_id       UUID NOT NULL REFERENCES tally.restaurants(id) ON DELETE CASCADE,
    category_id         UUID NOT NULL REFERENCES tally.menu_categories(id) ON DELETE CASCADE,
    name                TEXT NOT NULL,
    description         TEXT,
    price_cents         INT NOT NULL,
    currency            CHAR(3) NOT NULL DEFAULT 'USD',
    is_available        BOOLEAN DEFAULT TRUE,
    out_of_stock        BOOLEAN DEFAULT FALSE,
    image_url           TEXT,
    tax_class           TEXT,
    prep_time_seconds   INT
);

CREATE INDEX IF NOT EXISTS idx_tally_menu_items_category_available
    ON tally.menu_items(category_id, is_available);

CREATE TABLE IF NOT EXISTS tally.modifier_groups (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    restaurant_id   UUID NOT NULL REFERENCES tally.restaurants(id) ON DELETE CASCADE,
    name            TEXT NOT NULL,
    required        BOOLEAN DEFAULT FALSE,
    min_select      INT DEFAULT 0,
    max_select      INT DEFAULT 1
);

CREATE TABLE IF NOT EXISTS tally.modifier_options (
    id                  UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    modifier_group_id   UUID NOT NULL REFERENCES tally.modifier_groups(id) ON DELETE CASCADE,
    name                TEXT NOT NULL,
    price_delta_cents   INT NOT NULL DEFAULT 0,
    is_available        BOOLEAN DEFAULT TRUE
);

CREATE INDEX IF NOT EXISTS idx_tally_modifier_options_group_available
    ON tally.modifier_options(modifier_group_id, is_available);

CREATE TABLE IF NOT EXISTS tally.menu_items_modifier_groups (
    menu_item_id        UUID REFERENCES tally.menu_items(id) ON DELETE CASCADE,
    modifier_group_id   UUID REFERENCES tally.modifier_groups(id) ON DELETE CASCADE,
    sort_order          INT DEFAULT 0,
    is_active           BOOLEAN DEFAULT TRUE,
    PRIMARY KEY (menu_item_id, modifier_group_id)
);

-- ==========================================================
--  ORDERS
-- ==========================================================
CREATE TABLE IF NOT EXISTS tally.orders (
    id                      UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    restaurant_id           UUID NOT NULL REFERENCES tally.restaurants(id) ON DELETE CASCADE,
    location_id             UUID NOT NULL REFERENCES tally.locations(id) ON DELETE CASCADE,
    table_session_id        UUID NOT NULL REFERENCES tally.table_sessions(id) ON DELETE CASCADE,
    status                  tally.order_status NOT NULL DEFAULT 'placed',
    subtotal_cents          INT NOT NULL,
    discount_cents          INT DEFAULT 0,
    tax_cents               INT DEFAULT 0,
    service_charge_cents    INT DEFAULT 0,
    total_cents             INT NOT NULL,
    currency                CHAR(3) NOT NULL DEFAULT 'USD',
    payment_status          tally.payment_status NOT NULL DEFAULT 'unpaid',
    placed_at               TIMESTAMPTZ DEFAULT now(),
    updated_at              TIMESTAMPTZ DEFAULT now(),
    note                    TEXT
);

CREATE INDEX IF NOT EXISTS idx_tally_orders_location_status
    ON tally.orders(location_id, status, placed_at DESC);

CREATE TABLE IF NOT EXISTS tally.order_items (
    id                      UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id                UUID NOT NULL REFERENCES tally.orders(id) ON DELETE CASCADE,
    menu_item_id            UUID REFERENCES tally.menu_items(id),
    name_snapshot           TEXT NOT NULL,
    price_cents_snapshot    INT NOT NULL,
    qty                     INT NOT NULL CHECK (qty > 0),
    line_total_cents        INT NOT NULL,
    note                    TEXT
);

CREATE TABLE IF NOT EXISTS tally.order_item_modifiers (
    id                          UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_item_id               UUID NOT NULL REFERENCES tally.order_items(id) ON DELETE CASCADE,
    modifier_option_id          UUID REFERENCES tally.modifier_options(id),
    name_snapshot               TEXT NOT NULL,
    price_delta_cents_snapshot  INT NOT NULL
);

-- ==========================================================
--  USERS
-- ==========================================================
CREATE TABLE IF NOT EXISTS tally.users (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    restaurant_id   UUID NOT NULL REFERENCES tally.restaurants(id) ON DELETE CASCADE,
    email           CITEXT NOT NULL,
    name            TEXT NOT NULL,
    role            tally.user_role NOT NULL,
    password_hash   TEXT,
    is_active       BOOLEAN DEFAULT TRUE,
    created_at      TIMESTAMPTZ DEFAULT now(),
    updated_at      TIMESTAMPTZ DEFAULT now(),
    UNIQUE (restaurant_id, email)
);

CREATE INDEX IF NOT EXISTS idx_tally_users_restaurant_role
    ON tally.users(restaurant_id, role);

-- ==========================================================
--  ORDER EVENTS
-- ==========================================================
CREATE TABLE IF NOT EXISTS tally.order_events (
    id              UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    order_id        UUID NOT NULL REFERENCES tally.orders(id) ON DELETE CASCADE,
    type            TEXT NOT NULL,
    actor_type      TEXT NOT NULL,
    actor_id        UUID,
    payload_json    JSONB,
    created_at      TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_tally_order_events_order_id
    ON tally.order_events(order_id);

-- ==========================================================
--  COMMENTS
-- ==========================================================
COMMENT ON SCHEMA tally IS 'Tally Schema — Mobile Menu Webapp v1.0';

-- ==========================================================
--  END OF MIGRATION
-- ==========================================================
