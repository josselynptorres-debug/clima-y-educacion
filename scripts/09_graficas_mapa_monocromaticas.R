#!/usr/bin/env Rscript

if (!requireNamespace("data.table", quietly = TRUE)) {
  stop("Falta el paquete data.table.", call. = FALSE)
}

raiz <- normalizePath(getwd(), winslash = "/", mustWork = TRUE)
if (!file.exists(file.path(raiz, "_quarto.yml"))) {
  stop("Ejecute este script desde la raíz del proyecto.", call. = FALSE)
}

dir_figuras <- file.path(raiz, "resultados", "figuras")
dir.create(dir_figuras, recursive = TRUE, showWarnings = FALSE)

clima <- data.table::as.data.table(readRDS(
  file.path(raiz, "bases", "clima_ventanas_nodos.rds")
))
clima <- clima[
  is.finite(dias_gt_p90_lectivo),
  .(dias_p90 = mean(dias_gt_p90_lectivo, na.rm = TRUE)),
  by = cell_id
]
coordenadas <- data.table::tstrsplit(clima$cell_id, "_", fixed = TRUE)
clima[, `:=`(
  lat = as.numeric(coordenadas[[1L]]),
  lon = as.numeric(coordenadas[[2L]])
)]
clima <- clima[is.finite(lat) & is.finite(lon) & is.finite(dias_p90)]
if (!nrow(clima)) {
  stop("No hay celdas con exposición climática válida.", call. = FALSE)
}

gris <- grDevices::gray.colors(101, start = 0.96, end = 0.12)
limites_ecuador <- list(x = c(-92, -74), y = c(-6, 2.5))
# R on Windows may use the C locale, which cannot encode accented plot labels.
Sys.setlocale("LC_CTYPE", "Spanish_Spain.1252")
texto_grafico <- function(x) {
  iconv(x, from = "UTF-8", to = "CP1252", sub = "?")
}

grDevices::png(
  file.path(dir_figuras, "mapa_exposicion_calor.png"),
  width = 1500, height = 1250, res = 180
)
graphics::par(mar = c(7, 5, 4, 1))
graphics::plot(
  NA, NA, type = "n", xlim = limites_ecuador$x,
  ylim = limites_ecuador$y, asp = 1,
  xlab = "", ylab = "",
  main = texto_grafico("Días lectivos sobre el percentil 90 local")
)
escala <- (clima$dias_p90 - min(clima$dias_p90)) /
  max(diff(range(clima$dias_p90)), .Machine$double.eps)
colores <- gris[1L + round(escala * 100)]
graphics::rect(
  clima$lon - 0.3125, clima$lat - 0.25,
  clima$lon + 0.3125, clima$lat + 0.25,
  col = colores, border = "white", lwd = 0.5
)
graphics::mtext(texto_grafico("Longitud"), side = 1, line = 2.2)
graphics::mtext(texto_grafico("Latitud"), side = 2, line = 2.2)
graphics::legend(
  "bottomleft",
  legend = texto_grafico(c("Menor exposición", "Mayor exposición")),
  fill = gris[c(8, 95)], bg = "white", cex = 0.85, bty = "n"
)
graphics::mtext(
  "Cada cuadro representa una celda NASA POWER; promedio de ventanas lectivas disponibles.",
  side = 1, line = 5, cex = 0.78
)
grDevices::dev.off()

catalogo <- data.table::fread(file.path(
  raiz, "bases", "catalogo_escuelas_geo.csv"
))
medias <- data.table::fread(file.path(
  raiz, "resultados", "tablas", "estadisticos_cantonales.csv"
))
medias <- medias[
  nivel == "Cantonal" & variable == "z_inev_ciclo",
  .(id_cant = sprintf("%04d", as.integer(unidad_provincial)),
    puntaje_medio = mean)
]
escuelas_canton <- catalogo[
  !is.na(id_cant) & is.finite(lon) & is.finite(lat),
  .(lon = median(lon), lat = median(lat)),
  by = .(id_cant = sprintf("%04d", as.integer(id_cant)))
]
mapa_puntajes <- merge(escuelas_canton, medias, by = "id_cant")
mapa_puntajes <- mapa_puntajes[is.finite(puntaje_medio)]
if (!nrow(mapa_puntajes)) {
  stop("No se pudieron vincular los puntajes a coordenadas cantonales.")
}

grDevices::png(
  file.path(dir_figuras, "mapa_puntaje_cantonal.png"),
  width = 1500, height = 1250, res = 180
)
graphics::par(mar = c(7, 5, 4, 1))
graphics::plot(
  NA, NA, type = "n", xlim = limites_ecuador$x,
  ylim = limites_ecuador$y, asp = 1,
  xlab = "", ylab = "",
  main = texto_grafico("Puntaje global estandarizado por cantón")
)
escala_puntajes <- (mapa_puntajes$puntaje_medio -
  min(mapa_puntajes$puntaje_medio)) /
  max(diff(range(mapa_puntajes$puntaje_medio)), .Machine$double.eps)
colores_puntajes <- gris[1L + round(escala_puntajes * 100)]
graphics::points(
  mapa_puntajes$lon, mapa_puntajes$lat,
  pch = 21, bg = colores_puntajes, col = "grey25", cex = 1.25
)
graphics::mtext(texto_grafico("Longitud"), side = 1, line = 2.2)
graphics::mtext(texto_grafico("Latitud"), side = 2, line = 2.2)
graphics::legend(
  "bottomleft", legend = texto_grafico(c("Media menor", "Media mayor")),
  pt.bg = gris[c(8, 95)], pch = 21, col = "grey25",
  bg = "white", cex = 0.85, bty = "n"
)
graphics::mtext(
  texto_grafico("Puntos ubicados en la mediana de coordenadas escolares del cantón; no son límites cantonales."),
  side = 1, line = 5, cex = 0.78
)
grDevices::dev.off()

cat("Mapas monocromáticos guardados en resultados/figuras/.\n")
