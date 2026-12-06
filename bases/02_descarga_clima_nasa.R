#!/usr/bin/env Rscript

paquetes <- c("data.table", "dplyr", "stringr", "nasapower", "geosphere")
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
  library(nasapower)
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

  linea <- paste(rep("=", 78), collapse = "")
  seccion <- function(titulo) {
    cat("\n", linea, "\n", titulo, "\n", linea, "\n", sep = "")
  }
  resolver_archivo <- function(periodo) {
    encontrados <- list.files(
      bases_dir,
      pattern = paste0("^", periodo, ".*CSV\\.csv$"),
      full.names = TRUE,
      ignore.case = TRUE
    )
    if (length(encontrados) != 1) {
      stop(
        "Se esperaba exactamente un CSV para ", periodo, " en ", bases_dir,
        "; encontrados: ", length(encontrados),
        call. = FALSE
      )
    }
    encontrados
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
  validar_columnas <- function(datos, requeridas, nombre) {
    faltantes <- setdiff(requeridas, names(datos))
    if (length(faltantes) > 0) {
      stop(
        "Faltan columnas en ", nombre, ": ",
        paste(faltantes, collapse = ", "),
        call. = FALSE
      )
    }
  }
  mediana_administrativa <- function(datos, codigo) {
    datos[
      !is.na(get(codigo)) & is.finite(lon) & is.finite(lat),
      .(lon = stats::median(lon), lat = stats::median(lat)),
      by = codigo
    ]
  }
  agregar_mediana_administrativa <- function(catalogo, tabla, codigo_catalogo, codigo_tabla, nivel) {
    pendientes <- which(!is.finite(catalogo$lon) | !is.finite(catalogo$lat))
    if (length(pendientes) == 0) {
      return(catalogo)
    }
    indices <- match(
      catalogo[[codigo_catalogo]][pendientes],
      tabla[[codigo_tabla]]
    )
    encontrados <- !is.na(indices)
    if (any(encontrados)) {
      filas <- pendientes[encontrados]
      catalogo[filas, `:=`(
        lon = tabla$lon[indices[encontrados]],
        lat = tabla$lat[indices[encontrados]],
        nivel_geo = nivel
      )]
    }
    catalogo
  }

  cat("DESCARGA DE NASA POWER: ESCUELAS Y NODOS DIARIOS\n")
  fecha_descarga_utc <- format(
    as.POSIXct(Sys.time(), tz = "UTC"),
    "%Y-%m-%d %H:%M:%S UTC",
    tz = "UTC"
  )
  cat("Fecha de ejecución: ", fecha_descarga_utc, "\n", sep = "")
  cat("Carpeta de datos: ", bases_dir, "\n", sep = "")

  seccion("1. MEDIANAS ADMINISTRATIVAS DE ESTABLECIMIENTOS")
  archivo_establecimientos <- file.path(
    bases_dir,
    "establecimientos_educativos.csv"
  )
  if (!file.exists(archivo_establecimientos)) {
    stop("No se encontró ", archivo_establecimientos, call. = FALSE)
  }
  establecimientos <- data.table::fread(
    archivo_establecimientos,
    sep = ",",
    colClasses = "character",
    na.strings = c("", "NA"),
    showProgress = FALSE
  )
  validar_columnas(
    establecimientos,
    c("X", "Y", "AMIE", "DPA_PROVIN", "DPA_CANTON", "DPA_PARROQ"),
    basename(archivo_establecimientos)
  )
  establecimientos[, `:=`(
    X_num = suppressWarnings(as.numeric(X)),
    Y_num = suppressWarnings(as.numeric(Y))
  )]
  radio_tierra <- 6378137
  establecimientos[, `:=`(
    lon = X_num * 180 / (pi * radio_tierra),
    lat = (180 / pi) * (2 * atan(exp(Y_num / radio_tierra)) - pi / 2),
    dpa_prov = estandarizar_codigo(DPA_PROVIN, 2),
    dpa_cant = estandarizar_codigo(DPA_CANTON, 4),
    dpa_parr = estandarizar_codigo(DPA_PARROQ, 6),
    amie_norm = estandarizar_amie(AMIE)
  )]

  coordenadas_amie <- establecimientos[
    !is.na(amie_norm) & nzchar(amie_norm) & is.finite(lon) & is.finite(lat),
    .(lon = data.table::first(lon), lat = data.table::first(lat)),
    by = "amie_norm"
  ]
  centroides_parroquia <- mediana_administrativa(establecimientos, "dpa_parr")
  centroides_canton <- mediana_administrativa(establecimientos, "dpa_cant")
  centroides_provincia <- mediana_administrativa(establecimientos, "dpa_prov")
  cat("Establecimientos leídos: ", nrow(establecimientos), "\n", sep = "")
  cat(
    "Centroides disponibles: parroquias ", nrow(centroides_parroquia),
    "; cantones ", nrow(centroides_canton),
    "; provincias ", nrow(centroides_provincia), "\n",
    sep = ""
  )

  seccion("2. CATÁLOGO DE ESCUELAS DE TERCERO DE BACHILLERATO")
  periodos <- c("SEST22", "SEST23", "SEST24", "SEST25")
  catalogos <- vector("list", length(periodos))
  names(catalogos) <- periodos
  for (periodo in periodos) {
    archivo <- resolver_archivo(periodo)
    separador <- if (periodo == "SEST24") "," else ";"
    datos <- data.table::fread(
      archivo,
      sep = separador,
      colClasses = "character",
      na.strings = c("", "NA"),
      showProgress = FALSE
    )
    validar_columnas(
      datos,
      c("grado", "amie", "id_parr", "id_cant", "id_prov"),
      basename(archivo)
    )
    datos <- datos[grado == "3"]
    catalogos[[periodo]] <- unique(data.table::data.table(
      amie_norm = estandarizar_amie(datos$amie),
      id_parr = estandarizar_codigo(datos$id_parr, 6),
      id_cant = estandarizar_codigo(datos$id_cant, 4),
      id_prov = estandarizar_codigo(datos$id_prov, 2)
    ))
    cat(
      periodo, ": ", nrow(datos), " estudiantes; ",
      nrow(catalogos[[periodo]]), " combinaciones únicas de llaves.\n",
      sep = ""
    )
  }
  catalogo <- unique(
    data.table::rbindlist(catalogos, use.names = TRUE, fill = TRUE),
    by = c("amie_norm", "id_parr", "id_cant", "id_prov")
  )
  catalogo[, `:=`(
    lon = NA_real_,
    lat = NA_real_,
    nivel_geo = NA_character_
  )]

  indice_amie <- match(catalogo$amie_norm, coordenadas_amie$amie_norm)
  cruce_amie <- !is.na(indice_amie)
  if (any(cruce_amie)) {
    catalogo[cruce_amie, `:=`(
      lon = coordenadas_amie$lon[indice_amie[cruce_amie]],
      lat = coordenadas_amie$lat[indice_amie[cruce_amie]],
      nivel_geo = "amie"
    )]
  }
  catalogo <- agregar_mediana_administrativa(
    catalogo, centroides_parroquia, "id_parr", "dpa_parr", "parroquia"
  )
  catalogo <- agregar_mediana_administrativa(
    catalogo, centroides_canton, "id_cant", "dpa_cant", "canton"
  )
  catalogo <- agregar_mediana_administrativa(
    catalogo, centroides_provincia, "id_prov", "dpa_prov", "provincia"
  )
  catalogo[is.na(nivel_geo), nivel_geo := "sin_ubicacion"]

  catalogo[, `:=`(
    lat_grid = floor(lat / 0.5) * 0.5 + 0.25,
    lon_grid = floor(lon / 0.625) * 0.625 + 0.3125
  )]
  catalogo[, cell_id := ifelse(
    is.finite(lat_grid) & is.finite(lon_grid),
    paste0(sprintf("%.4f", lat_grid), "_", sprintf("%.4f", lon_grid)),
    NA_character_
  )]
  if (requireNamespace("geosphere", quietly = TRUE)) {
    catalogo[, distancia_nodo_km := ifelse(
      is.finite(lon) & is.finite(lat) & is.finite(lon_grid) & is.finite(lat_grid),
      geosphere::distHaversine(
        cbind(lon, lat),
        cbind(lon_grid, lat_grid)
      ) / 1000,
      NA_real_
    )]
  }

  archivo_catalogo_rds <- file.path(bases_dir, "catalogo_escuelas_geo.rds")
  archivo_catalogo_csv <- file.path(bases_dir, "catalogo_escuelas_geo.csv")
  saveRDS(catalogo, archivo_catalogo_rds)
  data.table::fwrite(catalogo, archivo_catalogo_csv, na = "NA")
  cat("Escuelas únicas en catálogo: ", nrow(catalogo), "\n", sep = "")
  print(catalogo[, .N, by = nivel_geo][order(nivel_geo)])

  nodos <- unique(catalogo[
    !is.na(cell_id),
    .(cell_id, lon_grid, lat_grid)
  ])
  data.table::setorder(nodos, cell_id)
  if (nrow(nodos) == 0) {
    stop("No hay nodos geográficos para descargar.", call. = FALSE)
  }
  cat("Nodos NASA POWER únicos: ", nrow(nodos), "\n", sep = "")

  seccion("3. DESCARGA DIARIA CON CACHÉ POR CELDA")
  cache_dir <- file.path(bases_dir, "cache_nasa")
  if (!dir.exists(cache_dir) && !dir.create(cache_dir, recursive = TRUE)) {
    stop("No se pudo crear la carpeta de caché: ", cache_dir, call. = FALSE)
  }
  parametros <- c("T2M_MAX", "T2M", "T2M_MIN", "PRECTOTCORR", "RH2M")
  columnas_salida <- c(
    "cell_id", "lon_grid", "lat_grid", "YYYYMMDD", "YEAR", "MM", "DD",
    parametros
  )
  metadatos_nasa <- list()
  normalizar_respuesta <- function(respuesta, nodo) {
    metadatos_nasa[[nodo$cell_id]] <<- list(
      info = attr(respuesta, "POWER.Info"),
      fechas = attr(respuesta, "POWER.Dates"),
      ubicacion = attr(respuesta, "POWER.Location"),
      elevacion = attr(respuesta, "POWER.Elevation"),
      valor_faltante = attr(respuesta, "POWER.Missing_value"),
      parametros = attr(respuesta, "POWER.Parameters")
    )
    respuesta <- data.table::as.data.table(respuesta)
    if (nrow(respuesta) == 0) {
      stop("NASA POWER devolvió una respuesta vacía para ", nodo$cell_id, call. = FALSE)
    }
    if ("MO" %in% names(respuesta) && !"MM" %in% names(respuesta)) {
      data.table::setnames(respuesta, "MO", "MM")
    }
    if ("DY" %in% names(respuesta) && !"DD" %in% names(respuesta)) {
      data.table::setnames(respuesta, "DY", "DD")
    }
    validar_columnas(respuesta, parametros, paste("respuesta POWER", nodo$cell_id))

    if (!"YYYYMMDD" %in% names(respuesta)) {
      if (all(c("YEAR", "MM", "DD") %in% names(respuesta))) {
        respuesta[, YYYYMMDD := sprintf(
          "%04d%02d%02d",
          as.integer(YEAR),
          as.integer(MM),
          as.integer(DD)
        )]
      } else if (all(c("YEAR", "DOY") %in% names(respuesta))) {
        fecha <- as.Date(sprintf("%04d-01-01", as.integer(respuesta$YEAR))) +
          as.integer(respuesta$DOY) - 1L
        respuesta[, YYYYMMDD := format(fecha, "%Y%m%d")]
      } else {
        stop(
          "La respuesta POWER no incluye YYYYMMDD ni campos suficientes para ",
          "reconstruirlo (", nodo$cell_id, ").",
          call. = FALSE
        )
      }
    }
    fecha <- as.Date(as.character(respuesta$YYYYMMDD), format = "%Y%m%d")
    if (!"YEAR" %in% names(respuesta)) {
      respuesta[, YEAR := as.integer(format(fecha, "%Y"))]
    }
    if (!"MM" %in% names(respuesta)) {
      respuesta[, MM := as.integer(format(fecha, "%m"))]
    }
    if (!"DD" %in% names(respuesta)) {
      respuesta[, DD := as.integer(format(fecha, "%d"))]
    }

    for (parametro in parametros) {
      respuesta[, (parametro) := suppressWarnings(as.numeric(get(parametro)))]
      respuesta[get(parametro) == -999, (parametro) := NA_real_]
    }
    respuesta[, `:=`(
      cell_id = nodo$cell_id,
      lon_grid = nodo$lon_grid,
      lat_grid = nodo$lat_grid,
      YYYYMMDD = as.character(YYYYMMDD),
      YEAR = as.integer(YEAR),
      MM = as.integer(MM),
      DD = as.integer(DD)
    )]
    respuesta[, ..columnas_salida]
  }
  leer_cache <- function(archivo, nodo) {
    if (!file.exists(archivo)) {
      return(NULL)
    }
    cache <- tryCatch(readRDS(archivo), error = function(e) NULL)
    if (!is.data.frame(cache) ||
        !all(columnas_salida %in% names(cache)) ||
        !nrow(cache) ||
        any(is.na(cache$cell_id) | cache$cell_id != nodo$cell_id)) {
      return(NULL)
    }
    data.table::as.data.table(cache)[, ..columnas_salida]
  }
  descargar_nodo <- function(nodo) {
    ultima_falla <- NULL
    for (intento in seq_len(3L)) {
      resultado <- tryCatch(
        {
          respuesta <- nasapower::get_power(
            community = "ag",
            pars = parametros,
            dates = c("2015-01-01", "2025-12-31"),
            temporal_api = "daily",
            lonlat = c(nodo$lon_grid, nodo$lat_grid),
            time_standard = "LST"
          )
          normalizar_respuesta(respuesta, nodo)
        },
        error = function(e) e
      )
      if (!inherits(resultado, "error")) {
        return(resultado)
      }
      ultima_falla <- resultado
      cat(
        "Error en ", nodo$cell_id, " (intento ", intento, "/3): ",
        conditionMessage(resultado), "\n",
        sep = ""
      )
      if (intento < 3L) {
        Sys.sleep(2 * intento)
      }
    }
    stop(
      "Falló la descarga de la celda ", nodo$cell_id,
      " tras 3 intentos: ", conditionMessage(ultima_falla),
      call. = FALSE
    )
  }

  resultados <- vector("list", nrow(nodos))
  for (i in seq_len(nrow(nodos))) {
    nodo <- nodos[i]
    archivo_cache <- file.path(cache_dir, paste0(nodo$cell_id, ".rds"))
    datos_celda <- leer_cache(archivo_cache, nodo)
    if (is.null(datos_celda)) {
      cat(
        sprintf("[%d/%d] Descargando %s ...\n", i, nrow(nodos), nodo$cell_id)
      )
      datos_celda <- descargar_nodo(nodo)
      temporal <- tempfile(
        pattern = paste0(nodo$cell_id, "_"),
        tmpdir = cache_dir,
        fileext = ".rds"
      )
      saveRDS(datos_celda, temporal)
      if (file.exists(archivo_cache)) {
        unlink(archivo_cache)
      }
      if (!file.rename(temporal, archivo_cache)) {
        stop("No se pudo guardar la caché para ", nodo$cell_id, call. = FALSE)
      }
    } else {
      cat(sprintf("[%d/%d] Caché vigente: %s\n", i, nrow(nodos), nodo$cell_id))
    }
    resultados[[i]] <- datos_celda
    if (i < nrow(nodos)) {
      Sys.sleep(0.5)
    }
  }

  seccion("4. CONSOLIDACIÓN Y REPORTE DE CALIDAD")
  clima <- data.table::rbindlist(resultados, use.names = TRUE, fill = TRUE)
  data.table::setcolorder(clima, columnas_salida)
  for (parametro in parametros) {
    clima[get(parametro) == -999, (parametro) := NA_real_]
  }
  archivo_clima_rds <- file.path(bases_dir, "clima_nasa_diario_nodos.rds")
  archivo_clima_csv <- file.path(bases_dir, "clima_nasa_diario_nodos.csv")
  saveRDS(clima, archivo_clima_rds)
  data.table::fwrite(clima, archivo_clima_csv, na = "NA")

  reporte_path <- file.path(bases_dir, "reporte_descarga_clima.txt")
  sink(reporte_path, split = TRUE)
  on.exit(sink(), add = TRUE)
  cat("REPORTE DE DESCARGA NASA POWER\n")
  cat("Fecha de ejecución: ", fecha_descarga_utc, "\n", sep = "")
  cat("Rango solicitado: 2015-01-01 a 2025-12-31 (diario)\n")
  cat("API: NASA POWER Daily, comunidad AG, tiempo LST\n")
  cat("Paquete nasapower: ", as.character(utils::packageVersion("nasapower")), "\n", sep = "")
  cat(
    "Parámetros y unidades: T2M_MAX/T2M/T2M_MIN (°C); ",
    "PRECTOTCORR (mm/día); RH2M (%).\n",
    sep = ""
  )
  if (length(metadatos_nasa) > 0L) {
    metadata <- metadatos_nasa[[1L]]
    cat("Metadatos del encabezado POWER (primera respuesta de red):\n")
    for (nombre in names(metadata)) {
      cat(
        "  ", nombre, ": ",
        paste(metadata[[nombre]], collapse = "\n    "),
        "\n",
        sep = ""
      )
    }
  } else {
    cat(
      "Metadatos del encabezado POWER: no disponibles en esta ejecución ",
      "porque todas las celdas se resolvieron desde caché; la caché tabular ",
      "no conserva esos atributos.\n",
      sep = ""
    )
  }
  cat(
    "Resolución nativa meteorológica documentada por NASA POWER: ",
    "0,5° latitud × 0,625° longitud. Las coordenadas consultadas por nodo ",
    "se conservan en clima_nasa_diario_nodos.csv (lon_grid, lat_grid).\n",
    sep = ""
  )
  cat("\nDistribución de escuelas por nivel geográfico:\n")
  print(catalogo[, .(
    combinaciones_llaves = .N,
    amie_unicos = data.table::uniqueN(amie_norm, na.rm = TRUE)
  ), by = nivel_geo][order(nivel_geo)])
  cat(
    "Escuelas AMIE únicas sin ubicación: ",
    data.table::uniqueN(
      catalogo[nivel_geo == "sin_ubicacion", amie_norm],
      na.rm = TRUE
    ),
    "\n",
    sep = ""
  )
  cat("\nNodos únicos descargados: ", data.table::uniqueN(clima$cell_id), "\n", sep = "")
  cat(
    "Rango de fechas observado: ",
    min(clima$YYYYMMDD, na.rm = TRUE),
    " a ",
    max(clima$YYYYMMDD, na.rm = TRUE),
    "\n",
    sep = ""
  )
  cat("Registros diarios: ", nrow(clima), "\n", sep = "")
  cat("\nResumen estadístico de variables meteorológicas:\n")
  resumen_variables <- c("T2M_MAX", "T2M", "PRECTOTCORR", "RH2M")
  resumen <- data.table::rbindlist(lapply(resumen_variables, function(variable) {
    valores <- clima[[variable]]
    disponibles <- valores[is.finite(valores)]
    data.table::data.table(
      variable = variable,
      min = if (length(disponibles)) min(disponibles) else NA_real_,
      mediana = if (length(disponibles)) stats::median(disponibles) else NA_real_,
      media = if (length(disponibles)) mean(disponibles) else NA_real_,
      max = if (length(disponibles)) max(disponibles) else NA_real_,
      pct_NA = 100 * mean(is.na(valores) | !is.finite(valores))
    )
  }))
  print(resumen)
  cat("\nValores faltantes por parámetro:\n")
  faltantes <- data.table::data.table(
    variable = parametros,
    n_NA = vapply(parametros, function(variable) {
      sum(is.na(clima[[variable]]) | !is.finite(clima[[variable]]))
    }, numeric(1))
  )
  faltantes[, pct_NA := 100 * n_NA / nrow(clima)]
  print(faltantes)
  cat(
    "\nValores -999 restantes: ",
    sum(vapply(parametros, function(variable) {
      sum(clima[[variable]] == -999, na.rm = TRUE)
    }, numeric(1))),
    "\n",
    sep = ""
  )
  cat("\nArchivos guardados:\n")
  cat("  ", archivo_catalogo_rds, "\n  ", archivo_catalogo_csv, "\n", sep = "")
  cat("  ", archivo_clima_rds, "\n  ", archivo_clima_csv, "\n", sep = "")
  cat("  Caché por celda: ", cache_dir, "\n", sep = "")
  invisible(reporte_path)
}

main()
