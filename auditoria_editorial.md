# Auditoría científica y editorial del manuscrito

**Fecha:** 3 de diciembre de 2026
**Alcance:** capítulos incluidos en `_quarto.yml`, scripts de preparación y
modelos, tablas y figuras generadas. La auditoría refleja los archivos y
resultados presentes en el proyecto en esa fecha.

## Dictamen

Tras los ajustes de coherencia editorial, el manuscrito describe correctamente
un flujo de **observaciones climáticas diarias** agregadas a ventanas del
calendario escolar. No quedan afirmaciones que describan la fuente como
“registros mensuales”; la única mención aclara que no se construye a partir de
ellos. La introducción, metodología, resultados y conclusiones distinguen ahora
la medición meteorológica diaria de los indicadores agregados por ciclo y
evitan presentar el diseño observacional como causal.

La brecha se formula como contextual y limitada a la literatura revisada: la
evidencia internacional cubre diferentes poblaciones y resultados, mientras
que la fuente latinoamericana citada aquí corresponde a Colombia; el aporte es
vincular microdatos de Ser Estudiante en Ecuador con exposiciones diarias
asignadas al calendario de cada régimen. No se afirma que la literatura
internacional o regional sea inexistente.

La publicación todavía requiere resolver las limitaciones empíricas que se
detallan a continuación. En los resultados actuales, M4 sin ponderar no
encuentra una asociación estadísticamente distinguible de cero para la
anomalía de temperatura máxima, mientras que M5 ponderado estima una
asociación positiva y estadísticamente distinguible. Ninguna de las dos
especificaciones principales encuentra asociación estadísticamente
distinguible de cero para los días sobre el percentil 90. Esta sensibilidad al
ponderador no permite sostener una penalización robusta del puntaje por calor.

En idioma y estilo, la prosa es clara y mantiene un tono prudente en español.
Conviene uniformar la denominación de las exposiciones y definir al primer uso
los nombres técnicos que aparecen en las salidas (`R² within`, `cell_id`,
NASA POWER y AMIE); en particular, traducir o explicar `R² within` en tablas y
texto. Los títulos de introducción y revisión también se normalizaron para
describir el contenido del capítulo.

## Cambios ejecutados y estado de reproducción

1. **Ventanas temporales.** Las fechas oficiales y aproximadas por ciclo y
   régimen se centralizaron en `data/fechas_aplicacion_sest.csv`. Los
   archivos INEVAL revisados no contienen una fecha auxiliar individual. La
   ventana lectiva termina inclusive en la fecha exacta de fin de aplicación;
   las ventanas previas de 30 y 90 días se calculan antes del inicio. El script
   aplica una comprobación `stopifnot` para impedir clima posterior al cierre y
   registra advertencias para 2021-2022, cuyas fechas son aproximadas. Para ese
   ciclo se mantiene la robustez que lo excluye; no se usa un desplazamiento
   del corte +30 días, pues contradiría el límite temporal. Se documentaron
   además las discrepancias de Sierra 2023-2024 (planificación del 1 al 17 de
   mayo frente al cierre de rendición de cuentas del 18 de junio) y Sierra
   2024-2025 (planificación hasta el 22 de mayo frente a extensión oficial al
   30 de mayo). Se usa el cierre institucional documentado; ninguna fecha de
   aplicación individual está disponible en los microdatos.
2. **Privacidad y seguimiento de microdatos.** Los cuatro CSV `SEST22`–`SEST25`
   y `bases/base_maestra_bachillerato.rds` se excluyen del seguimiento de Git
   mediante `.gitignore`; se conservaron en el disco local. El identificador
   seudónimo `codigo` no se necesita en los modelos y no forma parte de la
   base derivada final. La muestra analítica conserva estudiantes evaluados
   con puntaje global finito y aplica los códigos especiales como faltantes.
   En el trabajo previo se limpió también la presencia del identificador en el
   historial de las ramas publicadas con autorización; las copias fuera de
   esas ramas (por ejemplo, forks o cachés) requieren gestión separada.
3. **Auditoría de asignaturas.** Se regeneró el diagnóstico de los once
   puntajes por ciclo. `inev`, `imat`, `ilyl` y los seis subdominios específicos
   (`ifis`, `iqui`, `ibio`, `ihis`, `ifil`, `ied`) tienen cobertura en los
   registros evaluados; `icn` e `ies` tienen cero valores válidos. El análisis
   principal se limita a `inev`, `imat` e `ilyl`; los seis subdominios se
   estiman como resultados secundarios exploratorios no ponderados. No se
   atribuye a estos últimos el estimando poblacional de M5 porque la base
   armonizada no dispone de factores de expansión específicos por subdominio.
