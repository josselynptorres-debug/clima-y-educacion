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

## Fuente, acceso y protección de microdatos INEVAL

La fuente institucional consultada es la [Base de datos de resultados Ser
Estudiante de INEVAL](https://evaluaciones.evaluacion.gob.ec/BI/ser-estudiante-2/),
consultada el 1 de diciembre de 2026. El portal ofrece bases por periodo,
incluidas descargas rotuladas como microdatos, además de sintaxis, metadatos y
diccionarios. Los archivos de microdatos de entrada usados por el pipeline son:

- `SEST22_Micro_24795_20240220_CSV.csv`
- `SEST23_Micro_39339_20231214_CSV.csv`
- `SEST24_Micro_50545_20241216_CSV.csv`
- `SEST25_micro_50578_20251215_CSV.csv`

Sus diccionarios locales son `SEST22_diccionariomicro_20221215_DIC.xlsx`,
`SEST23_diccionariomicro_150_20231214_DIC.xlsx`,
`SEST24_diccionariomicro_228_20241216_DIC.xlsx` y
`SEST25_diccionariomicro_20260410_DIC.xlsx`. La página oficial consultada no
presenta una licencia explícita de redistribución, y el repositorio no contiene
una autorización específica para volver a publicar los microdatos. La
disponibilidad de una descarga oficial no se interpreta como permiso para
subirla a GitHub; antes de compartir los archivos se deben confirmar y
documentar las condiciones aplicables con INEVAL.

Los cuatro diccionarios describen `codigo` como “Código de identificación del
sustentante (Código único, salvaguarda la identidad del sustentante)”. Es un
código único que evita incluir el nombre, pero no se trata como dato anónimo:
al ser enlazable, se considera identificador seudónimo. Los modelos no lo
necesitan y `bases/03_preparacion_base_maestra.R` lo excluye de la base
derivada. El archivo derivado sigue siendo de nivel estudiante y puede contener
combinaciones de puntajes, escuela, geografía y controles que permitan
identificación indirecta; no se debe publicar fila por fila.

Como medidas de minimización y protección alineadas con la Ley Orgánica de
Protección de Datos Personales (LOPDP), los CSV de microdatos y la base
individual `.rds` se conservan localmente y están excluidos de Git mediante
`.gitignore`; los productos destinados a difusión deben ser agregados y
revisados para evitar celdas que permitan reconocer estudiantes. La ley fue
publicada en el Registro Oficial 459 el 26 de mayo de 2021 ([texto oficial en
gob.ec](https://www.gob.ec/regulaciones/ley-organica-proteccion-datos-personales)).
Esta nota documenta salvaguardas del proyecto, no sustituye la verificación de
la base legal, las condiciones de acceso ni una revisión jurídica.

### Trazabilidad de la muestra analítica

`bases/03_preparacion_base_maestra.R` toma únicamente `grado == "3"` de los
cuatro ciclos: 6.181 (2021-2022), 9.817 (2022-2023), 12.112 (2023-2024) y
12.149 (2024-2025), para 40.259 registros iniciales. Convierte los códigos
especiales de puntaje a faltantes y conserva solo los registros con
`estado_eval == "2"` (Evaluado) y un `inev` finito. Se excluyen 1.009 registros
no evaluados o sin etiqueta de evaluación y 2.222 evaluados con `inev` faltante
o no válido: `40.259 - 1.009 - 2.222 = 37.028`.

La cifra preliminar de 10.818 del [Issue #2](https://github.com/josselynptorres-debug/clima-y-educacion/issues/2)
corresponde a una selección anterior de un solo ciclo (2024-2025), no al mismo
universo de cuatro ciclos. La versión anterior exigía además régimen conocido
y puntajes `inev` e `imat` válidos y no mayores que 1.000; esas reglas producen
10.818 filas en el archivo de ese ciclo. La muestra vigente usa cuatro ciclos,
exige evaluación y `inev` válido, pero no requiere puntaje válido de Matemáticas
para conservar una observación. Por tanto, ambas cifras usan periodos y reglas
de inclusión diferentes.
