# FitVerse: Requirements Document (SRS-lite), Phase 2

**Members:** Muhammad Ammad Ali (BCSF25M022), Muhammad Kamil (BCSF25M044)\
**Repository:** https://github.com/ammad-ali10/db-project-g13/  **DBMS:** PostgreSQL

## 1. Introduction

### 1.1 Purpose
This document states what data FitVerse must store, which rules the database must enforce (Phase 6 declarative constraints, Phase 7 reporting, Phase 8 procedural enforcement), and which questions it must answer. It serves as the foundation for the conceptual model (Phase 3), the Crow's Foot ERD (Phase 4), the relational schema (Phase 5), and all subsequent implementation and testing phases.

### 1.2 Scope
FitVerse stores athlete profiles, teams and rosters, nightly smartwatch sleep stages, independent daily biometrics, standardized outdoor running routes, a hierarchical gym exercise catalog, unified multi-sport activity logs (`GYM`, `RUN`, `FOOTBALL`), sport-specific performance details, a personal-record cache planned for automatic Phase 8 maintenance, and rule-enforced competitions with tie-aware leaderboards. It produces cross-domain reports on sleep-versus-running pace, recursive exercise variation progression, personal records, team football output, and competition standings.

Out of scope: live GPS route plotting, direct Bluetooth smartwatch syncing, medical diagnostics, calorie or meal tracking, payment processing, real-time notifications, social chat feeds, and a production-grade web or mobile interface.

### 1.3 Definitions

| Term | Meaning |
|---|---|
| Activity | A single logged athletic session (`GYM`, `RUN`, or `FOOTBALL`) stored in `ACTIVITIES` |
| Sport subtype | The sport-specific detail table (`WORKOUT_SETS`, `RUN_DETAILS`, or `FOOTBALL_STATS`) linked to an activity |
| Personal Record (PR) | An athlete's highest verified `weight_kg` lifted for a specific exercise |
| Sleep stages | Nightly breakdown of actual sleep into Light, Deep, and REM minutes from a smartwatch |
| Time in bed | Total elapsed minutes between `bedtime` and `wake_time` (always at least total sleep minutes) |
| Sleep quality score | A project-defined 0–100 reporting metric derived from logged sleep minutes and restorative-stage share. |
| Verified score | A competition entry's score computed directly from qualifying logged activities within the competition window |
| Tie-aware rank | Standard competition ranking (`1, 1, 3`) where tied scores share a rank and the next rank is skipped |

### 1.4 Intended audience
Course instructor and TA, the two group members, and anyone building a reporting or application layer on top of the PostgreSQL database.

### 1.5 Problem statement and objectives
Multi-sport student athletes typically track gym lifts in notes apps, running times on phone stopwatches, sleep inside smartwatch apps, and football stats in group chats. Because these records stay isolated, athletes cannot measure how recovery affects performance, track progression across exercise variations, or run fair challenges without manual disputes. FitVerse's objectives are:

1. Unified multi-sport tracking: store gym sets, outdoor runs, and football matches under one consistent activity log while enforcing strict sport-subtype integrity.
2. Verified recovery modeling: record nightly sleep stages and daily vitals separately, deriving total sleep and sleep quality without redundant columns.
3. Keep each athlete's personal records synchronized whenever a heavier gym set is logged (live view in Phase 7; trigger-maintained cache planned for Phase 8).
4. Hierarchical exercise analytics: roll up training volume and progression across base exercises and all of their variations.
5. Fair community competitions: enforce valid sport-metric combinations, deadlines, participant caps under concurrent sign-ups, verified scoring, and tie-aware rankings inside the database (declarative rules in Phase 6; locking and procedures in Phase 8).
6. Cross-domain insight: compare same-date sleep-log categories with recorded running pace; no causal inference or within-day order is asserted.

## 2. Stakeholders and User Classes

| Stakeholder | Role | Interaction with the data | Access level |
|---|---|---|---|
| Athlete (standard member) | Regular user tracking training and recovery | Inserts and updates own activities, sets, runs, match stats, sleep, biometrics, and competition entries; reads routes, exercises, teams, PRs, and leaderboards | Read/write on own activity, recovery, and entry records; read-only on reference catalogs and leaderboard views |
| Team captain / organizer | Leads a team or hosts a competition | Performs all athlete actions plus creates teams, manages team rosters, creates competitions, and triggers verified score refreshes | Athlete permissions plus insert/update on owned teams, rosters, and competitions |
| Data analyst / reviewer | Reviews trends and competition fairness | Reads recovery-vs-pace analytics, exercise roll-ups, and leaderboard summaries without modifying operational data | Read-only (`SELECT`) through approved views only |
| Platform administrator (group) | Maintains the database | Manages reference catalogs (`ROUTES`, `EXERCISES`), user accounts, database roles, backups, and integrity audits | Full |

## 3. Data Collection and Sources

