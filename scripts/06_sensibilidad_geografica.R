suppressPackageStartupMessages({
  library(data.table)
  library(fixest)
})

root <- normalizePath(".", winslash = "/", mustWork = TRUE)
bases_dir <- file.path(root, "bases")
tablas_dir <- file.path(root, "resultados", "tablas")
source(file.path(bases_dir, "funciones_ventanas.R"), local = TRUE)

media_valida <- function(x) {
  x <- x[is.finite(x)]
  if (length(x) == 0L) NA_real_ else mean(x)
}

sd_valida <- function(x) {
  x <- x[is.finite(x)]
  if (length(x) < 2L) NA_real_ else stats::sd(x)
}

percentil_valido <- function(x, p) {
  x <- x[is.finite(x)]
  if (length(x) == 0L) {
    NA_real_
  } else {
    unname(stats::quantile(x, probs = p, names = FALSE, type = 7))
  }
}

zscore <- function(x) {
  validos <- is.finite(x)
  salida <- rep(NA_real_, length(x))
  if (sum(validos) < 2L) {
    return(salida)
  }
  promedio <- mean(x[validos])
  desviacion <- stats::sd(x[validos])
  if (!is.finite(desviacion) || desviacion == 0) {
    return(salida)
  }
  salida[validos] <- (x[validos] - promedio) / desviacion
  salida
}

etiqueta_factor <- function(x, mapa, niveles) {
  x <- as.character(x)
  codigos <- names(mapa)
  usa_codigos <- any(x %in% codigos, na.rm = TRUE)
  if (usa_codigos) {
    x <- unname(mapa[x])
  }
  factor(x, levels = niveles)
}

estandarizar_codigo <- function(x, ancho) {
  x <- trimws(as.character(x))
  x <- sub("\\.0+$", "", x)
  x[!is.na(x) & x == ""] <- NA_character_
  validos <- !is.na(x)
  if (any(validos)) {
    x[validos] <- sprintf(paste0("%0", ancho, "d"), as.integer(x[validos]))
  }
  x
}

cat("== SENSIBILIDAD GEOGRAFICA ISSUE 2 ==\n")

base <- as.data.table(readRDS(file.path(bases_dir, "base_maestra_bachillerato.rds")))
if (nrow(base) != 37028L) {
  stop("La base maestra no tiene 37.028 filas.", call. = FALSE)
}
base[, id_fila := .I]
if (!all(is.finite(base$fex_inev) & base$fex_inev > 0)) {
  stop("fex_inev no es finito y positivo en toda la muestra.", call. = FALSE)
}

clima <- as.data.table(readRDS(file.path(bases_dir, "clima_nasa_diario_nodos.rds")))
if (!inherits(clima$YYYYMMDD, "Date")) {
  fecha_texto <- as.character(clima$YYYYMMDD)
  fecha_compacta <- !is.na(fecha_texto) & grepl("^\\d{8}$", fecha_texto)
  fecha <- as.Date(fecha_texto)
  fecha[fecha_compacta] <- as.Date(fecha_texto[fecha_compacta], "%Y%m%d")
  clima[, fecha := fecha]
} else {
  clima[, fecha := as.Date(YYYYMMDD)]
}
for (variable in c("T2M_MAX", "T2M", "T2M_MIN", "PRECTOTCORR", "RH2M")) {
  clima[, (variable) := suppressWarnings(as.numeric(get(variable)))]
  clima[get(variable) == -999, (variable) := NA_real_]
}
clima <- clima[fecha >= as.Date("2015-01-01") & fecha <= as.Date("2025-12-31")]
clima[, mmdd := as.integer(format(fecha, "%m%d"))]
setkey(clima, cell_id, fecha)

if (anyDuplicated(clima, by = c("cell_id", "fecha"))) {
  stop("El clima diario tiene duplicados por cell_id y fecha.", call. = FALSE)
}

ventanas_existentes <- as.data.table(readRDS(file.path(bases_dir, "clima_ventanas_nodos.rds")))

fechas_aplicacion <- data.table::fread(
  file.path(root, "data", "fechas_aplicacion_sest.csv"),
  encoding = "UTF-8"
)
fechas_aplicacion[, `:=`(
  fecha_inicio = as.Date(fecha_inicio),
  fecha_fin = as.Date(fecha_fin),
  estatus = tolower(estatus)
)]