4. **Reproducción y render.** Se ejecutaron en orden la descarga/cache de clima,
   la preparación de la base, los modelos econométricos, los insumos del
   manuscrito y un render limpio de Quarto. La base actual contiene 37.028
   observaciones; el total de la tabla de muestra por ciclo también es 37.028.
   `renv::status()` informó consistencia. El lockfile mantiene sus 78 entradas
   (77 dependencias más `renv`); no se añadió una dependencia para el
   bootstrap, implementado con las herramientas ya fijadas en el entorno.
   Se generaron los ocho HTML configurados y la comprobación de enlaces
   locales y anclas no encontró roturas. La comprobación de formato pasa para
   los archivos fuente; los reportes de texto generados conservan espacios
   finales de alineación tabular.
5. **Ubicación espacial.** Las ubicaciones administrativas aproximadas se
   calculan mediante medianas de coordenadas de establecimientos por
   parroquia, cantón o provincia, no mediante centroides geométricos. Se
   regeneraron las tablas de asignación y distancia geodésica a nodos NASA
   POWER; la metodología y sus tablas corresponden a esos productos.
6. **Diseño muestral e inferencia.** La inspección de encabezados y diccionarios
   públicos de `SEST22`–`SEST25` identificó factores de expansión, pero no
   estratos, UPM/PSU ni conglomerados explícitos. Por ello no se reconstruye un
   diseño `survey::svydesign`; M5 pondera la estimación puntual y su inferencia
   no se describe como basada en diseño de encuesta. Se añadió una sensibilidad
   wild cluster restricted-t con pesos Rademacher y 9.999 repeticiones para M4
   agrupado por provincia (25 clústeres), conservando el coeficiente M4 y
   reportando el valor p bootstrap. En la muestra nacional (N=37.028), los
   valores p son 0,674 para anomalía térmica y 0,410 para días sobre p90.
7. **Cierre editorial Issue #3.** Se añadieron notas uniformes a las tablas
   principales y complementarias: resultado y unidades, efectos fijos, errores
   estándar y nivel de agrupación, ponderador, N y clústeres. Los resultados
   complementarios y la sensibilidad 2015–2020 quedaron visibles en un
   apéndice dentro de `capitulos/resultados.qmd`. Discusión y Conclusiones
   reflejan los coeficientes nacionales y mantienen interpretación prudente,
   no causal.
   Los coeficientes finales son: anomalía M4=0,042 (p=0,655) y M5=0,238
   (p=0,108); días sobre p90 M4=0,012 (p=0,458) y M5=0,004 (p=0,878).

## Referencias bibliográficas pendientes de verificación manual

Las ocho entradas bibliográficas originales siguen pendientes de cotejo manual
en `references.bib`; la entrada metodológica `cameron2008bootstrap` se añadió
para documentar inferencia por pocos clústeres y también requiere verificación
editorial. La lista actual contiene nueve registros. Las entradas originales
siguen marcadas
`[VERIFICAR MANUALMENTE]` en [`references_auditoria.md`](./references_auditoria.md).
La tabla reúne la clave, los autores, año, título y DOI tal como figuran ahora
en el BibTeX. Los párrafos citados se transcriben completos y literalmente en
la subsección posterior; los identificadores de párrafo enlazan cada referencia
con sus citas en los capítulos. La marca pendiente significa que falta el
cotejo manual final con la fuente primaria o el registro editorial, no que el
DOI esté necesariamente ausente.

