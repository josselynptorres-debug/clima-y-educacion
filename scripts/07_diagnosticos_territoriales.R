suppressPackageStartupMessages({
  library(data.table)
  library(fixest)
})

root <- normalizePath(".", winslash = "/", mustWork = TRUE)
bases_dir <- file.path(root, "bases")
tablas_dir <- file.path(root, "resultados", "tablas")
if (!dir.exists(tablas_dir)) {
  stop("No existe el directorio de tablas de resultados.", call. = FALSE)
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

cat("== DIAGNOSTICOS TERRITORIALES ==\n")

datos <- as.data.table(readRDS(file.path(
  bases_dir, "base_maestra_bachillerato.rds"
)))
if (nrow(datos) != 37028L) {
  stop("La base maestra no tiene 37.028 filas.", call. = FALSE)
}
if (!all(is.finite(datos$fex_inev) & datos$fex_inev > 0)) {
  stop("fex_inev no es finito y positivo en toda la muestra.", call. = FALSE)
}

datos[, z_inev_ciclo := zscore(inev), by = "ciclo"]
datos[, dias_p90_10_lectivo := dias_gt_p90_lectivo / 10]
datos[, sostenimiento_codigo := as.integer(as.character(sostenimiento))]
niveles_sostenimiento <- c(
  "Particular", "Municipal", "Fiscomisional", "Fiscal"
)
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
  regimen = factor(
    regimen,
    levels = c("Costa-Galapagos", "Sierra-Amazonia")
  ),
  ciclo = factor(ciclo, levels = sort(unique(as.character(ciclo)))),
  cell_id = factor(cell_id),
  dpa_prov = factor(dpa_prov),
  dpa_cant = factor(dpa_cant)
)]
datos[, ciclo_regimen := interaction(
  ciclo, regimen, sep = "_", drop = TRUE
)]
datos[, `:=`(
  sexo_hombre = as.integer(tp_sexo == "Hombre"),
  area_urbana = as.integer(tp_area == "Urbana")
)]

variables_clave <- c(
  "z_inev_ciclo", "anom_tmax_lectivo", "dias_p90_10_lectivo",
  "prec_media_lectivo", "rh_media_lectivo", "edad", "sexo_hombre",
  "area_urbana", "sostenimiento_codigo"
)
if (any(!vapply(datos[, ..variables_clave], function(x) {
  all(is.finite(x))
}, logical(1)))) {
  stop("Hay valores faltantes o no finitos en las variables clave.", call. = FALSE)
}
if (uniqueN(datos$dpa_prov) != 25L || uniqueN(datos$dpa_cant) != 160L) {
  stop("La base no contiene 25 unidades provinciales y 160 cantones.", call. = FALSE)
}

matriz_variables <- as.data.frame(datos[, ..variables_clave])
matriz_pearson <- stats::cor(
  matriz_variables, use = "pairwise.complete.obs", method = "pearson"
)
matriz_spearman <- stats::cor(
  matriz_variables, use = "pairwise.complete.obs", method = "spearman"
)
matriz_pearson_salida <- data.table(
  variable = rownames(matriz_pearson),
  as.data.table(matriz_pearson)
)
matriz_spearman_salida <- data.table(
  variable = rownames(matriz_spearman),
  as.data.table(matriz_spearman)
)
data.table::fwrite(
  matriz_pearson_salida,
  file.path(tablas_dir, "matriz_correlaciones_pearson.csv")
)
data.table::fwrite(
  matriz_spearman_salida,
  file.path(tablas_dir, "matriz_correlaciones_spearman.csv")
)

