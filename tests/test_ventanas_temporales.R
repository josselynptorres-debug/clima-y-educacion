argumento_archivo <- grep(
  "^--file=",
  commandArgs(trailingOnly = FALSE),
  value = TRUE
)
archivo_prueba <- normalizePath(
  sub("^--file=", "", argumento_archivo[1]),
  winslash = "/",
  mustWork = TRUE
)
raiz <- dirname(dirname(archivo_prueba))
source(file.path(raiz, "bases", "funciones_ventanas.R"))

fechas_aplicacion <- read.csv(
  file.path(raiz, "data", "fechas_aplicacion_sest.csv"),
  stringsAsFactors = FALSE
)

for (i in seq_len(nrow(fechas_aplicacion))) {
  aplicacion <- fechas_aplicacion[i, ]
  inicio_lectivo <- if (aplicacion$regimen == "Costa-Galapagos") {
    as.Date(paste0(substr(aplicacion$ciclo, 1L, 4L), "-05-01"))
  } else {
    as.Date(paste0(substr(aplicacion$ciclo, 1L, 4L), "-09-01"))
  }
  ventanas <- construir_ventanas_aplicacion(
    ciclo = aplicacion$ciclo,
    regimen = aplicacion$regimen,
    fecha_inicio_lectivo = inicio_lectivo,
    fecha_inicio_evaluacion = aplicacion$fecha_inicio,
    fecha_fin_evaluacion = aplicacion$fecha_fin,
    estatus_aplicacion = aplicacion$estatus,
    fuente_aplicacion = aplicacion$fuente
  )

  stopifnot(nrow(ventanas) == 6L)
  stopifnot(all(ventanas$estatus_aplicacion == aplicacion$estatus))
  stopifnot(
    ventanas$fecha_inicio[ventanas$ventana == "lectivo"] == inicio_lectivo
  )
  stopifnot(all(
    ventanas$fecha_fin[
      ventanas$ventana %in% c("lectivo", "cierre_3m", "cierre_2m")
    ] == as.Date(aplicacion$fecha_fin)
  ))
  placebo <- ventanas[ventanas$ventana == "placebo_post6m", ]
  stopifnot(
    placebo$fecha_inicio > as.Date(aplicacion$fecha_fin),
    placebo$fecha_fin > as.Date(aplicacion$fecha_fin)
  )
  previas <- ventanas[ventanas$ventana %in% c("previo_30d", "previo_90d"), ]
  stopifnot(all(previas$fecha_fin < as.Date(aplicacion$fecha_inicio)))
  stopifnot(
    ventanas$fecha_inicio[ventanas$ventana == "previo_30d"] ==
      as.Date(aplicacion$fecha_inicio) - 30L,
    ventanas$fecha_fin[ventanas$ventana == "previo_30d"] ==
      as.Date(aplicacion$fecha_inicio) - 1L,
    ventanas$fecha_inicio[ventanas$ventana == "previo_90d"] ==
      as.Date(aplicacion$fecha_inicio) - 90L,
    ventanas$fecha_fin[ventanas$ventana == "previo_90d"] ==
      as.Date(aplicacion$fecha_inicio) - 1L
  )
}

placebo_costa_2021 <- construir_ventanas_aplicacion(
  ciclo = "2021-2022",
  regimen = "Costa-Galapagos",
  fecha_inicio_lectivo = as.Date("2021-05-01"),
  fecha_inicio_evaluacion = as.Date("2022-06-09"),
  fecha_fin_evaluacion = as.Date("2022-06-17"),
  estatus_aplicacion = "aproximado",
  fuente_aplicacion = "fecha agregada aproximada"
)
placebo_costa_2021 <- placebo_costa_2021[
  placebo_costa_2021$ventana == "placebo_post6m", ]
stopifnot(
  placebo_costa_2021$fecha_inicio == as.Date("2022-06-18"),
  placebo_costa_2021$fecha_fin == as.Date("2022-08-31")
)
placebo_sierra_2021 <- construir_ventanas_aplicacion(
  ciclo = "2021-2022",
  regimen = "Sierra-Amazonia",
  fecha_inicio_lectivo = as.Date("2021-09-01"),
  fecha_inicio_evaluacion = as.Date("2022-06-09"),
  fecha_fin_evaluacion = as.Date("2022-06-17"),
  estatus_aplicacion = "aproximado",
  fuente_aplicacion = "fecha agregada aproximada"
)
placebo_sierra_2021 <- placebo_sierra_2021[
  placebo_sierra_2021$ventana == "placebo_post6m", ]
