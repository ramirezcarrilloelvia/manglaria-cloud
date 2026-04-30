CREATE TABLE IF NOT EXISTS `PROJECT_ID.DATASET.TABLE_NAME` (
  timestamp TIMESTAMP,
  dataset_key STRING,
  mode STRING,
  run_id STRING,
  segment_id STRING,
  variable STRING,
  value FLOAT64,
  created_at TIMESTAMP
)
PARTITION BY DATE(timestamp)
CLUSTER BY dataset_key, mode, run_id, segment_id;
