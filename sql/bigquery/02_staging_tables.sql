DECLARE project_id STRING DEFAULT @project_id;
DECLARE raw_dataset STRING DEFAULT @raw_dataset;
DECLARE analytics_dataset STRING DEFAULT @analytics_dataset;

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE TABLE `%s.%s.stg_movies` AS
SELECT
  SAFE_CAST(NULLIF(movieId, '') AS INT64) AS movie_id,
  NULLIF(title, '') AS movie_title,
  NULLIF(TRIM(REGEXP_REPLACE(title, r'\\s*\\(\\d{4}\\)\\s*$', '')), '') AS movie_title_clean,
  SAFE_CAST(REGEXP_EXTRACT(title, r'\\((\\d{4})\\)\\s*$') AS INT64) AS release_year,
  NULLIF(genres, '') AS genres_raw
FROM `%s.%s.movies_ext`
""", project_id, analytics_dataset, project_id, raw_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE TABLE `%s.%s.stg_user_rating_history` AS
SELECT
  SAFE_CAST(NULLIF(userId, '') AS INT64) AS user_id,
  SAFE_CAST(NULLIF(movieId, '') AS INT64) AS movie_id,
  NULLIF(rating, '') AS rating_raw,
  SAFE_CAST(NULLIF(UPPER(TRIM(rating)), 'NA') AS FLOAT64) AS rating,
  CASE
    WHEN UPPER(TRIM(rating)) = 'NA' THEN 'not_available'
    WHEN SAFE_CAST(rating AS FLOAT64) = -1 THEN 'not_observed'
    WHEN SAFE_CAST(rating AS FLOAT64) BETWEEN 0.5 AND 5.0 THEN 'explicit'
    ELSE 'invalid'
  END AS rating_status,
  SAFE_CAST(NULLIF(tstamp, '') AS TIMESTAMP) AS rated_at,
  DATE(SAFE_CAST(NULLIF(tstamp, '') AS TIMESTAMP)) AS rating_date,
  'user_rating_history' AS source_file
FROM `%s.%s.user_rating_history_ext`
""", project_id, analytics_dataset, project_id, raw_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE TABLE `%s.%s.stg_ratings_for_additional_users` AS
SELECT
  SAFE_CAST(NULLIF(userId, '') AS INT64) AS user_id,
  SAFE_CAST(NULLIF(movieId, '') AS INT64) AS movie_id,
  NULLIF(rating, '') AS rating_raw,
  SAFE_CAST(NULLIF(UPPER(TRIM(rating)), 'NA') AS FLOAT64) AS rating,
  CASE
    WHEN UPPER(TRIM(rating)) = 'NA' THEN 'not_available'
    WHEN SAFE_CAST(rating AS FLOAT64) = -1 THEN 'not_observed'
    WHEN SAFE_CAST(rating AS FLOAT64) BETWEEN 0.5 AND 5.0 THEN 'explicit'
    ELSE 'invalid'
  END AS rating_status,
  SAFE_CAST(NULLIF(tstamp, '') AS TIMESTAMP) AS rated_at,
  DATE(SAFE_CAST(NULLIF(tstamp, '') AS TIMESTAMP)) AS rating_date,
  'ratings_for_additional_users' AS source_file
FROM `%s.%s.ratings_for_additional_users_ext`
""", project_id, analytics_dataset, project_id, raw_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE TABLE `%s.%s.stg_belief_data` AS
SELECT
  SAFE_CAST(NULLIF(userId, '') AS INT64) AS user_id,
  SAFE_CAST(NULLIF(movieId, '') AS INT64) AS movie_id,
  SAFE_CAST(NULLIF(isSeen, '') AS INT64) AS is_seen,
  CASE
    WHEN SAFE_CAST(NULLIF(isSeen, '') AS INT64) = 1 THEN 'seen'
    WHEN SAFE_CAST(NULLIF(isSeen, '') AS INT64) = 0 THEN 'not_seen'
    WHEN SAFE_CAST(NULLIF(isSeen, '') AS INT64) = -1 THEN 'unknown'
    ELSE 'invalid'
  END AS seen_status,
  CASE
    WHEN SAFE_CAST(NULLIF(isSeen, '') AS INT64) = 1
      THEN DATE(SAFE_CAST(NULLIF(watchDate, '') AS TIMESTAMP))
  END AS watch_date,
  CASE
    WHEN SAFE_CAST(NULLIF(isSeen, '') AS INT64) != 1 THEN 'not_applicable'
    WHEN NULLIF(watchDate, '') IS NULL THEN 'unknown'
    WHEN SAFE_CAST(NULLIF(watchDate, '') AS TIMESTAMP) IS NULL THEN 'invalid'
    ELSE 'known'
  END AS watch_date_status,
  CASE
    WHEN SAFE_CAST(NULLIF(isSeen, '') AS INT64) = 1
      THEN SAFE_CAST(NULLIF(userElicitRating, '-1') AS FLOAT64)
  END AS user_elicit_rating,
  CASE
    WHEN SAFE_CAST(NULLIF(isSeen, '') AS INT64) = 0
      THEN SAFE_CAST(NULLIF(userPredictRating, '-1') AS FLOAT64)
  END AS user_predict_rating,
  CASE
    WHEN SAFE_CAST(NULLIF(isSeen, '') AS INT64) = 0
      THEN SAFE_CAST(NULLIF(userCertainty, '-1') AS FLOAT64)
  END AS user_certainty,
  SAFE_CAST(NULLIF(tstamp, '') AS TIMESTAMP) AS elicited_at,
  DATE(SAFE_CAST(NULLIF(tstamp, '') AS TIMESTAMP)) AS elicited_date,
  SAFE_CAST(NULLIF(movie_idx, '') AS INT64) AS movie_idx,
  SAFE_CAST(NULLIF(source, '') AS INT64) AS source,
  SAFE_CAST(NULLIF(systemPredictRating, '') AS FLOAT64) AS system_predict_rating
FROM `%s.%s.belief_data_ext`
""", project_id, analytics_dataset, project_id, raw_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE TABLE `%s.%s.stg_movie_elicitation_set` AS
SELECT
  SAFE_CAST(NULLIF(movieId, '') AS INT64) AS movie_id,
  SAFE_CAST(NULLIF(month_idx, '') AS INT64) AS month_idx,
  SAFE_CAST(NULLIF(source, '') AS INT64) AS source,
  SAFE_CAST(NULLIF(tstamp, '') AS TIMESTAMP) AS set_updated_at,
  DATE(SAFE_CAST(NULLIF(tstamp, '') AS TIMESTAMP)) AS set_updated_date
FROM `%s.%s.movie_elicitation_set_ext`
""", project_id, analytics_dataset, project_id, raw_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE TABLE `%s.%s.stg_user_recommendation_history` AS
SELECT
  SAFE_CAST(NULLIF(userId, '') AS INT64) AS user_id,
  TIMESTAMP_SECONDS(SAFE_CAST(NULLIF(tstamp, '') AS INT64)) AS recommended_at,
  DATE(TIMESTAMP_SECONDS(SAFE_CAST(NULLIF(tstamp, '') AS INT64))) AS recommended_date,
  SAFE_CAST(NULLIF(movieId, '') AS INT64) AS movie_id,
  SAFE_CAST(NULLIF(predictedRating, '') AS FLOAT64) AS predicted_rating
FROM `%s.%s.user_recommendation_history_ext`
""", project_id, analytics_dataset, project_id, raw_dataset);