| Data | Source |
|---|---|
| Athlete profiles and roles | Account registration form |
| Teams and team memberships | Team creation and roster forms managed by captains |
| Nightly sleep stages and daily biometrics | Structured wearable summary exports (abstracted from smartwatch apps such as Apple Health, Garmin, or Mi Fit) |
| Standardized running routes | Curated local route catalog maintained by administrators |
| Exercise catalog and variation hierarchy | Curated strength-training reference catalog maintained by administrators |
| Activities, workout sets, run details, football stats | Post-session activity logs submitted by athletes |
| Personal records | Planned: maintained by database triggers (Phase 8) on `WORKOUT_SETS` |
| Competitions and verified scores | Competition rules set by organizers; entry scores computed by live views (Phase 7); stored-procedure refresh planned for Phase 8 |
| Timestamps | Generated by the database (`DEFAULT now()`) |
| Seed / sample data | Realistic student-athlete training schedules, local running loops, and generated synthetic datasets |

### 3.1 Domain Input and Requirement Validation
Requirements were grounded in common multi-sport tracking workflows among university athletes who combine gym training, outdoor 5K/10K running, amateur football matches, and smartwatch sleep tracking. The following domain questions guided desk-based schema decisions. No completed interview or survey has been evidenced; actual domain feedback remains a future validation step:

1. How are gym workouts, runs, football stats, and sleep currently recorded across different apps?
2. Why do GPS distances from different phones cause disputes during casual running challenges?
3. What makes a community fitness challenge feel fair when deadlines approach or two people tie?
4. Which recovery metrics matter most when evaluating running stamina?
5. How should exercise variations (such as Incline Bench Press under Bench Press) be grouped when reviewing progress?

**Key findings applied to the design:**
- Separating sleep stages (`SLEEP_RECORDS`) from daily vitals (`DAILY_BIOMETRICS`) reflects how wearables log sleep once per night while steps and readiness update independently per day.
- Using administrator-curated standardized `ROUTES` with fixed distances avoids inconsistent GPS entries and eliminates redundant distance columns in `RUN_DETAILS`.
- Linking competition scoring directly to logged activities (`verified_score`), enforcing participant caps atomically, and applying standard competition ranking (`1, 1, 3`) removes manual score tampering and tie disputes.
- Modeling `EXERCISES` as a self-referencing hierarchy allows athletes to track both specific variations and overall base-movement volume.

## 4. Functional Requirements

| ID | Requirement | Priority |
|---|---|---|
| FR-01 | The system shall store unique athlete profiles containing full name, unique e-mail address, password hash, date of birth, role, and registration timestamp. | Must |
| FR-02 | The system shall allow a user to create a team with a unique team name, sport focus, and a registered captain, automatically adding the captain to the team roster. | Must |
| FR-03 | The system shall allow athletes to join or leave teams while recording each join date and preventing duplicate membership in the same team. | Must |
| FR-04 | The system shall record nightly sleep logs per athlete containing calendar date, bedtime, wake time, light sleep minutes, deep sleep minutes, and REM sleep minutes. | Must |
| FR-05 | The system shall derive total actual sleep minutes (`light_mins + deep_mins + rem_mins`) and compute a project-defined synthetic 0 to 100 reporting score (NULL for unmeasured sleep) without storing redundant manual totals. | Must |
| FR-06 | The system shall store independent daily biometric logs per athlete containing log date, resting heart rate, daily steps, and morning readiness score. | Must |
| FR-07 | The system shall maintain a catalog of standardized outdoor running routes with unique route names, fixed distance in kilometers, and difficulty tier (`EASY`, `MODERATE`, `HARD`). | Must |
| FR-08 | The system shall maintain a catalog of gym exercises with unique names, primary muscle group, and an optional self-referencing parent exercise. | Must |
| FR-09 | The system shall record every athletic session in a unified `ACTIVITIES` log capturing athlete, sport type (`GYM`, `RUN`, `FOOTBALL`), activity date, and positive duration in minutes. | Must |
| FR-10 | The system shall store running details (`route_id` and finish time in seconds) exclusively for `RUN` activities and derive average pace (`min/km`) from the route's fixed distance. | Must |
| FR-11 | The system shall store one or more ordered strength sets (`set_number`, `exercise_id`, `reps`, `weight_kg`) exclusively for `GYM` activities. | Must |
| FR-12 | The system shall store football match statistics (`team_id`, `goals`, `assists`, `minutes_played`) exclusively for `FOOTBALL` activities. | Must |
| FR-13 | The system shall automatically insert or update an athlete's `PERSONAL_RECORDS` entry whenever a logged or updated gym set exceeds their previous best `weight_kg` for that exercise. | Must |
| FR-14 | The system shall allow organizers to create competitions referencing a scoring metric catalog entry, a required standardized route only for fastest-time events, a registration deadline, date window and participant cap. | Must |
| FR-15 | The system shall allow athletes to register for an open competition before its registration deadline while preventing duplicate entries and enforcing `max_participants` safely under concurrent sign-ups. | Must |
| FR-16 | The system shall compute scores from qualifying activities matching sport, date window and selected route (when required). No qualifying activity produces NULL; a valid zero remains zero. Phase 7 reports live scores; Phase 8 refreshes the cached score. | Must |
| FR-17 | The system shall generate tie-aware competition leaderboards where tied participants share identical ranks and subsequent ranks are skipped (`1, 1, 3`). | Must |
| FR-18 | The system shall compare recorded running paces by same-date sleep-log categories for each athlete; this is a descriptive comparison, not a causal conclusion. | Must |
| FR-19 | The system shall support recursive hierarchy queries aggregating total volume lifted (`reps * weight_kg`) and strength progression across any base exercise and all of its variations. | Must |
| FR-20 | The system shall list each athlete's current personal records with exercise name, best weight, and date achieved. | Must |
| FR-21 | The system shall summarize team football statistics including total goals, assists, appearances, and minutes played per member. | Should |
| FR-22 | The system shall provide reusable views for live scores, leaderboards, sleep-log metrics, same-date pace analytics, live personal records and a restricted public profile directory. | Should |
| FR-23 | The system shall support keyword search over `EXERCISES` and `COMPETITIONS`, and filtering of activity history by sport type and date range. | Should |
| FR-24 | The system shall provide PostgreSQL roles with distinct permissions for administrators, captains/organizers, athletes, and read-only analysts. | Must |
| FR-25 | The system shall execute multi-step write operations atomically so any constraint or trigger failure leaves no partial data. | Must |

