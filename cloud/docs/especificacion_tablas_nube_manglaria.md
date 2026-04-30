# Especificación de tablas de entrada y salida para implementación en nube

## 1. Objetivo

Este documento define las tablas necesarias para implementar en la nube el flujo completo del pipeline ManglarIA, separando claramente tres capas operativas:

1. `bronze`: tablas crudas o de entrada operativa.
2. `s2_gapfilling`: tablas intermedias generadas por la etapa de regularización, segmentación e imputación.
3. `s3_analysis`: tablas analíticas finales generadas a partir de las series imputadas.

La especificación está pensada para BigQuery, aunque puede adaptarse a PostgreSQL, DuckDB, Snowflake u otro sistema analítico. El principio central es que la lógica científica del pipeline no debe leer ni escribir directamente en la nube. La lectura y escritura deben quedar en una capa de integración independiente.

## 2. Convención general de nombres

La convención recomendada para las tablas es:

```text
<dataset>_<producto>_<stage>
```

Donde:

- `<dataset>` identifica el conjunto de datos: `art`, `ctd_local`, `ctd_remote`.
- `<producto>` identifica el tipo de tabla: `gapfilled`, `psd`, `beta`, etc.
- `<stage>` identifica la etapa: `bronze`, `s2`, `s3`.

Ejemplos:

```text
art_gapfilled_s2
ctd_local_psd_s3
ctd_remote_regimes_s3
```

## 3. Capas de implementación

```text
bronze
  art_bronze
  ctd_local_bronze
  ctd_remote_bronze

s2_gapfilling
  <dataset>_regularized_s2
  <dataset>_segment_summary_s2
  <dataset>_gapfilled_s2
  <dataset>_gapfill_flags_s2
  <dataset>_gapfill_validation_s2
  <dataset>_gapfill_method_counts_s2
  <dataset>_gapfill_summary_s2

s3_analysis
  <dataset>_psd_s3
  <dataset>_beta_s3
  <dataset>_alpha_s3
  <dataset>_fi_s3
  <dataset>_graph_s3
  <dataset>_regimes_s3
```

## 4. Metadatos comunes

Todas las tablas S2 y S3 deben incluir metadatos mínimos para trazabilidad.

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `dataset_key` | STRING | Identificador del dataset: `art`, `ctd_local`, `ctd_remote`. |
| `mode` | STRING | Modo de corrida: `lite` o `full`. |
| `run_id` | STRING | Identificador único de corrida. Puede construirse con fecha, hora y versión del pipeline. |

Las tablas S2 y S3 que derivan de segmentos deben incluir además:

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `segment_id` | INT64 | Identificador del segmento temporal analizado. |

## 5. Tablas de entrada, capa bronze

### 5.1 `art_bronze`

Corresponde al dataset de Eddy Covariance o flujo. Es la entrada operativa para `art_gapfilled_s2`.

| Característica | Valor |
|---|---|
| Dataset | `art` |
| Frecuencia esperada | 30 minutos |
| Columna temporal de entrada histórica | `TIMESTAMP` |
| Columna temporal recomendada para pipeline | `timestamp` |
| Uso | Entrada para gap filling de flujos y variables meteorológicas |

Campos mínimos:

| Campo | Tipo BigQuery | Requerido | Descripción |
|---|---:|---:|---|
| `timestamp` | TIMESTAMP | Sí | Tiempo normalizado para el pipeline. |
| `TIMESTAMP` | TIMESTAMP | Opcional | Tiempo original, si se desea conservar. |
| `H` | FLOAT64 | Sí | Flujo de calor sensible. |
| `LE` | FLOAT64 | Sí | Flujo de calor latente. |
| `CO2_Flux` | FLOAT64 | Sí | Flujo de CO2 en nomenclatura original. |
| `co2_flux` | FLOAT64 | Recomendado | Flujo de CO2 en nomenclatura normalizada. |
| `TA` | FLOAT64 | Sí | Temperatura del aire en nomenclatura original. |
| `air_temperature` | FLOAT64 | Recomendado | Temperatura del aire en nomenclatura normalizada. |
| `RH` | FLOAT64 | Sí | Humedad relativa. |
| `VPD` | FLOAT64 | Sí | Déficit de presión de vapor. |
| `Wind_Speed` | FLOAT64 | Opcional | Velocidad del viento en nomenclatura original. |
| `wind_speed` | FLOAT64 | Recomendado | Velocidad del viento en nomenclatura normalizada. |
| `RN` | FLOAT64 | Opcional | Radiación neta. |
| `ET` | FLOAT64 | Opcional | Evapotranspiración. |
| `PPFD` | FLOAT64 | Opcional | Densidad de flujo de fotones fotosintéticos. |
| `RAIN` | FLOAT64 | Opcional | Precipitación. |
| `WL` | FLOAT64 | Opcional | Nivel de agua. |
| `TW` | FLOAT64 | Opcional | Temperatura del agua. |
| `TS` | FLOAT64 | Opcional | Temperatura del suelo. |
| `u_star` | FLOAT64 | Opcional | Velocidad de fricción. |
| `TKE` | FLOAT64 | Opcional | Energía cinética turbulenta. |

