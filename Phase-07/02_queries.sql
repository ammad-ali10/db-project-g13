-- FitVerse | 23 analytical queries | data snapshot: 2026-11-14
-- Results have explicit ORDER BY for reproducibility; preview limits are intentional.
-- Q01 | Which athletes recorded runs, on which route and date? | multi-table JOIN
SELECT a.activity_id,u.full_name,a.activity_date,ro.route_name,ro.distance_km,r.finish_time_sec
FROM activities a JOIN users u USING(user_id) JOIN run_details r USING(activity_id)
JOIN routes ro USING(route_id)
WHERE a.sport_type='RUN' ORDER BY a.activity_date DESC,a.activity_id LIMIT 10;

-- Q02 | What football match statistics did athletes log for their teams? | multi-table JOIN
SELECT a.activity_id,u.full_name,t.team_name,a.activity_date,f.goals,f.assists,f.minutes_played
FROM activities a JOIN users u USING(user_id) JOIN football_stats f USING(activity_id)
JOIN teams t USING(team_id) WHERE a.sport_type='FOOTBALL'
ORDER BY a.activity_date DESC,a.activity_id LIMIT 10;

-- Q03 | Which exercises and sets were performed in the first gym session? | multi-table JOIN
SELECT a.activity_id,u.full_name,w.set_number,e.exercise_name,w.reps,w.weight_kg
FROM activities a JOIN users u USING(user_id) JOIN workout_sets w USING(activity_id)
JOIN exercises e USING(exercise_id)
WHERE a.activity_id=(SELECT MIN(activity_id) FROM activities WHERE sport_type='GYM')
ORDER BY w.set_number;

-- Q04 | Who entered each competition, who organized it, and when? | multi-table JOIN
SELECT c.competition_id,c.title,u.full_name AS participant,o.full_name AS organizer,e.registered_at
FROM competition_entries e JOIN competitions c USING(competition_id)
JOIN users u ON u.user_id=e.user_id JOIN users o ON o.user_id=c.organizer_id
ORDER BY c.competition_id,e.user_id LIMIT 10;

-- Q05 | Which registered users have no activity records? | outer JOIN
SELECT u.user_id,u.full_name,u.role FROM users u
LEFT JOIN activities a ON a.user_id=u.user_id
WHERE a.activity_id IS NULL ORDER BY u.user_id;

-- Q06 | Which teams have more than five roster members? | GROUP BY HAVING
SELECT t.team_id,t.team_name,COUNT(m.user_id) AS members
FROM teams t JOIN team_members m USING(team_id)
GROUP BY t.team_id,t.team_name HAVING COUNT(m.user_id)>5
ORDER BY members DESC,t.team_id;

-- Q07 | Which running routes have been completed at least ten times? | GROUP BY HAVING
SELECT ro.route_id,ro.route_name,COUNT(r.activity_id) AS runs
FROM routes ro JOIN run_details r USING(route_id)
GROUP BY ro.route_id,ro.route_name HAVING COUNT(r.activity_id)>=10
ORDER BY runs DESC,ro.route_id;

-- Q08 | Which competitions use at least 80 percent of their capacity? | GROUP BY HAVING
SELECT c.competition_id,c.title,COUNT(e.user_id) AS entries,c.max_participants,
       ROUND(100.0*COUNT(e.user_id)/c.max_participants,2) AS capacity_pct
FROM competitions c LEFT JOIN competition_entries e USING(competition_id)
GROUP BY c.competition_id,c.title,c.max_participants
HAVING COUNT(e.user_id)>=0.8*c.max_participants
ORDER BY capacity_pct DESC,c.competition_id;

-- Q09 | Which runs finished faster than the average on the same route? | correlated subquery
SELECT r.activity_id,u.full_name,ro.route_name,r.finish_time_sec,
       ROUND((SELECT AVG(x.finish_time_sec) FROM run_details x WHERE x.route_id=r.route_id),2) AS route_average_sec