## 5. Data Requirements

### 5.1 What is stored and how long

| Data | Retention |
|---|---|
| Users, teams, team memberships | For the life of the platform; inactive users are soft-deactivated so historical leaderboards and team totals remain intact |
| Standardized routes and exercise catalog | Permanently; referenced by historical runs, gym sets, and personal records |
| Activities, workout sets, run details, football stats | Permanently (minimum 5 years active online) for longitudinal performance analytics |
| Sleep records and daily biometrics | Permanently for multi-season recovery analysis; eligible for time-based partitioning after 1 million rows |
| Personal records | Maintained continuously for the lifetime of each athlete's profile |
| Competitions and competition entries | Permanently so past challenge leaderboards remain auditable |

### 5.2 Expected volume and growth
Estimate for a university sports community using FitVerse (1,000 active athletes over one year):

| Table | Initial seed (Phase 6) | Year 1 estimate | Growth |
|---|---|---|---|
| `USERS` / `TEAMS` / `ROUTES` / `EXERCISES` / `COMPETITIONS` | ~110 | ~1,300 | slow, linear |
| `TEAM_MEMBERS` / `COMPETITION_ENTRIES` / `PERSONAL_RECORDS` | ~250 | ~15,000 | linear |
| `SLEEP_RECORDS` / `DAILY_BIOMETRICS` | ~400 | ~500,000 | daily per active user |
| `ACTIVITIES` / `RUN_DETAILS` / `FOOTBALL_STATS` | ~300 | ~200,000 | linear |
| `WORKOUT_SETS` | ~2,000 | ~750,000 | largest table, linear |

### 5.3 Data quality rules
- Validity: `duration_mins > 0`; `weight_kg > 0` and at most `500`; `reps` from 1 to 200; `goals >= 0`; `assists >= 0`; `minutes_played` from 1 to 130; `resting_hr` from 30 to 140; `daily_steps` from 0 to 100,000; `readiness_score` from 1 to 100; `wake_time > bedtime`; `light_mins + deep_mins + rem_mins` does not exceed elapsed time in bed; `registration_deadline <= start_date <= end_date`; valid enumerated values for `sport_type`, `difficulty`, and `sort_direction`.
- Uniqueness: user `email`; `team_name`; `route_name`; `exercise_name`; `(user_id, log_date)` in `SLEEP_RECORDS` and `DAILY_BIOMETRICS`; `(team_id, user_id)` in `TEAM_MEMBERS`; `(competition_id, user_id)` in `COMPETITION_ENTRIES`; `(activity_id, set_number)` in `WORKOUT_SETS`; `(user_id, exercise_id)` in `PERSONAL_RECORDS`.
- Completeness: primary keys, foreign keys, dates, sport types, sleep stage minutes, and competition scoring configurations are `NOT NULL`.
- Referential integrity: every foreign key references an existing parent row; sport subtypes match their parent activity's `sport_type`; deleting an `ACTIVITIES` row cascades cleanly to its dependent subtype rows; `PERSONAL_RECORDS` is documented as a controlled, trigger-maintained summary while all base tables meet BCNF under stated FDs except the generated log-date dependency documented in Phase 5.

## 6. Business Rules

