# FitVerse: Multi-Sport Performance, Recovery & Competition Database
### Phase 5: Relational Schema and Normalization

## 1. Group Information
* **Group Name:** FitVerse
* **Member 1:** Muhammad Ammad Ali (`BCSF25M022`) — Primary Lead: Data Modeling & Database Architecture (co-owns queries, testing & viva defense)
* **Member 2:** Muhammad Kamil (`BCSF25M044`) — Primary Lead: Requirements Analysis & QA Testing (co-owns schema, queries & viva defense)
* **GitHub Repository:** https://github.com/ammad-ali10/db-project-g13/
* **DBMS:** PostgreSQL

---

This phase maps the Phase 4 Chen EER diagram (12 entities—9 strong, 1 weak, and 2 disjoint subtypes—connected by 15 relationships) to **14 relations** and **18 foreign keys**, specifies every primary key, candidate key, foreign key, and referential action (`CASCADE`, `RESTRICT`, `SET NULL`), documents functional dependencies for every table, proves normalization from two unnormalized operational spreadsheets through **BCNF**, justifies one controlled summary redundancy (`PERSONAL_RECORDS`), and reconciles inconsistencies found across Phases 1–4.

---

## 2. Relational Schema Diagram

![FitVerse Phase 5 Relational Schema Diagram](FitVerse_Phase5_RelationalSchema_v1.png)

Crow's Foot notation. Every connector represents one PostgreSQL foreign key constraint (**18 foreign keys** across **14 relations**), distinguishing mandatory one (`||`), optional one (`o|`), zero-or-many (`o<`), and one-or-many (`|<`) endpoints.

---

## 3. ERD-to-Relational Mapping

The standard nine Elmasri & Navathe mapping steps were applied in order. Steps that do not apply to FitVerse are explicitly documented with reasons.

### Step 1. Strong (Regular) Entities
Each strong entity maps to a relation holding its simple attributes. Every strong entity uses a `SERIAL` surrogate primary key so internal references remain compact and immutable, while natural candidate keys are preserved via `UNIQUE` constraints.

| Entity | Relation | Primary Key | Natural Candidate Key(s) Kept as `UNIQUE` |
|---|---|---|---|
| `USERS` | `USERS` | `User_ID` | `Email` |
| `TEAMS` | `TEAMS` | `Team_ID` | `Team_Name` |
| `SLEEP_RECORDS` | `SLEEP_RECORDS` | `Sleep_ID` | `(User_ID, Log_Date)` |
| `DAILY_BIOMETRICS` | `DAILY_BIOMETRICS` | `Biometric_ID` | `(User_ID, Log_Date)` |
| `ROUTES` | `ROUTES` | `Route_ID` | `Route_Name` |
| `EXERCISES` | `EXERCISES` | `Exercise_ID` | `Exercise_Name` |
| `ACTIVITIES` | `ACTIVITIES` | `Activity_ID` | — (an athlete may log multiple workouts on the same day) |
| `PERSONAL_RECORDS` | `PERSONAL_RECORDS` | `PR_ID` | `(User_ID, Exercise_ID)` |
| `COMPETITIONS` | `COMPETITIONS` | `Competition_ID` | — (organizers may run recurring editions with similar titles) |

**Special attributes handled during Step 1:**
* **Derived attributes deliberately omitted from base tables:** `Sleep_Duration_Mins` (`Light_Mins + Deep_Mins + Rem_Mins`), `Pace_Min_Per_Km` (`(Finish_Time_Sec / 60.0) / Distance_Km`), `Total_Volume_Kg` (`SUM(Reps * Weight_Kg)`), `User_Age`, and `Leaderboard_Rank`. Storing them would introduce update anomalies; all are computed dynamically in Phase 7 analytical queries and views.
* **Composite attributes:** None remain unflattened; date ranges (`Start_Date`, `End_Date`, `Registration_Deadline`) and sleep stages (`Light_Mins`, `Deep_Mins`, `Rem_Mins`) are stored as atomic columns.

### Step 2. Weak Entity
`WORKOUT_SETS` (owner: `ACTIVITIES`, identifying relationship: `HAS_SETS`, partial key: `Set_Number`) maps to a relation whose composite primary key combines the owner's primary key with the partial key:

* `WORKOUT_SETS(`**`Activity_ID`**, **`Set_Number`**, *`Exercise_ID`*, `Reps`, `Weight_Kg`)
* Foreign key `Activity_ID → ACTIVITIES(Activity_ID)` uses **`ON DELETE CASCADE`**, because individual sets have no standalone identity outside their gym session (`BR-02` ensures sets are only inserted when `ACTIVITIES.Sport_Type = 'GYM'`).

### Step 3. Binary 1:1 Relationships
No standalone non-specialization binary 1:1 relationships exist in the Phase 4 EER diagram. The two 1:0..1 links between `ACTIVITIES` and `RUN_DETAILS` / `FOOTBALL_STATS` represent **disjoint specialization** and are mapped formally in **Step 8**.

### Step 4. Binary 1:N Relationships (Including Recursive 1:N)
For each non-identifying 1:N relationship, the primary key of the "1" side is placed as a foreign key on the "N" side. The FK is `NOT NULL` when the "N" side has total participation, and nullable when participation is partial.