pares <- utils::combn(variables_clave, 2L, simplify = FALSE)
correlaciones <- data.table::rbindlist(lapply(pares, function(par) {
  x <- matriz_variables[[par[1]]]
  y <- matriz_variables[[par[2]]]
  validos <- is.finite(x) & is.finite(y)
  n <- sum(validos)
  salida <- data.table::data.table(
    variable_1 = par[1],
    variable_2 = par[2],
    n = n,
    pearson = NA_real_,
    pearson_p = NA_real_,
    spearman = NA_real_,
    spearman_p = NA_real_
  )
  if (n >= 3L && stats::sd(x[validos]) > 0 && stats::sd(y[validos]) > 0) {
    prueba_pearson <- stats::cor.test(
      x[validos], y[validos], method = "pearson"
    )
    prueba_spearman <- suppressWarnings(stats::cor.test(
      x[validos], y[validos], method = "spearman", exact = FALSE
    ))
    salida[, `:=`(
      pearson = unname(prueba_pearson$estimate),
      pearson_p = prueba_pearson$p.value,
      spearman = unname(prueba_spearman$estimate),
      spearman_p = prueba_spearman$p.value
    )]
  }
  salida
}))
data.table::fwrite(
  correlaciones,
  file.path(tablas_dir, "correlaciones_bivariadas.csv")
)

nombres_unidad_provincial <- c(
  "01" = "Azuay", "02" = "Bolivar", "03" = "Canar", "04" = "Carchi",
  "05" = "Cotopaxi", "06" = "Chimborazo", "07" = "El Oro",
  "08" = "Esmeraldas", "09" = "Guayas", "10" = "Imbabura", "11" = "Loja",
  "12" = "Los Rios", "13" = "Manabi", "14" = "Morona Santiago",
  "15" = "Napo", "16" = "Pastaza", "17" = "Pichincha",
  "18" = "Tungurahua", "19" = "Zamora Chinchipe", "20" = "Galapagos",
  "21" = "Sucumbios", "22" = "Orellana",
  "23" = "Santo Domingo de los Tsachilas", "24" = "Santa Elena",
  "90" = "Zona No Delimitada"
)

estadistico_variable <- function(variable, grupo, nivel) {
  x <- datos[[variable]]
  g <- as.character(datos[[grupo]])
  validos <- is.finite(x)
  base_grupo <- data.table::data.table(unidad_provincial = g[validos], x = x[validos])
  salida <- base_grupo[, .(
    n = .N,
    mean = mean(x),
    median = stats::median(x),
    sd = if (.N >= 2L) stats::sd(x) else NA_real_,
    iqr = stats::IQR(x),
    min = min(x),
    max = max(x)
  ), by = "unidad_provincial"]
  salida[, `:=`(nivel = nivel, variable = variable)]
  if (nivel == "24 provincias + codigo 90 (Zona No Delimitada)") {
    salida[, unidad_provincial_nombre := unname(nombres_unidad_provincial[unidad_provincial])]
  } else {
    salida[, unidad_provincial_nombre := NA_character_]
  }
  data.table::setcolorder(salida, c(
    "nivel", "unidad_provincial", "unidad_provincial_nombre", "variable",
    "n", "mean", "median", "sd", "iqr", "min", "max"
  ))
  salida
}

estadisticos_unidades_provinciales <- data.table::rbindlist(lapply(
  c("z_inev_ciclo", "anom_tmax_lectivo", "dias_p90_10_lectivo"),
  estadistico_variable,
  grupo = "dpa_prov",
  nivel = "24 provincias + codigo 90 (Zona No Delimitada)"
))
estadisticos_cantonales <- data.table::rbindlist(lapply(
  c("z_inev_ciclo", "anom_tmax_lectivo", "dias_p90_10_lectivo"),
  estadistico_variable,
  grupo = "dpa_cant",
  nivel = "Cantonal"
))
data.table::fwrite(
  estadisticos_unidades_provinciales,
  file.path(tablas_dir, "estadisticos_unidades_provinciales.csv")
)
data.table::fwrite(
  estadisticos_cantonales,
  file.path(tablas_dir, "estadisticos_cantonales.csv")
)

