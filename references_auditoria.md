# Auditoría bibliográfica

## Estado actualizado

`references.bib` contiene **20 entradas**. La comprobación local de claves confirma 0 duplicadas, 0 claves citadas faltantes y 0 entradas sin citar en los seis capítulos Quarto (más `index.qmd` y `references.qmd`). Incluye estudios empíricos, fuentes institucionales (INEVAL y NASA POWER) y software (R, `lme4`, `lmerTest`, `fixest`, `data.table` y `knitr`).

En esta actualización se corrigieron tres entradas: `berge2026fixest`, `nasa_power` e `ineval`. En la sección siguiente se separa lo verificado contra fuentes oficiales de lo que solo se comprobó de forma estática.

## Metadatos verificados mediante fuentes oficiales

### Verificación con `citation()` en R (metadatos oficiales empaquetados)

Ejecutado localmente con R 4.6.2 y las versiones instaladas del proyecto:

- `berge2026fixest`: `citation("fixest")` (fixest 0.14.2) devuelve el título "Fast and user-friendly econometrics estimations: The R package fixest", los autores Laurent R. Bergé, Kyle Butts y Grant McDermott, año 2026, `journal = arXiv preprint arXiv:2601.21749` y `doi = 10.48550/arXiv.2601.21749`. La entrada se reescribió como `@article` con esos metadatos.
- `bates2015lme4`: `citation("lme4")` (lme4 2.1.0) coincide con Journal of Statistical Software 67(1), 1-48, `doi:10.18637/jss.v067.i01`.
- `kuznetsova2017lmerTest`: `citation("lmerTest")` (lmerTest 3.2.1) coincide con Journal of Statistical Software 82(13), 1-26, `doi:10.18637/jss.v082.i13`.
- `barrett2026datatable`: `citation("data.table")` (data.table 1.18.6.1) coincide con la versión anotada; la cita oficial lista `https://r-datatable.com` como URL del paquete.
- `xie2026knitr`: `citation("knitr")` (knitr 1.52) coincide con la versión y `https://yihui.org/knitr/`.
- La entrada `nasa_power` se apoya en el cliente `nasapower` 4.3.0, confirmado con `utils::packageVersion("nasapower")`.

### Verificación en portal institucional

- `nasa_power`: se consultó la guía oficial de referenciación de NASA POWER (`https://power.larc.nasa.gov/docs/referencing/`) y la portada de documentación (`https://power.larc.nasa.gov/docs/`). La guía exige incluir la referencia del proyecto POWER (NASA Langley Research Center, financiado por la NASA Earth Science Division) y la referencia del producto de datos con nombre del servicio, versión y fecha de acceso. La documentación vigente identifica **POWER Data v10**. La entrada cita el proyecto, el producto POWER Daily (comunidad AG; `T2M_MAX`, `T2M`, `T2M_MIN`, `PRECTOTCORR`, `RH2M`), la resolución nativa (0,5° latitud × 0,625° longitud), el servicio/API (POWER Daily API, tiempo LST), la versión del cliente `nasapower` 4.3.0 y la fecha real de acceso 2026-12-06 registrada en `bases/reporte_descarga_clima.txt` y en `bases/02_descarga_clima_nasa.R`.
- `ineval`: el portal oficial vigente se localizó en `/BI/ser-estudiante-3/` el 2026-12-06. La página describe Ser Estudiante para los niveles Elemental, Medio, Superior y Bachillerato, incluida la evaluación al finalizar Bachillerato. Se cotejó la ficha con los insumos locales SEST22–SEST25 y la descripción se acotó a los microdatos usados aquí: estudiantes de tercero de Bachillerato, ciclos 2021-2022 a 2024-2025. La consulta directa de la URL no respondió en el navegador de investigación; la página oficial apareció en la búsqueda del portal institucional.

### Verificación manual de DOIs confirmada por la autora

La autora confirmó manualmente las seis referencias empíricas `graff2018temperature`, `garg2020temperature`, `hancock2003effects`, `lan2022cognitive`, `park2022hot` y `cameron2008bootstrap`. También confirmó Mundlak (1978) y Bell, Fairbrother & Jones (2019); sus DOI constan en el `.bib` (`10.2307/1913646` y `10.1007/s11135-018-0802-x`). Son verificaciones manuales reportadas por la autora, no verificaciones web realizadas en esta actualización.

## Metadatos comprobados solo de forma estática

Las siguientes entradas se revisaron únicamente en el contenido local del `.bib` (presencia de la ficha, autor, año y DOI/URL declarados), sin cotejo web ni verificación de la autora en esta actualización:

- `park2020heat`, `hoffmann2023unequal`, `cho2017effects` (estudios empíricos con DOI declarado).
- `wooldridge2010econometric` (libro; sin DOI en la ficha).
- `r_core_team2026` (software R; ficha institucional).

No se atribuyen verificaciones web que no se hayan realizado. Se excluyeron plantillas archivadas y el archivo QGIS `bases/establecimientos_educativos.qmd` del conteo de citas.