Variables usadas por gap filling:

```text
co2_flux, H, LE, ET
```

Predictores principales:

```text
H, LE, ET, co2_flux, air_temperature, RH, VPD, wind_speed, u_star, daytime, DOY
```

### 5.2 `ctd_local_bronze`

Corresponde al dataset CTD local.

| Característica | Valor |
|---|---|
| Dataset | `ctd_local` |
| Frecuencia esperada | 15 minutos |
| Columna temporal | `timestamp` |
| Uso | Entrada para gap filling de presión, temperatura y conductividad específica |

Campos mínimos:

| Campo | Tipo BigQuery | Requerido | Descripción |
|---|---:|---:|---|
| `timestamp` | TIMESTAMP | Sí | Tiempo normalizado para el pipeline. |
| `press` | FLOAT64 | Sí | Presión. |
| `temp` | FLOAT64 | Sí | Temperatura. |
| `spec_cond` | FLOAT64 | Sí | Conductividad específica. |
| `primary_key` | STRING | Opcional | Llave original del registro. |
| `station_id` | STRING | Opcional | Identificador de estación. |
| `date_time` | STRING | Opcional | Fecha y hora original, si se conserva como texto. |
| `time_zone` | STRING | Opcional | Zona horaria original. |

Variables usadas por gap filling:

```text
press, temp, spec_cond
```

### 5.3 `ctd_remote_bronze`

Corresponde al dataset CTD remoto.

| Característica | Valor |
|---|---|
| Dataset | `ctd_remote` |
| Frecuencia esperada | 15 minutos |
| Columna temporal | `timestamp` |
| Uso | Entrada para gap filling de presión, temperatura, conductividad, salinidad y nivel |

Campos mínimos:

| Campo | Tipo BigQuery | Requerido | Descripción |
|---|---:|---:|---|
| `timestamp` | TIMESTAMP | Sí | Tiempo normalizado para el pipeline. |
| `pressure` | FLOAT64 | Sí | Presión. |
| `temperature` | FLOAT64 | Sí | Temperatura. |
| `conductivity` | FLOAT64 | Sí | Conductividad. |
| `salinity` | FLOAT64 | Sí | Salinidad. |
| `level` | FLOAT64 | Sí | Nivel. |
| `primary_key` | STRING | Opcional | Llave original del registro. |
| `station_id` | STRING | Opcional | Identificador de estación. |
| `station_name` | STRING | Opcional | Nombre de estación. |
| `dateAndTime` | STRING | Opcional | Fecha y hora original, si se conserva como texto. |

Variables usadas por gap filling:

```text
pressure, temperature, conductivity, salinity, level
```

## 6. Tablas S2, gap filling

Las tablas S2 se generan para cada dataset. Por tanto, cada una debe existir en tres versiones:

```text
art_<producto>_s2
ctd_local_<producto>_s2
ctd_remote_<producto>_s2
```

### 6.1 `<dataset>_regularized_s2`

Tabla con la serie temporal regularizada a la frecuencia esperada antes de la imputación final.

| Aspecto | Descripción |
|---|---|
| Granularidad | Una fila por timestamp regularizado. |
| Uso principal | Diagnóstico de malla temporal y comparación con la tabla imputada. |
| Entrada de | Control interno de S2. |
| Salida hacia | No es la tabla principal para S3, pero sirve para auditoría. |