inicio_regimen <- data.table::CJ(
  ciclo = c("2021-2022", "2022-2023", "2023-2024", "2024-2025"),
  regimen = c("Costa-Galapagos", "Sierra-Amazonia")
)
inicio_regimen[, fecha_inicio_lectivo := as.Date(
  data.table::fcase(
    regimen == "Costa-Galapagos" & ciclo == "2021-2022", "2021-05-01",
    regimen == "Costa-Galapagos" & ciclo == "2022-2023", "2022-05-01",
    regimen == "Costa-Galapagos" & ciclo == "2023-2024", "2023-05-01",
    regimen == "Costa-Galapagos" & ciclo == "2024-2025", "2024-05-01",
    regimen == "Sierra-Amazonia", paste0(
      as.integer(substr(ciclo, 1, 4)), "-09-01"
    ),
    default = NA_character_
  )
)]

aplicaciones <- vector("list", nrow(fechas_aplicacion))
for (i in seq_len(nrow(fechas_aplicacion))) {
  aplicacion <- fechas_aplicacion[i]
  inicio_lectivo <- inicio_regimen[
    ciclo == aplicacion$ciclo & regimen == aplicacion$regimen,
    fecha_inicio_lectivo
  ]
  ventanas <- construir_ventanas_aplicacion(
    ciclo = aplicacion$ciclo,
    regimen = aplicacion$regimen,
    fecha_inicio_lectivo = inicio_lectivo,
    fecha_inicio_evaluacion = aplicacion$fecha_inicio,
    fecha_fin_evaluacion = aplicacion$fecha_fin,
    estatus_aplicacion = aplicacion$estatus,
    fuente_aplicacion = aplicacion$fuente
  )
  lectivo <- ventanas[ventanas$ventana == "lectivo", ]
  aplicaciones[[i]] <- data.table::data.table(
    ciclo = aplicacion$ciclo,
    regimen = aplicacion$regimen,
    es_regeva = ifelse(aplicacion$regimen == "Costa-Galapagos", "1", "2"),
    fecha_inicio_lectivo = lectivo$fecha_inicio,
    fecha_fin_lectivo = lectivo$fecha_fin,
    mmdd_inicio = as.integer(format(lectivo$fecha_inicio, "%m%d")),
    mmdd_fin = as.integer(format(lectivo$fecha_fin, "%m%d")),
    estatus = aplicacion$estatus,
    fuente = aplicacion$fuente
  )
}
aplicaciones <- data.table::rbindlist(aplicaciones)

celdas <- sort(unique(clima$cell_id))
clima_por_celda <- split(clima, by = "cell_id", keep.by = TRUE)
superficie <- vector("list", nrow(aplicaciones) * length(celdas))
posicion <- 1L

for (i in seq_len(nrow(aplicaciones))) {
  aplicacion <- aplicaciones[i]
  for (celda in celdas) {
    datos_celda <- clima_por_celda[[celda]]
    observado <- datos_celda[
      fecha >= aplicacion$fecha_inicio_lectivo &
        fecha <= aplicacion$fecha_fin_lectivo
    ]
    historico <- datos_celda[
      (aplicacion$mmdd_inicio <= aplicacion$mmdd_fin &
        mmdd >= aplicacion$mmdd_inicio & mmdd <= aplicacion$mmdd_fin) |
        (aplicacion$mmdd_inicio > aplicacion$mmdd_fin &
          (mmdd >= aplicacion$mmdd_inicio | mmdd <= aplicacion$mmdd_fin))
    ]
    validar_cobertura_ventana(
      fecha_inicio = aplicacion$fecha_inicio_lectivo,
      fecha_fin = aplicacion$fecha_fin_lectivo,
      datos = observado,
      variables = c("T2M_MAX", "T2M", "T2M_MIN", "PRECTOTCORR", "RH2M"),
      contexto = paste(aplicacion$ciclo, aplicacion$regimen, celda, sep = " / ")
    )
    tmax_media <- media_valida(observado$T2M_MAX)
    hist_mean_tmax <- media_valida(historico$T2M_MAX)
    p90_tmax <- percentil_valido(historico$T2M_MAX, 0.90)
    superficie[[posicion]] <- data.table::data.table(
      cell_id = celda,
      ciclo = aplicacion$ciclo,
      es_regeva = aplicacion$es_regeva,
      n_dias_lectivo = nrow(observado),
      n_dias_tmax_validos_lectivo = sum(is.finite(observado$T2M_MAX)),
      tmax_media_lectivo = tmax_media,
      prec_media_lectivo = media_valida(observado$PRECTOTCORR),
      rh_media_lectivo = media_valida(observado$RH2M),
      hist_mean_tmax_win_lectivo = hist_mean_tmax,
      p90_tmax_lectivo = p90_tmax,
      anom_tmax_lectivo = tmax_media - hist_mean_tmax,
      dias_gt_p90_lectivo = sum(
        is.finite(observado$T2M_MAX) & observado$T2M_MAX > p90_tmax
      )
    )
    posicion <- posicion + 1L
  }
}
superficie <- data.table::rbindlist(superficie)
if (anyDuplicated(superficie, by = c("cell_id", "ciclo", "es_regeva"))) {
  stop("La superficie completa tiene llaves duplicadas.", call. = FALSE)
}
if (nrow(superficie) != length(celdas) * nrow(aplicaciones)) {
  stop("La superficie completa no cubre todas las celdas y aplicaciones.", call. = FALSE)
}

