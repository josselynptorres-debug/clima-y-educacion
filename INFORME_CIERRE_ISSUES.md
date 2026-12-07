## Actualizacion mas reciente: 6 de diciembre de 2026 (UTC-05:00)

Esta seccion prevalece sobre cronologias anteriores del informe. La fecha del archivo del script 03 (4 dic) difiere de la ejecucion del 6 dic anotada en `bases/reporte_base_maestra.txt` (13:58:09). La sanitizacion de rutas personales de los reportes no modifica esa fecha. No se atribuyen codigos de salida a 03, 04 ni 05 porque sus logs no se preservaron.

| Paso | Hora observada (UTC-05:00) | Codigo |
|---|---|---:|
| 06 | 18:46:04.1077224-18:46:20.0256057 | 0 |
| 07 | 18:46:27.6030418-18:46:40.5602096 | 0 |
| 08, version con estado de singularidad/avisos | 18:46:44.5741223-18:47:23.6068749 | 0 |
| `tests/test_ventanas_temporales.R` | 18:29:28.6859243-18:29:36.9272170 | 0 |
| `quarto render` final | inicio 18:47:30.6557999; `_book/index.html` escrito 18:48:12.7949105 | 0 |

07 se ejecuto con etiquetas 24 provincias + codigo 90 y columna `unidad_provincial`. El chequeo `(1 | cell_id) + (1 | dpa_prov/dpa_cant)` convergio en las dos exposiciones sin singularidad ni advertencias; los coeficientes, estados y avisos se guardan en `modelo_multinivel_coeficientes.csv`. El render final produjo las ocho paginas HTML enumeradas en `resultados/manifiesto_ejecucion.md`.

# Informe de cierre de Issues

## Estado final de la corrida — 6 de diciembre de 2026 (UTC−05:00)

Esta sección reemplaza los estados operativos de las revisiones anteriores. En
el commit padre `7770beae9a62e9b4344530e9a1c29be0135a23e0` se ejecutaron, en
orden, 03, 04, 05, 06, 07, 08 y `tests/test_ventanas_temporales.R`; cada proceso
terminó con código 0. Después se ejecutó `quarto render`, también con código 0,
y se comprobaron las ocho páginas. Las horas, hashes, versiones y archivos
quedan en [`resultados/manifiesto_ejecucion.md`](resultados/manifiesto_ejecucion.md).

| Issue | Estado local al terminar esta corrida | Evidencia |
|---|---|---|
| #1 — Metodología e identificación | **Corrida reproducida** | 03 reconstruyó N = 37.028; 04 generó modelos e inferencia con bootstrap; 05 sincronizó resultados del manuscrito; la prueba temporal terminó con `OK`. Véase el manifiesto para códigos y archivos. |
| #3 — Reproducibilidad y manuscrito | **Corrida reproducida** | 03–08 y prueba terminaron con código 0; `renv::status()` indicó estado consistente; el render generó ocho páginas. Las fuentes y límites de verificación bibliográfica se detallan en `references_auditoria.md`. |

El estado local documentado no modifica los Issues en GitHub ni implica que se
haya publicado o confirmado su cierre remoto. Las secciones históricas debajo
conservan los hallazgos de revisiones previas; cualquier afirmación allí sobre
falta de insumos, herramientas o ejecución ya no describe esta corrida.

## Actualización de estado al 6 de diciembre de 2026, 15:25 (UTC−05:00)

Esta actualización registra el estado observado en el checkout actual y
prevalece sobre el dictamen histórico del 4 de diciembre que sigue abajo.
Este informe no cambia los Issues en GitHub.

| Issue | Estado actualizado | Evidencia y alcance |
|---|---|---|
| Issue #1 — Metodología e identificación | **PARCIAL** | La prueba temporal volvió a pasar; 03 generó N = 37.028 con exposición completa y, sobre esa base, 04 y 05 se ejecutaron en orden el 6 de diciembre. Se documentan las fechas aproximadas 2021–2022. |
| Issue #2 — Datos INEVAL y NASA POWER | **PARCIAL** | Se volvió a ejecutar 06 sobre la base actualizada de N = 37.028; las tablas geográficas se escribieron a las 15:21:23. La base conserva 24 provincias y código 90, incluye robustez R9 sin ese código, y las salidas 07 (14:11) y 08 (14:38) también son posteriores a la base (13:59). |
| Issue #3 — Reproducibilidad y manuscrito | **PARCIAL** | La sincronización 03→04→05 quedó comprobada por fechas: 04 se ejecutó el 6 de diciembre y 05 después; tablas, resumen y reporte son posteriores a la base de 37.028 observaciones. `renv::status()` quedó consistente, la autora verificó manualmente las seis referencias y el render produjo ocho páginas. |

