# FitVerse | Phase 7: Queries, views and indexes

**Group 13 — Muhammad Ammad Ali (BCSF25M022), Muhammad Kamil (BCSF25M044)**

**Repository:** https://github.com/ammad-ali10/db-project-g13/ | **Target:** PostgreSQL 16

## Overview
The database contains 15 tables and 20,535 fictional records. This phase provides 23 domain questions, six reusable views (including a restricted directory and reporting views), two new B-tree indexes with measured before/after plans, and ten validation checks.

### Verification environment
We use PostgreSQL 16 and psql for the queries, views, index benchmarks and validation checks. Native psql execution transcripts are saved in Phase-07/Evidence/ (verified locally on PostgreSQL 18.6). This report retains the results and EXPLAIN excerpts from prior SQL verification. Query results use the supplied seed ending 2026-11-14; benchmark timings vary with hardware and cache state.

### Rubric coverage
| Required category | Provided |
| --- | --- |
| 5 multi-table joins incl. outer join | Q01–Q05; Q05 is LEFT JOIN; additional joins in Q22 |
| 3 GROUP BY + HAVING | Q06–Q08; also Q16–Q18 |
| 3 subqueries incl. correlated | Q09–Q11; Q09 is correlated |
| 2 window / CTE incl. recursive | Q12, Q13; Q21 extends recursive rollup |
| 2 set operations | Q14 INTERSECT; Q15 EXCEPT; Q23 UNION ALL |
| 20 standalone queries | 23 distinct queries; complete SQL in 02_queries.sql |
| 3 views with security and reporting | 6 views; optional reader access test |
| 2 indexes with EXPLAIN before/after | Both use native planner with sequential scans enabled; actual plans captured |

## Part A — Analytical questions and sample results
Each sample below is an actual result excerpt (up to five rows). Full native psql outputs for all 23 queries are saved in Evidence/Phase-07_02_queries.txt.

### Q01 — Which athletes recorded runs, on which route and date?
**Concept:** multi-table JOIN

```sql
SELECT a.activity_id,u.full_name,a.activity_date,ro.route_name,ro.distance_km,r.finish_time_sec
FROM activities a JOIN users u USING(user_id) JOIN run_details r USING(activity_id)
JOIN routes ro USING(route_id)
WHERE a.sport_type='RUN' ORDER BY a.activity_date DESC,a.activity_id LIMIT 10;
```

**Returned rows:** 10 (after any explicit LIMIT). Sample:

| activity_id | full_name | activity_date | route_name | distance_km | finish_time_sec |
| --- | --- | --- | --- | --- | --- |
| 1317 | Ali Mirza | 2026-11-14 | Jallo Park 6K Trail | 6.00 | 2122 |
| 1319 | Adeel Nawaz | 2026-11-14 | Gulberg Main Boulevard 4K | 4.00 | 1536 |
| 1323 | Omar Khan | 2026-11-14 | Thokar Niaz Baig 14K Hills | 14.00 | 5091 |
| 1325 | Noor Mirza | 2026-11-14 | Cantt Green Belt 8K Loop | 8.00 | 3111 |
| 1336 | Saad Chaudhry | 2026-11-14 | Bund Road 10K Out-and-Back | 10.00 | 4114 |

### Q02 — What football match statistics did athletes log for their teams?
**Concept:** multi-table JOIN

```sql
SELECT a.activity_id,u.full_name,t.team_name,a.activity_date,f.goals,f.assists,f.minutes_played
FROM activities a JOIN users u USING(user_id) JOIN football_stats f USING(activity_id)
JOIN teams t USING(team_id) WHERE a.sport_type='FOOTBALL'
ORDER BY a.activity_date DESC,a.activity_id LIMIT 10;
```

**Returned rows:** 10 (after any explicit LIMIT). Sample:

| activity_id | full_name | team_name | activity_date | goals | assists | minutes_played |
| --- | --- | --- | --- | --- | --- | --- |
| 1316 | Ali Mirza | DHA Warriors | 2026-11-14 | 1 | 0 | 32 |
| 1321 | Farhan Chaudhry | Johar Town United | 2026-11-14 | 0 | 0 | 90 |
| 1322 | Zainab Khan | DHA Warriors | 2026-11-14 | 0 | 2 | 89 |
| 1324 | Usman Khan | DHA Warriors | 2026-11-14 | 0 | 0 | 52 |
| 1327 | Kamran Raza | Johar Town United | 2026-11-14 | 1 | 1 | 87 |

