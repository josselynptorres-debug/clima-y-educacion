#!/usr/bin/env Rscript

paquetes <- c("data.table", "dplyr", "fixest", "broom")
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

  variables_puntaje_auditoria <- c(
    "inev", "imat", "ilyl", "icn", "ies",
    "ifis", "iqui", "ibio", "ihis", "ifil", "ied"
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
      datos[, .(
        variable = variable,
        validos = sum(is.finite(get(variable))),
        faltantes = sum(!is.finite(get(variable))),
        pct_validos = 100 * sum(is.finite(get(variable))) / .N
      ), by = ciclo]
    }
  ))
  data.table::setorder(auditoria_puntajes, variable, ciclo)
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
  cat("\nCobertura de subdominios por ciclo:\n")
  print(auditoria_puntajes)

  outcomes_raw <- c("inev", "imat", "ilyl", "icn", "ies")
  exigidas <- c(
    outcomes_raw, "ciclo", "regimen", "es_regeva", "edad", "tp_sexo",
    "tp_area", "sostenimiento", "fex_inev", "fex_imat", "fex_ilyl",
    "fex_icn", "fex_ies", "cell_id", "dpa_prov", "dpa_cant",
    "amie_norm", "nivel_geo", "isec", "etnibee"
  )
  exigir_columnas(datos, exigidas, "bases/base_maestra_bachillerato.rds")
  variables_clima_requeridas <- c(
    "anom_tmax_lectivo", "anom_tmean_lectivo",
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
    " | provincias: ", data.table::uniqueN(datos$dpa_prov),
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
  tidy_modelos <- list()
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
  ajustar <- function(
    id,
    bloque,
    escenario,
    muestra,
    outcome,
    rhs,
    fe = "cell_id + ciclo_regimen",
    cluster = "cell_id",
    peso = NULL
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
    r2_within <- as.numeric(fixest::fitstat(
      ajuste, "wr2", simplify = TRUE
    ))[1]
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
    "- M4 usa OLS con pesos unitarios: estima la asociación promedio ",
    "condicional entre exposición y resultado dentro de la muestra analítica ",
    "de estudiantes observada, manteniendo efectos fijos y controles.\n",
    "- M5 usa como pesos los factores de expansión del resultado INEVAL: ",
    "estima el mismo tipo de asociación reponderada hacia la población ",
    "representada por el diseño muestral de INEVAL; no cambia el outcome ni ",
    "los controles.\n",
    "- M4 y M5 se presentan juntas; las diferencias reflejan composición ",
    "ponderada/alcance poblacional, no superioridad basada en p-valor.\n",
    "- Dependencia agrupada principal: 64 celdas climáticas. El archivo ",
    "contiene además 160 cantones y 25 provincias. Se reportan clústeres ",
    "alternativos por cantón y provincia en la batería de robustez.\n",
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
      exposicion, fe = "ciclo_regimen")
    ids <- c(ids, id)
    id <- paste0("A_", nombre, "_M2")
    ajustar(id, "A", "M2: FE provincia + ciclo_regimen, controles individuales",
      datos, "z_inev_ciclo",
      paste(exposicion, controles_ind, sep = " + "),
      fe = "dpa_prov + ciclo_regimen")
    ids <- c(ids, id)
    id <- paste0("A_", nombre, "_M3")
    ajustar(id, "A", "M3: FE celda + ciclo_regimen, controles individuales",
      datos, "z_inev_ciclo",
      paste(exposicion, controles_ind, sep = " + "))
    ids <- c(ids, id)
    id <- paste0("A_", nombre, "_M4")
    ajustar(id, "A", "M4 preferido: FE celda + ciclo_regimen y clima",
      datos, "z_inev_ciclo",
      formula_m4(exposicion))
    ids <- c(ids, id)
    id <- paste0("A_", nombre, "_M5_ponderado")
    ajustar(id, "A", "M5: M4 ponderado por fex_inev",
      datos, "z_inev_ciclo",
      formula_m4(exposicion), peso = "fex_inev")
    ids <- c(ids, id)
    ids_a <- c(ids_a, ids)
  }
  registrar_grupo_etable("Bloque A — cinco especificaciones por exposición", ids_a)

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
    ilyl = c(outcome = "z_ilyl_ciclo", peso = "fex_ilyl"),
    icn = c(outcome = "z_icn_ciclo", peso = "fex_icn"),
    ies = c(outcome = "z_ies_ciclo", peso = "fex_ies")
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
  meta_completa <- data.table::rbindlist(
    metadatos,
    use.names = TRUE,
    fill = TRUE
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
      metadatos = meta_completa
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