| # | Relationship (Phase 3 / ERD) | FK Added To ("N" Side) | FK Column | References ("1" Side) | `NULL` Allowed? |
|---|---|---|---|---|---|
| 1 | `CAPTAINS` | `TEAMS` | `Captain_ID` | `USERS(User_ID)` | No (total) |
| 2 | `LOGS_SLEEP` | `SLEEP_RECORDS` | `User_ID` | `USERS(User_ID)` | No (total) |
| 3 | `RECORDS_BIOMETRICS` | `DAILY_BIOMETRICS` | `User_ID` | `USERS(User_ID)` | No (total) |
| 4 | `VARIATION_OF` *(recursive)* | `EXERCISES` | `Parent_Exercise_ID` | `EXERCISES(Exercise_ID)` | **Yes** (base exercises have no parent) |
| 5 | `PERFORMS` | `ACTIVITIES` | `User_ID` | `USERS(User_ID)` | No (total) |
| 6 | `USES_EXERCISE` | `WORKOUT_SETS` | `Exercise_ID` | `EXERCISES(Exercise_ID)` | No (total) |
| 7 | `FOLLOWS_ROUTE` *(ERD: `ON_ROUTE`)* | `RUN_DETAILS` | `Route_ID` | `ROUTES(Route_ID)` | No (total) |
| 8 | `PLAYED_FOR` | `FOOTBALL_STATS` | `Team_ID` | `TEAMS(Team_ID)` | No (total) |
| 9 | `HOLDS_PR` | `PERSONAL_RECORDS` | `User_ID` | `USERS(User_ID)` | No (total) |
| 10 | `PR_FOR_EXERCISE` *(ERD: `PR_FOR`)* | `PERSONAL_RECORDS` | `Exercise_ID` | `EXERCISES(Exercise_ID)` | No (total) |
| 11 | `ORGANIZES` | `COMPETITIONS` | `Organizer_ID` | `USERS(User_ID)` | No (total) |

*(Self-reference guard: `EXERCISES` includes `CHECK (Parent_Exercise_ID IS NULL OR Parent_Exercise_ID <> Exercise_ID)` to prevent an exercise from referencing itself as its own parent.)*

### Step 5. Binary M:N Relationships
Each M:N relationship becomes an associative relation holding both participating primary keys as a composite primary key plus all relationship attributes:

| Relationship (Phase 3 / ERD) | Relation | Primary Key | Relationship Attributes |
|---|---|---|---|
| `MEMBER_OF` (`TEAMS` – `USERS`) | `TEAM_MEMBERS` | `(Team_ID, User_ID)` | `Joined_At` |
| `ENTERS` *(ERD: `COMPETES_IN`)* (`COMPETITIONS` – `USERS`) | `COMPETITION_ENTRIES` | `(Competition_ID, User_ID)` | `Registered_At`, `Verified_Score` (`NULL` until verified) |

### Step 6. Multivalued Attributes
None remain. Repeated exercise sets inside a gym workout were modeled as the weak entity `WORKOUT_SETS` (Step 2), and multiple team memberships or competition entries were modeled as M:N associative relations (Step 5).

### Step 7. N-ary Relationships
None. All relationships in FitVerse are binary. Although `PERSONAL_RECORDS` links `USERS` and `EXERCISES`, it is modeled as a strong entity with surrogate key `PR_ID` and `UNIQUE (User_ID, Exercise_ID)` to store per-user, per-exercise peak lift state cleanly.

### Step 8. Specialization / Generalization (Active in FitVerse)
`ACTIVITIES` is a superclass with **disjoint specialization** (`d`, attribute-defined on `Sport_Type IN ('GYM', 'RUN', 'FOOTBALL')`) into `RUN_DETAILS` (`Sport_Type = 'RUN'`) and `FOOTBALL_STATS` (`Sport_Type = 'FOOTBALL'`), while `Sport_Type = 'GYM'` activities store their multi-set details in the 1:N weak entity `WORKOUT_SETS`.

**Mapping Choice — Option 8A (Multiple Relations: Superclass + Subclass Tables):**

| Alternative (Elmasri & Navathe) | Evaluation & Decision |
|---|---|
| **Option 8A (Superclass `ACTIVITIES` + Subclass tables `RUN_DETAILS`, `FOOTBALL_STATS`)** | **Chosen.** Zero `NULL` columns for sport-specific metrics, preserves clean `1:N` foreign keys (`Route_ID` only on runs, `Team_ID` only on football matches), and allows unified cross-sport queries on `ACTIVITIES` (streaks, weekly minutes, readiness correlation) without `UNION`. |
| Option 8B (Subclass tables only, no `ACTIVITIES`) | Rejected: breaks unified multi-sport activity logging (`FR-04`), weekly volume totals, and `WORKOUT_SETS` ownership. |
| Option 8C (Single table with all nullable sport columns) | Rejected: creates heavy `NULL` sparsity (`Route_ID`, `Finish_Time_Sec`, `Team_ID`, `Goals`, `Assists`, `Minutes_Played` all `NULL` on every gym session) and complicates `NOT NULL` enforcement per sport. |

**Resulting Subclass Relations:**
* `RUN_DETAILS(`***`Activity_ID`***, *`Route_ID`*, `Finish_Time_Sec`) — `Activity_ID` is both PK and FK (`ON DELETE CASCADE`) referencing `ACTIVITIES`.
* `FOOTBALL_STATS(`***`Activity_ID`***, *`Team_ID`*, `Goals`, `Assists`, `Minutes_Played`) — `Activity_ID` is both PK and FK (`ON DELETE CASCADE`) referencing `ACTIVITIES`.
* Cross-table disjointness (`BR-02`: a `'RUN'` activity cannot have `FOOTBALL_STATS` or `WORKOUT_SETS` rows, and vice versa) is enforced by Phase 8 `BEFORE INSERT OR UPDATE` triggers checking `ACTIVITIES.Sport_Type`.

### Step 9. Union Types (Categories)
None. Every entity has a single well-defined parent type (`USERS`, `TEAMS`, `ACTIVITIES`, `EXERCISES`, `ROUTES`, `COMPETITIONS`).

