# Auditoría científica y editorial del manuscrito

**Fecha:** 1 de diciembre de 2026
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
   del corte +30 días, pues contradiría el límite temporal.
2. **Privacidad y seguimiento de microdatos.** Los cuatro CSV `SEST22`–`SEST25`
   y `bases/base_maestra_bachillerato.rds` se excluyen del seguimiento de Git
   mediante `.gitignore`; se conservaron en el disco local. El identificador
   seudónimo `codigo` no se necesita en los modelos y no forma parte de la
   base derivada final. En el trabajo previo se limpió también su presencia en
   el historial de las ramas publicadas con autorización; las copias fuera de
   esas ramas (por ejemplo, forks o cachés) requieren gestión separada.
3. **Auditoría de asignaturas.** Se regeneró el diagnóstico de los once
   puntajes por ciclo. `inev`, `imat`, `ilyl` y los seis subdominios específicos
   (`ifis`, `iqui`, `ibio`, `ihis`, `ifil`, `ied`) tienen cobertura en los
   registros evaluados; `icn` e `ies` tienen cero valores válidos. El análisis
   principal se limita a `inev`, `imat` e `ilyl`; los resultados secundarios
   por subdominio siguen sujetos a validación curricular y de ponderadores.
4. **Reproducción y render.** Se ejecutaron en orden la descarga/cache de clima,
   la preparación de la base, los modelos econométricos, los insumos del
   manuscrito y un render limpio de Quarto. La base actual contiene 37.028
   observaciones; el total de la tabla de muestra por ciclo también es 37.028.
   `renv::status()` informó consistencia. El lockfile registra 78 paquetes:
   los 77 anteriores y `geosphere` 1.6-8, dependencia usada por los cálculos
   de distancia. Se generaron los ocho HTML configurados y la comprobación de
   enlaces locales y anclas no encontró roturas. La comprobación de formato
   pasa para los archivos fuente; los reportes de texto generados conservan
   espacios finales de alineación tabular.
5. **Ubicación espacial.** Las ubicaciones administrativas aproximadas se
   calculan mediante medianas de coordenadas de establecimientos por
   parroquia, cantón o provincia, no mediante centroides geométricos. Se
   regeneraron las tablas de asignación y distancia geodésica a nodos NASA
   POWER; la metodología y sus tablas corresponden a esos productos.

## Referencias bibliográficas pendientes de verificación manual

Las ocho entradas retenidas en `references.bib` siguen marcadas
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

### Párrafos exactos citados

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

1. **Evaluar una referencia histórica que no se solape con la muestra.** La
   media y los percentiles locales se construyen con observaciones diarias de
   2015–2025, periodo que incluye parte de los ciclos evaluados. Presentar
   sensibilidad con una referencia estrictamente preperiodo —si la cobertura
   lo permite— y/o referencias que excluyan el ciclo evaluado. Mantener claro
   que la referencia actual es climatológica y no exógena.
2. **Fortalecer la inferencia.** La base contiene 37.028 estudiantes, pero la
   inferencia principal se agrupa en 64 celdas climáticas; hay 878 escuelas y
   solo 226 aparecen en dos o más ciclos. Reportar intervalos de confianza y
   números de clústeres junto a todas las tablas principales; complementar las
   variantes de agrupación ya calculadas con inferencia adecuada a pocos
   clústeres y discutir que solo hay cuatro ciclos lectivos.
3. **Interpretar la sensibilidad a ponderadores.** M4 y M5 ya se presentan
   lado a lado en Metodología y Resultados, con sus estimandos y la advertencia
   de que no se selecciona una especificación por p-valor. La diferencia
   empírica entre ambas permanece; discutirla como sensibilidad sustantiva y
   no como evidencia robusta de una penalización por calor.
4. **Validar la interpretación curricular de resultados secundarios.** La
   auditoría por ciclo ya está ejecutada: `icn` e `ies` tienen cero valores
   válidos y no se estiman; los seis subdominios específicos tienen cobertura
   en los registros evaluados. El análisis principal se limita a `inev`,
   `imat` e `ilyl`. Antes de presentar conclusiones secundarias, confirmar
   significado curricular, comparabilidad y ponderadores de cada subdominio.
5. **Completar la presentación de los resultados complementarios.** El
   capítulo presenta los modelos principales y remite la batería restante a
   archivos CSV. Para una versión de artículo, resumir en tablas o apéndice los
   resultados por régimen, asignatura disponible, ventanas, placebo,
   heterogeneidad y robustez; explicitar qué análisis son exploratorios.
6. **Añadir notas editoriales uniformes a las tablas.** Incluir definición y
   unidad de cada exposición, escala del resultado, efectos fijos, controles,
   ponderador, tipo de error estándar, cantidad de clústeres y muestra. Las
   figuras actuales son legibles y tienen unidades; la figura de promedios es
   descriptiva y no muestra incertidumbre, lo que debe indicarse al presentarla
   fuera del contexto del capítulo.
7. **Mantener explícita la limitación geográfica.** La exposición es la de una
   celda NASA POWER asignada por coordenadas AMIE directas o por medianas de
   coordenadas de establecimientos dentro de parroquias, cantones o
   provincias; no son centroides geométricos ni temperatura medida en aula o
   exposición individual. La metodología ya describe este procedimiento y
   presenta las tablas de precisión y distancias.
8. **Reproducción del libro: completada en esta revisión.** Se ejecutaron los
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
