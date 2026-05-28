DECLARE project_id STRING DEFAULT @project_id;
DECLARE raw_dataset STRING DEFAULT @raw_dataset;
DECLARE analytics_dataset STRING DEFAULT @analytics_dataset;
DECLARE location STRING DEFAULT @location;

EXECUTE IMMEDIATE FORMAT(
  "CREATE SCHEMA IF NOT EXISTS `%s.%s` OPTIONS(location = '%s')",
  project_id,
  raw_dataset,
  location
);

EXECUTE IMMEDIATE FORMAT(
  "CREATE SCHEMA IF NOT EXISTS `%s.%s` OPTIONS(location = '%s')",
  project_id,
  analytics_dataset,
  location
);