### Q03 — Which exercises and sets were performed in the first gym session?
**Concept:** multi-table JOIN

```sql
SELECT a.activity_id,u.full_name,w.set_number,e.exercise_name,w.reps,w.weight_kg
FROM activities a JOIN users u USING(user_id) JOIN workout_sets w USING(activity_id)
JOIN exercises e USING(exercise_id)
WHERE a.activity_id=(SELECT MIN(activity_id) FROM activities WHERE sport_type='GYM')
ORDER BY w.set_number;
```

**Returned rows:** 20 (after any explicit LIMIT). Sample:

| activity_id | full_name | set_number | exercise_name | reps | weight_kg |
| --- | --- | --- | --- | --- | --- |
| 2 | Taimur Mirza | 1 | Incline Barbell Bench Press | 5 | 55.00 |
| 2 | Taimur Mirza | 2 | Incline Barbell Bench Press | 5 | 55.00 |
| 2 | Taimur Mirza | 3 | Incline Barbell Bench Press | 5 | 55.00 |
| 2 | Taimur Mirza | 4 | Incline Barbell Bench Press | 4 | 55.00 |
| 2 | Taimur Mirza | 5 | Incline Barbell Bench Press | 5 | 52.50 |

### Q04 — Who entered each competition, who organized it, and when?
**Concept:** multi-table JOIN

```sql
SELECT c.competition_id,c.title,u.full_name AS participant,o.full_name AS organizer,e.registered_at
FROM competition_entries e JOIN competitions c USING(competition_id)
JOIN users u ON u.user_id=e.user_id JOIN users o ON o.user_id=c.organizer_id
ORDER BY c.competition_id,e.user_id LIMIT 10;
```

**Returned rows:** 10 (after any explicit LIMIT). Sample:

| competition_id | title | participant | organizer | registered_at |
| --- | --- | --- | --- | --- |
| 1 | October Fastest Run Sprint | Taimur Mirza | Junaid Baig | 2026-09-10 03:00:00 |
| 1 | October Fastest Run Sprint | Rabia Malik | Junaid Baig | 2026-09-24 08:50:00 |
| 1 | October Fastest Run Sprint | Saad Gill | Junaid Baig | 2026-09-24 13:36:00 |
| 1 | October Fastest Run Sprint | Zainab Khan | Junaid Baig | 2026-09-22 17:09:00 |
| 1 | October Fastest Run Sprint | Junaid Nawaz | Junaid Baig | 2026-09-10 02:34:00 |

### Q05 — Which registered users have no activity records?
**Concept:** outer JOIN

```sql
SELECT u.user_id,u.full_name,u.role FROM users u
LEFT JOIN activities a ON a.user_id=u.user_id
WHERE a.activity_id IS NULL ORDER BY u.user_id;
```

**Returned rows:** 2 (after any explicit LIMIT). Sample:

| user_id | full_name | role |
| --- | --- | --- |
| 6 | Noman Mirza | ANALYST |
| 7 | Noman Aslam | ANALYST |

### Q06 — Which teams have more than five roster members?
**Concept:** GROUP BY HAVING

```sql
SELECT t.team_id,t.team_name,COUNT(m.user_id) AS members
FROM teams t JOIN team_members m USING(team_id)
GROUP BY t.team_id,t.team_name HAVING COUNT(m.user_id)>5
ORDER BY members DESC,t.team_id;
```

**Returned rows:** 12 (after any explicit LIMIT). Sample:

| team_id | team_name | members |
| --- | --- | --- |
| 2 | Gulberg Strikers | 11 |
| 3 | Model Town FC | 11 |
| 4 | DHA Warriors | 11 |
| 1 | Lahore XI | 10 |
| 6 | Walled City Lions | 9 |

### Q07 — Which running routes have been completed at least ten times?
**Concept:** GROUP BY HAVING

```sql
SELECT ro.route_id,ro.route_name,COUNT(r.activity_id) AS runs
FROM routes ro JOIN run_details r USING(route_id)
GROUP BY ro.route_id,ro.route_name HAVING COUNT(r.activity_id)>=10
ORDER BY runs DESC,ro.route_id;
```

**Returned rows:** 18 (after any explicit LIMIT). Sample:

| route_id | route_name | runs |
| --- | --- | --- |
| 16 | Ravi Riverside 9K Trail | 36 |
| 10 | Greater Iqbal Park 5K Loop | 34 |
| 5 | Bund Road 10K Out-and-Back | 33 |
| 4 | Jallo Park 6K Trail | 32 |
| 14 | Wagah Road 12K Tempo | 30 |

### Q08 — Which competitions use at least 80 percent of their capacity?
**Concept:** GROUP BY HAVING

```sql
SELECT c.competition_id,c.title,COUNT(e.user_id) AS entries,c.max_participants,
       ROUND(100.0*COUNT(e.user_id)/c.max_participants,2) AS capacity_pct
FROM competitions c LEFT JOIN competition_entries e USING(competition_id)
GROUP BY c.competition_id,c.title,c.max_participants
HAVING COUNT(e.user_id)>=0.8*c.max_participants
ORDER BY capacity_pct DESC,c.competition_id;
```

**Returned rows:** 3 (after any explicit LIMIT). Sample:

| competition_id | title | entries | max_participants | capacity_pct |
| --- | --- | --- | --- | --- |
| 4 | Lahore Football Goals Cup | 16 | 16 | 100.00 |
| 8 | Early Season Goals Derby | 10 | 12 | 83.33 |
| 5 | November Distance Dash | 20 | 25 | 80.00 |

### Q09 — Which runs finished faster than the average on the same route?
**Concept:** correlated subquery

```sql
SELECT r.activity_id,u.full_name,ro.route_name,r.finish_time_sec,
       ROUND((SELECT AVG(x.finish_time_sec) FROM run_details x WHERE x.route_id=r.route_id),2) AS route_average_sec
FROM run_details r JOIN activities a USING(activity_id) JOIN users u USING(user_id) JOIN routes ro USING(route_id)
WHERE r.finish_time_sec < (SELECT AVG(x.finish_time_sec) FROM run_details x WHERE x.route_id=r.route_id)
ORDER BY r.route_id,r.finish_time_sec,r.activity_id LIMIT 10;
```

**Returned rows:** 10 (after any explicit LIMIT). Sample:

| activity_id | full_name | route_name | finish_time_sec | route_average_sec |
| --- | --- | --- | --- | --- |
| 651 | Noman Butt | Canal Bank 5K Loop | 1271 | 1815.68 |
| 1278 | Talha Bhatti | Canal Bank 5K Loop | 1343 | 1815.68 |
| 657 | Rabia Malik | Canal Bank 5K Loop | 1533 | 1815.68 |
| 816 | Rabia Malik | Canal Bank 5K Loop | 1551 | 1815.68 |
| 175 | Mahnoor Awan | Canal Bank 5K Loop | 1559 | 1815.68 |

### Q10 — Which competitions have more entries than the mean count across all competitions?
**Concept:** subquery

```sql
WITH counts AS (
 SELECT c.competition_id,c.title,COUNT(e.user_id) AS entries
 FROM competitions c LEFT JOIN competition_entries e USING(competition_id)
 GROUP BY c.competition_id,c.title
)
SELECT * FROM counts WHERE entries>(SELECT AVG(entries) FROM counts)
ORDER BY entries DESC,competition_id;
```

**Returned rows:** 4 (after any explicit LIMIT). Sample:

| competition_id | title | entries |
| --- | --- | --- |
| 2 | October Distance Challenge | 21 |
| 5 | November Distance Dash | 20 |
| 3 | Iron October Max Lift | 17 |
| 4 | Lahore Football Goals Cup | 16 |

### Q11 — Which exercises have no logged sets?
**Concept:** NOT EXISTS subquery

```sql
SELECT e.exercise_id,e.exercise_name
FROM exercises e WHERE NOT EXISTS (SELECT 1 FROM workout_sets w WHERE w.exercise_id=e.exercise_id)
ORDER BY e.exercise_id;
```

**Returned rows:** 4 (after any explicit LIMIT). Sample:

| exercise_id | exercise_name |
| --- | --- |
| 3 | Decline Barbell Bench Press |
| 14 | Sumo Deadlift |
| 15 | Deficit Deadlift |
| 23 | Arnold Press |

### Q12 — What are tie-aware ranks in football competition 4?
**Concept:** window function

