# FitVerse: Entities, Attributes and Relationships (Phase 3)

**Members:** Muhammad Ammad Ali (BCSF25M022), Muhammad Kamil (BCSF25M044)

**Repository:** https://github.com/ammad-ali10/db-project-g13/  **DBMS:** PostgreSQL

The data model has 12 core entities (Section 1) and 16 relationships (Section 3). Two many-to-many relationships carry their own attributes and become associative tables in Phase 5 (Section 2), giving **14 tables** in total. Data types are PostgreSQL types. Foreign key (FK) attributes are listed so that this model matches the relational schema exactly; in the Phase 4 ERD they are represented by relationship lines.

---

## 1. Entities and Attributes

### 1.1 USERS
A registered athlete, organizer, analyst, or administrator on the platform.

| Attribute | Data type | Key | Nullable | Unique | Notes |
| --- | --- | --- | --- | --- | --- |
| `User_ID` | `SERIAL` | PK | No | Yes | Auto-generated |
| `Full_Name` | `VARCHAR(100)` | | No | No | |
| `Email` | `VARCHAR(255)` | | No | Yes | Unique login identifier |
| `Password_Hash` | `VARCHAR(255)` | | No | No | Salted cryptographic hash |
| `Date_Of_Birth` | `DATE` | | No | No | `CHECK (Date_Of_Birth < CURRENT_DATE)` |
| `Role` | `VARCHAR(20)` | | No | No | `CHECK IN ('ATHLETE', 'ORGANIZER', 'ANALYST', 'ADMIN')`; Default `'ATHLETE'` |
| `Is_Active` | `BOOLEAN` | | No | No | Default `TRUE` (soft-deactivation) |
| `Created_At` | `TIMESTAMP` | | No | No | Default `now()` |

### 1.2 TEAMS
A sports squad or community group led by one registered captain.

| Attribute | Data type | Key | Nullable | Unique | Notes |
| --- | --- | --- | --- | --- | --- |
| `Team_ID` | `SERIAL` | PK | No | Yes | Auto-generated |
| `Team_Name` | `VARCHAR(100)` | | No | Yes | |
| `Sport_Focus` | `VARCHAR(10)` | | No | No | `CHECK IN ('GYM', 'RUN', 'FOOTBALL')` |
| `Captain_ID` | `INT` | FK | No | No | $\rightarrow$ `USERS` |
| `Created_At` | `TIMESTAMP` | | No | No | Default `now()` |

### 1.3 SLEEP_RECORDS
One night of smartwatch sleep data for one athlete, capturing bedtime, wake time, and sleep stages. Total actual sleep and sleep quality score are derived in views rather than stored.

| Attribute | Data type | Key | Nullable | Unique | Notes |
| --- | --- | --- | --- | --- | --- |
| `Sleep_ID` | `SERIAL` | PK | No | Yes | Auto-generated |
| `User_ID` | `INT` | FK | No | Unique together: `(User_ID, Log_Date)` | $\rightarrow$ `USERS` |
| `Log_Date` | `DATE` | | No | Unique together: `(User_ID, Log_Date)` | Calendar date of wake-up |
| `Bedtime` | `TIMESTAMP` | | No | No | |
| `Wake_Time` | `TIMESTAMP` | | No | No | `CHECK (Wake_Time > Bedtime)` |
| `Light_Mins` | `INT` | | No | No | `CHECK (>= 0)` |
| `Deep_Mins` | `INT` | | No | No | `CHECK (>= 0)` |
| `Rem_Mins` | `INT` | | No | No | `CHECK (>= 0)`; table `CHECK (Light_Mins + Deep_Mins + Rem_Mins <= EXTRACT(EPOCH FROM (Wake_Time - Bedtime)) / 60)` |

### 1.4 DAILY_BIOMETRICS
Independent daily smartwatch health vitals for one athlete on one calendar date (never duplicates workout totals).

