-- BitPlus schema. Idempotent: runs on every startup.

CREATE TABLE IF NOT EXISTS users (
    id                 BIGSERIAL PRIMARY KEY,
    phone              TEXT NOT NULL UNIQUE,
    pin_hash           TEXT NOT NULL,
    full_name          TEXT NOT NULL,
    email              TEXT NOT NULL DEFAULT '',
    role               TEXT NOT NULL DEFAULT 'customer' CHECK (role IN ('customer', 'admin')),
    enabled            BOOLEAN NOT NULL DEFAULT TRUE,
    gender             TEXT NOT NULL DEFAULT '',
    bio                TEXT NOT NULL DEFAULT '',
    profile_image      TEXT NOT NULL DEFAULT '',
    fcm_token          TEXT NOT NULL DEFAULT '',
    evc_number         TEXT NOT NULL DEFAULT '',
    edahab_number      TEXT NOT NULL DEFAULT '',
    usdt_token         TEXT NOT NULL DEFAULT '',
    salaam_account     TEXT NOT NULL DEFAULT '',
    dahabshiil_account TEXT NOT NULL DEFAULT '',
    failed_logins      INT NOT NULL DEFAULT 0,
    locked_until       TIMESTAMPTZ,
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Single-row application settings (was the "BitPlus Config" single doctype).
CREATE TABLE IF NOT EXISTS config (
    id                        INT PRIMARY KEY DEFAULT 1 CHECK (id = 1),
    app_title                 TEXT NOT NULL DEFAULT 'BitPlus',
    app_subtitle              TEXT NOT NULL DEFAULT 'USD ⇄ USDT Exchange',
    app_version               TEXT NOT NULL DEFAULT 'v1.0.0',
    salaam_account_number     TEXT NOT NULL DEFAULT '',
    evc_number                TEXT NOT NULL DEFAULT '',
    merchantuid               TEXT NOT NULL DEFAULT '',
    apiuserid                 TEXT NOT NULL DEFAULT '',
    apikey                    TEXT NOT NULL DEFAULT '',
    dahabshiil_account_number TEXT NOT NULL DEFAULT '',
    edahab_number             TEXT NOT NULL DEFAULT '',
    usdt_token                TEXT NOT NULL DEFAULT '',
    network                   TEXT NOT NULL DEFAULT '',
    notification_email        TEXT NOT NULL DEFAULT '',
    contact_number            TEXT NOT NULL DEFAULT ''
);
INSERT INTO config (id) VALUES (1) ON CONFLICT DO NOTHING;

-- rate / broker_rate are percentages (0-100).
CREATE TABLE IF NOT EXISTS exchange_rates (
    currency    TEXT PRIMARY KEY,
    rate        NUMERIC(7, 4) NOT NULL DEFAULT 0 CHECK (rate >= 0 AND rate <= 100),
    broker_rate NUMERIC(7, 4) NOT NULL DEFAULT 0 CHECK (broker_rate >= 0 AND broker_rate <= 100),
    description TEXT NOT NULL DEFAULT ''
);

CREATE TABLE IF NOT EXISTS payment_gateways (
    id            BIGSERIAL PRIMARY KEY,
    gateway       TEXT NOT NULL,
    logo          TEXT NOT NULL DEFAULT '',
    number        TEXT NOT NULL DEFAULT '',
    manual_script TEXT NOT NULL DEFAULT '',
    payment_type  TEXT NOT NULL DEFAULT 'USD' CHECK (payment_type IN ('USD', 'USDT')),
    enabled       BOOLEAN NOT NULL DEFAULT TRUE
);

CREATE TABLE IF NOT EXISTS account_types (
    type        TEXT PRIMARY KEY,
    description TEXT NOT NULL DEFAULT ''
);

-- name = "{account_name} - {currency}", same as the Frappe naming rule.
CREATE TABLE IF NOT EXISTS accounts (
    id             BIGSERIAL PRIMARY KEY,
    name           TEXT NOT NULL UNIQUE,
    account_name   TEXT NOT NULL,
    account_type   TEXT NOT NULL REFERENCES account_types (type),
    account_number TEXT NOT NULL DEFAULT '',
    currency       TEXT NOT NULL CHECK (currency IN ('USD', 'USDT')),
    network        TEXT NOT NULL DEFAULT '',
    status         TEXT NOT NULL DEFAULT 'Active' CHECK (status IN ('Active', 'Inactive', 'Suspended')),
    balance        NUMERIC(18, 2) NOT NULL DEFAULT 0 CHECK (balance >= 0),
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE SEQUENCE IF NOT EXISTS bit_transaction_code_seq;
CREATE SEQUENCE IF NOT EXISTS account_transaction_code_seq;

CREATE TABLE IF NOT EXISTS bit_transactions (
    id                 BIGSERIAL PRIMARY KEY,
    code               TEXT NOT NULL UNIQUE
                       DEFAULT 'BTR-' || to_char(now(), 'DD-MM-YY') || '-' || lpad(nextval('bit_transaction_code_seq')::text, 4, '0'),
    user_id            BIGINT NOT NULL REFERENCES users (id),
    full_name          TEXT NOT NULL DEFAULT '',
    number             TEXT NOT NULL DEFAULT '',
    from_exchange      TEXT NOT NULL REFERENCES exchange_rates (currency),
    to_exchange        TEXT NOT NULL REFERENCES exchange_rates (currency),
    amount             NUMERIC(18, 2) NOT NULL CHECK (amount > 0),
    rate               NUMERIC(7, 4) NOT NULL,
    broker_rate        NUMERIC(7, 4) NOT NULL,
    service_fee        NUMERIC(18, 2) NOT NULL,
    broker_fee         NUMERIC(18, 2) NOT NULL,
    balance            NUMERIC(18, 2) NOT NULL,
    from_name          TEXT NOT NULL,
    from_number        TEXT NOT NULL,
    from_network       TEXT NOT NULL DEFAULT '',
    to_name            TEXT NOT NULL,
    to_number          TEXT NOT NULL,
    to_network         TEXT NOT NULL DEFAULT '',
    payment_gateway_id BIGINT REFERENCES payment_gateways (id) ON DELETE SET NULL,
    gateway_name       TEXT NOT NULL DEFAULT '',
    gateway_number     TEXT NOT NULL DEFAULT '',
    manual_script      TEXT NOT NULL DEFAULT '',
    logo               TEXT NOT NULL DEFAULT '',
    payment_type       TEXT NOT NULL DEFAULT 'USD' CHECK (payment_type IN ('USD', 'USDT')),
    exchange_status    TEXT NOT NULL DEFAULT 'Pending' CHECK (exchange_status IN (
                           'Pending', 'Payment Verification', 'Processing', 'Completed',
                           'Failed', 'Canceled', 'Refunded', 'Disputed', 'Blocked')),
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at         TIMESTAMPTZ NOT NULL DEFAULT now(),
    CHECK (from_exchange <> to_exchange)
);
CREATE INDEX IF NOT EXISTS bit_transactions_user_idx ON bit_transactions (user_id, created_at DESC);
CREATE INDEX IF NOT EXISTS bit_transactions_status_idx ON bit_transactions (exchange_status);

CREATE TABLE IF NOT EXISTS bit_transaction_history (
    id                 BIGSERIAL PRIMARY KEY,
    transaction_id     BIGINT NOT NULL REFERENCES bit_transactions (id) ON DELETE CASCADE,
    previous_status    TEXT NOT NULL DEFAULT '',
    status             TEXT NOT NULL,
    send_notification  BOOLEAN NOT NULL DEFAULT FALSE,
    notification_title TEXT NOT NULL DEFAULT '',
    notification_text  TEXT NOT NULL DEFAULT '',
    created_by         BIGINT REFERENCES users (id),
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS bit_transaction_history_tx_idx ON bit_transaction_history (transaction_id, id);

CREATE TABLE IF NOT EXISTS notifications (
    id             BIGSERIAL PRIMARY KEY,
    user_id        BIGINT NOT NULL REFERENCES users (id) ON DELETE CASCADE,
    transaction_id BIGINT REFERENCES bit_transactions (id) ON DELETE CASCADE,
    title          TEXT NOT NULL,
    body           TEXT NOT NULL,
    seen           BOOLEAN NOT NULL DEFAULT FALSE,
    created_at     TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS notifications_user_idx ON notifications (user_id, id DESC);

-- Account movements. Append-only: a cancellation posts a reversing row
-- (reverses_id) and stamps canceled_at on the original instead of deleting.
CREATE TABLE IF NOT EXISTS account_transactions (
    id                 BIGSERIAL PRIMARY KEY,
    code               TEXT NOT NULL UNIQUE
                       DEFAULT 'ATR-' || lpad(nextval('account_transaction_code_seq')::text, 6, '0'),
    account_id         BIGINT NOT NULL REFERENCES accounts (id),
    type               TEXT NOT NULL CHECK (type IN ('Deposit', 'Withdraw')),
    amount             NUMERIC(18, 2) NOT NULL CHECK (amount > 0),
    balance            NUMERIC(18, 2) NOT NULL,
    new_balance        NUMERIC(18, 2) NOT NULL,
    remarks            TEXT NOT NULL DEFAULT '',
    bit_transaction_id BIGINT REFERENCES bit_transactions (id),
    reverses_id        BIGINT REFERENCES account_transactions (id),
    canceled_at        TIMESTAMPTZ,
    created_by         BIGINT REFERENCES users (id),
    created_at         TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS account_transactions_account_idx ON account_transactions (account_id, id DESC);
CREATE INDEX IF NOT EXISTS account_transactions_bit_idx ON account_transactions (bit_transaction_id);

CREATE TABLE IF NOT EXISTS ledger_entries (
    id                     BIGSERIAL PRIMARY KEY,
    account_transaction_id BIGINT NOT NULL REFERENCES account_transactions (id),
    account_id             BIGINT NOT NULL REFERENCES accounts (id),
    debit                  NUMERIC(18, 2) NOT NULL DEFAULT 0,
    credit                 NUMERIC(18, 2) NOT NULL DEFAULT 0,
    balance                NUMERIC(18, 2) NOT NULL,
    remarks                TEXT NOT NULL DEFAULT '',
    created_at             TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS ledger_entries_account_idx ON ledger_entries (account_id, id DESC);

-- Reference data the exchange flow depends on.
INSERT INTO exchange_rates (currency, rate, broker_rate, description) VALUES
    ('USD', 2, 10, 'Fee charged when the customer receives USD'),
    ('USDT', 2, 10, 'Fee charged when the customer receives USDT')
ON CONFLICT DO NOTHING;

INSERT INTO account_types (type, description) VALUES
    ('System', 'Internal accounts used by the exchange flow'),
    ('Wallet', 'Mobile money or crypto wallet'),
    ('Bank', 'Bank account')
ON CONFLICT DO NOTHING;

INSERT INTO accounts (name, account_name, account_type, currency)
SELECT a || ' - ' || c, a, 'System', c
FROM unnest(ARRAY['User Transaction Account', 'Fee Collection Account', 'Broker Account']) AS a,
     unnest(ARRAY['USD', 'USDT']) AS c
ON CONFLICT DO NOTHING;

-- ---- later additions (kept idempotent so existing databases upgrade in place) ----

-- Frappe-style API credentials used by the mobile app ("Authorization: token key:secret").
ALTER TABLE users ADD COLUMN IF NOT EXISTS api_key TEXT UNIQUE;
ALTER TABLE users ADD COLUMN IF NOT EXISTS api_secret_hash TEXT NOT NULL DEFAULT '';

-- The mobile app marks history entries as read (Bit Transaction History.seen).
ALTER TABLE bit_transaction_history ADD COLUMN IF NOT EXISTS seen BOOLEAN NOT NULL DEFAULT FALSE;

-- How a gateway collects money: 'manual' (customer pays, staff verify) or
-- 'waafi' (the server sends a WaafiPay prompt to the customer's phone).
ALTER TABLE payment_gateways ADD COLUMN IF NOT EXISTS provider TEXT NOT NULL DEFAULT 'manual'
    CHECK (provider IN ('manual', 'waafi'));

-- One row per attempt to collect a customer's payment through a provider.
-- UNKNOWN = the provider call ended without a clear answer (timeout, network);
-- staff must check the merchant account and resolve it by hand.
CREATE TABLE IF NOT EXISTS payments (
    id                      BIGSERIAL PRIMARY KEY,
    bit_transaction_id      BIGINT NOT NULL REFERENCES bit_transactions (id),
    provider                TEXT NOT NULL DEFAULT 'waafi',
    reference_id            TEXT NOT NULL UNIQUE,
    payer_account           TEXT NOT NULL,
    amount                  NUMERIC(18, 2) NOT NULL CHECK (amount > 0),
    currency                TEXT NOT NULL,
    state                   TEXT NOT NULL DEFAULT 'PENDING' CHECK (state IN ('PENDING', 'APPROVED', 'FAILED', 'UNKNOWN')),
    provider_transaction_id TEXT NOT NULL DEFAULT '',
    response_code           TEXT NOT NULL DEFAULT '',
    message                 TEXT NOT NULL DEFAULT '',
    resolved_by             BIGINT REFERENCES users (id),
    created_at              TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at              TIMESTAMPTZ NOT NULL DEFAULT now()
);
-- At most one live attempt per transaction: this is what prevents charging a customer twice.
CREATE UNIQUE INDEX IF NOT EXISTS payments_one_open_per_tx
    ON payments (bit_transaction_id) WHERE state IN ('PENDING', 'APPROVED', 'UNKNOWN');
