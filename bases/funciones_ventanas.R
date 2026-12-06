construir_ventanas_aplicacion <- function(
  ciclo,
  regimen,
  fecha_inicio_lectivo,
  fecha_inicio_evaluacion,
  fecha_fin_evaluacion,
  estatus_aplicacion,
  fuente_aplicacion
) {
  fecha_inicio_lectivo <- as.Date(fecha_inicio_lectivo)
  fecha_inicio_evaluacion <- as.Date(fecha_inicio_evaluacion)
  fecha_fin_evaluacion <- as.Date(fecha_fin_evaluacion)
  if (
    is.na(fecha_inicio_lectivo) ||
      is.na(fecha_inicio_evaluacion) ||
      is.na(fecha_fin_evaluacion) ||
      fecha_inicio_evaluacion > fecha_fin_evaluacion
  ) {
    stop("Las fechas de aplicación o inicio lectivo no son válidas.", call. = FALSE)
  }

  anio_fin <- substr(ciclo, 6L, 9L)
  if (regimen == "Costa-Galapagos") {
    placebo_inicio_natural <- as.Date(paste0(anio_fin, "-03-01"))
    placebo_fin <- as.Date(paste0(anio_fin, "-08-31"))
  } else if (regimen == "Sierra-Amazonia") {
    placebo_inicio_natural <- as.Date(paste0(anio_fin, "-07-01"))
    placebo_fin <- as.Date(paste0(anio_fin, "-12-31"))
  } else {
    stop("Régimen no reconocido: ", regimen, call. = FALSE)
  }

  fechas <- data.frame(
    ventana = c(
      "lectivo", "cierre_3m", "cierre_2m",
      "placebo_post6m", "previo_30d", "previo_90d"
    ),
    fecha_inicio = c(
      fecha_inicio_lectivo,
      max(fecha_inicio_lectivo, fecha_fin_evaluacion - 89L),
      max(fecha_inicio_lectivo, fecha_fin_evaluacion - 59L),
      max(placebo_inicio_natural, fecha_fin_evaluacion + 1L),
      fecha_inicio_evaluacion - 30L,
      fecha_inicio_evaluacion - 90L
    ),
    fecha_fin = c(
      fecha_fin_evaluacion,
      fecha_fin_evaluacion,
      fecha_fin_evaluacion,
      placebo_fin,
      fecha_inicio_evaluacion - 1L,
      fecha_inicio_evaluacion - 1L
    ),
    estatus_aplicacion = estatus_aplicacion,
    fuente_aplicacion = fuente_aplicacion,
    stringsAsFactors = FALSE
  )

  invalidas <- fechas$fecha_inicio > fechas$fecha_fin
  if (any(invalidas)) {
    stop(
      "Ventana(s) vacía(s) para ", ciclo, " / ", regimen, ": ",
      paste(fechas$ventana[invalidas], collapse = ", "),
      call. = FALSE
    )
  }
  if (any(fechas$ventana %in% c("lectivo", "cierre_3m", "cierre_2m") &
      fechas$fecha_fin != fecha_fin_evaluacion)) {
    stop("Las ventanas lectivas/de cierre deben terminar en la evaluación.")
  }
  placebo <- fechas[fechas$ventana == "placebo_post6m", ]
  if (
    placebo$fecha_inicio <= fecha_fin_evaluacion ||
      placebo$fecha_fin <= fecha_fin_evaluacion
  ) {
    stop("La ventana placebo debe ocurrir después del cierre de evaluación.")
  }
  fechas
}

validar_cobertura_ventana <- function(
  fecha_inicio,
  fecha_fin,
  datos,
  variables,
  contexto,
  cobertura_minima = 0.8,
  minimo_dias = 30L
) {
  fecha_inicio <- as.Date(fecha_inicio)
  fecha_fin <- as.Date(fecha_fin)
  dias_esperados <- as.integer(fecha_fin - fecha_inicio) + 1L
  if (is.na(dias_esperados) || dias_esperados < 1L) {
    stop("Fechas inválidas en ", contexto, ".", call. = FALSE)
  }
  faltan_columnas <- setdiff(c("fecha", variables), names(datos))
  if (length(faltan_columnas) > 0L) {
    stop(
      "Faltan columnas de cobertura en ", contexto, ": ",
      paste(faltan_columnas, collapse = ", "),
      call. = FALSE
    )
  }

  fechas_observadas <- as.Date(datos$fecha)
  if (any(
    is.na(fechas_observadas) |
      fechas_observadas < fecha_inicio |
      fechas_observadas > fecha_fin
  )) {
    stop("Fechas fuera de la ventana en ", contexto, ".", call. = FALSE)
  }
  if (anyDuplicated(fechas_observadas)) {
    stop("Fechas diarias duplicadas en ", contexto, ".", call. = FALSE)
  }

  minimo_requerido <- min(
    dias_esperados,
    max(as.integer(minimo_dias), ceiling(cobertura_minima * dias_esperados))
  )
  dias_disponibles <- length(fechas_observadas)
  validos_por_variable <- vapply(
    variables,
    function(variable) as.integer(sum(
      is.finite(datos[[variable]]) & datos[[variable]] != -999,
      na.rm = TRUE
    )),
    integer(1)
  )
  if (
    dias_disponibles < minimo_requerido ||
      any(validos_por_variable < minimo_requerido)
  ) {
    detalle <- paste(
      paste0(names(validos_por_variable), "=", validos_por_variable),
      collapse = ", "
    )
    stop(
      "Cobertura insuficiente en ", contexto, ": ",
      dias_disponibles, "/", dias_esperados,
      " días disponibles; mínimo ", minimo_requerido,
      "; días válidos por variable: ", detalle, ".",
      call. = FALSE
    )
  }

  data.frame(
    dias_esperados = dias_esperados,
    dias_disponibles = dias_disponibles,
    dias_minimos_requeridos = minimo_requerido,
    as.list(validos_por_variable),
    stringsAsFactors = FALSE
  )
}

