# FitVerse | Phase 5: Relational schema and normalization
**Group 13 — Muhammad Ammad Ali (BCSF25M022), Muhammad Kamil (BCSF25M044)**

**Repository:** https://github.com/ammad-ali10/db-project-g13/ | **DBMS:** PostgreSQL 16

## Mapping from ERD
1. Strong entities become Users, Teams, SleepRecords, DailyBiometrics, Routes, Exercises, Activities, PersonalRecords, CompetitionMetrics and Competitions.
2. Weak WorkoutSets uses the owner PK plus set_number as its composite PK.
3. Binary 1:1 subtypes RunDetails and FootballStats use activity_id as PK/FK, with dependent delete CASCADE.
4. For every 1:N (including recursive Exercises), place the parent key on the child side.
5. TeamMembers and CompetitionEntries resolve M:N with composite PKs and association attributes.
6. Multivalued sets and membership are separate relations; no repeating columns.
7. No remaining n-ary relationship; the needed associations are binary.
8. Disjoint specialization uses superclass + subclass tables (Option 8A); GYM uses dependent sets.
9. No union category is needed. CompetitionMetrics is a normalized reference catalog.

## Complete relational schema
Bold notation is avoided in this table for readability; each relation's keys are listed explicitly.
| Relation | Attributes | Primary key | Alternate unique key |
| --- | --- | --- | --- |
| users | user_id, full_name, email, password_hash, date_of_birth, role, is_active, created_at | user_id | email |
| teams | team_id, team_name, sport_focus, captain_id, created_at | team_id | team_name |
| team_members | team_id, user_id, joined_at | team_id, user_id | — |
| sleep_records | sleep_id, user_id, log_date, bedtime, wake_time, light_mins, deep_mins, rem_mins | sleep_id | user_id, log_date |
| daily_biometrics | biometric_id, user_id, log_date, resting_hr, daily_steps, readiness_score | biometric_id | user_id, log_date |
| routes | route_id, route_name, distance_km, difficulty | route_id | route_name |
| exercises | exercise_id, exercise_name, muscle_group, parent_exercise_id | exercise_id | exercise_name |
| activities | activity_id, user_id, sport_type, activity_date, duration_mins, created_at | activity_id | — |
| workout_sets | activity_id, set_number, exercise_id, reps, weight_kg | activity_id, set_number | — |
| run_details | activity_id, route_id, finish_time_sec | activity_id | — |
| football_stats | activity_id, team_id, goals, assists, minutes_played | activity_id | — |
| personal_records | pr_id, user_id, exercise_id, best_weight_kg, achieved_date | pr_id | user_id, exercise_id |
| competition_metrics | scoring_metric, sport_type, sort_direction | scoring_metric | — |
| competitions | competition_id, organizer_id, title, scoring_metric, route_id, registration_deadline, start_date, end_date, max_participants | competition_id | — |
| competition_entries | competition_id, user_id, registered_at, verified_score | competition_id, user_id | — |

## Referential actions
CASCADE removes dependent rows (sets, subtypes and deleted team rosters). RESTRICT preserves referenced history and catalog identity. SET NULL detaches a variation if an unused parent exercise is removed.

| Child FK | Parent | Action |
| --- | --- | --- |
| teams.captain_id | users | RESTRICT |
| team_members.team_id | teams | CASCADE |
| team_members.user_id | users | RESTRICT |
| sleep_records.user_id | users | RESTRICT |
| daily_biometrics.user_id | users | RESTRICT |
| exercises.parent_exercise_id | exercises | SET NULL |
| activities.user_id | users | RESTRICT |
| workout_sets.activity_id | activities | CASCADE |
| workout_sets.exercise_id | exercises | RESTRICT |
| run_details.activity_id | activities | CASCADE |
| run_details.route_id | routes | RESTRICT |
| football_stats.activity_id | activities | CASCADE |
| football_stats.team_id | teams | RESTRICT |
| personal_records.user_id | users | RESTRICT |
| personal_records.exercise_id | exercises | RESTRICT |
| competitions.organizer_id | users | RESTRICT |
| competitions.scoring_metric | competition_metrics | RESTRICT |
| competitions.route_id | routes | RESTRICT |
| competition_entries.competition_id | competitions | RESTRICT |
| competition_entries.user_id | users | RESTRICT |

## Functional dependencies and normal form
All FDs are based on declared keys and domain constraints, not accidental sample values. X → remaining attributes abbreviates the full dependency; each RHS attribute can be split into a singleton.

| Relation | Candidate key(s) | FDs | Normal form |
| --- | --- | --- | --- |
| users | user_id; email | user_id → remaining attributes; email → user_id | BCNF |
| teams | team_id; team_name | team_id → remaining attributes; team_name → team_id | BCNF |
| team_members | team_id, user_id | team_id, user_id → remaining attributes | BCNF |
| sleep_records | sleep_id; user_id, log_date | sleep_id → remaining attributes; user_id, log_date → sleep_id; wake_time → log_date | Intentional generated-column exception (not 3NF/BCNF as stored) |
| daily_biometrics | biometric_id; user_id, log_date | biometric_id → remaining attributes; user_id, log_date → biometric_id | BCNF |
| routes | route_id; route_name | route_id → remaining attributes; route_name → route_id | BCNF |
| exercises | exercise_id; exercise_name | exercise_id → remaining attributes; exercise_name → exercise_id | BCNF |
| activities | activity_id | activity_id → remaining attributes | BCNF |
| workout_sets | activity_id, set_number | activity_id, set_number → remaining attributes | BCNF |
| run_details | activity_id | activity_id → remaining attributes | BCNF |
| football_stats | activity_id | activity_id → remaining attributes | BCNF |
| personal_records | pr_id; user_id, exercise_id | pr_id → remaining attributes; user_id, exercise_id → pr_id | BCNF within relation; cross-table cache |
| competition_metrics | scoring_metric; sport_type, sort_direction (implied by fixed tuple CHECK) | scoring_metric → remaining attributes; sport_type, sort_direction → scoring_metric | BCNF |
| competitions | competition_id | competition_id → remaining attributes | BCNF |
| competition_entries | competition_id, user_id | competition_id, user_id → remaining attributes | BCNF within relation; cross-table cache |


