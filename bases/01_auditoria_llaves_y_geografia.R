#!/usr/bin/env Rscript

paquetes <- c("data.table", "readxl", "stringr")
faltan_paquetes <- paquetes[
  !vapply(paquetes, requireNamespace, logical(1), quietly = TRUE)
]

if (length(faltan_paquetes) > 0) {
  stop(
    "Instale estos paquetes antes de ejecutar la auditoría: ",
    paste(faltan_paquetes, collapse = ", "),
    call. = FALSE
  )
}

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

  reporte_path <- file.path(bases_dir, "reporte_llaves_geografia.txt")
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
        stringr::regex(paste0("^", patron, ".*\\.", extension, "$"), ignore_case = TRUE)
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
  detectar_separador <- function(archivo) {
    encabezado <- readLines(archivo, n = 1L, warn = FALSE, encoding = "UTF-8")
    n_punto_coma <- stringr::str_count(encabezado, stringr::fixed(";"))
    n_coma <- stringr::str_count(encabezado, stringr::fixed(","))
    if (n_punto_coma >= n_coma) ";" else ","
  }
  leer_csv <- function(archivo, sep = NULL) {
    if (is.null(sep)) {
      sep <- detectar_separador(archivo)
    }
    data.table::fread(
      archivo,
      sep = sep,
      colClasses = "character",
      na.strings = c("", "NA"),
      data.table = TRUE,
      showProgress = FALSE
    )
  }
  normalizar_llave <- function(x) {
    x <- toupper(trimws(as.character(x)))
    x <- gsub("\\s+", "", x)
    x[x == ""] <- NA_character_
    x
  }
  normalizar_codigo <- function(x) {
    x <- normalizar_llave(x)
    x <- sub("\\.0+$", "", x)
    x <- sub("^0+", "", x)
    x[x == ""] <- "0"
    x
  }
  contar_unicos <- function(x) {
    data.table::uniqueN(x[!is.na(x) & nzchar(x)])
  }
  imprimir_frecuencias <- function(datos, columna) {
    cat("\nFrecuencias de ", columna, ":\n", sep = "")
    if (!columna %in% names(datos)) {
      cat("  (columna no disponible)\n")
    } else {
      print(table(datos[[columna]], useNA = "ifany"))
    }
  }
  imprimir_etiquetas_diccionario <- function(archivo) {
    cat("\nDiccionario: ", basename(archivo), "\n", sep = "")
    hojas <- readxl::excel_sheets(archivo)
    hallazgos <- list()
    for (hoja in hojas) {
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
      texto_filas <- apply(matriz, 1, paste, collapse = " | ")
      celdas <- lapply(seq_len(nrow(matriz)), function(i) {
        fila <- matriz[i, ]
        tolower(trimws(as.character(fila)))
      })
      for (variable in c("grado", "ciclo", "nm_regi")) {
        filas <- which(vapply(celdas, function(fila) {
          any(fila == variable, na.rm = TRUE)
        }, logical(1)))
        if (length(filas) > 0) {
          hallazgos[[paste(hoja, variable, sep = "::")]] <- list(
            hoja = hoja,
            variable = variable,
            filas = filas,
            tabla = dic[filas, , drop = FALSE]
          )
        }
      }
      filas_bach <- which(vapply(seq_len(nrow(matriz)), function(i) {
        fila <- tolower(trimws(as.character(matriz[i, ])))
        any(fila == "grado", na.rm = TRUE) &&
          stringr::str_detect(
            texto_filas[i],
            stringr::regex("bachiller", ignore_case = TRUE)
          ) &&
          stringr::str_detect(
            texto_filas[i],
            "(^|[^[:digit:]])3([^[:digit:]]|$)"
          )
      }, logical(1)))
      if (length(filas_bach) > 0) {
        hallazgos[[paste(hoja, "grado_3", sep = "::")]] <- list(
          hoja = hoja,
          variable = "posibles etiquetas de grado 3",
          filas = filas_bach,
          tabla = dic[filas_bach, , drop = FALSE]
        )
      }
    }

    if (length(hallazgos) == 0) {
      cat("No se hallaron filas con las variables grado, ciclo o nm_regi.\n")
      return(invisible(FALSE))
    }

    for (hallazgo in hallazgos) {
      cat(
        "\nHoja '", hallazgo$hoja, "'; ", hallazgo$variable, ":\n",
        sep = ""
      )
      print(hallazgo$tabla, row.names = FALSE)
    }
    for (variable in c("grado", "ciclo", "nm_regi")) {
      if (!any(vapply(hallazgos, function(h) {
        h$variable == variable
      }, logical(1)))) {
        cat(
          "El diccionario no contiene una fila con la variable '",
          variable, "'.\n",
          sep = ""
        )
      }
    }

    filas_etiqueta <- Filter(
      function(h) h$variable == "posibles etiquetas de grado 3",
      hallazgos
    )
    confirmacion <- any(vapply(filas_etiqueta, function(h) {
      texto <- paste(unlist(h$tabla), collapse = " ")
      stringr::str_detect(
        texto,
        stringr::regex("grado", ignore_case = TRUE)
      )
    }, logical(1)))
    if (confirmacion) {
      cat("Verificación: el diccionario relaciona grado 3 con Bachillerato.\n")
    } else {
      cat(
        "Verificación NO concluyente: revise las filas del diccionario impresas; ",
        "no se identificó automáticamente la etiqueta de grado 3 como Bachillerato.\n",
        sep = ""
      )
    }
    invisible(confirmacion)
  }

  cat("AUDITORÍA DE LLAVES Y GEOGRAFÍA: INEVAL Y ESCUELAS\n")
  cat("Fecha de ejecución: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n", sep = "")
  cat("Carpeta auditada: ", bases_dir, "\n", sep = "")

  periodos <- c("SEST22", "SEST23", "SEST24", "SEST25")
  datos_por_periodo <- vector("list", length(periodos))
  names(datos_por_periodo) <- periodos
  grado_confirmado <- setNames(logical(length(periodos)), periodos)

  seccion("1. INEVAL: COLUMNAS, FRECUENCIAS Y ETIQUETAS")
  for (periodo in periodos) {
    archivo <- resolver_archivo(periodo, "csv")
    separador <- detectar_separador(archivo)
    datos <- leer_csv(archivo, separador)
    datos_por_periodo[[periodo]] <- datos

    cat(
      "\n--- ", basename(archivo), " ---\n",
      "Separador: '", separador, "' | Observaciones: ", nrow(datos),
      " | Columnas: ", ncol(datos), "\n",
      sep = ""
    )
    cat("Lista completa de columnas:\n")
    for (i in seq_along(names(datos))) {
      cat(sprintf("  %02d. %s\n", i, names(datos)[i]))
    }
    if ("ciclo" %in% names(datos) && "es_regeva" %in% names(datos)) {
      cat("\nTabla cruzada ciclo vs es_regeva:\n")
      print(table(datos$ciclo, datos$es_regeva, useNA = "ifany"))
    } else {
      cat("\nNo se puede cruzar ciclo vs es_regeva: falta una columna.\n")
    }
    imprimir_frecuencias(datos, "grado")
    imprimir_frecuencias(datos, "financiamiento")
    imprimir_frecuencias(datos, "tp_area")

    diccionario <- resolver_archivo(paste0(periodo, "_diccionario"), "xlsx")
    grado_confirmado[periodo] <- imprimir_etiquetas_diccionario(diccionario)
  }

  seccion("2. TERCERO DE BACHILLERATO: CRUCES Y COBERTURA GEOGRÁFICA")
  if (!any(grado_confirmado)) {
    stop(
      "No se pudo confirmar en ningún diccionario que grado 3 sea ",
      "Bachillerato. Revise las filas de etiquetas impresas antes de continuar.",
      call. = FALSE
    )
  }
  if (!all(grado_confirmado)) {
    cat(
      "Nota: grado 3 = Nivel Bachillerato fue confirmado solo en los diccionarios ",
      paste(names(grado_confirmado)[grado_confirmado], collapse = ", "),
      "; los demás diccionarios no contienen una fila de esa etiqueta.\n",
      sep = ""
    )
  }
  archivo_escuelas <- resolver_archivo("establecimientos_educativos", "csv")
  escuelas <- leer_csv(archivo_escuelas, sep = ",")
  columnas_escuelas <- c(
    "X", "Y", "AMIE", "DPA_PARROQ", "DPA_CANTON"
  )
  faltantes_escuelas <- setdiff(columnas_escuelas, names(escuelas))
  if (length(faltantes_escuelas) > 0) {
    stop(
      "Faltan columnas requeridas en establecimientos_educativos.CSV: ",
      paste(faltantes_escuelas, collapse = ", "),
      call. = FALSE
    )
  }

  escuelas[, X_num := suppressWarnings(as.numeric(X))]
  escuelas[, Y_num := suppressWarnings(as.numeric(Y))]
  radio_tierra <- 6378137
  escuelas[, lon := X_num * 180 / (pi * radio_tierra)]
  escuelas[, lat := (180 / pi) * (2 * atan(exp(Y_num / radio_tierra)) - pi / 2)]
  escuelas[, amie_norm := normalizar_llave(AMIE)]
  escuelas[, parroquia_norm := normalizar_codigo(DPA_PARROQ)]
  escuelas[, canton_norm := normalizar_codigo(DPA_CANTON)]

  escuelas_validas <- escuelas[
    !is.na(amie_norm) & nzchar(amie_norm)
  ]
  ids_establecimientos <- unique(escuelas_validas$amie_norm)
  escuelas_por_amie <- escuelas_validas[
    order(is.na(lon) | is.na(lat)),
    .SD[1],
    by = "amie_norm"
  ]
  centroides_parroquia <- escuelas[
    !is.na(parroquia_norm) & is.finite(lon) & is.finite(lat),
    .(lon_centroide = mean(lon), lat_centroide = mean(lat)),
    by = "parroquia_norm"
  ]
  centroides_canton <- escuelas[
    !is.na(canton_norm) & is.finite(lon) & is.finite(lat),
    .(lon_centroide = mean(lon), lat_centroide = mean(lat)),
    by = "canton_norm"
  ]

  cat("\nRangos transformados desde EPSG:3857 a EPSG:4326 (todas las escuelas):\n")
  cat(
    "  lon: ", paste(format(range(escuelas$lon, na.rm = TRUE), digits = 7), collapse = " a "),
    " grados\n  lat: ",
    paste(format(range(escuelas$lat, na.rm = TRUE), digits = 7), collapse = " a "),
    " grados\n",
    sep = ""
  )
  cat("Fórmulas: lon = X * 180 / (pi * 6378137); lat = (180 / pi) * (2 * atan(exp(Y / 6378137)) - pi / 2).\n")

  bachillerato_por_periodo <- list()
  for (periodo in periodos) {
    datos <- datos_por_periodo[[periodo]]
    if (!"grado" %in% names(datos)) {
      cat("\n", periodo, ": no tiene columna grado; se omite del subconjunto.\n", sep = "")
      next
    }
    bach <- data.table::copy(datos[grado == "3"])
    bach[, periodo := periodo]
    bach[, amie_norm := normalizar_llave(amie)]
    bach[, parroquia_norm := if ("id_parr" %in% names(bach)) {
      normalizar_codigo(id_parr)
    } else {
      NA_character_
    }]
    bach[, canton_norm := if ("id_cant" %in% names(bach)) {
      normalizar_codigo(id_cant)
    } else {
      NA_character_
    }]
    if (!"es_regeva" %in% names(bach)) {
      bach[, es_regeva := NA_character_]
    }
    bachillerato_por_periodo[[periodo]] <- bach
  }

  bachillerato <- data.table::rbindlist(
    bachillerato_por_periodo,
    use.names = TRUE,
    fill = TRUE
  )
  if (nrow(bachillerato) == 0) {
    cat("No se encontraron registros con grado == 3.\n")
  } else {
    bachillerato[, cruce_amie := !is.na(amie_norm) & amie_norm %in% ids_establecimientos]
    cat("\nObservaciones e instituciones AMIE únicas por periodo, ciclo y es_regeva:\n")
    resumen <- bachillerato[, .(
      observaciones = .N,
      amie_unicos = contar_unicos(amie_norm)
    ), by = .(periodo, ciclo, es_regeva)]
    print(resumen[order(periodo, ciclo, es_regeva)])

    cat("\nTasas de cruce AMIE (AMIE normalizado: mayúsculas y sin espacios):\n")
    cruce <- bachillerato[, .(
      estudiantes = .N,
      estudiantes_con_amie = sum(!is.na(amie_norm)),
      estudiantes_cruzados = sum(cruce_amie),
      pct_estudiantes_cruzados = 100 * sum(cruce_amie) / .N,
      amie_unicos = contar_unicos(amie_norm),
      amie_unicos_cruzados = contar_unicos(amie_norm[cruce_amie]),
      pct_amie_unicos_cruzados = if (contar_unicos(amie_norm) == 0) {
        NA_real_
      } else {
        100 * contar_unicos(amie_norm[cruce_amie]) / contar_unicos(amie_norm)
      }
    ), by = .(periodo, ciclo, es_regeva)]
    print(cruce[order(periodo, ciclo, es_regeva)])

    escuelas_bach <- unique(
      bachillerato[!is.na(amie_norm),
        .(periodo, ciclo, es_regeva, amie_norm, parroquia_norm, canton_norm)]
    )
    escuelas_bach <- merge(
      escuelas_bach,
      escuelas_por_amie[, .(amie_norm, lon, lat)],
      by = "amie_norm",
      all.x = TRUE,
      sort = FALSE
    )
    escuelas_bach[, metodo_ubicacion := data.table::fifelse(
      is.finite(lon) & is.finite(lat),
      "AMIE",
      NA_character_
    )]

    sin_coord <- which(!is.finite(escuelas_bach$lon) | !is.finite(escuelas_bach$lat))
    if (length(sin_coord) > 0) {
      parroquias <- match(
        escuelas_bach$parroquia_norm[sin_coord],
        centroides_parroquia$parroquia_norm
      )
      ubicables_parroquia <- !is.na(parroquias)
      if (any(ubicables_parroquia)) {
        filas <- sin_coord[ubicables_parroquia]
        escuelas_bach[filas, `:=`(
          lon = centroides_parroquia$lon_centroide[parroquias[ubicables_parroquia]],
          lat = centroides_parroquia$lat_centroide[parroquias[ubicables_parroquia]],
          metodo_ubicacion = "centroide_parroquia"
        )]
      }

      sin_coord <- which(!is.finite(escuelas_bach$lon) | !is.finite(escuelas_bach$lat))
      cantones <- match(
        escuelas_bach$canton_norm[sin_coord],
        centroides_canton$canton_norm
      )
      ubicables_canton <- !is.na(cantones)
      if (any(ubicables_canton)) {
        filas <- sin_coord[ubicables_canton]
        escuelas_bach[filas, `:=`(
          lon = centroides_canton$lon_centroide[cantones[ubicables_canton]],
          lat = centroides_canton$lat_centroide[cantones[ubicables_canton]],
          metodo_ubicacion = "centroide_canton"
        )]
      }
    }

    cat("\nUbicación de AMIE no cruzados, usando centroide parroquial y luego cantonal:\n")
    ubicacion <- merge(
      escuelas_bach[!amie_norm %in% ids_establecimientos],
      bachillerato[, .(estudiantes = .N), by = .(periodo, ciclo, es_regeva, amie_norm)],
      by = c("periodo", "ciclo", "es_regeva", "amie_norm"),
      all.x = TRUE,
      sort = FALSE
    )
    if (nrow(ubicacion) == 0) {
      cat("No hay AMIE no cruzados en el subconjunto.\n")
    } else {
      resumen_ubicacion <- ubicacion[, .(
        amie_no_cruzados = contar_unicos(amie_norm),
        amie_con_centroide_parroquia = contar_unicos(
          amie_norm[metodo_ubicacion == "centroide_parroquia"]
        ),
        amie_con_centroide_canton = contar_unicos(
          amie_norm[metodo_ubicacion == "centroide_canton"]
        ),
        amie_sin_ubicacion = contar_unicos(
          amie_norm[is.na(metodo_ubicacion)]
        ),
        estudiantes_no_cruzados = sum(estudiantes),
        estudiantes_ubicables_por_centroides = sum(
          estudiantes[metodo_ubicacion %in% c(
            "centroide_parroquia", "centroide_canton"
          )],
          na.rm = TRUE
        )
      ), by = .(periodo, ciclo, es_regeva)]
      print(resumen_ubicacion[order(periodo, ciclo, es_regeva)])
      cat("\nDetalle de AMIE no cruzados y su ubicación administrativa:\n")
      print(ubicacion[, .(
        periodo, ciclo, es_regeva, amie_norm, estudiantes,
        id_parr = parroquia_norm, id_cant = canton_norm, metodo_ubicacion
      )][order(periodo, ciclo, es_regeva, amie_norm)])
    }

    cat("\nCeldas aproximadas NASA POWER (pasos 0.5° lat x 0.625° lon):\n")
    escuelas_bach[, `:=`(
      lat_celda = round(lat / 0.5) * 0.5,
      lon_celda = round(lon / 0.625) * 0.625
    )]
    celdas <- escuelas_bach[
      is.finite(lat_celda) & is.finite(lon_celda),
      .(
        amie_ubicables = .N,
        celdas_power_unicas = data.table::uniqueN(
          paste(lat_celda, lon_celda, sep = "/")
        )
      ),
      by = .(periodo, ciclo, es_regeva)
    ]
    print(celdas[order(periodo, ciclo, es_regeva)])
    cat("\nProvincias y cantones únicos por periodo y es_regeva:\n")
    administracion <- bachillerato[, .(
      provincias_unicas = contar_unicos(id_prov),
      cantones_unicos = contar_unicos(id_cant)
    ), by = .(periodo, ciclo, es_regeva)]
    print(administracion[order(periodo, ciclo, es_regeva)])
  }

  seccion("FIN DE LA AUDITORÍA")
  cat("Reporte guardado en: ", reporte_path, "\n", sep = "")
  invisible(reporte_path)
}

main()
