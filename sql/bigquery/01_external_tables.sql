DECLARE project_id STRING DEFAULT @project_id;
DECLARE raw_dataset STRING DEFAULT @raw_dataset;
DECLARE gcs_prefix STRING DEFAULT @gcs_movielens_prefix;

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE EXTERNAL TABLE `%s.%s.movies_ext` (
  movieId STRING,
  title STRING,
  genres STRING
)
OPTIONS (
  format = 'CSV',
  uris = ['%s/movies.csv'],
  skip_leading_rows = 1,
  field_delimiter = ',',
  quote = '"',
  allow_quoted_newlines = TRUE
)
""", project_id, raw_dataset, gcs_prefix);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE EXTERNAL TABLE `%s.%s.user_rating_history_ext` (
  userId STRING,
  movieId STRING,
  rating STRING,
  tstamp STRING
)
OPTIONS (
  format = 'CSV',
  uris = ['%s/user_rating_history.csv'],
  skip_leading_rows = 1,
  field_delimiter = ',',
  quote = '"',
  allow_quoted_newlines = TRUE
)
""", project_id, raw_dataset, gcs_prefix);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE EXTERNAL TABLE `%s.%s.ratings_for_additional_users_ext` (
  userId STRING,
  movieId STRING,
  rating STRING,
  tstamp STRING
)
OPTIONS (
  format = 'CSV',
  uris = ['%s/ratings_for_additional_users.csv'],
  skip_leading_rows = 1,
  field_delimiter = ',',
  quote = '"',
  allow_quoted_newlines = TRUE
)
""", project_id, raw_dataset, gcs_prefix);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE EXTERNAL TABLE `%s.%s.belief_data_ext` (
  userId STRING,
  movieId STRING,
  isSeen STRING,
  watchDate STRING,
  userElicitRating STRING,
  userPredictRating STRING,
  userCertainty STRING,
  tstamp STRING,
  movie_idx STRING,
  source STRING,
  systemPredictRating STRING
)
OPTIONS (
  format = 'CSV',
  uris = ['%s/belief_data.csv'],
  skip_leading_rows = 1,
  field_delimiter = ',',
  quote = '"',
  allow_quoted_newlines = TRUE
)
""", project_id, raw_dataset, gcs_prefix);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE EXTERNAL TABLE `%s.%s.movie_elicitation_set_ext` (
  movieId STRING,
  month_idx STRING,
  source STRING,
  tstamp STRING
)
OPTIONS (
  format = 'CSV',
  uris = ['%s/movie_elicitation_set.csv'],
  skip_leading_rows = 1,
  field_delimiter = ',',
  quote = '"',
  allow_quoted_newlines = TRUE
)
""", project_id, raw_dataset, gcs_prefix);

EXECUTE IMMEDIATE FORMAT("""
CREATE OR REPLACE EXTERNAL TABLE `%s.%s.user_recommendation_history_ext` (
  userId STRING,
  tstamp STRING,
  movieId STRING,
  predictedRating STRING
)
OPTIONS (
  format = 'CSV',
  uris = ['%s/user_recommendation_history.csv'],
  skip_leading_rows = 1,
  field_delimiter = ',',
  quote = '"',
  allow_quoted_newlines = TRUE
)
""", project_id, raw_dataset, gcs_prefix);
