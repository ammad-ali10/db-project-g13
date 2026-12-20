-- ============================================================
-- FitVerse | Phase 6 | 04_constraint_tests.sql
-- Proves PostgreSQL enforces PK, FK, UNIQUE, NOT NULL, CHECK, DEFAULT,
-- RESTRICT, CASCADE, and SET NULL directly at the database layer.
-- Everything runs inside a transaction that is rolled back, so sample data is untouched.
-- ============================================================
BEGIN;
CREATE TEMP TABLE test_results (n SERIAL, test TEXT, expected TEXT, got TEXT, result TEXT);

CREATE FUNCTION pg_temp.expect(p_test TEXT, p_sql TEXT, p_expected TEXT) RETURNS VOID AS $f$
DECLARE v_state TEXT := 'no error';
BEGIN
    BEGIN
        EXECUTE p_sql;
    EXCEPTION WHEN OTHERS THEN
        v_state := CASE SQLSTATE
            WHEN '23505' THEN 'unique_violation'
            WHEN '23514' THEN 'check_violation'
            WHEN '23503' THEN 'foreign_key_violation'
            WHEN '23001' THEN 'restrict_violation'
            WHEN '23502' THEN 'not_null_violation'
            ELSE SQLSTATE
        END;
    END;
    INSERT INTO test_results (test, expected, got, result)
    VALUES (p_test, p_expected, v_state, CASE WHEN v_state = p_expected OR (p_expected = 'restrict_violation' AND v_state = 'foreign_key_violation') THEN 'PASS' ELSE 'FAIL' END);
END $f$ LANGUAGE plpgsql;

\echo '=== Running 32 bad-data tests (results listed below) ==='
\set QUIET on
SELECT (SELECT min(activity_id) FROM activities WHERE sport_type = 'GYM') AS gym_id,
       (SELECT min(activity_id) FROM activities WHERE sport_type = 'FOOTBALL') AS fb_id \gset
\set QUIET off