Campos mínimos:

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `timestamp` | TIMESTAMP | Tiempo regularizado. En `art` puede conservarse también `TIMESTAMP` original. |
| variables numéricas del dataset | FLOAT64 | Variables medidas y alineadas a la frecuencia esperada. |
| `dataset_key` | STRING | Dataset de origen. |
| `mode` | STRING | Modo de corrida. |
| `run_id` | STRING | Identificador de corrida. |

### 6.2 `<dataset>_segment_summary_s2`

Tabla de resumen de segmentos temporales detectados.

| Aspecto | Descripción |
|---|---|
| Granularidad | Una fila por segmento. |
| Uso principal | Control de segmentos válidos, segmentos descartados y cortes estructurales. |
| Entrada de | Etapa S3 analysis. |
| Importancia | Alta. Es una de las tablas puente entre gap filling y analysis. |

Esquema:

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `segment_id` | INT64 | Identificador del segmento. |
| `start_idx` | INT64 | Índice inicial del segmento. |
| `end_idx` | INT64 | Índice final del segmento. |
| `n_points` | INT64 | Número de observaciones del segmento. |
| `start_time` | TIMESTAMP | Inicio temporal del segmento. |
| `end_time` | TIMESTAMP | Fin temporal del segmento. |
| `duration_hours` | FLOAT64 | Duración del segmento en horas. |
| `action_taken` | STRING | Acción aplicada al segmento. |
| `is_valid_for_analysis` | BOOL | Indica si el segmento puede entrar a S3. |
| `dataset_key` | STRING | Dataset de origen. |
| `mode` | STRING | Modo de corrida. |
| `run_id` | STRING | Identificador de corrida. |

### 6.3 `<dataset>_gapfilled_s2`

Tabla principal de salida de la etapa de gap filling.

| Aspecto | Descripción |
|---|---|
| Granularidad | Una fila por timestamp y segmento. |
| Uso principal | Entrada directa para análisis S3. |
| Importancia | Crítica. Es la tabla principal de transferencia entre S2 y S3. |

Esquema mínimo común:

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `timestamp` | TIMESTAMP | Tiempo regularizado e imputado. |
| `segment_id` | INT64 | Segmento temporal al que pertenece la observación. |
| variables imputadas | FLOAT64 | Variables del dataset ya regularizadas e imputadas. |
| `dataset_key` | STRING | Dataset de origen. |
| `mode` | STRING | Modo de corrida. |
| `run_id` | STRING | Identificador de corrida. |

Variables por dataset:

| Dataset | Variables esperadas en `gapfilled_s2` |
|---|---|
| `art` | `co2_flux`, `H`, `LE`, `ET`, `air_temperature`, `RH`, `VPD`, `wind_speed`, `u_star`, `RN`, `TKE` según disponibilidad. |
| `ctd_local` | `press`, `temp`, `spec_cond`. |
| `ctd_remote` | `pressure`, `temperature`, `conductivity`, `salinity`, `level`. |

### 6.4 `<dataset>_gapfill_flags_s2`

Tabla de trazabilidad de imputación.

| Aspecto | Descripción |
|---|---|
| Granularidad | Una fila por timestamp, segmento y variable. |
| Formato recomendado | Largo. |
| Uso principal | Auditoría de imputación, diagnóstico de calidad y visualizaciones de confiabilidad. |

Esquema:

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `timestamp` | TIMESTAMP | Tiempo de la observación. |
| `segment_id` | INT64 | Segmento temporal. |
| `variable` | STRING | Variable imputada o evaluada. |
| `flag` | STRING | Estado o método aplicado. |
| `dataset_key` | STRING | Dataset de origen. |
| `mode` | STRING | Modo de corrida. |
| `run_id` | STRING | Identificador de corrida. |

Valores recomendados para `flag`:

| Valor | Significado |
|---|---|
| `observed` | Valor observado originalmente. |
| `imputed_time_limited` | Valor imputado por interpolación limitada temporalmente. |
| `imputed_rf` | Valor imputado con Random Forest usando predictores disponibles. |
| `imputed_rf_time_only` | Valor imputado con Random Forest usando solo predictores temporales. |
| `left_as_nan_large_gap` | Valor no imputado por pertenecer a un hueco demasiado grande. |
| `left_as_nan_edge_gap` | Valor no imputado por estar en borde de serie o segmento. |
| `left_as_nan_missing_predictors` | Valor no imputado por falta de predictores suficientes. |

### 6.5 `<dataset>_gapfill_validation_s2`

