# Auditoría bibliográfica

## Actualización del 6 de diciembre de 2026

La autora informó que verificó manualmente contra sus DOI las seis referencias
que estaban pendientes (`graff2018temperature`, `garg2020temperature`,
`hancock2003effects`, `lan2022cognitive`, `park2022hot` y
`cameron2008bootstrap`) y que todas coinciden. Esta confirmación se registra
como revisión manual de la autora; no se repitió desde la terminal porque no
hubo conexión con Crossref. Se añadieron además las referencias metodológicas
de `lme4`, `lmerTest`, Mundlak (1978) y Bell et al. (2019), con citas oficiales
de R para los dos paquetes. El `.bib` contiene ahora 13 entradas; el cotejo de
claves tras renderizar se documenta en la auditoría de cierre.

## Actualización del cotejo de metadatos

La marca global `[VERIFICAR MANUALMENTE]` de la revisión inicial quedó
desactualizada tras un cotejo posterior, y no debe interpretarse como que
ninguna referencia se revisó. Se contrastaron los metadatos de las nueve
entradas vigentes con registros Crossref/DOI depositados por editoriales; las
páginas editoriales o institucionales consultadas directamente fueron AEA
(`park2020heat`), ScienceDirect (`cho2017effects`) y BID
(`hoffmann2023unequal`). En otras páginas editoriales no se pudo completar una
verificación directa desde este entorno, por lo que Crossref/DOI no se presenta
como sustituto de esa comprobación final.

Correcciones verificadas: DOI de Cameron, Gelbach y Miller
(`10.1162/rest.90.3.414`); volumen, suplemento C y páginas de Cho
(83, C, 185–196); tipo, institución y autoría de Hoffmann et al.; y los
iniciales de David P. Wyon en Lan et al. Las nueve claves vigentes se citan en
el manuscrito; no hay duplicados ni entradas vigentes sin citar. Las filas
históricas `[VERIFICAR MANUALMENTE]` de abajo describen el estado de la primera
revisión, no el estado actualizado del cotejo de metadatos.

## Resultado del cruce de claves

- Se encontraron **0 claves duplicadas** en `references.bib`.
- Después de corregir las citas, hay **0 claves citadas que falten en el `.bib`** y **0 entradas vigentes sin citar**.
- Se retiró `@knuth84` de la plantilla archivada `_archivo/plantillas/intro.qmd`; no era una cita de esta investigación.
- `bases/establecimientos_educativos.qmd` es metadato XML de QGIS, no texto Quarto; su cadena `@null` no es una cita.
- `park2020heat` y `park2022hot` son estudios distintos, no claves duplicadas.

## Comprobación local y estado manual

No hay artículos, archivos RIS/BibTeX adicionales ni otra fuente primaria bibliográfica en el proyecto: la única fuente bibliográfica local era `references.bib`. Por ello, **todas las entradas retenidas se marcan `[VERIFICAR MANUALMENTE]`** para cotejar autores, año, título y DOI con el artículo o registro editorial original antes de una entrega académica. Los cambios de DOI y metadatos indicados abajo se hicieron solo cuando el registro Crossref/OpenAlex consultado coincidía con el título; no se completaron datos de memoria.

