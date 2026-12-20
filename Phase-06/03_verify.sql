-- ============================================================
-- FitVerse | Phase 6 | 03_verify.sql
-- Row counts and data-quality checks. Every "violations" value must be 0. Cross-table rules are checked here; write-time enforcement follows in Phase 8.
-- ============================================================
\echo '=== 1. Row counts ==='
SELECT 'users' AS table_name, count(*) AS row_count FROM users
UNION ALL SELECT 'teams', count(*) FROM teams
UNION ALL SELECT 'team_members', count(*) FROM team_members
UNION ALL SELECT 'sleep_records', count(*) FROM sleep_records
UNION ALL SELECT 'daily_biometrics', count(*) FROM daily_biometrics
UNION ALL SELECT 'routes', count(*) FROM routes
UNION ALL SELECT 'exercises', count(*) FROM exercises
UNION ALL SELECT 'activities', count(*) FROM activities
UNION ALL SELECT 'workout_sets', count(*) FROM workout_sets
UNION ALL SELECT 'run_details', count(*) FROM run_details
UNION ALL SELECT 'football_stats', count(*) FROM football_stats
UNION ALL SELECT 'personal_records', count(*) FROM personal_records
UNION ALL SELECT 'competition_metrics', count(*) FROM competition_metrics
UNION ALL SELECT 'competitions', count(*) FROM competitions
UNION ALL SELECT 'competition_entries', count(*) FROM competition_entries
ORDER BY row_count DESC;

\echo '=== 2. Business-rule checks that need more than a CHECK (expected violations = 0) ==='
SELECT 'BR-01 subtype row does not match sport_type' AS check_name, count(*) AS violations FROM (
    SELECT r.activity_id FROM run_details r JOIN activities a USING (activity_id) WHERE a.sport_type <> 'RUN'
    UNION ALL SELECT f.activity_id FROM football_stats f JOIN activities a USING (activity_id) WHERE a.sport_type <> 'FOOTBALL'
    UNION ALL SELECT DISTINCT w.activity_id FROM workout_sets w JOIN activities a USING (activity_id) WHERE a.sport_type <> 'GYM') x
UNION ALL SELECT 'Activity without its subtype detail rows', count(*) FROM activities a
    WHERE (a.sport_type = 'RUN' AND NOT EXISTS (SELECT 1 FROM run_details r WHERE r.activity_id = a.activity_id))
       OR (a.sport_type = 'FOOTBALL' AND NOT EXISTS (SELECT 1 FROM football_stats f WHERE f.activity_id = a.activity_id))
       OR (a.sport_type = 'GYM' AND NOT EXISTS (SELECT 1 FROM workout_sets w WHERE w.activity_id = a.activity_id))
UNION ALL SELECT 'BR-06 exercise ancestry reaches a cycle', count(DISTINCT start_id) FROM (
    WITH RECURSIVE up(start_id, anc, visited, cycle) AS (
        SELECT exercise_id, parent_exercise_id, ARRAY[exercise_id], false FROM exercises
        UNION ALL
        SELECT up.start_id, e.parent_exercise_id, up.visited || e.exercise_id,
               e.exercise_id = ANY(up.visited)
        FROM up JOIN exercises e ON e.exercise_id = up.anc WHERE NOT up.cycle
    )
    SELECT start_id FROM up WHERE cycle
) cyc
UNION ALL SELECT 'BR-07 personal record differs from MAX(weight)', count(*) FROM (
    SELECT w.exercise_id, a.user_id, max(w.weight_kg) AS m FROM workout_sets w JOIN activities a USING (activity_id) GROUP BY w.exercise_id, a.user_id) s
    FULL JOIN personal_records p ON p.user_id = s.user_id AND p.exercise_id = s.exercise_id
    WHERE s.m IS DISTINCT FROM p.best_weight_kg
       OR NOT EXISTS (SELECT 1 FROM workout_sets w JOIN activities a USING(activity_id)
                     WHERE a.user_id=p.user_id AND w.exercise_id=p.exercise_id
                       AND w.weight_kg=p.best_weight_kg AND a.activity_date=p.achieved_date)
UNION ALL SELECT 'BR-08 captain missing from team_members', count(*) FROM teams t
    WHERE NOT EXISTS (SELECT 1 FROM team_members m WHERE m.team_id = t.team_id AND m.user_id = t.captain_id)
UNION ALL SELECT 'BR-15 football stats for a team the user is not on / not a football team', count(*) FROM football_stats f
    JOIN activities a USING (activity_id) JOIN teams t ON t.team_id = f.team_id
    WHERE t.sport_focus <> 'FOOTBALL' OR NOT EXISTS (SELECT 1 FROM team_members m WHERE m.team_id = f.team_id AND m.user_id = a.user_id AND m.joined_at::date <= a.activity_date)
UNION ALL SELECT 'BR-16 organizer is not ORGANIZER or ADMIN', count(*) FROM competitions c JOIN users u ON u.user_id = c.organizer_id
    WHERE u.role NOT IN ('ORGANIZER', 'ADMIN')