comparacion <- merge(
  superficie[, .(
    cell_id, ciclo, es_regeva, anom_tmax_lectivo, dias_gt_p90_lectivo,
    prec_media_lectivo, rh_media_lectivo, n_dias_lectivo
  )],
  ventanas_existentes[, .(
    cell_id, ciclo, es_regeva, anom_tmax_lectivo, dias_gt_p90_lectivo,
    prec_media_lectivo, rh_media_lectivo, n_dias_lectivo
  )],
  by = c("cell_id", "ciclo", "es_regeva"),
  suffixes = c("_nuevo", "_previo"),
  all = FALSE,
  sort = FALSE
)
if (nrow(comparacion) != nrow(ventanas_existentes)) {
  stop("La superficie no reproduce todas las filas de clima_ventanas_nodos.", call. = FALSE)
}
for (variable in c(
  "anom_tmax_lectivo", "dias_gt_p90_lectivo", "prec_media_lectivo",
  "rh_media_lectivo", "n_dias_lectivo"
)) {
  diferencia <- max(abs(
    comparacion[[paste0(variable, "_nuevo")]] -
      comparacion[[paste0(variable, "_previo")]]
  ), na.rm = TRUE)
  cat("Max |dif| ", variable, " = ", format(diferencia, scientific = TRUE), "\n", sep = "")
  if (!is.finite(diferencia) || diferencia > 1e-7) {
    stop("La superficie completa no reproduce ", variable, ".", call. = FALSE)
  }
}