La secuencia adicional 06→08 queda sincronizada con la base: 06 terminó a las
15:21:23; 07 había producido diagnósticos a las 14:11 y 08 había producido
ICC, coeficientes, LRT y desviaciones provinciales a las 14:38, todos después
de la base maestra generada a las 13:59. El modelo multinivel 08 se ejecutó con
`lme4` y `lmerTest`; sus CSV incluyen
descomposición ICC, efectos within/between de ML1 y ML2, LRT y desviaciones
provinciales. Ningún ajuste fue singular ni produjo avisos de convergencia. El
render final muestra esas tablas y las nuevas referencias metodológicas.

La ejecución de 04 terminó correctamente sobre N = 37.028; 05 terminó
correctamente después y regeneró modelos principales, resumen, reporte y
figuras. Las salidas clave de 04 (`modelos_sensibilidad_sin_zona_no_delimitada`,
`modelos_sensibilidad_umbrales` y `tabla5_robustez`) tienen mtime 15:09 del 6
de diciembre; las salidas principales de 05 (`modelos_principales_manuscrito`,
`resumen_manuscrito.rds` y `reporte_resultados_manuscrito.txt`) tienen mtime
15:18. La prueba temporal terminó con `OK`. No se halló un log persistente que
respaldara la afirmación anterior de que 04 había quedado interrumpido; esa
afirmación queda reemplazada por la evidencia de esta ejecución. La sincronía
03→04→05 ya no es un pendiente de este checkout, aunque el estado global de los
Issues conserva otros criterios parciales descritos abajo.

**Fecha de revisión del antecedente:** 4 de diciembre de 2026
**Alcance:** cambios y evidencia del checkout raíz hasta la Fase 5. Este
informe no modifica el estado de Issues en GitHub.

## Dictamen ejecutivo

| Issue | Estado | Motivo |
|---|---|---|
| Issue #1 — Metodología e identificación | **PARCIAL** | Se corrigió la lógica temporal y se añadieron pruebas y diagnósticos, pero no se ejecutaron con R ni se regeneraron las estimaciones. |
| Issue #2 — Datos INEVAL y NASA POWER | **BLOQUEADO** | Se auditó la serie climática disponible y se añadieron controles; faltan los microdatos autorizados para reconstruir y validar la muestra. |
| Issue #3 — Reproducibilidad y manuscrito | **BLOQUEADO** | Se corrigieron documentación, sincronización y metadatos; faltan R, Quarto, insumos de datos y un render completo. |

**Recomendación:** no cerrar ninguno de los Issues todavía. No están cumplidos
todos sus criterios de cierre. Los estados de este informe usan exclusivamente
**CUMPLIDO**, **PARCIAL**, **PENDIENTE** y **BLOQUEADO**.

## Issue #1 — Metodología e identificación

### Estado anterior

**PARCIAL.** Existían ventanas, modelos y resultados reportados, pero la regla
que recortaba indiscriminadamente el fin de las ventanas con la fecha final de
evaluación podía truncar el placebo. No había evidencia ejecutada en este
checkout de la variación residual con los efectos fijos y controles propuestos.

### Criterios de cierre y evidencia

| Criterio | Estado | Resultado y evidencia verificable |
|---|---|---|
| Ventanas lectivas y de cierre terminan en la fecha institucional; ventanas previas preceden al inicio; fechas aproximadas e institucionales se identifican como tales. | **PARCIAL** | Se implementaron verificaciones en `bases/funciones_ventanas.R` y `tests/test_ventanas_temporales.R`, y se aclaró en el capítulo metodológico que las fechas no son individuales. La prueba no se pudo ejecutar y la base no se reconstruyó. |
| Placebo empieza después de la evaluación, conserva su límite estacional y tiene cobertura suficiente. | **PARCIAL** | Se corrigió el recorte por `fecha_fin` y se añadieron casos de prueba para placebo Costa/Sierra y cobertura. No se ejecutó la prueba ni se regeneraron las ventanas de la muestra. |
| Variación original y residual de las exposiciones y colinealidad se informan por grupo relevante, sin inferir identificación por mera presencia de ambos regímenes. | **PARCIAL** | Se implementaron diagnósticos para régimen, ciclo, celda y provincia, además de medidas con efectos fijos y controles. Los nuevos diagnósticos dependen de ejecutar los modelos; no se generaron en este checkout. |
| M1–M5, ponderación, errores agrupados por celda e inferencia por provincia quedan reproducidos y coherentes con sus supuestos. | **PARCIAL** | Se reforzaron guardas de estimabilidad y validaciones del wild cluster bootstrap, incluida semilla fija y controles de consistencia. No se ejecutó el bootstrap ni se verificó la reproducción de sus resultados. |
| Interpretaciones distinguen asociación de causalidad y no atribuyen perjuicio al calor sin evidencia suficiente. | **PARCIAL** | Se actualizaron resultados y discusión para calificar las cifras disponibles como históricas y evitar afirmaciones causales no respaldadas. La interpretación no se pudo sincronizar con estimaciones nuevas. |