| Clave BibTeX | Autores (campo BibTeX) | Año | Título | DOI actual | Párrafos citados |
|---|---|---:|---|---|---|
| `park2020heat` | Park, R. Jisung; Goodman, Joshua; Hurwitz, Michael; Smith, Jonathan | 2020 | Heat and learning | `10.1257/pol.20180612` | I-1; L-2 |
| `graff2018temperature` | Graff Zivin, Joshua; Hsiang, Solomon M.; Neidell, Matthew | 2018 | Temperature and human capital in the short and long run | `10.1086/694177` | L-2 |
| `garg2020temperature` | Garg, Teevrat; Jagnani, Maulik; Taraz, Vis | 2020 | Temperature and human capital in India | `10.1086/710066` | I-1; L-2 |
| `hancock2003effects` | Hancock, P.; Vasmatzidis, I. | 2003 | Effects of heat stress on cognitive performance: The current state of knowledge | `10.1080/0265673021000054630` | I-1; L-1 |
| `hoffmann2023unequal` | Hoffmann, B.; Pulido, X.; Vera-Cossio, D. A. | 2023 | The unequal effect of temperature on test scores: Evidence from Colombia | `10.18235/0004832` | I-2; L-3 |
| `lan2022cognitive` | Lan, L.; Tang, J.; Wargocki, P.; Wyon, D.; Lian, Z. | 2022 | Cognitive performance was reduced by higher air temperature even when thermal comfort was maintained over the 24--28°C range | `10.1111/ina.12916` | I-1; L-1 |
| `cho2017effects` | Cho, Hyunkuk | 2017 | The effects of summer heat on academic achievement: A cohort analysis | `10.1016/j.jeem.2017.03.005` | L-2 |
| `park2022hot` | Park, R. Jisung | 2022 | Hot temperature and high-stakes performance | `10.3368/jhr.57.2.0618-9535R3` | I-1; L-2 |
| `cameron2008bootstrap` | Cameron, A. Colin; Gelbach, Jonah B.; Miller, Douglas L. | 2008 | Bootstrap-Based Improvements for Inference with Clustered Errors | `10.1162/003355304772839588` | M-1 |

### Párrafos exactos citados

**M-1 — `capitulos/metodologia_y_datos.qmd`, párrafo de inferencia con pocos clústeres**
Clave citada: `cameron2008bootstrap`.

> Como sensibilidad al número limitado de grupos, se implementa para M4 un wild cluster restricted-t agrupado por las 25 provincias, con pesos Rademacher, hipótesis nula impuesta y 9.999 repeticiones [@cameron2008bootstrap]. El estadístico se studentiza con una varianza agrupada por provincia y usa 24 grados de libertad como referencia de pequeña muestra; la exposición y el resultado se residualizan respecto a los controles y efectos fijos antes del bootstrap. Una comprobación FWL exige que la estimación puntual reproduzca el coeficiente M4. El valor p bootstrap se presenta junto a la inferencia agrupada por celda, sin sustituir el estimando ni convertir el diseño observacional en causal. Veinticinco provincias siguen siendo un número modesto de clústeres y los resultados se interpretan con cautela.

**I-1 — `capitulos/introduccion.qmd`, párrafo 1**
Claves citadas: `hancock2003effects`, `lan2022cognitive`, `park2020heat`,
`park2022hot`, `garg2020temperature`.

> La investigación internacional ha estudiado la relación entre estrés térmico, desempeño cognitivo y resultados de pruebas escolares. Los estudios citados analizan contextos, poblaciones y medidas distintas: desde desempeño cognitivo y condiciones térmicas específicas hasta exposición al calor durante el año escolar y evaluaciones de alto impacto [@hancock2003effects; @lan2022cognitive; @park2020heat; @park2022hot]. La evidencia sobre temperatura y capital humano también proviene de contextos como India [@garg2020temperature]. Estos hallazgos motivan la pregunta, pero no permiten trasladar directamente sus magnitudes al sistema educativo ecuatoriano.

**I-2 — `capitulos/introduccion.qmd`, párrafo 2**
Clave citada: `hoffmann2023unequal`.

> En las fuentes latinoamericanas incluidas en esta revisión, la evidencia sobre temperatura y puntajes de pruebas está representada por un estudio de Colombia [@hoffmann2023unequal]. No se identifica en este conjunto una estimación para Ecuador que vincule microdatos individuales de una evaluación nacional con exposición meteorológica diaria asignada al calendario escolar. La brecha que aborda este trabajo es, por tanto, contextual y de medición; no supone que la literatura internacional sobre clima y aprendizaje sea inexistente.

**L-1 — `capitulos/revision_literatura.qmd`, párrafo 1**
Claves citadas: `hancock2003effects`, `lan2022cognitive`.

> La revisión de Hancock y Vasmatzidis sintetiza la investigación sobre estrés térmico y desempeño cognitivo [@hancock2003effects]. En condiciones experimentales específicas, Lan et al. reportan una reducción del desempeño cognitivo cuando aumentaba la temperatura del aire, incluso dentro del rango de confort térmico que estudiaron [@lan2022cognitive]. Estos resultados ayudan a motivar mecanismos posibles, pero no miden directamente puntajes escolares.

**L-2 — `capitulos/revision_literatura.qmd`, párrafo 2**
Claves citadas: `park2020heat`, `park2022hot`, `cho2017effects`,
`garg2020temperature`, `graff2018temperature`.

