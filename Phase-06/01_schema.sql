-- ============================================================
-- FitVerse | Phase 6 | 01_schema.sql
-- Physical schema for PostgreSQL (15 tables, 20 foreign keys).
-- Re-runnable: drops existing FitVerse tables first.
-- Run order: 01_schema.sql, 02_sample_data.sql, 03_verify.sql, 04_constraint_tests.sql
-- ============================================================

SET client_min_messages = warning;
DROP VIEW IF EXISTS v_leaderboards, v_sleep_vs_pace, v_sleep_quality, v_personal_records, v_public_athletes, v_competition_scores CASCADE;
DROP TABLE IF EXISTS competition_entries, competitions, competition_metrics, personal_records, football_stats, run_details, workout_sets, activities, exercises, routes, daily_biometrics, sleep_records, team_members, teams, users CASCADE;

-- users: Registered people: athletes, organizers, analysts and administrators. Users are soft-deleted with is_active.
CREATE TABLE users (
    user_id                 SERIAL        NOT NULL,
    full_name               VARCHAR(100)  NOT NULL,
    email                   VARCHAR(255)  NOT NULL,
    password_hash           VARCHAR(255)  NOT NULL,
    date_of_birth           DATE          NOT NULL,
    role                    VARCHAR(20)   NOT NULL DEFAULT 'ATHLETE',
    is_active               BOOLEAN       NOT NULL DEFAULT TRUE,
    created_at              TIMESTAMP     NOT NULL DEFAULT now(),
    CONSTRAINT pk_users PRIMARY KEY (user_id),
    CONSTRAINT uq_users_email UNIQUE (email),
    CONSTRAINT ck_users_name CHECK (btrim(full_name) <> ''),
    CONSTRAINT ck_users_email CHECK (email = lower(email) AND email ~ '^[a-z0-9._%+-]+@[a-z0-9.-]+\.[a-z]{2,}$'),
    CONSTRAINT ck_users_pwhash CHECK (length(password_hash) >= 50),
    CONSTRAINT ck_users_dob CHECK (date_of_birth < CURRENT_DATE),
    CONSTRAINT ck_users_role CHECK (role IN ('ATHLETE', 'ORGANIZER', 'ANALYST', 'ADMIN'))
);

-- teams: Sports squads led by one captain. The captain is also a member (enforced in Phase 8, BR-08).
CREATE TABLE teams (
    team_id                 SERIAL        NOT NULL,
    team_name               VARCHAR(100)  NOT NULL,
    sport_focus             VARCHAR(10)   NOT NULL,
    captain_id              INT           NOT NULL,
    created_at              TIMESTAMP     NOT NULL DEFAULT now(),
    CONSTRAINT pk_teams PRIMARY KEY (team_id),
    CONSTRAINT uq_teams_name UNIQUE (team_name),
    CONSTRAINT ck_teams_name CHECK (btrim(team_name) <> ''),
    CONSTRAINT ck_teams_sport CHECK (sport_focus IN ('GYM', 'RUN', 'FOOTBALL')),
    CONSTRAINT fk_teams_captain FOREIGN KEY (captain_id) REFERENCES users (user_id) ON DELETE RESTRICT
);

-- team_members: Associative table: which users belong to which teams (M:N).
CREATE TABLE team_members (
    team_id                 INT           NOT NULL,
    user_id                 INT           NOT NULL,
    joined_at               TIMESTAMP     NOT NULL DEFAULT now(),
    CONSTRAINT pk_team_members PRIMARY KEY (team_id, user_id),
    CONSTRAINT fk_team_members_team FOREIGN KEY (team_id) REFERENCES teams (team_id) ON DELETE CASCADE,
    CONSTRAINT fk_team_members_user FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE RESTRICT
);