| ID | Rule | Related FRs |
|---|---|---|
| BR-01 | `RUN_DETAILS` may only reference a `RUN` activity, `WORKOUT_SETS` only a `GYM` activity, and `FOOTBALL_STATS` only a `FOOTBALL` activity. | FR-09, FR-10, FR-11, FR-12 |
| BR-02 | In `SLEEP_RECORDS`, `wake_time` must be after `bedtime`, all stage minutes must be non-negative, and `light_mins + deep_mins + rem_mins` cannot exceed elapsed minutes in bed. | FR-04, FR-05 |
| BR-03 | Sleep quality score (0 to 100) is derived dynamically from actual sleep duration (up to 60 pts, peaking at 480 mins) and restorative Deep + REM share (up to 40 pts, peaking at 45%). | FR-05, FR-18 |
| BR-04 | An athlete may have at most one `SLEEP_RECORDS` row and one `DAILY_BIOMETRICS` row per calendar `log_date`. | FR-04, FR-06 |
| BR-05 | Activity and health measurements must stay within realistic physiological bounds (positive duration, weight, reps, finish time; non-negative goals/assists; valid HR, steps, and readiness ranges). | FR-06, FR-09, FR-10, FR-11, FR-12 |
| BR-06 | An exercise cannot reference itself as `parent_exercise_id`, and circular exercise parent chains are rejected. | FR-08, FR-19 |
| BR-07 | Whenever a logged or updated `WORKOUT_SETS` row has a `weight_kg` strictly greater than the athlete's stored PR for that exercise (or no PR exists), `PERSONAL_RECORDS` updates automatically. | FR-11, FR-13, FR-20 |
| BR-08 | Team names are unique, every team has a registered captain who is automatically added to `TEAM_MEMBERS`, and an athlete can join a team at most once. | FR-02, FR-03 |
| BR-09 | The metric catalog defines only four valid sport-metric-direction configurations. A competition references one metric; fastest time requires a fixed route, all other metrics have no selected route. | FR-14, FR-16, FR-17 |
| BR-10 | Competition dates must satisfy `registration_deadline <= start_date <= end_date`. | FR-14 |
| BR-11 | No athlete may register for a competition after `registration_deadline` has passed. | FR-15 |
| BR-12 | Total entries for a competition may never exceed `max_participants`, even when multiple athletes register simultaneously. | FR-15, FR-25 |
| BR-13 | One registration per athlete per competition. Scores use only qualifying activities matching sport, inclusive date window and required route; no performance is NULL; valid zero is zero. | FR-15, FR-16, FR-17 |
| BR-14 | User e-mail addresses, route names, and exercise names are unique, and `set_number` is unique within each gym activity. | FR-01, FR-07, FR-08, FR-11 |
| BR-15 | Football statistics refer to a football team and a member whose join date is on or before the activity date. Preserve historical attribution when a roster changes (Phase 8 temporal membership design). | FR-03, FR-12, FR-21 |
| BR-16 | Only an ORGANIZER or ADMIN creates a competition. | FR-14, FR-24 |
| BR-17 | PR cache refresh handles insert, update (old and new key), delete, cascade and ties; choose earliest date of maximum. | FR-13, FR-20 |

## 7. Non-Functional Requirements (Data-Focused)

| ID | Category | Requirement |
|---|---|---|
| NFR-01 | Performance | Indexed lookups (athlete activity history by date range, competition leaderboard by `competition_id`, and exercise name search) return in under 200 ms on 100,000 rows. |
| NFR-02 | Performance | Per-athlete personal record lookups execute in indexed lookup (typically O(log n) for a B-tree point lookup) via `PERSONAL_RECORDS` without scanning `WORKOUT_SETS`. |
| NFR-03 | Integrity | Business rules are enforced inside PostgreSQL rather than in an application layer. Phase 6 enforces BR-02, BR-04, BR-05, BR-09, BR-10 and BR-14 declaratively with constraints. The remaining rules (BR-01, BR-06 cycles, BR-07, BR-08 auto-membership, BR-11, BR-12, BR-15, BR-16, BR-17) are designed here and implemented with triggers and procedures in Phase 8. |
| NFR-04 | Consistency | Multi-step operations (logging an activity with its subtype; creating a team; registering for a competition) run inside a single ACID transaction that rolls back cleanly on error. |
| NFR-05 | Concurrency | Simultaneous registrations for the final competition slot serialize cleanly via row-level locking (`SELECT ... FOR UPDATE`) so `max_participants` is never exceeded. |
| NFR-06 | Security | In Phase 8 each user class will connect through a dedicated PostgreSQL role (`fitverse_admin`, `fitverse_organizer`, `fitverse_athlete`, `fitverse_analyst`) enforcing least privilege. |
| NFR-07 | Privacy | Passwords are stored strictly as salted hashes; reporting views exposed to read-only analysts exclude e-mail addresses and password hashes. |
| NFR-08 | Backup | Daily logical backups (`pg_dump`) and PostgreSQL Write-Ahead Logging (WAL) archive support recovery with a maximum RPO of 24 hours; restore is verified before the final demo. |
| NFR-09 | Availability | The database can be restored from backup to a clean PostgreSQL instance within one hour. |
| NFR-10 | Scalability | Time-series tables (`SLEEP_RECORDS`, `DAILY_BIOMETRICS`, `ACTIVITIES`) are keyed on `(user_id, date)` as an access pattern; partitioning beyond 1,000,000 rows requires reviewing unique/primary keys and foreign keys. |

## 8. Use Cases

### 8.1 Use case diagram

![Use case diagram](FitVerse_Use_Cases.png)

Team Captains and Organizers are also registered athletes and can perform all Athlete use cases.

### 8.2 Detailed use cases

**UC-01 Log multi-sport activity and auto-update personal record**

| Item | Description |
|---|---|
| Actor | Athlete |
| Precondition | Athlete exists in `USERS`; referenced `ROUTES`, `EXERCISES`, or `TEAMS` exist. |
| Main flow | 1. Athlete begins a transaction and inserts a parent row in `ACTIVITIES` (`sport_type`, `activity_date`, `duration_mins`). 2. System inserts matching detail row(s) into `WORKOUT_SETS`, `RUN_DETAILS`, or `FOOTBALL_STATS`. 3. Trigger verifies the detail table matches `ACTIVITIES.sport_type` (BR-01). 4. For `GYM` sets, an `AFTER INSERT` trigger checks `weight_kg` against `PERSONAL_RECORDS` (BR-07) and inserts or updates the PR if a new best weight was lifted. 5. Transaction commits. |
| Alternate flow | 3a. Sport subtype does not match parent `sport_type`: trigger raises an error and the transaction rolls back. 2a. Any numeric bound fails (`weight_kg <= 0`, `reps <= 0`): `CHECK` constraint rejects the insert and rolls back. |
| Postcondition | Activity and its matching subtype are persisted atomically; `PERSONAL_RECORDS` reflects the athlete's latest best lift. |