FROM run_details r JOIN activities a USING(activity_id) JOIN users u USING(user_id) JOIN routes ro USING(route_id)
WHERE r.finish_time_sec < (SELECT AVG(x.finish_time_sec) FROM run_details x WHERE x.route_id=r.route_id)
ORDER BY r.route_id,r.finish_time_sec,r.activity_id LIMIT 10;

-- Q10 | Which competitions have more entries than the mean count across all competitions? | subquery
WITH counts AS (
 SELECT c.competition_id,c.title,COUNT(e.user_id) AS entries
 FROM competitions c LEFT JOIN competition_entries e USING(competition_id)
 GROUP BY c.competition_id,c.title
)
SELECT * FROM counts WHERE entries>(SELECT AVG(entries) FROM counts)
ORDER BY entries DESC,competition_id;

-- Q11 | Which exercises have no logged sets? | NOT EXISTS subquery
SELECT e.exercise_id,e.exercise_name
FROM exercises e WHERE NOT EXISTS (SELECT 1 FROM workout_sets w WHERE w.exercise_id=e.exercise_id)
ORDER BY e.exercise_id;

-- Q12 | What are tie-aware ranks in football competition 4? | window function
WITH standings AS (
 SELECT s.user_id,s.live_score AS score,
   CASE WHEN s.live_score IS NOT NULL THEN RANK() OVER (ORDER BY s.live_score DESC NULLS LAST) END AS competition_rank
 FROM v_competition_scores s WHERE s.competition_id=4
)
SELECT s.competition_rank,u.full_name,s.score FROM standings s JOIN users u USING(user_id)
ORDER BY s.competition_rank NULLS LAST,s.user_id;

-- Q13 | Which exercises descend from Barbell Bench Press, and at what depth? | recursive CTE
WITH RECURSIVE tree AS (
 SELECT exercise_id,exercise_name,parent_exercise_id,0 AS depth,ARRAY[exercise_id] AS path
 FROM exercises WHERE exercise_name='Barbell Bench Press'
 UNION ALL
 SELECT e.exercise_id,e.exercise_name,e.parent_exercise_id,t.depth+1,t.path||e.exercise_id
 FROM exercises e JOIN tree t ON e.parent_exercise_id=t.exercise_id
 WHERE NOT e.exercise_id=ANY(t.path)
)
SELECT exercise_id,exercise_name,parent_exercise_id,depth FROM tree ORDER BY depth,exercise_id;

-- Q14 | Which users recorded both running and football? | INTERSECT
WITH eligible AS (
 SELECT user_id FROM activities WHERE sport_type='RUN'
 INTERSECT
 SELECT user_id FROM activities WHERE sport_type='FOOTBALL'
)
SELECT u.user_id,u.full_name FROM eligible JOIN users u USING(user_id) ORDER BY u.user_id;

-- Q15 | Which entry pairs have no qualifying performance? | EXCEPT
WITH unscored AS (
 SELECT competition_id,user_id FROM competition_entries
 EXCEPT
 SELECT competition_id,user_id FROM v_competition_scores WHERE live_score IS NOT NULL
)
SELECT x.competition_id,c.title,x.user_id,u.full_name FROM unscored x
JOIN competitions c USING(competition_id) JOIN users u USING(user_id)
ORDER BY x.competition_id,x.user_id;

-- Q16 | How do same-date running records compare across sleep-log categories? | CASE + aggregation
SELECT p.user_id,u.full_name,
 COUNT(*) FILTER(WHERE sleep_category='7h or more') AS recorded_runs_group_a,
 COUNT(*) FILTER(WHERE sleep_category='under 6h') AS recorded_runs_group_b,
 ROUND(AVG(pace_min_per_km) FILTER(WHERE sleep_category='7h or more'),2) AS mean_pace_group_a,
 ROUND(AVG(pace_min_per_km) FILTER(WHERE sleep_category='under 6h'),2) AS mean_pace_group_b
FROM v_sleep_vs_pace p JOIN users u USING(user_id)
GROUP BY p.user_id,u.full_name
HAVING COUNT(*) FILTER(WHERE sleep_category='7h or more')>0 AND COUNT(*) FILTER(WHERE sleep_category='under 6h')>0
ORDER BY p.user_id LIMIT 10;

