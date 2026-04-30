# Cargar CSV a BigQuery

```bash
bq load --source_format=CSV --skip_leading_rows=1 --autodetect \
  PROJECT_ID:bronze.art_bronze data/raw/art.csv
```