Tabla de validación cuantitativa del proceso de imputación.

| Aspecto | Descripción |
|---|---|
| Granularidad | Una fila por segmento y variable. |
| Uso principal | Medir desempeño de imputación mediante errores y ajuste. |

Esquema:

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `segment_id` | INT64 | Segmento temporal evaluado. |
| `variable` | STRING | Variable evaluada. |
| `n_trials` | INT64 | Número de ensayos de validación. |
| `n_points_scored` | INT64 | Número de puntos evaluados. |
| `mae` | FLOAT64 | Error absoluto medio. |
| `rmse` | FLOAT64 | Raíz del error cuadrático medio. |
| `bias` | FLOAT64 | Sesgo medio. |
| `r2` | FLOAT64 | Coeficiente de determinación. |
| `dataset_key` | STRING | Dataset de origen. |
| `mode` | STRING | Modo de corrida. |
| `run_id` | STRING | Identificador de corrida. |

### 6.6 `<dataset>_gapfill_method_counts_s2`

Tabla de conteo de métodos usados durante la imputación.

| Aspecto | Descripción |
|---|---|
| Granularidad | Una fila por segmento y variable. |
| Uso principal | Monitorear cuánto se imputó, con qué método y qué quedó sin imputar. |

Esquema:

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `segment_id` | INT64 | Segmento temporal. |
| `variable` | STRING | Variable evaluada. |
| `n_rows` | INT64 | Número total de filas consideradas. |
| `missing_before` | INT64 | Valores faltantes antes de la imputación. |
| `missing_after` | INT64 | Valores faltantes después de la imputación. |
| `filled_total` | INT64 | Total de valores imputados. |
| `filled_time_limited` | INT64 | Valores imputados por interpolación temporal limitada. |
| `filled_rf` | INT64 | Valores imputados con Random Forest. |
| `filled_rf_time_only` | INT64 | Valores imputados con Random Forest temporal. |
| `left_as_nan_large_gap` | INT64 | Valores no imputados por hueco estructural. |
| `left_as_nan_edge_gap` | INT64 | Valores no imputados por borde. |
| `left_as_nan_missing_predictors` | INT64 | Valores no imputados por falta de predictores. |
| `dataset_key` | STRING | Dataset de origen. |
| `mode` | STRING | Modo de corrida. |
| `run_id` | STRING | Identificador de corrida. |

### 6.7 `<dataset>_gapfill_summary_s2`

Tabla consolidada de resumen de gap filling. Combina conteos de métodos y métricas de validación.

| Aspecto | Descripción |
|---|---|
| Granularidad | Una fila por segmento y variable. |
| Uso principal | Dashboard de calidad del gap filling y control operativo. |

Esquema:

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `segment_id` | INT64 | Segmento temporal. |
| `variable` | STRING | Variable evaluada. |
| `n_rows` | INT64 | Número total de filas consideradas. |
| `missing_before` | INT64 | Faltantes antes de imputar. |
| `missing_after` | INT64 | Faltantes después de imputar. |
| `filled_total` | INT64 | Total imputado. |
| `filled_time_limited` | INT64 | Total imputado por interpolación temporal limitada. |
| `filled_rf` | INT64 | Total imputado con Random Forest. |
| `filled_rf_time_only` | INT64 | Total imputado con Random Forest temporal. |
| `left_as_nan_large_gap` | INT64 | Total dejado como NA por hueco grande. |
| `left_as_nan_edge_gap` | INT64 | Total dejado como NA por borde. |
| `left_as_nan_missing_predictors` | INT64 | Total dejado como NA por falta de predictores. |
| `n_trials` | INT64 | Ensayos de validación. |
| `n_points_scored` | INT64 | Puntos evaluados. |
| `mae` | FLOAT64 | Error absoluto medio. |
| `rmse` | FLOAT64 | Raíz del error cuadrático medio. |
| `bias` | FLOAT64 | Sesgo medio. |
| `r2` | FLOAT64 | Coeficiente de determinación. |
| `dataset_key` | STRING | Dataset de origen. |
| `mode` | STRING | Modo de corrida. |
| `run_id` | STRING | Identificador de corrida. |

## 7. Tablas S3, analysis

Las tablas S3 se generan para cada dataset a partir de `<dataset>_gapfilled_s2` y `<dataset>_segment_summary_s2`.

### 7.1 `<dataset>_psd_s3`

