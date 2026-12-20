-- FitVerse Phase 7: reusable views, run after Phase 6.
-- Scores are computed live from qualifying source records. verified_score remains
-- a cached snapshot pending Phase 8 refresh; the leaderboard uses live scores.
CREATE OR REPLACE VIEW v_competition_scores AS
SELECT c.competition_id, c.title, c.scoring_metric, m.sport_type, m.sort_direction,
       c.route_id, c.start_date, c.end_date, e.user_id, e.registered_at,
       e.verified_score AS cached_score,
       CASE c.scoring_metric
         WHEN 'FASTEST_RUN_SEC' THEN (
           SELECT MIN(r.finish_time_sec) FROM activities a JOIN run_details r USING(activity_id)
           WHERE a.user_id=e.user_id AND a.sport_type=m.sport_type
             AND a.activity_date BETWEEN c.start_date AND c.end_date AND r.route_id=c.route_id)
         WHEN 'TOTAL_DISTANCE_KM' THEN (
           SELECT SUM(ro.distance_km) FROM activities a JOIN run_details r USING(activity_id)
           JOIN routes ro USING(route_id)
           WHERE a.user_id=e.user_id AND a.sport_type=m.sport_type
             AND a.activity_date BETWEEN c.start_date AND c.end_date)
         WHEN 'MAX_WEIGHT_KG' THEN (
           SELECT MAX(w.weight_kg) FROM activities a JOIN workout_sets w USING(activity_id)
           WHERE a.user_id=e.user_id AND a.sport_type=m.sport_type
             AND a.activity_date BETWEEN c.start_date AND c.end_date)
         WHEN 'TOTAL_GOALS' THEN (
           SELECT SUM(f.goals) FROM activities a JOIN football_stats f USING(activity_id)
           WHERE a.user_id=e.user_id AND a.sport_type=m.sport_type
             AND a.activity_date BETWEEN c.start_date AND c.end_date)
       END::numeric(10,2) AS live_score
FROM competitions c JOIN competition_metrics m USING(scoring_metric)
JOIN competition_entries e USING(competition_id);

-- Security view: explicit columns, active profiles only, security barrier.
-- Base-table grants are NOT implied by this view; see optional 05_security_demo.sql.
CREATE OR REPLACE VIEW v_public_athletes WITH (security_barrier=true) AS
SELECT user_id, full_name FROM users WHERE is_active;
REVOKE ALL ON users FROM PUBLIC;
REVOKE ALL ON v_public_athletes FROM PUBLIC;

-- Report: partition by competition, preserve ties, and do not rank NULL.
CREATE OR REPLACE VIEW v_leaderboards AS
WITH ranked AS (
  SELECT s.*,
    CASE WHEN live_score IS NOT NULL THEN RANK() OVER (
      PARTITION BY competition_id
      ORDER BY CASE WHEN sort_direction='ASC' THEN live_score END ASC NULLS LAST,
               CASE WHEN sort_direction='DESC' THEN live_score END DESC NULLS LAST
    ) END AS competition_rank
  FROM v_competition_scores s
)
SELECT r.competition_id,r.title,r.scoring_metric,r.sport_type,r.sort_direction,
       r.route_id, r.start_date,r.end_date,r.user_id,u.full_name,
       r.live_score AS score,r.competition_rank
FROM ranked r JOIN users u USING(user_id);

-- Derives total sleep minutes, restorative-stage share, and a composite reporting score.
-- Missing/zero measured stage minutes are not converted into a quality rating.
CREATE OR REPLACE VIEW v_sleep_quality AS
WITH totals AS (
 SELECT sleep_id,user_id,log_date,light_mins,deep_mins,rem_mins,
        light_mins+deep_mins+rem_mins AS total_sleep_mins
 FROM sleep_records
)
SELECT *, ROUND((deep_mins+rem_mins)*100.0/NULLIF(total_sleep_mins,0),2) AS restorative_share_pct,
 CASE WHEN total_sleep_mins>0 THEN
  ROUND(LEAST(60.0,total_sleep_mins*60.0/480)
       +LEAST(40.0,(deep_mins+rem_mins)*40.0/(total_sleep_mins*0.45)),2)
 END AS project_sleep_score
FROM totals;

-- Same calendar date as wake-up; time of day of activity is not stored.
-- Interpret as a same-date association, NOT evidence of a causal effect.
CREATE OR REPLACE VIEW v_sleep_vs_pace AS
SELECT a.activity_id,a.user_id,a.activity_date,r.route_id,ro.route_name,
       s.total_sleep_mins,
       CASE WHEN s.total_sleep_mins>=420 THEN '7h or more'
            WHEN s.total_sleep_mins<360 AND s.total_sleep_mins>0 THEN 'under 6h'
            ELSE 'other / unmeasured' END AS sleep_category,
       ROUND(r.finish_time_sec/60.0/ro.distance_km,4) AS pace_min_per_km
FROM activities a JOIN run_details r USING(activity_id) JOIN routes ro USING(route_id)
JOIN v_sleep_quality s ON s.user_id=a.user_id AND s.log_date=a.activity_date
WHERE a.sport_type='RUN';

-- Actual current PR is computed from raw records, with earliest date on a tie.
-- Phase 8 will make personal_records a transactionally refreshed cache.
CREATE OR REPLACE VIEW v_personal_records AS
WITH best AS (
 SELECT a.user_id,w.exercise_id,w.weight_kg,a.activity_date,
        ROW_NUMBER() OVER (PARTITION BY a.user_id,w.exercise_id
                           ORDER BY w.weight_kg DESC,a.activity_date,a.activity_id,w.set_number) AS rn
 FROM activities a JOIN workout_sets w USING(activity_id) WHERE a.sport_type='GYM'
)
SELECT b.user_id,u.full_name,b.exercise_id,e.exercise_name,
       b.weight_kg AS best_weight_kg,b.activity_date AS achieved_date
FROM best b JOIN users u USING(user_id) JOIN exercises e USING(exercise_id)
WHERE rn=1;

COMMENT ON VIEW v_public_athletes IS 'Restricted active-user directory: no email, credentials, birth dates, or biometric data.';
COMMENT ON VIEW v_leaderboards IS 'Live competition ranks; NULL scores remain unranked; route-specific lowest time or descending score.';
COMMENT ON VIEW v_sleep_quality IS 'Derived sleep duration, restorative-stage share, and composite reporting score.';
