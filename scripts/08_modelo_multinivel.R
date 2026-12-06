suppressPackageStartupMessages({
  library(data.table)
})

if (!requireNamespace("lme4", quietly = TRUE)) {
  stop(
    "Falta el paquete requerido 'lme4'. Instálelo en el entorno del proyecto " ,
    "y vuelva a ejecutar este script. No se instalarán paquetes automáticamente.",
    call. = FALSE
  )
}

usa_lmerTest <- requireNamespace("lmerTest", quietly = TRUE)

root <- normalizePath(".", winslash = "/", mustWork = TRUE)
bases_dir <- file.path(root, "bases")
tablas_dir <- file.path(root, "resultados", "tablas")
if (!dir.exists(tablas_dir)) {
  stop("No existe resultados/tablas/.", call. = FALSE)
}

datos <- data.table::as.data.table(readRDS(file.path(
  bases_dir, "base_maestra_bachillerato.rds"
)))
if (nrow(datos) != 37028L) {
  stop("La base no contiene exactamente N = 37.028.", call. = FALSE)
}

zscore_por_ciclo <- function(x) {
  media <- mean(x, na.rm = TRUE)
  desviacion <- stats::sd(x, na.rm = TRUE)
  if (!is.finite(desviacion) || desviacion <= 0) {
    stop("No se pudo estandarizar inev dentro de ciclo.", call. = FALSE)
  }
  (x - media) / desviacion
}

datos[, z_inev_ciclo := zscore_por_ciclo(inev), by = "ciclo"]
if (!"dias_p90_10_lectivo" %in% names(datos) &&
    "dias_gt_p90_lectivo" %in% names(datos)) {
  datos[, dias_p90_10_lectivo := dias_gt_p90_lectivo / 10]
}
if (!"ciclo_regimen" %in% names(datos)) {
  datos[, ciclo_regimen := interaction(
    ciclo, regimen, sep = "_", drop = TRUE
  )]
}
datos[, `:=`(
  dpa_prov = factor(as.character(dpa_prov)),
  dpa_cant = factor(as.character(dpa_cant)),
  ciclo_regimen = factor(ciclo_regimen),
  tp_sexo = factor(tp_sexo),
  tp_area = factor(tp_area),
  sostenimiento = factor(sostenimiento)
)]

variables_requeridas <- c(
  "z_inev_ciclo", "anom_tmax_lectivo", "dias_p90_10_lectivo",
  "tp_sexo", "edad", "tp_area", "sostenimiento",
  "prec_media_lectivo", "rh_media_lectivo", "ciclo_regimen",
  "dpa_prov", "dpa_cant"
)
faltantes <- setdiff(variables_requeridas, names(datos))
if (length(faltantes) > 0L) {
  stop("Faltan variables: ", paste(faltantes, collapse = ", "), call. = FALSE)
}
if (anyNA(datos[, ..variables_requeridas]) ||
    any(!is.finite(datos$z_inev_ciclo)) ||
    any(!is.finite(datos$edad)) ||
    any(!is.finite(datos$prec_media_lectivo)) ||
    any(!is.finite(datos$rh_media_lectivo)) ||
    any(!is.finite(datos$anom_tmax_lectivo)) ||
    any(!is.finite(datos$dias_p90_10_lectivo))) {
  stop(
    "La muestra congelada contiene faltantes/no finitos en variables del modelo.",
    call. = FALSE
  )
}
if (data.table::uniqueN(datos$dpa_prov) != 25L ||
    data.table::uniqueN(datos$dpa_cant) != 160L) {
  stop("Se esperaban 24 provincias m?s el codigo 90 y 160 cantones.", call. = FALSE)
}

datos[, cant_prov := interaction(dpa_prov, dpa_cant, drop = TRUE)]
if (data.table::uniqueN(datos$cant_prov) != 160L) {
  stop("La llave jerárquica provincia-cantón no es única.", call. = FALSE)
}

