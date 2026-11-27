---
  title: "introduccion"
format: html
---
  writeLines(c(
    "VALIDACIÓN DE CÓDIGOS Y VARIABLES DE INEVAL",
    "",
    "El INEVAL ha publicado las bases de microdatos y diccionarios de la evaluación Ser Estudiante en años recientes. Por ejemplo, existe un documento oficial denominado 'Bases de microdatos y diccionarios de variables Ser Estudiante 2023-2024'.",
    "",
    "Dichos diccionarios deberían contener la definición de cada campo (grado, nm_regi, códigos de provincia, códigos de ausentes como 999999, etc.) y las etiquetas de valores (por ejemplo, tp_sexo: 1=Mujer, 2=Hombre). En ausencia de acceso directo, es imprescindible verificar estos códigos con las fuentes oficiales.",
    "",
    "El informe preliminar indica que nm_regi == '1' corresponde a Costa y nm_regi == '2' a Sierra en el ciclo 2024-2025. Sin embargo, no podemos asumir sin evidencia que grado == '3' sea Bachillerato ni que las etiquetas internas de género, área o sostenimiento sean correctas.",
    "",
    "Hay que comparar estos valores con el diccionario oficial y revisar si 999999 y 999998 efectivamente son códigos de ausencia para cada variable. En síntesis, hay que validar cada código antes de analizarlo. Si no se dispone del diccionario, debe solicitarse autorización al INEVAL para acceder a él.",
    "",
    "VERIFICACIÓN DE LAS FECHAS DE EVALUACIÓN",
    "",
    "Los informes oficiales señalan que la aplicación para Costa-Galápagos 2024 se realizó a fines de 2024 y para Sierra-Amazonía en 2025. El canal oficial menciona que la campaña Ser Estudiante 2024-2025 fue aplicada anticipadamente en Costa en 2024, completándose con Sierra en 2025.",
    "",
    "Es fundamental consultar el calendario oficial del Ministerio de Educación o del INEVAL para determinar las fechas exactas de examen en cada régimen. Solo con esas fechas se pueden definir correctamente las ventanas de exposición climática anteriores a la evaluación.",
    "",
    "No deben modificarse las ventanas temporales actuales hasta disponer de evidencia documental que confirme las fechas efectivas de evaluación.",
    "",
    "CONDICIONES DE ACCESO, USO Y DIVULGACIÓN DE LOS DATOS",
    "",
    "No se encontró una licencia pública específica en los documentos disponibles. Sin embargo, los microdatos de Ser Estudiante aparecen en portales gubernamentales de datos abiertos, como datosabiertos.gob.ec. Se debe confirmar el uso permitido y las condiciones de acceso y redistribución.",
    "",
    "En todo caso, debe cumplirse la Ley Orgánica de Protección de Datos Personales de Ecuador, que exige confidencialidad, minimización y un propósito legítimo para el tratamiento de datos personales.",
    "",
    "Si la base contiene identificadores directos o información que permita identificar a los estudiantes, deben aplicarse medidas de protección y evitar su divulgación.",
    "",
    "En resumen, se deben revisar los permisos oficiales antes de procesar o compartir microdatos de INEVAL.",
    "",
    "OBSERVACIÓN METODOLÓGICA",
    "",
    "La validación de los códigos de INEVAL, las fechas efectivas de evaluación y las condiciones de uso de los microdatos constituye un requisito previo para garantizar la calidad, trazabilidad y reproducibilidad del análisis.",
    "",
    "Mientras no se disponga de documentación oficial suficiente, estos aspectos deben mantenerse como pendientes de verificación y no presentarse como hechos comprobados."
  ))