-- sleep_records: One night of smartwatch sleep per user. Total sleep and sleep score are derived in views (Phase 7).
CREATE TABLE sleep_records (
    sleep_id                SERIAL        NOT NULL,
    user_id                 INT           NOT NULL,
    log_date                DATE          GENERATED ALWAYS AS (wake_time::date) STORED NOT NULL,
    bedtime                 TIMESTAMP     NOT NULL,
    wake_time               TIMESTAMP     NOT NULL,
    light_mins              INT           NOT NULL,
    deep_mins               INT           NOT NULL,
    rem_mins                INT           NOT NULL,
    CONSTRAINT pk_sleep_records PRIMARY KEY (sleep_id),
    CONSTRAINT uq_sleep_user_date UNIQUE (user_id, log_date),
    CONSTRAINT ck_sleep_times CHECK (wake_time > bedtime),
    CONSTRAINT ck_sleep_light CHECK (light_mins >= 0),
    CONSTRAINT ck_sleep_deep CHECK (deep_mins >= 0),
    CONSTRAINT ck_sleep_rem CHECK (rem_mins >= 0),
    CONSTRAINT ck_sleep_stages_fit CHECK (light_mins + deep_mins + rem_mins <= EXTRACT(EPOCH FROM (wake_time - bedtime)) / 60),
    CONSTRAINT fk_sleep_records_user FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE RESTRICT
);

-- daily_biometrics: Daily smartwatch vitals per user: resting heart rate, steps and readiness.
CREATE TABLE daily_biometrics (
    biometric_id            SERIAL        NOT NULL,
    user_id                 INT           NOT NULL,
    log_date                DATE          NOT NULL,
    resting_hr              INT           NOT NULL,
    daily_steps             INT           NOT NULL,
    readiness_score         INT           NOT NULL,
    CONSTRAINT pk_daily_biometrics PRIMARY KEY (biometric_id),
    CONSTRAINT uq_biometrics_user_date UNIQUE (user_id, log_date),
    CONSTRAINT ck_bio_hr CHECK (resting_hr BETWEEN 30 AND 140),
    CONSTRAINT ck_bio_steps CHECK (daily_steps BETWEEN 0 AND 100000),
    CONSTRAINT ck_bio_readiness CHECK (readiness_score BETWEEN 1 AND 100),
    CONSTRAINT fk_daily_biometrics_user FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE RESTRICT
);

-- routes: Standardized running routes with a fixed distance, curated by administrators.
CREATE TABLE routes (
    route_id                SERIAL        NOT NULL,
    route_name              VARCHAR(100)  NOT NULL,
    distance_km             NUMERIC(5,2)  NOT NULL,
    difficulty              VARCHAR(10)   NOT NULL,
    CONSTRAINT pk_routes PRIMARY KEY (route_id),
    CONSTRAINT uq_routes_name UNIQUE (route_name),
    CONSTRAINT ck_routes_name CHECK (btrim(route_name) <> ''),
    CONSTRAINT ck_routes_distance CHECK (distance_km > 0),
    CONSTRAINT ck_routes_difficulty CHECK (difficulty IN ('EASY', 'MODERATE', 'HARD'))
);

-- exercises: Exercise catalogue. Variations point to a base exercise (self-referencing hierarchy).
CREATE TABLE exercises (
    exercise_id             SERIAL        NOT NULL,
    exercise_name           VARCHAR(100)  NOT NULL,
    muscle_group            VARCHAR(50)   NOT NULL,
    parent_exercise_id      INT,
    CONSTRAINT pk_exercises PRIMARY KEY (exercise_id),
    CONSTRAINT uq_exercises_name UNIQUE (exercise_name),
    CONSTRAINT ck_exercises_name CHECK (btrim(exercise_name) <> ''),
    CONSTRAINT ck_exercises_muscle CHECK (btrim(muscle_group) <> ''),
    CONSTRAINT ck_exercises_not_self CHECK (parent_exercise_id IS NULL OR parent_exercise_id <> exercise_id),
    CONSTRAINT fk_exercises_parent FOREIGN KEY (parent_exercise_id) REFERENCES exercises (exercise_id) ON DELETE SET NULL
);

-- activities: Supertype of every logged session (GYM, RUN or FOOTBALL).
CREATE TABLE activities (
    activity_id             SERIAL        NOT NULL,
    user_id                 INT           NOT NULL,
    sport_type              VARCHAR(10)   NOT NULL,
    activity_date           DATE          NOT NULL,
    duration_mins           INT           NOT NULL,
    created_at              TIMESTAMP     NOT NULL DEFAULT now(),
    CONSTRAINT pk_activities PRIMARY KEY (activity_id),
    CONSTRAINT ck_activities_sport CHECK (sport_type IN ('GYM', 'RUN', 'FOOTBALL')),
    CONSTRAINT ck_activities_date CHECK (activity_date <= CURRENT_DATE),
    CONSTRAINT ck_activities_duration CHECK (duration_mins > 0 AND duration_mins <= 1440),
    CONSTRAINT fk_activities_user FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE RESTRICT
);

