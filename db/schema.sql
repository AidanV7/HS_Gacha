BEGIN;

-- ACCOUNTS

CREATE TABLE users (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    username VARCHAR(32) NOT NULL,
    passwd TEXT NOT NULL,
    creation_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    avatar TEXT,
    faygo BIGINT NOT NULL DEFAULT 0 CHECK (faygo >= 0),
    grist BIGINT NOT NULL DEFAULT 0 CHECK (grist >= 0)
);

CREATE UNIQUE INDEX users_username_lower_uq
ON users (LOWER(username));


-- AUTH SESSIONS

CREATE TABLE sessions (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    user_id BIGINT NOT NULL
        REFERENCES users(id) ON DELETE CASCADE,

    token_hash BYTEA NOT NULL UNIQUE,

    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    expires_at TIMESTAMPTZ NOT NULL,
    revoked_at TIMESTAMPTZ,
    last_seen_at TIMESTAMPTZ,

    CHECK (expires_at > created_at)
);

CREATE INDEX sessions_user_id_idx
ON sessions(user_id);

CREATE INDEX sessions_expiry_idx
ON sessions(expires_at)
WHERE revoked_at IS NULL;


-- CHARACTER TEMPLATES

CREATE TABLE chars (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    name VARCHAR(80) NOT NULL UNIQUE,

    hp NUMERIC(12, 3) NOT NULL CHECK (hp >= 0),
    atk NUMERIC(12, 3) NOT NULL CHECK (atk >= 0),

    atk_type VARCHAR(24) NOT NULL,
    weaponkind VARCHAR(24) NOT NULL,

    speed INTEGER NOT NULL CHECK (speed >= 0),

    skill1 TEXT,
    skill2 TEXT,

    crit_chance NUMERIC(7, 6) NOT NULL DEFAULT 0
        CHECK (crit_chance BETWEEN 0 AND 1),

    aspect VARCHAR(32) NOT NULL,
    "class" VARCHAR(32) NOT NULL
);


-- ENEMY TEMPLATES

CREATE TABLE enemies (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    name VARCHAR(80) NOT NULL UNIQUE,

    hp NUMERIC(12, 3) NOT NULL CHECK (hp >= 0),
    atk NUMERIC(12, 3) NOT NULL CHECK (atk >= 0),

    atk_type VARCHAR(24) NOT NULL,
    weaponkind VARCHAR(24) NOT NULL,

    speed INTEGER NOT NULL CHECK (speed >= 0),

    skill1 TEXT,
    skill2 TEXT,

    crit_chance NUMERIC(7, 6) NOT NULL DEFAULT 0
        CHECK (crit_chance BETWEEN 0 AND 1),

    aspect VARCHAR(32) NOT NULL,
    "class" VARCHAR(32) NOT NULL
);


-- ITEM TEMPLATES

CREATE TABLE items (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    type VARCHAR(32) NOT NULL,
    name VARCHAR(80) NOT NULL,

    UNIQUE (type, name)
);


-- PLAYER-OWNED CHARACTER INSTANCES

CREATE TABLE player_chars (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    user_id BIGINT NOT NULL
        REFERENCES users(id) ON DELETE CASCADE,

    char_id BIGINT NOT NULL
        REFERENCES chars(id) ON DELETE RESTRICT,

    level INTEGER NOT NULL DEFAULT 1
        CHECK (level >= 1),

    experience BIGINT NOT NULL DEFAULT 0
        CHECK (experience >= 0),

    hp NUMERIC(12, 3) NOT NULL CHECK (hp >= 0),
    atk NUMERIC(12, 3) NOT NULL CHECK (atk >= 0),
    speed INTEGER NOT NULL CHECK (speed >= 0),

    crit_chance NUMERIC(7, 6) NOT NULL
        CHECK (crit_chance BETWEEN 0 AND 1),

    obtained_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX player_chars_owner_idx
ON player_chars(user_id);

CREATE INDEX player_chars_template_idx
ON player_chars(char_id);


-- PLAYER-OWNED ITEM INSTANCES

CREATE TABLE player_items (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    user_id BIGINT NOT NULL
        REFERENCES users(id) ON DELETE CASCADE,

    item_id BIGINT NOT NULL
        REFERENCES items(id) ON DELETE RESTRICT,

    quantity INTEGER NOT NULL DEFAULT 1
        CHECK (quantity > 0),

    UNIQUE (user_id, item_id)
);

CREATE INDEX player_items_owner_idx
ON player_items(user_id);


-- TRACKERS

CREATE TABLE trackers (
    id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    user_id BIGINT NOT NULL
        REFERENCES users(id) ON DELETE CASCADE,

    tracker_key VARCHAR(64) NOT NULL,

    tracker_description TEXT,

    times_activated BIGINT NOT NULL DEFAULT 0 CHECK (times_activated >= 0),

    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    UNIQUE (user_id, tracker_key)
);

CREATE INDEX trackers_owner_idx
ON trackers(user_id);

COMMIT;