establecimientos <- data.table::fread(
  file.path(bases_dir, "establecimientos_educativos.csv"),
  sep = ",",
  colClasses = "character",
  na.strings = c("", "NA"),
  showProgress = FALSE
)
establecimientos[, `:=`(
  X_num = suppressWarnings(as.numeric(X)),
  Y_num = suppressWarnings(as.numeric(Y))
)]
radio_tierra <- 6378137
establecimientos[, `:=`(
  lon = X_num * 180 / (pi * radio_tierra),
  lat = (180 / pi) * (2 * atan(exp(Y_num / radio_tierra)) - pi / 2),
  dpa_cant = estandarizar_codigo(DPA_CANTON, 4)
)]
if (!requireNamespace("geosphere", quietly = TRUE)) {
  stop("Se requiere geosphere para la asignación cantonal e IDW.", call. = FALSE)
}
nodos <- unique(clima[, .(cell_id, lon_grid, lat_grid)])
if (nrow(nodos) != 64L) {
  stop("El número de nodos climáticos no es 64.", call. = FALSE)
}
matriz_nodos <- as.matrix(nodos[, .(lon_grid, lat_grid)])
centroides_canton <- establecimientos[
  !is.na(dpa_cant) & is.finite(lon) & is.finite(lat),
  .(lon = stats::median(lon), lat = stats::median(lat)),
  by = "dpa_cant"
]
faltantes_canton <- setdiff(unique(base$dpa_cant), centroides_canton$dpa_cant)
if (length(faltantes_canton) > 0L) {
  catalogo <- data.table::as.data.table(
    readRDS(file.path(bases_dir, "catalogo_escuelas_geo.rds"))
  )
  catalogo[, id_cant := as.character(id_cant)]
  fallback_catalogo <- catalogo[
    id_cant %in% faltantes_canton & is.finite(lon) & is.finite(lat),
    .(lon = stats::median(lon), lat = stats::median(lat)),
    by = .(dpa_cant = id_cant)
  ]
  centroides_canton <- data.table::rbindlist(
    list(centroides_canton, fallback_catalogo),
    use.names = TRUE,
    fill = TRUE
  )
}
faltantes_canton <- setdiff(unique(base$dpa_cant), centroides_canton$dpa_cant)
if (length(faltantes_canton) > 0L) {
  fallback_base <- base[
    dpa_cant %in% faltantes_canton & is.finite(lon) & is.finite(lat),
    .(lon = stats::median(lon), lat = stats::median(lat)),
    by = "dpa_cant"
  ]
  centroides_canton <- data.table::rbindlist(
    list(centroides_canton, fallback_base),
    use.names = TRUE,
    fill = TRUE
  )
}
if (length(setdiff(unique(base$dpa_cant), centroides_canton$dpa_cant)) > 0L) {
  stop("Hay cantones sin coordenadas para la asignación cantonal.", call. = FALSE)
}
centroides_canton[, c("cell_id_canton", "distancia_nodo_km_canton") := {
  distancias <- geosphere::distHaversine(
    c(lon, lat),
    matriz_nodos
  ) / 1000
  orden <- which.min(distancias)
  list(nodos$cell_id[orden], distancias[orden])
}, by = "dpa_cant"]

base[centroides_canton, on = "dpa_cant", `:=`(
  cell_id_canton = i.cell_id_canton,
  distancia_nodo_km_canton = i.distancia_nodo_km_canton
)]
if (anyNA(base$cell_id_canton)) {
  stop("Hay estudiantes sin celda cantonal.", call. = FALSE)
}

base[superficie, on = .(cell_id, ciclo, es_regeva), `:=`(
  anom_tmax_superficie = i.anom_tmax_lectivo,
  dias_gt_p90_superficie = i.dias_gt_p90_lectivo,
  prec_media_superficie = i.prec_media_lectivo,
  rh_media_superficie = i.rh_media_lectivo
)]
if (anyNA(base$anom_tmax_superficie) || anyNA(base$dias_gt_p90_superficie)) {
  stop("La superficie no cubre la asignación base.", call. = FALSE)
}
diferencia_base <- max(abs(base$anom_tmax_lectivo - base$anom_tmax_superficie))
cat("Max |dif| anom base vs superficie = ", format(diferencia_base, scientific = TRUE), "\n", sep = "")
if (!is.finite(diferencia_base) || diferencia_base > 1e-7) {
  stop("La superficie no reproduce la exposición base.", call. = FALSE)
}

base[superficie, on = .(cell_id_canton = cell_id, ciclo, es_regeva), `:=`(
  anom_tmax_canton = i.anom_tmax_lectivo,
  dias_gt_p90_canton = i.dias_gt_p90_lectivo,
  prec_media_canton = i.prec_media_lectivo,
  rh_media_canton = i.rh_media_lectivo
)]
if (anyNA(base$anom_tmax_canton) || anyNA(base$dias_gt_p90_canton)) {
  stop("La asignación cantonal tiene exposiciones faltantes.", call. = FALSE)
}

puntos <- unique(base[, .(lon, lat)])
puntos[, punto_id := .I]
base[puntos, on = .(lon, lat), punto_id := i.punto_id]
if (any(!is.finite(puntos$lon)) || any(!is.finite(puntos$lat))) {
  stop("Hay puntos geográficos no finitos.", call. = FALSE)
}
pesos_idw <- vector("list", nrow(puntos))
for (i in seq_len(nrow(puntos))) {
  punto <- puntos[i]
  distancias <- geosphere::distHaversine(
    c(punto$lon, punto$lat),
    as.matrix(nodos[, .(lon_grid, lat_grid)])
  ) / 1000
  orden <- order(distancias)[seq_len(4L)]
  pesos <- 1 / (distancias[orden] + 1e-6)^2
  pesos <- pesos / sum(pesos)
  pesos_idw[[i]] <- data.table::data.table(
    punto_id = punto$punto_id,
    cell_id = nodos$cell_id[orden],
    peso = pesos,
    distancia_km = distancias[orden],
    orden = seq_along(orden)
  )
}
pesos_idw <- data.table::rbindlist(pesos_idw)