### Correcciones realizadas y archivos modificados

- Ventanas, calendario y comprobaciones: `bases/funciones_ventanas.R`
  (nuevo), `bases/03_preparacion_base_maestra.R` y
  `tests/test_ventanas_temporales.R` (nuevo).
- Diagnósticos de exposición, especificaciones e inferencia:
  `scripts/04_modelos_econometricos.R` y
  `scripts/05_resultados_manuscrito.R`.
- Interpretación y límites: `capitulos/metodologia_y_datos.qmd`,
  `capitulos/resultados.qmd` y
  `capitulos/discusion_conclusiones.qmd`.

### Pruebas ejecutadas y resultados

- **CUMPLIDO:** `git diff --check` terminó sin errores.
- **PARCIAL:** la prueba temporal y las verificaciones de cobertura están
  escritas, pero no ejecutadas. No se encontró un ejecutable `R.exe` ni
  `Rscript.exe`; el comando `R` disponible en PowerShell es un alias, no R.
- **BLOQUEADO:** no se ejecutaron M1–M5 ni el bootstrap; falta la base
  analítica y no hay entorno R utilizable.

### Limitaciones restantes

Se requiere R 4.6.2 y la base analítica reconstruida para comprobar variación
residual, colinealidad, número efectivo de unidades de exposición y
reproducibilidad de la inferencia provincial. Los resultados guardados
preceden a las correcciones y no validan el código modificado.

## Issue #2 — Datos INEVAL y NASA POWER

### Estado anterior

**BLOQUEADO.** Los CSV de microdatos INEVAL no estaban en el checkout; por
tanto, los conteos de muestra y resultados disponibles eran reportes
históricos, no una reconstrucción desde los archivos fuente. La serie climática
estaba disponible, pero necesitaba una auditoría de cobertura más completa.

### Criterios de cierre y evidencia

| Criterio | Estado | Resultado y evidencia verificable |
|---|---|---|
| Procedencia y etiquetas por ciclo INEVAL, incluidos puntajes, régimen, provincia, sexo, área y sostenimiento, se verifican contra los microdatos y sus diccionarios. | **BLOQUEADO** | Los cuatro diccionarios XLSX están presentes y sus nombres/versiones se documentaron. Faltan los cuatro CSV de microdatos para confirmar procedencia, versión, fecha de consulta y códigos usados. |
| La muestra se reconstruye y reconcilia, incluida la diferencia entre 10.818 y 37.028 registros. | **BLOQUEADO** | El código y la documentación describen las reglas y distinguen los conteos históricos: 40.259 iniciales, 37.028 finales y una selección anterior de 10.818. No se reprodujeron desde los microdatos ausentes. |
| La serie diaria y la cobertura de cada ventana se auditan por celda. | **CUMPLIDO** | Para los CSV climáticos disponibles, la auditoría independiente registró 64 celdas × 4.018 días = 257.152 filas, sin duplicados, faltantes, interrupciones ni valores meteorológicos inválidos. Las 3.072 combinaciones celda-aplicación-ventana mostraron cobertura del 100% en las cinco variables. Esta comprobación aplica a los archivos presentes; no prueba que el script los regenere igual. |
| La auditoría diaria y de ventanas queda integrada y reproducible desde el pipeline. | **PARCIAL** | Se añadieron `bases/auditoria_series_diarias.csv`, `bases/auditoria_ventanas_climaticas.csv` y lógica en `bases/02_descarga_clima_nasa.R` y `bases/03_preparacion_base_maestra.R`. No se regeneraron con R. |
| La asignación espacial, distancias y sensibilidad a geocodificaciones se verifican con una muestra comparable. | **PARCIAL** | Se documentan niveles AMIE/parroquia/cantón/provincia y medidas de distancia históricas; la sensibilidad disponible cambia la composición de muestra y no se reprodujo sobre una muestra común. |
| Umbrales >30 °C, p90, p95, anomalías, denominadores y ventanas se comparan sin selección por significancia. | **PARCIAL** | Se añadieron sensibilidades p95/30 °C al código y una presentación condicional en el manuscrito. Falta `resultados/tablas/modelos_sensibilidad_umbrales.csv`; las estimaciones no se ejecutaron. |
| Los archivos sensibles no se versionan y los productos rastreados se inspeccionan antes de publicar. | **PARCIAL** | `git ls-files` no mostró CSV INEVAL ni `base_maestra_bachillerato.rds/.csv`, y `.gitignore` los excluye. El resumen RDS y el catálogo escolar sí están rastreados; su contenido binario/granularidad y las condiciones de distribución no se pudieron confirmar con R y autorización institucional. |

