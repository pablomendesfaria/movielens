DECLARE project_id STRING DEFAULT @project_id;
DECLARE analytics_dataset STRING DEFAULT @analytics_dataset;

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE VIEW `%s.%s.vw_belief_kpis` AS
SELECT
  COUNT(*) AS total_belief_responses,
  COUNT(DISTINCT user_id) AS total_belief_users,
  COUNT(DISTINCT movie_id) AS total_belief_movies,
  COUNTIF(is_seen = 1) AS seen_responses,
  COUNTIF(is_seen = 0) AS not_seen_responses,
  COUNTIF(is_seen = -1) AS unknown_seen_responses,
  ROUND(AVG(user_certainty), 2) AS avg_user_certainty,
  ROUND(AVG(ABS(prediction_delta)), 2) AS avg_abs_prediction_delta
FROM `%s.%s.fact_beliefs`
""", project_id, analytics_dataset, project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE VIEW `%s.%s.vw_movie_kpis` AS
SELECT
  (SELECT COUNT(*) FROM `%s.%s.dim_movie`) AS total_movies,
  (SELECT COUNTIF(is_missing_from_movies_source) FROM `%s.%s.dim_movie`) AS movies_missing_metadata,
  (SELECT COUNT(*) FROM `%s.%s.dim_user`) AS total_users,
  (SELECT COUNT(*) FROM `%s.%s.fact_ratings`) AS total_explicit_ratings,
  (SELECT ROUND(AVG(rating), 2) FROM `%s.%s.fact_ratings`) AS avg_explicit_rating,
  (SELECT COUNT(*) FROM `%s.%s.fact_beliefs`) AS total_beliefs,
  (SELECT COUNT(*) FROM `%s.%s.fact_recommendations`) AS total_recommendations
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
CREATE OR REPLACE VIEW `%s.%s.vw_top_movies` AS
WITH
  top_by_volume AS (
    SELECT
      m.movie_title_clean AS filme,
      m.release_year AS ano,
      COUNT(*) AS total_ratings,
      ROUND(AVG(r.rating), 2) AS rating_medio
    FROM `%s.%s.fact_ratings` r
    JOIN `%s.%s.dim_movie` m
      ON r.movie_id = m.movie_id
    GROUP BY m.movie_id, m.movie_title_clean, m.release_year
    ORDER BY total_ratings DESC
    LIMIT 10
  )
SELECT
  filme AS `Filme`,
  ano AS `Ano`,
  total_ratings AS `Ratings`,
  rating_medio AS `Rating médio`
FROM top_by_volume
ORDER BY rating_medio DESC, total_ratings DESC
""", project_id, analytics_dataset, project_id, analytics_dataset, project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE VIEW `%s.%s.vw_top_seen_movies_by_belief` AS
WITH
  top_by_volume AS (
    SELECT
      m.movie_title_clean AS filme,
      m.release_year AS ano,
      COUNT(*) AS total_beliefs,
      ROUND(AVG(b.user_elicit_rating), 2) AS nota_media_belief
    FROM `%s.%s.fact_beliefs` b
    JOIN `%s.%s.dim_movie` m
      ON b.movie_id = m.movie_id
    WHERE
      b.is_seen = 1
      AND b.user_elicit_rating IS NOT NULL
    GROUP BY m.movie_id, m.movie_title_clean, m.release_year
    ORDER BY total_beliefs DESC
    LIMIT 10
  )
SELECT
  filme AS `Filme`,
  ano AS `Ano`,
  total_beliefs AS `Beliefs`,
  nota_media_belief AS `Nota média belief`
FROM top_by_volume
ORDER BY nota_media_belief DESC, total_beliefs DESC
""", project_id, analytics_dataset, project_id, analytics_dataset, project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE VIEW `%s.%s.vw_top_non_seen_movies_by_belief` AS
WITH
  top_by_volume AS (
    SELECT
      m.movie_title_clean AS filme,
      m.release_year AS ano,
      COUNT(*) AS total_beliefs,
      ROUND(AVG(b.user_predict_rating), 2) AS nota_media_prevista
    FROM `%s.%s.fact_beliefs` b
    JOIN `%s.%s.dim_movie` m
      ON b.movie_id = m.movie_id
    WHERE
      b.is_seen = 0
      AND b.user_predict_rating IS NOT NULL
    GROUP BY m.movie_id, m.movie_title_clean, m.release_year
    ORDER BY total_beliefs DESC
    LIMIT 10
  )
SELECT
  filme AS `Filme`,
  ano AS `Ano`,
  total_beliefs AS `Beliefs`,
  nota_media_prevista AS `Nota média prevista`
FROM top_by_volume
ORDER BY nota_media_prevista DESC, total_beliefs DESC
""", project_id, analytics_dataset, project_id, analytics_dataset, project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE VIEW `%s.%s.vw_scatter_popularity_vs_quality` AS
SELECT
  r.movie_id,
  m.movie_title_clean,
  m.release_year,
  COUNT(*) AS rating_count,
  ROUND(AVG(r.rating), 2) AS avg_rating