### Mapping Summary
9 strong entities + 1 weak entity + 2 disjoint subtypes + 2 M:N associative relations = **14 relations** with **18 foreign keys** (11 from Step 4, 1 identifying FK from Step 2, 2 specialization PK/FKs from Step 8, and 4 FKs from Step 5). All course design benchmarks are satisfied: 14 tables ($\ge 10$), multiple 1:N relationships, two M:N junctions, one recursive relationship (`VARIATION_OF`), one weak entity (`WORKOUT_SETS`), and one disjoint specialization hierarchy (`ACTIVITIES` → `RUN_DETAILS`, `FOOTBALL_STATS`).

---

## 4. Complete Relational Schema

Notation: **bold** = Primary Key, *italic* = Foreign Key, ***bold italic*** = PK & FK, `UQ` = Alternate Candidate Key (`UNIQUE`).

| # | Relation | Candidate Keys (`UNIQUE`) |
|---|---|---|
| 1 | `USERS`(**`User_ID`**, `Full_Name`, `Email`, `Password_Hash`, `Date_Of_Birth`, `Role`, `Is_Active`, `Created_At`) | `UQ(Email)` |
| 2 | `TEAMS`(**`Team_ID`**, `Team_Name`, `Sport_Focus`, *`Captain_ID`*, `Created_At`) | `UQ(Team_Name)` |
| 3 | `TEAM_MEMBERS`(***`Team_ID`***, ***`User_ID`***, `Joined_At`) | — |
| 4 | `SLEEP_RECORDS`(**`Sleep_ID`**, *`User_ID`*, `Log_Date`, `Bedtime`, `Wake_Time`, `Light_Mins`, `Deep_Mins`, `Rem_Mins`) | `UQ(User_ID, Log_Date)` |
| 5 | `DAILY_BIOMETRICS`(**`Biometric_ID`**, *`User_ID`*, `Log_Date`, `Resting_HR`, `Daily_Steps`, `Readiness_Score`) | `UQ(User_ID, Log_Date)` |
| 6 | `ROUTES`(**`Route_ID`**, `Route_Name`, `Distance_Km`, `Difficulty`) | `UQ(Route_Name)` |
| 7 | `EXERCISES`(**`Exercise_ID`**, `Exercise_Name`, `Muscle_Group`, *`Parent_Exercise_ID`*) | `UQ(Exercise_Name)` |
| 8 | `ACTIVITIES`(**`Activity_ID`**, *`User_ID`*, `Sport_Type`, `Activity_Date`, `Duration_Mins`, `Created_At`) | — |
| 9 | `WORKOUT_SETS`(***`Activity_ID`***, **`Set_Number`**, *`Exercise_ID`*, `Reps`, `Weight_Kg`) | — |
| 10 | `RUN_DETAILS`(***`Activity_ID`***, *`Route_ID`*, `Finish_Time_Sec`) | — |
| 11 | `FOOTBALL_STATS`(***`Activity_ID`***, *`Team_ID`*, `Goals`, `Assists`, `Minutes_Played`) | — |
| 12 | `PERSONAL_RECORDS`(**`PR_ID`**, *`User_ID`*, *`Exercise_ID`*, `Best_Weight_Kg`, `Achieved_Date`) | `UQ(User_ID, Exercise_ID)` |
| 13 | `COMPETITIONS`(**`Competition_ID`**, *`Organizer_ID`*, `Title`, `Sport_Type`, `Scoring_Metric`, `Sort_Direction`, `Registration_Deadline`, `Start_Date`, `End_Date`, `Max_Participants`) | — |
| 14 | `COMPETITION_ENTRIES`(***`Competition_ID`***, ***`User_ID`***, `Registered_At`, `Verified_Score`) | — |

### 4.1 Foreign Keys and Referential Integrity Actions

**Three-Rule Referential Policy:**
1. **`ON DELETE RESTRICT`** for all references to `USERS` (Phase 2 Section 5.1 mandates soft-deletion via `Is_Active = FALSE` to preserve historical logs and leaderboards), all references to catalog/reference tables (`EXERCISES`, `ROUTES`, `TEAMS` referenced by `FOOTBALL_STATS`), and `COMPETITION_ENTRIES → COMPETITIONS` (prevents wiping verified leaderboard history once athletes have enrolled).
2. **`ON DELETE CASCADE`** strictly for existence-dependent child parts that have no independent meaning outside their parent: `WORKOUT_SETS`, `RUN_DETAILS`, and `FOOTBALL_STATS` when a mis-logged parent `ACTIVITIES` row is removed, plus `TEAM_MEMBERS` when an unused team (with zero `FOOTBALL_STATS` match records) is deleted.
3. **`ON DELETE SET NULL`** exclusively for the optional recursive hierarchy `EXERCISES.Parent_Exercise_ID`: removing an unused base exercise promotes its variations to standalone exercises without losing exercise catalog history.
4. **`ON UPDATE NO ACTION`** (PostgreSQL default) on all 18 FKs, because every referenced key is an immutable `SERIAL` surrogate ID.