| Attribute | Data type | Key | Nullable | Unique | Notes |
| --- | --- | --- | --- | --- | --- |
| `Biometric_ID` | `SERIAL` | PK | No | Yes | Auto-generated |
| `User_ID` | `INT` | FK | No | Unique together: `(User_ID, Log_Date)` | $\rightarrow$ `USERS` |
| `Log_Date` | `DATE` | | No | Unique together: `(User_ID, Log_Date)` | |
| `Resting_HR` | `INT` | | No | No | `CHECK (Resting_HR BETWEEN 30 AND 140)` |
| `Daily_Steps` | `INT` | | No | No | `CHECK (Daily_Steps BETWEEN 0 AND 100000)` |
| `Readiness_Score` | `INT` | | No | No | `CHECK (Readiness_Score BETWEEN 1 AND 100)` |

### 1.5 ROUTES
A standardized, administrator-curated outdoor running path with a fixed distance.

| Attribute | Data type | Key | Nullable | Unique | Notes |
| --- | --- | --- | --- | --- | --- |
| `Route_ID` | `SERIAL` | PK | No | Yes | Auto-generated |
| `Route_Name` | `VARCHAR(100)` | | No | Yes | e.g., *Canal Bank 5K Loop* |
| `Distance_Km` | `NUMERIC(5,2)` | | No | No | `CHECK (Distance_Km > 0)` |
| `Difficulty` | `VARCHAR(10)` | | No | No | `CHECK IN ('EASY', 'MODERATE', 'HARD')` |

### 1.6 EXERCISES
Master catalog of gym exercises with a self-referencing hierarchy linking variations to base movements.

| Attribute | Data type | Key | Nullable | Unique | Notes |
| --- | --- | --- | --- | --- | --- |
| `Exercise_ID` | `SERIAL` | PK | No | Yes | Auto-generated |
| `Exercise_Name` | `VARCHAR(100)` | | No | Yes | |
| `Muscle_Group` | `VARCHAR(50)` | | No | No | e.g., Chest, Legs, Back |
| `Parent_Exercise_ID` | `INT` | FK | Yes | No | $\rightarrow$ `EXERCISES`; `NULL` for base exercise; `CHECK (Parent_Exercise_ID <> Exercise_ID)` |

### 1.7 ACTIVITIES
Supertype entity recording every logged athletic session across gym, running, and football.

| Attribute | Data type | Key | Nullable | Unique | Notes |
| --- | --- | --- | --- | --- | --- |
| `Activity_ID` | `SERIAL` | PK | No | Yes | Auto-generated |
| `User_ID` | `INT` | FK | No | No | $\rightarrow$ `USERS` |
| `Sport_Type` | `VARCHAR(10)` | | No | No | `CHECK IN ('GYM', 'RUN', 'FOOTBALL')` |
| `Activity_Date` | `DATE` | | No | No | `CHECK (Activity_Date <= CURRENT_DATE)` |
| `Duration_Mins` | `INT` | | No | No | `CHECK (Duration_Mins > 0)` |
| `Created_At` | `TIMESTAMP` | | No | No | Default `now()` |

### 1.8 WORKOUT_SETS
Weak entity owned by `ACTIVITIES`: one ordered strength set performed during a `GYM` activity. `Set_Number` is the partial key.

| Attribute | Data type | Key | Nullable | Unique | Notes |
| --- | --- | --- | --- | --- | --- |
| `Activity_ID` | `INT` | PK, FK | No | Unique together: `(Activity_ID, Set_Number)` (PK) | $\rightarrow$ `ACTIVITIES` (identifying, `ON DELETE CASCADE`) |
| `Set_Number` | `INT` | PK (partial key) | No | Unique together: `(Activity_ID, Set_Number)` (PK) | `CHECK (Set_Number > 0)` |
| `Exercise_ID` | `INT` | FK | No | No | $\rightarrow$ `EXERCISES` |
| `Reps` | `INT` | | No | No | `CHECK (Reps BETWEEN 1 AND 200)` |
| `Weight_Kg` | `NUMERIC(5,2)` | | No | No | `CHECK (Weight_Kg > 0 AND Weight_Kg <= 500)` |