Tabla de densidad espectral de potencia.

| Aspecto | Descripción |
|---|---|
| Granularidad | Una fila por segmento, variable y frecuencia. |
| Uso principal | Análisis espectral, estimación posterior de beta, visualización log-log. |

Esquema:

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `timestamp` | TIMESTAMP | Tiempo de referencia de la corrida o ventana, si aplica. |
| `segment_id` | INT64 | Segmento analizado. |
| `variable` | STRING | Variable analizada. |
| `frequency` | FLOAT64 | Frecuencia espectral. |
| `power` | FLOAT64 | Potencia espectral. |
| `n_points` | INT64 | Número de puntos usados. |
| `nperseg` | INT64 | Longitud de segmento usada por Welch. |
| `sampling_frequency` | FLOAT64 | Frecuencia de muestreo en Hz. |
| `dataset_key` | STRING | Dataset de origen. |
| `mode` | STRING | Modo de corrida. |
| `run_id` | STRING | Identificador de corrida. |

Frecuencias de muestreo configuradas:

| Dataset | Frecuencia temporal | `sampling_frequency` aproximada |
|---|---:|---:|
| `art` | 30 min | `0.0005555555555555556` Hz |
| `ctd_local` | 15 min | `0.0011111111111111111` Hz |
| `ctd_remote` | 15 min | `0.0011111111111111111` Hz |

### 7.2 `<dataset>_beta_s3`

Tabla de exponentes espectrales beta.

| Aspecto | Descripción |
|---|---|
| Granularidad | Una fila por segmento y variable. |
| Uso principal | Resumir la estructura espectral de cada variable. |

Esquema:

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `timestamp` | TIMESTAMP | Tiempo de referencia de la corrida o segmento, si aplica. |
| `segment_id` | INT64 | Segmento analizado. |
| `variable` | STRING | Variable analizada. |
| `beta` | FLOAT64 | Exponente espectral estimado. |
| `r2` | FLOAT64 | Ajuste del modelo log-log. |
| `n_points` | INT64 | Número de puntos usados. |
| `interpretation` | STRING | Interpretación categórica del valor beta. |
| `dataset_key` | STRING | Dataset de origen. |
| `mode` | STRING | Modo de corrida. |
| `run_id` | STRING | Identificador de corrida. |

### 7.3 `<dataset>_alpha_s3`

Tabla de exponentes alfa asociados a PCA o estructura multivariada.

| Aspecto | Descripción |
|---|---|
| Granularidad | Una fila por segmento y grupo de variables. |
| Uso principal | Medir organización colectiva, estructura de escala y concentración de varianza. |

Esquema:

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `timestamp` | TIMESTAMP | Tiempo de referencia de la corrida o segmento, si aplica. |
| `segment_id` | INT64 | Segmento analizado. |
| `group` | STRING | Grupo de variables usado en PCA. |
| `alpha` | FLOAT64 | Exponente de decaimiento de autovalores. |
| `r2` | FLOAT64 | Ajuste del modelo log-log. |
| `n_obs` | INT64 | Número de observaciones usadas. |
| `n_vars` | INT64 | Número de variables usadas. |
| `interpretation` | STRING | Interpretación categórica del valor alfa. |
| `dataset_key` | STRING | Dataset de origen. |
| `mode` | STRING | Modo de corrida. |
| `run_id` | STRING | Identificador de corrida. |

Grupos de variables por dataset:

| Dataset | Grupo | Variables |
|---|---|---|
| `art` | `Flux variables` | `co2_flux`, `H`, `LE`, `ET`, `RN` |
| `art` | `Meteorological variables` | `air_temperature`, `RH`, `VPD`, `wind_speed`, `u_star`, `TKE` |
| `art` | `All variables` | Todas las anteriores disponibles. |
| `ctd_local` | `CTD variables` | `press`, `temp`, `spec_cond` |
| `ctd_local` | `Core variables` | `press`, `temp` |
| `ctd_remote` | `Core variables` | `pressure`, `temperature`, `conductivity` |
| `ctd_remote` | `All remote CTD variables` | `pressure`, `temperature`, `conductivity`, `salinity`, `level` |

### 7.4 `<dataset>_fi_s3`

Tabla de Fisher Information e FI2.

| Aspecto | Descripción |
|---|---|
| Granularidad | Una fila por ventana temporal y segmento. |
| Uso principal | Evaluar cambios dinámicos, estabilidad informacional y metaestabilidad. |