### Correcciones realizadas y archivos modificados

- Descarga, metadatos NASA y controles de cobertura: `bases/02_descarga_clima_nasa.R`.
- Preparación temporal, espacial y de la muestra: `bases/03_preparacion_base_maestra.R` y `bases/funciones_ventanas.R`.
- Auditorías generadas: `bases/auditoria_series_diarias.csv` y
  `bases/auditoria_ventanas_climaticas.csv`.
- Sensibilidades y resultados: `scripts/04_modelos_econometricos.R`,
  `scripts/05_resultados_manuscrito.R` y
  `capitulos/resultados.qmd`.
- Fuentes, privacidad y reconstrucción: `README.md` y
  `capitulos/metodologia_y_datos.qmd`.

### Pruebas ejecutadas y resultados

- **CUMPLIDO:** `git ls-files` no encontró los CSV `SEST*.csv` ni la base
  individual derivada versionados.
- **CUMPLIDO:** la auditoría independiente de los CSV climáticos presentes
  obtuvo la cobertura diaria y por ventana descrita arriba.
- **PARCIAL:** se implementaron las auditorías automatizadas, pero la prueba
  R que las recorre no se ejecutó por falta de R/Rscript.
- **BLOQUEADO:** no se reconstruyeron la muestra ni los modelos sin los
  microdatos. No se probó acceso a NASA POWER; la descarga será necesaria si la
  caché no satisface los nodos requeridos.

### Limitaciones restantes

Se requiere provisionar los cuatro CSV desde una fuente autorizada, mantenerlos
fuera de Git, cotejar cada archivo con su diccionario y registrar versiones,
fechas y hashes sin publicar filas. También se requiere autorización para
distribuir los datos espaciales correspondientes. Las métricas históricas de
muestra y modelos no sustituyen esa reconstrucción.

## Issue #3 — Reproducibilidad y manuscrito

### Estado anterior

**PARCIAL.** El libro raíz tenía estructura y resultados, pero el directorio
HTML visible estaba incompleto, el lockfile y el render no se pudieron validar
en este entorno, varias cifras estaban escritas manualmente y la bibliografía
tenía metadatos por completar.

### Criterios de cierre y evidencia

| Criterio | Estado | Resultado y evidencia verificable |
|---|---|---|
| El README describe el orden real, las entradas y salidas del pipeline. | **CUMPLIDO** | Se corrigió para documentar las dependencias de los pasos 1–5, los insumos privados del modelo, el requisito de Quarto CLI y que el render consume resultados, pero no estima modelos. La concordancia se verificó estáticamente contra los scripts; no mediante una ejecución. |
| `renv` puede restaurarse y el libro renderiza desde la raíz con todas las páginas, tablas, figuras y referencias. | **BLOQUEADO** | `_quarto.yml` enumera las ocho páginas esperadas y el lockfile declara R 4.6.2; el JSON se parsea correctamente. No hay `Rscript` ni Quarto CLI, y `_book/` contiene solo tres páginas HTML. No se ejecutaron `renv::restore()`, `renv::status()` ni `quarto render`. |
| Las cifras, tablas, figuras e interpretaciones provienen de una misma ejecución. | **PARCIAL** | Varias cifras de muestra y clústeres ahora se leen de objetos del pipeline; las sensibilidades faltantes se marcan como pendientes y se advierte que las figuras actuales son históricas. Los productos no se regeneraron ni se compararon con nuevas estimaciones. |
| Bibliografía completa, sin claves duplicadas, faltantes o entradas sin uso. | **CUMPLIDO** | La revisión estática registra nueve entradas, nueve claves citadas, cero duplicadas, cero citadas faltantes y cero entradas vigentes sin uso. |
| Metadatos de todas las referencias cotejados con fuentes editoriales/institucionales y salida bibliográfica renderizada. | **PARCIAL** | Se corrigió el DOI de Cameron et al.; se completaron volumen, suplemento y páginas de Cho, y la ficha institucional de Hoffmann. Park (2020), Cho y Hoffmann se cotejaron directamente con AEA, ScienceDirect y BID; seis referencias restantes se contrastaron con Crossref/DOI, pero falta cotejo directo. Sin render, no se verificó la bibliografía producida por Quarto. |
| No existen rutas rotas y citas/referencias cruzadas resuelven en el libro generado. | **PARCIAL** | Los recursos CSV/PNG de resultados inspeccionados están presentes; la tabla de sensibilidades ausente se consume condicionalmente. No se pudo hacer una comprobación completa de enlaces, referencias cruzadas y activos en HTML sin Quarto. |
| El manuscrito describe el estudio ejecutado y no presenta resultados históricos como actuales. | **PARCIAL** | Se actualizaron capítulos para distinguir resultados archivados, asociación y causalidad, y para advertir que las figuras no se regeneraron. La coherencia final solo puede verificarse tras una ejecución única y un render completo. |