| # | Constraint Name (Phase 6 DDL) | Foreign Key → Referenced Key | `ON DELETE` | Justification |
|---|---|---|---|---|
| 1 | `fk_teams_captain` | `TEAMS(Captain_ID)` → `USERS(User_ID)` | `RESTRICT` | Every team must have a captain; reassign captaincy before any user cleanup; users are soft-deleted (`Is_Active = FALSE`). |
| 2 | `fk_team_members_team` | `TEAM_MEMBERS(Team_ID)` → `TEAMS(Team_ID)` | `CASCADE` | Membership rows have no meaning without their team. (In practice blocked by #13 if the team has recorded matches.) |
| 3 | `fk_team_members_user` | `TEAM_MEMBERS(User_ID)` → `USERS(User_ID)` | `RESTRICT` | Preserves user retention policy; remove explicit memberships or soft-delete the user. |
| 4 | `fk_sleep_records_user` | `SLEEP_RECORDS(User_ID)` → `USERS(User_ID)` | `RESTRICT` | Sleep history is retained permanently (Phase 2, Sec. 5.1). |
| 5 | `fk_daily_biometrics_user` | `DAILY_BIOMETRICS(User_ID)` → `USERS(User_ID)` | `RESTRICT` | Biometric recovery logs are retained permanently. |
| 6 | `fk_exercises_parent` | `EXERCISES(Parent_Exercise_ID)` → `EXERCISES(Exercise_ID)` | `SET NULL` | If an unused parent exercise is removed, child variations remain valid top-level exercises. |
| 7 | `fk_activities_user` | `ACTIVITIES(User_ID)` → `USERS(User_ID)` | `RESTRICT` | Workout history belongs to permanent athlete records. |
| 8 | `fk_workout_sets_activity` | `WORKOUT_SETS(Activity_ID)` → `ACTIVITIES(Activity_ID)` | `CASCADE` | Weak entity: sets cannot exist without their owning `GYM` activity. |
| 9 | `fk_workout_sets_exercise` | `WORKOUT_SETS(Exercise_ID)` → `EXERCISES(Exercise_ID)` | `RESTRICT` | Catalog exercise referenced by logged workout sets cannot be deleted. |
| 10 | `fk_run_details_activity` | `RUN_DETAILS(Activity_ID)` → `ACTIVITIES(Activity_ID)` | `CASCADE` | Disjoint subtype: deleting a run activity removes its run-specific metrics atomically. |
| 11 | `fk_run_details_route` | `RUN_DETAILS(Route_ID)` → `ROUTES(Route_ID)` | `RESTRICT` | Route referenced by completed runs cannot be deleted, preserving pace calculations. |
| 12 | `fk_football_stats_activity` | `FOOTBALL_STATS(Activity_ID)` → `ACTIVITIES(Activity_ID)` | `CASCADE` | Disjoint subtype: deleting a football activity removes its match stats atomically. |
| 13 | `fk_football_stats_team` | `FOOTBALL_STATS(Team_ID)` → `TEAMS(Team_ID)` | `RESTRICT` | Teams with recorded match statistics cannot be deleted, preserving season records. |
| 14 | `fk_personal_records_user` | `PERSONAL_RECORDS(User_ID)` → `USERS(User_ID)` | `RESTRICT` | Athlete PR milestones are retained permanently. |
| 15 | `fk_personal_records_exercise` | `PERSONAL_RECORDS(Exercise_ID)` → `EXERCISES(Exercise_ID)` | `RESTRICT` | Exercises linked to existing PRs cannot be deleted. |
| 16 | `fk_competitions_organizer` | `COMPETITIONS(Organizer_ID)` → `USERS(User_ID)` | `RESTRICT` | Competition organizer attribution must remain intact. |
| 17 | `fk_competition_entries_competition` | `COMPETITION_ENTRIES(Competition_ID)` → `COMPETITIONS(Competition_ID)` | `RESTRICT` | Prevents silent erasure of registered athletes and verified competition leaderboards. |
| 18 | `fk_competition_entries_user` | `COMPETITION_ENTRIES(User_ID)` → `USERS(User_ID)` | `RESTRICT` | Preserves historical leaderboard rankings even after an athlete is soft-deleted. |

---

## 5. Functional Dependencies and Normal Form Verification

For every relation, the candidate keys, minimal cover of non-trivial functional dependencies (FDs), and notable non-dependencies are listed below. In all **14 relations**, every determinant of every non-trivial FD is a candidate key (or superkey), placing **all 14 tables in BCNF** (with `PERSONAL_RECORDS` separately documented as a controlled cross-table summary redundancy in Section 7).

| # | Relation | Candidate Keys | Minimal Cover of Non-Trivial FDs | Notable Non-FDs | NF |
|---|---|---|---|---|---|
| 1 | `USERS` | `{User_ID}`, `{Email}` | `User_ID → Full_Name, Email, Password_Hash, Date_Of_Birth, Role, Is_Active, Created_At`; `Email → User_ID` | `Full_Name ↛ User_ID` (two athletes can share a name) | **BCNF** |
| 2 | `TEAMS` | `{Team_ID}`, `{Team_Name}` | `Team_ID → Team_Name, Sport_Focus, Captain_ID, Created_At`; `Team_Name → Team_ID` | `Captain_ID ↛ Team_ID` (one user may captain multiple teams) | **BCNF** |
| 3 | `TEAM_MEMBERS` | `{Team_ID, User_ID}` | `Team_ID, User_ID → Joined_At` | `User_ID ↛ Team_ID` (M:N membership) | **BCNF** |
| 4 | `SLEEP_RECORDS` | `{Sleep_ID}`, `{User_ID, Log_Date}` | `Sleep_ID → User_ID, Log_Date, Bedtime, Wake_Time, Light_Mins, Deep_Mins, Rem_Mins`; `User_ID, Log_Date → Sleep_ID` | `Log_Date ↛ Sleep_ID` (many users sleep on the same date) | **BCNF** |
| 5 | `DAILY_BIOMETRICS` | `{Biometric_ID}`, `{User_ID, Log_Date}` | `Biometric_ID → User_ID, Log_Date, Resting_HR, Daily_Steps, Readiness_Score`; `User_ID, Log_Date → Biometric_ID` | `Resting_HR ↛ Readiness_Score` (readiness incorporates sleep & other inputs) | **BCNF** |
| 6 | `ROUTES` | `{Route_ID}`, `{Route_Name}` | `Route_ID → Route_Name, Distance_Km, Difficulty`; `Route_Name → Route_ID` | `Distance_Km ↛ Difficulty` (flat vs. hilly 5K routes differ) | **BCNF** |
| 7 | `EXERCISES` | `{Exercise_ID}`, `{Exercise_Name}` | `Exercise_ID → Exercise_Name, Muscle_Group, Parent_Exercise_ID`; `Exercise_Name → Exercise_ID` | `Parent_Exercise_ID ↛ Muscle_Group` (variations may target secondary muscle groups) | **BCNF** |
| 8 | `ACTIVITIES` | `{Activity_ID}` | `Activity_ID → User_ID, Sport_Type, Activity_Date, Duration_Mins, Created_At` | `User_ID, Activity_Date ↛ Activity_ID` (multiple sessions/day allowed) | **BCNF** |
| 9 | `WORKOUT_SETS` | `{Activity_ID, Set_Number}` | `Activity_ID, Set_Number → Exercise_ID, Reps, Weight_Kg` | `Activity_ID, Exercise_ID ↛ Weight_Kg` (pyramid/drop sets vary per set) | **BCNF** |
| 10 | `RUN_DETAILS` | `{Activity_ID}` | `Activity_ID → Route_ID, Finish_Time_Sec` | `Route_ID ↛ Finish_Time_Sec` | **BCNF** |
| 11 | `FOOTBALL_STATS` | `{Activity_ID}` | `Activity_ID → Team_ID, Goals, Assists, Minutes_Played` | `Team_ID ↛ Goals` | **BCNF** |
| 12 | `PERSONAL_RECORDS` | `{PR_ID}`, `{User_ID, Exercise_ID}` | `PR_ID → User_ID, Exercise_ID, Best_Weight_Kg, Achieved_Date`; `User_ID, Exercise_ID → PR_ID` | `User_ID ↛ Best_Weight_Kg` | **BCNF*** |
| 13 | `COMPETITIONS` | `{Competition_ID}` | `Competition_ID → Organizer_ID, Title, Sport_Type, Scoring_Metric, Sort_Direction, Registration_Deadline, Start_Date, End_Date, Max_Participants` | `Title ↛ Competition_ID` (annual recurring events) | **BCNF** |
| 14 | `COMPETITION_ENTRIES` | `{Competition_ID, User_ID}` | `Competition_ID, User_ID → Registered_At, Verified_Score` | `User_ID ↛ Verified_Score` | **BCNF** |

*\*Within its own relation boundary, `PERSONAL_RECORDS` satisfies BCNF because every determinant (`PR_ID` and `{User_ID, Exercise_ID}`) is a candidate key. Its cross-table summary redundancy relative to `WORKOUT_SETS` is analyzed in Section 7.*

---

## 6. Normalization Proofs (UNF → 1NF → 2NF → 3NF → BCNF)

To verify that FitVerse's schema eliminates real-world spreadsheet anomalies, two unnormalized multi-sport tracking sheets are decomposed step-by-step to BCNF.

### 6.1 Proof A: Multi-Sport Athlete Training & Gym Log Sheet

**UNF (Unnormalized Form):** A coach/athlete's single-sheet workout tracker storing gym sets as a repeating cell inside each activity row alongside athlete, route, and team details.

| Email | Full_Name | DOB | Act_No | Sport | Date | Dur | Sets *(Set#, Exercise, Muscle, Parent_Ex, Reps, Wt_Kg)* | Route_Name | Dist_Km | Diff | Finish_Sec | Team_Name | Team_Sport | Captain_Email | Goals | Assists | Mins |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| ali@fit.pk | Ali Raza | 2003-04-12 | 101 | GYM | 2026-10-05 | 60 | 1: Barbell Squat (Legs, —) 8×100; 2: Front Squat (Legs, Barbell Squat) 8×80 | — | — | — | — | — | — | — | — | — | — |
| ali@fit.pk | Ali Raza | 2003-04-12 | 102 | RUN | 2026-10-06 | 28 | — | Canal 5K | 5.00 | EASY | 1620 | — | — | — | — | — | — |
| sara@fit.pk | Sara Khan | 2004-01-19 | 103 | FOOTBALL | 2026-10-07 | 90 | — | — | — | — | — | Lahore XI | FOOTBALL | bilal@fit.pk | 2 | 1 | 85 |

**Anomalies in UNF:**
* *Update anomaly:* Changing `Canal 5K`'s distance or `Barbell Squat`'s muscle group requires editing every workout row referencing it.
* *Insertion anomaly:* A new route, exercise, or team cannot be registered until someone logs an activity using it.
* *Deletion anomaly:* Deleting Ali's only run on `Canal 5K` erases the route's distance and difficulty from the database.
* *Sparsity:* Every `GYM` row carries 10 `NULL` run/football columns.

**1NF (First Normal Form — Atomic Values, Repeating Groups Removed):**
Separate the repeating `Sets` group into its own relation carrying the activity key (`Act_No`), and split sport-specific attributes cleanly:
* `ACTIVITY_1NF(`**`Act_No`**, `Email`, `Full_Name`, `DOB`, `Sport`, `Date`, `Dur`, `Route_Name`, `Dist_Km`, `Diff`, `Finish_Sec`, `Team_Name`, `Team_Sport`, `Captain_Email`, `Goals`, `Assists`, `Mins`)
* `SET_1NF(`**`Act_No`**, **`Set_No`**, `Exercise_Name`, `Muscle_Group`, `Parent_Exercise_Name`, `Reps`, `Weight_Kg`)