idw_largo <- merge(
  pesos_idw,
  base[, .(id_fila, punto_id, ciclo, es_regeva, cell_id_base = cell_id)],
  by = "punto_id",
  allow.cartesian = TRUE,
  sort = FALSE
)
idw_largo <- merge(
  idw_largo,
  superficie[, .(
    cell_id, ciclo, es_regeva, anom_tmax_lectivo, dias_gt_p90_lectivo,
    prec_media_lectivo, rh_media_lectivo, tmax_media_lectivo
  )],
  by = c("cell_id", "ciclo", "es_regeva"),
  all.x = TRUE,
  sort = FALSE
)
if (anyNA(idw_largo$anom_tmax_lectivo) || anyNA(idw_largo$dias_gt_p90_lectivo)) {
  stop("La asignación IDW tiene exposiciones faltantes.", call. = FALSE)
}
idw_alt <- idw_largo[, .(
  anom_tmax_idw = sum(peso * anom_tmax_lectivo),
  dias_gt_p90_idw = sum(peso * dias_gt_p90_lectivo),
  prec_media_idw = sum(peso * prec_media_lectivo),
  rh_media_idw = sum(peso * rh_media_lectivo),
  tmax_media_idw = sum(peso * tmax_media_lectivo),
  peso_celda_base = sum(peso[cell_id == cell_id_base]),
  n_vecinos = .N
), by = "id_fila"]
base[idw_alt, on = "id_fila", `:=`(
  anom_tmax_idw = i.anom_tmax_idw,
  dias_gt_p90_idw = i.dias_gt_p90_idw,
  prec_media_idw = i.prec_media_idw,
  rh_media_idw = i.rh_media_idw,
  tmax_media_idw = i.tmax_media_idw,
  peso_celda_base = i.peso_celda_base,
  n_vecinos = i.n_vecinos
)]
if (anyNA(base$anom_tmax_idw) || anyNA(base$dias_gt_p90_idw)) {
  stop("La asignación IDW tiene exposiciones faltantes en la base.", call. = FALSE)
}
if (any(base$n_vecinos != 4L)) {
  stop("La asignación IDW no usa exactamente 4 vecinos.", call. = FALSE)
}

datos <- data.table::copy(base)
datos[, sostenimiento_codigo := as.character(sostenimiento)]
niveles_sostenimiento <- c("Particular", "Municipal", "Fiscomisional", "Fiscal")
datos[, sostenimiento := etiqueta_factor(
  sostenimiento_codigo,
  c(
    "1" = "Particular", "2" = "Municipal",
    "3" = "Fiscomisional", "4" = "Fiscal"
  ),
  niveles_sostenimiento
)]
niveles_sexo <- c("Mujer", "Hombre")
niveles_area <- c("Rural", "Urbana")
datos[, tp_sexo := etiqueta_factor(
  tp_sexo, c("1" = "Mujer", "2" = "Hombre"), niveles_sexo
)]
datos[, tp_area := etiqueta_factor(
  tp_area, c("1" = "Rural", "2" = "Urbana"), niveles_area
)]
datos[, `:=`(
  regimen = factor(regimen, levels = c("Costa-Galapagos", "Sierra-Amazonia")),
  ciclo = factor(ciclo, levels = sort(unique(as.character(ciclo)))),
  cell_id = factor(cell_id),
  dpa_prov = factor(dpa_prov),
  dpa_cant = factor(dpa_cant),
  amie_norm = factor(amie_norm)
)]
datos[, ciclo_regimen := interaction(ciclo, regimen, sep = "_", drop = TRUE)]
datos[, z_inev_ciclo := zscore(inev), by = "ciclo"]
datos[, dias_p90_10_lectivo := dias_gt_p90_lectivo / 10]

if (any(!is.finite(datos$z_inev_ciclo))) {
  stop("z_inev_ciclo tiene valores no finitos.", call. = FALSE)
}