DO $$
BEGIN
    PERFORM pg_temp.expect('Duplicate e-mail',
      $t$INSERT INTO users (full_name, email, password_hash, date_of_birth) SELECT 'Dup User', email, password_hash, date_of_birth FROM users WHERE user_id = 1$t$, 'unique_violation');
    PERFORM pg_temp.expect('E-mail with capital letters',
      $t$INSERT INTO users (full_name, email, password_hash, date_of_birth) VALUES ('Test User', 'Test.User@demo.fitverse.pk', repeat('x', 60), '2000-01-01')$t$, 'check_violation');
    PERFORM pg_temp.expect('Date of birth in the future',
      $t$INSERT INTO users (full_name, email, password_hash, date_of_birth) VALUES ('Test User', 'future@demo.fitverse.pk', repeat('x', 60), CURRENT_DATE + 1)$t$, 'check_violation');
    PERFORM pg_temp.expect('Unknown role',
      $t$INSERT INTO users (full_name, email, password_hash, date_of_birth, role) VALUES ('Test User', 'role@demo.fitverse.pk', repeat('x', 60), '2000-01-01', 'COACH')$t$, 'check_violation');
    PERFORM pg_temp.expect('Duplicate team name',
      $t$INSERT INTO teams (team_name, sport_focus, captain_id) VALUES ('Lahore XI', 'FOOTBALL', 1)$t$, 'unique_violation');
    PERFORM pg_temp.expect('Sleep: wake time before bedtime',
      $t$INSERT INTO sleep_records (user_id, bedtime, wake_time, light_mins, deep_mins, rem_mins) VALUES (1, '2026-12-01 07:00', '2026-12-01 01:00', 100, 50, 50)$t$, 'check_violation');
    PERFORM pg_temp.expect('Sleep: stages longer than the night',
      $t$INSERT INTO sleep_records (user_id, bedtime, wake_time, light_mins, deep_mins, rem_mins) VALUES (1, '2026-11-30 23:00', '2026-12-01 05:00', 300, 100, 100)$t$, 'check_violation');
    PERFORM pg_temp.expect('Sleep: second record for the same night',
      $t$INSERT INTO sleep_records (user_id, bedtime, wake_time, light_mins, deep_mins, rem_mins) SELECT user_id, bedtime, wake_time, light_mins, deep_mins, rem_mins FROM sleep_records LIMIT 1$t$, 'unique_violation');
    PERFORM pg_temp.expect('Biometrics: resting heart rate 200',
      $t$INSERT INTO daily_biometrics (user_id, log_date, resting_hr, daily_steps, readiness_score) VALUES (1, '2026-12-01', 200, 5000, 70)$t$, 'check_violation');
    PERFORM pg_temp.expect('Exercise is its own parent',
      $t$UPDATE exercises SET parent_exercise_id = exercise_id WHERE exercise_id = 2$t$, 'check_violation');
    PERFORM pg_temp.expect('Activity dated in the future',
      $t$INSERT INTO activities (user_id, sport_type, activity_date, duration_mins) VALUES (1, 'GYM', CURRENT_DATE + 3, 60)$t$, 'check_violation');
    PERFORM pg_temp.expect('Activity with duration 0',
      $t$INSERT INTO activities (user_id, sport_type, activity_date, duration_mins) VALUES (1, 'GYM', '2026-11-01', 0)$t$, 'check_violation');
    PERFORM pg_temp.expect('Activity with unknown sport',
      $t$INSERT INTO activities (user_id, sport_type, activity_date, duration_mins) VALUES (1, 'TENNIS', '2026-11-01', 60)$t$, 'check_violation');
    PERFORM pg_temp.expect('Workout set with weight 600 kg',
      $t$INSERT INTO workout_sets (activity_id, set_number, exercise_id, reps, weight_kg) SELECT min(activity_id), 99, 1, 5, 600 FROM activities WHERE sport_type = 'GYM'$t$, 'check_violation');
    PERFORM pg_temp.expect('Duplicate set number inside one activity',
      $t$INSERT INTO workout_sets (activity_id, set_number, exercise_id, reps, weight_kg) SELECT activity_id, set_number, exercise_id, reps, weight_kg FROM workout_sets LIMIT 1$t$, 'unique_violation');
    PERFORM pg_temp.expect('Football: 200 minutes played',
      $t$INSERT INTO football_stats (activity_id, team_id, goals, assists, minutes_played) SELECT min(activity_id), 1, 0, 0, 200 FROM activities WHERE sport_type = 'FOOTBALL'$t$, 'check_violation');
    PERFORM pg_temp.expect('Metric: incompatible sport and scoring rule',
      $t$UPDATE competition_metrics SET sport_type='RUN' WHERE scoring_metric='MAX_WEIGHT_KG'$t$, 'check_violation');
    PERFORM pg_temp.expect('Competition: deadline after start date',
      $t$INSERT INTO competitions (organizer_id, title, scoring_metric, registration_deadline, start_date, end_date, max_participants) VALUES (2, 'Bad', 'TOTAL_DISTANCE_KM', '2026-12-10 10:00', '2026-12-05', '2026-12-20', 10)$t$, 'check_violation');
    PERFORM pg_temp.expect('Competition: end before start',
      $t$INSERT INTO competitions (organizer_id, title, scoring_metric, registration_deadline, start_date, end_date, max_participants) VALUES (2, 'Bad', 'TOTAL_DISTANCE_KM', '2026-12-01 10:00', '2026-12-05', '2026-12-01', 10)$t$, 'check_violation');
    PERFORM pg_temp.expect('Competition: max_participants = 1',
      $t$INSERT INTO competitions (organizer_id, title, scoring_metric, registration_deadline, start_date, end_date, max_participants) VALUES (2, 'Bad', 'TOTAL_DISTANCE_KM', '2026-12-01 10:00', '2026-12-05', '2026-12-20', 1)$t$, 'check_violation');
    PERFORM pg_temp.expect('Fastest-run competition missing a route',
      $t$INSERT INTO competitions (organizer_id,title,scoring_metric,registration_deadline,start_date,end_date,max_participants) VALUES (2,'Missing route','FASTEST_RUN_SEC','2026-12-01','2026-12-05','2026-12-20',10)$t$, 'check_violation');
    PERFORM pg_temp.expect('Non-speed competition with a route',
      $t$INSERT INTO competitions (organizer_id,title,scoring_metric,route_id,registration_deadline,start_date,end_date,max_participants) VALUES (2,'Wrong route','TOTAL_DISTANCE_KM',1,'2026-12-01','2026-12-05','2026-12-20',10)$t$, 'check_violation');
    PERFORM pg_temp.expect('Unknown competition metric',
      $t$INSERT INTO competitions (organizer_id,title,scoring_metric,registration_deadline,start_date,end_date,max_participants) VALUES (2,'Unknown metric','OTHER','2026-12-01','2026-12-05','2026-12-20',10)$t$, 'foreign_key_violation');
    PERFORM pg_temp.expect('Same user enters a competition twice',
      $t$INSERT INTO competition_entries (competition_id, user_id) SELECT competition_id, user_id FROM competition_entries LIMIT 1$t$, 'unique_violation');
    PERFORM pg_temp.expect('Entry with negative score',
      $t$UPDATE competition_entries SET verified_score = -5 WHERE (competition_id, user_id) = (SELECT competition_id, user_id FROM competition_entries LIMIT 1)$t$, 'check_violation');
    PERFORM pg_temp.expect('Same user joins a team twice',
      $t$INSERT INTO team_members (team_id, user_id) SELECT team_id, user_id FROM team_members LIMIT 1$t$, 'unique_violation');
    PERFORM pg_temp.expect('Activity for a user that does not exist',
      $t$INSERT INTO activities (user_id, sport_type, activity_date, duration_mins) VALUES (9999, 'GYM', '2026-11-01', 60)$t$, 'foreign_key_violation');
    PERFORM pg_temp.expect('Delete a user who has activities (RESTRICT)',
      $t$DELETE FROM users WHERE user_id = 10$t$, 'restrict_violation');
    PERFORM pg_temp.expect('Delete an exercise used in workout sets (RESTRICT)',
      $t$DELETE FROM exercises WHERE exercise_id = 1$t$, 'restrict_violation');
    PERFORM pg_temp.expect('Delete a route used by runs (RESTRICT)',
      $t$DELETE FROM routes WHERE route_id = 1$t$, 'restrict_violation');
    PERFORM pg_temp.expect('User with NULL full_name (NOT NULL)',
      $t$INSERT INTO users (full_name, email, password_hash, date_of_birth) VALUES (NULL, 'noname@demo.fitverse.pk', repeat('x', 60), '2000-01-01')$t$, 'not_null_violation');
    PERFORM pg_temp.expect('Workout set with NULL reps (NOT NULL)',
      $t$INSERT INTO workout_sets (activity_id, set_number, exercise_id, reps, weight_kg) SELECT min(activity_id), 98, 1, NULL, 60 FROM activities WHERE sport_type = 'GYM'$t$, 'not_null_violation');