-- workout_sets: Weak entity: one strength set inside a GYM activity. Identified by (activity_id, set_number).
CREATE TABLE workout_sets (
    activity_id             INT           NOT NULL,
    set_number              INT           NOT NULL,
    exercise_id             INT           NOT NULL,
    reps                    INT           NOT NULL,
    weight_kg               NUMERIC(6,2)  NOT NULL,
    CONSTRAINT pk_workout_sets PRIMARY KEY (activity_id, set_number),
    CONSTRAINT ck_sets_number CHECK (set_number > 0),
    CONSTRAINT ck_sets_reps CHECK (reps BETWEEN 1 AND 200),
    CONSTRAINT ck_sets_weight CHECK (weight_kg > 0 AND weight_kg <= 500),
    CONSTRAINT fk_workout_sets_activity FOREIGN KEY (activity_id) REFERENCES activities (activity_id) ON DELETE CASCADE,
    CONSTRAINT fk_workout_sets_exercise FOREIGN KEY (exercise_id) REFERENCES exercises (exercise_id) ON DELETE RESTRICT
);

-- run_details: Subtype of activities for RUN sessions: route and finish time.
CREATE TABLE run_details (
    activity_id             INT           NOT NULL,
    route_id                INT           NOT NULL,
    finish_time_sec         INT           NOT NULL,
    CONSTRAINT pk_run_details PRIMARY KEY (activity_id),
    CONSTRAINT ck_run_time CHECK (finish_time_sec > 0),
    CONSTRAINT fk_run_details_activity FOREIGN KEY (activity_id) REFERENCES activities (activity_id) ON DELETE CASCADE,
    CONSTRAINT fk_run_details_route FOREIGN KEY (route_id) REFERENCES routes (route_id) ON DELETE RESTRICT
);

-- football_stats: Subtype of activities for FOOTBALL matches: team, goals, assists and minutes.
CREATE TABLE football_stats (
    activity_id             INT           NOT NULL,
    team_id                 INT           NOT NULL,
    goals                   INT           NOT NULL DEFAULT 0,
    assists                 INT           NOT NULL DEFAULT 0,
    minutes_played          INT           NOT NULL,
    CONSTRAINT pk_football_stats PRIMARY KEY (activity_id),
    CONSTRAINT ck_fb_goals CHECK (goals >= 0),
    CONSTRAINT ck_fb_assists CHECK (assists >= 0),
    CONSTRAINT ck_fb_minutes CHECK (minutes_played BETWEEN 1 AND 130),
    CONSTRAINT fk_football_stats_activity FOREIGN KEY (activity_id) REFERENCES activities (activity_id) ON DELETE CASCADE,
    CONSTRAINT fk_football_stats_team FOREIGN KEY (team_id) REFERENCES teams (team_id) ON DELETE RESTRICT
);

-- personal_records: Controlled redundancy: heaviest set per user and exercise (kept in sync by a Phase 8 trigger).
CREATE TABLE personal_records (
    pr_id                   SERIAL        NOT NULL,
    user_id                 INT           NOT NULL,
    exercise_id             INT           NOT NULL,
    best_weight_kg          NUMERIC(6,2)  NOT NULL,
    achieved_date           DATE          NOT NULL,
    CONSTRAINT pk_personal_records PRIMARY KEY (pr_id),
    CONSTRAINT uq_pr_user_exercise UNIQUE (user_id, exercise_id),
    CONSTRAINT ck_pr_weight CHECK (best_weight_kg > 0 AND best_weight_kg <= 500),
    CONSTRAINT fk_personal_records_user FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE RESTRICT,
    CONSTRAINT fk_personal_records_exercise FOREIGN KEY (exercise_id) REFERENCES exercises (exercise_id) ON DELETE RESTRICT
);

