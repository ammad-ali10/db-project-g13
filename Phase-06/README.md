# FitVerse Phase 6

Run from the project root with PostgreSQL 16 and psql in PATH:

```sh
createdb fitverse
psql -X -v ON_ERROR_STOP=1 -d fitverse -f Phase-06/00_run_all.sql
```

The runner rebuilds the schema, loads sample data and executes the verification and constraint tests. Use a disposable database. Set PGUSER, PGHOST and PGPORT if needed.