```sql
WITH standings AS (
 SELECT s.user_id,s.live_score AS score,
   CASE WHEN s.live_score IS NOT NULL THEN RANK() OVER (ORDER BY s.live_score DESC NULLS LAST) END AS competition_rank
 FROM v_competition_scores s WHERE s.competition_id=4
)
SELECT s.competition_rank,u.full_name,s.score FROM standings s JOIN users u USING(user_id)
ORDER BY s.competition_rank NULLS LAST,s.user_id;
```

**Returned rows:** 16 (after any explicit LIMIT). Sample:

| competition_rank | full_name | score |
| --- | --- | --- |
| 1 | Farhan Abbasi | 7.00 |
| 1 | Omar Awan | 7.00 |
| 3 | Ali Mirza | 4.00 |
| 4 | Noman Sheikh | 3.00 |
| 5 | Farhan Javed | 2.00 |

Ranks 1, 1, 3 demonstrate standard competition ranking. A score of NULL is not ranked.

### Q13 — Which exercises descend from Barbell Bench Press, and at what depth?
**Concept:** recursive CTE

```sql
WITH RECURSIVE tree AS (
 SELECT exercise_id,exercise_name,parent_exercise_id,0 AS depth,ARRAY[exercise_id] AS path
 FROM exercises WHERE exercise_name='Barbell Bench Press'
 UNION ALL
 SELECT e.exercise_id,e.exercise_name,e.parent_exercise_id,t.depth+1,t.path||e.exercise_id
 FROM exercises e JOIN tree t ON e.parent_exercise_id=t.exercise_id
 WHERE NOT e.exercise_id=ANY(t.path)
)
SELECT exercise_id,exercise_name,parent_exercise_id,depth FROM tree ORDER BY depth,exercise_id;
```

**Returned rows:** 6 (after any explicit LIMIT). Sample:

| exercise_id | exercise_name | parent_exercise_id | depth |
| --- | --- | --- | --- |
| 1 | Barbell Bench Press | NULL | 0 |
| 2 | Incline Barbell Bench Press | 1 | 1 |
| 3 | Decline Barbell Bench Press | 1 | 1 |
| 4 | Close-Grip Bench Press | 1 | 1 |
| 5 | Dumbbell Bench Press | 1 | 1 |

### Q14 — Which users recorded both running and football?
**Concept:** INTERSECT

```sql
WITH eligible AS (
 SELECT user_id FROM activities WHERE sport_type='RUN'
 INTERSECT
 SELECT user_id FROM activities WHERE sport_type='FOOTBALL'
)
SELECT u.user_id,u.full_name FROM eligible JOIN users u USING(user_id) ORDER BY u.user_id;
```

**Returned rows:** 18 (after any explicit LIMIT). Sample:

| user_id | full_name |
| --- | --- |
| 1 | Ali Mirza |
| 3 | Farhan Javed |
| 5 | Haris Rehman |
| 10 | Saad Gill |
| 11 | Farhan Chaudhry |

### Q15 — Which entry pairs have no qualifying performance?
**Concept:** EXCEPT

```sql
WITH unscored AS (
 SELECT competition_id,user_id FROM competition_entries
 EXCEPT
 SELECT competition_id,user_id FROM v_competition_scores WHERE live_score IS NOT NULL
)
SELECT x.competition_id,c.title,x.user_id,u.full_name FROM unscored x
JOIN competitions c USING(competition_id) JOIN users u USING(user_id)
ORDER BY x.competition_id,x.user_id;
```

**Returned rows:** 25 (after any explicit LIMIT). Sample:

| competition_id | title | user_id | full_name |
| --- | --- | --- | --- |
| 1 | October Fastest Run Sprint | 4 | Taimur Mirza |
| 1 | October Fastest Run Sprint | 12 | Zainab Khan |
| 1 | October Fastest Run Sprint | 22 | Amna Iqbal |
| 1 | October Fastest Run Sprint | 35 | Ahmed Lodhi |
| 1 | October Fastest Run Sprint | 36 | Danish Raza |

### Q16 — How do same-date running records compare across sleep-log categories?
**Concept:** CASE + aggregation

