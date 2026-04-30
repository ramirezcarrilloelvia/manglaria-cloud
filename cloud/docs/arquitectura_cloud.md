# Arquitectura cloud para ManglarIA

La arquitectura se organiza en tres capas: `bronze`, `s2_gapfilling` y `s3_analysis`.

## Bronze

Datos crudos o mínimamente normalizados. Tablas: `art_bronze`, `ctd_local_bronze`, `ctd_remote_bronze`.

## S2 Gapfilling

Datos regularizados, segmentados e imputados, junto con metadatos de trazabilidad.

Tablas por dataset: `<dataset>_regularized_s2`, `<dataset>_segment_summary_s2`, `<dataset>_gapfilled_s2`, `<dataset>_gapfill_flags_s2`, `<dataset>_gapfill_validation_s2`, `<dataset>_gapfill_method_counts_s2`, `<dataset>_gapfill_summary_s2`.

## S3 Analysis

Resultados analíticos: `<dataset>_psd_s3`, `<dataset>_beta_s3`, `<dataset>_alpha_s3`, `<dataset>_fi_s3`, `<dataset>_graph_s3`, `<dataset>_regimes_s3`.

## Campos transversales

`dataset_key`, `mode`, `run_id`, `segment_id`, `timestamp`, `created_at`.

## Particionado recomendado

Series temporales por `timestamp`; resúmenes por `created_at`; clustering por `dataset_key`, `mode`, `run_id`, `segment_id`.
