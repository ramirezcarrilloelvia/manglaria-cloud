# Diccionario de datos mínimo

| Campo | Tipo sugerido | Descripción |
|---|---|---|
| `dataset_key` | STRING | Dataset: `art`, `ctd_local`, `ctd_remote`. |
| `mode` | STRING | Modo de ejecución: `lite` o `full`. |
| `run_id` | STRING | Identificador único de corrida. |
| `segment_id` | STRING | Identificador del segmento temporal. |
| `timestamp` | TIMESTAMP | Tiempo normalizado. |
| `created_at` | TIMESTAMP | Fecha de escritura en nube. |

## Variables por dataset

| Dataset | Variables principales |
|---|---|
| `art` | `co2_flux`, `H`, `LE`, `ET`, `RN`, `air_temperature`, `RH`, `VPD`, `wind_speed`, `u_star`, `TKE` |
| `ctd_local` | `press`, `temp`, `spec_cond` |
| `ctd_remote` | `pressure`, `temperature`, `conductivity`, `salinity`, `level` |