```sql
SELECT p.user_id,u.full_name,
 COUNT(*) FILTER(WHERE sleep_category='7h or more') AS recorded_runs_group_a,
 COUNT(*) FILTER(WHERE sleep_category='under 6h') AS recorded_runs_group_b,
 ROUND(AVG(pace_min_per_km) FILTER(WHERE sleep_category='7h or more'),2) AS mean_pace_group_a,
 ROUND(AVG(pace_min_per_km) FILTER(WHERE sleep_category='under 6h'),2) AS mean_pace_group_b
FROM v_sleep_vs_pace p JOIN users u USING(user_id)
GROUP BY p.user_id,u.full_name
HAVING COUNT(*) FILTER(WHERE sleep_category='7h or more')>0 AND COUNT(*) FILTER(WHERE sleep_category='under 6h')>0
ORDER BY p.user_id LIMIT 10;
```

**Returned rows:** 10 (after any explicit LIMIT). Sample:

| user_id | full_name | recorded_runs_group_a | recorded_runs_group_b | mean_pace_group_a | mean_pace_group_b |
| --- | --- | --- | --- | --- | --- |
| 2 | Junaid Baig | 10 | 5 | 5.36 | 5.69 |
| 3 | Farhan Javed | 5 | 6 | 5.78 | 6.29 |
| 8 | Adeel Nawaz | 5 | 13 | 6.13 | 6.42 |
| 14 | Omar Khan | 10 | 1 | 6.01 | 6.29 |
| 15 | Usman Khan | 4 | 1 | 4.87 | 5.24 |

Group A denotes logged sleep >=420 minutes; group B denotes positive logged sleep <360 minutes. This is a descriptive same-date comparison of fictional records, not a causal conclusion.

### Q17 — Which athletes logged more than one sport in the same week?
**Concept:** date grouping

```sql
SELECT a.user_id,u.full_name,DATE_TRUNC('week',a.activity_date)::date AS week_start,
       COUNT(DISTINCT a.sport_type) AS sports,COUNT(*) AS sessions
FROM activities a JOIN users u USING(user_id)
GROUP BY a.user_id,u.full_name,DATE_TRUNC('week',a.activity_date)::date
HAVING COUNT(DISTINCT a.sport_type)>1
ORDER BY week_start,a.user_id LIMIT 10;
```

**Returned rows:** 10 (after any explicit LIMIT). Sample:

| user_id | full_name | week_start | sports | sessions |
| --- | --- | --- | --- | --- |
| 1 | Ali Mirza | 2026-09-14 | 2 | 3 |
| 2 | Junaid Baig | 2026-09-14 | 2 | 3 |
| 3 | Farhan Javed | 2026-09-14 | 2 | 4 |
| 4 | Taimur Mirza | 2026-09-14 | 2 | 5 |
| 5 | Haris Rehman | 2026-09-14 | 2 | 5 |

### Q18 — Which users belong to more than one team?
**Concept:** aggregate

```sql
SELECT u.user_id,u.full_name,COUNT(*) AS teams
FROM team_members m JOIN users u USING(user_id)
GROUP BY u.user_id,u.full_name HAVING COUNT(*)>1 ORDER BY teams DESC,u.user_id LIMIT 10;
```

**Returned rows:** 10 (after any explicit LIMIT). Sample:

| user_id | full_name | teams |
| --- | --- | --- |
| 11 | Farhan Chaudhry | 8 |
| 34 | Fatima Khan | 7 |
| 20 | Kamran Raza | 6 |
| 23 | Farhan Abbasi | 6 |
| 5 | Haris Rehman | 5 |

### Q19 — Which competitions were accepting registrations at the seed snapshot?
**Concept:** date filtering

```sql
WITH params AS (SELECT TIMESTAMP '2026-11-14 12:00:00' AS as_of),
counts AS (SELECT c.competition_id,COUNT(e.user_id) AS entrants
FROM competitions c LEFT JOIN competition_entries e USING(competition_id) GROUP BY c.competition_id)
SELECT c.competition_id,c.title,c.registration_deadline,c.max_participants-x.entrants AS remaining_slots
FROM competitions c JOIN counts x USING(competition_id) CROSS JOIN params p
WHERE p.as_of<=c.registration_deadline AND x.entrants<c.max_participants
ORDER BY c.registration_deadline,c.competition_id;
```

**Returned rows:** 1 (after any explicit LIMIT). Sample:

| competition_id | title | registration_deadline | remaining_slots |
| --- | --- | --- | --- |
| 6 | Winter Gym Showdown | 2026-11-25 18:59:00 | 12 |

