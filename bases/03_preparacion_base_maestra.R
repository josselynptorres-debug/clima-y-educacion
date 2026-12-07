#!/usr/bin/env Rscript

paquetes <- c("data.table", "dplyr", "stringr", "readxl")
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
  library(stringr)
  library(readxl)
})

main <- function() {
  argumentos <- commandArgs(trailingOnly = FALSE)
  archivo_script <- stringr::str_match(
    argumentos[stringr::str_detect(argumentos, "^--file=")],
    "^--file=(.*)$"
  )[, 2]

  if (length(archivo_script) > 0 && !is.na(archivo_script[1])) {
    bases_dir <- dirname(normalizePath(
      archivo_script[1],
      winslash = "/",
      mustWork = TRUE
    ))
  } else if (basename(getwd()) == "bases") {
    bases_dir <- normalizePath(getwd(), winslash = "/", mustWork = TRUE)
  } else {
    bases_dir <- normalizePath(
      file.path(getwd(), "bases"),
      winslash = "/",
      mustWork = TRUE
    )
  }
  source(file.path(bases_dir, "funciones_ventanas.R"), local = TRUE)

  raiz_proyecto <- dirname(bases_dir)
  ruta_visible <- function(ruta) {
    ruta_norm <- normalizePath(ruta, winslash = "/", mustWork = FALSE)
    raiz_norm <- normalizePath(raiz_proyecto, winslash = "/", mustWork = FALSE)
    prefijo <- paste0(raiz_norm, "/")
    if (startsWith(ruta_norm, prefijo)) {
      substring(ruta_norm, nchar(prefijo) + 1L)
    } else {
      basename(ruta_norm)
    }
  }

  reporte_path <- file.path(bases_dir, "reporte_base_maestra.txt")
  sink(reporte_path, split = TRUE)
  on.exit(sink(), add = TRUE)

  linea <- paste(rep("=", 78), collapse = "")
  seccion <- function(titulo) {
    cat("\n", linea, "\n", titulo, "\n", linea, "\n", sep = "")
  }
  resolver_archivo <- function(patron, extension) {
    disponibles <- list.files(bases_dir, full.names = TRUE)
    encontrados <- disponibles[
      stringr::str_detect(
        basename(disponibles),
        stringr::regex(
          paste0("^", patron, ".*\\.", extension, "$"),
          ignore_case = TRUE
        )
      )
    ]
    if (length(encontrados) != 1) {
      stop(
        "Se esperaba exactamente un archivo ", patron, " (*.", extension,
        ") en ", bases_dir, "; encontrados: ", length(encontrados),
        call. = FALSE
      )
    }
    encontrados
  }
  leer_ineval <- function(archivo, separador) {
    data.table::fread(
      archivo,
      sep = separador,
      colClasses = "character",
      na.strings = c("", "NA"),
      data.table = TRUE,
      showProgress = FALSE
    )
  }
  estandarizar_codigo <- function(x, ancho) {
    x <- stringr::str_trim(as.character(x))
    x <- stringr::str_replace(x, "\\.0+$", "")
    x[!is.na(x) & x == ""] <- NA_character_
    stringr::str_pad(x, width = ancho, side = "left", pad = "0")
  }
  estandarizar_amie <- function(x) {
    x <- stringr::str_to_upper(as.character(x))
    x <- stringr::str_replace_all(stringr::str_trim(x), "\\s+", "")
    x[!is.na(x) & x == ""] <- NA_character_
    x
  }
  parsear_numero <- function(x) {
    x <- stringr::str_trim(as.character(x))
    x[x %in% c("", "NA", "999999", "999998", "-999", "-9999")] <- NA_character_
    ambos_separadores <- !is.na(x) & stringr::str_detect(x, fixed(",")) &
      stringr::str_detect(x, fixed("."))
    x[ambos_separadores] <- stringr::str_replace_all(
      stringr::str_replace_all(x[ambos_separadores], fixed("."), ""),
      fixed(","),
      "."
    )
    solo_coma <- !is.na(x) & stringr::str_detect(x, fixed(","))
    x[solo_coma] <- stringr::str_replace_all(x[solo_coma], fixed(","), ".")
    suppressWarnings(as.numeric(x))
  }
  media_valida <- function(x) {
    x <- x[is.finite(x)]
    if (length(x) == 0) NA_real_ else mean(x)
  }
  sd_valida <- function(x) {
    x <- x[is.finite(x)]
    if (length(x) < 2) NA_real_ else stats::sd(x)
  }
  percentil_valido <- function(x, p) {
    x <- x[is.finite(x)]
    if (length(x) == 0) {
      NA_real_
    } else {
      unname(stats::quantile(x, probs = p, names = FALSE, type = 7))
    }
  }
  etiqueta_codigo <- function(x, mapa) {
    unname(mapa[as.character(x)])
  }
  imprimir_etiquetas <- function(archivo, periodo, variables) {
    cat("\nDiccionario ", periodo, ": ", basename(archivo), "\n", sep = "")
    encontrados <- setNames(rep(FALSE, length(variables)), variables)
    for (hoja in readxl::excel_sheets(archivo)) {
      dic <- as.data.frame(readxl::read_excel(
        archivo,
        sheet = hoja,
        col_types = "text",
        .name_repair = "unique_quiet"
      ), stringsAsFactors = FALSE)
      if (nrow(dic) == 0 || ncol(dic) == 0) {
        next
      }
      matriz <- as.matrix(dic)
      filas <- lapply(seq_len(nrow(matriz)), function(i) {
        tolower(trimws(as.character(matriz[i, ])))
      })
      for (variable in variables) {
        indices <- which(vapply(filas, function(fila) {
          any(fila == tolower(variable), na.rm = TRUE)
        }, logical(1)))
        if (length(indices) > 0) {
          encontrados[variable] <- TRUE
          cat("\nHoja '", hoja, "'; variable ", variable, ":\n", sep = "")
          print(dic[indices, , drop = FALSE], row.names = FALSE)
        }
      }
    }
    sin_etiquetas <- names(encontrados)[!encontrados]
    if (length(sin_etiquetas) > 0) {
      cat(
        "\nSin filas de etiquetas explícitas en este diccionario: ",
        paste(sin_etiquetas, collapse = ", "),
        "\n",
        sep = ""
      )
    }
  }

  cat("PREPARACIÓN DE BASE MAESTRA: TERCERO DE BACHILLERATO\n")
  cat("Fecha de ejecución: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n", sep = "")
  cat("Carpeta de datos: ", ruta_visible(bases_dir), "\n", sep = "")

  periodos <- c("SEST22", "SEST23", "SEST24", "SEST25")
  variables_auditoria <- c(
    "estado_eval", "financiamiento", "sostenimiento",
    "tp_sexo", "tp_area", "etnibee"
  )
  datos_por_periodo <- vector("list", length(periodos))
  names(datos_por_periodo) <- periodos

  seccion("1. AUDITORÍA DE CATEGORÍAS Y DATOS DE PUNTAJE")
  for (periodo in periodos) {
    archivo <- resolver_archivo(periodo, "csv")
    separador <- if (periodo == "SEST24") "," else ";"
    datos <- leer_ineval(archivo, separador)
    if (!"grado" %in% names(datos)) {
      stop("Falta la columna grado en ", basename(archivo), call. = FALSE)
    }
    datos <- datos[grado == "3"]
    for (variable in variables_auditoria) {
      if (!variable %in% names(datos)) {
        datos[, (variable) := NA_character_]
      }
    }
    datos_por_periodo[[periodo]] <- datos
    cat(
      "\n--- ", periodo, " | ciclo ",
      paste(unique(datos$ciclo), collapse = ", "),
      " | registros grado 3: ", nrow(datos), " ---\n",
      sep = ""
    )
    cat("\nEstado de evaluación vs. is.na(inev):\n")
    if ("inev" %in% names(datos)) {
      print(table(datos$estado_eval, is.na(datos$inev), useNA = "ifany"))
    } else {
      cat("No existe la columna inev.\n")
    }
    cat("\nEstado de evaluación vs. is.na(imat):\n")
    if ("imat" %in% names(datos)) {
      print(table(datos$estado_eval, is.na(datos$imat), useNA = "ifany"))
    } else {
      cat("No existe la columna imat.\n")
    }
    for (variable in c(
      "financiamiento", "sostenimiento", "tp_sexo", "tp_area", "etnibee"
    )) {
      cat("\nFrecuencias de ", variable, ":\n", sep = "")
      print(table(datos[[variable]], useNA = "ifany"))
    }

    diccionario <- resolver_archivo(paste0(periodo, "_diccionario"), "xlsx")
    imprimir_etiquetas(diccionario, periodo, variables_auditoria)
  }
  cat(
    "\nNota de diccionarios: SEST22 no explicita varias etiquetas observadas ",
    "distintas del código 1. Para las categorías no documentadas allí se ",
    "armonizan las etiquetas comunes de SEST23-SEST25; en particular, ",
    "estado_eval = 2 se interpreta como Evaluado según esos tres diccionarios.\n",
    sep = ""
  )

  seccion("2. LIMPIEZA Y ARMONIZACIÓN DE MICRODATOS")
  columnas_base <- c(
    "ciclo", "grado", "estado_eval", "amie", "nm_regi",
    "es_regeva", "id_prov", "id_cant", "id_parr", "financiamiento",
    "sostenimiento", "tp_sexo", "na_eano", "tp_area", "etnibee",
    "inev", "imat", "ilyl", "icn", "ies", "ifis", "iqui", "ibio",
    "ihis", "ifil", "ied", "fex_inev", "fex_imat", "fex_ilyl",
    "fex_icn", "fex_ies", "isec", "quintil"
  )
  puntajes <- c(
    "inev", "imat", "ilyl", "icn", "ies", "ifis", "iqui",
    "ibio", "ihis", "ifil", "ied"
  )
  factores_expansion <- c(
    "fex_inev", "fex_imat", "fex_ilyl", "fex_icn", "fex_ies"
  )
  datos_limpios <- lapply(periodos, function(periodo) {
    datos <- data.table::copy(datos_por_periodo[[periodo]])
    faltantes <- setdiff(columnas_base, names(datos))
    for (variable in faltantes) {
      datos[, (variable) := NA_character_]
    }
    datos <- datos[, ..columnas_base]
    datos[, periodo := periodo]
    datos
  })
  estudiantes <- data.table::rbindlist(
    datos_limpios,
    use.names = TRUE,
    fill = TRUE
  )
  filas_iniciales <- nrow(estudiantes)

  conteo_especiales <- data.table::rbindlist(lapply(puntajes, function(variable) {
    valores <- as.character(estudiantes[[variable]])
    data.table::data.table(
      variable = variable,
      valores_especiales = sum(
        valores %in% c("999999", "999998", "-999", "-9999"),
        na.rm = TRUE
      )
    )
  }))
  cat("Valores especiales convertidos a NA en puntajes:\n")
  print(conteo_especiales)
  for (variable in c(puntajes, factores_expansion, "na_eano", "isec", "quintil")) {
    estudiantes[, (variable) := parsear_numero(get(variable))]
  }
  estudiantes[, `:=`(
    amie_norm = estandarizar_amie(amie),
    dpa_prov = estandarizar_codigo(id_prov, 2),
    dpa_cant = estandarizar_codigo(id_cant, 4),
    dpa_parr = estandarizar_codigo(id_parr, 6),
    anio_fin = as.integer(stringr::str_extract(ciclo, "\\d{4}$")),
    regimen = data.table::fcase(
      es_regeva == "1", "Costa-Galapagos",
      es_regeva == "2", "Sierra-Amazonia",
      default = NA_character_
    )
  )]
  estudiantes[, edad := anio_fin - na_eano]
  estudiantes[edad < 14 | edad > 30, edad := NA_real_]
  estudiantes[, estado_eval_label := etiqueta_codigo(
    estado_eval,
    c("1" = "Ausente", "2" = "Evaluado")
  )]
  estudiantes[, financiamiento_label := NA_character_]
  for (periodo in periodos) {
    periodo_actual <- periodo
    mapa_financiamiento <- if (periodo == "SEST22") {
      c("1" = "Público (Fiscal y Municipal)")
    } else {
      c(
        "1" = "Público (Fiscal y Municipal)",
        "2" = "Privado (Particular)",
        "3" = "Mixta (Fiscomisional)"
      )
    }
    estudiantes[get("periodo") == periodo_actual, financiamiento_label := etiqueta_codigo(
      financiamiento,
      mapa_financiamiento
    )]
  }
  estudiantes[, sostenimiento_label := etiqueta_codigo(
    sostenimiento,
    c(
      "1" = "Particular",
      "2" = "Municipal",
      "3" = "Fiscomisional",
      "4" = "Fiscal"
    )
  )]
  estudiantes[, tp_sexo_codigo := tp_sexo]
  estudiantes[, tp_sexo := etiqueta_codigo(
    tp_sexo,
    c("1" = "Mujer", "2" = "Hombre")
  )]
  estudiantes[, tp_area_codigo := tp_area]
  estudiantes[, tp_area := etiqueta_codigo(
    tp_area,
    c("1" = "Rural", "2" = "Urbana")
  )]
  estudiantes[, etnibee_codigo := etnibee]
  estudiantes[, etnibee := etiqueta_codigo(
    etnibee,
    c(
      "1" = "Afroecuatoriano",
      "2" = "Montubio",
      "3" = "Indígena",
      "4" = "Mestizo/Blanco",
      "5" = "Otro"
    )
  )]
  tipo_por_sostenimiento <- c(
    "1" = "privado",
    "2" = "fiscomisional_municipal",
    "3" = "fiscomisional_municipal",
    "4" = "fiscal_publico"
  )
  tipo_por_financiamiento <- c(
    "1" = "fiscal_publico",
    "2" = "privado",
    "3" = "fiscomisional_municipal"
  )
  estudiantes[, tipo_sostenimiento := etiqueta_codigo(
    sostenimiento, tipo_por_sostenimiento
  )]
  estudiantes[, tipo_financiamiento := etiqueta_codigo(
    financiamiento, tipo_por_financiamiento
  )]
  estudiantes[periodo == "SEST22" & financiamiento != "1", tipo_financiamiento := NA_character_]
  estudiantes[, tipo_institucion := data.table::fcoalesce(
    tipo_sostenimiento,
    tipo_financiamiento
  )]

  cat("\nCruce armonizado de financiamiento vs. sostenimiento por periodo:\n")
  print(table(
    estudiantes$periodo,
    estudiantes$tipo_financiamiento,
    estudiantes$tipo_sostenimiento,
    useNA = "ifany"
  ))
  cat("\nFrecuencias de tipo_institucion por periodo:\n")
  print(table(estudiantes$periodo, estudiantes$tipo_institucion, useNA = "ifany"))
  cat(
    "\nCriterio tipo_institucion: sostenimiento tiene prioridad por ser más ",
    "detallado; financiamiento se usa solo cuando sostenimiento falta. ",
    "SEST22 solo documenta explícitamente el código 1 de financiamiento; sus ",
    "otros códigos quedan sin etiqueta y no se usan como fallback. Además, ",
    "el cruce muestra que su código 2 de financiamiento mezcla sostenimientos ",
    "Particular y Fiscomisional. Se conserva la codificación de sostenimiento ",
    "para armonizar esos casos.\n",
    sep = ""
  )

  estudiantes[, inev_valido := is.finite(inev)]
  estudiantes[, estado_evaluado := estado_eval == "2"]
  n_solo_inev <- sum(estudiantes$inev_valido)
  validos <- estudiantes$inev_valido &
    !is.na(estudiantes$estado_evaluado) &
    estudiantes$estado_evaluado
  filas_finales <- sum(validos)
  cat("\nRegistros antes del filtro: ", filas_iniciales, "\n", sep = "")
  cat(
    "Descartados si se exige solo inev no faltante: ",
    filas_iniciales - n_solo_inev, "\n",
    sep = ""
  )
  cat(
    "Estado no Evaluado/sin etiqueta (incluye los que ya tienen inev faltante): ",
    sum(!estudiantes$estado_evaluado | is.na(estudiantes$estado_evaluado)),
    "\n",
    sep = ""
  )
  cat(
    "Casos Evaluado pero con inev faltante/no válido: ",
    sum(
      !estudiantes$inev_valido &
        !is.na(estudiantes$estado_evaluado) &
        estudiantes$estado_evaluado
    ),
    "\n",
    sep = ""
  )
  cat("Registros después del filtro conjunto: ", filas_finales, "\n", sep = "")

  analitica <- data.table::copy(estudiantes[validos])
  zscore <- function(x) {
    validos_x <- is.finite(x)
    salida <- rep(NA_real_, length(x))
    if (sum(validos_x) < 2) {
      return(salida)
    }
    promedio <- mean(x[validos_x])
    desviacion <- stats::sd(x[validos_x])
    if (!is.finite(desviacion) || desviacion == 0) {
      return(salida)
    }
    salida[validos_x] <- (x[validos_x] - promedio) / desviacion
    salida
  }
  puntajes_estandarizados <- c("inev", "imat", "ilyl", "icn", "ies")
  for (variable in puntajes_estandarizados) {
    analitica[, paste0(variable, "_z_global") := zscore(get(variable))]
    analitica[, paste0(variable, "_z_ciclo") := zscore(get(variable)), by = "ciclo"]
  }

  seccion("3. CRUCE GEOGRÁFICO DEL CATÁLOGO DE ESCUELAS")
  archivo_catalogo <- file.path(bases_dir, "catalogo_escuelas_geo.rds")
  if (!file.exists(archivo_catalogo)) {
    stop("No se encontró ", archivo_catalogo, call. = FALSE)
  }
  catalogo <- data.table::as.data.table(readRDS(archivo_catalogo))
  columnas_catalogo <- c(
    "amie_norm", "lon", "lat", "nivel_geo", "cell_id", "lon_grid", "lat_grid",
    "distancia_nodo_km"
  )
  faltantes_catalogo <- setdiff(columnas_catalogo, names(catalogo))
  if (length(faltantes_catalogo) > 0) {
    stop(
      "Faltan columnas en el catálogo geográfico: ",
      paste(faltantes_catalogo, collapse = ", "),
      call. = FALSE
    )
  }
  if (anyDuplicated(catalogo$amie_norm)) {
    stop("El catálogo tiene amie_norm duplicados; el cruce no sería many-to-one.", call. = FALSE)
  }
  fila_original <- seq_len(nrow(analitica))
  analitica[, .orden_fila := fila_original]
  analitica <- dplyr::left_join(
    as.data.frame(analitica),
    as.data.frame(catalogo[, ..columnas_catalogo]),
    by = "amie_norm"
  )
  data.table::setDT(analitica)
  data.table::setorder(analitica, .orden_fila)
  analitica[, .orden_fila := NULL]
  pct_cell_na <- 100 * mean(is.na(analitica$cell_id) | !nzchar(analitica$cell_id))
  cat(
    "Estudiantes tras cruce: ", nrow(analitica),
    " | cell_id NA: ", sum(is.na(analitica$cell_id)),
    " | cobertura cell_id: ", format(100 - pct_cell_na, digits = 6), "%\n",
    sep = ""
  )
  if (pct_cell_na > 0) {
    stop(
      "El cruce geográfico no asignó cell_id a todos los estudiantes (",
      format(pct_cell_na, digits = 6), "% sin celda).",
      call. = FALSE
    )
  }

  niveles <- c("amie", "parroquia", "canton", "provincia")
  analitica[, nivel_geo := factor(nivel_geo, levels = c(niveles, "sin_ubicacion"))]
  tabulacion_niveles <- analitica[, .N, by = .(ciclo, nivel_geo)]
  total_niveles <- analitica[, .N, by = .(nivel_geo)][, ambito := "Total"]
  data.table::setnames(total_niveles, "N", "n_estudiantes")
  tabla_precision_estudiantes <- rbind(
    tabulacion_niveles[, .(
      ambito = ciclo,
      nivel_geo,
      n_estudiantes = N,
      pct_estudiantes = 100 * N / sum(N)
    ), by = ciclo],
    total_niveles[, .(
      ambito,
      nivel_geo,
      n_estudiantes,
      pct_estudiantes = 100 * n_estudiantes / sum(n_estudiantes)
    )],
    use.names = TRUE,
    fill = TRUE
  )
  tabla_precision_estudiantes[, nivel_geo := as.character(nivel_geo)]
  data.table::setorder(tabla_precision_estudiantes, ambito, nivel_geo)
  catalogo_por_ciclo <- merge(
    unique(analitica[, .(ciclo, amie_norm, nivel_geo, distancia_nodo_km)]),
    analitica[, .(n_estudiantes = .N), by = .(ciclo, amie_norm)],
    by = c("ciclo", "amie_norm"),
    all.x = TRUE
  )
  establecimientos_unicos <- unique(
    catalogo_por_ciclo[, .(ciclo, amie_norm, nivel_geo)]
  )
  tabla_precision_establecimientos <- rbind(
    establecimientos_unicos[, .(
      ambito = ciclo,
      n_establecimientos = .N,
      pct_establecimientos = NA_real_
    ), by = .(ciclo, nivel_geo)],
    establecimientos_unicos[, .(
      ambito = "Total",
      n_establecimientos = .N,
      pct_establecimientos = NA_real_
    ), by = nivel_geo],
    use.names = TRUE,
    fill = TRUE
  )
  denominadores_establecimientos <- tabla_precision_establecimientos[
    , .(total = sum(n_establecimientos, na.rm = TRUE)),
    by = ambito
  ]
  tabla_precision_establecimientos[
    denominadores_establecimientos,
    pct_establecimientos := 100 * n_establecimientos / i.total,
    on = "ambito"
  ]
  tabla_distancias <- rbind(
    catalogo_por_ciclo[
      is.finite(distancia_nodo_km),
      .(
        ambito = ciclo,
        nivel_geo,
        mediana_km = stats::median(distancia_nodo_km, na.rm = TRUE),
        iiq_q1_km = stats::quantile(distancia_nodo_km, 0.25, na.rm = TRUE),
        iiq_q3_km = stats::quantile(distancia_nodo_km, 0.75, na.rm = TRUE),
        maximo_km = max(distancia_nodo_km, na.rm = TRUE)
      ),
      by = .(ciclo, nivel_geo)
    ],
    catalogo_por_ciclo[
      is.finite(distancia_nodo_km),
      .(
        ambito = "Total",
        nivel_geo,
        mediana_km = stats::median(distancia_nodo_km, na.rm = TRUE),
        iiq_q1_km = stats::quantile(distancia_nodo_km, 0.25, na.rm = TRUE),
        iiq_q3_km = stats::quantile(distancia_nodo_km, 0.75, na.rm = TRUE),
        maximo_km = max(distancia_nodo_km, na.rm = TRUE)
      ),
      by = nivel_geo
    ],
    use.names = TRUE,
    fill = TRUE
  )
  tabla_distancias[, nivel_geo := as.character(nivel_geo)]
  tabla_distancias[, `:=`(
    iiq_km = sprintf("%.2f-%.2f", iiq_q1_km, iiq_q3_km)
  )]
  archivo_precision <- file.path(bases_dir, "tabla_precision_espacial.csv")
  archivo_distancias <- file.path(bases_dir, "tabla_distancias_nasa_km.csv")
  precision <- merge(
    tabla_precision_estudiantes,
    tabla_precision_establecimientos,
    by = c("ambito", "nivel_geo"),
    all = TRUE
  )
  precision <- precision[, .(
    ambito,
    nivel_geo,
    n_estudiantes,
    pct_estudiantes,
    n_establecimientos,
    pct_establecimientos
  )]
  tabla_distancias <- tabla_distancias[, .(
    ambito,
    nivel_geo,
    mediana_km,
    iiq_q1_km,
    iiq_q3_km,
    maximo_km,
    iiq_km
  )]
  data.table::fwrite(precision, archivo_precision, na = "NA")
  data.table::fwrite(tabla_distancias, archivo_distancias, na = "NA")
  cat("\nTablas espaciales guardadas:\n")
  cat("  ", ruta_visible(archivo_precision), "\n", sep = "")
  cat("  ", ruta_visible(archivo_distancias), "\n", sep = "")

  seccion("4. HISTORIA CLIMÁTICA Y VENTANAS DE EXPOSICIÓN")
  archivo_clima <- file.path(bases_dir, "clima_nasa_diario_nodos.rds")
  if (!file.exists(archivo_clima)) {
    stop("No se encontró ", archivo_clima, call. = FALSE)
  }
  clima <- data.table::as.data.table(readRDS(archivo_clima))
  columnas_clima <- c(
    "cell_id", "lon_grid", "lat_grid", "YYYYMMDD", "YEAR", "MM", "DD",
    "T2M_MAX", "T2M", "T2M_MIN", "PRECTOTCORR", "RH2M"
  )
  faltantes_clima <- setdiff(columnas_clima, names(clima))
  if (length(faltantes_clima) > 0) {
    stop(
      "Faltan columnas en el clima diario: ",
      paste(faltantes_clima, collapse = ", "),
      call. = FALSE
    )
  }
  if (!inherits(clima$YYYYMMDD, "Date")) {
    fecha_texto <- as.character(clima$YYYYMMDD)
    fecha_compacta <- !is.na(fecha_texto) &
      stringr::str_detect(fecha_texto, "^\\d{8}$")
    fecha <- as.Date(fecha_texto)
    fecha[fecha_compacta] <- as.Date(fecha_texto[fecha_compacta], "%Y%m%d")
    clima[, fecha := fecha]
  } else {
    clima[, fecha := YYYYMMDD]
  }
  for (variable in c("T2M_MAX", "T2M", "T2M_MIN", "PRECTOTCORR", "RH2M")) {
    clima[, (variable) := suppressWarnings(as.numeric(get(variable)))]
    clima[get(variable) == -999, (variable) := NA_real_]
  }
  parametros_clima <- c(
    "T2M_MAX", "T2M", "T2M_MIN", "PRECTOTCORR", "RH2M"
  )
  auditoria_diaria <- auditar_serie_diaria(
    datos = clima,
    fecha_inicio = "2015-01-01",
    fecha_fin = "2025-12-31",
    variables = parametros_clima
  )
  archivo_auditoria_diaria <- file.path(
    bases_dir, "auditoria_series_diarias.csv"
  )
  data.table::fwrite(auditoria_diaria, archivo_auditoria_diaria, na = "NA")
  variables_invalidas <- paste0("invalidos_", parametros_clima)
  problemas_diarios <- auditoria_diaria$fechas_invalidas > 0L |
    auditoria_diaria$observaciones_fuera_periodo > 0L |
    auditoria_diaria$coordenadas_distintas != 1L |
    auditoria_diaria$duplicados > 0L |
    auditoria_diaria$dias_faltantes > 0L |
    auditoria_diaria$cobertura_pct < 100 |
    rowSums(auditoria_diaria[, variables_invalidas, drop = FALSE]) > 0L |
    auditoria_diaria$precipitacion_negativa > 0L |
    auditoria_diaria$humedad_fuera_0_100 > 0L |
    auditoria_diaria$orden_temperatura_invalido > 0L
  cat(
    "\nAuditoría diaria: ", nrow(auditoria_diaria), " celdas; calendario ",
    "esperado 2015-01-01 a 2025-12-31; cobertura diaria exigida = 100%; ",
    "sin imputación.\n",
    sep = ""
  )
  cat("Detalle por celda: ", ruta_visible(archivo_auditoria_diaria), "\n", sep = "")
  if (any(problemas_diarios)) {
    stop(
      "La serie diaria incumple el calendario, unicidad, coordenadas o ",
      "validaciones meteorológicas. Revise bases/auditoria_series_diarias.csv.",
      call. = FALSE
    )
  }
  clima <- clima[
    fecha >= as.Date("2015-01-01") & fecha <= as.Date("2025-12-31")
  ]
  cat(
    "\nReferencia climatológica base: 2015-2025; sensibilidad pre-periodo: ",
    "2015-2020.\n",
    sep = ""
  )
  clima[, `:=`(
    YEAR = as.integer(YEAR),
    mmdd = as.integer(format(fecha, "%m%d"))
  )]
  if (anyDuplicated(clima, by = c("cell_id", "fecha"))) {
    stop("El clima diario tiene duplicados por cell_id y fecha.", call. = FALSE)
  }
  nodos_estudiantes <- unique(analitica$cell_id)
  nodos_clima <- unique(clima$cell_id)
  nodos_sin_clima <- setdiff(nodos_estudiantes, nodos_clima)
  cat(
    "Nodos del panel: ", length(nodos_estudiantes),
    " | nodos sin serie climática: ", length(nodos_sin_clima), "\n",
    sep = ""
  )
  if (length(nodos_sin_clima) > 0) {
    stop(
      "Hay nodos escolares sin datos diarios de clima: ",
      paste(nodos_sin_clima, collapse = ", "),
      call. = FALSE
    )
  }

  cat("\nValores faltantes en clima diario de entrada (%):\n")
  print(clima[, lapply(.SD, function(x) 100 * mean(is.na(x) | !is.finite(x))),
    .SDcols = c("T2M_MAX", "T2M", "T2M_MIN", "PRECTOTCORR", "RH2M")
  ])
  hist_mes <- clima[, .(
    hist_mean_tmax = media_valida(T2M_MAX),
    hist_sd_tmax = sd_valida(T2M_MAX),
    hist_mean_tmean = media_valida(T2M),
    hist_sd_tmean = sd_valida(T2M)
  ), by = .(cell_id, MM)]
  hist_mes_invalido <- hist_mes[
    !is.finite(hist_mean_tmax) | !is.finite(hist_sd_tmax) |
      hist_sd_tmax <= 0
  ]
  if (nrow(hist_mes_invalido) > 0L) {
    stop(
      "Referencia mensual inválida: media o varianza de T2M_MAX no válida ",
      "para ", nrow(hist_mes_invalido), " celdas-mes; ejemplos: ",
      paste(
        head(paste(hist_mes_invalido$cell_id, hist_mes_invalido$MM, sep = "/"), 5L),
        collapse = ", "
      ),
      call. = FALSE
    )
  }

  archivo_fechas <- file.path(dirname(bases_dir), "data", "fechas_aplicacion_sest.csv")
  if (!file.exists(archivo_fechas)) {
    stop("No se encontró ", archivo_fechas, call. = FALSE)
  }
  fechas_aplicacion <- data.table::as.data.table(
    data.table::fread(archivo_fechas, encoding = "UTF-8")
  )
  columnas_fechas <- c("ciclo", "regimen", "fecha_inicio", "fecha_fin", "estatus", "fuente")
  stopifnot(all(columnas_fechas %in% names(fechas_aplicacion)))
  fechas_aplicacion[, `:=`(
    fecha_inicio = as.Date(fecha_inicio),
    fecha_fin = as.Date(fecha_fin),
    estatus = tolower(estatus)
  )]
  stopifnot(
    all(fechas_aplicacion$estatus %in% c("oficial", "aproximado")),
    all(!is.na(fechas_aplicacion$fecha_inicio)),
    all(!is.na(fechas_aplicacion$fecha_fin)),
    all(fechas_aplicacion$fecha_inicio <= fechas_aplicacion$fecha_fin)
  )
  if (any(fechas_aplicacion$estatus == "aproximado")) {
    warning(
      "Se usan fechas aproximadas para 2021-2022; la fecha exacta por régimen ",
      "no está disponible en los archivos INEVAL ni en la tabla oficial aportada.",
      call. = FALSE
    )
  }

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

  ciclos <- unique(analitica$ciclo)
  ciclo_regimen <- unique(analitica[, .(cell_id, ciclo, es_regeva, regimen)])
  filas_ventanas <- list()
  posicion <- 1L
  ventanas <- c(
    "lectivo", "cierre_3m", "cierre_2m", "placebo_post6m",
    "previo_30d", "previo_90d"
  )
  for (i in seq_len(nrow(ciclo_regimen))) {
    clave <- ciclo_regimen[i]
    aplicacion <- fechas_aplicacion[
      ciclo == clave$ciclo & regimen == clave$regimen
    ]
    if (nrow(aplicacion) != 1L) {
      stop(
        "Se requiere exactamente una fila de aplicación para ",
        clave$ciclo, " / ", clave$regimen, call. = FALSE
      )
    }
    inicio_lectivo <- inicio_regimen[
      ciclo == clave$ciclo & regimen == clave$regimen,
      fecha_inicio_lectivo
    ]
    fecha_fin <- aplicacion$fecha_fin
    ventanas_clave <- construir_ventanas_aplicacion(
      ciclo = clave$ciclo,
      regimen = clave$regimen,
      fecha_inicio_lectivo = inicio_lectivo,
      fecha_inicio_evaluacion = aplicacion$fecha_inicio,
      fecha_fin_evaluacion = fecha_fin,
      estatus_aplicacion = aplicacion$estatus,
      fuente_aplicacion = aplicacion$fuente
    )
    for (j in seq_len(nrow(ventanas_clave))) {
      ventana <- ventanas_clave$ventana[j]
      fecha_inicio_ventana <- ventanas_clave$fecha_inicio[j]
      fecha_fin_ventana <- ventanas_clave$fecha_fin[j]
      contexto_ventana <- paste(
        clave$ciclo, clave$regimen, clave$cell_id, ventana,
        sep = " / "
      )
      clima_ventana <- clima[
        cell_id == clave$cell_id &
          fecha >= fecha_inicio_ventana &
          fecha <= fecha_fin_ventana
      ]
      cobertura_ventana <- validar_cobertura_ventana(
        fecha_inicio = fecha_inicio_ventana,
        fecha_fin = fecha_fin_ventana,
        datos = clima_ventana,
        variables = c("T2M_MAX", "T2M", "T2M_MIN", "PRECTOTCORR", "RH2M"),
        contexto = contexto_ventana
      )
      filas_ventanas[[posicion]] <- data.table::data.table(
        cell_id = clave$cell_id,
        ciclo = clave$ciclo,
        es_regeva = clave$es_regeva,
        ventana = ventana,
        fecha_inicio = fecha_inicio_ventana,
        fecha_fin = fecha_fin_ventana,
        estatus_aplicacion = ventanas_clave$estatus_aplicacion[j],
        fuente_aplicacion = ventanas_clave$fuente_aplicacion[j],
        dias_esperados = cobertura_ventana$dias_esperados,
        dias_disponibles = cobertura_ventana$dias_disponibles,
        dias_minimos_requeridos = cobertura_ventana$dias_minimos_requeridos,
        dias_validos_T2M_MAX = cobertura_ventana$T2M_MAX,
        dias_validos_T2M = cobertura_ventana$T2M,
        dias_validos_T2M_MIN = cobertura_ventana$T2M_MIN,
        dias_validos_PRECTOTCORR = cobertura_ventana$PRECTOTCORR,
        dias_validos_RH2M = cobertura_ventana$RH2M
      )
      posicion <- posicion + 1L
    }
  }
  tabla_ventanas <- data.table::rbindlist(filas_ventanas)
  tabla_ventanas[, `:=`(
    fecha_inicio = as.Date(as.numeric(fecha_inicio), origin = "1970-01-01"),
    fecha_fin = as.Date(as.numeric(fecha_fin), origin = "1970-01-01"),
    mmdd_inicio = as.integer(format(fecha_inicio, "%m%d")),
    mmdd_fin = as.integer(format(fecha_fin, "%m%d"))
  )]
  for (variable in parametros_clima) {
    tabla_ventanas[, paste0("pct_dias_validos_", variable) :=
      100 * get(paste0("dias_validos_", variable)) / dias_esperados]
  }

  # Comprobación explícita de unicidad en la tabla intermedia de referencia.
  # La clave de la tabla es (cell_id, ciclo, es_regeva, ventana). La
  # comprobación de la serie climática diaria (cell_id, fecha) no cubre por sí
  # sola esta tabla.
  if (anyDuplicated(
    tabla_ventanas,
    by = c("cell_id", "ciclo", "es_regeva", "ventana")
  )) {
    filas_dup <- tabla_ventanas[
      duplicated(
        tabla_ventanas,
        by = c("cell_id", "ciclo", "es_regeva", "ventana")
      )
    ]
    stop(
      "La tabla intermedia de ventanas tiene filas duplicadas por cell_id, ",
      "ciclo, es_regeva y ventana; ", nrow(filas_dup),
      " fila(s) duplicada(s). Ejemplos: ",
      paste(head(
        paste(filas_dup$cell_id, filas_dup$ciclo, filas_dup$es_regeva,
              filas_dup$ventana, filas_dup$fecha_inicio,
              filas_dup$fecha_fin, sep = " / ")
      ), collapse = "; "),
      call. = FALSE
    )
  }
  celdas_auditoria <- sort(unique(clima$cell_id))
  filas_auditoria_ventanas <- list()
  posicion_auditoria_ventanas <- 1L
  for (i in seq_len(nrow(fechas_aplicacion))) {
    aplicacion <- fechas_aplicacion[i]
    inicio_lectivo <- inicio_regimen[
      ciclo == aplicacion$ciclo & regimen == aplicacion$regimen,
      fecha_inicio_lectivo
    ]
    ventanas_aplicacion <- construir_ventanas_aplicacion(
      ciclo = aplicacion$ciclo,
      regimen = aplicacion$regimen,
      fecha_inicio_lectivo = inicio_lectivo,
      fecha_inicio_evaluacion = aplicacion$fecha_inicio,
      fecha_fin_evaluacion = aplicacion$fecha_fin,
      estatus_aplicacion = aplicacion$estatus,
      fuente_aplicacion = aplicacion$fuente
    )
    for (nodo in celdas_auditoria) {
      for (j in seq_len(nrow(ventanas_aplicacion))) {
        ventana <- ventanas_aplicacion$ventana[j]
        fecha_inicio_ventana <- ventanas_aplicacion$fecha_inicio[j]
        fecha_fin_ventana <- ventanas_aplicacion$fecha_fin[j]
        contexto <- paste(
          aplicacion$ciclo, aplicacion$regimen, nodo, ventana,
          sep = " / "
        )
        datos_ventana <- clima[
          cell_id == nodo &
            fecha >= fecha_inicio_ventana &
            fecha <= fecha_fin_ventana
        ]
        cobertura <- validar_cobertura_ventana(
          fecha_inicio = fecha_inicio_ventana,
          fecha_fin = fecha_fin_ventana,
          datos = datos_ventana,
          variables = parametros_clima,
          contexto = contexto
        )
        filas_auditoria_ventanas[[posicion_auditoria_ventanas]] <-
          data.table::data.table(
            cell_id = nodo,
            ciclo = aplicacion$ciclo,
            regimen = aplicacion$regimen,
            ventana = ventana,
            fecha_inicio = fecha_inicio_ventana,
            fecha_fin = fecha_fin_ventana,
            estatus_aplicacion = aplicacion$estatus,
            fuente_aplicacion = aplicacion$fuente,
            dias_esperados = cobertura$dias_esperados,
            dias_observados = cobertura$dias_disponibles,
            dias_minimos_requeridos = cobertura$dias_minimos_requeridos,
            dias_validos_T2M_MAX = cobertura$T2M_MAX,
            dias_validos_T2M = cobertura$T2M,
            dias_validos_T2M_MIN = cobertura$T2M_MIN,
            dias_validos_PRECTOTCORR = cobertura$PRECTOTCORR,
            dias_validos_RH2M = cobertura$RH2M
          )
        posicion_auditoria_ventanas <- posicion_auditoria_ventanas + 1L
      }
    }
  }
  auditoria_ventanas <- data.table::rbindlist(filas_auditoria_ventanas)
  for (variable in parametros_clima) {
    auditoria_ventanas[, paste0("pct_dias_validos_", variable) :=
      100 * get(paste0("dias_validos_", variable)) / dias_esperados]
  }
  if (
    nrow(auditoria_ventanas) !=
      nrow(fechas_aplicacion) * length(celdas_auditoria) * length(ventanas) ||
      anyDuplicated(
        auditoria_ventanas,
        by = c("cell_id", "ciclo", "regimen", "ventana")
      )
  ) {
    stop(
      "La auditoría de ventanas no cubre exactamente todas las celdas, ",
      "aplicaciones y ventanas.",
      call. = FALSE
    )
  }
  archivo_auditoria_ventanas <- file.path(
    bases_dir, "auditoria_ventanas_climaticas.csv"
  )
  data.table::fwrite(
    auditoria_ventanas,
    archivo_auditoria_ventanas,
    na = "NA"
  )
  cat(
    "Auditoría por ventana/celda guardada en: ",
    ruta_visible(archivo_auditoria_ventanas),
    "\n",
    sep = ""
  )

  ciclo_regimen_aplicacion <- copy(fechas_aplicacion)
  ciclo_regimen_aplicacion[, es_regeva := ifelse(
    regimen == "Costa-Galapagos", "1", "2"
  )]
  for (i in seq_len(nrow(ciclo_regimen_aplicacion))) {
    clave <- ciclo_regimen_aplicacion[i]
    fin <- clave$fecha_fin
    nodos_clave <- tabla_ventanas[
      ciclo == clave$ciclo & es_regeva == clave$es_regeva,
      unique(cell_id)
    ]
    for (nodo in nodos_clave) {
      ventanas_clave <- tabla_ventanas[
        ciclo == clave$ciclo & es_regeva == clave$es_regeva &
          cell_id == nodo
      ]
      for (j in seq_len(nrow(ventanas_clave))) {
        ventana <- ventanas_clave[j]
        fechas_usadas <- clima[
          cell_id == nodo &
            fecha >= ventana$fecha_inicio &
            fecha <= ventana$fecha_fin,
          fecha
        ]
        if (ventana$ventana == "placebo_post6m") {
          if (
            length(fechas_usadas) == 0L ||
              min(fechas_usadas) <= fin ||
              max(fechas_usadas) <= fin
          ) {
            stop(
              "El placebo debe contener solo fechas posteriores a la evaluación: ",
              clave$ciclo, " / ", clave$regimen, " / ", nodo, ".",
              call. = FALSE
            )
          }
        } else if (
          length(fechas_usadas) == 0L ||
            max(fechas_usadas, na.rm = TRUE) > fin
        ) {
          stop(
            "La ventana observada incluye fechas posteriores a la evaluación: ",
            clave$ciclo, " / ", clave$regimen, " / ",
            ventana$ventana, " / ", nodo, ".",
            call. = FALSE
          )
        }
      }
    }
    if (clave$estatus == "aproximado") {
      cat(
        "ADVERTENCIA: ", clave$ciclo, " / ", clave$regimen,
        " usa fecha aproximada ", fin, ".\n",
        sep = ""
      )
    }
  }
  cat("\nTabla de aplicación y ventanas principales:\n")
  print(unique(fechas_aplicacion))

  hist_ventana <- merge(
    tabla_ventanas,
    clima,
    by = "cell_id",
    allow.cartesian = TRUE,
    sort = FALSE
  )
  hist_ventana <- hist_ventana[
    (mmdd_inicio <= mmdd_fin & mmdd >= mmdd_inicio & mmdd <= mmdd_fin) |
      (mmdd_inicio > mmdd_fin & (mmdd >= mmdd_inicio | mmdd <= mmdd_fin))
  ]

  # Cada (cell_id, ciclo, es_regeva, ventana, fecha) debe aparecer una sola
  # vez en hist_ventana antes del agregamiento de las observaciones diarias.
  if (anyDuplicated(
    hist_ventana,
    by = c("cell_id", "ciclo", "es_regeva", "ventana", "fecha")
  )) {
    filas_dup <- hist_ventana[
      duplicated(
        hist_ventana,
        by = c("cell_id", "ciclo", "es_regeva", "ventana", "fecha")
      )
    ]
    stop(
      "hist_ventana tiene filas duplicadas por cell_id, ciclo, es_regeva, ",
      "ventana y fecha; ", nrow(filas_dup), " fila(s) duplicada(s).",
      call. = FALSE
    )
  }

  hist_ventana <- hist_ventana[, .(
    n_hist_tmax_validos = sum(is.finite(T2M_MAX)),
    n_hist_tmean_validos = sum(is.finite(T2M)),
    hist_mean_tmax_win = media_valida(T2M_MAX),
    hist_sd_tmax_win = sd_valida(T2M_MAX),
    hist_mean_tmean_win = media_valida(T2M),
    p90_tmax = percentil_valido(T2M_MAX, 0.90),
    p95_tmax = percentil_valido(T2M_MAX, 0.95)
  ), by = .(cell_id, ciclo, es_regeva, ventana)]
  hist_ventana <- merge(
    unique(tabla_ventanas[, .(cell_id, ciclo, es_regeva, ventana)]),
    hist_ventana,
    by = c("cell_id", "ciclo", "es_regeva", "ventana"),
    all.x = TRUE,
    sort = FALSE
  )
  hist_ventana_invalida <- hist_ventana[
    n_hist_tmax_validos == 0L | n_hist_tmean_validos == 0L |
      !is.finite(hist_mean_tmax_win) | !is.finite(hist_mean_tmean_win) |
      !is.finite(hist_sd_tmax_win) | hist_sd_tmax_win <= 0 |
      !is.finite(p90_tmax) | !is.finite(p95_tmax)
  ]
  if (nrow(hist_ventana_invalida) > 0L) {
    stop(
      "Referencia histórica inválida en ventana: hay celdas-régimen con ",
      "referencia NA, sin días válidos o varianza T2M_MAX cero; ejemplos: ",
      paste(
        head(paste(
          hist_ventana_invalida$cell_id,
          hist_ventana_invalida$es_regeva,
          hist_ventana_invalida$ventana,
          sep = "/"
        ), 5L),
        collapse = ", "
      ),
      call. = FALSE
    )
  }
  ventanas_referencia_pre2021 <- unique(tabla_ventanas[, .(
    cell_id, ciclo, es_regeva, ventana, mmdd_inicio, mmdd_fin
  )])
  hist_ventana_pre2021 <- merge(
    ventanas_referencia_pre2021,
    clima[YEAR >= 2015L & YEAR <= 2020L],
    by = "cell_id",
    allow.cartesian = TRUE,
    sort = FALSE
  )
  hist_ventana_pre2021 <- hist_ventana_pre2021[
    (mmdd_inicio <= mmdd_fin & mmdd >= mmdd_inicio & mmdd <= mmdd_fin) |
      (mmdd_inicio > mmdd_fin & (mmdd >= mmdd_inicio | mmdd <= mmdd_fin))
  ]

  # Cada (cell_id, ciclo, es_regeva, ventana, fecha) debe aparecer una sola
  # vez en hist_ventana_pre2021 antes del agregamiento de las observaciones
  # diarias.
  if (anyDuplicated(
    hist_ventana_pre2021,
    by = c("cell_id", "ciclo", "es_regeva", "ventana", "fecha")
  )) {
    filas_dup <- hist_ventana_pre2021[
      duplicated(
        hist_ventana_pre2021,
        by = c("cell_id", "ciclo", "es_regeva", "ventana", "fecha")
      )
    ]
    stop(
      "hist_ventana_pre2021 tiene filas duplicadas por cell_id, ciclo, ",
      "es_regeva, ventana y fecha; ", nrow(filas_dup), " fila(s) ",
      "duplicada(s).",
      call. = FALSE
    )
  }

  hist_ventana_pre2021 <- hist_ventana_pre2021[, .(
    n_hist_tmax_validos_pre2021 = sum(is.finite(T2M_MAX)),
    hist_mean_tmax_win_pre2021 = media_valida(T2M_MAX),
    hist_sd_tmax_win_pre2021 = sd_valida(T2M_MAX),
    p90_tmax_pre2021 = percentil_valido(T2M_MAX, 0.90)
  ), by = .(cell_id, ciclo, es_regeva, ventana)]
  hist_ventana_pre2021 <- merge(
    unique(tabla_ventanas[, .(cell_id, ciclo, es_regeva, ventana)]),
    hist_ventana_pre2021,
    by = c("cell_id", "ciclo", "es_regeva", "ventana"),
    all.x = TRUE,
    sort = FALSE
  )
  hist_pre2021_invalida <- hist_ventana_pre2021[
    n_hist_tmax_validos_pre2021 == 0L |
      !is.finite(hist_mean_tmax_win_pre2021) |
      !is.finite(hist_sd_tmax_win_pre2021) |
      hist_sd_tmax_win_pre2021 <= 0 |
      !is.finite(p90_tmax_pre2021)
  ]
  if (nrow(hist_pre2021_invalida) > 0L) {
    stop(
      "Referencia climatológica 2015-2020 inválida: hay celdas-régimen ",
      "con referencia NA, sin días válidos o varianza T2M_MAX cero; ejemplos: ",
      paste(
        head(paste(
          hist_pre2021_invalida$cell_id,
          hist_pre2021_invalida$es_regeva,
          hist_pre2021_invalida$ventana,
          sep = "/"
        ), 5L),
        collapse = ", "
      ),
      call. = FALSE
    )
  }
  daily_hist <- merge(
    clima,
    hist_mes,
    by = c("cell_id", "MM"),
    all.x = TRUE,
    sort = FALSE
  )
  daily_hist[, z_diario := (T2M_MAX - hist_mean_tmax) / hist_sd_tmax]
  metricas_ventana <- vector("list", length(ventanas))
  names(metricas_ventana) <- ventanas

  for (ventana in ventanas) {
    ventana_actual <- ventana
    cat("Calculando ventana ", ventana, " ...\n", sep = "")
    seleccion <- merge(
      tabla_ventanas[get("ventana") == ventana_actual],
      daily_hist,
      by = "cell_id",
      allow.cartesian = TRUE,
      sort = FALSE
    )
    seleccion <- seleccion[
      fecha >= fecha_inicio & fecha <= fecha_fin
    ]
    hist_actual <- hist_ventana[get("ventana") == ventana_actual]
    seleccion <- merge(
      seleccion,
      hist_actual,
      by = c("cell_id", "ciclo", "es_regeva", "ventana"),
      all.x = TRUE,
      sort = FALSE
    )
    seleccion <- merge(
      seleccion,
      hist_ventana_pre2021[get("ventana") == ventana_actual],
      by = c("cell_id", "ciclo", "es_regeva", "ventana"),
      all.x = TRUE,
      sort = FALSE
    )
    dias_validos_observados <- seleccion[, .(
      n_dias_tmax_validos = sum(is.finite(T2M_MAX))
    ), by = .(cell_id, ciclo, es_regeva, ventana)]
    dias_validos_cero <- merge(
      unique(tabla_ventanas[get("ventana") == ventana_actual, .(
        cell_id, ciclo, es_regeva, ventana
      )]),
      dias_validos_observados,
      by = c("cell_id", "ciclo", "es_regeva", "ventana"),
      all.x = TRUE,
      sort = FALSE
    )
    dias_validos_cero[is.na(n_dias_tmax_validos), n_dias_tmax_validos := 0L]
    dias_validos_cero <- dias_validos_cero[n_dias_tmax_validos == 0L]
    if (nrow(dias_validos_cero) > 0L) {
      stop(
        "Ventana observada sin días T2M_MAX válidos; ejemplos: ",
        paste(head(paste(
          dias_validos_cero$cell_id,
          dias_validos_cero$ciclo,
          dias_validos_cero$es_regeva,
          sep = "/"
        ), 5L), collapse = ", "),
        call. = FALSE
      )
    }

    agregados <- seleccion[, .(
      n_dias = .N,
      n_dias_tmax_validos = sum(is.finite(T2M_MAX)),
      tmax_media = media_valida(T2M_MAX),
      tmean_media = media_valida(T2M),
      tmin_media = media_valida(T2M_MIN),
      prec_media = media_valida(PRECTOTCORR),
      prec_total = if (any(is.finite(PRECTOTCORR))) {
        sum(PRECTOTCORR, na.rm = TRUE)
      } else {
        NA_real_
      },
      rh_media = media_valida(RH2M),
      dias_gt_p90 = sum(is.finite(T2M_MAX) & T2M_MAX > p90_tmax),
      dias_gt_p95 = sum(is.finite(T2M_MAX) & T2M_MAX > p95_tmax),
      dias_gt_p90_pre2021 = sum(
        is.finite(T2M_MAX) & T2M_MAX > p90_tmax_pre2021
      ),
      prop_gt_p90 = if (sum(is.finite(T2M_MAX)) > 0) {
        sum(is.finite(T2M_MAX) & T2M_MAX > p90_tmax) /
          sum(is.finite(T2M_MAX))
      } else {
        NA_real_
      },
      dias_gt_30 = sum(T2M_MAX > 30, na.rm = TRUE),
      dias_gt_32 = sum(T2M_MAX > 32, na.rm = TRUE),
      hist_mean_tmax_win = hist_mean_tmax_win[1],
      hist_sd_tmax_win = hist_sd_tmax_win[1],
      hist_mean_tmean_win = hist_mean_tmean_win[1],
      p90_tmax = p90_tmax[1],
      p95_tmax = p95_tmax[1],
      hist_mean_tmax_win_pre2021 = hist_mean_tmax_win_pre2021[1],
      hist_sd_tmax_win_pre2021 = hist_sd_tmax_win_pre2021[1],
      p90_tmax_pre2021 = p90_tmax_pre2021[1]
    ), by = .(cell_id, ciclo, es_regeva, ventana)]
    if (ventana %in% c("lectivo", "cierre_3m")) {
      bins <- seleccion[, .(
        dias_tmax_lt20 = sum(T2M_MAX < 20, na.rm = TRUE),
        dias_tmax_20_25 = sum(T2M_MAX >= 20 & T2M_MAX < 25, na.rm = TRUE),
        dias_tmax_25_30 = sum(T2M_MAX >= 25 & T2M_MAX <= 30, na.rm = TRUE),
        dias_tmax_gt30 = sum(T2M_MAX > 30, na.rm = TRUE),
        dias_z_tmax_lt_m1 = sum(z_diario < -1, na.rm = TRUE),
        dias_z_tmax_m1_p1 = sum(z_diario >= -1 & z_diario <= 1, na.rm = TRUE),
        dias_z_tmax_p1_p15 = sum(z_diario > 1 & z_diario <= 1.5, na.rm = TRUE),
        dias_z_tmax_gt_p15 = sum(z_diario > 1.5, na.rm = TRUE)
      ), by = .(cell_id, ciclo, es_regeva, ventana)]
      agregados <- merge(
        agregados,
        bins,
        by = c("cell_id", "ciclo", "es_regeva", "ventana"),
        all.x = TRUE,
        sort = FALSE
      )
    }
    agregados[, `:=`(
      anom_tmax = tmax_media - hist_mean_tmax_win,
      anom_tmax_pre2021 = tmax_media - hist_mean_tmax_win_pre2021,
      anom_tmean = tmean_media - hist_mean_tmean_win,
      z_tmax = ifelse(
        is.finite(hist_sd_tmax_win) & hist_sd_tmax_win > 0,
        (tmax_media - hist_mean_tmax_win) / hist_sd_tmax_win,
        NA_real_
      )
    )]
    campos_clave <- c("cell_id", "ciclo", "es_regeva", "ventana")
    campos_metricas <- setdiff(names(agregados), campos_clave)
    data.table::setnames(
      agregados,
      campos_metricas,
      paste0(campos_metricas, "_", ventana)
    )
    agregados[, ventana := NULL]
    metricas_ventana[[ventana]] <- agregados
  }

  clima_ventanas <- Reduce(function(x, y) {
    merge(
      x,
      y,
      by = c("cell_id", "ciclo", "es_regeva"),
      all = TRUE,
      sort = FALSE
    )
  }, metricas_ventana)
  if (anyDuplicated(clima_ventanas, by = c("cell_id", "ciclo", "es_regeva"))) {
    stop("La tabla climática tiene llaves duplicadas.", call. = FALSE)
  }
  archivo_ventanas <- file.path(bases_dir, "clima_ventanas_nodos.rds")
  saveRDS(clima_ventanas, archivo_ventanas)
  cat(
    "Tabla de clima por nodo/ciclo/régimen: ",
    nrow(clima_ventanas), " filas; guardada en ",
    ruta_visible(archivo_ventanas), "\n",
    sep = ""
  )

  regimen_por_ciclo <- unique(analitica[, .(ciclo, es_regeva, regimen)])
  if (anyDuplicated(regimen_por_ciclo, by = c("ciclo", "es_regeva"))) {
    stop("Más de una etiqueta regimen por ciclo/es_regeva.", call. = FALSE)
  }
  panel_climatico <- merge(
    clima_ventanas,
    regimen_por_ciclo,
    by = c("ciclo", "es_regeva"),
    all.x = TRUE,
    sort = FALSE
  )

  seccion("5. BASE MAESTRA, COBERTURA Y DIAGNÓSTICOS")
  filas_antes_join_clima <- nrow(analitica)
  base_maestra <- dplyr::left_join(
    as.data.frame(analitica),
    as.data.frame(clima_ventanas),
    by = c("cell_id", "ciclo", "es_regeva")
  )
  data.table::setDT(base_maestra)
  if (nrow(base_maestra) != filas_antes_join_clima) {
    stop("El cruce climático cambió el número de estudiantes.", call. = FALSE)
  }
  variables_clima <- setdiff(
    names(clima_ventanas),
    c("cell_id", "ciclo", "es_regeva")
  )
  na_cell <- mean(is.na(base_maestra$cell_id) | !nzchar(base_maestra$cell_id))
  na_clima <- vapply(variables_clima, function(variable) {
    mean(is.na(base_maestra[[variable]]) | !is.finite(base_maestra[[variable]]))
  }, numeric(1))
  cat(
    "Observaciones antes de filtro: ", filas_iniciales,
    "; después de filtro inev + estado_eval: ", filas_finales, "\n",
    sep = ""
  )
  cat(
    "Porcentaje NA en cell_id: ", format(100 * na_cell, digits = 6), "%\n",
    sep = ""
  )
  cat("Porcentaje NA en variables climáticas agregadas:\n")
  print(data.table::data.table(
    variable = names(na_clima),
    pct_NA = 100 * as.numeric(na_clima)
  ))

  cat("\nEtiquetas y frecuencias armonizadas de controles:\n")
  for (variable in c("tipo_institucion", "tp_sexo", "tp_area", "etnibee")) {
    cat("\n", variable, ":\n", sep = "")
    print(table(base_maestra[[variable]], useNA = "ifany"))
  }
  cat("\nedad:\n")
  print(summary(base_maestra$edad))
  cat("\nFrecuencias de edad:\n")
  print(table(base_maestra$edad, useNA = "ifany"))

  variables_resumen <- c(
    "inev", "imat", "ilyl", "tmax_media_lectivo",
    "anom_tmax_lectivo", "dias_gt_p90_lectivo",
    "dias_gt_30_lectivo", "prec_media_lectivo"
  )
  tabla_resumen <- base_maestra[, {
    salida <- list(N = .N)
    for (variable in variables_resumen) {
      salida[[paste0(variable, "_media")]] <- media_valida(get(variable))
      salida[[paste0(variable, "_sd")]] <- sd_valida(get(variable))
    }
    salida
  }, by = .(ciclo, regimen)]
  cat("\nResumen por ciclo y régimen:\n")
  print(tabla_resumen[order(ciclo, regimen)])

  variables_within <- c(
    "tmax_media_lectivo",
    "anom_tmax_lectivo",
    "dias_gt_p90_lectivo",
    "anom_tmax_pre2021_lectivo",
    "dias_gt_p90_pre2021_lectivo",
    "tmax_media_cierre_3m"
  )
  resultados_within <- list()
  for (variable in variables_within) {
    if (!variable %in% names(panel_climatico)) {
      stop("No se generó la variable requerida para within: ", variable, call. = FALSE)
    }
    por_celda <- panel_climatico[, .(
      ciclos_observados = sum(is.finite(get(variable))),
      sd_within_celda = sd_valida(get(variable))
    ), by = .(cell_id, regimen)]
    por_regimen <- por_celda[, .(
      celdas = .N,
      celdas_2_o_mas_ciclos = sum(ciclos_observados >= 2),
      celdas_con_variacion = sum(is.finite(sd_within_celda) & sd_within_celda > 0),
      media_sd_within = media_valida(sd_within_celda),
      mediana_sd_within = if (any(is.finite(sd_within_celda))) {
        stats::median(sd_within_celda, na.rm = TRUE)
      } else {
        NA_real_
      }
    ), by = "regimen"]
    por_regimen[, variable := variable]
    resultados_within[[variable]] <- por_regimen
  }
  resumen_within <- data.table::rbindlist(
    resultados_within,
    use.names = TRUE,
    fill = TRUE
  )
  cat(
    "\nVariación within: desviación estándar de cada celda entre ciclos, ",
    "resumida por régimen y variable:\n",
    sep = ""
  )
  print(resumen_within[order(variable, regimen)])
  variacion_requerida <- merge(
    data.table::CJ(
      regimen = unique(panel_climatico$regimen),
      variable = c("anom_tmax_lectivo", "dias_gt_p90_lectivo"),
      unique = TRUE
    ),
    resumen_within[
      variable %in% c("anom_tmax_lectivo", "dias_gt_p90_lectivo"),
      .(regimen, variable, celdas_con_variacion, media_sd_within, mediana_sd_within)
    ],
    by = c("regimen", "variable"),
    all.x = TRUE,
    sort = FALSE
  )
  variacion_faltante <- variacion_requerida[
    is.na(celdas_con_variacion) | celdas_con_variacion == 0L
  ]
  if (nrow(variacion_faltante) > 0L) {
    stop(
      "No hay variación válida entre ciclos para ",
      paste(
        paste(variacion_faltante$variable, variacion_faltante$regimen, sep = " / "),
        collapse = ", "
      ),
      call. = FALSE
    )
  }
  cat("\nConteo de celdas con variación válida en indicadores principales:\n")
  print(variacion_requerida[order(variable, regimen)])

  archivo_base_rds <- file.path(bases_dir, "base_maestra_bachillerato.rds")
  archivo_base_csv <- file.path(bases_dir, "base_maestra_bachillerato.csv")
  saveRDS(base_maestra, archivo_base_rds)
  data.table::fwrite(base_maestra, archivo_base_csv, na = "NA")
  cat("\nArchivos finales guardados:\n")
  cat("  ", ruta_visible(archivo_base_rds), "\n", sep = "")
  cat("  ", ruta_visible(archivo_base_csv), "\n", sep = "")
  cat("  ", ruta_visible(archivo_ventanas), "\n", sep = "")
  cat("  ", ruta_visible(reporte_path), "\n", sep = "")
  invisible(base_maestra)
}

main()