### 1.9 RUN_DETAILS
1:1 specialization subtype of `ACTIVITIES` for `RUN` sessions. Distance belongs to `ROUTES` (not duplicated here) to preserve 3NF; average pace is derived in views.

| Attribute | Data type | Key | Nullable | Unique | Notes |
| --- | --- | --- | --- | --- | --- |
| `Activity_ID` | `INT` | PK, FK | No | Yes | $\rightarrow$ `ACTIVITIES` (`ON DELETE CASCADE`) |
| `Route_ID` | `INT` | FK | No | No | $\rightarrow$ `ROUTES` |
| `Finish_Time_Sec` | `INT` | | No | No | `CHECK (Finish_Time_Sec > 0)` |

### 1.10 FOOTBALL_STATS
1:1 specialization subtype of `ACTIVITIES` for `FOOTBALL` matches.

| Attribute | Data type | Key | Nullable | Unique | Notes |
| --- | --- | --- | --- | --- | --- |
| `Activity_ID` | `INT` | PK, FK | No | Yes | $\rightarrow$ `ACTIVITIES` (`ON DELETE CASCADE`) |
| `Team_ID` | `INT` | FK | No | No | $\rightarrow$ `TEAMS` |
| `Goals` | `INT` | | No | No | Default `0`; `CHECK (Goals >= 0)` |
| `Assists` | `INT` | | No | No | Default `0`; `CHECK (Assists >= 0)` |
| `Minutes_Played` | `INT` | | No | No | `CHECK (Minutes_Played BETWEEN 1 AND 130)` |

### 1.11 PERSONAL_RECORDS
Deliberate, trigger-maintained summary storing each athlete's current highest verified weight lifted per exercise for O(1) profile lookups.

| Attribute | Data type | Key | Nullable | Unique | Notes |
| --- | --- | --- | --- | --- | --- |
| `PR_ID` | `SERIAL` | PK | No | Yes | Auto-generated |
| `User_ID` | `INT` | FK | No | Unique together: `(User_ID, Exercise_ID)` | $\rightarrow$ `USERS` |
| `Exercise_ID` | `INT` | FK | No | Unique together: `(User_ID, Exercise_ID)` | $\rightarrow$ `EXERCISES` |
| `Best_Weight_Kg` | `NUMERIC(5,2)` | | No | No | `CHECK (Best_Weight_Kg > 0 AND Best_Weight_Kg <= 500)` |
| `Achieved_Date` | `DATE` | | No | No | Date of the activity that set the record |

### 1.12 COMPETITIONS
A sport-specific community challenge with a defined scoring metric, ranking direction, registration deadline, active window, and participant cap.

| Attribute | Data type | Key | Nullable | Unique | Notes |
| --- | --- | --- | --- | --- | --- |
| `Competition_ID` | `SERIAL` | PK | No | Yes | Auto-generated |
| `Organizer_ID` | `INT` | FK | No | No | $\rightarrow$ `USERS` |
| `Title` | `VARCHAR(120)` | | No | No | |
| `Sport_Type` | `VARCHAR(10)` | | No | No | `CHECK IN ('GYM', 'RUN', 'FOOTBALL')` |
| `Scoring_Metric` | `VARCHAR(25)` | | No | No | `CHECK IN ('FASTEST_RUN_SEC', 'TOTAL_DISTANCE_KM', 'MAX_WEIGHT_KG', 'TOTAL_GOALS')` |
| `Sort_Direction` | `VARCHAR(4)` | | No | No | `CHECK IN ('ASC', 'DESC')`; composite `CHECK` enforces valid `(Sport_Type, Scoring_Metric, Sort_Direction)` |
| `Registration_Deadline` | `TIMESTAMP` | | No | No | `CHECK (Registration_Deadline::DATE <= Start_Date)` |
| `Start_Date` | `DATE` | | No | No | |
| `End_Date` | `DATE` | | No | No | `CHECK (End_Date >= Start_Date)` |
| `Max_Participants` | `INT` | | No | No | `CHECK (Max_Participants >= 2)` |

