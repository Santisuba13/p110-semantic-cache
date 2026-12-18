-- P110 database schema (Figure 3.4)
CREATE EXTENSION IF NOT EXISTS vector;

-- Shop data: the source of truth
CREATE TABLE customers (
    id    INT PRIMARY KEY,
    name  TEXT NOT NULL,
    email TEXT NOT NULL
);

CREATE TABLE products (
    id          INT PRIMARY KEY,
    parent_id   INT REFERENCES products(id),      -- variant of
    source_id   TEXT,                             -- ABO id
    name        TEXT NOT NULL,
    brand       TEXT,
    category    TEXT,
    description TEXT,
    price       NUMERIC(10,2) NOT NULL CHECK (price >= 0),
    stock       INT NOT NULL CHECK (stock >= 0)
);

CREATE TABLE policies (
    key  TEXT PRIMARY KEY,
    text TEXT NOT NULL
);

CREATE TABLE orders (
    id           INT PRIMARY KEY,
    customer_id  INT NOT NULL REFERENCES customers(id),
    status       TEXT NOT NULL,
    created_at   TIMESTAMP NOT NULL,
    delivered_at TIMESTAMP
);

CREATE TABLE order_items (
    order_id   INT REFERENCES orders(id),
    product_id INT REFERENCES products(id),
    quantity   INT NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(10,2) NOT NULL,
    PRIMARY KEY (order_id, product_id)
);

-- Cache layer
CREATE TABLE fact_versions (
    fact_key   TEXT PRIMARY KEY,                  -- e.g. product:12:price
    version    INT NOT NULL DEFAULT 1,
    updated_at TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE cache_entries (
    id            BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    strategy      TEXT NOT NULL,
    question_type TEXT NOT NULL,
    entity_key    TEXT,
    customer_id   INT REFERENCES customers(id),   -- null if shared
    question      TEXT NOT NULL,
    embedding     VECTOR(384),
    answer        TEXT NOT NULL,
    fact_versions JSONB NOT NULL,
    expires_at    TIMESTAMP NOT NULL,
    created_at    TIMESTAMP NOT NULL DEFAULT now()
);
CREATE INDEX cache_entries_facts ON cache_entries USING GIN (fact_versions);

-- Experiments
CREATE TABLE runs (
    run_id      INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    strategy    TEXT NOT NULL,
    seed        INT NOT NULL,
    repeat_rate NUMERIC,
    change_rate NUMERIC,
    llm_model   TEXT,
    threshold   NUMERIC,
    settings    JSONB,                            -- safeguards on/off
    git_commit  TEXT,
    started_at  TIMESTAMP NOT NULL DEFAULT now()
);

CREATE TABLE request_log (
    id              BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    run_id          INT NOT NULL REFERENCES runs(run_id),
    customer_id     INT NOT NULL REFERENCES customers(id),
    served_entry_id BIGINT,                       -- no FK: entries are deleted
    seq             INT,
    query_id        TEXT,
    question_type   TEXT,
    is_personal     BOOLEAN,
    hit             BOOLEAN,
    bypassed        BOOLEAN,
    answer          TEXT,
    t_embed_ms      NUMERIC,
    t_lookup_ms     NUMERIC,
    t_validate_ms   NUMERIC,
    t_llm_ms        NUMERIC,
    t_store_ms      NUMERIC,
    t_total_ms      NUMERIC,
    tokens_in       INT,
    tokens_out      INT,
    cost_gbp        NUMERIC,
    label           TEXT CHECK (label IN ('correct','wrong','stale')),
    leaked          BOOLEAN,
    needs_review    BOOLEAN
);
