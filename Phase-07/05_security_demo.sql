-- NOLOGIN role isolation test: verifies restricted directory access without base-table access.
-- Execute as the database owner with CREATEROLE privileges.
DO $$ BEGIN
 IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname='fitverse_phase7_reader') THEN
  CREATE ROLE fitverse_phase7_reader NOLOGIN;
 END IF;
END $$;
GRANT USAGE ON SCHEMA public TO fitverse_phase7_reader;
REVOKE ALL ON users, sleep_records, daily_biometrics FROM fitverse_phase7_reader;
GRANT SELECT ON v_public_athletes TO fitverse_phase7_reader;
SELECT has_table_privilege('fitverse_phase7_reader','v_public_athletes','SELECT') AS can_read_directory,
       has_table_privilege('fitverse_phase7_reader','users','SELECT') AS can_read_private_users,
       has_table_privilege('fitverse_phase7_reader','sleep_records','SELECT') AS can_read_private_sleep;
-- Expected: true, false, false (assuming no inherited privileges outside this demo).
SET ROLE fitverse_phase7_reader;
SELECT * FROM v_public_athletes ORDER BY user_id LIMIT 5;
RESET ROLE;