As-of date is intentionally fixed to the seed snapshot, not CURRENT_DATE, for reproducibility.

### Q20 — How many activities were recorded each month by sport?
**Concept:** DATE_TRUNC + aggregation

```sql
SELECT DATE_TRUNC('month',activity_date)::date AS month_start,sport_type,COUNT(*) AS activities
FROM activities GROUP BY DATE_TRUNC('month',activity_date)::date,sport_type
ORDER BY month_start,sport_type;
```

**Returned rows:** 9 (after any explicit LIMIT). Sample:

| month_start | sport_type | activities |
| --- | --- | --- |
| 2026-09-01 | FOOTBALL | 27 |
| 2026-09-01 | GYM | 186 |
| 2026-09-01 | RUN | 131 |
| 2026-10-01 | FOOTBALL | 72 |
| 2026-10-01 | GYM | 377 |

### Q21 — What recorded set volume belongs to Barbell Bench Press and its variations by month?
**Concept:** recursive CTE and aggregation

```sql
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
```

**Returned rows:** 15 (after any explicit LIMIT). Sample:

| month_start | exercise_name | logged_sets | recorded_volume_kg | maximum_recorded_kg |
| --- | --- | --- | --- | --- |
| 2026-09-01 | Barbell Bench Press | 114 | 54362.50 | 95.00 |
| 2026-09-01 | Close-Grip Bench Press | 75 | 27835.00 | 75.00 |
| 2026-09-01 | Dumbbell Bench Press | 92 | 17015.00 | 37.50 |
| 2026-09-01 | Incline Barbell Bench Press | 77 | 23257.50 | 70.00 |
| 2026-09-01 | Incline Dumbbell Press | 132 | 19362.50 | 32.50 |

### Q22 — What historical football totals were recorded per team and athlete?
**Concept:** multi-table aggregation

```sql
SELECT t.team_name,u.full_name,COUNT(*) AS appearances,SUM(f.goals) AS goals,
       SUM(f.assists) AS assists,SUM(f.minutes_played) AS minutes
FROM football_stats f JOIN activities a USING(activity_id)
JOIN teams t USING(team_id) JOIN users u USING(user_id)
GROUP BY t.team_id,t.team_name,u.user_id,u.full_name ORDER BY t.team_name,goals DESC,u.user_id LIMIT 12;
```

**Returned rows:** 12 (after any explicit LIMIT). Sample:

| team_name | full_name | appearances | goals | assists | minutes |
| --- | --- | --- | --- | --- | --- |
| DHA Warriors | Ali Mirza | 3 | 4 | 0 | 212 |
| DHA Warriors | Farhan Abbasi | 3 | 3 | 1 | 247 |
| DHA Warriors | Rabia Hashmi | 2 | 2 | 2 | 148 |
| DHA Warriors | Farhan Chaudhry | 1 | 1 | 0 | 51 |
| DHA Warriors | Usman Khan | 2 | 1 | 0 | 142 |

### Q23 — Which exercise or competition names match 'bench' or 'October', respectively?
**Concept:** UNION ALL and ILIKE

```sql
SELECT 'Exercise' AS item_type,exercise_id AS item_id,exercise_name AS name FROM exercises WHERE exercise_name ILIKE '%bench%'
UNION ALL
SELECT 'Competition',competition_id,title FROM competitions WHERE title ILIKE '%October%'
ORDER BY item_type,item_id;
```

**Returned rows:** 8 (after any explicit LIMIT). Sample:

| item_type | item_id | name |
| --- | --- | --- |
| Competition | 1 | October Fastest Run Sprint |
| Competition | 2 | October Distance Challenge |
| Competition | 3 | Iron October Max Lift |
| Exercise | 1 | Barbell Bench Press |
| Exercise | 2 | Incline Barbell Bench Press |

## Part B — Reusable views
### v_public_athletes
Restricted active-user directory; exposes IDs and names only.

| user_id | full_name |
| --- | --- |
| 1 | Ali Mirza |
| 2 | Junaid Baig |
| 3 | Farhan Javed |

### v_leaderboards
Live rank by metric-specific direction, with ties and NULL ranks.

