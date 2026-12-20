-- Run via psql -d fitverse -f run_all.sql from the project root.
-- WARNING: rebuilds FitVerse tables and drops associated views/data.
\set ON_ERROR_STOP on
\ir Phase-06/01_schema.sql
\ir Phase-06/02_sample_data.sql
\ir Phase-06/03_verify.sql
\ir Phase-06/04_constraint_tests.sql
\ir Phase-07/00_run_all.sql