formula_controles <- paste(
  c("tp_sexo", "edad", "I(edad^2)", "tp_area", "sostenimiento"),
  collapse = " + "
)
formula_clima <- "prec_media_lectivo + I(prec_media_lectivo^2) + rh_media_lectivo"
formula_m4 <- function(exposicion) {
  paste(exposicion, formula_controles, formula_clima, sep = " + ")
}
formula_modelo <- function(exposicion) {
  stats::as.formula(paste(
    "z_inev_ciclo ~", formula_m4(exposicion),
    "| cell_id + ciclo_regimen"
  ))
}

preparar_asignacion <- function(asignacion) {
  salida <- data.table::copy(datos)
  if (asignacion == "Cantonal") {
    salida[, `:=`(
      anom_tmax_lectivo = anom_tmax_canton,
      dias_gt_p90_lectivo = dias_gt_p90_canton,
      prec_media_lectivo = prec_media_canton,
      rh_media_lectivo = rh_media_canton
    )]
  } else if (asignacion == "IDW-4") {
    salida[, `:=`(
      anom_tmax_lectivo = anom_tmax_idw,
      dias_gt_p90_lectivo = dias_gt_p90_idw,
      prec_media_lectivo = prec_media_idw,
      rh_media_lectivo = rh_media_idw
    )]
  }
  salida[, dias_p90_10_lectivo := dias_gt_p90_lectivo / 10]
  salida
}

ajustar_modelo <- function(datos_asignacion, exposicion, especificacion) {
  pesos <- if (especificacion == "M5") stats::as.formula("~fex_inev") else NULL
  ajuste <- fixest::feols(
    formula_modelo(exposicion),
    data = datos_asignacion,
    cluster = ~cell_id,
    weights = pesos
  )
  if (stats::nobs(ajuste) != nrow(datos_asignacion)) {
    stop(
      "El modelo ", especificacion, " de ", exposicion,
      " cambió el tamaño de muestra.", call. = FALSE
    )
  }
  coeficientes <- summary(ajuste)$coeftable
  if (!exposicion %in% rownames(coeficientes)) {
    stop("No se encontró el coeficiente ", exposicion, ".", call. = FALSE)
  }
  fila <- coeficientes[exposicion, ]
  estimacion <- as.numeric(fila[["Estimate"]])
  error_estandar <- as.numeric(fila[["Std. Error"]])
  estadistico <- as.numeric(fila[["t value"]])
  p_valor <- as.numeric(fila[["Pr(>|t|)"]])
  data.table::data.table(
    asignacion = NA_character_,
    exposicion = exposicion,
    especificacion = especificacion,
    estimate = estimacion,
    std.error = error_estandar,
    statistic = estadistico,
    p.value = p_valor,
    conf.low = estimacion - stats::qnorm(0.975) * error_estandar,
    conf.high = estimacion + stats::qnorm(0.975) * error_estandar,
    N = stats::nobs(ajuste),
    n_clusters = data.table::uniqueN(datos_asignacion$cell_id)
  )
}

modelos <- list()
resultados <- list()
for (asignacion in c("Base", "Cantonal", "IDW-4")) {
  datos_asignacion <- preparar_asignacion(asignacion)
  for (exposicion in c("anom_tmax_lectivo", "dias_p90_10_lectivo")) {
    for (especificacion in c("M4", "M5")) {
      id <- paste(asignacion, exposicion, especificacion, sep = " | ")
      ajuste <- ajustar_modelo(datos_asignacion, exposicion, especificacion)
      ajuste[, asignacion := ..asignacion]
      modelos[[id]] <- ajuste
      resultados[[id]] <- ajuste
    }
  }
}
resultados <- data.table::rbindlist(resultados)
data.table::setcolorder(resultados, c(
  "asignacion", "exposicion", "especificacion", "estimate", "std.error",
  "statistic", "p.value", "conf.low", "conf.high", "N", "n_clusters"
))
data.table::setorder(resultados, exposicion, especificacion, asignacion)