---

## 2. Many-to-Many Relationships That Become Tables

### 2.1 TEAM_MEMBERS
Many-to-many relationship `MEMBER_OF` between `TEAMS` and `USERS`, storing when each athlete joined the squad.

| Attribute | Data type | Key | Nullable | Unique | Notes |
| --- | --- | --- | --- | --- | --- |
| `Team_ID` | `INT` | PK, FK | No | Unique together: `(Team_ID, User_ID)` (PK) | $\rightarrow$ `TEAMS` |
| `User_ID` | `INT` | PK, FK | No | Unique together: `(Team_ID, User_ID)` (PK) | $\rightarrow$ `USERS` |
| `Joined_At` | `TIMESTAMP` | | No | No | Default `now()` |

### 2.2 COMPETITION_ENTRIES
Many-to-many relationship `ENTERS` between `COMPETITIONS` and `USERS`, storing registration time and the athlete's verified competition score.

| Attribute | Data type | Key | Nullable | Unique | Notes |
| --- | --- | --- | --- | --- | --- |
| `Competition_ID` | `INT` | PK, FK | No | Unique together: `(Competition_ID, User_ID)` (PK) | $\rightarrow$ `COMPETITIONS` |
| `User_ID` | `INT` | PK, FK | No | Unique together: `(Competition_ID, User_ID)` (PK) | $\rightarrow$ `USERS` |
| `Registered_At` | `TIMESTAMP` | | No | No | Default `now()` |
| `Verified_Score` | `NUMERIC(10,2)` | | Yes | No | `NULL` until computed from qualifying activities |

---

## 3. Relationships

Participation: **total** means every instance of that entity must take part; **partial** means it may not.

| # | Relationship | Plain English | Cardinality | Participation |
| --- | --- | --- | --- | --- |
| 1 | `CAPTAINS` (`USERS` – `TEAMS`) | One user can captain many teams; a team has exactly one captain. | 1:N | `TEAMS` total, `USERS` partial |
| 2 | `MEMBER_OF` (`USERS` – `TEAMS`) | A user can join many teams; a team can have many members (via `TEAM_MEMBERS`, attribute: `Joined_At`). | M:N | `TEAMS` total (captain), `USERS` partial |
| 3 | `LOGS_SLEEP` (`USERS` – `SLEEP_RECORDS`) | One user logs many nightly sleep records; a sleep record belongs to exactly one user. | 1:N | `SLEEP_RECORDS` total, `USERS` partial |
| 4 | `LOGS_BIOMETRICS` (`USERS` – `DAILY_BIOMETRICS`) | One user logs many daily biometric records; a biometric record belongs to exactly one user. | 1:N | `DAILY_BIOMETRICS` total, `USERS` partial |
| 5 | `PERFORMS` (`USERS` – `ACTIVITIES`) | One user performs many activities; an activity is performed by exactly one user. | 1:N | `ACTIVITIES` total, `USERS` partial |
| 6 | `HAS_SETS` (`ACTIVITIES` – `WORKOUT_SETS`), identifying | One gym activity has many workout sets; a workout set belongs to exactly one activity and is identified by `(Activity_ID, Set_Number)`. | 1:N | `WORKOUT_SETS` total, `ACTIVITIES` partial |
| 7 | `USES_EXERCISE` (`EXERCISES` – `WORKOUT_SETS`) | One exercise is performed in many workout sets; a workout set is for exactly one exercise. | 1:N | `WORKOUT_SETS` total, `EXERCISES` partial |
| 8 | `VARIATION_OF` (`EXERCISES` – `EXERCISES`), recursive | One base exercise can have many child variations; a variation has at most one parent exercise. | 1:N | both partial |
| 9 | `HAS_RUN_DETAILS` (`ACTIVITIES` – `RUN_DETAILS`), specialization | An activity has at most one run-details record; a run-details record belongs to exactly one `RUN` activity. | 1:1 | `RUN_DETAILS` total, `ACTIVITIES` partial |
| 10 | `FOLLOWS_ROUTE` (`ROUTES` – `RUN_DETAILS`) | One route is used in many runs; a run follows exactly one standardized route. | 1:N | `RUN_DETAILS` total, `ROUTES` partial |
| 11 | `HAS_FOOTBALL_STATS` (`ACTIVITIES` – `FOOTBALL_STATS`), specialization | An activity has at most one football-stats record; a football-stats record belongs to exactly one `FOOTBALL` activity. | 1:1 | `FOOTBALL_STATS` total, `ACTIVITIES` partial |
| 12 | `PLAYED_FOR` (`TEAMS` – `FOOTBALL_STATS`) | One team is represented in many football match logs; a football match log is recorded for exactly one team. | 1:N | `FOOTBALL_STATS` total, `TEAMS` partial |
| 13 | `HOLDS_PR` (`USERS` – `PERSONAL_RECORDS`) | One user holds many personal records; a personal record belongs to exactly one user. | 1:N | `PERSONAL_RECORDS` total, `USERS` partial |
| 14 | `PR_FOR_EXERCISE` (`EXERCISES` – `PERSONAL_RECORDS`) | One exercise has many personal records across athletes; a personal record is for exactly one exercise. | 1:N | `PERSONAL_RECORDS` total, `EXERCISES` partial |
| 15 | `ORGANIZES` (`USERS` – `COMPETITIONS`) | One user can organize many competitions; a competition is organized by exactly one user. | 1:N | `COMPETITIONS` total, `USERS` partial |
| 16 | `ENTERS` (`USERS` – `COMPETITIONS`) | A user can enter many competitions; a competition can have many entrants (via `COMPETITION_ENTRIES`, attributes: `Registered_At`, `Verified_Score`). | M:N | both partial |