## Proof A: training log from UNF to BCNF
UNF: a coach spreadsheet stores one session with user information, route or football team details, and a repeating list of sets. Updating a route name or exercise muscle group in multiple rows causes update anomalies; deleting the only activity can lose catalog data.

1NF: separate repeated SETS(ActNo, SetNo, ExerciseName, MuscleGroup, ParentExercise, Reps, Weight) from ACTIVITY(ActNo, Email, Name, DOB, Sport, Date, Duration, RouteName, RouteDistance, Difficulty, FinishSec, TeamName, TeamSport, CaptainEmail, Goals, Assists, Minutes). Atomic attributes only.

Key FDs: ActNo → session attributes; Email → Name,DOB; RouteName → Distance,Difficulty; TeamName → TeamSport,CaptainEmail; (ActNo,SetNo) → ExerciseName, Reps, Weight; ExerciseName → MuscleGroup,ParentExercise.

2NF: ACTIVITY single primary key has no partial dependency. SETS has key (ActNo, SetNo); exercise and recorded reps/weight depend on the full key, so no partial dependency. Both are 2NF but still have non-key determinants.

3NF: extract USERS(Email,Name,DOB), ROUTES(RouteName,Distance,Difficulty), TEAMS(TeamName,TeamSport,CaptainEmail), EXERCISES(ExerciseName,MuscleGroup,ParentExercise), then retain ACTIVITY(ActNo,Email,Sport,Date,Duration,RouteName,FinishSec,TeamName,Goals,Assists,Minutes) and SETS(ActNo,SetNo,ExerciseName,Reps,Weight). Each decomposition joins on the determinant key, making it lossless and preserving the stated FDs.

BCNF: every determinant in the decomposed base relations is a superkey under these assumptions. Specialize ACTIVITY into Activities + RunDetails + FootballStats; Gym sets use the weak sets relation. Replace mutable natural identifiers with surrogate IDs and retain unique natural keys; references use the surrogate IDs. Optional details are represented by child rows, not null-filled columns.

## Proof B: competition enrollment and wearable logs
UNF: athlete account has repeated wellness days, team memberships and competition entries. Each entry repeats title, organizer, sport, scoring method, direction, dates, cap and score.

1NF: ATHLETE(Email,Name,Role); WELLNESS(Email,LogDate,Bedtime,WakeTime,Light,Deep,REM,HR,Steps,Readiness); COMP_ENTRY(CompetitionID,Email,Title,Organizer,Metric,Sport,Direction,Route,Deadline,Start,End,Capacity,RegisteredAt,Score); MEMBERSHIP(TeamName,Email,JoinedAt).

2NF: COMP_ENTRY's (CompetitionID,Email) composite key has partial dependency CompetitionID → title, organizer, metric, sport, direction, route, date window, capacity. Decompose into COMPETITIONS_2NF(CompetitionID,... configuration ...) and ENTRIES(CompetitionID,Email,RegisteredAt,Score). Each enrollment attribute depends on both key parts.

3NF: COMPETITIONS_2NF has Metric → Sport,Direction. Because Metric is not its superkey, split COMPETITION_METRICS(Metric,Sport,Direction) and COMPETITIONS(CompetitionID,Title,Organizer,Metric,Route,Deadline,Start,End,Capacity). The common attribute Metric is the key of the catalog, making the join lossless and the dependency enforceable in the catalog. Fastest events require a selected route, others NULL; the same metric can have many competitions on different routes.

WELLNESS is separated into SleepRecords and DailyBiometrics to allow independent missing observations. WakeTime → date is a real dependency: in the normalized logical sleep record use WakeTime and atomic stages; derive date in projection. The physical PostgreSQL stored generated log_date is an explicitly justified exception to strict 3NF/BCNF to simplify one-night uniqueness and daily joins. It is not independently writable and cannot drift. DailyBiometrics has its own (user_id,log_date) alternate key. Replace natural athlete/team IDs with surrogates.

## Intentional redundant summaries and safeguards
- SleepRecords.log_date: deterministic generated column; no manual updates; UNIQUE(user_id,log_date) enforces the date rule.
- PersonalRecords: key-dependent cached maximum and earliest achievement date, derivable from raw set/activity records. Live view calculates correct value without relying on refresh. Phase 8 must update old and new keys on changes and handle deletes, cascades and concurrency.
- CompetitionEntries.verified_score: nullable cached snapshot. The live score view computes the source-of-truth, matching required sport/date/route, no qualifying rows => NULL; real zero retains a score. Phase 8 transactional refresh must keep it synchronized.
- Sleep total, pace, hierarchy totals, rank, and participant count are not stored as manually writable data.

The revised schema therefore has fourteen BCNF relations (including the two internally BCNF cache tables) and one documented generated-column exception. The earlier all-BCNF claim was corrected. All 15 relations and 20 foreign keys appear in the Phase 4 vector ERD and Phase 6 DDL.
