-- FitVerse | reproducible index comparison. Run only against the project database.
-- Reset just these two project indexes so "before" is genuine on every run.
SET enable_seqscan = on;
SET enable_indexscan = on;
SET enable_bitmapscan = on;
DROP INDEX IF EXISTS idx_activities_user_date;
DROP INDEX IF EXISTS idx_workout_sets_exercise;
ANALYZE activities;
ANALYZE workout_sets;

-- I01 BEFORE: selective activity history lookup.
EXPLAIN (ANALYZE, BUFFERS)
SELECT activity_id,activity_date,sport_type,duration_mins
FROM activities WHERE user_id=10 AND activity_date BETWEEN DATE '2026-10-01' AND DATE '2026-10-07'
ORDER BY activity_date,activity_id;

-- I02 BEFORE: sets for a specific exercise.
EXPLAIN (ANALYZE, BUFFERS)
SELECT activity_id,set_number,reps,weight_kg FROM workout_sets
WHERE exercise_id=7;

CREATE INDEX idx_activities_user_date ON activities(user_id,activity_date);
CREATE INDEX idx_workout_sets_exercise ON workout_sets(exercise_id);
ANALYZE activities;
ANALYZE workout_sets;

-- I01 AFTER: identical query.
EXPLAIN (ANALYZE, BUFFERS)
SELECT activity_id,activity_date,sport_type,duration_mins
FROM activities WHERE user_id=10 AND activity_date BETWEEN DATE '2026-10-01' AND DATE '2026-10-07'
ORDER BY activity_date,activity_id;

-- I02 AFTER: identical query.
EXPLAIN (ANALYZE, BUFFERS)
SELECT activity_id,set_number,reps,weight_kg FROM workout_sets
WHERE exercise_id=7;