esperado <- data.table::fread(
  file.path(tablas_dir, "modelos_principales_manuscrito.csv")
)
comparaciones_base <- list()
for (especificacion in c("M4", "M5")) {
  for (exposicion in c("anom_tmax_lectivo", "dias_p90_10_lectivo")) {
    id_esperado <- paste0(
      "A_", ifelse(exposicion == "anom_tmax_lectivo", "anom_tmax", "dias_p90"),
      "_", ifelse(especificacion == "M5", "M5_ponderado", "M4")
    )
    exp_actual <- exposicion
    esp_actual <- especificacion
    fila_esperada <- esperado[model_id == id_esperado & term == exp_actual]
    fila_actual <- resultados[
      asignacion == "Base" & exposicion == exp_actual &
        especificacion == esp_actual
    ]
    if (nrow(fila_esperada) != 1L || nrow(fila_actual) != 1L) {
      stop("No se pudo comparar la línea base ", id_esperado, ".", call. = FALSE)
    }
    comparaciones_base[[id_esperado]] <- data.table::data.table(
      model_id = id_esperado,
      dif_estimate = abs(fila_actual$estimate - fila_esperada$estimate),
      dif_std_error = abs(fila_actual$std.error - fila_esperada$std.error),
      dif_p_value = abs(fila_actual$p.value - fila_esperada$p.value)
    )
  }
}
comparaciones_base <- data.table::rbindlist(comparaciones_base)
print(comparaciones_base)
if (any(
  comparaciones_base$dif_estimate > 1e-8 |
    comparaciones_base$dif_std_error > 1e-8 |
    comparaciones_base$dif_p_value > 1e-8
)) {
  stop("La línea base no reproduce los modelos principales guardados.", call. = FALSE)
}
cat("Linea base reproducida: OK\n")

