DECLARE project_id STRING DEFAULT @project_id;
DECLARE analytics_dataset STRING DEFAULT @analytics_dataset;

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE TABLE `%s.%s.dim_movie` AS
WITH all_movie_ids AS (
  SELECT movie_id FROM `%s.%s.stg_movies`
  UNION DISTINCT SELECT movie_id FROM `%s.%s.stg_user_rating_history`
  UNION DISTINCT SELECT movie_id FROM `%s.%s.stg_ratings_for_additional_users`
  UNION DISTINCT SELECT movie_id FROM `%s.%s.stg_belief_data`
  UNION DISTINCT SELECT movie_id FROM `%s.%s.stg_movie_elicitation_set`
  UNION DISTINCT SELECT movie_id FROM `%s.%s.stg_user_recommendation_history`
)
SELECT
  ids.movie_id,
  COALESCE(m.movie_title, FORMAT('Unknown movie %%d', ids.movie_id)) AS movie_title,
  COALESCE(m.movie_title_clean, FORMAT('Unknown movie %%d', ids.movie_id)) AS movie_title_clean,
  m.release_year,
  m.movie_id IS NULL AS is_missing_from_movies_source
FROM all_movie_ids ids
LEFT JOIN `%s.%s.stg_movies` m USING (movie_id)
WHERE ids.movie_id IS NOT NULL
""",
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE TABLE `%s.%s.bridge_movie_genre` AS
SELECT DISTINCT
  movie_id,
  TRIM(genre) AS genre
FROM `%s.%s.stg_movies`,
UNNEST(SPLIT(COALESCE(genres_raw, '(no genres listed)'), '|')) AS genre
WHERE movie_id IS NOT NULL
  AND TRIM(genre) IS NOT NULL
  AND TRIM(genre) != '(no genres listed)'
""", project_id, analytics_dataset, project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE TABLE `%s.%s.dim_user` AS
WITH user_events AS (
  SELECT user_id, rated_at AS observed_at, TRUE AS has_ratings, FALSE AS has_beliefs, FALSE AS has_recommendations
  FROM `%s.%s.stg_user_rating_history`
  UNION ALL
  SELECT user_id, rated_at, TRUE, FALSE, FALSE
  FROM `%s.%s.stg_ratings_for_additional_users`
  UNION ALL
  SELECT user_id, elicited_at, FALSE, TRUE, FALSE
  FROM `%s.%s.stg_belief_data`
  UNION ALL
  SELECT user_id, recommended_at, FALSE, FALSE, TRUE
  FROM `%s.%s.stg_user_recommendation_history`
)
SELECT
  user_id,
  MIN(observed_at) AS first_observed_at,
  MAX(observed_at) AS last_observed_at,
  LOGICAL_OR(has_ratings) AS has_ratings,
  LOGICAL_OR(has_beliefs) AS has_beliefs,
  LOGICAL_OR(has_recommendations) AS has_recommendations
FROM user_events
WHERE user_id IS NOT NULL
GROUP BY user_id
""",
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset);