**Key Functional Dependencies Identified:**
* `A1`: `Act_No → Email, Sport, Date, Dur, Route_Name, Finish_Sec, Team_Name, Goals, Assists, Mins` *(full on key of `ACTIVITY_1NF`)*
* `A2`: `Email → Full_Name, DOB` *(transitive in `ACTIVITY_1NF`)*
* `A3`: `Route_Name → Dist_Km, Diff` *(transitive in `ACTIVITY_1NF`)*
* `A4`: `Team_Name → Team_Sport, Captain_Email` *(transitive in `ACTIVITY_1NF`)*
* `A5`: `Act_No, Set_No → Exercise_Name, Reps, Weight_Kg` *(full on key of `SET_1NF`)*
* `A6`: `Exercise_Name → Muscle_Group, Parent_Exercise_Name` *(transitive in `SET_1NF`)*

**2NF (Second Normal Form — Remove Partial Dependencies):**
* `ACTIVITY_1NF` has a single-attribute key (`Act_No`), so no partial dependencies exist.
* `SET_1NF` has composite key `(Act_No, Set_No)`, and every non-key attribute depends on the full key (no attribute depends solely on `Act_No` or solely on `Set_No`). Both relations are already in 2NF.

**3NF (Third Normal Form — Remove Transitive Dependencies A2, A3, A4, A6):**
Extract each non-key determinant into its own relation:
* `USERS_3NF(`**`Email`**, `Full_Name`, `DOB`)
* `ROUTES_3NF(`**`Route_Name`**, `Dist_Km`, `Diff`)
* `TEAMS_3NF(`**`Team_Name`**, `Team_Sport`, *`Captain_Email`*)
* `EXERCISES_3NF(`**`Exercise_Name`**, `Muscle_Group`, *`Parent_Exercise_Name`*)
* `WORKOUT_SETS_3NF(`***`Act_No`***, **`Set_No`**, *`Exercise_Name`*, `Reps`, `Weight_Kg`)
* `ACTIVITY_3NF(`**`Act_No`**, *`Email`*, `Sport`, `Date`, `Dur`, *`Route_Name`*, `Finish_Sec`, *`Team_Name`*, `Goals`, `Assists`, `Mins`)