resumen_cantonales <- data.table::rbindlist(lapply(
  c("z_inev_ciclo", "anom_tmax_lectivo", "dias_p90_10_lectivo"),
  function(variable) {
    medias <- datos[, .(
      media = mean(get(variable), na.rm = TRUE)
    ), by = "dpa_cant"][["media"]]
    data.table::data.table(
      variable = variable,
      n_cantones = length(medias),
      media_de_medias = mean(medias),
      mediana_de_medias = stats::median(medias),
      sd_de_medias = stats::sd(medias),
      iqr_de_medias = stats::IQR(medias),
      min_media = min(medias),
      max_media = max(medias)
    )
  }
))
data.table::fwrite(
  resumen_cantonales,
  file.path(tablas_dir, "resumen_cantonales.csv")
)

prueba_territorial <- function(grupo, bloque) {
  formula <- stats::as.formula(paste("z_inev_ciclo ~", grupo))
  n <- nrow(datos)
  n_grupos <- data.table::uniqueN(datos[[grupo]])
  anova <- stats::aov(formula, data = datos)
  tabla_anova <- summary(anova)[[1]]
  welch <- stats::oneway.test(formula, data = datos, var.equal = FALSE)
  kruskal <- stats::kruskal.test(formula, data = datos)
  log_p_anova <- stats::pf(
    tabla_anova[["F value"]][1],
    tabla_anova[["Df"]][1], tabla_anova[["Df"]][2],
    lower.tail = FALSE, log.p = TRUE
  )
  log_p_welch <- stats::pf(
    unname(welch$statistic),
    unname(welch$parameter[1]), unname(welch$parameter[2]),
    lower.tail = FALSE, log.p = TRUE
  )
  log_p_kruskal <- stats::pchisq(
    unname(kruskal$statistic), unname(kruskal$parameter),
    lower.tail = FALSE, log.p = TRUE
  )
  data.table::rbindlist(list(
    data.table::data.table(
      bloque = bloque,
      prueba = "ANOVA de una via",
      estadistico = tabla_anova[["F value"]][1],
      df1 = tabla_anova[["Df"]][1],
      df2 = tabla_anova[["Df"]][2],
      p.value_log10 = log_p_anova / log(10),
      n = n,
      n_grupos = n_grupos
    ),
    data.table::data.table(
      bloque = bloque,
      prueba = "Welch-ANOVA",
      estadistico = unname(welch$statistic),
      df1 = unname(welch$parameter[1]),
      df2 = unname(welch$parameter[2]),
      p.value_log10 = log_p_welch / log(10),
      n = n,
      n_grupos = n_grupos
    ),
    data.table::data.table(
      bloque = bloque,
      prueba = "Kruskal-Wallis",
      estadistico = unname(kruskal$statistic),
      df1 = unname(kruskal$parameter),
      df2 = NA_real_,
      p.value_log10 = log_p_kruskal / log(10),
      n = n,
      n_grupos = n_grupos
    )
  ))
}

etiqueta_p <- function(log10_p) {
  if (!is.finite(log10_p)) {
    return(NA_character_)
  }
  if (log10_p < log10(2.2e-16)) {
    return("<2.2e-16")
  }
  formatC(10^log10_p, format = "e", digits = 3)
}

pruebas_territoriales <- data.table::rbindlist(list(
  prueba_territorial("dpa_prov", "24 provincias + codigo 90 (Zona No Delimitada)"),
  prueba_territorial("dpa_cant", "Canton (160 grupos)")
))
pruebas_territoriales[, p.value := vapply(
  p.value_log10, etiqueta_p, character(1)
)]
data.table::fwrite(
  pruebas_territoriales,
  file.path(tablas_dir, "pruebas_territoriales.csv")
)

prueba_t_welch <- function(grupo, g1, g2, bloque) {
  x <- datos$z_inev_ciclo
  g <- as.character(datos[[grupo]])
  x1 <- x[g == g1]
  x2 <- x[g == g2]
  prueba <- stats::t.test(x1, x2, var.equal = FALSE)
  data.table::data.table(
    bloque = bloque,
    variable = "z_inev_ciclo",
    grupo_1 = g1,
    grupo_2 = g2,
    n_1 = length(x1),
    n_2 = length(x2),
    media_1 = mean(x1),
    media_2 = mean(x2),
    diferencia = mean(x1) - mean(x2),
    estadistico = unname(prueba$statistic),
    df = unname(prueba$parameter),
    p.value = prueba$p.value
  )
}