exposiciones <- c("anom_tmax_lectivo", "dias_p90_10_lectivo")
for (exposicion in exposiciones) {
  media_canton <- datos[, .(
    media = mean(get(exposicion))
  ), by = "cant_prov"]
  setnames(media_canton, "media", paste0(exposicion, "_between"))
  datos[media_canton, on = "cant_prov", (paste0(exposicion, "_between")) :=
    get(paste0("i.", exposicion, "_between"))]
  datos[, (paste0(exposicion, "_within")) :=
    get(exposicion) - get(paste0(exposicion, "_between"))]
}

controles_m4 <- paste(
  "tp_sexo + edad + I(edad^2) + tp_area + sostenimiento +",
  "prec_media_lectivo + I(prec_media_lectivo^2) + rh_media_lectivo +",
  "ciclo_regimen"
)
formula_m0 <- stats::as.formula(
  "z_inev_ciclo ~ 1 + (1 | dpa_prov) + (1 | dpa_prov:dpa_cant)"
)

capturar_ajuste <- function(formula, data, nombre) {
  avisos <- character()
  ajustar <- if (usa_lmerTest) lmerTest::lmer else lme4::lmer
  ajuste <- withCallingHandlers(
    ajustar(
      formula,
      data = data,
      REML = FALSE,
      control = lme4::lmerControl(
        optimizer = "bobyqa",
        optCtrl = list(maxfun = 200000)
      )
    ),
    warning = function(w) {
      avisos <<- c(avisos, conditionMessage(w))
      invokeRestart("muffleWarning")
    }
  )
  mensajes <- ajuste@optinfo$conv$lme4$messages
  if (length(mensajes)) {
    avisos <- c(avisos, as.character(mensajes))
  }
  opt_code <- ajuste@optinfo$conv$opt
  if (length(opt_code) && any(opt_code != 0)) {
    avisos <- c(avisos, paste("Código de convergencia del optimizador:",
                              paste(opt_code, collapse = ",")))
  }
  list(
    model = ajuste,
    singular = lme4::isSingular(ajuste, tol = 1e-4),
    warnings = unique(avisos),
    model_name = nombre
  )
}

cat("Muestra congelada: N =", nrow(datos), "\n")
cat("Niveles: estudiante (residuo), cantón anidado en provincia (160),",
    "unidades provinciales (24 provincias + codigo 90).\n")
cat("ML1/ML2 son analisis exploratorios y no sustituyen M4/M5 agrupados por cell_id con Wild Cluster Bootstrap.
P-valores de coeficientes:", if (usa_lmerTest) {
  "lmerTest (Satterthwaite)"
} else {
  "aproximación normal bilateral a partir de t de Wald"
}, "\n")

ajuste_m0 <- capturar_ajuste(formula_m0, datos, "M0")
vc_m0 <- as.data.frame(lme4::VarCorr(ajuste_m0$model))
var_prov <- vc_m0$vcov[vc_m0$grp == "dpa_prov"][1]
var_canton <- vc_m0$vcov[vc_m0$grp == "dpa_prov:dpa_cant"][1]
var_residuo <- stats::sigma(ajuste_m0$model)^2
var_total <- var_prov + var_canton + var_residuo
tabla_icc <- data.table::data.table(
  modelo = "M0",
  N = nrow(datos),
  n_unidades_provinciales = data.table::uniqueN(datos$dpa_prov),
  n_cantones = data.table::uniqueN(datos$cant_prov),
  var_unidad_provincial = var_prov,
  var_canton = var_canton,
  var_residuo_estudiante = var_residuo,
  var_total = var_total,
  ICC_unidad_provincial = var_prov / var_total,
  ICC_cantonal = var_canton / var_total,
  ICC_territorial_acumulado = (var_prov + var_canton) / var_total,
  is_singular = ajuste_m0$singular,
  avisos = paste(ajuste_m0$warnings, collapse = " | ")
)

coeficientes_salida <- list()
pendientes_salida <- list()
lrt_salida <- list()
estado_modelos <- list(M0 = ajuste_m0)

