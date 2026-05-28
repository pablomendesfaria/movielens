DECLARE project_id STRING DEFAULT @project_id;
DECLARE raw_dataset STRING DEFAULT @raw_dataset;
DECLARE analytics_dataset STRING DEFAULT @analytics_dataset;

EXECUTE IMMEDIATE FORMAT("""
WITH checks AS (
  SELECT 'raw.movies_ext.row_count' AS check_name, COUNT(*) = 0 AS failed, CAST(COUNT(*) AS STRING) AS observed_value, 'Raw movies source should not be empty.' AS detail FROM `%s.%s.movies_ext`
  UNION ALL SELECT 'raw.user_rating_history_ext.row_count', COUNT(*) = 0, CAST(COUNT(*) AS STRING), 'Raw ratings source should not be empty.' FROM `%s.%s.user_rating_history_ext`
  UNION ALL SELECT 'raw.ratings_for_additional_users_ext.row_count', COUNT(*) = 0, CAST(COUNT(*) AS STRING), 'Raw additional ratings source should not be empty.' FROM `%s.%s.ratings_for_additional_users_ext`
  UNION ALL SELECT 'raw.belief_data_ext.row_count', COUNT(*) = 0, CAST(COUNT(*) AS STRING), 'Raw belief source should not be empty.' FROM `%s.%s.belief_data_ext`
  UNION ALL SELECT 'raw.movie_elicitation_set_ext.row_count', COUNT(*) = 0, CAST(COUNT(*) AS STRING), 'Raw elicitation set source should not be empty.' FROM `%s.%s.movie_elicitation_set_ext`
  UNION ALL SELECT 'raw.user_recommendation_history_ext.row_count', COUNT(*) = 0, CAST(COUNT(*) AS STRING), 'Raw recommendations source should not be empty.' FROM `%s.%s.user_recommendation_history_ext`

  UNION ALL SELECT 'dim_movie.unique_grain', COUNT(*) != COUNT(DISTINCT movie_id), CAST(COUNT(*) - COUNT(DISTINCT movie_id) AS STRING), 'dim_movie grain should be one row per movie_id.' FROM `%s.%s.dim_movie`
  UNION ALL SELECT 'dim_user.unique_grain', COUNT(*) != COUNT(DISTINCT user_id), CAST(COUNT(*) - COUNT(DISTINCT user_id) AS STRING), 'dim_user grain should be one row per user_id.' FROM `%s.%s.dim_user`
  UNION ALL SELECT 'bridge_movie_genre.unique_grain', COUNT(*) != COUNT(DISTINCT FORMAT('%%d|%%s', movie_id, genre)), CAST(COUNT(*) - COUNT(DISTINCT FORMAT('%%d|%%s', movie_id, genre)) AS STRING), 'bridge_movie_genre grain should be one row per movie_id and genre.' FROM `%s.%s.bridge_movie_genre`

  UNION ALL SELECT 'fact_ratings.rating_range', COUNTIF(rating < 0.5 OR rating > 5.0 OR rating IS NULL) > 0, CAST(COUNTIF(rating < 0.5 OR rating > 5.0 OR rating IS NULL) AS STRING), 'fact_ratings should contain only explicit ratings from 0.5 to 5.0.' FROM `%s.%s.fact_ratings`
  UNION ALL SELECT 'fact_ratings.unique_grain', COUNT(*) > 0, CAST(COUNT(*) AS STRING), 'fact_ratings grain should be user_id, movie_id, rated_at and source_file.' FROM (SELECT user_id, movie_id, rated_at, source_file FROM `%s.%s.fact_ratings` GROUP BY user_id, movie_id, rated_at, source_file HAVING COUNT(*) > 1)
  UNION ALL SELECT 'fact_ratings.relationship_movie', COUNTIF(m.movie_id IS NULL) > 0, CAST(COUNTIF(m.movie_id IS NULL) AS STRING), 'fact_ratings movie_id should exist in dim_movie.' FROM `%s.%s.fact_ratings` f LEFT JOIN `%s.%s.dim_movie` m USING (movie_id)
  UNION ALL SELECT 'fact_ratings.relationship_user', COUNTIF(u.user_id IS NULL) > 0, CAST(COUNTIF(u.user_id IS NULL) AS STRING), 'fact_ratings user_id should exist in dim_user.' FROM `%s.%s.fact_ratings` f LEFT JOIN `%s.%s.dim_user` u USING (user_id)

  UNION ALL SELECT 'fact_beliefs.is_seen_values', COUNTIF(is_seen NOT IN (-1, 0, 1) OR is_seen IS NULL) > 0, CAST(COUNTIF(is_seen NOT IN (-1, 0, 1) OR is_seen IS NULL) AS STRING), 'fact_beliefs is_seen should be -1, 0 or 1.' FROM `%s.%s.fact_beliefs`
  UNION ALL SELECT 'fact_beliefs.unique_grain', COUNT(*) > 0, CAST(COUNT(*) AS STRING), 'fact_beliefs grain should be user_id, movie_id, elicited_at, movie_idx and source.' FROM (SELECT user_id, movie_id, elicited_at, movie_idx, source FROM `%s.%s.fact_beliefs` GROUP BY user_id, movie_id, elicited_at, movie_idx, source HAVING COUNT(*) > 1)
  UNION ALL SELECT 'fact_beliefs.watch_date_status_values', COUNTIF(watch_date_status NOT IN ('known', 'unknown', 'not_applicable', 'invalid') OR watch_date_status IS NULL) > 0, CAST(COUNTIF(watch_date_status NOT IN ('known', 'unknown', 'not_applicable', 'invalid') OR watch_date_status IS NULL) AS STRING), 'watch_date_status should classify conditional watch_date availability.' FROM `%s.%s.fact_beliefs`
  UNION ALL SELECT 'fact_beliefs.conditional_response_fields', COUNTIF((is_seen != 1 AND user_elicit_rating IS NOT NULL) OR (is_seen != 0 AND (user_predict_rating IS NOT NULL OR user_certainty IS NOT NULL))) > 0, CAST(COUNTIF((is_seen != 1 AND user_elicit_rating IS NOT NULL) OR (is_seen != 0 AND (user_predict_rating IS NOT NULL OR user_certainty IS NOT NULL))) AS STRING), 'Belief response fields should only be populated for the applicable is_seen status.' FROM `%s.%s.fact_beliefs`
  UNION ALL SELECT 'fact_beliefs.user_elicit_rating_range', COUNTIF(user_elicit_rating IS NOT NULL AND (user_elicit_rating < 0.5 OR user_elicit_rating > 5.0 OR ABS(user_elicit_rating * 2 - ROUND(user_elicit_rating * 2)) > 0.000001)) > 0, CAST(COUNTIF(user_elicit_rating IS NOT NULL AND (user_elicit_rating < 0.5 OR user_elicit_rating > 5.0 OR ABS(user_elicit_rating * 2 - ROUND(user_elicit_rating * 2)) > 0.000001)) AS STRING), 'user_elicit_rating should be 0.5 to 5.0 in half-star increments when populated.' FROM `%s.%s.fact_beliefs`
  UNION ALL SELECT 'fact_beliefs.user_predict_rating_range', COUNTIF(user_predict_rating IS NOT NULL AND (user_predict_rating < 0.5 OR user_predict_rating > 5.0 OR ABS(user_predict_rating * 2 - ROUND(user_predict_rating * 2)) > 0.000001)) > 0, CAST(COUNTIF(user_predict_rating IS NOT NULL AND (user_predict_rating < 0.5 OR user_predict_rating > 5.0 OR ABS(user_predict_rating * 2 - ROUND(user_predict_rating * 2)) > 0.000001)) AS STRING), 'user_predict_rating should be 0.5 to 5.0 in half-star increments when populated.' FROM `%s.%s.fact_beliefs`
  UNION ALL SELECT 'fact_beliefs.user_certainty_range', COUNTIF(user_certainty IS NOT NULL AND (user_certainty < 1.0 OR user_certainty > 5.0 OR ABS(user_certainty - ROUND(user_certainty)) > 0.000001)) > 0, CAST(COUNTIF(user_certainty IS NOT NULL AND (user_certainty < 1.0 OR user_certainty > 5.0 OR ABS(user_certainty - ROUND(user_certainty)) > 0.000001)) AS STRING), 'user_certainty should be 1.0 to 5.0 in one-point increments when populated.' FROM `%s.%s.fact_beliefs`
  UNION ALL SELECT 'fact_beliefs.system_prediction_range', COUNTIF(system_predict_rating IS NOT NULL AND (system_predict_rating < 0 OR system_predict_rating > 5)) > 0, CAST(COUNTIF(system_predict_rating IS NOT NULL AND (system_predict_rating < 0 OR system_predict_rating > 5)) AS STRING), 'system_predict_rating should be between 0.0 and 5.0 when populated.' FROM `%s.%s.fact_beliefs`
  UNION ALL SELECT 'fact_beliefs.relationship_movie', COUNTIF(m.movie_id IS NULL) > 0, CAST(COUNTIF(m.movie_id IS NULL) AS STRING), 'fact_beliefs movie_id should exist in dim_movie.' FROM `%s.%s.fact_beliefs` f LEFT JOIN `%s.%s.dim_movie` m USING (movie_id)
  UNION ALL SELECT 'fact_beliefs.relationship_user', COUNTIF(u.user_id IS NULL) > 0, CAST(COUNTIF(u.user_id IS NULL) AS STRING), 'fact_beliefs user_id should exist in dim_user.' FROM `%s.%s.fact_beliefs` f LEFT JOIN `%s.%s.dim_user` u USING (user_id)

  UNION ALL SELECT 'fact_recommendations.predicted_rating_range', COUNTIF(predicted_rating < 0 OR predicted_rating > 5 OR predicted_rating IS NULL) > 0, CAST(COUNTIF(predicted_rating < 0 OR predicted_rating > 5 OR predicted_rating IS NULL) AS STRING), 'Predicted ratings should be between 0.0 and 5.0.' FROM `%s.%s.fact_recommendations`
  UNION ALL SELECT 'fact_recommendations.unique_grain', COUNT(*) > 0, CAST(COUNT(*) AS STRING), 'fact_recommendations grain should be user_id, movie_id and recommended_at.' FROM (SELECT user_id, movie_id, recommended_at FROM `%s.%s.fact_recommendations` GROUP BY user_id, movie_id, recommended_at HAVING COUNT(*) > 1)
  UNION ALL SELECT 'fact_recommendations.relationship_movie', COUNTIF(m.movie_id IS NULL) > 0, CAST(COUNTIF(m.movie_id IS NULL) AS STRING), 'fact_recommendations movie_id should exist in dim_movie.' FROM `%s.%s.fact_recommendations` f LEFT JOIN `%s.%s.dim_movie` m USING (movie_id)
  UNION ALL SELECT 'fact_recommendations.relationship_user', COUNTIF(u.user_id IS NULL) > 0, CAST(COUNTIF(u.user_id IS NULL) AS STRING), 'fact_recommendations user_id should exist in dim_user.' FROM `%s.%s.fact_recommendations` f LEFT JOIN `%s.%s.dim_user` u USING (user_id)

  UNION ALL SELECT 'fact_elicitation_sets.unique_grain', COUNT(*) > 0, CAST(COUNT(*) AS STRING), 'fact_elicitation_sets grain should be movie_id, month_idx and source.' FROM (SELECT movie_id, month_idx, source FROM `%s.%s.fact_elicitation_sets` GROUP BY movie_id, month_idx, source HAVING COUNT(*) > 1)
  UNION ALL SELECT 'fact_elicitation_sets.relationship_movie', COUNTIF(m.movie_id IS NULL) > 0, CAST(COUNTIF(m.movie_id IS NULL) AS STRING), 'fact_elicitation_sets movie_id should exist in dim_movie.' FROM `%s.%s.fact_elicitation_sets` f LEFT JOIN `%s.%s.dim_movie` m USING (movie_id)

  UNION ALL SELECT 'dim_movie.placeholder_consistency', COUNTIF(is_missing_from_movies_source AND NOT STARTS_WITH(movie_title, 'Unknown movie ')) > 0, CAST(COUNTIF(is_missing_from_movies_source AND NOT STARTS_WITH(movie_title, 'Unknown movie ')) AS STRING), 'Movies missing from source should use Unknown movie placeholders.' FROM `%s.%s.dim_movie`
  UNION ALL SELECT 'dim_movie.release_year_plausible', COUNTIF(release_year IS NOT NULL AND (release_year < 1874 OR release_year > EXTRACT(YEAR FROM CURRENT_DATE()) + 2)) > 0, CAST(COUNTIF(release_year IS NOT NULL AND (release_year < 1874 OR release_year > EXTRACT(YEAR FROM CURRENT_DATE()) + 2)) AS STRING), 'release_year should be plausible when populated.' FROM `%s.%s.dim_movie`
)
SELECT *
FROM checks
WHERE failed
ORDER BY check_name
""",
project_id, raw_dataset,
project_id, raw_dataset,
project_id, raw_dataset,
project_id, raw_dataset,
project_id, raw_dataset,
project_id, raw_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset);