pruebas_area_regimen <- data.table::rbindlist(list(
  prueba_t_welch("tp_area", "Rural", "Urbana", "Area"),
  prueba_t_welch(
    "regimen", "Costa-Galapagos", "Sierra-Amazonia", "Regimen"
  )
))
niveles_sost <- levels(datos$sostenimiento)
pares_sost <- utils::combn(niveles_sost, 2L, simplify = FALSE)
pruebas_sostenimiento <- data.table::rbindlist(lapply(pares_sost, function(par) {
  prueba_t_welch("sostenimiento", par[1], par[2], "Sostenimiento")
}))
pruebas_sostenimiento[, p_adj_bonferroni := stats::p.adjust(
  p.value, method = "bonferroni"
)]
pruebas_area_regimen[, p_adj_bonferroni := p.value]
pruebas_diferencias <- data.table::rbindlist(list(
  pruebas_area_regimen,
  pruebas_sostenimiento
))
data.table::fwrite(
  pruebas_diferencias,
  file.path(tablas_dir, "pruebas_diferencias_medias.csv")
)

formula_controles <- paste(
  c("tp_sexo", "edad", "I(edad^2)", "tp_area", "sostenimiento"),
  collapse = " + "
)
formula_clima <- "prec_media_lectivo + I(prec_media_lectivo^2) + rh_media_lectivo"
formula_m4 <- function(exposicion) {
  paste(exposicion, formula_controles, formula_clima, sep = " + ")
}

breusch_pagan <- function(exposicion, etiqueta) {
  formula <- stats::as.formula(paste(
    "z_inev_ciclo ~", formula_m4(exposicion),
    "+ cell_id + ciclo_regimen"
  ))
  ajuste <- stats::lm(formula, data = datos)
  matriz <- stats::model.matrix(ajuste)
  residuos2 <- stats::residuals(ajuste)^2
  auxiliar <- stats::lm.fit(matriz, residuos2)
  suma_total <- sum((residuos2 - mean(residuos2))^2)
  r2_auxiliar <- if (suma_total > 0) {
    1 - sum(auxiliar$residuals^2) / suma_total
  } else {
    NA_real_
  }
  df <- auxiliar$rank - 1L
  estadistico <- nrow(matriz) * r2_auxiliar
  log_p <- stats::pchisq(
    estadistico, df = df, lower.tail = FALSE, log.p = TRUE
  )
  data.table::data.table(
    modelo = etiqueta,
    exposicion = exposicion,
    n = stats::nobs(ajuste),
    bp_statistic = estadistico,
    bp_df = df,
    bp_p_value = exp(log_p),
    bp_log10_p_value = log_p / log(10),
    bp_p_label = if (is.finite(exp(log_p)) && exp(log_p) > 0) {
      formatC(exp(log_p), format = "e", digits = 3)
    } else {
      "<5e-324"
    },
    r2_auxiliar = r2_auxiliar,
    metodo = "Breusch-Pagan clasico (1979)"
  )
}

pruebas_bp <- data.table::rbindlist(list(
  breusch_pagan("anom_tmax_lectivo", "M4 anomalia Tmax"),
  breusch_pagan("dias_p90_10_lectivo", "M4 dias p90")
))
data.table::fwrite(
  pruebas_bp,
  file.path(tablas_dir, "breusch_pagan_m4.csv")
)

linea_base <- data.table::fread(file.path(
  tablas_dir, "sensibilidad_geografica_issue2.csv"
))

