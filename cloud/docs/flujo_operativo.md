# Flujo operativo

1. Cargar datos crudos en `bronze`.
2. Ejecutar gap filling desde `bronze`.
3. Escribir salidas en `s2_gapfilling`.
4. Validar imputación con métricas y flags.
5. Ejecutar análisis desde `<dataset>_gapfilled_s2`.
6. Escribir resultados en `s3_analysis`.
7. Conectar salidas a dashboards o APIs.