| Clave/registro | Acción | DOI registrado o detectado | Estado | Hallazgo y comprobación |
|---|---|---|---|---|
| `park2020heat` | Retenida; se añadió DOI y se normalizó el nombre del primer autor | `10.1257/pol.20180612` | [VERIFICAR MANUALMENTE] | El registro Crossref por título coincide con *Heat and Learning*, autores, revista, año y páginas. El resumen trata de calor en días escolares, puntajes PSAT y aire acondicionado; respalda una afirmación acotada sobre exposición durante el año escolar, no “el mes previo al examen”. [Crossref](https://api.crossref.org/works?query.title=Heat%20and%20learning&rows=3) |
| `graff2018temperature` | Retenida; se añadió DOI | `10.1086/694177` | [VERIFICAR MANUALMENTE] | El registro Crossref coincide con título, autores, revista, volumen, número, páginas y año. Se retiró la afirmación no comprobada de que el artículo valida un diseño DiD con pruebas escolares. [Crossref](https://api.crossref.org/works?query.title=Temperature%20and%20human%20capital%20in%20the%20short%20and%20long%20run&rows=3) |
| `garg2020temperature` | Retenida; se añadió DOI y se corrigió `Tarun` a `Teevrat` | `10.1086/710066` | [VERIFICAR MANUALMENTE] | El registro Crossref coincide con el título, autores, revista, año y paginación. [Crossref](https://api.crossref.org/works?query.title=Temperature%20and%20human%20capital%20in%20India&rows=3) |
| `hancock2003effects` | Retenida | `10.1080/0265673021000054630` | [VERIFICAR MANUALMENTE] | OpenAlex confirma título, año, volumen, número y páginas para ese DOI; los nombres completos no constan en fuentes locales. [OpenAlex](https://api.openalex.org/works/https%3A%2F%2Fdoi.org%2F10.1080%2F0265673021000054630) |
| `hoffmann2023unequal` | Retenida como referencia genérica, no como artículo de revista | `10.18235/0004832` | [VERIFICAR MANUALMENTE] | OpenAlex confirma título, año y DOI. Falta cotejar localmente autoría completa y tipo/editor de la publicación; por eso se usa `@misc`. [OpenAlex](https://api.openalex.org/works/https%3A%2F%2Fdoi.org%2F10.18235%2F0004832) |
| `lan2022cognitive` | Retenida | `10.1111/ina.12916` | [VERIFICAR MANUALMENTE] | OpenAlex confirma título, revista, volumen y número. Indica publicación online en 2021 mientras el volumen impreso es de 2022; se conserva el año del volumen, pendiente de cotejo con la versión editorial. [OpenAlex](https://api.openalex.org/works/https%3A%2F%2Fdoi.org%2F10.1111%2Fina.12916) |
| `cho2017effects` | Retenida; se corrigieron DOI, revista y nombre del autor | `10.1016/j.jeem.2017.03.005` | [VERIFICAR MANUALMENTE] | OpenAlex encuentra el título exacto, autor Hyunkuk Cho, año 2017 y *Journal of Environmental Economics and Management*. El DOI antiguo apuntaba a “Workload and teacher absence”. [OpenAlex, búsqueda por título](https://api.openalex.org/works?search=The%20effects%20of%20summer%20heat%20on%20academic%20achievement%20A%20cohort%20analysis&per-page=2&select=doi,title,publication_year,authorships,primary_location) |
| `park2022hot` | Retenida; se normalizó el nombre del autor y se añadieron páginas | `10.3368/jhr.57.2.0618-9535R3` | [VERIFICAR MANUALMENTE] | Crossref confirma título, autor R. Jisung Park, revista, año, volumen, número y páginas 400–434. [Crossref](https://api.crossref.org/works/10.3368/jhr.57.2.0618-9535R3) |
| `lan2022thermal` | Retirada del `.bib` y del texto | `10.1016/j.enbuild.2021.111666` | [VERIFICAR MANUALMENTE] | El DOI resuelve a “Feasibility of MOF-based carbon capture from indoor spaces as air revitalization system”, no al título citado. Verificar la fuente pretendida antes de reincorporarla. [OpenAlex](https://api.openalex.org/works/https%3A%2F%2Fdoi.org%2F10.1016%2Fj.enbuild.2021.111666) |
| `gao2014impact` | Retirada del `.bib` y del texto | `10.1016/j.buildenv.2014.05.013` | [VERIFICAR MANUALMENTE] | El DOI resuelve a un estudio sobre espacios verdes urbanos, no al título citado. Verificar la fuente pretendida antes de reincorporarla. [OpenAlex](https://api.openalex.org/works/https%3A%2F%2Fdoi.org%2F10.1016%2Fj.buildenv.2014.05.013) |
| `wargocki2019relationships` | Retirada del `.bib` y del texto | `10.1016/j.buildenv.2019.106422` | [VERIFICAR MANUALMENTE] | El DOI resuelve a un artículo sobre limpieza de partículas ultrafinas, no al título citado. Verificar la fuente pretendida antes de reincorporarla. [OpenAlex](https://api.openalex.org/works/https%3A%2F%2Fdoi.org%2F10.1016%2Fj.buildenv.2019.106422) |
| `porrassalazar2018association` | Retirada del `.bib` y del texto | `10.1016/j.enbuild.2018.06.004` | [VERIFICAR MANUALMENTE] | El DOI resuelve a un análisis de métodos de estimación de energía de edificios, no al título citado. Verificar la fuente pretendida antes de reincorporarla. [OpenAlex](https://api.openalex.org/works/https%3A%2F%2Fdoi.org%2F10.1016%2Fj.enbuild.2018.06.004) |
| `chen2020effects` | Retirada del `.bib` y del texto | `10.1016/j.buildenv.2020.106981` | [VERIFICAR MANUALMENTE] | El DOI resuelve a un artículo sobre sistemas ambisónicos, no al título citado. Verificar la fuente pretendida antes de reincorporarla. [OpenAlex](https://api.openalex.org/works/https%3A%2F%2Fdoi.org%2F10.1016%2Fj.buildenv.2020.106981) |
| `ma2023impact` | Retirada del `.bib` y del texto | `10.1016/j.scs.2022.104445` | [VERIFICAR MANUALMENTE] | El DOI no devolvió un registro en Crossref ni OpenAlex; no se sustituyó por un DOI supuesto. Verificar título y fuente primaria antes de reincorporarla. |
| `bae2022effect` | Retirada del `.bib` y del texto | `10.1016/j.buildenv.2022.108920` | [VERIFICAR MANUALMENTE] | El DOI resuelve a un estudio sobre fachadas bio-receptivas, no al título citado. Verificar la fuente pretendida antes de reincorporarla. [OpenAlex](https://api.openalex.org/works/https%3A%2F%2Fdoi.org%2F10.1016%2Fj.buildenv.2022.108920) |
| `zheng2021impacts` | Retirada del `.bib` y del texto | `10.1016/j.buildenv.2021.108048` | [VERIFICAR MANUALMENTE] | El DOI resuelve a un estudio de ventanas inteligentes, no al título citado. Verificar la fuente pretendida antes de reincorporarla. [OpenAlex](https://api.openalex.org/works/https%3A%2F%2Fdoi.org%2F10.1016%2Fj.buildenv.2021.108048) |

## Correspondencia entre afirmaciones y citas

Se acotó la revisión de literatura a lo que indican los títulos y registros contrastados: estrés térmico y cognición; calor durante el año escolar y pruebas; y estudios de temperatura/capital humano en India, Colombia y cohortes escolares. Se eliminaron afirmaciones específicas sobre carga cognitiva de Sweller, flujo sanguíneo cerebral, ventilación/aulas reales, días del mes previo o del día del examen, diferencias matemáticas-lenguaje y diseños DiD cuando la referencia asociada no podía sostenerse con la metadata disponible o el DOI apuntaba a otro trabajo.