extraer_fijos <- function(ajuste, nombre_modelo, exposicion, terminos,
                          avisos = character()) {
  tabla <- summary(ajuste)$coefficients
  columna_p <- grep("Pr\\(", colnames(tabla), value = TRUE)
  columna_df <- grep("df", colnames(tabla), ignore.case = TRUE,
                     value = TRUE)
  columna_t <- grep("t value|t-value", colnames(tabla), value = TRUE)[1]
  indices <- match(terminos, rownames(tabla))
  if (anyNA(indices)) {
    stop("No se estimaron términos requeridos en ", nombre_modelo,
         " para ", exposicion, call. = FALSE)
  }
  p_valores <- if (length(columna_p)) {
    tabla[indices, columna_p[1]]
  } else {
    2 * stats::pnorm(-abs(tabla[indices, columna_t]))
  }
  data.table::data.table(
    modelo = nombre_modelo,
    exposicion = exposicion,
    termino = terminos,
    estimate = tabla[indices, "Estimate"],
    std_error = tabla[indices, "Std. Error"],
    estadistico_t = tabla[indices, columna_t],
    grados_libertad = if (length(columna_df)) {
      tabla[indices, columna_df[1]]
    } else {
      NA_real_
    },
    p_value = p_valores,
    is_singular = lme4::isSingular(ajuste, tol = 1e-4),
    avisos = paste(avisos, collapse = " | "),
    metodo_p = if (length(columna_p)) {
      "lmerTest-Satterthwaite"
    } else {
      "aproximación normal bilateral del estadístico t de Wald"
    },
    N = stats::nobs(ajuste)
  )
}

