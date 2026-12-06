#!/usr/bin/env Rscript

if (!requireNamespace("data.table", quietly = TRUE)) {
  stop(
    "Falta el paquete data.table. Instálelo con install.packages('data.table').",
    call. = FALSE
  )
}

find_project_root <- function() {
  argumentos <- commandArgs(trailingOnly = FALSE)
  argumento_archivo <- grep("^--file=", argumentos, value = TRUE)
  archivo_script <- if (length(argumento_archivo) > 0) {
    sub("^--file=", "", argumento_archivo[1])
  } else {
    NA_character_
  }
  inicio <- if (length(archivo_script) > 0 && !is.na(archivo_script[1])) {
    dirname(normalizePath(archivo_script, winslash = "/", mustWork = TRUE))
  } else {
    normalizePath(getwd(), winslash = "/", mustWork = TRUE)
  }
  candidato <- inicio
  repeat {
    if (file.exists(file.path(candidato, "bases", "base_maestra_bachillerato.rds"))) {
      return(candidato)
    }
    padre <- dirname(candidato)
    if (identical(padre, candidato)) {
      break
    }
    candidato <- padre
  }
  stop(
    "No se encontró la raíz del proyecto con ",
    "bases/base_maestra_bachillerato.rds.",
    call. = FALSE
  )
}

