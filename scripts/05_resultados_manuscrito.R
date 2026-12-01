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
  for (archivo in c(archivo_base, archivo_clima, archivo_modelos)) {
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
  auditoria_subdominios <- data.table::rbindlist(lapply(
    puntajes,
    function(variable) {
      if (!variable %in% names(base)) {
        return(data.table(
          ciclo = character(),
          variable = character(),
          validos = integer(),
          faltantes = integer()
        ))
        auditoria_subdominios[, pct_validos :=
          100 * validos / (validos + faltantes)]
      }
      base[, .(
        variable = variable,
        validos = sum(is.finite(get(variable))),
        faltantes = sum(!is.finite(get(variable)))
      ), by = .(ciclo = as.character(ciclo))]
    }
  ))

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

  resumen <- list(
    metadatos = metadatos,
    muestra_ciclo_regimen = muestra_ciclo_regimen,
    disponibilidad_puntajes = disponibilidad_puntajes,
    auditoria_subdominios = auditoria_subdominios,
    cobertura = cobertura,
    modelos_principales = modelos_principales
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
    cobertura,
    file.path(dir_tablas, "cobertura_manuscrito.csv"),
    na = "NA"
  )
  data.table::fwrite(
    modelos_principales,
    file.path(dir_tablas, "modelos_principales_manuscrito.csv"),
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

  cat("Resumen reproducible guardado en resultados/resumen_manuscrito.rds\n")
  cat("Tablas de manuscrito guardadas en resultados/tablas/\n")
  cat("Figuras guardadas en resultados/figuras/\n")
  invisible(resumen)
}

main()