**UC-02 Log nightly sleep stages and daily biometrics**

| Item | Description |
|---|---|
| Actor | Athlete |
| Precondition | Athlete exists in `USERS`; no sleep or biometric record exists yet for this athlete on the target `log_date`. |
| Main flow | 1. Athlete inserts `log_date`, `bedtime`, `wake_time`, `light_mins`, `deep_mins`, and `rem_mins` into `SLEEP_RECORDS`. 2. System checks `wake_time > bedtime` and verifies `light_mins + deep_mins + rem_mins` does not exceed elapsed minutes in bed (BR-02). 3. Athlete inserts `log_date`, `resting_hr`, `daily_steps`, and `readiness_score` into `DAILY_BIOMETRICS`. 4. Uniqueness constraints confirm no duplicate date exists (BR-04). 5. Analytical views expose derived total sleep and 0 to 100 sleep quality score (BR-03). |
| Alternate flow | 2a. Stage sum exceeds time in bed or `wake_time <= bedtime`: `CHECK` constraint rejects the insert. 4a. Record already exists for `(user_id, log_date)`: `UNIQUE` constraint rejects the duplicate. |
| Postcondition | Validated recovery data is stored in 3NF and immediately available for sleep-vs-pace analytics. |

**UC-05 Register for a capped competition**

| Item | Description |
|---|---|
| Actor | Athlete |
| Precondition | Target competition exists in `COMPETITIONS`; athlete exists in `USERS`. |
| Main flow | 1. Athlete calls `sp_register_competition(competition_id, user_id)`. 2. Procedure starts a transaction and locks the target `COMPETITIONS` row with `SELECT ... FOR UPDATE` (BR-12). 3. System verifies the current time is on or before `registration_deadline` (BR-11). 4. System counts existing rows in `COMPETITION_ENTRIES` for that competition and verifies `count < max_participants` (BR-12). 5. System inserts a new entry row with `verified_score = NULL` and commits. |
| Alternate flow | 3a. Registration deadline has passed: procedure raises an error and rolls back. 4a. Competition is at capacity (including two concurrent sign-ups racing for the final slot): second transaction waits on the lock, observes full capacity, raises an error, and rolls back. 5a. Athlete is already registered: `UNIQUE (competition_id, user_id)` rejects the insert and rolls back. |
| Postcondition | Athlete is registered without ever exceeding `max_participants`. |

**UC-06 Compute verified scores and tie-aware leaderboard**

| Item | Description |
|---|---|
| Actor | Team captain / organizer (refresh), Athlete or Data analyst (view standings) |
| Precondition | Competition references a valid metric catalog entry and a route for fastest-run events (BR-09) and registered entries in `COMPETITION_ENTRIES`. |
| Main flow | 1. Organizer executes `sp_refresh_competition_scores(competition_id)`. 2. The Phase 8 procedure reads the metric catalog, competition date window and required route. Phase 7 views compute live scores without requiring refresh. 3. For each registered athlete, PostgreSQL aggregates qualifying logged activities within `[start_date, end_date]` (`MIN(finish_time_sec)`, `SUM(distance_km)`, `MAX(weight_kg)`, or `SUM(goals)`) and updates `verified_score` (BR-13). 4. Leaderboard view applies `RANK() OVER (PARTITION BY competition_id ORDER BY ...)` in the competition's `sort_direction`. 5. Ranked standings return with tied athletes sharing identical ranks (`1, 1, 3`). |
| Alternate flow | 3a. A registered athlete logged no qualifying activity during `[start_date, end_date]`: `verified_score` stays `NULL` and the athlete appears unranked at the bottom of the leaderboard. |
| Postcondition | All competition scores reflect verified underlying activity logs and fair tie-aware rankings are displayed. |

## 9. Assumptions, Constraints and Risks

**Assumptions**
- Standardized running routes have fixed distances curated by administrators rather than parsed from raw GPS tracks.
- Smartwatch sleep stages and daily biometrics are imported or entered as structured daily summaries rather than streamed over Bluetooth.
- Football match goals and assists are self-reported or captain-verified per match.

**Constraints**
- PostgreSQL is the sole DBMS; all core business rules must work directly in SQL and `PL/pgSQL` without an application layer or ORM hiding the database.
- Two group members working across a 10-phase semester schedule alongside concurrent coursework.

**Risks** are listed in the risk register (Section 11.4).

## 10. Traceability Matrix

Validation scenarios are defined in Appendix A. Phase 7 mapping follows below. Phase 8 will add the procedural enforcement and role tests.