Esquema:

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `timestamp` | TIMESTAMP | Tiempo de referencia de la ventana. |
| `segment_id` | INT64 | Segmento analizado. |
| `FI` | FLOAT64 | Fisher Information estimada en la ventana. |
| `FI2` | FLOAT64 | Fisher Information aplicada sobre la trayectoria de FI, si está disponible. |
| `n_states` | INT64 | Número de estados discretizados. |
| `entropy` | FLOAT64 | Entropía asociada a la distribución de estados. |
| `n_samples_window` | INT64 | Número de muestras dentro de la ventana. |
| `coverage_pct` | FLOAT64 | Cobertura efectiva de datos en la ventana. |
| `dataset_key` | STRING | Dataset de origen. |
| `mode` | STRING | Modo de corrida. |
| `run_id` | STRING | Identificador de corrida. |

Parámetros configurados:

| Modo | Ventana | Paso | Cobertura mínima | Bins multivariados |
|---|---:|---:|---:|---:|
| `lite` | 72 h | 12 h | 0.80 | 5 |
| `full` | 72 h | 6 h | 0.85 | 6 |

### 7.5 `<dataset>_graph_s3`

Tabla de métricas de red funcional o conectividad dinámica.

| Aspecto | Descripción |
|---|---|
| Granularidad | Una fila por ventana temporal y segmento. |
| Uso principal | Evaluar conectividad funcional entre variables. |

Esquema:

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `timestamp` | TIMESTAMP | Tiempo de referencia de la ventana. |
| `segment_id` | INT64 | Segmento analizado. |
| `mean_connectivity` | FLOAT64 | Conectividad media. |
| `total_strength` | FLOAT64 | Fuerza total de conexiones. |
| `link_density` | FLOAT64 | Densidad de enlaces. |
| `n_strong_links` | INT64 | Número de enlaces por encima del umbral. |
| `dataset_key` | STRING | Dataset de origen. |
| `mode` | STRING | Modo de corrida. |
| `run_id` | STRING | Identificador de corrida. |

Parámetro operativo:

```text
corr_threshold = 0.3
```

### 7.6 `<dataset>_regimes_s3`

Tabla de clasificación de regímenes dinámicos.

| Aspecto | Descripción |
|---|---|
| Granularidad | Una fila por ventana temporal y segmento. |
| Uso principal | Clasificación sintética de estados dinámicos del sistema. |

Esquema:

| Campo | Tipo BigQuery | Descripción |
|---|---|---|
| `timestamp` | TIMESTAMP | Tiempo de referencia de la ventana. |
| `segment_id` | INT64 | Segmento analizado. |
| `FI` | FLOAT64 | Fisher Information usada como feature. |
| `mean_connectivity` | FLOAT64 | Conectividad media usada como feature. |
| `link_density` | FLOAT64 | Densidad de enlaces usada como feature. |
| `regime` | INT64 | Etiqueta de régimen. |
| `dataset_key` | STRING | Dataset de origen. |
| `mode` | STRING | Modo de corrida. |
| `run_id` | STRING | Identificador de corrida. |

Configuración recomendada:

```text
k = 3
features = FI, mean_connectivity, link_density
```

## 8. Flujo operativo entre tablas

```text
1. Leer tabla bronze
   art_bronze / ctd_local_bronze / ctd_remote_bronze

2. Ejecutar S2 gap filling
   bronze -> regularized_s2
          -> segment_summary_s2
          -> gapfilled_s2
          -> gapfill_flags_s2
          -> gapfill_validation_s2
          -> gapfill_method_counts_s2
          -> gapfill_summary_s2

3. Ejecutar S3 analysis
   gapfilled_s2 + segment_summary_s2 -> psd_s3
                                      -> beta_s3
                                      -> alpha_s3
                                      -> fi_s3
                                      -> graph_s3
                                      -> regimes_s3
```

## 9. Tablas puente críticas

Para implementar correctamente el pipeline en nube, las dos tablas puente más importantes son:

```text
<dataset>_gapfilled_s2
<dataset>_segment_summary_s2
```

La primera contiene la serie temporal corregida e imputada. La segunda indica qué segmentos son válidos para análisis. La etapa S3 no debería correr sobre datos que no estén asociados a segmentos válidos.

