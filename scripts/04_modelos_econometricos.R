#!/usr/bin/env Rscript

paquetes <- c("data.table", "dplyr", "fixest", "broom", "readxl")
faltan_paquetes <- paquetes[
  !vapply(paquetes, requireNamespace, logical(1), quietly = TRUE)
]
if (length(faltan_paquetes) > 0) {
  stop(
    "Faltan paquetes requeridos: ",
    paste(faltan_paquetes, collapse = ", "),
    ". Instálelos con install.packages(c(",
    paste(sprintf('"%s"', faltan_paquetes), collapse = ", "),
    ")) y vuelva a ejecutar el script.",
    call. = FALSE
  )
}

suppressPackageStartupMessages({
  library(data.table)
  library(dplyr)
  library(fixest)
  library(broom)
  library(readxl)
})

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
    "No se encontró la raíz del proyecto: se buscó ",
    "bases/base_maestra_bachillerato.rds desde el directorio del script y sus padres.",
    call. = FALSE
  )
}

main <- function() {
  set.seed(2026)
  raiz <- find_project_root()
  dir_scripts <- file.path(raiz, "scripts")
  dir_resultados <- file.path(raiz, "resultados")
  dir_tablas <- file.path(dir_resultados, "tablas")
  dir_figuras <- file.path(dir_resultados, "figuras")
  for (directorio in c(dir_scripts, dir_resultados, dir_tablas, dir_figuras)) {
    if (!dir.exists(directorio) &&
        !dir.create(directorio, recursive = TRUE, showWarnings = FALSE)) {
      stop("No se pudo crear el directorio del proyecto: ", basename(directorio), call. = FALSE)
    }
  }

  archivo_base <- file.path(raiz, "bases", "base_maestra_bachillerato.rds")
  archivo_modelos <- file.path(dir_resultados, "modelos_econometricos.rds")
  archivo_reporte <- file.path(dir_resultados, "reporte_resultados_econometricos.txt")
  sink(archivo_reporte, split = TRUE)
  on.exit(sink(), add = TRUE)

  linea <- paste(rep("=", 88), collapse = "")
  seccion <- function(titulo) {
    cat("\n", linea, "\n", titulo, "\n", linea, "\n", sep = "")
  }
  exigir_columnas <- function(datos, columnas, contexto) {
    faltantes <- setdiff(columnas, names(datos))
    if (length(faltantes) > 0) {
      stop(
        "Faltan columnas en ", contexto, ": ",
        paste(faltantes, collapse = ", "),
        call. = FALSE
      )
    }
  }
  zscore <- function(x) {
    validos <- is.finite(x)
    salida <- rep(NA_real_, length(x))
    if (sum(validos) < 2) {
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
  media_segura <- function(x) {
    x <- x[is.finite(x)]
    if (length(x) == 0) NA_real_ else mean(x)
  }
  sd_segura <- function(x) {
    x <- x[is.finite(x)]
    if (length(x) < 2) NA_real_ else stats::sd(x)
  }
  clave_id <- function(x) {
    tolower(gsub("[^[:alnum:]]+", "_", x))
  }

  cat("BATERÍA ECONOMÉTRICA: BASE MAESTRA DE BACHILLERATO\n")
  cat("Semilla: 2026\n")
  cat("Base de entrada: bases/base_maestra_bachillerato.rds\n")
  cat("Reporte: resultados/reporte_resultados_econometricos.txt\n")
  cat("Paquetes:\n")
  for (paquete in paquetes) {
    cat("  ", paquete, " ", as.character(utils::packageVersion(paquete)), "\n", sep = "")
  }

  if (!file.exists(archivo_base)) {
    stop("No se encontró bases/base_maestra_bachillerato.rds.", call. = FALSE)
  }
  datos <- data.table::as.data.table(readRDS(archivo_base))
  cat("\nFilas de entrada: ", nrow(datos), "\n", sep = "")
  codigos_provinciales <- sort(unique(as.character(datos$dpa_prov)))
  n_grupos_provinciales <- length(codigos_provinciales)
  n_provincias_administrativas <- sum(
    codigos_provinciales != "90",
    na.rm = TRUE
  )
  incluye_zona_no_delimitada <- "90" %in% codigos_provinciales

  bases_dir <- file.path(raiz, "bases")
  periodos_micro <- c("SEST22", "SEST23", "SEST24", "SEST25")
  patron_diseno <- paste0(
    "(?i)estrat|strata|(^|[^[:alnum:]])upm([^[:alnum:]]|$)|",
    "(^|[^[:alnum:]])psu([^[:alnum:]]|$)|conglomer|unidad.?primaria|",
    "primary.?sampling|sampling.?unit"
  )
  auditar_periodo <- function(periodo) {
    microdatos <- list.files(
      bases_dir,
      pattern = paste0("^", periodo, ".*Micro.*\\.csv$"),
      full.names = TRUE,
      ignore.case = TRUE
    )
    diccionarios <- list.files(
      bases_dir,
      pattern = paste0("^", periodo, ".*diccionario.*\\.xlsx$"),
      full.names = TRUE,
      ignore.case = TRUE
    )
    if (length(microdatos) != 1L || length(diccionarios) != 1L) {
      stop(
        "Se requiere un microdato CSV y un diccionario XLSX para ", periodo,
        "; encontrados: microdatos=", length(microdatos),
        ", diccionarios=", length(diccionarios), ".",
        call. = FALSE
      )
    }
    columnas <- names(data.table::fread(
      microdatos,
      nrows = 0L,
      showProgress = FALSE
    ))
    diseno_csv <- grep(
      patron_diseno, columnas, value = TRUE, ignore.case = TRUE, perl = TRUE
    )
    ponderadores <- grep(
      "(^fex|fexp|factor.*expan|ponderador|peso)",
      columnas,
      value = TRUE,
      ignore.case = TRUE,
      perl = TRUE
    )
    diseno_diccionario <- character()
    for (hoja in readxl::excel_sheets(diccionarios)) {
      dic <- readxl::read_excel(
        diccionarios,
        sheet = hoja,
        col_types = "text",
        .name_repair = "unique_quiet"
      )
      if (nrow(dic) == 0L || ncol(dic) == 0L) {
        next
      }
      matriz <- as.matrix(dic)
      filas <- apply(matriz, 1L, function(fila) {
        any(grepl(
          patron_diseno,
          fila[!is.na(fila)],
          ignore.case = TRUE,
          perl = TRUE
        ))
      })
      if (any(filas)) {
        diseno_diccionario <- c(
          diseno_diccionario,
          as.character(matriz[filas, 1L])
        )
      }
    }
    data.table::data.table(
      ciclo = periodo,
      archivo_microdatos = basename(microdatos),
      n_columnas_microdatos = length(columnas),
      variables_diseno_microdatos = paste(diseno_csv, collapse = "; "),
      ponderadores_publicados = paste(ponderadores, collapse = "; "),
      variables_diseno_diccionario = paste(
        unique(diseno_diccionario), collapse = "; "
      )
    )
  }
  auditoria_diseno_muestral <- data.table::rbindlist(
    lapply(periodos_micro, auditar_periodo),
    use.names = TRUE,
    fill = TRUE
  )
  data.table::fwrite(
    auditoria_diseno_muestral,
    file.path(dir_tablas, "auditoria_diseno_muestral.csv"),
    na = "NA"
  )
  cat("\nAuditoría de diseño muestral en microdatos y diccionarios públicos:\n")
  print(auditoria_diseno_muestral)
  if (!any(nzchar(auditoria_diseno_muestral$variables_diseno_microdatos)) &&
      !any(nzchar(auditoria_diseno_muestral$variables_diseno_diccionario))) {
    cat(
      "No se identificaron estratos ni UPM/PSU/conglomerados explícitos; ",
      "los diccionarios publican factores de expansión fex_*.\n",
      sep = ""
    )
  }

  variables_puntaje_auditoria <- c(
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
  ponderadores_puntajes <- c(
    inev = "fex_inev",
    imat = "fex_imat",
    ilyl = "fex_ilyl",
    icn = "fex_icn",
    ies = "fex_ies",
    ifis = NA_character_,
    iqui = NA_character_,
    ibio = NA_character_,
    ihis = NA_character_,
    ifil = NA_character_,
    ied = NA_character_
  )
  diagnosticos_curriculares <- c(
    icn = paste(
      "Puntaje agregado no reportado en 3.º de Bachillerato; Ciencias",
      "Naturales se presenta desagregada en Física, Química y Biología."
    ),
    ies = paste(
      "Puntaje agregado no reportado en 3.º de Bachillerato; Estudios",
      "Sociales se presenta desagregado en Historia, Filosofía y",
      "Educación para la Ciudadanía."
    )
  )
  decisiones_puntajes <- c(
    inev = "Resultado principal; factor de expansión específico disponible.",
    imat = "Resultado principal; factor de expansión específico disponible.",
    ilyl = "Resultado principal; factor de expansión específico disponible.",
    icn = "No estimar: ausencia estructural del puntaje agregado.",
    ies = "No estimar: ausencia estructural del puntaje agregado.",
    ifis = paste(
      "Resultado secundario exploratorio estimado sin ponderar; no hay factor",
      "de expansión específico en la base armonizada."
    ),
    iqui = paste(
      "Resultado secundario exploratorio estimado sin ponderar; no hay factor",
      "de expansión específico en la base armonizada."
    ),
    ibio = paste(
      "Resultado secundario exploratorio estimado sin ponderar; no hay factor",
      "de expansión específico en la base armonizada."
    ),
    ihis = paste(
      "Resultado secundario exploratorio estimado sin ponderar; no hay factor",
      "de expansión específico en la base armonizada."
    ),
    ifil = paste(
      "Resultado secundario exploratorio estimado sin ponderar; no hay factor",
      "de expansión específico en la base armonizada."
    ),
    ied = paste(
      "Resultado secundario exploratorio estimado sin ponderar; no hay factor",
      "de expansión específico en la base armonizada."
    )
  )
  faltantes_auditoria <- setdiff(
    variables_puntaje_auditoria,
    names(datos)
  )
  if (length(faltantes_auditoria) > 0) {
    stop(
      "Faltan variables de puntaje en la base: ",
      paste(faltantes_auditoria, collapse = ", "),
      call. = FALSE
    )
  }
  auditoria_puntajes <- data.table::rbindlist(lapply(
    variables_puntaje_auditoria,
    function(variable) {
      ponderador <- unname(ponderadores_puntajes[variable])
      ponderador_disponible <- !is.na(ponderador) &&
        ponderador %in% names(datos)
      diagnostico_curricular <- unname(
        diagnosticos_curriculares[variable]
      )
      if (is.na(diagnostico_curricular)) {
        diagnostico_curricular <- "Puntaje registrado en la base armonizada."
      }
      datos[, .(
        variable = variable,
        etiqueta = unname(etiquetas_puntajes[variable]),
        validos = sum(is.finite(get(variable))),
        faltantes = sum(!is.finite(get(variable))),
        pct_validos = 100 * sum(is.finite(get(variable))) / .N,
        factor_expansion = if (ponderador_disponible) {
          ponderador
        } else {
          "No disponible"
        },
        ponderador_positivo = if (ponderador_disponible) {
          sum(is.finite(get(ponderador)) & get(ponderador) > 0)
        } else {
          NA_integer_
        },
        diagnostico_curricular = diagnostico_curricular,
        decision_analitica = unname(decisiones_puntajes[variable])
      ), by = .(ciclo = as.character(ciclo))]
    }
  ))
  data.table::setorder(auditoria_puntajes, variable, ciclo)
  diagnostico_subdominios <- auditoria_puntajes[, .(
    ciclos_evaluados = .N,
    ciclos_cobertura_completa = sum(pct_validos == 100),
    validos_total = sum(validos),
    faltantes_total = sum(faltantes),
    pct_validos_total = 100 * sum(validos) / sum(validos + faltantes),
    factor_expansion = factor_expansion[1],
    ponderador_positivo_total = if (all(is.na(ponderador_positivo))) {
      NA_real_
    } else {
      as.numeric(sum(ponderador_positivo, na.rm = TRUE))
    },
    diagnostico_curricular = diagnostico_curricular[1],
    decision_analitica = decision_analitica[1]
  ), by = .(variable, etiqueta)]
  data.table::setorder(diagnostico_subdominios, variable)
  archivo_cobertura <- file.path(
    raiz,
    "resultados", "tablas", "cobertura_subdominios.csv"
  )
  dir.create(dirname(archivo_cobertura), recursive = TRUE, showWarnings = FALSE)
  data.table::fwrite(
    auditoria_puntajes,
    archivo_cobertura,
    na = "NA"
  )
  data.table::fwrite(
    diagnostico_subdominios,
    file.path(raiz, "resultados", "tablas", "diagnostico_subdominios.csv"),
    na = "NA"
  )
  cat("\nCobertura de subdominios por ciclo:\n")
  print(auditoria_puntajes)
  cat("\nDiagnóstico curricular y decisión analítica por puntaje:\n")
  print(diagnostico_subdominios)

  resultados_principales <- c("inev", "imat", "ilyl")
  resultados_secundarios <- c("ifis", "iqui", "ibio", "ihis", "ifil", "ied")
  outcomes_raw <- c(resultados_principales, resultados_secundarios)
  exigidas <- c(
    outcomes_raw, "ciclo", "regimen", "es_regeva", "edad", "tp_sexo",
    "tp_area", "sostenimiento", "fex_inev", "fex_imat", "fex_ilyl",
    "fex_icn", "fex_ies", "cell_id", "dpa_prov", "dpa_cant",
    "amie_norm", "nivel_geo", "isec", "etnibee"
  )
  exigir_columnas(datos, exigidas, "bases/base_maestra_bachillerato.rds")
  variables_clima_requeridas <- c(
    "anom_tmax_lectivo", "anom_tmean_lectivo",
    "anom_tmax_pre2021_lectivo", "dias_gt_p90_pre2021_lectivo",
    "dias_gt_p90_lectivo", "dias_gt_p95_lectivo", "dias_gt_30_lectivo",
    "dias_gt_p90_cierre_3m", "dias_gt_p95_cierre_3m", "dias_gt_30_cierre_3m",
    "dias_gt_p90_cierre_2m", "dias_gt_p95_cierre_2m", "dias_gt_30_cierre_2m",
    "dias_gt_p90_placebo_post6m", "dias_gt_p95_placebo_post6m",
    "dias_gt_30_placebo_post6m",
    "prec_media_lectivo", "rh_media_lectivo",
    "prec_media_cierre_3m", "rh_media_cierre_3m",
    "prec_media_cierre_2m", "rh_media_cierre_2m",
    "prec_media_placebo_post6m", "rh_media_placebo_post6m",
    "dias_z_tmax_lt_m1_lectivo", "dias_z_tmax_m1_p1_lectivo",
    "dias_z_tmax_p1_p15_lectivo", "dias_z_tmax_gt_p15_lectivo",
    "dias_tmax_lt20_lectivo", "dias_tmax_20_25_lectivo",
    "dias_tmax_25_30_lectivo", "dias_tmax_gt30_lectivo",
    "tmax_media_lectivo", "tmax_media_cierre_3m",
    "dias_gt_p90_lectivo", "dias_gt_30_lectivo"
  )
  exigir_columnas(datos, variables_clima_requeridas, "base maestra (variables climáticas)")

  seccion("1. PREPARACIÓN ANALÍTICA Y DIAGNÓSTICO DE IDENTIFICACIÓN")
  for (variable in outcomes_raw) {
    z_ciclo <- paste0("z_", variable, "_ciclo")
    datos[, (z_ciclo) := zscore(get(variable)), by = "ciclo"]
  }
  escalas <- c(
    lectivo = "lectivo",
    cierre_3m = "cierre_3m",
    cierre_2m = "cierre_2m",
    placebo_post6m = "placebo_post6m"
  )
  for (ventana in unname(escalas)) {
    for (tipo in c("p90", "p95", "30")) {
      origen <- switch(
        tipo,
        p90 = paste0("dias_gt_p90_", ventana),
        p95 = paste0("dias_gt_p95_", ventana),
        `30` = paste0("dias_gt_30_", ventana)
      )
      destino <- paste0(
        if (tipo == "30") "dias_30_10" else paste0("dias_", tipo, "_10"),
        "_", ventana
      )
      exigir_columnas(datos, origen, "base maestra")
      datos[, (destino) := get(origen) / 10]
    }
  }
  datos[, dias_p90_pre2021_10_lectivo :=
    dias_gt_p90_pre2021_lectivo / 10]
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
  niveles_etnia <- c(
    "Afroecuatoriano", "Montubio", "Indígena", "Mestizo/Blanco", "Otro"
  )
  if ("etnibee_label" %in% names(datos)) {
    datos[, etnibee := as.character(etnibee_label)]
  } else {
    datos[, etnibee := etiqueta_factor(
      etnibee,
      c(
        "1" = "Afroecuatoriano", "2" = "Montubio",
        "3" = "Indígena", "4" = "Mestizo/Blanco", "5" = "Otro"
      ),
      niveles_etnia
    )]
  }
  datos[, etnibee := factor(etnibee, levels = niveles_etnia)]
  datos[, `:=`(
    regimen = factor(
      regimen,
      levels = c("Costa-Galapagos", "Sierra-Amazonia")
    ),
    ciclo = factor(ciclo, levels = sort(unique(as.character(ciclo)))),
    cell_id = factor(cell_id),
    dpa_prov = factor(dpa_prov),
    dpa_cant = factor(dpa_cant),
    amie_norm = factor(amie_norm)
  )]
  datos[, ciclo_regimen := interaction(ciclo, regimen, sep = "_", drop = TRUE)]
  cat(
    "Observaciones analíticas: ", nrow(datos),
    " | ciclos: ", data.table::uniqueN(datos$ciclo),
    " | regímenes: ", data.table::uniqueN(datos$regimen),
    " | celdas: ", data.table::uniqueN(datos$cell_id),
    " | cantones: ", data.table::uniqueN(datos$dpa_cant),
    " | grupos territoriales: ", n_grupos_provinciales,
    " (", n_provincias_administrativas, " provincias + código 90)",
    " | escuelas: ", data.table::uniqueN(datos$amie_norm), "\n",
    sep = ""
  )
  escuelas_ciclos <- datos[!is.na(amie_norm), .(
    ciclos = data.table::uniqueN(ciclo)
  ), by = "amie_norm"]
  cat(
    "Escuelas que aparecen en 2 o más ciclos: ",
    escuelas_ciclos[ciclos >= 2, .N], "\n",
    sep = ""
  )
  cat("\nVerificación de z-scores por ciclo:\n")
  print(datos[, .(
    n_validos = sum(is.finite(z_inev_ciclo)),
    media = media_segura(z_inev_ciclo),
    desviacion = sd_segura(z_inev_ciclo)
  ), by = "ciclo"])

  variables_residuales <- c(
    "anom_tmax_lectivo",
    "dias_p90_10_lectivo",
    "anom_tmax_cierre_3m"
  )
  efectos <- list(
    provincia_ciclo = "dpa_prov + ciclo_regimen",
    celda_ciclo = "cell_id + ciclo_regimen",
    escuela_ciclo = "amie_norm + ciclo_regimen"
  )
  diagnosticos <- list()
  for (variable in variables_residuales) {
    for (nombre_fe in names(efectos)) {
      formula <- stats::as.formula(
        paste(variable, "~ 1 |", efectos[[nombre_fe]])
      )
      muestra <- datos[is.finite(get(variable))]
      ajuste <- fixest::feols(formula, data = muestra)
      diagnosticos[[length(diagnosticos) + 1L]] <- data.table::data.table(
        variable = variable,
        efectos_fijos = nombre_fe,
        n = stats::nobs(ajuste),
        sd_original = stats::sd(muestra[[variable]], na.rm = TRUE),
        sd_residuo = stats::sd(stats::resid(ajuste), na.rm = TRUE)
      )
    }
  }
  diagnostico_residual <- data.table::rbindlist(diagnosticos)
  cat("\nDesviación estándar original y residual tras absorber efectos fijos:\n")
  print(diagnostico_residual)

  modelos <- list()
  modelos_no_estimables <- list()
  metadatos <- list()
  diagnosticos_muestra_regimen <- list()
  tidy_modelos <- list()
  inferencia_wildcluster_provincia <- list()
  grupos_etable <- list()
  registrar_grupo_etable <- function(nombre, ids) {
    ids <- ids[ids %in% names(modelos)]
    if (length(ids) > 0) {
      grupos_etable[[nombre]] <<- unique(ids)
    }
  }
  formula_controles <- function(excluir = character()) {
    controles <- c("tp_sexo", "edad", "I(edad^2)", "tp_area", "sostenimiento")
    quitar <- intersect(excluir, c("tp_sexo", "tp_area", "sostenimiento"))
    controles <- controles[!vapply(controles, function(x) {
      x %in% quitar
    }, logical(1))]
    paste(controles, collapse = " + ")
  }
  formula_clima <- function(ventana) {
    lluvia <- paste0("prec_media_", ventana)
    humedad <- paste0("rh_media_", ventana)
    paste0(lluvia, " + I(", lluvia, "^2) + ", humedad)
  }
  formula_m4 <- function(exposicion, ventana = "lectivo", excluir = character()) {
    paste(
      exposicion,
      formula_controles(excluir),
      formula_clima(ventana),
      sep = " + "
    )
  }
  diagnostico_variacion_grupos <- list()
  diagnostico_variacion_celdas <- list()
  exposiciones_diagnostico <- c(
    "anom_tmax_lectivo",
    "dias_p90_10_lectivo"
  )
  for (exposicion in exposiciones_diagnostico) {
    rhs_m4 <- formula_m4(exposicion)
    controles_m4 <- setdiff(
      strsplit(rhs_m4, " + ", fixed = TRUE)[[1]],
      exposicion
    )
    variables_muestra <- unique(c(
      "z_inev_ciclo",
      all.vars(stats::as.formula(paste("~", rhs_m4))),
      "cell_id", "ciclo_regimen", "regimen", "ciclo", "dpa_prov"
    ))
    faltantes_muestra <- setdiff(variables_muestra, names(datos))
    if (length(faltantes_muestra) > 0L) {
      stop(
        "No se puede diagnosticar la variación de ", exposicion,
        "; faltan columnas: ", paste(faltantes_muestra, collapse = ", "),
        call. = FALSE
      )
    }
    muestra_variacion <- data.table::copy(datos)
    muestra_variacion <- muestra_variacion[
      stats::complete.cases(muestra_variacion[, ..variables_muestra])
    ]
    numericas_muestra <- variables_muestra[vapply(
      muestra_variacion[, ..variables_muestra],
      is.numeric,
      logical(1)
    )]
    for (variable in numericas_muestra) {
      muestra_variacion <- muestra_variacion[is.finite(get(variable))]
    }
    if (nrow(muestra_variacion) == 0L) {
      stop(
        "No hay observaciones completas para diagnosticar ",
        exposicion, ".",
        call. = FALSE
      )
    }

    rhs_controles <- paste(controles_m4, collapse = " + ")
    ajuste_celda <- fixest::feols(
      stats::as.formula(paste(exposicion, "~ 1 | cell_id + ciclo_regimen")),
      data = muestra_variacion
    )
    ajuste_provincia <- fixest::feols(
      stats::as.formula(paste(exposicion, "~ 1 | dpa_prov + ciclo_regimen")),
      data = muestra_variacion
    )
    ajuste_m4_exposicion <- fixest::feols(
      stats::as.formula(paste(
        exposicion, "~", rhs_controles, "| cell_id + ciclo_regimen"
      )),
      data = muestra_variacion
    )
    residuo_celda <- as.numeric(stats::residuals(ajuste_celda))
    residuo_provincia <- as.numeric(stats::residuals(ajuste_provincia))
    residuo_m4 <- as.numeric(stats::residuals(ajuste_m4_exposicion))
    if (any(vapply(
      list(residuo_celda, residuo_provincia, residuo_m4),
      function(x) length(x) != nrow(muestra_variacion) || any(!is.finite(x)),
      logical(1)
    ))) {
      stop(
        "La residualización de ", exposicion,
        " produjo valores incompletos o no finitos.",
        call. = FALSE
      )
    }

    diagnostico_residual <- data.table::rbindlist(list(
      diagnostico_residual,
      data.table::data.table(
        variable = exposicion,
        efectos_fijos = "M4_controles_celda_ciclo_regimen",
        n = stats::nobs(ajuste_m4_exposicion),
        sd_original = stats::sd(muestra_variacion[[exposicion]]),
        sd_residuo = stats::sd(residuo_m4)
      )
    ), use.names = TRUE, fill = TRUE)

    muestra_variacion[, residuo_fe_celda := residuo_celda]
    muestra_variacion[, residuo_fe_provincia := residuo_provincia]
    muestra_variacion[, residuo_m4 := residuo_m4]
    unidades <- list(
      regimen = list(columnas = "regimen", residual = "residuo_fe_celda"),
      ciclo = list(
        columnas = c("regimen", "ciclo"),
        residual = "residuo_fe_celda"
      ),
      celda = list(
        columnas = c("regimen", "cell_id"),
        residual = "residuo_fe_celda"
      ),
      provincia = list(
        columnas = c("regimen", "dpa_prov"),
        residual = "residuo_fe_provincia"
      )
    )
    for (unidad in names(unidades)) {
      especificacion <- unidades[[unidad]]
      tabla <- muestra_variacion[, .(
        N = .N,
        n_ciclos = data.table::uniqueN(ciclo),
        n_celdas = data.table::uniqueN(cell_id),
        n_provincias = data.table::uniqueN(dpa_prov),
        sd_original = stats::sd(get(exposicion)),
        sd_residuo_fe = stats::sd(get(especificacion$residual)),
        sd_residuo_m4 = stats::sd(get("residuo_m4"))
      ), by = eval(especificacion$columnas)]
      tabla[, `:=`(
        exposicion = exposicion,
        unidad = unidad
      )]
      diagnostico_variacion_grupos[[length(diagnostico_variacion_grupos) + 1L]] <-
        tabla
    }

    panel_exposicion <- muestra_variacion[, .(
      residuo_fe_celda = mean(residuo_fe_celda),
      residuo_m4 = mean(residuo_m4)
    ), by = .(regimen, ciclo, cell_id)]
    variacion_panel <- panel_exposicion[, .(
      ciclos_observados = data.table::uniqueN(ciclo),
      sd_residuo_fe_ciclos = sd_segura(residuo_fe_celda),
      sd_residuo_m4_ciclos = sd_segura(residuo_m4)
    ), by = .(regimen, cell_id)]
    resumen_celdas <- variacion_panel[, .(
      celdas_evaluadas = sum(ciclos_observados >= 2L),
      celdas_con_variacion_fe = sum(
        ciclos_observados >= 2L &
          is.finite(sd_residuo_fe_ciclos) &
          sd_residuo_fe_ciclos > sqrt(.Machine$double.eps)
      ),
      proporcion_celdas_con_variacion_fe =
        if (sum(ciclos_observados >= 2L) > 0L) {
          sum(
            ciclos_observados >= 2L &
              is.finite(sd_residuo_fe_ciclos) &
              sd_residuo_fe_ciclos > sqrt(.Machine$double.eps)
          ) / sum(ciclos_observados >= 2L)
        } else {
          NA_real_
        },
      celdas_con_variacion_m4 = sum(
        ciclos_observados >= 2L &
          is.finite(sd_residuo_m4_ciclos) &
          sd_residuo_m4_ciclos > sqrt(.Machine$double.eps)
      ),
      proporcion_celdas_con_variacion_m4 =
        if (sum(ciclos_observados >= 2L) > 0L) {
          sum(
            ciclos_observados >= 2L &
              is.finite(sd_residuo_m4_ciclos) &
              sd_residuo_m4_ciclos > sqrt(.Machine$double.eps)
          ) / sum(ciclos_observados >= 2L)
        } else {
          NA_real_
        }
    ), by = "regimen"]
    resumen_celdas[, exposicion := exposicion]
    diagnostico_variacion_celdas[[length(diagnostico_variacion_celdas) + 1L]] <-
      resumen_celdas
  }
  diagnostico_variacion_grupos <- data.table::rbindlist(
    diagnostico_variacion_grupos,
    use.names = TRUE,
    fill = TRUE
  )
  diagnostico_variacion_celdas <- data.table::rbindlist(
    diagnostico_variacion_celdas,
    use.names = TRUE,
    fill = TRUE
  )
  cat("\nVariación residual por régimen, ciclo, celda y provincia:\n")
  print(diagnostico_variacion_grupos)
  cat("\nProporción de celdas con variación entre ciclos:\n")
  print(diagnostico_variacion_celdas)

  wild_cluster_test <- function(
    muestra,
    outcome,
    rhs,
    exposicion,
    fe,
    cluster,
    estimate,
    B = 9999L,
    seed = 2026L
  ) {
    regresores_restringidos <- setdiff(
      strsplit(rhs, " + ", fixed = TRUE)[[1]],
      exposicion
    )
    if (length(regresores_restringidos) == 0L) {
      regresores_restringidos <- "1"
    }
    rhs_restringido <- paste(regresores_restringidos, collapse = " + ")
    ajuste_nulo <- fixest::feols(
      stats::as.formula(paste(outcome, "~", rhs_restringido, "|", fe)),
      data = muestra
    )
    ajuste_exposicion <- fixest::feols(
      stats::as.formula(paste(exposicion, "~", rhs_restringido, "|", fe)),
      data = muestra
    )
    residuo_nulo <- as.numeric(stats::residuals(ajuste_nulo))
    exposicion_residual <- as.numeric(stats::residuals(ajuste_exposicion))
    if (
      length(residuo_nulo) != nrow(muestra) ||
        length(exposicion_residual) != nrow(muestra) ||
        any(!is.finite(residuo_nulo)) ||
        any(!is.finite(exposicion_residual))
    ) {
      stop(
        "No se pudieron residualizar outcome y exposición para el wild ",
        "cluster bootstrap provincial.",
        call. = FALSE
      )
    }
    grupos <- split(
      seq_len(nrow(muestra)),
      as.integer(factor(muestra[[cluster]]))
    )
    n_grupos <- length(grupos)
    if (n_grupos != n_grupos_provinciales) {
      stop(
        "El wild cluster bootstrap provincial espera ", n_grupos_provinciales,
        " grupos territoriales (", n_provincias_administrativas,
        " provincias y el código 90, Zona No Delimitada) observados; hay ",
        n_grupos, ".",
        call. = FALSE
      )
    }
    numerador_cluster_nulo <- vapply(
      grupos,
      function(indice) {
        sum(exposicion_residual[indice] * residuo_nulo[indice])
      },
      numeric(1)
    )
    informacion_cluster <- vapply(
      grupos,
      function(indice) sum(exposicion_residual[indice]^2),
      numeric(1)
    )
    denominador <- sum(informacion_cluster)
    if (!is.finite(denominador) || denominador <= 0) {
      stop(
        "La exposición no tiene variación residual para el wild cluster ",
        "bootstrap provincial.",
        call. = FALSE
      )
    }
    estimate_fwl <- sum(numerador_cluster_nulo) / denominador
    if (abs(estimate_fwl - estimate) > 1e-7) {
      stop(
        "La estimación FWL no reproduce el coeficiente M4 antes del wild ",
        "cluster bootstrap.",
        call. = FALSE
      )
    }
    score_observado <- numerador_cluster_nulo -
      estimate_fwl * informacion_cluster
    ajuste_grupos <- n_grupos / (n_grupos - 1)
    std_error_cluster <- sqrt(
      ajuste_grupos * sum(score_observado^2) / denominador^2
    )
    if (!is.finite(std_error_cluster) || std_error_cluster <= 0) {
      stop(
        "El error estándar agrupado por provincia no es válido.",
        call. = FALSE
      )
    }
    statistic <- estimate_fwl / std_error_cluster
    set.seed(seed)
    signos <- matrix(
      sample(c(-1, 1), B * n_grupos, replace = TRUE),
      nrow = B,
      ncol = n_grupos
    )
    numerador_bootstrap <- as.vector(signos %*% numerador_cluster_nulo)
    beta_bootstrap <- numerador_bootstrap / denominador
    score_bootstrap <- signos * rep(
      numerador_cluster_nulo,
      each = B
    ) - beta_bootstrap %o% informacion_cluster
    se_bootstrap <- sqrt(
      ajuste_grupos * rowSums(score_bootstrap^2) / denominador^2
    )
    t_bootstrap <- beta_bootstrap / se_bootstrap
    if (length(t_bootstrap) != B || any(!is.finite(t_bootstrap))) {
      stop(
        "El wild cluster bootstrap produjo estadísticos no finitos; ",
        "no se reportará un valor p con repeticiones incompletas.",
        call. = FALSE
      )
    }
    p_bootstrap <- (1 + sum(abs(t_bootstrap) >= abs(statistic))) / (B + 1)
    data.table::data.table(
      term = exposicion,
      estimate = estimate_fwl,
      std.error = std_error_cluster,
      statistic = statistic,
      df_clusters = n_grupos - 1L,
      p.value = p_bootstrap,
      N = nrow(muestra),
      n_clusters = n_grupos,
      bootstrap_repeticiones = B,
      bootstrap = "wild cluster restricted-t, Rademacher",
      seed = seed
    )
  }
  ajustar <- function(
    id,
    bloque,
    escenario,
    muestra,
    outcome,
    rhs,
    fe = "cell_id + ciclo_regimen",
    cluster = "cell_id",
    peso = NULL,
    diagnosticar_regimen = FALSE,
    exposicion_diagnostico = NULL,
    exposicion_requerida = NULL
  ) {
    if (id %in% names(modelos)) {
      stop("Identificador de modelo duplicado: ", id, call. = FALSE)
    }
    formula <- stats::as.formula(paste(outcome, "~", rhs, "|", fe))
    variables_formula <- all.vars(formula)
    requeridas_modelo <- unique(c(
      variables_formula,
      cluster,
      if (!is.null(peso)) peso
    ))
    faltantes_modelo <- setdiff(requeridas_modelo, names(muestra))
    if (length(faltantes_modelo) > 0) {
      stop(
        "Modelo ", id, " requiere columnas ausentes: ",
        paste(faltantes_modelo, collapse = ", "),
        call. = FALSE
      )
    }
    muestra_modelo <- data.table::copy(data.table::as.data.table(muestra))
    muestra_modelo <- muestra_modelo[
      stats::complete.cases(muestra_modelo[, ..requeridas_modelo])
    ]
    numericas <- requeridas_modelo[vapply(
      muestra_modelo[, ..requeridas_modelo],
      is.numeric,
      logical(1)
    )]
    for (variable in numericas) {
      muestra_modelo <- muestra_modelo[is.finite(get(variable))]
    }
    if (!is.null(peso)) {
      muestra_modelo <- muestra_modelo[
        is.finite(get(peso)) & get(peso) > 0
      ]
    }
    if (nrow(muestra_modelo) == 0) {
      motivo <- paste0(
        "No estimable: cero observaciones completas para outcome, controles, ",
        "exposición y ponderador requeridos."
      )
      modelos_no_estimables[[id]] <<- motivo
      metadatos[[id]] <<- data.table::data.table(
        model_id = id,
        bloque = bloque,
        escenario = escenario,
        outcome = outcome,
        rhs = rhs,
        efectos_fijos = fe,
        cluster = cluster,
        peso = if (is.null(peso)) NA_character_ else peso,
        N = 0L,
        r2_within = NA_real_,
        n_clusters = 0L,
        exposicion_requerida = if (is.null(exposicion_requerida)) {
          NA_character_
        } else {
          exposicion_requerida
        },
        exposicion_estimable = FALSE,
        terminos_colineales = NA_character_,
        estado = motivo
      )
      tidy_modelos[[id]] <<- data.table::data.table(
        term = NA_character_,
        estimate = NA_real_,
        std.error = NA_real_,
        statistic = NA_real_,
        p.value = NA_real_,
        model_id = id,
        bloque = bloque,
        escenario = escenario,
        N = 0L,
        r2_within = NA_real_,
        n_clusters = 0L,
        peso = if (is.null(peso)) "sin ponderar" else peso,
        estado = motivo
      )
      cat("  ", id, ": ", motivo, "\n", sep = "")
      return(invisible(id))
    }
    if (diagnosticar_regimen) {
      if (is.null(exposicion_diagnostico) ||
          !exposicion_diagnostico %in% names(muestra_modelo)) {
        stop(
          "El modelo ", id,
          " requiere una exposición válida para diagnosticar regímenes.",
          call. = FALSE
        )
      }
      diagnostico_regimen <- muestra_modelo[, .(
        N = .N,
        n_celdas = data.table::uniqueN(cell_id),
        n_ciclos = data.table::uniqueN(ciclo),
        sd_exposicion = sd_segura(get(exposicion_diagnostico))
      ), by = .(regimen = as.character(regimen))]
      variacion_por_celda <- muestra_modelo[, .(
        sd_exposicion_celda = sd_segura(get(exposicion_diagnostico))
      ), by = .(regimen = as.character(regimen), cell_id)]
      variacion_regimen <- variacion_por_celda[, .(
        celdas_evaluadas = .N,
        celdas_con_variacion = sum(
          is.finite(sd_exposicion_celda) & sd_exposicion_celda > 0
        )
      ), by = "regimen"]
      diagnostico_regimen <- merge(
        data.table::data.table(
          regimen = sort(unique(as.character(datos$regimen)))
        ),
        diagnostico_regimen,
        by = "regimen",
        all.x = TRUE,
        sort = FALSE
      )
      diagnostico_regimen <- merge(
        diagnostico_regimen,
        variacion_regimen,
        by = "regimen",
        all.x = TRUE,
        sort = FALSE
      )
      diagnostico_regimen[, model_id := id]
      diagnostico_regimen[, exposicion := exposicion_diagnostico]
      if (any(
        is.na(diagnostico_regimen$N) |
          diagnostico_regimen$N == 0L |
          is.na(diagnostico_regimen$n_celdas) |
          diagnostico_regimen$n_celdas == 0L |
          !is.finite(diagnostico_regimen$sd_exposicion) |
          diagnostico_regimen$sd_exposicion <= 0 |
          is.na(diagnostico_regimen$celdas_con_variacion) |
          diagnostico_regimen$celdas_con_variacion == 0L
      )) {
        stop(
          "El modelo ", id,
          " no tiene observaciones y variación within-celda positivas ",
          "en ambos regímenes.",
          call. = FALSE
        )
      }
      diagnosticos_muestra_regimen[[id]] <<- diagnostico_regimen
    }
    n_clusters <- data.table::uniqueN(muestra_modelo[[cluster]])
    if (n_clusters < 2) {
      stop("El modelo ", id, " tiene menos de 2 clústeres.", call. = FALSE)
    }
    cluster_formula <- stats::as.formula(paste0("~", cluster))
    peso_formula <- if (is.null(peso)) {
      NULL
    } else {
      stats::as.formula(paste0("~", peso))
    }
    ajuste <- tryCatch(
      fixest::feols(
        formula,
        data = muestra_modelo,
        cluster = cluster_formula,
        weights = peso_formula
      ),
      error = function(e) {
        stop(
          "Falló el modelo ", id, " (", escenario, "): ",
          conditionMessage(e),
          call. = FALSE
        )
      }
    )
    n_modelo <- stats::nobs(ajuste)
    if (n_modelo != nrow(muestra_modelo)) {
      stop(
        "El modelo ", id, " cambió el tamaño de muestra tras filtrar datos: ",
        nrow(muestra_modelo), " vs. ", n_modelo, ".",
        call. = FALSE
      )
    }
    coeficientes <- stats::coef(ajuste)
    exposicion_estimable <- if (is.null(exposicion_requerida)) {
      NA
    } else {
      exposicion_requerida %in% names(coeficientes)
    }
    if (identical(exposicion_estimable, FALSE)) {
      stop(
        "La exposición requerida '", exposicion_requerida,
        "' fue absorbida o es colineal en el modelo ", id, ".",
        call. = FALSE
      )
    }
    terminos_colineales <- ajuste$collin.var
    if (is.null(terminos_colineales)) {
      terminos_colineales <- character()
    }
    terminos_colineales <- paste(terminos_colineales, collapse = "; ")
    r2_within <- as.numeric(fixest::fitstat(
      ajuste, "wr2", simplify = TRUE
    ))[1]
    if (startsWith(id, "E_R6_cluster_dpa_prov_")) {
      if (!is.null(peso) || n_clusters != n_grupos_provinciales ||
          !identical(fe, "cell_id + ciclo_regimen")) {
        stop(
          "El wild cluster bootstrap provincial requiere el M4 no ponderado, ",
          "efectos fijos de celda y ciclo-régimen, y ",
          n_grupos_provinciales, " grupos territoriales (",
          n_provincias_administrativas,
          " provincias y el código 90, Zona No Delimitada).",
          call. = FALSE
        )
      }
      exposicion <- intersect(
        c("anom_tmax_lectivo", "dias_p90_10_lectivo"),
        strsplit(rhs, " + ", fixed = TRUE)[[1]]
      )
      if (length(exposicion) != 1L) {
        stop(
          "No se pudo identificar la exposición del modelo provincial ",
          id, ".",
          call. = FALSE
        )
      }
      resultado_wild <- wild_cluster_test(
        muestra = muestra_modelo,
        outcome = outcome,
        rhs = rhs,
        exposicion = exposicion,
        fe = fe,
        cluster = cluster,
        estimate = unname(stats::coef(ajuste)[[exposicion]])
      )
      resultado_wild[, model_id := id]
      inferencia_wildcluster_provincia[[id]] <<- resultado_wild
    }
    tidy <- data.table::as.data.table(broom::tidy(ajuste))
    tidy[, model_id := id]
    tidy[, bloque := bloque]
    tidy[, escenario := escenario]
    tidy[, N := n_modelo]
    tidy[, r2_within := r2_within]
    tidy[, n_clusters := n_clusters]
    tidy[, peso := if (is.null(peso)) "sin ponderar" else peso]
    modelos[[id]] <<- ajuste
    metadatos[[id]] <<- data.table::data.table(
      model_id = id,
      bloque = bloque,
      escenario = escenario,
      outcome = outcome,
      rhs = rhs,
      efectos_fijos = fe,
      cluster = cluster,
      peso = if (is.null(peso)) NA_character_ else peso,
      N = n_modelo,
      r2_within = r2_within,
      n_clusters = n_clusters,
      exposicion_requerida = if (is.null(exposicion_requerida)) {
        NA_character_
      } else {
        exposicion_requerida
      },
      exposicion_estimable = exposicion_estimable,
      terminos_colineales = terminos_colineales,
      estado = "estimado"
    )
    tidy_modelos[[id]] <<- tidy
    cat(
      "  ", id, ": N=", n_modelo, ", R2 within=",
      format(r2_within, digits = 5), ", clústeres=", n_clusters, "\n",
      sep = ""
    )
    invisible(id)
  }

  seccion("2. BLOQUE A — MODELOS PRINCIPALES")
  cat(
    "\nInterpretación M4/M5:\n",
    "- M4 es una proyección lineal condicional no ponderada: minimiza la ",
    "suma de residuos cuadrados en los estudiantes analíticos observados.\n",
    "- M5 minimiza la suma de residuos cuadrados ponderada por fex_inev; ",
    "bajo la validez del diseño y de los factores de expansión, apunta a la ",
    "proyección lineal condicional de la población representada por INEVAL.\n",
    "- M4 y M5 conservan muestra, outcome, controles y efectos fijos; ",
    "difieren en la contribución relativa de cada observación. Ninguno es ",
    "un efecto causal ni se selecciona por significancia estadística.\n",
    "- Se reportan lado a lado magnitud, dirección e incertidumbre. ",
    "Diferencias reflejan sensibilidad a composición y ponderación.\n",
    "- Dependencia agrupada principal: ",
    data.table::uniqueN(datos$cell_id), " celdas climáticas. El archivo ",
    "contiene además ", data.table::uniqueN(datos$dpa_cant),
    " cantones y ", n_grupos_provinciales, " grupos territoriales (",
    n_provincias_administrativas, " provincias y el código 90, Zona No ",
    "Delimitada); la robustez reagrupa alternativamente por cantón y ",
    "provincia.\n",
    sep = ""
  )
  exposiciones_principales <- c(
    anom_tmax = "anom_tmax_lectivo",
    dias_p90 = "dias_p90_10_lectivo"
  )
  ids_a <- character()
  controles_ind <- formula_controles()
  for (nombre in names(exposiciones_principales)) {
    exposicion <- exposiciones_principales[[nombre]]
    ids <- character()
    id <- paste0("A_", nombre, "_M1")
    ajustar(id, "A", "M1: FE ciclo_regimen", datos, "z_inev_ciclo",
      exposicion, fe = "ciclo_regimen",
      exposicion_requerida = exposicion)
    ids <- c(ids, id)
    id <- paste0("A_", nombre, "_M2")
    ajustar(id, "A", "M2: FE provincia + ciclo_regimen, controles individuales",
      datos, "z_inev_ciclo",
      paste(exposicion, controles_ind, sep = " + "),
      fe = "dpa_prov + ciclo_regimen",
      exposicion_requerida = exposicion)
    ids <- c(ids, id)
    id <- paste0("A_", nombre, "_M3")
    ajustar(id, "A", "M3: FE celda + ciclo_regimen, controles individuales",
      datos, "z_inev_ciclo",
      paste(exposicion, controles_ind, sep = " + "),
      exposicion_requerida = exposicion)
    ids <- c(ids, id)
    id <- paste0("A_", nombre, "_M4")
    ajustar(id, "A", "M4 preferido: FE celda + ciclo_regimen y clima",
      datos, "z_inev_ciclo",
      formula_m4(exposicion),
      diagnosticar_regimen = TRUE,
      exposicion_diagnostico = exposicion,
      exposicion_requerida = exposicion)
    ids <- c(ids, id)
    id <- paste0("A_", nombre, "_M5_ponderado")
    ajustar(id, "A", "M5: M4 ponderado por fex_inev",
      datos, "z_inev_ciclo",
      formula_m4(exposicion), peso = "fex_inev",
      diagnosticar_regimen = TRUE,
      exposicion_diagnostico = exposicion,
      exposicion_requerida = exposicion)
    ids <- c(ids, id)
    ids_a <- c(ids_a, ids)
  }
  registrar_grupo_etable("Bloque A — M1-M5 principales", ids_a)
  ids_sensibilidad <- character()
  exposiciones_sensibilidad <- c(
    anom_tmax_pre2021 = "anom_tmax_pre2021_lectivo",
    dias_p90_pre2021 = "dias_p90_pre2021_10_lectivo"
  )
  for (nombre in names(exposiciones_sensibilidad)) {
    exposicion <- exposiciones_sensibilidad[[nombre]]
    id <- paste0("A_sens_", nombre, "_M4")
    ajustar(
      id, "A", paste("Sensibilidad 2015-2020 M4", nombre),
      datos, "z_inev_ciclo", formula_m4(exposicion),
      diagnosticar_regimen = TRUE,
      exposicion_diagnostico = exposicion,
      exposicion_requerida = exposicion
    )
    ids_sensibilidad <- c(ids_sensibilidad, id)
    id <- paste0("A_sens_", nombre, "_M5_ponderado")
    ajustar(
      id, "A", paste("Sensibilidad 2015-2020 M5 ponderado", nombre),
      datos, "z_inev_ciclo", formula_m4(exposicion),
      peso = "fex_inev",
      diagnosticar_regimen = TRUE,
      exposicion_diagnostico = exposicion,
      exposicion_requerida = exposicion
    )
    ids_sensibilidad <- c(ids_sensibilidad, id)
  }
  registrar_grupo_etable(
    "Bloque A — sensibilidad con referencia 2015-2020",
    ids_sensibilidad
  )
  exposiciones_umbral <- c(
    dias_p95 = "dias_p95_10_lectivo",
    dias_30 = "dias_30_10_lectivo"
  )
  ids_sensibilidad_umbrales <- character()
  for (nombre in names(exposiciones_umbral)) {
    exposicion <- exposiciones_umbral[[nombre]]
    for (ponderado in c(FALSE, TRUE)) {
      estimador <- if (ponderado) "M5_ponderado" else "M4"
      id <- paste0("A_sens_umbral_", nombre, "_", estimador)
      ajustar(
        id,
        "A",
        paste("Sensibilidad umbral", nombre, estimador),
        datos,
        "z_inev_ciclo",
        formula_m4(exposicion),
        peso = if (ponderado) "fex_inev" else NULL,
        diagnosticar_regimen = TRUE,
        exposicion_diagnostico = exposicion,
        exposicion_requerida = exposicion
      )
      ids_sensibilidad_umbrales <- c(ids_sensibilidad_umbrales, id)
    }
  }
  registrar_grupo_etable(
    "Bloque A — sensibilidad de umbrales p95 y 30 C",
    ids_sensibilidad_umbrales
  )

  scopes <- list(
    Nacional = NULL,
    Costa_Galapagos = "Costa-Galapagos",
    Sierra_Amazonia = "Sierra-Amazonia"
  )
  subset_scope <- function(scope, muestra = datos) {
    if (is.null(scope)) muestra else muestra[regimen == scope]
  }

  seccion("3. BLOQUE B — REGÍMENES Y ASIGNATURAS")
  ids_b <- character()
  exposiciones_regimen <- c(
    anom_tmax = "anom_tmax_lectivo",
    dias_p90 = "dias_p90_10_lectivo",
    dias_30 = "dias_30_10_lectivo"
  )
  ids_b_regimen <- list()
  for (nombre_scope in names(scopes)[-1]) {
    scope <- scopes[[nombre_scope]]
    ids_scope <- character()
    for (nombre_exp in names(exposiciones_regimen)) {
      exposicion <- exposiciones_regimen[[nombre_exp]]
      for (ponderado in c(FALSE, TRUE)) {
        id <- paste(
          "B_regimen", clave_id(nombre_scope), nombre_exp,
          if (ponderado) "ponderado" else "sin_peso",
          sep = "_"
        )
        ajustar(
          id, "B", paste(nombre_scope, nombre_exp,
            if (ponderado) "ponderado" else "sin ponderar"),
          subset_scope(scope), "z_inev_ciclo",
          formula_m4(exposicion),
          peso = if (ponderado) "fex_inev" else NULL
        )
        ids_scope <- c(ids_scope, id)
      }
    }
    ids_b_regimen[[nombre_scope]] <- ids_scope
    ids_b <- c(ids_b, ids_scope)
    registrar_grupo_etable(
      paste0("Bloque B — régimen ", nombre_scope), ids_scope
    )
  }

  asignaturas <- list(
    inev = c(outcome = "z_inev_ciclo", peso = "fex_inev"),
    imat = c(outcome = "z_imat_ciclo", peso = "fex_imat"),
    ilyl = c(outcome = "z_ilyl_ciclo", peso = "fex_ilyl")
  )
  ids_b_asignatura <- list()
  for (asignatura in names(asignaturas)) {
    info <- asignaturas[[asignatura]]
    outcome <- unname(info[["outcome"]])
    peso_asig <- unname(info[["peso"]])
    for (nombre_scope in names(scopes)) {
      scope <- scopes[[nombre_scope]]
      ids_scope <- character()
      for (nombre_exp in c("anom_tmax", "dias_p90")) {
        exposicion <- exposiciones_principales[[nombre_exp]]
        for (ponderado in c(FALSE, TRUE)) {
          id <- paste(
            "B_asignatura", asignatura, clave_id(nombre_scope), nombre_exp,
            if (ponderado) "ponderado" else "sin_peso",
            sep = "_"
          )
          ajustar(
            id, "B", paste(asignatura, nombre_scope, nombre_exp,
              if (ponderado) "ponderado" else "sin ponderar"),
            subset_scope(scope), outcome,
            formula_m4(exposicion),
            peso = if (ponderado) peso_asig else NULL
          )
          ids_scope <- c(ids_scope, id)
        }
      }
      ids_b_asignatura[[paste(asignatura, nombre_scope, sep = "_")]] <- ids_scope
      ids_b <- c(ids_b, ids_scope)
      registrar_grupo_etable(
        paste("Bloque B — asignatura", asignatura, nombre_scope),
        ids_scope
      )
    }
  }
  ids_b_secundarios <- character()
  for (asignatura in resultados_secundarios) {
    outcome <- paste0("z_", asignatura, "_ciclo")
    for (nombre_exp in names(exposiciones_principales)) {
      exposicion <- exposiciones_principales[[nombre_exp]]
      id <- paste("B_secundario", asignatura, nombre_exp, sep = "_")
      ajustar(
        id, "B", paste("Secundario exploratorio sin ponderar",
          asignatura, nombre_exp),
        datos, outcome, formula_m4(exposicion)
      )
      ids_b_secundarios <- c(ids_b_secundarios, id)
    }
  }
  registrar_grupo_etable(
    "Bloque B — subdominios secundarios exploratorios, sin ponderar",
    ids_b_secundarios
  )

  seccion("4. BLOQUE C — BINS, VENTANAS Y PLACEBO")
  ids_c <- character()
  ids_bins <- list()
  tipos_bins <- list(
    relativos = c(
      "I(dias_z_tmax_lt_m1_lectivo / 10)",
      "I(dias_z_tmax_p1_p15_lectivo / 10)",
      "I(dias_z_tmax_gt_p15_lectivo / 10)"
    ),
    absolutos = c(
      "I(dias_tmax_lt20_lectivo / 10)",
      "I(dias_tmax_25_30_lectivo / 10)",
      "I(dias_tmax_gt30_lectivo / 10)"
    )
  )
  for (tipo in names(tipos_bins)) {
    ids_tipo <- character()
    for (nombre_scope in names(scopes)) {
      id <- paste("C_bins", tipo, clave_id(nombre_scope), sep = "_")
      rhs <- paste(
        c(tipos_bins[[tipo]], formula_controles(), formula_clima("lectivo")),
        collapse = " + "
      )
      ajustar(
        id, "C", paste("Bins", tipo, nombre_scope),
        subset_scope(scopes[[nombre_scope]]), "z_inev_ciclo", rhs
      )
      ids_tipo <- c(ids_tipo, id)
      ids_c <- c(ids_c, id)
    }
    ids_bins[[tipo]] <- ids_tipo
    registrar_grupo_etable(paste("Bloque C — bins", tipo), ids_tipo)
  }

  ventanas_modelo <- list(
    lectivo = "lectivo",
    cierre_3m = "cierre_3m",
    cierre_2m = "cierre_2m",
    placebo_post6m = "placebo_post6m",
    lectivo_mas_placebo = c("lectivo", "placebo_post6m")
  )
  ids_ventana <- list()
  for (nombre_exp in c("anom_tmax", "dias_p90")) {
    for (nombre_scope in names(scopes)) {
      ids_exp_scope <- character()
      for (nombre_ventana in names(ventanas_modelo)) {
        ventanas_usadas <- ventanas_modelo[[nombre_ventana]]
        terminos_exp <- vapply(ventanas_usadas, function(ventana) {
          if (nombre_exp == "anom_tmax") {
            paste0("anom_tmax_", ventana)
          } else {
            paste0("dias_p90_10_", ventana)
          }
        }, character(1))
        rhs <- paste(
          c(
            terminos_exp,
            formula_controles(),
            vapply(ventanas_usadas, formula_clima, character(1))
          ),
          collapse = " + "
        )
        id <- paste(
          "C_ventana", nombre_exp, clave_id(nombre_ventana),
          clave_id(nombre_scope), sep = "_"
        )
        ajustar(
          id, "C", paste(nombre_exp, nombre_ventana, nombre_scope),
          subset_scope(scopes[[nombre_scope]]), "z_inev_ciclo", rhs
        )
        ids_exp_scope <- c(ids_exp_scope, id)
        ids_c <- c(ids_c, id)
      }
      ids_ventana[[paste(nombre_exp, nombre_scope, sep = "_")]] <- ids_exp_scope
      registrar_grupo_etable(
        paste("Bloque C — ventanas", nombre_exp, nombre_scope),
        ids_exp_scope
      )
    }
  }

  seccion("5. BLOQUE D — HETEROGENEIDAD")
  ids_d <- character()
  moderadores <- c("tp_area", "sostenimiento", "tp_sexo")
  ids_heterogeneidad <- list()
  for (nombre_exp in c("anom_tmax", "dias_p90")) {
    exposicion <- exposiciones_principales[[nombre_exp]]
    for (moderador in moderadores) {
      controles <- formula_controles(excluir = moderador)
      rhs <- paste(
        paste0(exposicion, " * ", moderador),
        controles,
        formula_clima("lectivo"),
        sep = " + "
      )
      id_interaccion <- paste(
        "D_interaccion", nombre_exp, moderador, sep = "_"
      )
      ajustar(
        id_interaccion, "D", paste("Interacción", nombre_exp, moderador),
        datos, "z_inev_ciclo", rhs
      )
      ids_d <- c(ids_d, id_interaccion)
      ids_mod <- id_interaccion
      niveles <- levels(datos[[moderador]])
      for (nivel in niveles[!is.na(niveles)]) {
        id <- paste(
          "D_estratificado", nombre_exp, moderador, clave_id(nivel),
          sep = "_"
        )
        muestra <- datos[!is.na(get(moderador)) & as.character(get(moderador)) == nivel]
        ajustar(
          id, "D", paste("Efecto estratificado", nombre_exp, moderador, nivel),
          muestra, "z_inev_ciclo",
          paste(exposicion, formula_controles(excluir = moderador),
            formula_clima("lectivo"), sep = " + ")
        )
        ids_d <- c(ids_d, id)
        ids_mod <- c(ids_mod, id)
      }
      ids_heterogeneidad[[paste(nombre_exp, moderador, sep = "_")]] <- ids_mod
      registrar_grupo_etable(
        paste("Bloque D —", nombre_exp, "por", moderador),
        ids_mod
      )
    }
  }

  seccion("6. BLOQUE E — ROBUSTEZ")
  ids_e <- character()
  ids_robustez <- list()
  registrar_robustez <- function(nombre, id) {
    ids_robustez[[nombre]] <<- c(ids_robustez[[nombre]], id)
    ids_e <<- c(ids_e, id)
  }
  for (nombre_exp in c("anom_tmax", "dias_p90")) {
    exposicion <- exposiciones_principales[[nombre_exp]]
    id <- paste0("E_R1_inev_bruto_", nombre_exp)
    ajustar(
      id, "E", paste("R1 puntaje bruto", nombre_exp),
      datos, "inev", formula_m4(exposicion)
    )
    registrar_robustez("R1 puntaje bruto", id)

    muestra_geo <- datos[nivel_geo %in% c("amie", "parroquia")]
    id <- paste0("E_R2_geo_precisa_", nombre_exp)
    ajustar(
      id, "E", paste("R2 AMIE/parroquia", nombre_exp),
      muestra_geo, "z_inev_ciclo", formula_m4(exposicion)
    )
    registrar_robustez("R2 ubicación precisa", id)

    id <- paste0("E_R3_FE_escuela_", nombre_exp)
    ajustar(
      id, "E", paste("R3 FE escuela", nombre_exp),
      datos, "z_inev_ciclo", formula_m4(exposicion),
      fe = "amie_norm + ciclo_regimen"
    )
    registrar_robustez("R3 FE escuela", id)
  }

  subpanel_etnia <- datos[
    as.character(ciclo) %in% c("2021-2022", "2022-2023", "2023-2024") &
      !is.na(etnibee)
  ]
  for (nombre_exp in c("anom_tmax", "dias_p90")) {
    exposicion <- exposiciones_principales[[nombre_exp]]
    for (incluir in c(FALSE, TRUE)) {
      rhs <- formula_m4(exposicion)
      if (incluir) {
        rhs <- paste(rhs, "+ etnibee")
      }
      id <- paste0(
        "E_R4_etnia_", if (incluir) "con" else "sin", "_", nombre_exp
      )
      ajustar(
        id, "E", paste("R4 subpanel hasta 2023-2024",
          if (incluir) "con etnibee" else "sin etnibee", nombre_exp),
        subpanel_etnia, "z_inev_ciclo", rhs
      )
      registrar_robustez("R4 subpanel + etnibee", id)
    }
  }

  for (nombre_exp in c("anom_tmax", "dias_p90")) {
    exposicion <- exposiciones_principales[[nombre_exp]]

    sin_2021_2022 <- datos[
      as.character(ciclo) != "2021-2022"
    ]
    id <- paste0("E_R8_excluir_aprox_", nombre_exp)
    ajustar(
      id, "E", paste("R8 excluye 2021-2022 aproximado", nombre_exp),
      sin_2021_2022, "z_inev_ciclo", formula_m4(exposicion)
    )
    registrar_robustez("R8 excluye ciclo aproximado", id)

  }

  subpanel_isec <- datos[
    as.character(ciclo) %in% c("2021-2022", "2022-2023") &
      is.finite(isec)
  ]
  for (nombre_exp in c("anom_tmax", "dias_p90")) {
    exposicion <- exposiciones_principales[[nombre_exp]]
    for (incluir in c(FALSE, TRUE)) {
      rhs <- formula_m4(exposicion)
      if (incluir) {
        rhs <- paste(rhs, "+ isec")
      }
      id <- paste0(
        "E_R5_isec_", if (incluir) "con" else "sin", "_", nombre_exp
      )
      ajustar(
        id, "E", paste("R5 subpanel hasta 2022-2023",
          if (incluir) "con isec" else "sin isec", nombre_exp),
        subpanel_isec, "z_inev_ciclo", rhs
      )
      registrar_robustez("R5 subpanel + isec", id)
    }
  }

  for (nombre_exp in c("anom_tmax", "dias_p90")) {
    exposicion <- exposiciones_principales[[nombre_exp]]
    for (cluster in c("cell_id", "dpa_cant", "dpa_prov")) {
      id <- paste0("E_R6_cluster_", clave_id(cluster), "_", nombre_exp)
      ajustar(
        id, "E", paste("R6 clúster", cluster, nombre_exp),
        datos, "z_inev_ciclo", formula_m4(exposicion),
        cluster = cluster
      )
      registrar_robustez("R6 inferencia alternativa", id)
    }
  }
  if (!incluye_zona_no_delimitada) {
    stop(
      "La base no contiene el código 90 (Zona No Delimitada); no se puede ",
      "construir la sensibilidad solicitada.",
      call. = FALSE
    )
  }
  datos_sin_zona_no_delimitada <- datos[
    !is.na(dpa_prov) & as.character(dpa_prov) != "90"
  ]
  if (
    nrow(datos_sin_zona_no_delimitada) >= nrow(datos) ||
      nrow(datos_sin_zona_no_delimitada) == 0L
  ) {
    stop(
      "La sensibilidad sin código 90 no es un subconjunto propio no vacío ",
      "de la muestra.",
      call. = FALSE
    )
  }
  ids_sensibilidad_sin_zona <- character()
  for (nombre_exp in c("anom_tmax", "dias_p90")) {
    exposicion <- exposiciones_principales[[nombre_exp]]
    for (ponderado in c(FALSE, TRUE)) {
      estimador <- if (ponderado) "M5_ponderado" else "M4"
      id <- paste0(
        "E_R9_sin_zona_no_delimitada_", nombre_exp, "_", estimador
      )
      ajustar(
        id, "E",
        paste("R9 excluye código 90", nombre_exp, estimador),
        datos_sin_zona_no_delimitada, "z_inev_ciclo",
        formula_m4(exposicion),
        peso = if (ponderado) "fex_inev" else NULL,
        exposicion_requerida = exposicion
      )
      ids_sensibilidad_sin_zona <- c(ids_sensibilidad_sin_zona, id)
      registrar_robustez("R9 excluye zona no delimitada", id)
    }
  }
  id <- "E_R7_anom_tmean"
  ajustar(
    id, "E", "R7 anomalía de temperatura media diaria",
    datos, "z_inev_ciclo", formula_m4("anom_tmean_lectivo")
  )
  registrar_robustez("R7 temperatura media", id)
  for (nombre in names(ids_robustez)) {
    registrar_grupo_etable(
      paste("Bloque E —", nombre),
      ids_robustez[[nombre]]
    )
  }

  seccion("7. RESÚMENES TIDY Y TABLAS ETABLE")
  tidy_completo <- data.table::rbindlist(
    tidy_modelos,
    use.names = TRUE,
    fill = TRUE
  )
  sensibilidad_umbrales <- tidy_completo[
    model_id %in% ids_sensibilidad_umbrales &
      term %in% unname(exposiciones_umbral)
  ]
  if (
    length(unique(sensibilidad_umbrales$model_id)) !=
      length(ids_sensibilidad_umbrales) ||
      any(!is.finite(sensibilidad_umbrales$estimate)) ||
      any(!is.finite(sensibilidad_umbrales$std.error)) ||
      any(!is.finite(sensibilidad_umbrales$p.value))
  ) {
    stop(
      "La sensibilidad M4/M5 con umbrales p95 y 30 C no produjo cuatro ",
      "estimaciones finitas. Revise identificación y colinealidad.",
      call. = FALSE
    )
  }
  archivo_sensibilidad_umbrales <- file.path(
    dir_tablas, "modelos_sensibilidad_umbrales.csv"
  )
  data.table::fwrite(
    sensibilidad_umbrales,
    archivo_sensibilidad_umbrales,
    na = "NA"
  )
  cat(
    "\nSensibilidad de umbrales p95 y 30 C: ",
    archivo_sensibilidad_umbrales,
    " (misma fórmula M4/M5, sin cambiar la especificación principal).\n",
    sep = ""
  )
  sensibilidad_sin_zona <- tidy_completo[
    model_id %in% ids_sensibilidad_sin_zona &
      term %in% unname(exposiciones_principales)
  ]
  if (
    length(unique(sensibilidad_sin_zona$model_id)) !=
      length(ids_sensibilidad_sin_zona) ||
      any(!is.finite(sensibilidad_sin_zona$estimate)) ||
      any(!is.finite(sensibilidad_sin_zona$std.error)) ||
      any(!is.finite(sensibilidad_sin_zona$p.value))
  ) {
    stop(
      "La sensibilidad sin código 90 no produjo cuatro estimaciones finitas. ",
      "Revise identificación y colinealidad.",
      call. = FALSE
    )
  }
  archivo_sensibilidad_sin_zona <- file.path(
    dir_tablas, "modelos_sensibilidad_sin_zona_no_delimitada.csv"
  )
  data.table::fwrite(
    sensibilidad_sin_zona,
    archivo_sensibilidad_sin_zona,
    na = "NA"
  )
  cat(
    "\nSensibilidad sin código 90 (", n_provincias_administrativas,
    " provincias): ",
    archivo_sensibilidad_sin_zona,
    " (misma fórmula M4/M5, sin cambiar la especificación principal).\n",
    sep = ""
  )
  meta_completa <- data.table::rbindlist(
    metadatos,
    use.names = TRUE,
    fill = TRUE
  )
  ids_modelos_identificacion <- unlist(lapply(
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
  diagnostico_identificacion <- meta_completa[
    model_id %in% ids_modelos_identificacion
  ]
  if (
    nrow(diagnostico_identificacion) != length(ids_modelos_identificacion) ||
      any(diagnostico_identificacion$estado != "estimado") ||
      any(!diagnostico_identificacion$exposicion_estimable)
  ) {
    stop(
      "M1-M5 deben estimarse y conservar una exposición identificable; ",
      "revise observaciones y colinealidad antes de reportar resultados.",
      call. = FALSE
    )
  }
  diagnostico_muestra <- data.table::rbindlist(
    diagnosticos_muestra_regimen,
    use.names = TRUE,
    fill = TRUE
  )
  data.table::setorder(diagnostico_muestra, model_id, regimen)
  ids_modelos_nacionales <- c(
    "A_anom_tmax_M4", "A_anom_tmax_M5_ponderado",
    "A_dias_p90_M4", "A_dias_p90_M5_ponderado"
  )
  modelos_nacionales <- meta_completa[model_id %in% ids_modelos_nacionales]
  if (
    nrow(modelos_nacionales) != length(ids_modelos_nacionales) ||
      any(modelos_nacionales$N != nrow(datos)) ||
      any(modelos_nacionales$n_clusters != data.table::uniqueN(datos$cell_id))
  ) {
    stop(
      "Los M4/M5 principales no usan la muestra nacional completa y todas ",
      "las celdas climáticas: N esperado=", nrow(datos),
      ", celdas esperadas=", data.table::uniqueN(datos$cell_id), ".",
      call. = FALSE
    )
  }
  ids_modelos_sensibilidad <- paste0(
    "A_sens_", rep(names(exposiciones_sensibilidad), each = 2L),
    c("_M4", "_M5_ponderado")
  )
  if (!all(ids_modelos_sensibilidad %in% diagnostico_muestra$model_id)) {
    stop(
      "Falta el diagnóstico de muestra de algún modelo de sensibilidad ",
      "2015-2020.",
      call. = FALSE
    )
  }
  cat("\nDiagnóstico nacional por modelo y régimen:\n")
  print(diagnostico_muestra)
  cat(
    "\nM4/M5 principales validados: N=", nrow(datos),
    ", celdas climáticas=", data.table::uniqueN(datos$cell_id), ".\n",
    sep = ""
  )
  tablas_bloque <- list(
    A = file.path(dir_tablas, "tabla1_principal.csv"),
    B = file.path(dir_tablas, "tabla2_regimen_materias.csv"),
    C = file.path(dir_tablas, "tabla3_bins_ventanas_placebo.csv"),
    D = file.path(dir_tablas, "tabla4_heterogeneidad.csv"),
    E = file.path(dir_tablas, "tabla5_robustez.csv")
  )
  for (bloque in names(tablas_bloque)) {
    bloque_actual <- bloque
    tabla <- tidy_completo[get("bloque") == bloque_actual]
    data.table::fwrite(tabla, tablas_bloque[[bloque]], na = "NA")
    cat(
      "Tabla ", bloque, ": resultados/tablas/",
      basename(tablas_bloque[[bloque]]), " (", nrow(tabla),
      " filas tidy)\n",
      sep = ""
    )
    cat("\nResúmenes tidy — Bloque ", bloque, ":\n", sep = "")
    print(tabla[, .(
      model_id, escenario, term, estimate, std.error, p.value,
      N, r2_within, n_clusters
    )])
  }
  data.table::fwrite(
    diagnostico_residual,
    file.path(dir_tablas, "diagnostico_variacion_residual.csv"),
    na = "NA"
  )
  data.table::fwrite(
    diagnostico_variacion_grupos,
    file.path(dir_tablas, "diagnostico_variacion_grupos.csv"),
    na = "NA"
  )
  data.table::fwrite(
    diagnostico_variacion_celdas,
    file.path(dir_tablas, "diagnostico_variacion_celdas.csv"),
    na = "NA"
  )
  diagnostico_colinealidad <- meta_completa[, .(
    model_id,
    exposicion_requerida,
    exposicion_estimable,
    terminos_colineales
  )]
  data.table::fwrite(
    diagnostico_colinealidad,
    file.path(dir_tablas, "diagnostico_colinealidad.csv"),
    na = "NA"
  )
  data.table::fwrite(
    diagnostico_muestra,
    file.path(dir_tablas, "diagnostico_muestra_modelos_principales.csv"),
    na = "NA"
  )
  inferencia_wildcluster_completa <- data.table::rbindlist(
    inferencia_wildcluster_provincia,
    use.names = TRUE,
    fill = TRUE
  )
  ids_wildcluster_esperados <- c(
    "E_R6_cluster_dpa_prov_anom_tmax",
    "E_R6_cluster_dpa_prov_dias_p90"
  )
  if (!setequal(
    inferencia_wildcluster_completa$model_id,
    ids_wildcluster_esperados
  ) ||
      nrow(inferencia_wildcluster_completa) !=
        length(ids_wildcluster_esperados) ||
      any(!is.finite(inferencia_wildcluster_completa$std.error)) ||
      any(!is.finite(inferencia_wildcluster_completa$df_clusters)) ||
      any(!is.finite(inferencia_wildcluster_completa$p.value)) ||
      any(inferencia_wildcluster_completa$bootstrap_repeticiones != 9999L)) {
    stop(
      "El wild cluster bootstrap provincial no produjo resultados finitos para ",
      "las dos exposiciones principales.",
      call. = FALSE
    )
  }
  data.table::fwrite(
    inferencia_wildcluster_completa,
    file.path(dir_tablas, "inferencia_wildcluster_provincia.csv"),
    na = "NA"
  )
  cat(
    "\nInferencia provincial de pocos clústeres: wild cluster restricted-t ",
    "con pesos Rademacher y 9.999 repeticiones, ", n_grupos_provinciales,
    " grupos territoriales (", n_provincias_administrativas,
    " provincias y el código 90, Zona No Delimitada):\n",
    sep = ""
  )
  print(inferencia_wildcluster_completa)
  if (length(modelos_no_estimables) > 0) {
    cat("\nModelos no estimables por falta de observaciones completas:\n")
    for (id in names(modelos_no_estimables)) {
      cat("  ", id, ": ", modelos_no_estimables[[id]], "\n", sep = "")
    }
  }

  cat("\nTablas fixest::etable() por familia de modelos:\n")
  for (nombre_grupo in names(grupos_etable)) {
    ids <- grupos_etable[[nombre_grupo]]
    cat("\n--- ", nombre_grupo, " ---\n", sep = "")
    for (id in ids) {
      cat("\nModelo: ", id, "\n", sep = "")
      texto_etable <- capture.output(print(fixest::etable(
        modelos[[id]],
        fitstat = c("n", "wr2"),
        tex = FALSE
      )))
      cat(paste(texto_etable, collapse = "\n"), "\n")
    }
  }

  saveRDS(
    list(
      estimados = modelos,
      no_estimables = modelos_no_estimables,
      metadatos = meta_completa,
      diagnostico_muestra_regimen = diagnostico_muestra,
      auditoria_subdominios = auditoria_puntajes,
      diagnostico_subdominios = diagnostico_subdominios,
      inferencia_wildcluster_provincia = inferencia_wildcluster_completa,
      auditoria_diseno_muestral = auditoria_diseno_muestral
    ),
    archivo_modelos
  )
  cat("\nLista de modelos guardada en: resultados/modelos_econometricos.rds\n")
  cat("Directorio de figuras creado: resultados/figuras/\n")
  cat("\nInformación de sesión:\n")
  print(utils::sessionInfo())
  invisible(meta_completa)
}

main()