auditar_serie_diaria <- function(
  datos,
  fecha_inicio,
  fecha_fin,
  variables
) {
  requeridas <- c("cell_id", "fecha", variables)
  faltantes <- setdiff(requeridas, names(datos))
  if (length(faltantes) > 0L) {
    stop(
      "Faltan columnas para auditar la serie diaria: ",
      paste(faltantes, collapse = ", "),
      call. = FALSE
    )
  }
  if (any(is.na(datos$cell_id) | !nzchar(as.character(datos$cell_id)))) {
    stop("No se puede auditar una serie con cell_id faltante.", call. = FALSE)
  }

  fecha_inicio <- as.Date(fecha_inicio)
  fecha_fin <- as.Date(fecha_fin)
  dias_esperados <- seq.Date(fecha_inicio, fecha_fin, by = "day")
  if (
    is.na(fecha_inicio) || is.na(fecha_fin) ||
      fecha_inicio > fecha_fin || length(dias_esperados) == 0L
  ) {
    stop("El calendario esperado de la serie diaria no es válido.", call. = FALSE)
  }

  fechas <- as.Date(datos$fecha)
  celdas <- unique(as.character(datos$cell_id))
  auditorias <- lapply(celdas, function(celda) {
    indices <- which(as.character(datos$cell_id) == celda)
    fechas_celda <- fechas[indices]
    dentro <- !is.na(fechas_celda) &
      fechas_celda >= fecha_inicio & fechas_celda <= fecha_fin
    fechas_dentro <- fechas_celda[dentro]
    unicas <- unique(fechas_dentro)
    faltan_fechas <- setdiff(dias_esperados, unicas)
    brechas <- rle(dias_esperados %in% faltan_fechas)
    longitud_brecha <- if (any(brechas$values)) {
      max(brechas$lengths[brechas$values])
    } else {
      0L
    }
    n_brechas <- sum(brechas$values)
    valores <- lapply(variables, function(variable) {
      datos[[variable]][indices][dentro]
    })
    names(valores) <- variables
    invalidos <- vapply(valores, function(x) {
      sum(!is.finite(x) | x == -999, na.rm = TRUE)
    }, integer(1))
    invalidos[is.na(invalidos)] <- 0L
    validos <- vapply(valores, function(x) {
      sum(is.finite(x) & x != -999, na.rm = TRUE)
    }, integer(1))

    coordenadas_distintas <- NA_integer_
    if (all(c("lon_grid", "lat_grid") %in% names(datos))) {
      coordenadas <- unique(data.frame(
        lon_grid = datos$lon_grid[indices],
        lat_grid = datos$lat_grid[indices]
      ))
      coordenadas_distintas <- nrow(coordenadas)
    }

    resultado <- list(
      cell_id = celda,
      coordenadas_distintas = coordenadas_distintas,
      dias_esperados = length(dias_esperados),
      observaciones = sum(dentro),
      dias_unicos = length(unicas),
      duplicados = sum(duplicated(fechas_dentro)),
      dias_faltantes = length(faltan_fechas),
      cobertura_pct = 100 * length(unicas) / length(dias_esperados),
      interrupciones = n_brechas,
      max_dias_consecutivos_faltantes = longitud_brecha,
      fechas_invalidas = sum(is.na(fechas_celda)),
      observaciones_fuera_periodo = sum(
        !is.na(fechas_celda) &
          (fechas_celda < fecha_inicio | fechas_celda > fecha_fin)
      )
    )
    for (variable in variables) {
      resultado[[paste0("invalidos_", variable)]] <- unname(invalidos[variable])
      resultado[[paste0("validos_", variable)]] <- unname(validos[variable])
    }

    if (all(c("PRECTOTCORR", "RH2M", "T2M_MIN", "T2M", "T2M_MAX") %in%
        variables)) {
      valores_ventana <- lapply(valores, as.numeric)
      nombres <- names(valores_ventana)
      names(valores_ventana) <- nombres
      resultado$precipitacion_negativa <- sum(
        valores_ventana$PRECTOTCORR < 0,
        na.rm = TRUE
      )
      resultado$humedad_fuera_0_100 <- sum(
        valores_ventana$RH2M < 0 | valores_ventana$RH2M > 100,
        na.rm = TRUE
      )
      temperatura_completa <- is.finite(valores_ventana$T2M_MIN) &
        is.finite(valores_ventana$T2M) &
        is.finite(valores_ventana$T2M_MAX)
      resultado$orden_temperatura_invalido <- sum(
        temperatura_completa &
          (valores_ventana$T2M_MIN > valores_ventana$T2M |
            valores_ventana$T2M > valores_ventana$T2M_MAX),
        na.rm = TRUE
      )
    }
    as.data.frame(resultado, stringsAsFactors = FALSE, check.names = FALSE)
  })

  resultado <- do.call(rbind, auditorias)
  rownames(resultado) <- NULL
  resultado[order(resultado$cell_id), , drop = FALSE]
}