### Correcciones realizadas y archivos modificados

- Pipeline y requisitos: `README.md`.
- Cifras, resultados y límites interpretativos:
  `capitulos/02-evidencia_empirica.qmd`,
  `capitulos/metodologia_y_datos.qmd`, `capitulos/resultados.qmd` y
  `capitulos/discusion_conclusiones.qmd`.
- Generación y sincronización de productos:
  `scripts/05_resultados_manuscrito.R`.
- Referencias: `references.bib` y `references_auditoria.md`.
- Evidencia consolidada: `AUDITORIA_CIERRE_ISSUES.md`.

`_quarto.yml`, `references.qmd`, `renv.lock`, `.Rprofile` y `.renvignore` se
revisaron, pero no se modificaron. La carpeta no rastreada
`issue-3-reproducibilidad/` contiene otro manuscrito/proyecto; se conservó sin
cambios y fuera del libro raíz.

### Pruebas ejecutadas y resultados

- **CUMPLIDO:** `git diff --check` terminó sin errores.
- **CUMPLIDO:** `renv.lock` se pudo parsear como JSON y declara R 4.6.2.
- **CUMPLIDO:** las verificaciones estáticas registradas para las nueve claves
  bibliográficas no encontraron faltantes, duplicados ni entradas sin uso.
- **PARCIAL:** se inspeccionaron los recursos enlazados de tablas y figuras;
  no se validó el conjunto completo de rutas en un sitio generado.
- **BLOQUEADO:** sin R/Quarto y con entradas analíticas ausentes no fue posible
  restaurar el entorno, renderizar el libro ni cotejar los artefactos nuevos.

### Limitaciones restantes

Instalar R 4.6.2 y Quarto, provisionar los insumos autorizados y ejecutar el
pipeline completo desde la raíz. Después, comparar RDS, CSV, cifras, tablas,
figuras y texto de esa misma ejecución; revisar las ocho páginas HTML y todas
las citas, referencias cruzadas y rutas. Completar el cotejo editorial directo
de seis referencias y confirmar las condiciones de publicación de los
artefactos rastreados antes de distribuir el manuscrito.

## Condiciones para reconsiderar el cierre

1. Disponer de los microdatos INEVAL por un canal autorizado y verificar los
   diccionarios correspondientes, manteniendo los archivos individuales fuera
   de Git.
2. Ejecutar `Rscript tests/test_ventanas_temporales.R` y después los pasos
   `02_descarga_clima_nasa.R`, `03_preparacion_base_maestra.R`,
   `04_modelos_econometricos.R` y `05_resultados_manuscrito.R`.
3. Si la caché climática no es suficiente, verificar acceso a NASA POWER y
   regenerar/validar sus salidas.
4. Cotejar muestras, diagnósticos, M1–M5, bootstrap, sensibilidades, CSV, RDS,
   figuras y conclusiones con esa única ejecución; no usar significancia para
   elegir especificaciones.
5. Ejecutar `renv::restore()`, `renv::status()` y `quarto render`; confirmar
   ocho páginas, recursos, referencias y ausencia de rutas rotas.
6. Completar las revisiones bibliográficas y de privacidad pendientes.

Hasta completar esas verificaciones, el estado del proyecto es **BLOQUEADO**
para cierre reproducible; este informe no cierra ni cambia ningún Issue en
GitHub.
