# FitVerse | Phase 1: Project proposal
**Group 13 — Muhammad Ammad Ali (BCSF25M022), Muhammad Kamil (BCSF25M044)**

**Repository:** https://github.com/ammad-ali10/db-project-g13/  
**DBMS:** PostgreSQL | **Application track:** No; SQL/CLI demonstration.

## Problem and objective
Multi-sport athletes often keep gym sets, running times, football statistics and wearable records in separate places. This makes it difficult to compare historical logs and administer transparent competitions. FitVerse consolidates those datasets, standardizes reference catalogs and provides date-aware analytical queries. The system models competition eligibility, capacity, registration deadlines and scoring; fastest-time challenges use a single standardized route, and tied scores receive the same rank.

## Stakeholders and responsibilities
- Athletes record activities and enter competitions; captains manage team rosters; organizers define challenges; analysts query approved reports; administrators maintain catalogs and access.
- Ammad: modeling, implementation and architecture. Kamil: requirements, normalization, QA and documentation. Both share query development and defend the whole database.

## Originality and feasibility
FitVerse combines three sport-specific activity types with a self-referencing exercise hierarchy and structured records, not a generic booking or inventory database. Cross-domain queries support descriptive analysis; no medical diagnosis, payment, real GPS tracking or external application is included. Synthetic sample data protects privacy.

## Three example analytical questions
1. What are the fair competition standings, including tied and unranked participants?
2. How do recorded running paces differ across same-date sleep-log categories?
3. What are the direct and indirect variations of a base exercise and their recorded activity totals?

## Entity inventory (15 relations after normalization)
| Core entities | Supporting entities |
|---|---|
| Users; Teams; Activities; Routes | TeamMembers; RunDetails; FootballStats |
| Exercises; SleepRecords; DailyBiometrics | WorkoutSets; PersonalRecords |
| Competitions; CompetitionMetrics | CompetitionEntries |

Relationships include 1:N user/activity, 1:1 activity/run-detail or football-stat, M:N membership/registration, weak workout sets and recursive exercise variations. Constraints enforce validity and uniqueness; Phase 8 adds triggers, procedures and concurrent-write controls to enforce inter-row rules. Phase 7 supplies live reporting views, analytical queries and indexes. The group will log AI assistance and understand all code.
