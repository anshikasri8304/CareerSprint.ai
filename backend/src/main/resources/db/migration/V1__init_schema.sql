-- Users
CREATE TABLE users (
    id            BIGSERIAL PRIMARY KEY,
    email         VARCHAR(255) NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    name          VARCHAR(100) NOT NULL,
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT now()
);

-- A logged rejection. The (user_id, idempotency_key) unique constraint makes
-- duplicate submissions (double-click, network retry) safe.
CREATE TABLE rejections (
    id              BIGSERIAL PRIMARY KEY,
    user_id         BIGINT       NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    company         VARCHAR(150) NOT NULL,
    role            VARCHAR(150) NOT NULL,
    stage           VARCHAR(50)  NOT NULL,   -- e.g. RESUME_SCREEN, OA, TECHNICAL, SYSTEM_DESIGN, HR
    notes           TEXT,
    jd_text         TEXT,
    status          VARCHAR(20)  NOT NULL DEFAULT 'PENDING',  -- PENDING, ANALYZED, FAILED
    idempotency_key VARCHAR(100) NOT NULL,
    created_at      TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT uq_rejection_idem UNIQUE (user_id, idempotency_key)
);
CREATE INDEX idx_rejections_user ON rejections(user_id, created_at DESC);

-- Doubles as the transactional outbox: written in the same transaction as the
-- rejection, then picked up and pushed to the Redis stream.
CREATE TABLE analysis_jobs (
    id            BIGSERIAL PRIMARY KEY,
    rejection_id  BIGINT      NOT NULL UNIQUE REFERENCES rejections(id) ON DELETE CASCADE,
    status        VARCHAR(20) NOT NULL DEFAULT 'QUEUED',  -- QUEUED, PROCESSING, DONE, RETRY, DEAD
    attempts      INT         NOT NULL DEFAULT 0,
    last_error    TEXT,
    next_retry_at TIMESTAMPTZ,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ NOT NULL DEFAULT now()
);
CREATE INDEX idx_jobs_status ON analysis_jobs(status, next_retry_at);

-- AI output for a rejection
CREATE TABLE analyses (
    id           BIGSERIAL PRIMARY KEY,
    rejection_id BIGINT       NOT NULL UNIQUE REFERENCES rejections(id) ON DELETE CASCADE,
    summary      TEXT         NOT NULL,
    skill_gaps   JSONB        NOT NULL DEFAULT '[]'::jsonb,
    model_used   VARCHAR(100),
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now()
);

-- Follow-up tasks generated from an analysis
CREATE TABLE action_items (
    id          BIGSERIAL PRIMARY KEY,
    analysis_id BIGINT       NOT NULL REFERENCES analyses(id) ON DELETE CASCADE,
    title       VARCHAR(255) NOT NULL,
    category    VARCHAR(50),             -- DSA, SYSTEM_DESIGN, PROJECTS, COMMUNICATION, ...
    due_date    DATE,
    done        BOOLEAN      NOT NULL DEFAULT false,
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX idx_action_items_analysis ON action_items(analysis_id);