main <- function() {
  raiz <- find_project_root()
  dir_resultados <- file.path(raiz, "resultados")
  dir_tablas <- file.path(dir_resultados, "tablas")
  dir_figuras <- file.path(dir_resultados, "figuras")
  for (directorio in c(dir_tablas, dir_figuras)) {
    if (!dir.exists(directorio) &&
        !dir.create(directorio, recursive = TRUE, showWarnings = FALSE)) {
      stop("No se pudo crear el directorio ", directorio, call. = FALSE)
    }
  }

  archivo_base <- file.path(raiz, "bases", "base_maestra_bachillerato.rds")
  archivo_clima <- file.path(raiz, "bases", "clima_nasa_diario_nodos.rds")
  archivo_modelos <- file.path(dir_tablas, "tabla1_principal.csv")
  archivo_modelos_materias <- file.path(dir_tablas, "tabla2_regimen_materias.csv")
  archivo_diagnostico <- file.path(
    dir_tablas, "diagnostico_muestra_modelos_principales.csv"
  )
  archivo_wildcluster <- file.path(
    dir_tablas, "inferencia_wildcluster_provincia.csv"
  )
  archivo_diseno <- file.path(dir_tablas, "auditoria_diseno_muestral.csv")
  archivo_variacion_residual <- file.path(
    dir_tablas, "diagnostico_variacion_residual.csv"
  )
  archivo_variacion_grupos <- file.path(
    dir_tablas, "diagnostico_variacion_grupos.csv"
  )
  archivo_variacion_celdas <- file.path(
    dir_tablas, "diagnostico_variacion_celdas.csv"
  )
  archivo_colinealidad <- file.path(
    dir_tablas, "diagnostico_colinealidad.csv"
  )
  for (archivo in c(
    archivo_base, archivo_clima, archivo_modelos, archivo_modelos_materias,
    archivo_diagnostico, archivo_wildcluster, archivo_diseno,
    archivo_variacion_residual, archivo_variacion_grupos,
    archivo_variacion_celdas, archivo_colinealidad
  )) {
    if (!file.exists(archivo)) {
      stop(
        "No se encontró ", basename(archivo), ". Ejecute primero ",
        "bases/02_descarga_clima_nasa.R, bases/03_preparacion_base_maestra.R ",
        "y scripts/04_modelos_econometricos.R, según corresponda.",
        call. = FALSE
      )
    }
  }

  base <- data.table::as.data.table(readRDS(archivo_base))
  clima <- data.table::as.data.table(readRDS(archivo_clima))
  diagnostico_variacion_residual <- data.table::fread(
    archivo_variacion_residual,
    na.strings = c("", "NA")
  )
  diagnostico_variacion_grupos <- data.table::fread(
    archivo_variacion_grupos,
    na.strings = c("", "NA")
  )
  diagnostico_variacion_celdas <- data.table::fread(
    archivo_variacion_celdas,
    na.strings = c("", "NA")
  )
  diagnostico_colinealidad <- data.table::fread(
    archivo_colinealidad,
    na.strings = c("", "NA")
  )
  columnas_base <- c(
    "ciclo", "regimen", "inev", "imat", "ilyl", "icn", "ies",
    "cell_id", "amie_norm", "inev_z_ciclo", "anom_tmax_lectivo",
    "tmax_media_lectivo", "dias_gt_p90_lectivo", "dias_gt_30_lectivo",
    "prec_media_lectivo", "rh_media_lectivo"
  )
  faltantes_base <- setdiff(columnas_base, names(base))
  if (length(faltantes_base) > 0) {
    stop(
      "Faltan columnas en la base maestra: ",
      paste(faltantes_base, collapse = ", "),
      call. = FALSE
    )
  }
  if (!all(c("cell_id", "YYYYMMDD") %in% names(clima))) {
    stop(
      "El archivo diario de NASA POWER debe contener cell_id y YYYYMMDD.",
      call. = FALSE
    )
  }
  variables_numericas <- c(
    "inev", "imat", "ilyl", "icn", "ies", "inev_z_ciclo",
    "anom_tmax_lectivo", "tmax_media_lectivo",
    "dias_gt_p90_lectivo", "dias_gt_30_lectivo",
    "prec_media_lectivo", "rh_media_lectivo"
  )
  for (variable in variables_numericas) {
    base[, (variable) := suppressWarnings(as.numeric(get(variable)))]
  }

  media_valida <- function(x) {
    x <- x[is.finite(x)]
    if (length(x) == 0L) NA_real_ else mean(x)
  }
  sd_valida <- function(x) {
    x <- x[is.finite(x)]
    if (length(x) < 2L) NA_real_ else stats::sd(x)
  }
  porcentaje_valido <- function(x) {
    if (length(x) == 0L) NA_real_ else 100 * mean(is.finite(x))
  }

  puntajes <- c(
    "inev", "imat", "ilyl", "icn", "ies",
    "ifis", "iqui", "ibio", "ihis", "ifil", "ied"
  )
  etiquetas_puntajes <- c(
    inev = "Puntaje global",
    imat = "Matemáticas",
    ilyl = "Lengua y Literatura",
    icn = "Ciencias Naturales",
    ies = "Estudios Sociales",
    ifis = "Física",
    iqui = "Química",
    ibio = "Biología",
    ihis = "Historia",
    ifil = "Filosofía",
    ied = "Educación para la Ciudadanía"
  )
  faltantes_puntajes <- setdiff(puntajes, names(base))
  if (length(faltantes_puntajes) > 0L) {
    stop(
      "Faltan puntajes en la base maestra: ",
      paste(faltantes_puntajes, collapse = ", "),
      call. = FALSE
    )
  }
  ciclos <- sort(unique(as.character(base$ciclo)))
  if (length(ciclos) == 0L || anyNA(ciclos)) {
    stop("La base maestra no contiene ciclos válidos.", call. = FALSE)
  }

  fechas_clima <- as.character(clima$YYYYMMDD)
  fechas <- as.Date(fechas_clima, format = "%Y%m%d")
  formato_iso <- is.na(fechas) & !is.na(fechas_clima)
  fechas[formato_iso] <- as.Date(fechas_clima[formato_iso])
  fechas_validas <- fechas[!is.na(fechas)]
  if (length(fechas_validas) == 0L) {
    stop("No se pudieron leer fechas válidas en el clima diario.", call. = FALSE)
  }

  metadatos <- list(
    n_observaciones = nrow(base),
    n_puntajes_inev = sum(is.finite(base$inev)),
    ciclos = ciclos,
    n_ciclos = length(ciclos),
    n_celdas = data.table::uniqueN(base$cell_id, na.rm = TRUE),
    n_escuelas = data.table::uniqueN(base$amie_norm, na.rm = TRUE),
    n_cantones = data.table::uniqueN(base$dpa_cant, na.rm = TRUE),
    n_provincias = data.table::uniqueN(base$dpa_prov, na.rm = TRUE),
    n_provincias_administrativas = data.table::uniqueN(
      base$dpa_prov[
        !is.na(base$dpa_prov) & as.character(base$dpa_prov) != "90"
      ],
      na.rm = TRUE
    ),
    fecha_clima_inicio = format(min(fechas_validas), "%Y-%m-%d"),
    fecha_clima_fin = format(max(fechas_validas), "%Y-%m-%d"),
    n_nodos_clima = data.table::uniqueN(clima$cell_id, na.rm = TRUE),
    ventanas = c("lectivo", "cierre_3m", "cierre_2m", "placebo_post6m")
  )

  muestra_ciclo_regimen <- base[, .(
    N = .N,
    N_inev = sum(is.finite(inev)),
    inev_media = media_valida(inev),
    inev_sd = sd_valida(inev),
    inev_z_ciclo_media = media_valida(inev_z_ciclo),
    imat_media = media_valida(imat),
    ilyl_media = media_valida(ilyl),
    tmax_media_lectivo = media_valida(tmax_media_lectivo),
    anom_tmax_lectivo = media_valida(anom_tmax_lectivo),
    dias_gt_p90_lectivo = media_valida(dias_gt_p90_lectivo),
    dias_gt_30_lectivo = media_valida(dias_gt_30_lectivo),
    prec_media_lectivo = media_valida(prec_media_lectivo),
    rh_media_lectivo = media_valida(rh_media_lectivo)
  ), by = .(ciclo, regimen)]
  data.table::setorder(muestra_ciclo_regimen, ciclo, regimen)

  disponibilidad_puntajes <- data.table::data.table(
    variable = puntajes,
    etiqueta = unname(etiquetas_puntajes[puntajes]),
    n_observado = vapply(
      puntajes,
      function(variable) sum(is.finite(base[[variable]])),
      integer(1)
    )
  )
  disponibilidad_puntajes[, pct_observado :=
    100 * n_observado / nrow(base)]
  archivo_cobertura_subdominios <- file.path(
    dir_tablas, "cobertura_subdominios.csv"
  )
  archivo_diagnostico_subdominios <- file.path(
    dir_tablas, "diagnostico_subdominios.csv"
  )
  if (!file.exists(archivo_cobertura_subdominios) ||
      !file.exists(archivo_diagnostico_subdominios)) {
    stop(
      "Faltan los diagnósticos de subdominios. Ejecute primero ",
      "scripts/04_modelos_econometricos.R.",
      call. = FALSE
    )
  }
  auditoria_subdominios <- data.table::fread(
    archivo_cobertura_subdominios,
    na.strings = c("", "NA")
  )
  diagnostico_subdominios <- data.table::fread(
    archivo_diagnostico_subdominios,
    na.strings = c("", "NA")
  )
  cobertura_actual <- data.table::rbindlist(lapply(
    puntajes,
    function(variable) {
      base[, .(
        variable = variable,
        validos = sum(is.finite(get(variable))),
        faltantes = sum(!is.finite(get(variable)))
      ), by = .(ciclo = as.character(ciclo))]
    }
  ))
  cobertura_verificada <- merge(
    cobertura_actual,
    auditoria_subdominios[, .(
      variable,
      ciclo,
      validos_auditados = validos,
      faltantes_auditados = faltantes
    )],
    by = c("variable", "ciclo"),
    all = TRUE,
    sort = FALSE
  )
  if (any(
    is.na(cobertura_verificada$validos) |
      is.na(cobertura_verificada$faltantes) |
      is.na(cobertura_verificada$validos_auditados) |
      is.na(cobertura_verificada$faltantes_auditados) |
      cobertura_verificada$validos != cobertura_verificada$validos_auditados |
      cobertura_verificada$faltantes !=
        cobertura_verificada$faltantes_auditados
  )) {
    stop(
      "La auditoría de puntajes no coincide con la base maestra actual; ",
      "vuelva a ejecutar scripts/04_modelos_econometricos.R.",
      call. = FALSE
    )
  }

  variables_cobertura <- c(
    "tmax_media_lectivo", "anom_tmax_lectivo",
    "dias_gt_p90_lectivo", "dias_gt_30_lectivo",
    "prec_media_lectivo", "rh_media_lectivo"
  )
  cobertura <- data.table::data.table(
    variable = c("cell_id", variables_cobertura),
    pct_disponible = c(
      100 * mean(!is.na(base$cell_id) & nzchar(as.character(base$cell_id))),
      vapply(
        variables_cobertura,
        function(variable) porcentaje_valido(base[[variable]]),
        numeric(1)
      )
    )
  )

  modelos <- data.table::fread(archivo_modelos, na.strings = c("", "NA"))
  modelos_requeridos <- c(
    "model_id", "term", "estimate", "std.error", "p.value",
    "N", "r2_within", "n_clusters"
  )
  faltantes_modelos <- setdiff(modelos_requeridos, names(modelos))
  if (length(faltantes_modelos) > 0) {
    stop(
      "La tabla principal no contiene: ",
      paste(faltantes_modelos, collapse = ", "),
      call. = FALSE
    )
  }
  ids_principales <- c(
    "A_anom_tmax_M4", "A_anom_tmax_M5_ponderado",
    "A_dias_p90_M4", "A_dias_p90_M5_ponderado"
  )
  terminos_principales <- c("anom_tmax_lectivo", "dias_p90_10_lectivo")
  modelos_principales <- modelos[
    model_id %in% ids_principales & term %in% terminos_principales,
    ..modelos_requeridos
  ]
  if (nrow(modelos_principales) != length(ids_principales)) {
    stop(
      "Se esperaban las cuatro filas de M4/M5 en tabla1_principal.csv; ",
      "vuelva a ejecutar scripts/04_modelos_econometricos.R.",
      call. = FALSE
    )
  }
  modelos_principales[, `:=`(
    estimate = as.numeric(estimate),
    std.error = as.numeric(std.error),
    p.value = as.numeric(p.value),
    N = as.integer(N),
    r2_within = as.numeric(r2_within),
    n_clusters = as.integer(n_clusters)
  )]
  if (
    any(modelos_principales$N != metadatos$n_observaciones) ||
      any(modelos_principales$n_clusters != metadatos$n_celdas)
  ) {
    stop(
      "Los M4/M5 principales no usan la muestra nacional completa y todas ",
      "las celdas climáticas: N esperado=", metadatos$n_observaciones,
      ", celdas esperadas=", metadatos$n_celdas, ".",
      call. = FALSE
    )
  }
  columnas_estimacion <- c("estimate", "std.error", "p.value")
  if (any(vapply(
    columnas_estimacion,
    function(variable) any(!is.finite(modelos_principales[[variable]])),
    logical(1)
  ))) {
    stop(
      "Hay una especificación principal sin estimación finita en ",
      "tabla1_principal.csv; revise el reporte de modelos antes de generar ",
      "el manuscrito.",
      call. = FALSE
    )
  }
  inferencia_wildcluster <- data.table::fread(
    archivo_wildcluster,
    na.strings = c("", "NA")
  )
  columnas_wildcluster <- c(
    "model_id", "term", "estimate", "std.error", "statistic",
    "df_clusters", "p.value", "N", "n_clusters",
    "bootstrap_repeticiones", "bootstrap", "seed"
  )
  faltantes_wildcluster <- setdiff(
    columnas_wildcluster,
    names(inferencia_wildcluster)
  )
  if (length(faltantes_wildcluster) > 0L) {
    stop(
      "La tabla de wild cluster bootstrap no contiene: ",
      paste(faltantes_wildcluster, collapse = ", "),
      call. = FALSE
    )
  }
  inferencia_wildcluster[, `:=`(
    estimate = as.numeric(estimate),
    std.error = as.numeric(std.error),
    statistic = as.numeric(statistic),
    df_clusters = as.integer(df_clusters),
    p.value = as.numeric(p.value),
    N = as.integer(N),
    n_clusters = as.integer(n_clusters),
    bootstrap_repeticiones = as.integer(bootstrap_repeticiones)
  )]
  modelos_wildcluster_esperados <- c(
    "E_R6_cluster_dpa_prov_anom_tmax",
    "E_R6_cluster_dpa_prov_dias_p90"
  )
  if (
    !setequal(inferencia_wildcluster$model_id, modelos_wildcluster_esperados) ||
      nrow(inferencia_wildcluster) != length(modelos_wildcluster_esperados) ||
      any(inferencia_wildcluster$N != metadatos$n_observaciones) ||
      any(inferencia_wildcluster$n_clusters != metadatos$n_provincias) ||
      any(inferencia_wildcluster$df_clusters !=
        metadatos$n_provincias - 1L) ||
      any(inferencia_wildcluster$bootstrap_repeticiones != 9999L) ||
      any(inferencia_wildcluster$bootstrap !=
        "wild cluster restricted-t, Rademacher") ||
      any(!is.finite(inferencia_wildcluster$estimate)) ||
      any(!is.finite(inferencia_wildcluster$std.error)) ||
      any(!is.finite(inferencia_wildcluster$p.value))
  ) {
    stop(
      "El wild cluster bootstrap provincial no contiene dos resultados válidos ",
      "para la muestra nacional y los ", metadatos$n_provincias,
      " grupos territoriales (", metadatos$n_provincias_administrativas,
      " provincias y el código 90, Zona No Delimitada).",
      call. = FALSE
    )
  }
  inferencia_wildcluster[, model_id_m4 := data.table::fifelse(
    term == "anom_tmax_lectivo",
    "A_anom_tmax_M4",
    "A_dias_p90_M4"
  )]
  coeficientes_m4 <- modelos_principales[
    model_id %in% c("A_anom_tmax_M4", "A_dias_p90_M4"),
    .(model_id, term, estimate)
  ]
  contraste_wildcluster <- merge(
    inferencia_wildcluster[, .(model_id_m4, term, estimate_boot = estimate)],
    coeficientes_m4,
    by.x = c("model_id_m4", "term"),
    by.y = c("model_id", "term"),
    all = TRUE,
    sort = FALSE
  )
  if (
    nrow(contraste_wildcluster) != length(modelos_wildcluster_esperados) ||
      any(!is.finite(contraste_wildcluster$estimate_boot)) ||
      any(!is.finite(contraste_wildcluster$estimate)) ||
      any(abs(
        contraste_wildcluster$estimate_boot -
          contraste_wildcluster$estimate
      ) > 1e-7)
  ) {
    stop(
      "Los coeficientes del bootstrap provincial no reproducen los coeficientes ",
      "M4 de referencia.",
      call. = FALSE
    )
  }
  inferencia_wildcluster[, `:=`(
    ci_inferior = estimate + stats::qt(0.025, df_clusters) * std.error,
    ci_superior = estimate + stats::qt(0.975, df_clusters) * std.error
  )]

  auditoria_diseno_muestral <- data.table::fread(
    archivo_diseno,
    na.strings = c("", "NA")
  )
  columnas_diseno <- c(
    "ciclo", "variables_diseno_microdatos", "ponderadores_publicados",
    "variables_diseno_diccionario"
  )
  faltantes_diseno <- setdiff(columnas_diseno, names(auditoria_diseno_muestral))
  if (length(faltantes_diseno) > 0L) {
    stop(
      "La auditoría de diseño muestral no contiene: ",
      paste(faltantes_diseno, collapse = ", "),
      call. = FALSE
    )
  }
  ciclos_diseno <- c("SEST22", "SEST23", "SEST24", "SEST25")
  hay_diseno_explicito <- any(vapply(
    auditoria_diseno_muestral[, .(
      variables_diseno_microdatos,
      variables_diseno_diccionario
    )],
    function(columna) any(!is.na(columna) & nzchar(trimws(columna))),
    logical(1)
  ))
  pesos_en_cuatro_ciclos <- setequal(
    auditoria_diseno_muestral$ciclo,
    ciclos_diseno
  ) && all(
    !is.na(auditoria_diseno_muestral$ponderadores_publicados) &
      nzchar(trimws(auditoria_diseno_muestral$ponderadores_publicados))
  )
  if (hay_diseno_explicito || !pesos_en_cuatro_ciclos) {
    stop(
      "La auditoría pública del diseño muestral cambió o no identifica ",
      "factores de expansión en los cuatro ciclos; revise la especificación ",
      "de inferencia antes de generar el manuscrito.",
      call. = FALSE
    )
  }
  auditoria_diseno_muestral[, `:=`(
    variables_diseno_microdatos = data.table::fifelse(
      is.na(variables_diseno_microdatos) |
        !nzchar(trimws(variables_diseno_microdatos)),
      "Ninguna identificada",
      as.character(variables_diseno_microdatos)
    ),
    variables_diseno_diccionario = data.table::fifelse(
      is.na(variables_diseno_diccionario) |
        !nzchar(trimws(variables_diseno_diccionario)),
      "Ninguna identificada",
      as.character(variables_diseno_diccionario)
    )
  )]
  modelos_principales[, `:=`(
    ci_inferior = estimate - stats::qnorm(0.975) * std.error,
    ci_superior = estimate + stats::qnorm(0.975) * std.error,
    exposicion = data.table::fifelse(
      term == "anom_tmax_lectivo",
      "Anomalía de temperatura máxima",
      "Días sobre percentil 90 (por 10 días)"
    ),
    especificacion = data.table::fifelse(
      grepl("M5", model_id),
      "Ponderado",
      "Sin ponderar"
    )
  )]
  data.table::setorder(modelos_principales, term, especificacion)

  ids_sensibilidad <- c(
    "A_sens_anom_tmax_pre2021_M4",
    "A_sens_anom_tmax_pre2021_M5_ponderado",
    "A_sens_dias_p90_pre2021_M4",
    "A_sens_dias_p90_pre2021_M5_ponderado"
  )
  terminos_sensibilidad <- c(
    "anom_tmax_pre2021_lectivo", "dias_p90_pre2021_10_lectivo"
  )
  modelos_sensibilidad <- modelos[
    model_id %in% ids_sensibilidad & term %in% terminos_sensibilidad,
    ..modelos_requeridos
  ]
  if (nrow(modelos_sensibilidad) != length(ids_sensibilidad)) {
    stop(
      "Se esperaban las cuatro filas M4/M5 con referencia 2015-2020; ",
      "vuelva a ejecutar scripts/04_modelos_econometricos.R.",
      call. = FALSE
    )
  }
  modelos_sensibilidad[, `:=`(
    estimate = as.numeric(estimate),
    std.error = as.numeric(std.error),
    p.value = as.numeric(p.value),
    N = as.integer(N),
    r2_within = as.numeric(r2_within),
    n_clusters = as.integer(n_clusters)
  )]
  if (any(vapply(
    columnas_estimacion,
    function(variable) any(!is.finite(modelos_sensibilidad[[variable]])),
    logical(1)
  ))) {
    stop(
      "Hay una especificación de sensibilidad sin estimación finita.",
      call. = FALSE
    )
  }
  modelos_sensibilidad[, `:=`(
    ci_inferior = estimate - stats::qnorm(0.975) * std.error,
    ci_superior = estimate + stats::qnorm(0.975) * std.error,
    exposicion = data.table::fifelse(
      term == "anom_tmax_pre2021_lectivo",
      "Anomalía de temperatura máxima",
      "Días sobre percentil 90 (por 10 días)"
    ),
    especificacion = data.table::fifelse(
      grepl("M5", model_id),
      "Ponderado",
      "Sin ponderar"
    ),
    referencia = "2015-2020"
  )]
  data.table::setorder(modelos_sensibilidad, term, especificacion)

  ids_modelos_secundarios <- unlist(lapply(
    c("ifis", "iqui", "ibio", "ihis", "ifil", "ied"),
    function(variable) {
      paste0(
        "B_secundario_", variable, "_",
        c("anom_tmax", "dias_p90")
      )
    }
  ), use.names = FALSE)
  tabla_materias <- data.table::fread(
    archivo_modelos_materias,
    na.strings = c("", "NA")
  )
  modelos_secundarios <- tabla_materias[
    model_id %in% ids_modelos_secundarios &
      term %in% c("anom_tmax_lectivo", "dias_p90_10_lectivo"),
    ..modelos_requeridos
  ]
  if (nrow(modelos_secundarios) != length(ids_modelos_secundarios)) {
    stop(
      "Se esperaban 12 modelos secundarios exploratorios de subdominios; ",
      "vuelva a ejecutar scripts/04_modelos_econometricos.R.",
      call. = FALSE
    )
  }
  modelos_secundarios[, `:=`(
    estimate = as.numeric(estimate),
    std.error = as.numeric(std.error),
    p.value = as.numeric(p.value),
    N = as.integer(N),
    r2_within = as.numeric(r2_within),
    n_clusters = as.integer(n_clusters),
    variable = sub("^B_secundario_([^_]+)_.*$", "\\1", model_id)
  )]
  if (any(vapply(
    columnas_estimacion,
    function(variable) any(!is.finite(modelos_secundarios[[variable]])),
    logical(1)
  ))) {
    stop(
      "Hay un modelo secundario de subdominio sin estimación finita.",
      call. = FALSE
    )
  }
  if (
    any(modelos_secundarios$N != nrow(base)) ||
      any(modelos_secundarios$n_clusters != metadatos$n_celdas)
  ) {
    stop(
      "Los modelos secundarios no usan la base nacional completa y todas ",
      "las celdas climáticas.",
      call. = FALSE
    )
  }
  modelos_secundarios[, `:=`(
    etiqueta_resultado = unname(etiquetas_puntajes[variable]),
    exposicion = data.table::fifelse(
      term == "anom_tmax_lectivo",
      "Anomalía de temperatura máxima",
      "Días sobre percentil 90 (por 10 días)"
    ),
    especificacion = "Exploratoria sin ponderar"
  )]
  data.table::setorder(modelos_secundarios, variable, term)

  diagnostico_muestra <- data.table::fread(
    archivo_diagnostico,
    na.strings = c("", "NA")
  )
  columnas_diagnostico <- c(
    "model_id", "exposicion", "regimen", "N", "n_celdas", "n_ciclos",
    "sd_exposicion", "celdas_evaluadas", "celdas_con_variacion"
  )
  faltantes_diagnostico <- setdiff(
    columnas_diagnostico, names(diagnostico_muestra)
  )
  if (length(faltantes_diagnostico) > 0L) {
    stop(
      "Faltan columnas en diagnóstico de muestra: ",
      paste(faltantes_diagnostico, collapse = ", "),
      call. = FALSE
    )
  }
  ids_diagnostico <- c(ids_principales, ids_sensibilidad)
  regimenes_requeridos <- c("Costa-Galapagos", "Sierra-Amazonia")
  diagnostico_muestra <- diagnostico_muestra[
    model_id %in% ids_diagnostico & regimen %in% regimenes_requeridos,
    ..columnas_diagnostico
  ]
  if (nrow(diagnostico_muestra) !=
      length(ids_diagnostico) * length(regimenes_requeridos)) {
    stop(
      "El diagnóstico debe incluir cada M4/M5 y sensibilidad en ambos ",
      "regímenes.",
      call. = FALSE
    )
  }
  columnas_diagnostico_numericas <- c(
    "N", "n_celdas", "n_ciclos", "sd_exposicion",
    "celdas_evaluadas", "celdas_con_variacion"
  )
  for (variable in columnas_diagnostico_numericas) {
    diagnostico_muestra[, (variable) := as.numeric(get(variable))]
  }
  if (any(
    !is.finite(diagnostico_muestra$N) |
      diagnostico_muestra$N <= 0 |
      !is.finite(diagnostico_muestra$n_celdas) |
      diagnostico_muestra$n_celdas <= 0 |
      !is.finite(diagnostico_muestra$sd_exposicion) |
      diagnostico_muestra$sd_exposicion <= 0 |
      !is.finite(diagnostico_muestra$celdas_con_variacion) |
      diagnostico_muestra$celdas_con_variacion <= 0
  )) {
    stop(
      "Algún modelo M4/M5 no recibe observaciones y variación within-celda ",
      "positivas en Costa y Sierra.",
      call. = FALSE
    )
  }
  totales_modelo <- modelos[
    model_id %in% ids_diagnostico,
    .(model_id, N = as.numeric(N), n_clusters = as.numeric(n_clusters))
  ]
  n_por_modelo <- diagnostico_muestra[, .(
    N_regimenes = sum(N),
    n_regimenes = data.table::uniqueN(regimen)
  ), by = "model_id"]
  verificacion_muestra <- merge(
    totales_modelo,
    n_por_modelo,
    by = "model_id",
    all = TRUE,
    sort = FALSE
  )
  if (any(
    verificacion_muestra$N != verificacion_muestra$N_regimenes |
      verificacion_muestra$n_regimenes != length(regimenes_requeridos) |
      verificacion_muestra$n_clusters != metadatos$n_celdas
  )) {
    stop(
      "Los diagnósticos por régimen no concuerdan con N y celdas de los ",
      "modelos nacionales.",
      call. = FALSE
    )
  }
  cat("\nDiagnóstico de muestra nacional por modelo y régimen:\n")
  print(diagnostico_muestra[order(model_id, regimen)])

  exposiciones_identificacion <- c(
    "anom_tmax_lectivo",
    "dias_p90_10_lectivo"
  )
  efectos_residuales_requeridos <- c(
    "celda_ciclo",
    "provincia_ciclo",
    "M4_controles_celda_ciclo_regimen"
  )
  diagnostico_residual_clave <- diagnostico_variacion_residual[
    variable %in% exposiciones_identificacion &
      efectos_fijos %in% efectos_residuales_requeridos
  ]
  if (
    nrow(diagnostico_residual_clave) !=
      length(exposiciones_identificacion) *
        length(efectos_residuales_requeridos) ||
      any(!is.finite(diagnostico_residual_clave$n)) ||
      any(!is.finite(diagnostico_residual_clave$sd_original)) ||
      any(!is.finite(diagnostico_residual_clave$sd_residuo))
  ) {
    stop(
      "El diagnóstico de variación residual no cubre exposiciones y efectos ",
      "fijos requeridos, o contiene estadísticas no finitas.",
      call. = FALSE
    )
  }
  unidades_identificacion <- c("regimen", "ciclo", "celda", "provincia")
  for (exposicion in exposiciones_identificacion) {
    unidades_disponibles <- unique(
      diagnostico_variacion_grupos$unidad[
        diagnostico_variacion_grupos$exposicion == exposicion
      ]
    )
    if (!all(unidades_identificacion %in% unidades_disponibles)) {
      stop(
        "Falta el diagnóstico por régimen, ciclo, celda o provincia para ",
        exposicion, ".",
        call. = FALSE
      )
    }
  }
  celdas_requeridas <- diagnostico_variacion_celdas[
    exposicion %in% exposiciones_identificacion
  ]
  llaves_celdas_esperadas <- data.table::CJ(
    exposicion = exposiciones_identificacion,
    regimen = regimenes_requeridos
  )
  llaves_celdas_observadas <- unique(celdas_requeridas[, .(
    exposicion,
    regimen
  )])
  claves <- function(datos) {
    paste(datos$exposicion, datos$regimen, sep = "::")
  }
  if (
    nrow(celdas_requeridas) !=
      length(exposiciones_identificacion) * length(regimenes_requeridos) ||
      anyDuplicated(claves(celdas_requeridas)) ||
      !setequal(
        claves(llaves_celdas_esperadas),
        claves(llaves_celdas_observadas)
      ) ||
      any(!is.finite(celdas_requeridas$celdas_evaluadas)) ||
      any(celdas_requeridas$celdas_evaluadas <= 0) ||
      any(celdas_requeridas$celdas_con_variacion_fe >
        celdas_requeridas$celdas_evaluadas) ||
      any(celdas_requeridas$celdas_con_variacion_m4 >
        celdas_requeridas$celdas_evaluadas) ||
      any(!is.finite(
        celdas_requeridas$proporcion_celdas_con_variacion_fe
      )) ||
      any(!is.finite(
        celdas_requeridas$proporcion_celdas_con_variacion_m4
      )) ||
      any(celdas_requeridas$proporcion_celdas_con_variacion_fe < 0 |
        celdas_requeridas$proporcion_celdas_con_variacion_fe > 1) ||
      any(celdas_requeridas$proporcion_celdas_con_variacion_m4 < 0 |
        celdas_requeridas$proporcion_celdas_con_variacion_m4 > 1)
  ) {
    stop(
      "La proporción de celdas con variación residual no es válida por ",
      "exposición y régimen.",
      call. = FALSE
    )
  }
  ids_identificacion_esperados <- unlist(lapply(
    c("anom_tmax", "dias_p90"),
    function(nombre) {
      c(
        paste0("A_", nombre, "_M1"),
        paste0("A_", nombre, "_M2"),
        paste0("A_", nombre, "_M3"),
        paste0("A_", nombre, "_M4"),
        paste0("A_", nombre, "_M5_ponderado")
      )
    }
  ), use.names = FALSE)
  colinealidad_principal <- diagnostico_colinealidad[
    model_id %in% ids_identificacion_esperados
  ]
  if (
    nrow(colinealidad_principal) != length(ids_identificacion_esperados) ||
      any(!as.logical(colinealidad_principal$exposicion_estimable))
  ) {
    stop(
      "M1-M5 no conservan una exposición estimable en todos los modelos; ",
      "no se puede generar el resumen de identificación.",
      call. = FALSE
    )
  }
  mediana_finita <- function(x) {
    x <- x[is.finite(x)]
    if (length(x) == 0L) NA_real_ else stats::median(x)
  }
  resumen_variacion_grupos <- diagnostico_variacion_grupos[
    exposicion %in% exposiciones_identificacion &
      unidad %in% unidades_identificacion,
    .(
      n_grupos = .N,
      n_sd_residuo_fe_finita = sum(is.finite(sd_residuo_fe)),
      sd_original_mediana = mediana_finita(sd_original),
      sd_residuo_fe_mediana = mediana_finita(sd_residuo_fe),
      sd_residuo_m4_mediana = mediana_finita(sd_residuo_m4)
    ),
    by = .(exposicion, unidad)
  ]

  resumen <- list(
    metadatos = metadatos,
    muestra_ciclo_regimen = muestra_ciclo_regimen,
    disponibilidad_puntajes = disponibilidad_puntajes,
    auditoria_subdominios = auditoria_subdominios,
    diagnostico_subdominios = diagnostico_subdominios,
    cobertura = cobertura,
    modelos_principales = modelos_principales,
    modelos_sensibilidad = modelos_sensibilidad,
    modelos_secundarios = modelos_secundarios,
    diagnostico_muestra_regimen = diagnostico_muestra,
    diagnostico_variacion_residual = diagnostico_variacion_residual,
    diagnostico_variacion_grupos = diagnostico_variacion_grupos,
    resumen_variacion_grupos = resumen_variacion_grupos,
    diagnostico_variacion_celdas = diagnostico_variacion_celdas,
    diagnostico_colinealidad = diagnostico_colinealidad,
    inferencia_wildcluster_provincia = inferencia_wildcluster,
    auditoria_diseno_muestral = auditoria_diseno_muestral
  )
  saveRDS(resumen, file.path(dir_resultados, "resumen_manuscrito.rds"))
  data.table::fwrite(
    muestra_ciclo_regimen,
    file.path(dir_tablas, "resumen_ciclo_regimen.csv"),
    na = "NA"
  )
  data.table::fwrite(
    disponibilidad_puntajes,
    file.path(dir_tablas, "disponibilidad_puntajes.csv"),
    na = "NA"
  )
  data.table::fwrite(
    auditoria_subdominios,
    file.path(dir_tablas, "cobertura_subdominios.csv"),
    na = "NA"
  )
  data.table::fwrite(
    diagnostico_subdominios,
    file.path(dir_tablas, "diagnostico_subdominios.csv"),
    na = "NA"
  )
  data.table::fwrite(
    cobertura,
    file.path(dir_tablas, "cobertura_manuscrito.csv"),
    na = "NA"
  )
  data.table::fwrite(
    modelos_principales,
    file.path(dir_tablas, "modelos_principales_manuscrito.csv"),
    na = "NA"
  )
  data.table::fwrite(
    modelos_sensibilidad,
    file.path(dir_tablas, "modelos_sensibilidad_2015_2020.csv"),
    na = "NA"
  )
  data.table::fwrite(
    modelos_secundarios,
    file.path(dir_tablas, "modelos_secundarios_subdominios.csv"),
    na = "NA"
  )
  data.table::fwrite(
    diagnostico_muestra,
    archivo_diagnostico,
    na = "NA"
  )

  resumen_grafico <- base[, .(
    puntaje_z = media_valida(inev_z_ciclo),
    anom_tmax = media_valida(anom_tmax_lectivo)
  ), by = .(ciclo = as.character(ciclo), regimen = as.character(regimen))]
  data.table::setorder(resumen_grafico, ciclo, regimen)
  ciclos_grafico <- sort(unique(resumen_grafico$ciclo))
  regimenes <- sort(unique(resumen_grafico$regimen))
  colores <- grDevices::hcl.colors(max(1L, length(regimenes)), "Dark 3")

  archivo_figura_ciclos <- file.path(
    dir_figuras, "figura_resumen_ciclo_regimen.png"
  )
  grDevices::png(
    archivo_figura_ciclos,
    width = 1800,
    height = 900,
    res = 160
  )
  tryCatch({
    graficar_serie <- function(variable, titulo, etiqueta_y) {
      valores <- resumen_grafico[[variable]]
      limites <- range(valores, na.rm = TRUE)
      if (!all(is.finite(limites))) {
        stop("No hay valores finitos para graficar ", variable, call. = FALSE)
      }
      if (diff(limites) == 0) {
        limites <- limites + c(-0.5, 0.5)
      }
      graphics::plot(
        seq_along(ciclos_grafico),
        rep(NA_real_, length(ciclos_grafico)),
        type = "n",
        xaxt = "n",
        xaxs = "i",
        xlab = "",
        ylab = etiqueta_y,
        main = titulo,
        ylim = limites,
        xlim = c(0.8, length(ciclos_grafico) + 1.2)
      )
      graphics::axis(
        1,
        at = seq_along(ciclos_grafico),
        labels = ciclos_grafico,
        las = 2,
        cex.axis = 0.8
      )
      for (i in seq_along(regimenes)) {
        parte <- resumen_grafico[regimen == regimenes[i]]
        x <- match(parte$ciclo, ciclos_grafico)
        indices_validos <- which(is.finite(parte[[variable]]))
        if (length(indices_validos) == 0L) {
          next
        }
        graphics::lines(
          x, parte[[variable]],
          type = "b", pch = 19, col = colores[i], lwd = 2
        )
        ultimo <- max(indices_validos)
        graphics::text(
          x[ultimo] + 0.12,
          parte[[variable]][ultimo],
          labels = regimenes[i],
          col = colores[i],
          pos = 4,
          cex = 0.75
        )
      }
    }
    graphics::par(mfrow = c(1, 2), mar = c(9, 4, 4, 5), xpd = NA)
    graficar_serie(
      "puntaje_z",
      "Puntaje global estandarizado",
      "Media por ciclo y régimen"
    )
    graficar_serie(
      "anom_tmax",
      "Anomalía de temperatura máxima",
      "Grados Celsius"
    )
  }, finally = grDevices::dev.off())

  archivo_figura_modelos <- file.path(
    dir_figuras, "figura_modelos_principales.png"
  )
  grDevices::png(
    archivo_figura_modelos,
    width = 1500,
    height = 1000,
    res = 160
  )
  tryCatch({
    graphics::par(mfrow = c(2, 1), mar = c(4, 11, 3, 1))
    for (variable in unique(modelos_principales$term)) {
      parte <- modelos_principales[term == variable]
      orden <- match(c("Sin ponderar", "Ponderado"), parte$especificacion)
      parte <- parte[orden[!is.na(orden)]]
      y <- rev(seq_len(nrow(parte)))
      limites <- range(parte$ci_inferior, parte$ci_superior, 0, na.rm = TRUE)
      graphics::plot(
        NA_real_,
        NA_real_,
        xlim = limites,
        ylim = c(0.5, nrow(parte) + 0.5),
        yaxt = "n",
        xlab = "Coeficiente e intervalo de confianza del 95%",
        ylab = "",
        main = parte$exposicion[1]
      )
      graphics::axis(2, at = y, labels = parte$especificacion, las = 1)
      graphics::abline(v = 0, lty = 2, col = "grey50")
      graphics::segments(
        parte$ci_inferior, y, parte$ci_superior, y,
        col = "#2C3E50", lwd = 2
      )
      graphics::points(parte$estimate, y, pch = 19, col = "#117864")
    }
  }, finally = grDevices::dev.off())

  cobertura_secundaria <- diagnostico_subdominios[
    variable %in% c("ifis", "iqui", "ibio", "ihis", "ifil", "ied")
  ]
  reporte_manuscrito <- c(
    "JUSTIFICACIÓN ESTADÍSTICA Y COBERTURA DE RESULTADOS",
    "",
    paste0(
      "M4 es la proyección lineal condicional no ponderada en la muestra ",
      "analítica observada (N=", metadatos$n_observaciones, ")."
    ),
    paste0(
      "M5 es la proyección lineal condicional ponderada por fex_inev; su ",
      "interpretación poblacional depende de la validez de los factores de ",
      "expansión y del diseño de INEVAL."
    ),
    paste0(
      "M4 y M5 mantienen outcome, regresores, efectos fijos y observaciones; ",
      "se presentan juntos y no se seleccionan por valor p. No son efectos ",
      "causales."
    ),
    paste0(
      "Dependencia: errores agrupados por ", metadatos$n_celdas,
      " celdas climáticas; sensibilidad con ", metadatos$n_cantones,
      " cantones y ", metadatos$n_provincias, " grupos territoriales (",
      metadatos$n_provincias_administrativas,
      " provincias y el código 90, Zona No Delimitada)."
    ),
    paste0(
      "Diseño público: los cuatro microdatos y diccionarios contienen ",
      "factores de expansión, pero no estratos ni UPM/PSU/conglomerados ",
      "explícitos; no es posible reconstruir un svydesign."
    ),
    paste0(
      "Sensibilidad de pocos clústeres: wild cluster restricted-t con ",
      "pesos Rademacher y 9.999 repeticiones para M4, agrupado en ",
      metadatos$n_provincias, " grupos territoriales (",
      metadatos$n_provincias_administrativas,
      " provincias y el código 90, Zona No Delimitada); los coeficientes ",
      "coinciden con M4 y la prueba bootstrap complementa la inferencia ",
      "agrupada usual."
    ),
    paste0(
      "Valores p wild-bootstrap: anomalía de temperatura máxima=",
      format(inferencia_wildcluster[
        term == "anom_tmax_lectivo", p.value
      ], digits = 4),
      "; días sobre p90=",
      format(inferencia_wildcluster[
        term == "dias_p90_10_lectivo", p.value
      ], digits = 4),
      "; ", metadatos$n_provincias - 1L,
      " grados de libertad de referencia."
    ),
    paste0(
      "Puntajes agregados icn e ies: ",
      sum(disponibilidad_puntajes[variable == "icn", n_observado]),
      " y ",
      sum(disponibilidad_puntajes[variable == "ies", n_observado]),
      " observaciones, respectivamente; no estimables por ausencia ",
      "estructural en la desagregación curricular."
    ),
    paste0(
      "Los seis puntajes específicos cuentan con cobertura completa en ",
      sum(cobertura_secundaria$ciclos_cobertura_completa),
      " de ", nrow(cobertura_secundaria) * length(ciclos),
      " celdas puntaje-ciclo. Se presentan como resultados exploratorios ",
      "sin ponderar porque la base armonizada no dispone de factores de ",
      "expansión específicos para ellos."
    ),
    "Tablas detalladas: cobertura_subdominios.csv y diagnostico_subdominios.csv."
  )
  writeLines(
    reporte_manuscrito,
    file.path(dir_resultados, "reporte_resultados_manuscrito.txt"),
    useBytes = TRUE
  )
  cat("Resumen reproducible guardado en resultados/resumen_manuscrito.rds\n")
  cat("Tablas de manuscrito guardadas en resultados/tablas/\n")
  cat("Modelos de sensibilidad 2015-2020 incluidos en resultados/tablas/\n")
  cat("Modelos secundarios de subdominios sin ponderar incluidos en tablas.\n")
  cat("Justificación guardada en resultados/reporte_resultados_manuscrito.txt\n")
  cat("Figuras guardadas en resultados/figuras/\n")
  invisible(resumen)
}

main()
