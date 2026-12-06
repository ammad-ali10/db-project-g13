# FitVerse Phase 6: Physical Database and Sample Data

**Group 13 — FitVerse** | Muhammad Ammad Ali (`BCSF25M022`), Muhammad Kamil (`BCSF25M044`)
**DBMS:** PostgreSQL 16 (compatible with Windows, macOS, and Linux). 14 tables, 18 foreign keys, 7 unique constraints, 42 CHECK constraints, 74 NOT NULL columns, and 9 DEFAULT values.

## Run on a Clean Database (No Manual Fixes)

From inside the `Phase-06` folder:

```bash
createdb fitverse
psql -d fitverse -f 00_run_all.sql