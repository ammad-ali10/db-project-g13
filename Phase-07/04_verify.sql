-- These read-only tests should return zero violations.
SELECT 'Cached score differs from live score' AS test,COUNT(*) AS violations
FROM v_competition_scores WHERE cached_score IS DISTINCT FROM live_score
UNION ALL SELECT 'Null score has a rank',COUNT(*) FROM v_leaderboards
WHERE score IS NULL AND competition_rank IS NOT NULL
UNION ALL SELECT 'Scored entry lacks a rank',COUNT(*) FROM v_leaderboards
WHERE score IS NOT NULL AND competition_rank IS NULL
UNION ALL SELECT 'Tie has multiple ranks',COUNT(*) FROM
 (SELECT competition_id,score FROM v_leaderboards WHERE score IS NOT NULL
  GROUP BY competition_id,score HAVING COUNT(DISTINCT competition_rank)>1) t
UNION ALL SELECT 'Rank does not equal one plus strictly better scores',COUNT(*)
FROM v_leaderboards l WHERE l.score IS NOT NULL AND l.competition_rank <>
 (SELECT COUNT(*)+1 FROM v_leaderboards b
  WHERE b.competition_id=l.competition_id AND
   ((l.sort_direction='ASC' AND b.score<l.score) OR (l.sort_direction='DESC' AND b.score>l.score)))
UNION ALL SELECT 'Incorrect public view fields',COUNT(*) FROM information_schema.columns
WHERE table_schema='public' AND table_name='v_public_athletes'
AND column_name NOT IN ('user_id','full_name')
UNION ALL SELECT 'Public view contains inactive user',COUNT(*)
FROM v_public_athletes p JOIN users u USING(user_id) WHERE NOT u.is_active
UNION ALL SELECT 'Cached personal record differs from live record',COUNT(*)
FROM personal_records p FULL JOIN v_personal_records v USING(user_id,exercise_id)
WHERE p.best_weight_kg IS DISTINCT FROM v.best_weight_kg OR p.achieved_date IS DISTINCT FROM v.achieved_date
UNION ALL SELECT 'Derived date differs from wake-up', COUNT(*) FROM sleep_records
WHERE log_date IS DISTINCT FROM wake_time::date
UNION ALL SELECT 'Invalid synthetic sleep score',COUNT(*) FROM v_sleep_quality
WHERE project_sleep_score NOT BETWEEN 0 AND 100;

-- Demonstrate every view with deterministic preview output.
SELECT * FROM v_public_athletes ORDER BY user_id LIMIT 5;
SELECT * FROM v_leaderboards ORDER BY competition_id,competition_rank NULLS LAST,user_id LIMIT 12;
SELECT * FROM v_sleep_quality ORDER BY sleep_id LIMIT 5;
SELECT * FROM v_sleep_vs_pace ORDER BY activity_id LIMIT 5;
SELECT * FROM v_personal_records ORDER BY user_id,exercise_id LIMIT 5;
SELECT * FROM v_competition_scores ORDER BY competition_id,user_id LIMIT 5;