FROM `%s.%s.fact_ratings` r
JOIN `%s.%s.dim_movie` m USING (movie_id)
GROUP BY r.movie_id, m.movie_title_clean, m.release_year
HAVING rating_count >= 20
ORDER BY rating_count DESC, avg_rating DESC
""", project_id, analytics_dataset, project_id, analytics_dataset, project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE VIEW `%s.%s.vw_genre_performance` AS
WITH genre_ratings AS (
  SELECT
    g.genre,
    COUNT(DISTINCT g.movie_id) AS movie_count,
    COUNT(r.rating) AS rating_count,
    ROUND(AVG(r.rating), 2) AS avg_rating
  FROM `%s.%s.bridge_movie_genre` g
  LEFT JOIN `%s.%s.fact_ratings` r USING (movie_id)
  GROUP BY g.genre
),
genre_beliefs AS (
  SELECT
    g.genre,
    COUNT(b.movie_id) AS belief_response_count,
    ROUND(AVG(b.user_certainty), 2) AS avg_user_certainty
  FROM `%s.%s.bridge_movie_genre` g
  LEFT JOIN `%s.%s.fact_beliefs` b USING (movie_id)
  GROUP BY g.genre
)
SELECT
  r.genre,
  r.movie_count,
  r.rating_count,
  r.avg_rating,
  b.belief_response_count,
  b.avg_user_certainty
FROM genre_ratings r
JOIN genre_beliefs b USING (genre)
ORDER BY rating_count DESC, avg_rating DESC
""",
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE VIEW `%s.%s.vw_heatmap_ratings_over_time` AS
WITH activity AS (
  SELECT
    EXTRACT(DAYOFWEEK FROM rated_at) AS day_order,
    CASE EXTRACT(DAYOFWEEK FROM rated_at)
      WHEN 1 THEN 'Domingo'
      WHEN 2 THEN 'Segunda-feira'
      WHEN 3 THEN 'Terça-feira'
      WHEN 4 THEN 'Quarta-feira'
      WHEN 5 THEN 'Quinta-feira'
      WHEN 6 THEN 'Sexta-feira'
      WHEN 7 THEN 'Sábado'
    END AS dia_da_semana,
    CASE
      WHEN EXTRACT(HOUR FROM rated_at) BETWEEN 0 AND 3 THEN 'Madrugada 00-03'
      WHEN EXTRACT(HOUR FROM rated_at) BETWEEN 4 AND 7 THEN 'Manhã cedo 04-07'
      WHEN EXTRACT(HOUR FROM rated_at) BETWEEN 8 AND 11 THEN 'Manhã 08-11'
      WHEN EXTRACT(HOUR FROM rated_at) BETWEEN 12 AND 15 THEN 'Tarde 12-15'
      WHEN EXTRACT(HOUR FROM rated_at) BETWEEN 16 AND 19 THEN 'Fim do dia 16-19'
      ELSE 'Noite 20-23'
    END AS periodo,
    COUNT(*) AS avaliacoes
  FROM `%s.%s.fact_ratings`
  WHERE rated_at IS NOT NULL
  GROUP BY day_order, dia_da_semana, periodo
)
SELECT
  dia_da_semana,
  SUM(IF(periodo = 'Madrugada 00-03', avaliacoes, 0)) AS madrugada,
  SUM(IF(periodo = 'Manhã cedo 04-07', avaliacoes, 0)) AS manha_cedo,
  SUM(IF(periodo = 'Manhã 08-11', avaliacoes, 0)) AS manha,
  SUM(IF(periodo = 'Tarde 12-15', avaliacoes, 0)) AS tarde,
  SUM(IF(periodo = 'Fim do dia 16-19', avaliacoes, 0)) AS fim_do_dia,
  SUM(IF(periodo = 'Noite 20-23', avaliacoes, 0)) AS noite
