#!/usr/bin/env Rscript

paquetes <- c("readr", "dplyr", "readxl", "stringr", "data.table")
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
    bases_dir <- dirname(normalizePath(archivo_script[1], winslash = "/", mustWork = TRUE))
  } else if (basename(getwd()) == "bases") {
    bases_dir <- normalizePath(getwd(), winslash = "/", mustWork = TRUE)
  } else {
    bases_dir <- normalizePath(file.path(getwd(), "bases"), winslash = "/", mustWork = TRUE)
  }

  reporte_path <- file.path(bases_dir, "reporte_auditoria_inicial.txt")
  sink(reporte_path, split = TRUE)
  on.exit(sink(), add = TRUE)

  linea <- paste(rep("=", 78), collapse = "")
  seccion <- function(titulo) {
    cat("\n", linea, "\n", titulo, "\n", linea, "\n", sep = "")
  }
  normalizar_nombre <- function(x) {
    tolower(gsub("[^[:alnum:]]", "", basename(x)))
  }
  resolver_archivo <- function(nombre_esperado) {
    disponibles <- list.files(bases_dir, full.names = TRUE)
    coincidencias <- disponibles[
      normalizar_nombre(disponibles) == normalizar_nombre(nombre_esperado)
    ]

    if (length(coincidencias) != 1) {
      stop(
        "Se esperaba encontrar exactamente un archivo para '",
        nombre_esperado,
        "' en ",
        bases_dir,
        "; encontrados: ",
        length(coincidencias),
        call. = FALSE
      )
    }

    coincidencias
  }
  detectar_separador <- function(archivo) {
    columnas_punto_coma <- length(names(data.table::fread(
      archivo,
      sep = ";",
      nrows = 0L,
      data.table = FALSE,
      showProgress = FALSE
    )))
    columnas_coma <- length(names(data.table::fread(
      archivo,
      sep = ",",
      nrows = 0L,
      data.table = FALSE,
      showProgress = FALSE
    )))

    if (columnas_punto_coma >= columnas_coma) ";" else ","
  }

  cat("AUDITORÍA INICIAL DE BASES: CLIMA Y EDUCACIÓN EN ECUADOR\n")
  cat("Fecha de ejecución: ", format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "\n", sep = "")
  cat("Carpeta auditada: ", bases_dir, "\n", sep = "")

  seccion("1. ESTABLECIMIENTOS EDUCATIVOS")
  archivo_prj <- resolver_archivo("establecimientos_educativos.prj")
  cat("CRS declarado en ", basename(archivo_prj), ":\n", sep = "")
  cat(readr::read_file(archivo_prj), "\n")

  archivo_escuelas <- resolver_archivo("establecimientos_educativos.CSV")
  datos_escuelas <- data.table::fread(
    archivo_escuelas,
    data.table = FALSE,
    showProgress = FALSE
  )

  cat("\nColumnas (", length(names(datos_escuelas)), "):\n", sep = "")
  cat(paste(names(datos_escuelas), collapse = ", "), "\n")
  cat("\nPrimeras 5 filas:\n")
  print(utils::head(datos_escuelas, 5))

  nombres_coord <- stringr::str_detect(
    names(datos_escuelas),
    stringr::regex("lat|lon|long|coord|este|norte", ignore_case = TRUE)
  ) | names(datos_escuelas) %in% c("X", "Y")
  if (!any(nombres_coord)) {
    nombres_coord <- names(datos_escuelas) %in% c("x", "y")
  }
  columnas_coord <- names(datos_escuelas)[
    vapply(datos_escuelas, is.numeric, logical(1)) & nombres_coord
  ]
  cat("\nRangos de columnas numéricas de coordenadas:\n")
  if (length(columnas_coord) == 0) {
    cat("No se identificaron columnas numéricas de coordenadas por sus nombres.\n")
  } else {
    for (columna in columnas_coord) {
      valores <- datos_escuelas[[columna]]
      valores <- valores[!is.na(valores)]
      if (length(valores) == 0) {
        cat("  ", columna, ": sin valores numéricos disponibles\n", sep = "")
      } else {
        rango <- range(valores)
        cat(
          "  ", columna, ": min = ", format(rango[1]), "; max = ",
          format(rango[2]), "\n",
          sep = ""
        )
      }
    }
  }
  rm(datos_escuelas)

  archivos_ineval <- c(
    "SEST22_Micro_24795_20240220_CSV.csv",
    "SEST23_Micro_39339_20231214_CSV.csv",
    "SEST24_Micro_50545_20241216_CSV.csv",
    "SEST25_micro_50578_20251215_CSV.csv"
  )
  patrones_columnas <- list(
    fecha = "fecha|date",
    anio = "año|anio|ano|year",
    periodo = "periodo|período|period",
    regimen = "regimen|régimen|nm_regi",
    ciclo = "ciclo",
    grado_nivel = "grado|nivel|subnivel",
    amie_institucion = "amie|inst|escuela",
    provincia = "prov",
    canton = "cant",
    parroquia = "parr",
    zona = "zona",
    puntajes = "puntaje|nota|inev|mat|len|cien|soc",
    sexo_genero = "sexo|género|genero",
    isec_socio = "isec|socio"
  )
  patrones_frecuencia <- list(
    régimen = patrones_columnas$regimen,
    `grado/nivel` = patrones_columnas$grado_nivel,
    `periodo/año` = paste(
      patrones_columnas$periodo,
      patrones_columnas$anio,
      sep = "|"
    )
  )

  seccion("2–3. ARCHIVOS INEVAL: ESTRUCTURA, COLUMNAS Y FRECUENCIAS")
  for (nombre in archivos_ineval) {
    archivo <- resolver_archivo(nombre)
    separador <- detectar_separador(archivo)
    datos <- data.table::fread(
      archivo,
      sep = separador,
      data.table = FALSE,
      showProgress = FALSE
    )
    nombres <- names(datos)

    cat("\n--- ", basename(archivo), " ---\n", sep = "")
    cat(
      "Separador detectado: '", separador, "' | Filas: ",
      nrow(datos), " | Columnas: ", ncol(datos), "\n",
      sep = ""
    )

    columnas_detectadas <- lapply(patrones_columnas, function(patron) {
      nombres[stringr::str_detect(nombres, stringr::regex(patron, ignore_case = TRUE))]
    })
    for (categoria in names(columnas_detectadas)) {
      cat(
        "  ", categoria, ": ",
        if (length(columnas_detectadas[[categoria]]) == 0) {
          "(ninguna)"
        } else {
          paste(columnas_detectadas[[categoria]], collapse = ", ")
        },
        "\n",
        sep = ""
      )
    }

    for (categoria in names(patrones_frecuencia)) {
      columnas <- nombres[stringr::str_detect(
        nombres,
        stringr::regex(patrones_frecuencia[[categoria]], ignore_case = TRUE)
      )]
      cat("\nFrecuencias de ", categoria, ":\n", sep = "")
      if (length(columnas) == 0) {
        cat("  No se detectaron columnas para esta categoría.\n")
      } else {
        for (columna in columnas) {
          cat("  ", columna, ":\n", sep = "")
          print(table(datos[[columna]], useNA = "ifany"))
        }
      }
    }

    columnas_fecha <- nombres[stringr::str_detect(
      nombres,
      stringr::regex(patrones_columnas$fecha, ignore_case = TRUE)
    )]
    if (length(columnas_fecha) > 0) {
      cat("\nMuestra de valores únicos de fecha:\n")
      for (columna in columnas_fecha) {
        valores <- unique(stats::na.omit(datos[[columna]]))
        cat(
          "  ", columna, ": ",
          if (length(valores) == 0) {
            "(sin valores)"
          } else {
            paste(utils::head(as.character(valores), 10), collapse = " | ")
          },
          "\n",
          sep = ""
        )
      }
    } else {
      cat("\nNo se detectaron columnas de fecha.\n")
    }

    rm(datos)
    invisible(gc())
  }

  archivos_diccionario <- c(
    "SEST22_diccionariomicro_20221215_DIC.xlsx",
    "SEST23 diccionariomicro 150 20231214 DIC.xlsx",
    "SEST24_diccionariomicro_228_20241216_DIC.xlsx",
    "SEST25_diccionariomicro_20260410_DIC.xlsx"
  )
  patron_diccionario <- "fecha|amie|r[eé]gimen|provincia|cant[oó]n"

  seccion("4. DICCIONARIOS INEVAL: LLAVES Y CAMPOS")
  for (nombre in archivos_diccionario) {
    archivo <- resolver_archivo(nombre)
    cat("\n--- ", basename(archivo), " ---\n", sep = "")
    hojas <- readxl::excel_sheets(archivo)

    for (hoja in hojas) {
      diccionario <- readxl::read_excel(
        archivo,
        sheet = hoja,
        col_types = "text"
      )
      valores <- as.data.frame(diccionario, stringsAsFactors = FALSE)
      if (nrow(valores) == 0 || ncol(valores) == 0) {
        cat("Hoja '", hoja, "': vacía.\n", sep = "")
        next
      }

      texto_filas <- apply(
        as.matrix(valores),
        1,
        paste,
        collapse = " "
      )
      coincidencias <- stringr::str_detect(
        texto_filas,
        stringr::regex(patron_diccionario, ignore_case = TRUE)
      )
      diccionario_filtrado <- dplyr::filter(
        dplyr::mutate(diccionario, .auditoria_coincide = coincidencias),
        .auditoria_coincide
      )
      diccionario_filtrado <- dplyr::select(
        diccionario_filtrado,
        -.auditoria_coincide
      )

      cat("Hoja '", hoja, "': ", sum(coincidencias), " filas relevantes.\n", sep = "")
      if (any(coincidencias)) {
        print(as.data.frame(diccionario_filtrado), row.names = FALSE)
      }
    }
  }

  seccion("5. RESUMEN DE preparacion_datos.R Y VARIABLES PARA CAPITULOS")
  archivo_preparacion <- resolver_archivo("preparacion_datos.R")
  codigo_preparacion <- readr::read_file(archivo_preparacion)
  lineas_salida <- stringr::str_extract_all(
    codigo_preparacion,
    stringr::regex("^\\s*(?:saveRDS|write_csv|write\\.csv)\\s*\\([^\\n]*", multiline = TRUE)
  )[[1]]

  cat("Archivo revisado: ", basename(archivo_preparacion), "\n", sep = "")
  cat("Llamadas de salida encontradas:\n")
  if (length(lineas_salida) == 0) {
    cat("  No se detectaron llamadas write_csv()/write.csv()/saveRDS().\n")
  } else {
    cat(paste0("  ", trimws(lineas_salida), collapse = "\n"), "\n")
  }
  cat(
    "\nLa base que consumen los capítulos es base_ce_corregida.rds. ",
    "El objeto guardado, data, contiene id_prov, inev, imat, regimen, ",
    "mes_evaluacion, anio_evaluacion y las variables de control disponibles ",
    "(tp_sexo, tp_area, sostenimiento o tp_sostenimiento); añade ",
    "lat_provincia, lon_provincia, lat_power, lon_power y ",
    "dias_calor_extremo mediante los cruces geográficos y climáticos.\n",
    sep = ""
  )
  cat(
    "También genera centroides_provincias.csv. Los resultados consultados en ",
    "capitulos/ usan principalmente inev, imat, regimen, tp_sexo, tp_area, ",
    "sostenimiento y dias_calor_extremo.\n",
    sep = ""
  )

  seccion("FIN DE LA AUDITORÍA")
  cat("Reporte guardado en: ", reporte_path, "\n", sep = "")
  invisible(reporte_path)
}

main()
