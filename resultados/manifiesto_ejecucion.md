# Manifiesto de ejecucion

## Checkout y entorno

- HEAD: 36de10c9da257fd292e5592ba9307ae568814bc0
- R: Rscript (R) version 4.6.2 (2026-10-29)
- Estado de `renv::status()`: **No issues found -- the project is in a consistent state.** Capturado el 2026-12-06 con R 4.6.2.
- Los reportes `bases/reporte_base_maestra.txt` y `bases/reporte_descarga_clima.txt` se sanitizaron sustituyendo rutas personales absolutas por rutas relativas. La edicion no altera las fechas de ejecucion reportadas por 03.
- `quarto render` completo: codigo 0; genero 8 paginas. El cache Sass de Quarto se dirigio a un directorio temporal `quarto-cache-clima-y-educacion` por falta de escritura en el cache predeterminado de usuario. Los avisos de locale de R no impidieron el render.

## Cronologia observada (UTC-05:00)

| Paso | Inicio | Fin | Codigo de salida | Evidencia / archivos generados |
|---|---|---|---:|---|
| 03, registro historico de 6 dic | 2026-12-06 13:58:09 (hora anotada en reporte) | No consta | No persistido | `bases/base_maestra_bachillerato.rds`, `.csv`, `bases/reporte_base_maestra.txt`; N=37.028. La fecha del archivo del script es 4 dic y difiere de la ejecucion registrada. |
| 04, registro de auditoria del 6 dic | No consta | 15:09 (mtime de salidas) | No persistido | Tablas de sensibilidad y robustez regeneradas segun auditoria previa; no reejecutado en esta secuencia. |
| 05, registro de auditoria del 6 dic | No consta | 15:18:58 (mtime de salidas) | No persistido | `resultados/modelos_principales_manuscrito.csv`, `resultados/resumen_manuscrito.rds`, `resultados/reporte_resultados_manuscrito.txt`; registro de ejecucion anterior. |
| Prueba `tests/test_ventanas_temporales.R` | 2026-12-06 18:29:28.6859243 | 2026-12-06 18:29:36.9272170 | 0 | `Pruebas de ventanas temporales: OK`. |
| 06 `scripts/06_sensibilidad_geografica.R` | 2026-12-06 18:46:04.1077224 | 2026-12-06 18:46:20.0256057 | 0 | `resultados/sensibilidad_geografica_issue2.rds`; `resultados/tablas/sensibilidad_geografica_issue2.csv`; `resultados/tablas/sensibilidad_geografica_issue2_diagnostico.csv`. N=37.028. |
| 07 `scripts/07_diagnosticos_territoriales.R` | 2026-12-06 18:46:27.6030418 | 2026-12-06 18:46:40.5602096 | 0 | `resultados/tablas/matriz_correlaciones_pearson.csv`, `matriz_correlaciones_spearman.csv`, `correlaciones_bivariadas.csv`, `estadisticos_unidades_provinciales.csv`, `estadisticos_cantonales.csv`, `resumen_cantonales.csv`, `pruebas_territoriales.csv`, `pruebas_diferencias_medias.csv`, `breusch_pagan_m4.csv`, `modelos_fe_cantonal.csv`. Etiquetas: 24 provincias + codigo 90. |
| 08 `scripts/08_modelo_multinivel.R` | 2026-12-06 18:46:44.5741223 | 2026-12-06 18:47:23.6068749 | 0 | `resultados/tablas/modelo_multinivel_icc.csv`, `modelo_multinivel_coeficientes.csv` (incluye is_singular y avisos), `modelo_multinivel_pendientes_unidades_provinciales.csv`, `modelo_multinivel_lrt.csv`; incluye sensibilidad `ML1_cell_id`; N=37.028. |
| Render final `quarto render` | 2026-12-06 18:47:30.6557999 | 2026-12-06 18:48:12.7949105 (mtime de `_book/index.html`) | 0 | Ocho HTML listados abajo en `_book/`; directorio ignorado por Git. |

Los codigos de salida de 03, 04 y 05 no estan preservados en los registros disponibles; no se infieren a partir de que existan salidas. Las horas 15:09 y 15:18:58 son marcas de escritura registradas, no horas de inicio de proceso.

## Paginas HTML generadas

- `_book/index.html`
- `_book/references.html`
- `_book/capitulos/datos.html`
- `_book/capitulos/discusion_conclusiones.html`
- `_book/capitulos/introduccion.html`
- `_book/capitulos/metodologia_y_datos.html`
- `_book/capitulos/resultados.html`
- `_book/capitulos/revision_literatura.html`

