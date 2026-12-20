# FitVerse — Group 13 | Submission through Phase 7

**Muhammad Ammad Ali (BCSF25M022) and Muhammad Kamil (BCSF25M044)**  
Repository: https://github.com/ammad-ali10/db-project-g13/  
Target DBMS: PostgreSQL 16+ (verified locally on PostgreSQL 18.6). Application track: SQL/CLI.

FitVerse is our unified multi-sport activity and competition database. We track gym, running and football activities, team memberships, competition entries, personal records and daily wearable observations using synthetic sample data.

## Deliverables

- Phases 1–5: proposal, requirements, entity model, Crow's Foot ERD, relational mapping, functional dependencies and normalization proofs.
- Phase 6: 15 tables, 20,535 sample rows, 20 foreign keys, 15 primary keys, 7 UNIQUE constraints, 39 CHECK constraints, data dictionary and 32 negative constraint tests.
- Phase 7: 23 analytical queries, 6 views, 2 B-tree indexes with before/after EXPLAIN plans, and 10 consistency checks.
- AI usage log, changelog, native psql execution transcripts, and terminal screenshots.

## Install and run

Install PostgreSQL 16 and add its bin directory (including psql and createdb) to PATH. From the project root, using a database account with the required privileges:

```sh
createdb fitverse
psql -X -v ON_ERROR_STOP=1 -d fitverse -f run_all.sql
```

Set PGUSER, PGHOST and PGPORT as needed for the connection. The runner rebuilds the project tables and drops dependent views and existing FitVerse data. The optional security demonstration requires the database owner with CREATEROLE privileges and permission to SET ROLE to the test role (for example, the postgres account on a dedicated project instance):

```sh
psql -X -v ON_ERROR_STOP=1 -d fitverse -f Phase-07/05_security_demo.sql
```

## Execution evidence

Native PostgreSQL 18.6 `psql` execution transcripts are stored in `Phase-06/Evidence/` and `Phase-07/Evidence/`, with matching terminal screenshots in `Screenshots/`. All 15 tables, 20,535 rows, 32 negative constraint tests, 12 Phase 6 business-rule checks, 23 Phase 7 queries, 6 views, 2 before/after index plans, 10 consistency checks, and the role-isolation security test passed with zero errors.

## Design decisions

- We use a CompetitionMetrics catalog to determine sport and sort direction. A fastest-run event requires a specific route; other events do not.
- NULL scores mean no qualifying performance, while zero is a valid measured result.
- The generated wake-up date stays consistent with wake_time and supports daily joins and uniqueness.
- Live views compute competition ranks and personal records from activity data. Cached scores and records will receive transactional refresh in Phase 8.
- Phase 8 will cover procedures, triggers, transaction/concurrency controls, detailed roles, backup and recovery.