**BCNF & Disjoint Subtype Decomposition:**
Every determinant in all six 3NF relations is a candidate key, so all six are in **BCNF**. Next, applying **Step 8 (Option 8A)** decomposes the sparse sport-specific columns out of `ACTIVITY_3NF` into `RUN_DETAILS(`***`Act_No`***, *`Route_Name`*, `Finish_Sec`)` and `FOOTBALL_STATS(`***`Act_No`***, *`Team_Name`*, `Goals`, `Assists`, `Mins`)`, eliminating `NULL` sparsity while preserving BCNF.

**Final Step (Surrogate Keys):**
Replacing mutable natural identifiers (`Email`, `Route_Name`, `Team_Name`, `Exercise_Name`) with `SERIAL` surrogates (`User_ID`, `Route_ID`, `Team_ID`, `Exercise_ID`, `Activity_ID`) while retaining `UNIQUE` constraints on the natural keys produces the exact Phase 5 tables `USERS`, `ROUTES`, `TEAMS`, `EXERCISES`, `ACTIVITIES`, `WORKOUT_SETS`, `RUN_DETAILS`, and `FOOTBALL_STATS`.

---

### 6.2 Proof B: Athlete Wellness, Recovery & Competition Roster Sheet

**UNF (Unnormalized Form):** An organizer/sports-science spreadsheet listing each athlete with repeating daily sleep/biometric readings and repeating competition enrollments.

| Email | Full_Name | Role | Daily_Wellness *(Log_Date, Bedtime, Wake, Light, Deep, Rem, RHR, Steps, Readiness)* | Competitions *(Comp_ID, Title, Organizer_Email, Sport, Metric, Sort, Reg_Dead, Start, End, Max_P, Reg_At, Score)* | Teams *(Team_Name, Joined_At)* |
|---|---|---|---|---|---|
| ali@fit.pk | Ali Raza | ATHLETE | 2026-10-05 (23:00–06:30, 240/110/100, RHR 56, 10200, 86); 2026-10-06 (23:30–06:15, 220/95/90, RHR 58, 9400, 79) | C1: Autumn 5K (org@fit.pk, RUN, Finish_Time_Sec, ASC, 10-01, 10-10, 10-20, 100, 09-25, 1620) | Lahore XI (2026-09-01) |
| sara@fit.pk | Sara Khan | ATHLETE | 2026-10-05 (22:45–06:45, 250/120/110, RHR 52, 12100, 91) | C1: Autumn 5K (org@fit.pk, RUN, Finish_Time_Sec, ASC, 10-01, 10-10, 10-20, 100, 09-26, 1545) | Lahore XI (2026-09-02) |

**1NF (Eliminate Repeating Groups):**
* `ATHLETE_1NF(`**`Email`**, `Full_Name`, `Role`)
* `WELLNESS_1NF(`**`Email`**, **`Log_Date`**, `Bedtime`, `Wake_Time`, `Light_Mins`, `Deep_Mins`, `Rem_Mins`, `Resting_HR`, `Daily_Steps`, `Readiness_Score`)
* `COMP_ENTRY_1NF(`**`Comp_ID`**, **`Email`**, `Title`, `Organizer_Email`, `Sport_Type`, `Scoring_Metric`, `Sort_Direction`, `Registration_Deadline`, `Start_Date`, `End_Date`, `Max_Participants`, `Registered_At`, `Verified_Score`)
* `TEAM_MEM_1NF(`**`Team_Name`**, **`Email`**, `Joined_At`)