diagnostico <- list()
datos_base <- preparar_asignacion("Base")
for (asignacion in c("Base", "Cantonal", "IDW-4")) {
  datos_asignacion <- preparar_asignacion(asignacion)
  for (exposicion in c("anom_tmax_lectivo", "dias_p90_10_lectivo")) {
    datos_asignacion[, exposicion_actual := get(exposicion)]
    datos_asignacion[, exposicion_base := datos_base[[exposicion]]]
    sd_original <- sd_valida(datos_asignacion$exposicion_actual)
    ajuste_fe <- fixest::feols(
      stats::as.formula("exposicion_actual ~ 1 | cell_id + ciclo_regimen"),
      data = datos_asignacion
    )
    datos_asignacion[, residuo_fe := stats::residuals(ajuste_fe)]
    ajuste_m4_exposicion <- fixest::feols(
      stats::as.formula(paste(
        "exposicion_actual ~", formula_controles, "+", formula_clima,
        "| cell_id + ciclo_regimen"
      )),
      data = datos_asignacion
    )
    datos_asignacion[, residuo_m4 := stats::residuals(ajuste_m4_exposicion)]
    variacion_celda <- datos_asignacion[, .(
      sd_exposicion = sd_valida(exposicion_actual),
      sd_residuo_fe = sd_valida(residuo_fe),
      sd_residuo_m4 = sd_valida(residuo_m4)
    ), by = "cell_id"]
    celdas_total <- nrow(variacion_celda)
    celdas_var_exp <- sum(
      is.finite(variacion_celda$sd_exposicion) &
        variacion_celda$sd_exposicion > sqrt(.Machine$double.eps)
    )
    celdas_var_fe <- sum(
      is.finite(variacion_celda$sd_residuo_fe) &
        variacion_celda$sd_residuo_fe > sqrt(.Machine$double.eps)
    )
    celdas_var_m4 <- sum(
      is.finite(variacion_celda$sd_residuo_m4) &
        variacion_celda$sd_residuo_m4 > sqrt(.Machine$double.eps)
    )
    cantones_por_celda <- datos_asignacion[, .(
      n_cantones = data.table::uniqueN(dpa_cant)
    ), by = "cell_id"]
    celdas_multi_canton <- cantones_por_celda[n_cantones > 1L, .N]
    estudiantes_multi_canton <- datos_asignacion[
      cantones_por_celda[n_cantones > 1L, .(cell_id)],
      on = "cell_id",
      .N
    ]
    base_exp <- if (exposicion == "anom_tmax_lectivo") {
      "anom_tmax_lectivo"
    } else {
      "dias_p90_10_lectivo"
    }
    alt_exp <- if (asignacion == "Cantonal") {
      if (exposicion == "anom_tmax_lectivo") "anom_tmax_canton" else "dias_gt_p90_canton / 10"
    } else if (asignacion == "IDW-4") {
      if (exposicion == "anom_tmax_lectivo") "anom_tmax_idw" else "dias_gt_p90_idw / 10"
    } else {
      base_exp
    }
    if (asignacion == "Cantonal") {
      valor_alt <- if (exposicion == "anom_tmax_lectivo") {
        datos_asignacion$anom_tmax_canton
      } else {
        datos_asignacion$dias_gt_p90_canton / 10
      }
      share_misma_celda <- mean(datos_asignacion$cell_id_canton ==
        as.character(datos_asignacion$cell_id))
      n_celdas_alt <- data.table::uniqueN(datos_asignacion$cell_id_canton)
      mean_peso_base <- NA_real_
    } else if (asignacion == "IDW-4") {
      valor_alt <- if (exposicion == "anom_tmax_lectivo") {
        datos_asignacion$anom_tmax_idw
      } else {
        datos_asignacion$dias_gt_p90_idw / 10
      }
      share_misma_celda <- NA_real_
      n_celdas_alt <- NA_integer_
      mean_peso_base <- mean(datos_asignacion$peso_celda_base, na.rm = TRUE)
    } else {
      valor_alt <- datos_asignacion$exposicion_actual
      share_misma_celda <- 1
      n_celdas_alt <- data.table::uniqueN(datos_asignacion$cell_id)
      mean_peso_base <- NA_real_
    }
    diagnostico[[paste(asignacion, exposicion, sep = " | ")]] <-
      data.table::data.table(
        asignacion = asignacion,
        exposicion = exposicion,
        sd_original = sd_original,
        sd_residuo_fe = sd_valida(datos_asignacion$residuo_fe),
        sd_residuo_m4 = sd_valida(datos_asignacion$residuo_m4),
        celdas_total = celdas_total,
        celdas_con_variacion_exp = celdas_var_exp,
        celdas_con_variacion_fe = celdas_var_fe,
        celdas_con_variacion_m4 = celdas_var_m4,
        prop_celdas_con_variacion_fe = celdas_var_fe / celdas_total,
        prop_celdas_con_variacion_m4 = celdas_var_m4 / celdas_total,
        celdas_multi_canton = celdas_multi_canton,
        prop_estudiantes_multi_canton = estudiantes_multi_canton / nrow(datos_asignacion),
        cor_base_alt = stats::cor(
          datos_asignacion$exposicion_base,
          valor_alt,
          use = "complete.obs"
        ),
        mean_abs_diff = mean(abs(datos_asignacion$exposicion_base - valor_alt)),
        max_abs_diff = max(abs(datos_asignacion$exposicion_base - valor_alt)),
        share_misma_celda = share_misma_celda,
        n_celdas_alt = n_celdas_alt,
        mean_peso_celda_base = mean_peso_base,
        mean_dist_centroide_km = if (asignacion == "Cantonal") {
          mean(datos_asignacion$distancia_nodo_km_canton, na.rm = TRUE)
        } else {
          NA_real_
        }
      )
  }
}
diagnostico <- data.table::rbindlist(diagnostico)
data.table::setorder(diagnostico, exposicion, asignacion)

data.table::fwrite(
  resultados,
  file.path(tablas_dir, "sensibilidad_geografica_issue2.csv"),
  na = "NA"
)
data.table::fwrite(
  diagnostico,
  file.path(tablas_dir, "sensibilidad_geografica_issue2_diagnostico.csv"),
  na = "NA"
)
saveRDS(
  list(
    resultados = resultados,
    diagnostico = diagnostico,
    superficie = superficie,
    pesos_idw = pesos_idw,
    comparaciones_base = comparaciones_base,
    modelos = modelos
  ),
  file.path(root, "resultados", "sensibilidad_geografica_issue2.rds")
)

cat("\nResultados de sensibilidad geografica:\n")
print(resultados)
cat("\nDiagnostico de variacion residual:\n")
print(diagnostico)
cat("\nArchivos guardados:\n")
cat(file.path(tablas_dir, "sensibilidad_geografica_issue2.csv"), "\n")
cat(file.path(tablas_dir, "sensibilidad_geografica_issue2_diagnostico.csv"), "\n")
cat(file.path(root, "resultados", "sensibilidad_geografica_issue2.rds"), "\n")
cat("\n== FIN ==\n")