-- competition_metrics: normalized catalog of sport-specific scoring configurations.
CREATE TABLE competition_metrics (
    scoring_metric VARCHAR(50) PRIMARY KEY,
    sport_type VARCHAR(10) NOT NULL,
    sort_direction VARCHAR(4) NOT NULL,
    CONSTRAINT ck_metric_configuration CHECK (
        (scoring_metric = 'FASTEST_RUN_SEC' AND sport_type = 'RUN' AND sort_direction = 'ASC')
        OR (scoring_metric = 'TOTAL_DISTANCE_KM' AND sport_type = 'RUN' AND sort_direction = 'DESC')
        OR (scoring_metric = 'MAX_WEIGHT_KG' AND sport_type = 'GYM' AND sort_direction = 'DESC')
        OR (scoring_metric = 'TOTAL_GOALS' AND sport_type = 'FOOTBALL' AND sort_direction = 'DESC')
    )
);

-- competitions: Sport-specific challenge referencing a scoring metric; fixed route for fastest-run challenges.
CREATE TABLE competitions (
    competition_id          SERIAL        NOT NULL,
    organizer_id            INT           NOT NULL,
    title                   VARCHAR(150)  NOT NULL,
    scoring_metric          VARCHAR(50)   NOT NULL,
    route_id                INT,
    registration_deadline   TIMESTAMP     NOT NULL,
    start_date              DATE          NOT NULL,
    end_date                DATE          NOT NULL,
    max_participants        INT           NOT NULL,
    CONSTRAINT pk_competitions PRIMARY KEY (competition_id),
    CONSTRAINT ck_comp_title CHECK (btrim(title) <> ''),
    CONSTRAINT ck_comp_route CHECK ((scoring_metric = 'FASTEST_RUN_SEC' AND route_id IS NOT NULL)
                                OR (scoring_metric <> 'FASTEST_RUN_SEC' AND route_id IS NULL)),
    CONSTRAINT ck_comp_deadline CHECK (registration_deadline::DATE <= start_date),
    CONSTRAINT ck_comp_dates CHECK (end_date >= start_date),
    CONSTRAINT ck_comp_max CHECK (max_participants >= 2),
    CONSTRAINT fk_competitions_organizer FOREIGN KEY (organizer_id) REFERENCES users (user_id) ON DELETE RESTRICT,
    CONSTRAINT fk_competitions_metric FOREIGN KEY (scoring_metric) REFERENCES competition_metrics (scoring_metric) ON DELETE RESTRICT,
    CONSTRAINT fk_competitions_route FOREIGN KEY (route_id) REFERENCES routes (route_id) ON DELETE RESTRICT
);

-- competition_entries: Associative table: a user's entry in a competition (M:N) with the verified score.
CREATE TABLE competition_entries (
    competition_id          INT           NOT NULL,
    user_id                 INT           NOT NULL,
    registered_at           TIMESTAMP     NOT NULL DEFAULT now(),
    verified_score          NUMERIC(10,2),
    CONSTRAINT pk_competition_entries PRIMARY KEY (competition_id, user_id),
    CONSTRAINT ck_entries_score CHECK (verified_score IS NULL OR verified_score >= 0),
    CONSTRAINT fk_competition_entries_competition FOREIGN KEY (competition_id) REFERENCES competitions (competition_id) ON DELETE RESTRICT,
    CONSTRAINT fk_competition_entries_user FOREIGN KEY (user_id) REFERENCES users (user_id) ON DELETE RESTRICT
);