| competition_id | title | scoring_metric | sport_type | sort_direction | route_id | start_date | end_date | user_id | full_name | score | competition_rank |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | October Fastest Run Sprint | FASTEST_RUN_SEC | RUN | ASC | 1 | 2026-10-01 | 2026-10-31 | 9 | Rabia Malik | 1533.00 | 1 |
| 1 | October Fastest Run Sprint | FASTEST_RUN_SEC | RUN | ASC | 1 | 2026-10-01 | 2026-10-31 | 39 | Haris Rana | 1772.00 | 2 |
| 1 | October Fastest Run Sprint | FASTEST_RUN_SEC | RUN | ASC | 1 | 2026-10-01 | 2026-10-31 | 10 | Saad Gill | 1793.00 | 3 |

### v_sleep_quality
Project-defined derived sleep-log values; zero recorded minutes yields a NULL score.

| sleep_id | user_id | log_date | light_mins | deep_mins | rem_mins | total_sleep_mins | restorative_share_pct | project_sleep_score |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 1 | 2026-09-15 | 277 | 82 | 92 | 451 | 38.58 | 90.67 |
| 2 | 2 | 2026-09-15 | 233 | 66 | 107 | 406 | 42.61 | 88.63 |
| 3 | 3 | 2026-09-15 | 200 | 75 | 89 | 364 | 45.05 | 85.50 |

### v_sleep_vs_pace
Same wake-date association with recorded run pace; no causal claim.

| activity_id | user_id | activity_date | route_id | route_name | total_sleep_mins | sleep_category | pace_min_per_km |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 3 | 2026-09-15 | 5 | Bund Road 10K Out-and-Back | 364 | other / unmeasured | 6.3333 |
| 4 | 11 | 2026-09-15 | 1 | Canal Bank 5K Loop | 483 | 7h or more | 6.4900 |
| 9 | 28 | 2026-09-15 | 7 | Ring Road Service Lane 15K | 358 | under 6h | 5.5333 |

### v_personal_records
Live highest recorded set by user and exercise; earliest date breaks ties.

| user_id | full_name | exercise_id | exercise_name | best_weight_kg | achieved_date |
| --- | --- | --- | --- | --- | --- |
| 1 | Ali Mirza | 1 | Barbell Bench Press | 67.50 | 2026-09-29 |
| 1 | Ali Mirza | 2 | Incline Barbell Bench Press | 57.50 | 2026-09-24 |
| 1 | Ali Mirza | 4 | Close-Grip Bench Press | 60.00 | 2026-11-07 |

### v_competition_scores
Source of truth from qualifying sport/date/route records and cached score for comparison.

| competition_id | title | scoring_metric | sport_type | sort_direction | route_id | start_date | end_date | user_id | registered_at | cached_score | live_score |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | October Fastest Run Sprint | FASTEST_RUN_SEC | RUN | ASC | 1 | 2026-10-01 | 2026-10-31 | 4 | 2026-09-10 03:00:00 | NULL | NULL |
| 1 | October Fastest Run Sprint | FASTEST_RUN_SEC | RUN | ASC | 1 | 2026-10-01 | 2026-10-31 | 9 | 2026-09-24 08:50:00 | 1533.00 | 1533.00 |
| 1 | October Fastest Run Sprint | FASTEST_RUN_SEC | RUN | ASC | 1 | 2026-10-01 | 2026-10-31 | 10 | 2026-09-24 13:36:00 | 1793.00 | 1793.00 |

**View implementation:** We define all six views and their access restrictions in 01_views.sql. The NOLOGIN role isolation test in 05_security_demo.sql verifies that the role can read the directory while access to the underlying users and sleep_records tables is denied. The table below records the prior verification result; psql captures the local result in Evidence/Phase-07_05_security_demo.txt. Full multi-role privilege design is Phase 8.

| can_read_directory | can_read_private_users | can_read_private_sleep |
| --- | --- | --- |
| true | false | false |

## Part C — Performance evidence
Both indexes were benchmarked on the same queries before and after creation, with ANALYZE and normal sequential, bitmap and index scans enabled. No scan was forced. The excerpts below retain the prior measurements. Native EXPLAIN (ANALYZE, BUFFERS) plans from PostgreSQL 18.6 are saved in Evidence/Phase-07_03_indexes.txt.