**Summary:** Two 1:1 specialization relationships (9, 11), two M:N relationships (2, 16), one 1:N identifying relationship with a weak entity (6), one 1:N recursive hierarchy relationship (8), and ten standard 1:N relationships.

---

## 4. Weak Entities and Special Attributes

| Kind | Where | Explanation |
| --- | --- | --- |
| **Weak entity** | `WORKOUT_SETS` | Has no standalone identity outside its parent gym session. Owner: `ACTIVITIES`, identifying relationship `HAS_SETS`, partial key `Set_Number`. Primary key: `(Activity_ID, Set_Number)`. |
| **Specialization / Generalization** | `ACTIVITIES` $\rightarrow$ `RUN_DETAILS`, `FOOTBALL_STATS` (and `WORKOUT_SETS` for `GYM`) | Disjoint specialization by `Sport_Type`: shared fields (`User_ID`, `Activity_Date`, `Duration_Mins`) sit in `ACTIVITIES`, while sport-specific fields sit in their respective child tables, avoiding sparse `NULL` columns. |
| **Associative entities** | `TEAM_MEMBERS`, `COMPETITION_ENTRIES` | Resolve M:N relationships while carrying relationship attributes (`Joined_At`; `Registered_At`, `Verified_Score`). |
| **Composite attribute** | `COMPETITIONS.Competition_Window` | Composed of `Start_Date` and `End_Date`; stored as two simple `DATE` attributes for range queries. |
| **Composite attribute** | `SLEEP_RECORDS.Sleep_Stages` | Composed of `Light_Mins`, `Deep_Mins`, and `Rem_Mins`; stored separately to validate bounds and compute restorative sleep share. |
| **Multivalued attribute** | Sets performed in a gym session | An athlete performs multiple sets per session; modeled as weak entity `WORKOUT_SETS` instead of a multivalued column. |
| **Derived attribute** | `SLEEP_RECORDS.Total_Sleep_Mins` & `Sleep_Quality_Score` | Computed in views from `Light_Mins + Deep_Mins + Rem_Mins` and restorative ratio; never stored to avoid redundancy. |
| **Derived attribute** | `RUN_DETAILS.Avg_Pace_Min_Km` | Computed in views as `(Finish_Time_Sec / 60.0) / ROUTES.Distance_Km`; never stored. |
| **Controlled redundancy** | `PERSONAL_RECORDS.Best_Weight_Kg` | Derivable from `MAX(WORKOUT_SETS.Weight_Kg)`, but intentionally materialized and kept consistent via an `AFTER INSERT OR UPDATE` trigger for O(1) athlete profile lookups. |