**Functional Dependencies Identified:**
* `B1`: `Email → Full_Name, Role` *(full in `ATHLETE_1NF`)*
* `B2`: `Email, Log_Date → Bedtime, Wake_Time, Light_Mins, Deep_Mins, Rem_Mins, Resting_HR, Daily_Steps, Readiness_Score` *(full in `WELLNESS_1NF`)*
* `B3`: `Comp_ID → Title, Organizer_Email, Sport_Type, Scoring_Metric, Sort_Direction, Registration_Deadline, Start_Date, End_Date, Max_Participants` ***(partial dependency on part of composite key `(Comp_ID, Email)` in `COMP_ENTRY_1NF`!)***
* `B4`: `Comp_ID, Email → Registered_At, Verified_Score` *(full in `COMP_ENTRY_1NF`)*
* `B5`: `Team_Name, Email → Joined_At` *(full in `TEAM_MEM_1NF`)*

**2NF (Remove Partial Dependency B3):**
Split `COMP_ENTRY_1NF` into:
* `COMPETITIONS_2NF(`**`Comp_ID`**, *`Organizer_Email`*, `Title`, `Sport_Type`, `Scoring_Metric`, `Sort_Direction`, `Registration_Deadline`, `Start_Date`, `End_Date`, `Max_Participants`)
* `COMPETITION_ENTRIES_2NF(`***`Comp_ID`***, ***`Email`***, `Registered_At`, `Verified_Score`)

*(Now a competition can be created before anyone registers, and editing a competition's deadline updates a single row.)*

**3NF and BCNF:**
No transitive dependencies or non-key determinants remain in `ATHLETE_1NF`, `WELLNESS_1NF`, `COMPETITIONS_2NF`, `COMPETITION_ENTRIES_2NF`, or `TEAM_MEM_1NF`; all five relations are in **BCNF**.

**Final Vertical Partitioning & Surrogate Keys:**
* **`WELLNESS_1NF` vertical split into `SLEEP_RECORDS` and `DAILY_BIOMETRICS`:** Although both share natural key `(User_ID, Log_Date)`, an athlete frequently logs daily biometrics (steps, resting HR) on days without sleep-stage tracking—or logs sleep without wearable step counts. Splitting them into `SLEEP_RECORDS` (with surrogate `Sleep_ID`, `UQ(User_ID, Log_Date)`) and `DAILY_BIOMETRICS` (with surrogate `Biometric_ID`, `UQ(User_ID, Log_Date)`) avoids half-empty rows and enforces domain-specific `CHECK` constraints independently.
* Substituting `User_ID`, `Team_ID`, and `Competition_ID` surrogates produces the exact Phase 5 relations `USERS`, `SLEEP_RECORDS`, `DAILY_BIOMETRICS`, `COMPETITIONS`, `COMPETITION_ENTRIES`, and `TEAM_MEMBERS`.

---

## 7. Intentional Denormalization and Controlled Redundancy

### 7.1 Materialized Summary Table: `PERSONAL_RECORDS`
`PERSONAL_RECORDS(`**`PR_ID`**, *`User_ID`*, *`Exercise_ID`*, `Best_Weight_Kg`, `Achieved_Date`) with `UNIQUE (User_ID, Exercise_ID)` satisfies BCNF internally, but stores **cross-table redundant data** that could theoretically be derived by scanning `WORKOUT_SETS JOIN ACTIVITIES` for `MAX(Weight_Kg)` per `(User_ID, Exercise_ID)`.

**Why it is intentionally kept:**
* **Read performance (`NFR-01` / `NFR-02`):** Athlete profile dashboards, PR milestone feeds, and gym-lift competition verification query personal records constantly; computing `MAX(Weight_Kg)` across tens of thousands of `WORKOUT_SETS` rows on every profile view would degrade query latency.
* **Exact achievement tracking:** Recording `Achieved_Date` directly alongside `Best_Weight_Kg` gives instant $O(\log n)$ lookups via the `UNIQUE (User_ID, Exercise_ID)` index.

**How consistency anomalies are prevented:**

| Potential Redundancy Anomaly | Database Safeguard in FitVerse |
|---|---|
| Stale PR after logging a heavier set | Phase 8 `AFTER INSERT OR UPDATE` trigger on `WORKOUT_SETS` (`BR-07`) atomically upserts `PERSONAL_RECORDS` whenever `NEW.Weight_Kg > Best_Weight_Kg`. |
| Orphaned/inflated PR if a mistyped heavy set is edited down or deleted | Extended Phase 8 `AFTER UPDATE OR DELETE` trigger recalculates `MAX(Weight_Kg)` for `(User_ID, Exercise_ID)` (or deletes the PR row if no sets remain) so `PERSONAL_RECORDS` can never drift from `WORKOUT_SETS`. |
| Duplicate PR rows for the same lift | `UNIQUE (User_ID, Exercise_ID)` prevents duplicate rows declaratively. |

### 7.2 Derived Values Deliberately *Not* Stored
The following metrics are excluded from physical tables and computed on demand in Phase 7 views/queries to eliminate update anomalies:
* `Sleep_Duration_Mins` (`Light_Mins + Deep_Mins + Rem_Mins`)
* `Run_Pace_Min_Per_Km` (`(Finish_Time_Sec / 60.0) / Distance_Km`)
* `Session_Volume_Kg` (`SUM(Reps * Weight_Kg)` across `WORKOUT_SETS`)
* `Competition_Participant_Count` and `Leaderboard_Rank` (`RANK() OVER (...)` respecting `Sort_Direction`)
* `Athlete_Age` (derived from `Users.Date_Of_Birth` and `CURRENT_DATE`)