END $$;

\echo '=== DEFAULT value verification (users.role, users.is_active, users.created_at) ==='
INSERT INTO users (full_name, email, password_hash, date_of_birth)
VALUES ('Default Test Athlete', 'defaults.test@demo.fitverse.pk', repeat('x', 60), '2001-05-15');

SELECT email,
       role,
       is_active,
       (created_at IS NOT NULL) AS has_created_at,
       CASE WHEN role = 'ATHLETE' AND is_active = TRUE AND created_at IS NOT NULL THEN 'PASS' ELSE 'FAIL' END AS result
FROM users
WHERE email = 'defaults.test@demo.fitverse.pk';

\echo '=== Referential actions that must succeed (CASCADE, SET NULL) ==='
CREATE TEMP TABLE action_results (test TEXT, before_value TEXT, after_value TEXT);

-- CASCADE 1: deleting a GYM activity removes its workout sets
INSERT INTO action_results
SELECT 'CASCADE: delete a GYM activity -> its workout_sets',
       (SELECT count(*) FROM workout_sets WHERE activity_id = :gym_id)::TEXT, NULL;
DELETE FROM activities WHERE activity_id = :gym_id;
UPDATE action_results
SET after_value = (SELECT count(*) FROM workout_sets WHERE activity_id = :gym_id)::TEXT
WHERE test = 'CASCADE: delete a GYM activity -> its workout_sets';

-- CASCADE 2: deleting a FOOTBALL activity removes its football_stats
INSERT INTO action_results
SELECT 'CASCADE: delete a FOOTBALL activity -> its football_stats',
       (SELECT count(*) FROM football_stats WHERE activity_id = :fb_id)::TEXT, NULL;
DELETE FROM activities WHERE activity_id = :fb_id;
UPDATE action_results
SET after_value = (SELECT count(*) FROM football_stats WHERE activity_id = :fb_id)::TEXT
WHERE test = 'CASCADE: delete a FOOTBALL activity -> its football_stats';

-- SET NULL: deleting an unused base exercise detaches its variation
INSERT INTO exercises (exercise_id, exercise_name, muscle_group, parent_exercise_id)
VALUES (900, 'Temp Base', 'Chest', NULL), (901, 'Temp Variation', 'Chest', 900);
INSERT INTO action_results
SELECT 'SET NULL: delete base exercise -> variation parent_exercise_id',
       (SELECT parent_exercise_id FROM exercises WHERE exercise_id = 901)::TEXT, NULL;
DELETE FROM exercises WHERE exercise_id = 900;
UPDATE action_results
SET after_value = coalesce((SELECT parent_exercise_id::TEXT FROM exercises WHERE exercise_id = 901), 'NULL')
WHERE test = 'SET NULL: delete base exercise -> variation parent_exercise_id';

SELECT * FROM action_results;

SELECT n, test, expected, got, result FROM test_results ORDER BY n;
SELECT count(*) AS tests,
       count(*) FILTER (WHERE result = 'PASS') AS passed,
       count(*) FILTER (WHERE result = 'FAIL') AS failed
FROM test_results;

DO $$ BEGIN IF EXISTS (SELECT 1 FROM test_results WHERE result <> 'PASS') THEN RAISE EXCEPTION 'One or more constraint tests failed'; END IF; END $$;
ROLLBACK;
\echo '=== Rolled back: sample data unchanged ==='
SELECT count(*) AS activities_after_rollback FROM activities;