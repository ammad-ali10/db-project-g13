# FitVerse Phase 7

After completing Phase 6, run from the project root using PostgreSQL 16:

```sh
psql -X -v ON_ERROR_STOP=1 -d fitverse -f Phase-07/00_run_all.sql
```

Run the role isolation demonstration as the database owner with CREATEROLE privileges and permission to SET ROLE to the test role:

```sh
psql -X -v ON_ERROR_STOP=1 -d fitverse -f Phase-07/05_security_demo.sql
```