| Requirement | Business rule | Entity / table | Validation scenario |
|---|---|---|---|
| FR-01 | BR-14 | `USERS` | S1, R8 |
| FR-02 | BR-08, BR-15 | `TEAMS`, `TEAM_MEMBERS` | S2, R8 |
| FR-03 | BR-08 | `TEAM_MEMBERS` | S2, R9 |
| FR-04 | BR-02, BR-04 | `SLEEP_RECORDS` | S3, R4, R5, E7 |
| FR-05 | BR-03 | `SLEEP_RECORDS` (view) | S3, E7 |
| FR-06 | BR-04, BR-05 | `DAILY_BIOMETRICS` | S4, R5, R6 |
| FR-07 | BR-14 | `ROUTES` | S5, R8 |
| FR-08 | BR-06, BR-14 | `EXERCISES` | S5, R7, R8 |
| FR-09 | BR-05 | `ACTIVITIES` | S6, S7, S9, R6, E10 |
| FR-10 | BR-01, BR-05 | `RUN_DETAILS`, `ROUTES`, `ACTIVITIES` | S6, R1, R6 |
| FR-11 | BR-01, BR-05, BR-14 | `WORKOUT_SETS`, `ACTIVITIES` | S7, R2, R6, R15 |
| FR-12 | BR-01, BR-05 | `FOOTBALL_STATS`, `ACTIVITIES`, `TEAMS` | S9, R3, R6 |
| FR-13 | BR-07, BR-17 | `WORKOUT_SETS`, `PERSONAL_RECORDS` | S7, S8, E1, E2 |
| FR-14 | BR-09, BR-10, BR-16 | `COMPETITIONS`, `COMPETITION_METRICS` | S10, R10, R11 |
| FR-15 | BR-11, BR-12, BR-13 | `COMPETITIONS`, `COMPETITION_ENTRIES` | S11, R12, R13, R14, E3 |
| FR-16 | BR-09, BR-13 | `COMPETITIONS`, `COMPETITION_ENTRIES` | S12, E5, E6 |
| FR-17 | BR-09, BR-13 | `COMPETITIONS`, `COMPETITION_ENTRIES` | S12, E5 |
| FR-18 | BR-03 | `SLEEP_RECORDS`, `RUN_DETAILS`, `ACTIVITIES` | S13, E8 |
| FR-19 | BR-06 | `EXERCISES`, `WORKOUT_SETS` | S14, E9 |
| FR-20 | BR-07 | `PERSONAL_RECORDS`, `EXERCISES` | S7, S8 |
| FR-21 | – | `TEAMS`, `TEAM_MEMBERS`, `FOOTBALL_STATS` | S15 |
| FR-22 | – | Views over all core tables | S16 |
| FR-23 | – | `EXERCISES`, `COMPETITIONS`, `ACTIVITIES` | S15 |
| FR-24 | BR-16 | All tables (roles and views) | S16, R16 |
| FR-25 | BR-01, BR-08, BR-12 | All tables (transactions) | S6, S7, E3, E4 |

## 11. Supporting Software Engineering Artifacts

### 11.1 Project plan

| Week | Phase | Muhammad Ammad Ali (`BCSF25M022`) | Muhammad Kamil (`BCSF25M044`) |
|---|---|---|---|
| 1 | Proposal | Proposal refinement, entity scope, repo setup | Domain rules, proposal review |
| 2 | Requirements | Business rules, validation scenarios, review | SRS-lite, traceability matrix, SE artifacts |
| 3 | Entities and relationships | Entity inventory, attribute specs, cardinalities | Business rule enforcement mapping, review |
| 4 | ERD | Crow's Foot ERD diagram (15 relations) | Design justification, normalization check |
| 5 | Relational schema | Review and verification | Relational mapping, FDs, 3NF proof (role rotation) |
| 6 | Physical database | PostgreSQL DDL, constraints, seed generator | Sample data verification, data dictionary |
| 7 | Queries, views, indexes | 10 analytical queries, 2 views, B-Tree/GIN `EXPLAIN` | 10 analytical queries, 1 view, index verification |
| 8 | Advanced features | Triggers, stored procedures, ACID transactions | RBAC roles, backup and restore verification |
| 9 | Application and testing | SQL/CLI demo workflow, transaction tests | Test plan, 15+ pass/fail evidence cases (role rotation) |
| 10 | Final report and demo | Final report sections, viva rehearsal | Final report sections, viva rehearsal |

### 11.2 Version control
All scripts and documents are stored in https://github.com/ammad-ali10/db-project-g13/ organized by phase (`Phase-01/`, `Phase-02/`, ..., `sql/`). Both members commit their own work regularly from their personal GitHub accounts, and each completed milestone is tagged (`phase-1`, `phase-2`, ...).

### 11.3 Change log

| Change | Reason |
|---|---|
| Switched DBMS from MySQL to PostgreSQL and reduced scope from ~29 draft tables to 15 tables (14 core entities plus the CompetitionMetrics lookup) | Aligned with course DBMS and eliminated scope bloat to prioritize 3NF rigor and testing depth |
| Renamed `Workouts` to `ACTIVITIES` | Better semantic fit across gym sessions, outdoor runs, and football matches |
| Replaced `TrainingPlans` and `PlanExercises` with `SLEEP_RECORDS` and `DAILY_BIOMETRICS` | Enabled cross-domain recovery-vs-performance analytics and decoupled nightly sleep from daily vitals |
| Removed `distance_km` from `RUN_DETAILS` | Eliminated a 3NF transitive dependency since distance belongs exclusively to `ROUTES` |
| Added `light_mins`, `deep_mins`, `rem_mins` to `SLEEP_RECORDS` and dropped manual total sleep column | Ensures sleep totals and sleep quality scores are derived deterministically from stage data |
| Defined explicit `(sport_type, scoring_metric, sort_direction)` competition tuples and documented `PERSONAL_RECORDS` as trigger-maintained | Removes ambiguity in competition leaderboards and formally justifies controlled denormalization |