FROM activity
GROUP BY day_order, dia_da_semana
ORDER BY day_order
""", project_id, analytics_dataset, project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE VIEW `%s.%s.vw_heatmap_belief_over_time` AS
WITH activity AS (
  SELECT
    EXTRACT(DAYOFWEEK FROM elicited_at) AS day_order,
    CASE EXTRACT(DAYOFWEEK FROM elicited_at)
      WHEN 1 THEN 'Domingo'
      WHEN 2 THEN 'Segunda-feira'
      WHEN 3 THEN 'Terça-feira'
      WHEN 4 THEN 'Quarta-feira'
      WHEN 5 THEN 'Quinta-feira'
      WHEN 6 THEN 'Sexta-feira'
      WHEN 7 THEN 'Sábado'
    END AS dia_da_semana,
    CASE
      WHEN EXTRACT(HOUR FROM elicited_at) BETWEEN 0 AND 3 THEN 'Madrugada 00-03'
      WHEN EXTRACT(HOUR FROM elicited_at) BETWEEN 4 AND 7 THEN 'Manhã cedo 04-07'
      WHEN EXTRACT(HOUR FROM elicited_at) BETWEEN 8 AND 11 THEN 'Manhã 08-11'
      WHEN EXTRACT(HOUR FROM elicited_at) BETWEEN 12 AND 15 THEN 'Tarde 12-15'
      WHEN EXTRACT(HOUR FROM elicited_at) BETWEEN 16 AND 19 THEN 'Fim do dia 16-19'
      ELSE 'Noite 20-23'
    END AS periodo,
    COUNT(*) AS respostas
  FROM `%s.%s.fact_beliefs`
  WHERE elicited_at IS NOT NULL
  GROUP BY day_order, dia_da_semana, periodo
)
SELECT
  dia_da_semana,
  SUM(IF(periodo = 'Madrugada 00-03', respostas, 0)) AS madrugada,
  SUM(IF(periodo = 'Manhã cedo 04-07', respostas, 0)) AS manha_cedo,
  SUM(IF(periodo = 'Manhã 08-11', respostas, 0)) AS manha,
  SUM(IF(periodo = 'Tarde 12-15', respostas, 0)) AS tarde,
  SUM(IF(periodo = 'Fim do dia 16-19', respostas, 0)) AS fim_do_dia,
  SUM(IF(periodo = 'Noite 20-23', respostas, 0)) AS noite
FROM activity
GROUP BY day_order, dia_da_semana
ORDER BY day_order
""", project_id, analytics_dataset, project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE VIEW `%s.%s.vw_ratings_monthly_evolution` AS
SELECT
  DATE_TRUNC(DATE(rated_at), MONTH) AS `Mês`,
  COUNT(*) AS `Ratings`,
  ROUND(AVG(rating), 2) AS `Rating médio`
FROM `%s.%s.fact_ratings`
GROUP BY `Mês`
ORDER BY `Mês`
""", project_id, analytics_dataset, project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE VIEW `%s.%s.vw_user_activity` AS
WITH rating_activity AS (
  SELECT user_id, COUNT(DISTINCT movie_id) AS rated_movie_count
  FROM `%s.%s.fact_ratings`
  GROUP BY user_id
),
belief_activity AS (
  SELECT user_id, COUNT(DISTINCT movie_id) AS belief_movie_count
  FROM `%s.%s.fact_beliefs`
  GROUP BY user_id
),
recommendation_activity AS (
  SELECT user_id, COUNT(DISTINCT movie_id) AS recommended_movie_count
  FROM `%s.%s.fact_recommendations`
  GROUP BY user_id
)
SELECT
  u.user_id,
  u.first_observed_at,
  u.last_observed_at,
  u.has_ratings,
  u.has_beliefs,
  u.has_recommendations,
  COALESCE(r.rated_movie_count, 0) AS rated_movie_count,
  COALESCE(b.belief_movie_count, 0) AS belief_movie_count,
  COALESCE(rec.recommended_movie_count, 0) AS recommended_movie_count
FROM `%s.%s.dim_user` u
LEFT JOIN rating_activity r USING (user_id)
LEFT JOIN belief_activity b USING (user_id)
LEFT JOIN recommendation_activity rec USING (user_id)
""",
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset,
project_id, analytics_dataset);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE VIEW `%s.%s.vw_certainty_distribution` AS
SELECT
  CAST(user_certainty AS INT64) AS nivel_certeza,
  CASE CAST(user_certainty AS INT64)
    WHEN 1 THEN 'Nenhuma'
    WHEN 2 THEN 'Muito pouca'
    WHEN 3 THEN 'Moderada'
    WHEN 4 THEN 'Muita'
    WHEN 5 THEN 'Total'
  END AS faixa_de_certeza,
  COUNT(*) AS respostas,
  ROUND(AVG(user_predict_rating), 2) AS nota_prevista_media
FROM `%s.%s.fact_beliefs`
WHERE is_seen = 0
  AND user_certainty IS NOT NULL
GROUP BY nivel_certeza, faixa_de_certeza
ORDER BY nivel_certeza
""", project_id, analytics_dataset, project_id, analytics_dataset);