---

## 8. Cross-Phase Consistency Audit (Phases 1–4 Review)

Before locking the schema for Phase 6 SQL DDL, Phases 1–4 were audited against each other. Every discrepancy found and its resolution are documented below:

| # | Phase(s) | Finding / Inconsistency | Resolution in Phase 5 & Action Needed |
|---|---|---|---|
| 1 | 3 vs. 4 | **Relationship & attribute naming drift on `COMPETITION_ENTRIES`:** Phase 3 names the relationship `ENTERS` with column `Registered_At`, whereas Phase 4 ERD (`FitVerse_Phase4_ERD_v2_3.xml`) names it `COMPETES_IN` with attribute `Submitted_At`. | Standardized on Phase 3 / DDL name **`Registered_At`** (reflecting enrollment timestamp, distinct from score verification). Update `Submitted_At → Registered_At` in Phase 4 ERD before final report. |
| 2 | 3 vs. 4 | **Attribute name mismatch on `TEAMS`:** Phase 3 defines `TEAMS.Sport_Focus`, whereas Phase 4 ERD labels the oval `Sport_Type`. | Standardized on **`Sport_Focus`** (avoids confusion with `ACTIVITIES.Sport_Type` and `COMPETITIONS.Sport_Type`). Update Phase 4 ERD oval to `Sport_Focus`. |
| 3 | 3 vs. 4 | **Missing attribute in Phase 4 ERD:** Phase 3 defines `ACTIVITIES.Created_At`, which was omitted from the Phase 4 Chen ERD. | Retained **`Created_At`** in Phase 5 (`ACTIVITIES`) and Phase 6 DDL. Add `Created_At` oval to `ACTIVITIES` in Phase 4 ERD. |
| 4 | 3 vs. 4 | **Minor relationship label differences:** Phase 3 uses `FOLLOWS_ROUTE` and `PR_FOR_EXERCISE`; Phase 4 ERD abbreviates them to `ON_ROUTE` and `PR_FOR`. | Documented both names in Step 4 mapping table; no impact on relational table/column names. |
| 5 | 2 vs. 4 | **ERD notation reference mismatch:** Phase 2 SRS (Sections 1.1 and 11.1) refers to a "Crow's Foot ERD (Phase 4)", whereas Phase 4 was delivered in **Chen EER notation** and Phase 5 uses **Crow's Foot notation**. | Clarified here: Phase 4 = Chen EER (conceptual), Phase 5 = Crow's Foot (logical relational schema). Update Phase 2 SRS wording to "Chen EER (Phase 4) and Crow's Foot Relational Schema (Phase 5)" in a v2 revision if needed. |
| 6 | 1 vs. 2–3 | **Business rule count growth:** Phase 1 Proposal (Section 8) cites "10 business rules", while Phases 2 and 3 formalized **14 business rules (`BR-01` to `BR-14`)**. | Normal iterative refinement; Phase 5 traces all 14 rules (`BR-01`–`BR-14`) and proposes 3 edge-case rules below. |
| 7 | 3 vs. 4 | **`MEMBER_OF` participation on `TEAMS`:** Phase 3 specifies total participation for `TEAMS` (via captain auto-membership `BR-12`), while Phase 4 ERD drew a single line. | Phase 5 Crow's Foot diagram explicitly shows `||` to `|<` (`1:1..N`) from `TEAMS` to `TEAM_MEMBERS`, enforced procedurally by `sp_create_team` (`BR-12`). |
| 8 | 3 → 6/8 | **Missing domain & cross-table edge-case guards:** Nothing currently stops (a) logging `FOOTBALL_STATS` for a `GYM`/`RUN` team or non-member team, (b) an `'ATHLETE'` user creating a `COMPETITIONS` row instead of an `'ORGANIZER'`/`'ADMIN'`, or (c) `PERSONAL_RECORDS` drifting if a PR-setting workout set is edited down or deleted. | **Proposed for Phase 6/8:** `BR-15` (`FOOTBALL_STATS.Team_ID` must be a `'FOOTBALL'` team the athlete belongs to), `BR-16` (`COMPETITIONS.Organizer_ID` must hold role `'ORGANIZER'` or `'ADMIN'`), `BR-17` (recalculate `PERSONAL_RECORDS` on `WORKOUT_SETS` update/delete), plus Phase 6 `CHECK` rules for `Verified_Score >= 0`, `Duration_Mins <= 1440`, lowercase valid `Email`, `TRIM(name) <> ''`, and `Password_Hash` length $\ge 50$. |

---

## 9. Change Log (Phase 5)

| Change | Reason |
|---|---|
| Mapped 12 Phase 4 EER entities + 2 M:N relationships to **14 relations** and **18 foreign keys** | Standard 9-step Elmasri & Navathe mapping (including Step 8 Option 8A for disjoint specialization) |
| Defined 3-rule referential integrity policy (`RESTRICT`, `CASCADE`, `SET NULL`) for all 18 FKs | Enforces Phase 2 Section 5.1 permanent data retention and soft-delete rules |
| Standardized `TEAMS.Sport_Focus`, `COMPETITION_ENTRIES.Registered_At`, and `ACTIVITIES.Created_At` | Resolved naming/attribute drift between Phase 3 and Phase 4 ERD (Section 8, #1–#3) |
| Proposed `BR-15`, `BR-16`, `BR-17` and tighter Phase 6 `CHECK` constraints | Closes cross-table team/organizer/PR-delete edge cases before Phase 6 DDL |