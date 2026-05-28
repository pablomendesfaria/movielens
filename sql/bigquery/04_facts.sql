DECLARE project_id STRING DEFAULT @project_id;
DECLARE analytics_dataset STRING DEFAULT @analytics_dataset;

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE TABLE `%s.%s.fact_beliefs` AS
SELECT
  user_id,
  movie_id,
  elicited_at,
  elicited_date,
  movie_idx,
  source,
  is_seen,
  seen_status,
  watch_date,
  watch_date_status,
  user_elicit_rating,
  user_predict_rating,
  user_certainty,
  system_predict_rating,
  user_predict_rating - system_predict_rating AS prediction_delta,
  user_predict_rating IS NOT NULL AS has_user_prediction,
  user_elicit_rating IS NOT NULL AS has_user_elicit_rating
FROM `%s.%s.stg_belief_data`
WHERE user_id IS NOT NULL
  AND movie_id IS NOT NULL
  AND elicited_at IS NOT NULL
""", project_id, analytics_dataset, project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE TABLE `%s.%s.fact_ratings` AS
SELECT
  user_id,
  movie_id,
  rated_at,
  rating_date,
  AVG(rating) AS rating,
  MIN(rating) AS min_rating,
  MAX(rating) AS max_rating,
  COUNT(DISTINCT rating) AS distinct_rating_count,
  COUNT(DISTINCT rating) > 1 AS has_rating_conflict,
  rating_status,
  source_file,
  COUNT(*) AS duplicate_count
FROM (
  SELECT * FROM `%s.%s.stg_user_rating_history`
  UNION ALL
  SELECT * FROM `%s.%s.stg_ratings_for_additional_users`
)
WHERE user_id IS NOT NULL
  AND movie_id IS NOT NULL
  AND rated_at IS NOT NULL
  AND rating_status = 'explicit'
GROUP BY
  user_id,
  movie_id,
  rated_at,
  rating_date,
  rating_status,
  source_file
""",
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE TABLE `%s.%s.fact_recommendations` AS
SELECT
  user_id,
  movie_id,
  recommended_at,
  recommended_date,
  AVG(predicted_rating) AS predicted_rating,
  COUNT(*) AS duplicate_count
FROM `%s.%s.stg_user_recommendation_history`
WHERE user_id IS NOT NULL
  AND movie_id IS NOT NULL
  AND recommended_at IS NOT NULL
GROUP BY
  user_id,
  movie_id,
  recommended_at,
  recommended_date
""", project_id, analytics_dataset, project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE TABLE `%s.%s.fact_elicitation_sets` AS
SELECT
  movie_id,
  month_idx,
  source,
  set_updated_at,
  set_updated_date
FROM `%s.%s.stg_movie_elicitation_set`
WHERE movie_id IS NOT NULL
  AND month_idx IS NOT NULL
  AND source IS NOT NULL
""", project_id, analytics_dataset, project_id, analytics_dataset);