for (exposicion in exposiciones) {
  within <- paste0(exposicion, "_within")
  between <- paste0(exposicion, "_between")
  formula_ml1 <- stats::as.formula(paste(
    "z_inev_ciclo ~", within, "+", between, "+", controles_m4,
    "+ (1 | dpa_prov) + (1 | dpa_prov:dpa_cant)"
  ))
  formula_ml2 <- stats::as.formula(paste(
    "z_inev_ciclo ~", within, "+", between, "+", controles_m4,
    "+ (1 +", within, "| dpa_prov) + (1 | dpa_prov:dpa_cant)"
  ))

  nombre_ml1 <- paste0("ML1_", exposicion)
  formula_ml1_cell <- stats::as.formula(paste(
    "z_inev_ciclo ~", within, "+", between, "+", controles_m4,
    "+ (1 | cell_id) + (1 | dpa_prov/dpa_cant)"
  ))
  nombre_ml1_cell <- paste0("ML1_cell_id_", exposicion)
  ajuste_ml1_cell <- capturar_ajuste(formula_ml1_cell, datos, nombre_ml1_cell)
  nombre_ml2 <- paste0("ML2_", exposicion)
  ajuste_ml1 <- capturar_ajuste(formula_ml1, datos, nombre_ml1)
  ajuste_ml2 <- capturar_ajuste(formula_ml2, datos, nombre_ml2)
  estado_modelos[[nombre_ml1]] <- ajuste_ml1
  estado_modelos[[nombre_ml1_cell]] <- ajuste_ml1_cell
  estado_modelos[[nombre_ml2]] <- ajuste_ml2

  coeficientes_salida[[exposicion]] <- data.table::rbindlist(list(
    extraer_fijos(ajuste_ml1_cell$model, nombre_ml1_cell, exposicion,
                  c(within, between), ajuste_ml1_cell$warnings),
    extraer_fijos(
      ajuste_ml1$model, nombre_ml1, exposicion, c(within, between),
      ajuste_ml1$warnings
    ),
    extraer_fijos(
      ajuste_ml2$model, nombre_ml2, exposicion, c(within, between),
      ajuste_ml2$warnings
    )
  ))

  tabla_ml2 <- summary(ajuste_ml2$model)$coefficients
  beta_within_ml2 <- tabla_ml2[within, "Estimate"]
  varcomp_ml2 <- as.data.frame(lme4::VarCorr(ajuste_ml2$model))
  pendiente_sd <- sqrt(varcomp_ml2$vcov[
    varcomp_ml2$grp == "dpa_prov" & varcomp_ml2$var1 == within &
      is.na(varcomp_ml2$var2)
  ][1])
  desviaciones <- as.data.frame(lme4::ranef(ajuste_ml2$model)$dpa_prov)
  desviaciones$dpa_prov <- rownames(desviaciones)
  if (!within %in% names(desviaciones)) {
    stop("No se encontraron desviaciones de pendiente provincial para ",
         exposicion, call. = FALSE)
  }
  pendientes_salida[[exposicion]] <- data.table::data.table(
    exposicion = exposicion,
    dpa_prov = desviaciones$dpa_prov,
    desviacion_pendiente = desviaciones[[within]],
    pendiente_condicional = beta_within_ml2 + desviaciones[[within]],
    sd_pendiente_aleatoria = pendiente_sd,
    modelo = nombre_ml2,
    is_singular = ajuste_ml2$singular
  )

  prueba_lrt <- stats::anova(ajuste_ml1$model, ajuste_ml2$model, refit = FALSE)
  lrt_col <- grep("Chisq", colnames(prueba_lrt), value = TRUE)[1]
  p_col <- grep("Pr\\(>Chisq\\)", colnames(prueba_lrt), value = TRUE)[1]
  lrt_salida[[exposicion]] <- data.table::data.table(
    comparacion = paste("ML1 vs ML2", exposicion),
    modelo_restringido = nombre_ml1,
    modelo_ampliado = nombre_ml2,
    metodo = "LRT de máxima verosimilitud (REML = FALSE)",
    logLik_ML1 = as.numeric(stats::logLik(ajuste_ml1$model)),
    logLik_ML2 = as.numeric(stats::logLik(ajuste_ml2$model)),
    chisq = prueba_lrt[2, lrt_col],
    df = attr(stats::logLik(ajuste_ml2$model), "df") -
      attr(stats::logLik(ajuste_ml1$model), "df"),
    p_value = prueba_lrt[2, p_col],
    ML1_singular = ajuste_ml1$singular,
    ML2_singular = ajuste_ml2$singular,
    ML1_avisos = paste(ajuste_ml1$warnings, collapse = " | "),
    ML2_avisos = paste(ajuste_ml2$warnings, collapse = " | "),
    N_ML1 = stats::nobs(ajuste_ml1$model),
    N_ML2 = stats::nobs(ajuste_ml2$model)
  )
}

tabla_coeficientes <- data.table::rbindlist(coeficientes_salida)
tabla_pendientes <- data.table::rbindlist(pendientes_salida)
tabla_lrt <- data.table::rbindlist(lrt_salida)
data.table::fwrite(tabla_icc, file.path(tablas_dir, "modelo_multinivel_icc.csv"))
data.table::fwrite(
  tabla_coeficientes,
  file.path(tablas_dir, "modelo_multinivel_coeficientes.csv")
)
data.table::fwrite(
  tabla_pendientes,
  file.path(tablas_dir, "modelo_multinivel_pendientes_unidades_provinciales.csv")
)
data.table::fwrite(tabla_lrt, file.path(tablas_dir, "modelo_multinivel_lrt.csv"))

cat("\nICC de M0:\n")
print(tabla_icc)
cat("\nCoeficientes fijos Mundlak de ML1 y ML2:\n")
print(tabla_coeficientes)
cat("\nDesviaciones de pendiente por unidad provincial en ML2:\n")
print(tabla_pendientes)
cat("\nLRT ML1 vs. ML2:\n")
print(tabla_lrt)
cat("\nSingularidad y advertencias por ajuste:\n")
for (nombre in names(estado_modelos)) {
  estado <- estado_modelos[[nombre]]
  cat(nombre, "| isSingular =", estado$singular, "| avisos =",
      if (length(estado$warnings)) paste(estado$warnings, collapse = " ; ") else "ninguno",
      "\n")
}
cat("\nSalidas guardadas en resultados/tablas/.\n")
