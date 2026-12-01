# Auditoría científica y editorial del manuscrito

**Fecha:** 30 de noviembre de 2026  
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

## Ajustes pendientes, por prioridad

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
3. **Resolver y presentar la sensibilidad a ponderadores.** La estimación de
   la anomalía cambia en magnitud y significación entre M4 y M5; no elegir una
   de ellas según significación. Justificar cuál representa el estimando
   principal, describir la población objetivo de los factores de expansión y
   reportar ambas estimaciones con sus intervalos e interpretación prudente.
4. **Resolver la cobertura por asignatura.** La ejecución actual contiene cero
   puntajes observados para Ciencias Naturales y Estudios Sociales, por lo que
   los modelos de esas áreas no son estimables. Verificar los microdatos de
   origen o limitar explícitamente el alcance a puntaje global, Matemáticas y
   Lengua y Literatura; no anunciar conclusiones para las áreas sin datos.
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
7. **Delimitar la interpretación geográfica.** La exposición es la de una
   celda NASA POWER asignada por coordenadas escolares, algunas aproximadas
   mediante centroides administrativos; no es temperatura medida en el aula ni
   exposición individual. Mantener esta limitación en resumen, discusión y
   cualquier texto de difusión.
8. **Cerrar la verificación reproducible del render.** El README documenta
   `renv::restore()` y el orden del pipeline; la reproducción depende de
   microdatos/diccionarios INEVAL y del acceso a NASA POWER. En esta revisión no
   fue posible ejecutar `quarto render` ni los scripts de R porque Quarto y
   `Rscript` no están disponibles en el entorno. Antes de someter, restaurar el
   entorno registrado, regenerar los productos y guardar el log de un render
   limpio.

## Revistas objetivo preliminares

Ordenadas por ajuste de alcance al manuscrito, no por probabilidad de
aceptación. Las recomendaciones son provisionales; conviene confirmar las
políticas editoriales y el alcance vigentes en los sitios de cada revista.

1. **[International Journal of Educational Development](https://www.sciencedirect.com/journal/international-journal-of-educational-development)** — mejor ajuste temático para resultados educativos en un país latinoamericano y su relevancia para educación y desarrollo. El manuscrito debe hacer más explícita la implicación educativa y resolver la cobertura de resultados por asignatura.
2. **[Climate and Development](https://www.tandfonline.com/journals/rcad20)** — adecuado para el nexo entre riesgo climático y resultados de desarrollo en un contexto de ingreso medio. La exposición diaria y el calendario escolar ofrecen un ángulo interdisciplinario; requiere presentar con cuidado la medición territorial y no atribuir causalidad.
3. **[Education Economics](https://www.tandfonline.com/journals/cede20)** — ajuste directo por microdatos de estudiantes y pregunta de economía de la educación. Para competir, la identificación y la inferencia deberían fortalecerse, en especial frente a la sensibilidad a ponderadores y el número de celdas.
4. **[Latin American Economic Review](https://latinaer.springeropen.com/)** — posible destino regional si se enfatiza qué aporta el caso ecuatoriano a la evidencia económica latinoamericana. La contribución regional debe ser sustantiva y acompañarse de pruebas de robustez e inferencia más convincentes.

Con el diseño actualmente ejecutado, las dos primeras revistas parecen las
opciones más coherentes con el alcance interdisciplinario y de desarrollo. Una
revista especializada en economía de la educación o economía regional sería
más exigente con la identificación y la inferencia; se recomienda reconsiderar
esas opciones después de completar los análisis pendientes.
