# ManglarIA Cloud Transfer

Repositorio base para implementar en nube el flujo de datos de ManglarIA: datos crudos, gap filling, análisis de series temporales y publicación de resultados analíticos.

## Flujo general

```text
bronze -> gapfilling -> s2_gapfilling -> analysis -> s3_analysis -> dashboard/API
```

## Datasets cubiertos

- `art`: Eddy Covariance / flujo.
- `ctd_local`: sensores CTD locales.
- `ctd_remote`: sensores CTD remotos.

## Estructura

```text
cloud/docs/                 Documentación técnica
cloud/bigquery/schemas/     Esquemas JSON sugeridos para BigQuery
cloud/bigquery/ddl/         Scripts SQL para crear datasets/tablas
cloud/bigquery/load_examples Ejemplos de carga
cloud/config/               Configuraciones YAML
src/gapfill/                Scripts de imputación
src/analysis/               Scripts de análisis
src/integration/            Utilidades de integración cloud
examples/                   Ejemplos de ejecución local
```

## Documentos principales

- `cloud/docs/especificacion_tablas_nube_manglaria.md`
- `cloud/docs/arquitectura_cloud.md`
- `cloud/docs/diccionario_datos.md`
- `cloud/docs/flujo_operativo.md`

## Uso recomendado

Este repositorio puede usarse como implementación cloud independiente o copiarse dentro del repositorio principal `manglaria`.
