CREATE TABLE IF NOT EXISTS session (
    id          UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
    status      VARCHAR      NOT NULL DEFAULT 'active',
    input       TEXT         NOT NULL,
    output      TEXT         NOT NULL DEFAULT '',
    iterations  INT          NOT NULL DEFAULT 0,
    provider_id UUID         NOT NULL REFERENCES source(id),
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);