-- ---------- Table and column comments (feed the data dictionary) ----------
COMMENT ON TABLE users IS 'Registered people: athletes, organizers, analysts and administrators. Users are soft-deleted with is_active.';
COMMENT ON COLUMN users.user_id IS 'Surrogate key of the user.';
COMMENT ON COLUMN users.full_name IS 'Display name of the user.';
COMMENT ON COLUMN users.email IS 'Unique login identifier, stored in lowercase.';
COMMENT ON COLUMN users.password_hash IS 'Salted password hash (sample data uses synthetic bcrypt-style strings).';
COMMENT ON COLUMN users.date_of_birth IS 'Date of birth; must be in the past.';
COMMENT ON COLUMN users.role IS 'System role: ATHLETE, ORGANIZER, ANALYST or ADMIN.';
COMMENT ON COLUMN users.is_active IS 'FALSE = soft-deleted account; history is kept.';
COMMENT ON COLUMN users.created_at IS 'When the account was created.';
COMMENT ON TABLE teams IS 'Sports squads led by one captain. The captain is also a member (enforced in Phase 8, BR-08).';
COMMENT ON COLUMN teams.team_id IS 'Surrogate key of the team.';
COMMENT ON COLUMN teams.team_name IS 'Unique team name.';
COMMENT ON COLUMN teams.sport_focus IS 'Main sport of the team: GYM, RUN or FOOTBALL.';
COMMENT ON COLUMN teams.captain_id IS 'User who captains the team.';
COMMENT ON COLUMN teams.created_at IS 'When the team was created.';
COMMENT ON TABLE team_members IS 'Associative table: which users belong to which teams (M:N).';
COMMENT ON COLUMN team_members.team_id IS 'Team the user belongs to.';
COMMENT ON COLUMN team_members.user_id IS 'Member of the team.';
COMMENT ON COLUMN team_members.joined_at IS 'When the user joined the team.';
COMMENT ON TABLE sleep_records IS 'One night of smartwatch sleep per user. Total sleep and sleep score are derived in views (Phase 7).';
COMMENT ON COLUMN sleep_records.sleep_id IS 'Surrogate key of the sleep record.';
COMMENT ON COLUMN sleep_records.user_id IS 'User who slept.';
COMMENT ON COLUMN sleep_records.log_date IS 'Calendar date of wake_time; generated by PostgreSQL, not supplied by callers.';
COMMENT ON COLUMN sleep_records.bedtime IS 'Time the user went to bed.';
COMMENT ON COLUMN sleep_records.wake_time IS 'Time the user woke up.';
COMMENT ON COLUMN sleep_records.light_mins IS 'Minutes of light sleep.';
COMMENT ON COLUMN sleep_records.deep_mins IS 'Minutes of deep sleep.';
COMMENT ON COLUMN sleep_records.rem_mins IS 'Minutes of REM sleep.';
COMMENT ON TABLE daily_biometrics IS 'Daily smartwatch vitals per user: resting heart rate, steps and readiness.';
COMMENT ON COLUMN daily_biometrics.biometric_id IS 'Surrogate key of the daily record.';
COMMENT ON COLUMN daily_biometrics.user_id IS 'User the vitals belong to.';
COMMENT ON COLUMN daily_biometrics.log_date IS 'Calendar day of the vitals.';
COMMENT ON COLUMN daily_biometrics.resting_hr IS 'Resting heart rate in beats per minute.';
COMMENT ON COLUMN daily_biometrics.daily_steps IS 'Steps counted during the day.';
COMMENT ON COLUMN daily_biometrics.readiness_score IS 'Smartwatch readiness score, 1 to 100.';
COMMENT ON TABLE routes IS 'Standardized running routes with a fixed distance, curated by administrators.';
COMMENT ON COLUMN routes.route_id IS 'Surrogate key of the route.';
COMMENT ON COLUMN routes.route_name IS 'Unique route name.';
COMMENT ON COLUMN routes.distance_km IS 'Fixed route length in kilometres.';
COMMENT ON COLUMN routes.difficulty IS 'EASY, MODERATE or HARD.';
COMMENT ON TABLE exercises IS 'Exercise catalogue. Variations point to a base exercise (self-referencing hierarchy).';
COMMENT ON COLUMN exercises.exercise_id IS 'Surrogate key of the exercise.';
COMMENT ON COLUMN exercises.exercise_name IS 'Unique exercise name.';
COMMENT ON COLUMN exercises.muscle_group IS 'Main muscle group trained.';
COMMENT ON COLUMN exercises.parent_exercise_id IS 'Base exercise this is a variation of; NULL for a base exercise.';
COMMENT ON TABLE activities IS 'Supertype of every logged session (GYM, RUN or FOOTBALL).';
COMMENT ON COLUMN activities.activity_id IS 'Surrogate key of the activity.';
COMMENT ON COLUMN activities.user_id IS 'User who performed the activity.';
COMMENT ON COLUMN activities.sport_type IS 'GYM, RUN or FOOTBALL; decides which subtype table holds the details.';
COMMENT ON COLUMN activities.activity_date IS 'Day the activity took place; not in the future.';
COMMENT ON COLUMN activities.duration_mins IS 'Session length in minutes (1 to 1440).';
COMMENT ON COLUMN activities.created_at IS 'When the row was logged.';
COMMENT ON TABLE workout_sets IS 'Weak entity: one strength set inside a GYM activity. Identified by (activity_id, set_number).';
COMMENT ON COLUMN workout_sets.activity_id IS 'Owning GYM activity.';
COMMENT ON COLUMN workout_sets.set_number IS 'Order of the set inside the activity (partial key).';
COMMENT ON COLUMN workout_sets.exercise_id IS 'Exercise performed in this set.';
COMMENT ON COLUMN workout_sets.reps IS 'Repetitions performed (1 to 200).';
COMMENT ON COLUMN workout_sets.weight_kg IS 'Recorded weight in kilograms (greater than 0 through 500).';
COMMENT ON TABLE run_details IS 'Subtype of activities for RUN sessions: route and finish time.';
COMMENT ON COLUMN run_details.activity_id IS 'The RUN activity (primary key and foreign key).';
COMMENT ON COLUMN run_details.route_id IS 'Standardized route that was run.';
COMMENT ON COLUMN run_details.finish_time_sec IS 'Time to finish the route, in seconds.';
COMMENT ON TABLE football_stats IS 'Subtype of activities for FOOTBALL matches: team, goals, assists and minutes.';
COMMENT ON COLUMN football_stats.activity_id IS 'The FOOTBALL activity (primary key and foreign key).';
COMMENT ON COLUMN football_stats.team_id IS 'Team the user played for.';
COMMENT ON COLUMN football_stats.goals IS 'Goals scored.';
COMMENT ON COLUMN football_stats.assists IS 'Assists made.';
COMMENT ON COLUMN football_stats.minutes_played IS 'Minutes on the pitch (1 to 130).';
COMMENT ON TABLE personal_records IS 'Controlled redundancy: heaviest set per user and exercise (kept in sync by a Phase 8 trigger).';
COMMENT ON COLUMN personal_records.pr_id IS 'Surrogate key of the record.';
COMMENT ON COLUMN personal_records.user_id IS 'User who holds the record.';
COMMENT ON COLUMN personal_records.exercise_id IS 'Exercise the record is for.';
COMMENT ON COLUMN personal_records.best_weight_kg IS 'Heaviest weight lifted, in kilograms.';
COMMENT ON COLUMN personal_records.achieved_date IS 'Date of the activity that set the record.';
COMMENT ON TABLE competitions IS 'Sport-specific challenge referencing a scoring metric; fixed route for fastest-run challenges.';
COMMENT ON COLUMN competitions.competition_id IS 'Surrogate key of the competition.';
COMMENT ON COLUMN competitions.organizer_id IS 'User who organizes the competition.';
COMMENT ON COLUMN competitions.title IS 'Competition title.';
COMMENT ON COLUMN competitions.scoring_metric IS 'What is scored: FASTEST_RUN_SEC, TOTAL_DISTANCE_KM, MAX_WEIGHT_KG or TOTAL_GOALS.';
COMMENT ON TABLE competition_metrics IS 'Four fixed competition metric configurations; one row per scoring metric.';
COMMENT ON COLUMN competition_metrics.scoring_metric IS 'Name of scoring metric (primary key).';
COMMENT ON COLUMN competition_metrics.sport_type IS 'Sport eligible for this metric.';
COMMENT ON COLUMN competition_metrics.sort_direction IS 'ASC for lower-is-better; DESC for higher-is-better.';
COMMENT ON COLUMN competitions.route_id IS 'Required standardized route for FASTEST_RUN_SEC; NULL for other metrics.';
COMMENT ON COLUMN competitions.registration_deadline IS 'Last moment to register.';
COMMENT ON COLUMN competitions.start_date IS 'First day of the competition window.';
COMMENT ON COLUMN competitions.end_date IS 'Last day of the competition window.';
COMMENT ON COLUMN competitions.max_participants IS 'Maximum number of entrants (at least 2).';
COMMENT ON TABLE competition_entries IS 'Associative table: a user''s entry in a competition (M:N) with the verified score.';
COMMENT ON COLUMN competition_entries.competition_id IS 'Competition entered.';
COMMENT ON COLUMN competition_entries.user_id IS 'Entrant.';
COMMENT ON COLUMN competition_entries.registered_at IS 'When the user registered.';
COMMENT ON COLUMN competition_entries.verified_score IS 'Score computed from qualifying activities; NULL until computed.';