## 10. Recomendaciones de particionado y clustering en BigQuery

### 10.1 Particionado recomendado

| Tipo de tabla | Particionado recomendado |
|---|---|
| `bronze` | Por `DATE(timestamp)`. |
| `regularized_s2` | Por `DATE(timestamp)`. |
| `gapfilled_s2` | Por `DATE(timestamp)`. |
| `gapfill_flags_s2` | Por `DATE(timestamp)`. |
| `psd_s3` | No obligatorio. Si incluye `timestamp`, particionar por `DATE(timestamp)`. |
| `fi_s3` | Por `DATE(timestamp)`. |
| `graph_s3` | Por `DATE(timestamp)`. |
| `regimes_s3` | Por `DATE(timestamp)`. |
| Tablas resumen por segmento | No requieren particionado, salvo que crezcan mucho. |

### 10.2 Clustering recomendado

| Tabla | Clustering recomendado |
|---|---|
| `gapfilled_s2` | `dataset_key`, `run_id`, `segment_id`. |
| `gapfill_flags_s2` | `dataset_key`, `run_id`, `segment_id`, `variable`. |
| `gapfill_validation_s2` | `dataset_key`, `run_id`, `segment_id`, `variable`. |
| `gapfill_summary_s2` | `dataset_key`, `run_id`, `segment_id`, `variable`. |
| `psd_s3` | `dataset_key`, `run_id`, `segment_id`, `variable`. |
| `beta_s3` | `dataset_key`, `run_id`, `segment_id`, `variable`. |
| `alpha_s3` | `dataset_key`, `run_id`, `segment_id`, `group`. |
| `fi_s3` | `dataset_key`, `run_id`, `segment_id`. |
| `graph_s3` | `dataset_key`, `run_id`, `segment_id`. |
| `regimes_s3` | `dataset_key`, `run_id`, `segment_id`, `regime`. |

## 11. Reglas mínimas de calidad antes de escribir a nube

Antes de escribir cualquier tabla a BigQuery, la capa de integración debe validar:

1. Que exista la columna temporal esperada.
2. Que la columna temporal sea interpretable como `TIMESTAMP`.
3. Que las variables requeridas del dataset estén presentes.
4. Que las variables numéricas puedan convertirse a `FLOAT64`.
5. Que cada tabla S2 o S3 incluya `dataset_key`, `mode` y `run_id`.
6. Que las tablas S2 y S3 segmentadas incluyan `segment_id`.
7. Que `gapfilled_s2` solo alimente S3 junto con `segment_summary_s2`.
8. Que S3 use únicamente segmentos con `is_valid_for_analysis = TRUE`.

## 12. Modos de corrida

Se recomiendan dos modos operativos.

| Modo | Uso | Características |
|---|---|---|
| `lite` | Pruebas, debugging, validación rápida. | Menos árboles en Random Forest, menos ensayos de validación, `nperseg` menor, paso de FI más amplio. |
| `full` | Corrida formal para producción o reporte. | Más árboles, más ensayos de validación, mayor resolución en análisis y validación más estricta. |

## 13. Parámetros clave por dataset

| Dataset | Frecuencia | Variables objetivo de gap filling | Hueco estructural | Puntos mínimos por segmento |
|---|---:|---|---:|---:|
| `art` | 30 min | `co2_flux`, `H`, `LE`, `ET` | 1700 pasos | 12 |
| `ctd_local` | 15 min | `press`, `temp`, `spec_cond` | 288 pasos | 24 |
| `ctd_remote` | 15 min | `pressure`, `temperature`, `conductivity`, `salinity`, `level` | 288 pasos | 24 |

Parámetros comunes de gap filling:

| Parámetro | Valor |
|---|---:|
| `max_interp_gap_steps` | 4 |
| `max_rf_gap_steps` | 16 |
| `random_state` | 42 |

Random Forest por modo:

| Modo | `n_estimators` | `max_depth` | `min_samples_leaf` | `n_validation_trials` |
|---|---:|---:|---:|---:|
| `lite` | 12 | 8 | 8 | 4 |
| `full` | 200 | `null` | 3 | 20 |

## 14. Ejemplo de DDL genérico para BigQuery

### 14.1 Ejemplo `ctd_local_gapfilled_s2`