### 11.4 Risk register

| # | Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|---|
| 1 | Schema, ERD, DDL, and SRS drift apart across phases | Medium | High | Treat the 15-table spec as the single source of truth; update the change log and traceability matrix each phase |
| 2 | Small or unrealistic seed data causes PostgreSQL to ignore indexes during `EXPLAIN ANALYZE` | Medium | High | Generate 2,000+ realistic rows in `WORKOUT_SETS` and recovery tables using plausible human physiological bounds |
| 3 | Concurrent registrations breach `max_participants` in a competition | Low | High | Enforce capacity inside a transaction using `SELECT ... FOR UPDATE` row locking backed by a `BEFORE INSERT` trigger |
| 4 | Uneven technical familiarity between partners during the individual viva | Medium | High | Split Phase 7 queries 10/10, cross-review every commit, and rehearse all triggers and queries together |
| 5 | Concurrent coursework compresses Phase 8–9 testing time | High | Medium | Deliver a thorough SQL/CLI workflow and automated test suite first; keep any optional UI strictly secondary |

## Appendix A. Validation Scenarios

### A.1 Normal scenarios

| # | Scenario | Expected result |
|---|---|---|
| S1 | An administrator registers three athletes with unique e-mail addresses and hashed passwords | All three profiles are stored in `USERS` with registration timestamps |
| S2 | An athlete creates a football team and two teammates join the roster | Team exists with captain automatically added to `TEAM_MEMBERS`; all three memberships store join dates |
| S3 | An athlete logs a night of sleep (8 hours in bed; 250 min light, 110 min deep, 90 min REM) | Stored in `SLEEP_RECORDS`; derived total sleep is 450 min and 0 to 100 quality score is computed cleanly |
| S4 | An athlete logs daily biometrics (resting HR 58, 9,400 steps, readiness 84) | Stored in `DAILY_BIOMETRICS` for that athlete and date |
| S5 | An administrator adds a 5.0 km route and creates "Bench Press" with child variation "Incline Bench Press" | Route stored in `ROUTES`; both exercises stored in `EXERCISES` with valid `parent_exercise_id` |
| S6 | An athlete logs a `RUN` activity on the 5.0 km route finishing in 1,500 seconds | `ACTIVITIES` and `RUN_DETAILS` saved atomically; derived pace is `5.00 min/km` |
| S7 | An athlete logs a `GYM` activity with three ordered sets of Bench Press up to 85 kg | `ACTIVITIES` and `WORKOUT_SETS` saved; `PERSONAL_RECORDS` automatically inserts 85 kg |
| S8 | The same athlete logs a Bench Press set of 90 kg in a later session | `PERSONAL_RECORDS` automatically updates to 90 kg and the new date |
| S9 | An athlete logs a `FOOTBALL` match for their team with 2 goals, 1 assist, and 75 minutes played | `ACTIVITIES` and `FOOTBALL_STATS` saved atomically |
| S10 | An organizer creates a `RUN` competition (`FASTEST_RUN_SEC`, `ASC`) with capacity 20 and valid dates | Competition stored in `COMPETITIONS` |
| S11 | Three athletes register for the competition before the registration deadline | Three rows stored in `COMPETITION_ENTRIES` with `verified_score = NULL` |
| S12 | Organizer refreshes scores after qualifying runs are logged; two athletes tie for fastest time | `verified_score` populated from matching runs; leaderboard ranks participants `1, 1, 3` |
| S13 | A data analyst queries sleep-vs-pace correlation across athletes with high-sleep and low-sleep nights | Report returns average pace for nights with at least 7 hours vs under 6 hours of sleep |
| S14 | An athlete runs a recursive strength roll-up on "Bench Press" | Total volume combines Bench Press and all descendant variations |
| S15 | A captain views team football totals and searches exercises by keyword | Per-member goals, assists, and minutes returned; matching exercises returned |
| S16 | A read-only analyst queries leaderboard and recovery views | Approved summary data returned with zero exposure of e-mail addresses or password hashes |

### A.2 Invalid scenarios (must be refused)