> En el ámbito escolar, Park et al. relacionan días escolares calurosos con resultados de pruebas y reportan que el aire acondicionado puede mitigar ese patrón [@park2020heat]. Park también estudia temperatura y desempeño en pruebas de alto impacto [@park2022hot]. Para resultados académicos, Cho analiza calor estival y logro mediante un análisis de cohortes [@cho2017effects]. La evidencia de temperatura y capital humano incluye estudios en otros contextos, como el análisis de India de Garg et al. [@garg2020temperature] y el trabajo de Graff Zivin et al. sobre efectos en el corto y largo plazo [@graff2018temperature]. En conjunto, estos trabajos confirman que la pregunta tiene antecedentes internacionales, pero difieren en resultados, poblaciones y medición de exposición.

**L-3 — `capitulos/revision_literatura.qmd`, párrafo 1 de “Evidencia latinoamericana y brecha”**
Clave citada: `hoffmann2023unequal`.

> La referencia latinoamericana incluida aquí estudia la relación desigual entre temperatura y puntajes de pruebas en Colombia [@hoffmann2023unequal]. En el conjunto de fuentes revisado no se encuentra una estimación equivalente para Ecuador que vincule microdatos individuales de una evaluación nacional con series meteorológicas diarias y el calendario lectivo de cada régimen. Este vacío se formula de manera acotada al corpus revisado: no constituye una afirmación de que no existan otros estudios sobre clima y educación en la región.

## Revisiones aún pendientes, por prioridad

1. **Interpretar la sensibilidad a ponderadores.** M4 y M5 están documentados
   lado a lado como especificaciones de referencia, sin selección por p-valor.
   La diferencia empírica permanece y debe discutirse como sensibilidad
   sustantiva, no como evidencia robusta de una penalización por calor.
2. **Mantener explícita la limitación geográfica.** La exposición es la de una
   celda NASA POWER asignada por coordenadas AMIE directas o por medianas de
   coordenadas de establecimientos dentro de parroquias, cantones o
   provincias; no son centroides geométricos ni temperatura medida en aula o
   exposición individual. La metodología ya describe este procedimiento y
   presenta las tablas de precisión y distancias.
3. **Reproducción del libro: completada en esta revisión.** Se ejecutaron los
   scripts del pipeline en secuencia y `quarto render` desde un `_book/`
   limpio. Los ocho HTML de `_quarto.yml` se generaron; la comprobación local
   de enlaces y anclas no encontró roturas. `renv::status()` informó que el
   entorno está consistente. La reproducción requiere los microdatos y
   diccionarios INEVAL en el equipo local, además de conexión a NASA POWER si
   la caché no está completa.

## Revistas objetivo preliminares

Ordenadas por ajuste de alcance al manuscrito, no por probabilidad de
aceptación. Las recomendaciones son provisionales; conviene confirmar las
políticas editoriales y el alcance vigentes en los sitios de cada revista.

1. **[International Journal of Educational Development](https://www.sciencedirect.com/journal/international-journal-of-educational-development)** — mejor ajuste temático para resultados educativos en un país latinoamericano y su relevancia para educación y desarrollo. El manuscrito debe hacer más explícita la implicación educativa y validar la interpretación de los resultados secundarios por asignatura.
2. **[Climate and Development](https://www.tandfonline.com/journals/rcad20)** — adecuado para el nexo entre riesgo climático y resultados de desarrollo en un contexto de ingreso medio. La exposición diaria y el calendario escolar ofrecen un ángulo interdisciplinario; requiere presentar con cuidado la medición territorial y no atribuir causalidad.
3. **[Education Economics](https://www.tandfonline.com/journals/cede20)** — ajuste directo por microdatos de estudiantes y pregunta de economía de la educación. Para competir, la identificación y la inferencia deberían fortalecerse, en especial frente a la sensibilidad a ponderadores y el número de celdas.
4. **[Latin American Economic Review](https://latinaer.springeropen.com/)** — posible destino regional si se enfatiza qué aporta el caso ecuatoriano a la evidencia económica latinoamericana. La contribución regional debe ser sustantiva y acompañarse de pruebas de robustez e inferencia más convincentes.

Con el diseño actualmente ejecutado, las dos primeras revistas parecen las
opciones más coherentes con el alcance interdisciplinario y de desarrollo. Una
revista especializada en economía de la educación o economía regional sería
más exigente con la identificación y la inferencia; se recomienda reconsiderar
esas opciones después de completar los análisis pendientes.