-- Q17 | Which athletes logged more than one sport in the same week? | date grouping
SELECT a.user_id,u.full_name,DATE_TRUNC('week',a.activity_date)::date AS week_start,
       COUNT(DISTINCT a.sport_type) AS sports,COUNT(*) AS sessions
FROM activities a JOIN users u USING(user_id)
GROUP BY a.user_id,u.full_name,DATE_TRUNC('week',a.activity_date)::date
HAVING COUNT(DISTINCT a.sport_type)>1
ORDER BY week_start,a.user_id LIMIT 10;

-- Q18 | Which users belong to more than one team? | aggregate
SELECT u.user_id,u.full_name,COUNT(*) AS teams
FROM team_members m JOIN users u USING(user_id)
GROUP BY u.user_id,u.full_name HAVING COUNT(*)>1 ORDER BY teams DESC,u.user_id LIMIT 10;

-- Q19 | Which competitions were accepting registrations at the seed snapshot? | date filtering
WITH params AS (SELECT TIMESTAMP '2026-11-14 12:00:00' AS as_of),
counts AS (SELECT c.competition_id,COUNT(e.user_id) AS entrants
FROM competitions c LEFT JOIN competition_entries e USING(competition_id) GROUP BY c.competition_id)
SELECT c.competition_id,c.title,c.registration_deadline,c.max_participants-x.entrants AS remaining_slots
FROM competitions c JOIN counts x USING(competition_id) CROSS JOIN params p
WHERE p.as_of<=c.registration_deadline AND x.entrants<c.max_participants
ORDER BY c.registration_deadline,c.competition_id;

-- Q20 | How many activities were recorded each month by sport? | DATE_TRUNC + aggregation
SELECT DATE_TRUNC('month',activity_date)::date AS month_start,sport_type,COUNT(*) AS activities
FROM activities GROUP BY DATE_TRUNC('month',activity_date)::date,sport_type
ORDER BY month_start,sport_type;

-- Q21 | What recorded set volume belongs to Barbell Bench Press and its variations by month? | recursive CTE and aggregation
WITH RECURSIVE family(exercise_id,path) AS (
 SELECT exercise_id,ARRAY[exercise_id] FROM exercises WHERE exercise_name='Barbell Bench Press'
 UNION ALL SELECT e.exercise_id,f.path||e.exercise_id FROM exercises e JOIN family f ON e.parent_exercise_id=f.exercise_id
 WHERE NOT e.exercise_id=ANY(f.path)
)
SELECT DATE_TRUNC('month',a.activity_date)::date AS month_start,e.exercise_name,
       COUNT(*) AS logged_sets,SUM(w.reps*w.weight_kg) AS recorded_volume_kg,MAX(w.weight_kg) AS maximum_recorded_kg
FROM family f JOIN workout_sets w USING(exercise_id) JOIN exercises e USING(exercise_id)
JOIN activities a USING(activity_id) WHERE a.sport_type='GYM'
GROUP BY DATE_TRUNC('month',a.activity_date)::date,e.exercise_name
ORDER BY month_start,e.exercise_name;

-- Q22 | What historical football totals were recorded per team and athlete? | multi-table aggregation
SELECT t.team_name,u.full_name,COUNT(*) AS appearances,SUM(f.goals) AS goals,
       SUM(f.assists) AS assists,SUM(f.minutes_played) AS minutes
FROM football_stats f JOIN activities a USING(activity_id)
JOIN teams t USING(team_id) JOIN users u USING(user_id)
GROUP BY t.team_id,t.team_name,u.user_id,u.full_name ORDER BY t.team_name,goals DESC,u.user_id LIMIT 12;

-- Q23 | Which exercise or competition names match 'bench' or 'October', respectively? | UNION ALL and ILIKE
SELECT 'Exercise' AS item_type,exercise_id AS item_id,exercise_name AS name FROM exercises WHERE exercise_name ILIKE '%bench%'
UNION ALL
SELECT 'Competition',competition_id,title FROM competitions WHERE title ILIKE '%October%'
ORDER BY item_type,item_id;