```sql
CREATE TABLE IF NOT EXISTS `PROJECT.DATASET.ctd_local_gapfilled_s2` (
  timestamp TIMESTAMP,
  segment_id INT64,
  press FLOAT64,
  temp FLOAT64,
  spec_cond FLOAT64,
  dataset_key STRING,
  mode STRING,
  run_id STRING
)
PARTITION BY DATE(timestamp)
CLUSTER BY dataset_key, run_id, segment_id;
```

### 14.2 Ejemplo `ctd_remote_beta_s3`

```sql
CREATE TABLE IF NOT EXISTS `PROJECT.DATASET.ctd_remote_beta_s3` (
  timestamp TIMESTAMP,
  segment_id INT64,
  variable STRING,
  beta FLOAT64,
  r2 FLOAT64,
  n_points INT64,
  interpretation STRING,
  dataset_key STRING,
  mode STRING,
  run_id STRING
)
PARTITION BY DATE(timestamp)
CLUSTER BY dataset_key, run_id, segment_id, variable;
```

### 14.3 Ejemplo `art_regimes_s3`

```sql
CREATE TABLE IF NOT EXISTS `PROJECT.DATASET.art_regimes_s3` (
  timestamp TIMESTAMP,
  segment_id INT64,
  FI FLOAT64,
  mean_connectivity FLOAT64,
  link_density FLOAT64,
  regime INT64,
  dataset_key STRING,
  mode STRING,
  run_id STRING
)
PARTITION BY DATE(timestamp)
CLUSTER BY dataset_key, run_id, segment_id, regime;
```

## 15. Checklist de implementación

| Paso | Acción | Resultado esperado |
|---:|---|---|
| 1 | Crear datasets o esquemas lógicos en la nube: `bronze`, `s2_gapfilling`, `s3_analysis`. | Separación clara de capas. |
| 2 | Crear tablas bronze para `art`, `ctd_local`, `ctd_remote`. | Entrada cruda disponible. |
| 3 | Validar nombres de columnas y tipos. | Entradas listas para S2. |
| 4 | Ejecutar gap filling por dataset y modo. | Tablas S2 generadas. |
| 5 | Revisar `segment_summary_s2`. | Segmentos válidos identificados. |
| 6 | Revisar `gapfill_summary_s2`. | Calidad de imputación documentada. |
| 7 | Ejecutar analysis usando `gapfilled_s2` y `segment_summary_s2`. | Tablas S3 generadas. |
| 8 | Revisar `beta_s3`, `alpha_s3`, `fi_s3`, `graph_s3`, `regimes_s3`. | Resultados analíticos disponibles. |
| 9 | Conectar Looker Studio, dashboards o notebooks de consulta a S3. | Visualización y análisis operativo. |
| 10 | Conservar `run_id` en todas las tablas. | Trazabilidad completa entre corridas. |

## 16. Resumen ejecutivo de tablas

| Capa | Tabla | Prioridad | Función |
|---|---|---:|---|
| `bronze` | `<dataset>_bronze` | Alta | Entrada cruda o normalizada para el pipeline. |
| `s2` | `<dataset>_regularized_s2` | Media | Serie regularizada antes de imputación final. |
| `s2` | `<dataset>_segment_summary_s2` | Crítica | Segmentación y validez analítica. |
| `s2` | `<dataset>_gapfilled_s2` | Crítica | Serie imputada, entrada principal a S3. |
| `s2` | `<dataset>_gapfill_flags_s2` | Alta | Auditoría de imputación por punto y variable. |
| `s2` | `<dataset>_gapfill_validation_s2` | Alta | Desempeño cuantitativo de imputación. |
| `s2` | `<dataset>_gapfill_method_counts_s2` | Alta | Conteo de métodos usados y valores no imputados. |
| `s2` | `<dataset>_gapfill_summary_s2` | Alta | Resumen operativo de calidad. |
| `s3` | `<dataset>_psd_s3` | Alta | Espectros de potencia. |
| `s3` | `<dataset>_beta_s3` | Alta | Exponentes espectrales beta. |
| `s3` | `<dataset>_alpha_s3` | Alta | Exponentes PCA alfa. |
| `s3` | `<dataset>_fi_s3` | Alta | Fisher Information e FI2. |
| `s3` | `<dataset>_graph_s3` | Alta | Métricas de conectividad funcional. |
| `s3` | `<dataset>_regimes_s3` | Alta | Clasificación de regímenes dinámicos. |
