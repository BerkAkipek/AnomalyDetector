CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

CREATE TABLE IF NOT EXISTS source (
    id          UUID         PRIMARY KEY DEFAULT uuid_generate_v4(),
    name        VARCHAR      NOT NULL,
    model       VARCHAR      NOT NULL,
    base_url    TEXT         NOT NULL,
    api_key     TEXT         NOT NULL,
    max_tokens  INT          NOT NULL DEFAULT 4096,
    temperature FLOAT        NOT NULL DEFAULT 0.7,
    is_default  BOOLEAN      NOT NULL DEFAULT false,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    updated_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);