---

## 5. Business Rules and How the Database Enforces Them

| ID | Rule | PostgreSQL Enforcement |
| --- | --- | --- |
| **BR-01** | `RUN_DETAILS` only references `RUN` activities; `WORKOUT_SETS` only `GYM`; `FOOTBALL_STATS` only `FOOTBALL`. | `BEFORE INSERT OR UPDATE` trigger on each subtype checking parent `ACTIVITIES.Sport_Type`. |
| **BR-02** | `Wake_Time > Bedtime`, stage minutes $\ge 0$, and `Light_Mins + Deep_Mins + Rem_Mins` $\le$ elapsed time in bed. | Table-level `CHECK` constraints on `SLEEP_RECORDS`. |
| **BR-03** | Sleep quality score (0–100) is derived dynamically from actual sleep duration (up to 60 pts) and Deep + REM share (up to 40 pts). | Deterministic PostgreSQL function / `v_sleep_quality` view. |
| **BR-04** | At most one `SLEEP_RECORDS` row and one `DAILY_BIOMETRICS` row per athlete per `Log_Date`. | `UNIQUE (User_ID, Log_Date)` on both tables. |
| **BR-05** | Activity and health metrics stay within realistic physiological bounds. | Column-level `CHECK` constraints on `ACTIVITIES`, `WORKOUT_SETS`, `RUN_DETAILS`, `FOOTBALL_STATS`, and `DAILY_BIOMETRICS`. |
| **BR-06** | An exercise cannot reference itself as `Parent_Exercise_ID`, and circular parent chains are rejected. | `CHECK (Parent_Exercise_ID <> Exercise_ID)` + `BEFORE INSERT OR UPDATE` trigger checking ancestry via recursive CTE. |
| **BR-07** | Logging or updating a heavier gym set automatically inserts or updates `PERSONAL_RECORDS`. | `AFTER INSERT OR UPDATE` trigger on `WORKOUT_SETS`. |
| **BR-08** | Team names are unique, every team has a captain who is auto-added to `TEAM_MEMBERS`, and no duplicate memberships are allowed. | `UNIQUE (Team_Name)`, `FK (Captain_ID)`, `PK (Team_ID, User_ID)`, and `sp_create_team` stored procedure. |
| **BR-09** | Competitions must use a valid `(Sport_Type, Scoring_Metric, Sort_Direction)` tuple. | Composite `CHECK` constraint on `COMPETITIONS`. |
| **BR-10** | Competition dates must satisfy `Registration_Deadline <= Start_Date <= End_Date`. | Table-level `CHECK` constraints on `COMPETITIONS`. |
| **BR-11** | No athlete may register after `Registration_Deadline` has passed. | `BEFORE INSERT` trigger on `COMPETITION_ENTRIES` + check inside `sp_register_competition`. |
| **BR-12** | Competition entries never exceed `Max_Participants`, even under simultaneous sign-ups. | Stored procedure `sp_register_competition` using `SELECT ... FOR UPDATE` row locking + `BEFORE INSERT` capacity trigger. |
| **BR-13** | One entry per athlete per competition; `Verified_Score` is computed strictly from qualifying logged activities inside `[Start_Date, End_Date]`. | `PK (Competition_ID, User_ID)` + `sp_refresh_competition_scores` stored procedure. |
| **BR-14** | User e-mails, route names, and exercise names are unique; `Set_Number` is unique per gym activity. | `UNIQUE` constraints on `Email`, `Route_Name`, `Exercise_Name` and `PK (Activity_ID, Set_Number)`. |