ajustar_fe_cantonal <- function(exposicion, especificacion, cluster) {
  pesos <- if (especificacion == "M5") {
    stats::as.formula("~fex_inev")
  } else {
    NULL
  }
  formula <- stats::as.formula(paste(
    "z_inev_ciclo ~", formula_m4(exposicion),
    "| dpa_cant + ciclo_regimen"
  ))
  ajuste <- fixest::feols(
    formula,
    data = datos,
    cluster = stats::as.formula(paste0("~", cluster)),
    weights = pesos
  )
  if (stats::nobs(ajuste) != nrow(datos)) {
    stop(
      "El modelo con FE cantonal cambio el tamano de muestra.",
      call. = FALSE
    )
  }
  coeficientes <- summary(ajuste)$coeftable
  if (!exposicion %in% rownames(coeficientes)) {
    stop(
      "La exposicion ", exposicion, " no es estimable con FE cantonal.",
      call. = FALSE
    )
  }
  fila <- coeficientes[exposicion, ]
  intervalo <- stats::confint(ajuste, parm = exposicion)
  idx_base <- which(
    linea_base$asignacion == "Base" &
      linea_base$exposicion == exposicion &
      linea_base$especificacion == especificacion
  )
  base_modelo <- linea_base[idx_base]
  if (nrow(base_modelo) != 1L) {
    stop(
      "No se encontro la linea base para comparar: exposicion=",
      exposicion, ", especificacion=", especificacion,
      ", filas=", nrow(base_modelo), ".",
      call. = FALSE
    )
  }
  data.table::data.table(
    modelo = "M4/M5 con FE canton",
    exposicion = exposicion,
    especificacion = especificacion,
    cluster = cluster,
    estimate = as.numeric(fila[["Estimate"]]),
    std.error = as.numeric(fila[["Std. Error"]]),
    statistic = as.numeric(fila[["t value"]]),
    p.value = as.numeric(fila[["Pr(>|t|)"]]),
    conf.low = as.numeric(intervalo[1]),
    conf.high = as.numeric(intervalo[2]),
    N = stats::nobs(ajuste),
    n_clusters = data.table::uniqueN(datos[[cluster]]),
    n_cantones = data.table::uniqueN(datos$dpa_cant),
    baseline_estimate = base_modelo$estimate,
    baseline_std.error = base_modelo$std.error,
    baseline_p.value = base_modelo$p.value,
    dif_estimate = as.numeric(fila[["Estimate"]]) - base_modelo$estimate,
    dif_std.error = as.numeric(fila[["Std. Error"]]) - base_modelo$std.error
  )
}

modelos_fe_cantonal <- data.table::rbindlist(lapply(
  c("anom_tmax_lectivo", "dias_p90_10_lectivo"),
  function(exposicion) {
    data.table::rbindlist(lapply(c("M4", "M5"), function(especificacion) {
      data.table::rbindlist(lapply(c("cell_id", "dpa_cant"), function(cluster) {
        ajustar_fe_cantonal(exposicion, especificacion, cluster)
      }))
    }))
  }
))
data.table::fwrite(
  modelos_fe_cantonal,
  file.path(tablas_dir, "modelos_fe_cantonal.csv")
)

cat("N =", nrow(datos), "| unidades provinciales =", uniqueN(datos$dpa_prov),
    "| cantones =", uniqueN(datos$dpa_cant), "\n")
cat("\nPruebas territoriales:\n")
print(pruebas_territoriales[, .(
  bloque, prueba, estadistico = signif(estadistico, 4),
  df1 = signif(df1, 4), df2 = signif(df2, 4),
  p.value
)])
cat("\nBreusch-Pagan M4:\n")
print(pruebas_bp[, .(
  modelo, n, bp_statistic = signif(bp_statistic, 4),
  bp_df, bp_p_value = bp_p_label,
  bp_log10_p_value = signif(bp_log10_p_value, 4)
)])
cat("\nModelos con FE cantonal:\n")
print(modelos_fe_cantonal[, .(
  exposicion, especificacion, cluster,
  estimate = signif(estimate, 4),
  std.error = signif(std.error, 4),
  p.value = signif(p.value, 4),
  N, n_clusters
)])
cat("\nTablas guardadas en resultados/tablas/.\n")
