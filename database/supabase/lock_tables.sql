-- Baywatch — re-runnable Supabase lock-down (safe to run any number of times).
-- Enables Row Level Security on every public table and removes the public API
-- roles' access. schema.sql already ran this; run it again only if Supabase's
-- Security Advisor reports "RLS disabled" on a table added by a later backend version.
BEGIN;

-- ════════════════════════════════════════════════════════════════════
--  SECURITY — keep these tables away from Supabase's public Data API.
--  Supabase exposes the public schema over its REST/GraphQL API to anyone with
--  the project's public (anon) key. The backend connects as the table owner
--  (postgres), which RLS does not restrict, so locking the API roles out
--  costs the app nothing. Same statements as lock_tables.sql (re-runnable).
-- ════════════════════════════════════════════════════════════════════
DO $$
DECLARE t record;
BEGIN
  FOR t IN SELECT tablename FROM pg_tables WHERE schemaname = 'public' LOOP
    EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', t.tablename);
  END LOOP;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'anon') THEN
    REVOKE ALL ON ALL TABLES    IN SCHEMA public FROM anon, authenticated;
    REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM anon, authenticated;
    ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON TABLES    FROM anon, authenticated;
    ALTER DEFAULT PRIVILEGES IN SCHEMA public REVOKE ALL ON SEQUENCES FROM anon, authenticated;
  END IF;
END $$;

-- Tables the backend adds in later versions get RLS automatically.
CREATE OR REPLACE FUNCTION public.bw_rls_auto_enable() RETURNS event_trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog AS $$
DECLARE cmd record;
BEGIN
  FOR cmd IN SELECT * FROM pg_event_trigger_ddl_commands()
             WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
               AND object_type IN ('table', 'partitioned table')
               AND schema_name = 'public'
  LOOP
    EXECUTE format('ALTER TABLE IF EXISTS %s ENABLE ROW LEVEL SECURITY', cmd.object_identity);
  END LOOP;
END $$;

DO $$
BEGIN
  DROP EVENT TRIGGER IF EXISTS bw_ensure_rls;
  CREATE EVENT TRIGGER bw_ensure_rls ON ddl_command_end
    WHEN TAG IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO')
    EXECUTE FUNCTION public.bw_rls_auto_enable();
EXCEPTION WHEN insufficient_privilege THEN
  RAISE NOTICE 'Could not install the RLS event trigger (no privilege). After a backend upgrade that adds tables, run database/supabase/lock_tables.sql again.';
END $$;

COMMIT;
