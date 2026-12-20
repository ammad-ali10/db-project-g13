-- FitVerse | Phase 6 | 00_run_all.sql
-- Runs the full Phase 6 suite on a clean database (Windows, macOS, Linux).
-- From the Phase-06 folder:
--   createdb fitverse
--   psql -d fitverse -f 00_run_all.sql
\set ON_ERROR_STOP on
\echo '>>> 01_schema.sql: creating 15 tables'
\set QUIET on
\ir 01_schema.sql
\set QUIET off
\echo '>>> 02_sample_data.sql: loading sample data'
\set QUIET on
\ir 02_sample_data.sql
\set QUIET off
\echo '>>> 03_verify.sql: row counts and data-quality checks'
\ir 03_verify.sql
\echo '>>> 04_constraint_tests.sql: bad data must be rejected'
\ir 04_constraint_tests.sql
\echo '>>> Done: no errors.'