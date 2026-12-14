\set ON_ERROR_STOP on

BEGIN;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 's2_reader') THEN
        CREATE ROLE s2_reader
            NOLOGIN
            NOSUPERUSER
            NOCREATEDB
            NOCREATEROLE
            NOINHERIT
            NOREPLICATION
            NOBYPASSRLS;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 's2_editor') THEN
        CREATE ROLE s2_editor
            NOLOGIN
            NOSUPERUSER
            NOCREATEDB
            NOCREATEROLE
            NOINHERIT
            NOREPLICATION
            NOBYPASSRLS;
    END IF;
END $$;

ALTER ROLE s2_reader
    NOLOGIN
    NOSUPERUSER
    NOCREATEDB
    NOCREATEROLE
    NOINHERIT
    NOREPLICATION
    NOBYPASSRLS;

ALTER ROLE s2_editor
    NOLOGIN
    NOSUPERUSER
    NOCREATEDB
    NOCREATEROLE
    NOINHERIT
    NOREPLICATION
    NOBYPASSRLS;

REVOKE ALL PRIVILEGES ON SCHEMA s2_sp FROM s2_reader, s2_editor;
REVOKE ALL PRIVILEGES ON TABLE s2_sp.work_orders FROM s2_reader, s2_editor;

GRANT USAGE ON SCHEMA s2_sp TO s2_reader, s2_editor;

GRANT SELECT ON TABLE s2_sp.work_orders TO s2_reader;

GRANT SELECT, INSERT, UPDATE ON TABLE s2_sp.work_orders TO s2_editor;

COMMIT;