UNION ALL SELECT 'BR-11 entry registered after the deadline', count(*) FROM competition_entries e JOIN competitions c USING (competition_id)
    WHERE e.registered_at > c.registration_deadline
UNION ALL SELECT 'BR-12 competition has more entries than max_participants', count(*) FROM (
    SELECT c.competition_id FROM competitions c JOIN competition_entries e USING (competition_id)
    GROUP BY c.competition_id, c.max_participants HAVING count(*) > c.max_participants) x
UNION ALL SELECT 'Run: pace outside 3 to 12 min/km', count(*) FROM run_details r JOIN routes ro USING (route_id)
    WHERE (r.finish_time_sec / 60.0) / ro.distance_km NOT BETWEEN 3 AND 12
UNION ALL SELECT 'Football: minutes_played > duration_mins', count(*) FROM football_stats f JOIN activities a USING (activity_id)
    WHERE f.minutes_played > a.duration_mins
UNION ALL SELECT 'Activity dated before the user account was created', count(*) FROM activities a JOIN users u USING (user_id)
    WHERE a.activity_date < u.created_at::date;

\echo '=== 3. BR-13: verified_score recomputed from activities (mismatches expected = 0) ==='
WITH scored AS (
    SELECT e.competition_id, e.user_id, e.verified_score, c.scoring_metric,
        CASE c.scoring_metric
          WHEN 'FASTEST_RUN_SEC' THEN (SELECT min(r.finish_time_sec) FROM activities a JOIN run_details r USING (activity_id)
                WHERE a.user_id = e.user_id AND a.sport_type=m.sport_type AND r.route_id=c.route_id AND a.activity_date BETWEEN c.start_date AND c.end_date)
          WHEN 'TOTAL_DISTANCE_KM' THEN (SELECT sum(ro.distance_km) FROM activities a JOIN run_details r USING (activity_id) JOIN routes ro USING (route_id)
                WHERE a.user_id = e.user_id AND a.sport_type=m.sport_type AND a.activity_date BETWEEN c.start_date AND c.end_date)
          WHEN 'MAX_WEIGHT_KG' THEN (SELECT max(w.weight_kg) FROM activities a JOIN workout_sets w USING (activity_id)
                WHERE a.user_id = e.user_id AND a.sport_type=m.sport_type AND a.activity_date BETWEEN c.start_date AND c.end_date)
          WHEN 'TOTAL_GOALS' THEN (SELECT sum(f.goals) FROM activities a JOIN football_stats f USING (activity_id)
                WHERE a.user_id = e.user_id AND a.sport_type=m.sport_type AND a.activity_date BETWEEN c.start_date AND c.end_date)
        END AS recomputed
    FROM competition_entries e JOIN competitions c USING (competition_id)
    JOIN competition_metrics m USING(scoring_metric))
SELECT count(*) AS entries_checked, count(*) FILTER (WHERE verified_score IS DISTINCT FROM recomputed) AS mismatches FROM scored;

\echo '=== 4. Tie-aware leaderboard preview, competition 4 (Football Goals Cup): RANK() skips after a tie ==='
SELECT RANK() OVER (ORDER BY verified_score DESC NULLS LAST) AS rank, u.full_name, e.verified_score AS goals
FROM competition_entries e JOIN users u USING (user_id) WHERE e.competition_id = 4 AND e.verified_score IS NOT NULL
ORDER BY rank, u.full_name LIMIT 12;

\echo '=== 5. Realism check: average run pace after 7h+ sleep vs under 6h sleep ==='
SELECT CASE WHEN s.l + s.d + s.r >= 420 THEN '7h or more' WHEN s.l + s.d + s.r < 360 THEN 'under 6h' END AS sleep_that_night,
       count(*) AS runs, round(avg((r.finish_time_sec / 60.0) / ro.distance_km), 2) AS avg_pace_min_per_km
FROM activities a JOIN run_details r USING (activity_id) JOIN routes ro USING (route_id)
JOIN (SELECT user_id, log_date, light_mins AS l, deep_mins AS d, rem_mins AS r FROM sleep_records) s
  ON s.user_id = a.user_id AND s.log_date = a.activity_date
WHERE (s.l + s.d + s.r) >= 420 OR (s.l + s.d + s.r) < 360
GROUP BY 1 ORDER BY 1;

\echo '=== 6. Exercise variation tree depth ==='
WITH RECURSIVE t AS (SELECT exercise_id, exercise_name, 1 AS depth, ARRAY[exercise_id] AS visited FROM exercises WHERE parent_exercise_id IS NULL
    UNION ALL SELECT e.exercise_id, e.exercise_name, t.depth + 1, t.visited || e.exercise_id FROM exercises e JOIN t ON e.parent_exercise_id = t.exercise_id WHERE NOT e.exercise_id=ANY(t.visited))
SELECT depth, count(*) AS exercises FROM t GROUP BY depth ORDER BY depth;