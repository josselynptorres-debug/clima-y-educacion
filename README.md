# Clima y educación

Libro Quarto sobre exposición a calor y desempeño educativo en Ecuador.

## Requisitos

- R 4.6.2, la versión registrada en `renv.lock`.
- Quarto CLI instalado en el sistema (el render del proyecto se verificó con
  Quarto 1.11.9). Quarto no se instala con `renv`; consulte
  <https://quarto.org/docs/get-started/>.

## Restaurar el entorno y renderizar

Desde la raíz del proyecto:

```r
install.packages("renv") # solo si renv todavía no está disponible
renv::restore()
```

Después de restaurar los paquetes:

```sh
quarto render
```

El sitio HTML se genera en `_book/`. `.Rprofile` activa el entorno del proyecto
y `.renvignore` excluye los archivos archivados y los productos del render de
la detección de dependencias.

## Pipeline reproducible de datos y resultados

Ejecute los pasos desde la raíz del proyecto y en este orden. Los scripts de
auditoría `bases/00_auditoria_inicial.R` y
`bases/01_auditoria_llaves_y_geografia.R` son diagnósticos opcionales; no
generan insumos del libro.

| Paso | Script y entradas | Productos |
| --- | --- | --- |
| 1. Descarga y georreferenciación | `bases/02_descarga_clima_nasa.R`; archivos INEVAL `SEST22`–`SEST25`, `bases/establecimientos_educativos.csv` y acceso a NASA POWER | Catálogo en `bases/catalogo_escuelas_geo.rds`/`.csv`, caché por nodo en `bases/cache_nasa/` y clima diario crudo en `bases/clima_nasa_diario_nodos.rds`/`.csv` |
| 2. Base analítica e indicadores climáticos | `bases/03_preparacion_base_maestra.R`; microdatos, diccionarios, catálogo y clima diario del paso 1 | Indicadores diarios agregados a ventanas (anomalías, días extremos y controles) en `bases/clima_ventanas_nodos.rds`; base de estudiantes en `bases/base_maestra_bachillerato.rds`/`.csv` |
| 3. Modelos econométricos | `scripts/04_modelos_econometricos.R`; base maestra del paso 2 | Modelos en `resultados/modelos_econometricos.rds`, tablas `tabla1`–`tabla5`, diagnóstico de variación y reporte econométrico |
| 4. Insumos del manuscrito | `scripts/05_resultados_manuscrito.R`; base maestra, clima diario y `tabla1_principal.csv` del paso 3 | `resultados/resumen_manuscrito.rds`, tablas descriptivas/de cobertura y figuras en `resultados/figuras/` |
| 5. Render del libro | `quarto render`; insumos de los pasos anteriores | Libro HTML en `_book/` |

**Los indicadores climáticos diarios derivados se construyen en el paso 2**,
no en el render de Quarto: `bases/03_preparacion_base_maestra.R` lee la serie
diaria NASA POWER, calcula referencias históricas por celda y agrega las
observaciones a las ventanas lectivas, de cierre y placebo. El paso 1 descarga
y conserva las mediciones meteorológicas diarias; el paso 3 estima los
modelos; el paso 4 produce los resúmenes, tablas y gráficos usados por el
manuscrito.

El capítulo `capitulos/resultados.qmd` presenta esos productos; no es un script
de análisis. El generador de tablas econométricas es
`scripts/04_modelos_econometricos.R` y el resumen/las figuras del manuscrito
los genera `scripts/05_resultados_manuscrito.R`. El borrador vacío
`capitulos/resultados.R` no forma parte del pipeline y se retiró.

Para reproducir todo el flujo (requiere los microdatos/diccionarios INEVAL,
el archivo de establecimientos y conexión a NASA POWER):

```sh
Rscript bases/02_descarga_clima_nasa.R
Rscript bases/03_preparacion_base_maestra.R
Rscript scripts/04_modelos_econometricos.R
Rscript scripts/05_resultados_manuscrito.R
quarto render
```

Si ya existe una caché climática vigente, el paso 1 reutiliza sus nodos y
descarga únicamente los faltantes. El render no vuelve a descargar datos ni a
estimar modelos: consume los objetos generados por el pipeline.
