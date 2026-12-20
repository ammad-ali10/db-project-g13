-- psql runner; execute from Phase-07 after Phase-06.
\set ON_ERROR_STOP on
\echo '>>> Phase 7: reusable views'
\ir 01_views.sql
\echo '>>> Phase 7: twenty-three queries'
\ir 02_queries.sql
\echo '>>> Phase 7: before/after query plans'
\ir 03_indexes.sql
\echo '>>> Phase 7: validation and view previews'
\ir 04_verify.sql