| # | Scenario |
|---|---|
| R1 | A `RUN_DETAILS` row is inserted referencing an activity with `sport_type = 'GYM'` |
| R2 | A `WORKOUT_SETS` row is inserted referencing an activity with `sport_type = 'FOOTBALL'` |
| R3 | A `FOOTBALL_STATS` row is inserted referencing an activity with `sport_type = 'RUN'` |
| R4 | A sleep log has `wake_time <= bedtime` or `light_mins + deep_mins + rem_mins` greater than elapsed time in bed |
| R5 | A second `SLEEP_RECORDS` or `DAILY_BIOMETRICS` row is inserted for the same athlete on the same `log_date` |
| R6 | Out-of-range measurements are submitted (`weight_kg <= 0`, `reps = 0`, `goals = -1`, `resting_hr = 200`, or `readiness_score = 120`) |
| R7 | An exercise references itself as `parent_exercise_id` or forms a cycle (`A` -> `B` -> `A`) |
| R8 | A duplicate user e-mail, duplicate team name, duplicate route name, or duplicate exercise name is inserted |
| R9 | An athlete is added to the same team twice |
| R10 | A competition is created with a mismatched tuple such as `('FOOTBALL', 'FASTEST_RUN_SEC', 'ASC')` or `('RUN', 'FASTEST_RUN_SEC', 'DESC')` |
| R11 | A competition is created with `start_date < registration_deadline` or `end_date < start_date` |
| R12 | An athlete attempts to register after `registration_deadline` has passed |
| R13 | An athlete attempts to register when `max_participants` has already been reached |
| R14 | An athlete attempts to register for the same competition twice |
| R15 | Two sets inside the same gym activity are assigned the same `set_number` |
| R16 | A read-only analyst attempts `INSERT`, `UPDATE`, or `DELETE` on any table |

### A.3 Edge cases

| # | Edge case | Expected result |
|---|---|---|
| E1 | An athlete logs a gym set lighter than their existing PR | Set is saved normally; `PERSONAL_RECORDS` remains unchanged |
| E2 | An athlete logs a gym set equal to their existing PR weight | Set is saved normally; `PERSONAL_RECORDS` remains unchanged |
| E3 | Two athletes simultaneously try to claim the final open slot of a competition | Row lock serializes both; first commits and second is rejected without breaching `max_participants` |
| E4 | A multi-step activity transaction fails on the subtype insert | Entire transaction rolls back; no orphan row remains in `ACTIVITIES` |
| E5 | An athlete registers for a competition but logs no qualifying activity during `[start_date, end_date]` | `verified_score` remains `NULL`; athlete appears unranked at the bottom of the leaderboard |
| E6 | An athlete logs a matching-sport activity outside `[start_date, end_date]` | Activity is excluded from the competition's `verified_score` calculation |
| E7 | A sleep log has `light_mins + deep_mins + rem_mins` strictly less than elapsed time in bed | Accepted as valid; difference represents awake periods during the night |
| E8 | An athlete logs a run with no sleep record for the previous night | Run is stored normally and excluded cleanly from sleep-vs-pace correlation averages |
| E9 | A recursive exercise roll-up is run on a leaf exercise with zero child variations | Query returns only that exercise's own volume without error |
| E10 | A parent row in `ACTIVITIES` is deleted | Dependent subtype rows (`RUN_DETAILS`, `WORKOUT_SETS`, or `FOOTBALL_STATS`) cascade-delete with zero orphans |

## 12. Phase 7 traceability extension and revision decisions

| FR(s) | Implemented through Phase 7 | Remaining Phase 8 work |
|---|---|---|
| FR-01, FR-07, FR-08, FR-09 | DDL, Q01, Q03, Q11, Q13, Q20 | Role-based writes |
| FR-02, FR-03 | DDL, Q02, Q06, Q18, BR-08 verification | Atomic captain auto-membership, historical membership dates |
| FR-04, FR-05, FR-06 | Generated sleep date; CHECK/UNIQUE; v_sleep_quality, v_sleep_vs_pace, Q16 | Restrict biometric access |
| FR-10, FR-11, FR-12 | Q01–Q03, Phase 6 subtype verification | Write-time subtype and participation enforcement |
| FR-13, FR-20 | v_personal_records live computation; cached PR check | Refresh cache on revisions/deletions and concurrency |
| FR-14, FR-15 | Metric catalog + route FK/CHECK; Q04, Q08, Q19 | Organizer permissions, locked registration |
| FR-16, FR-17 | v_competition_scores, v_leaderboards, Q12, Q15, verification | Transactional score-cache refresh |
| FR-18, FR-19 | Q13, Q16, Q21, v_sleep_vs_pace | Full longitudinal analysis policies |
| FR-21 | Q02, Q06, Q18, Q22 | Team membership history |
| FR-22 | Six views including restricted profile view | Fine-grained permissions and owner checks |
| FR-23 | Q01, Q17, Q23, two B-tree indexes and EXPLAIN | Benchmark on production-scale dataset |
| FR-24, FR-25 | Optional reader role demonstration; rollback of constraint tests | Multi-role security, procedures, concurrency scenarios |

**Domain decisions (v2):** Competitions no longer duplicate sport and sort direction; these are determined by the metric catalog. Fastest-time competitions use one route; no qualifying activity is NULL, not zero. MAX_WEIGHT_KG is an explicitly open-lift challenge across all recorded exercises, not an exercise-specific comparison. Sleep log_date is generated, not supplied. Duration is an integer session length; run times may differ by up to 30 seconds because duration is rounded. Logs record date, not time-of-day: same-date reports are descriptive associations only. Team membership represents the current roster; a future effective-dated model is needed for historical membership after departures. PostgreSQL role is distinct from the users.role attribute. Seed data ends 2026-11-14.

**Delivery status:** Phase 6 declarative constraints and Phase 7 live reporting are implemented. Phase 8 triggers, stored procedures, transactions, fine-grained role enforcement, and backup/recovery remain planned. No Phase 8 capability is claimed as implemented.