| ID | Index | Columns | Before scan | After scan | Before ms | After ms |
| --- | --- | --- | --- | --- | --- | --- |
| I01 | idx_activities_user_date | activities (user_id, activity_date) | Seq Scan | Bitmap Index + Heap Scan | 0.469 | 0.145 |
| I02 | idx_workout_sets_exercise | workout_sets (exercise_id) | Seq Scan | Bitmap Index + Heap Scan | 2.185 | 0.350 |

### I01 — idx_activities_user_date
**Before:**

```text
Sort  (cost=34.67..34.68 rows=5 width=16) (actual time=0.312..0.317 rows=6 loops=1)
  Sort Key: activity_date, activity_id
  Sort Method: quicksort  Memory: 17kB
  Buffers: shared hit=11
  ->  Seq Scan on activities  (cost=0.00..34.61 rows=5 width=16) (actual time=0.145..0.279 rows=6 loops=1)
        Filter: ((activity_date >= '2026-10-01'::date) AND (activity_date <= '2026-10-07'::date) AND (user_id = 10))
        Rows Removed by Filter: 1343
        Buffers: shared hit=11
Planning:
  Buffers: shared hit=26
Planning Time: 0.758 ms
Execution Time: 0.469 ms
```

**After:**

```text
Sort  (cost=14.37..14.39 rows=5 width=16) (actual time=0.070..0.074 rows=6 loops=1)
  Sort Key: activity_date, activity_id
  Sort Method: quicksort  Memory: 17kB
  Buffers: shared hit=2 read=2
  ->  Bitmap Heap Scan on activities  (cost=4.34..14.32 rows=5 width=16) (actual time=0.043..0.051 rows=6 loops=1)
        Recheck Cond: ((user_id = 10) AND (activity_date >= '2026-10-01'::date) AND (activity_date <= '2026-10-07'::date))
        Heap Blocks: exact=2
        Buffers: shared hit=2 read=2
        ->  Bitmap Index Scan on idx_activities_user_date  (cost=0.00..4.34 rows=5 width=0) (actual time=0.028..0.029 rows=6 loops=1)
              Index Cond: ((user_id = 10) AND (activity_date >= '2026-10-01'::date) AND (activity_date <= '2026-10-07'::date))
              Buffers: shared read=2
Planning:
  Buffers: shared hit=26 read=1
Planning Time: 1.092 ms
Execution Time: 0.145 ms
```

### I02 — idx_workout_sets_exercise
**Before:**

```text
Seq Scan on workout_sets  (cost=0.00..217.81 rows=248 width=18) (actual time=0.114..1.723 rows=248 loops=1)
  Filter: (exercise_id = 7)
  Rows Removed by Filter: 11257
  Buffers: shared hit=74
Planning:
  Buffers: shared hit=26
Planning Time: 1.794 ms
Execution Time: 2.185 ms
```

**After:**

```text
Bitmap Heap Scan on workout_sets  (cost=6.21..83.31 rows=248 width=18) (actual time=0.065..0.259 rows=248 loops=1)
  Recheck Cond: (exercise_id = 7)
  Heap Blocks: exact=45
  Buffers: shared hit=45 read=2
  ->  Bitmap Index Scan on idx_workout_sets_exercise  (cost=0.00..6.14 rows=248 width=0) (actual time=0.049..0.050 rows=248 loops=1)
        Index Cond: (exercise_id = 7)
        Buffers: shared read=2
Planning:
  Buffers: shared hit=19 read=1
Planning Time: 0.174 ms
Execution Time: 0.350 ms
```

Timings are single observations on the seed data, not a guaranteed production improvement. Access-path changes and rows filtered are the primary evidence.

## Part D — Validation
| test | violations |
| --- | --- |
| Cached score differs from live score | 0 |
| Null score has a rank | 0 |
| Scored entry lacks a rank | 0 |
| Tie has multiple ranks | 0 |
| Rank does not equal one plus strictly better scores | 0 |
| Incorrect public view fields | 0 |
| Public view contains inactive user | 0 |
| Cached personal record differs from live record | 0 |
| Derived date differs from wake-up | 0 |
| Invalid synthetic sleep score | 0 |

All ten checks returned zero violations. Phase 6 separately confirmed 137 score comparisons, 12 seed-business-rule queries and 32 negative constraint tests. All 23 queries and 6 views executed without SQL errors.

**Phase 8 scope:** We will add role/ownership checks, trigger-maintained caches, deferred subtype integrity, atomic registration and transaction scenarios. Live derived views do not enforce these write-time rules.