stopifnot(
  placebo_sierra_2021$fecha_inicio == as.Date("2022-07-01"),
  placebo_sierra_2021$fecha_fin == as.Date("2022-12-31")
)

fechas_75_dias <- seq(as.Date("2022-06-18"), as.Date("2022-08-31"), by = "day")
datos_75_dias <- data.frame(
  fecha = fechas_75_dias,
  T2M_MAX = rep(30, length(fechas_75_dias)),
  T2M = rep(25, length(fechas_75_dias))
)
cobertura_minima <- validar_cobertura_ventana(
  fechas_75_dias[1],
  fechas_75_dias[length(fechas_75_dias)],
  datos_75_dias[seq_len(60L), ],
  c("T2M_MAX", "T2M"),
  "prueba placebo"
)
stopifnot(
  cobertura_minima$dias_minimos_requeridos == 60L,
  cobertura_minima$T2M_MAX == 60L,
  cobertura_minima$T2M == 60L
)

error_cobertura <- tryCatch(
  {
    validar_cobertura_ventana(
      fechas_75_dias[1],
      fechas_75_dias[length(fechas_75_dias)],
      datos_75_dias[seq_len(59L), ],
      c("T2M_MAX", "T2M"),
      "prueba placebo"
    )
    FALSE
  },
  error = function(e) TRUE
)
stopifnot(error_cobertura)

datos_con_sentinel <- datos_75_dias[seq_len(60L), ]
datos_con_sentinel$T2M_MAX[1L] <- -999
error_sentinel <- tryCatch(
  {
    validar_cobertura_ventana(
      fechas_75_dias[1],
      fechas_75_dias[length(fechas_75_dias)],
      datos_con_sentinel,
      c("T2M_MAX", "T2M"),
      "prueba sentinel"
    )
    FALSE
  },
  error = function(e) TRUE
)
stopifnot(error_sentinel)

serie_prueba <- data.frame(
  cell_id = c(
    "celda_a", "celda_a", "celda_a", "celda_b", "celda_b", "celda_b",
    "celda_c"
  ),
  fecha = as.Date(c(
    "2015-01-01", "2015-01-01", "2015-01-03",
    "2015-01-01", "2015-01-02", "2015-01-03", "2015-01-01"
  )),
  T2M_MAX = c(30, 30, NA, 29, 28, 29, 23),
  T2M = c(25, 25, 24, 24, 23, 24, 24),
  T2M_MIN = c(20, 20, 19, 19, 18, 19, 25),
  PRECTOTCORR = c(0, 0, 1, 0, 1, 0, -1),
  RH2M = c(80, 80, 82, 81, 82, 80, 101),
  stringsAsFactors = FALSE
)
auditoria_serie <- auditar_serie_diaria(
  serie_prueba,
  "2015-01-01",
  "2015-01-03",
  c("T2M_MAX", "T2M", "T2M_MIN", "PRECTOTCORR", "RH2M")
)
celda_a <- auditoria_serie[auditoria_serie$cell_id == "celda_a", ]
celda_b <- auditoria_serie[auditoria_serie$cell_id == "celda_b", ]
celda_c <- auditoria_serie[auditoria_serie$cell_id == "celda_c", ]
stopifnot(
  celda_a$observaciones == 3L,
  celda_a$dias_unicos == 2L,
  celda_a$duplicados == 1L,
  celda_a$dias_faltantes == 1L,
  celda_a$interrupciones == 1L,
  celda_a$max_dias_consecutivos_faltantes == 1L,
  celda_a$invalidos_T2M_MAX == 1L,
  celda_b$cobertura_pct == 100,
  celda_b$duplicados == 0L,
  celda_b$dias_faltantes == 0L,
  celda_c$precipitacion_negativa == 1L,
  celda_c$humedad_fuera_0_100 == 1L,
  celda_c$orden_temperatura_invalido == 1L
)

cat("Pruebas de ventanas temporales: OK\n")
