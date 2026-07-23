-- =====================================================================
--  Q4(e) and Q4(i) - database schema
--  Runs automatically on first start of the postgres container.
-- =====================================================================

-- (e) Corpus of commonly used passwords, loaded from the NCSC list
--     published in SecLists (100k-most-used-passwords-NCSC.txt).
CREATE TABLE common_passwords (
    password TEXT NOT NULL
);

COPY common_passwords (password)
    FROM '/docker-entrypoint-initdb.d/100k-most-used-passwords-NCSC.txt';

CREATE INDEX common_passwords_password_idx ON common_passwords (password);

-- (i) Account log. Username and creation time only - no password is stored.
CREATE TABLE "2402540" (
    id         SERIAL PRIMARY KEY,
    username   TEXT NOT NULL UNIQUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Q1 account, kept so the credentials from Q1 still resolve to a real user.
INSERT INTO "2402540" (username) VALUES ('admin');
