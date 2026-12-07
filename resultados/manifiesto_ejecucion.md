# Manifiesto de ejecución

## Checkout y entorno

- Commit padre (HEAD al iniciar): `7770beae9a62e9b4344530e9a1c29be0135a23e0`.
- Estado del árbol al iniciar la corrida: modificado; ya contenía cambios locales en `bases/03_preparacion_base_maestra.R`, `bases/reporte_base_maestra.txt`, cuatro capítulos QMD (`datos`, `discusion_conclusiones`, `metodologia_y_datos`, `resultados`), `references.bib`, `references_auditoria.md`, `resultados/reporte_resultados_econometricos.txt` y `resultados/tablas/diagnostico_muestra_modelos_principales.csv`. No se hizo commit.
- R: `R version 4.6.2 (2026-10-29 ucrt)`; plataforma Windows 11 x64.
- `renv::status()`: **No issues found -- the project is in a consistent state.** Consultado con R 4.6.2 el 2026-12-06. R emitió una advertencia al intentar crear un lock en caché de usuario sin permisos; el estado final de renv fue consistente.
- `citation("fixest")`: fixest 0.14.2; metadatos según salida local de citation().

## Cronología de ejecución (UTC−05:00)

| Orden | Paso | Inicio | Fin | Código |
|---:|---|---|---|---:|
| 1 | `bases/03_preparacion_base_maestra.R` | 2026-12-06 20:18:21.298 | 2026-12-06 20:21:32.399 | 0 |
| 2 | `scripts/04_modelos_econometricos.R` | 2026-12-06 20:30:35.490 | 2026-12-06 20:45:58.095 | 0 |
| 3 | `scripts/05_resultados_manuscrito.R` | 2026-12-06 20:45:58.182 | 2026-12-06 20:46:20.216 | 0 |
| 4 | `scripts/06_sensibilidad_geografica.R` | 2026-12-06 20:46:20.218 | 2026-12-06 20:46:50.236 | 0 |
| 5 | `scripts/07_diagnosticos_territoriales.R` | 2026-12-06 20:46:50.238 | 2026-12-06 20:47:16.026 | 0 |
| 6 | `scripts/08_modelo_multinivel.R` | 2026-12-06 20:47:16.030 | 2026-12-06 20:48:28.749 | 0 |
| 7 | `tests/test_ventanas_temporales.R` | 2026-12-06 20:48:28.758 | 2026-12-06 20:48:43.632 | 0 |
| 8a | `quarto render` (primer intento; caché de usuario inaccesible) | 2026-12-06 20:50:21.181 | 2026-12-06 20:50:32.830 | 1 |
| 8b | `quarto render` (reintento con `LOCALAPPDATA` temporal escribible) | 2026-12-06 20:51:49.122 | 2026-12-06 20:53:28.577 | 0 |
| 8c | `quarto render` final, después de generar el manifiesto | 2026-12-06 20:56:48.743 | 2026-12-06 20:57:47.358 | 0 |

El primer intento de 04 en una sesión anterior fue interrumpido antes de guardar su código; no forma parte de la corrida válida. El paso 04 de la tabla es la repetición completa y exitosa, tras el 03 exitoso. Quarto avisó que no podía abrir `AppData/Local/quarto/sass/.../sass.kv`; el reintento terminó correctamente usando caché temporal. Los avisos de locale de R no impidieron ejecución ni render.

03 generó N = 37.028, cobertura `cell_id` = 100% y cero faltantes en variables climáticas principales. La prueba temporal reportó `Pruebas de ventanas temporales: OK`. El chequeo de `.rds` no rastreados con `git ls-files --others --exclude-standard "*.rds"` no devolvió archivos; los RDS de salida existentes permanecen rastreados en el checkout.

## Páginas HTML renderizadas

- `_book/index.html`
- `_book/references.html`
- `_book/capitulos/datos.html`
- `_book/capitulos/discusion_conclusiones.html`
- `_book/capitulos/introduccion.html`
- `_book/capitulos/metodologia_y_datos.html`
- `_book/capitulos/resultados.html`
- `_book/capitulos/revision_literatura.html`

Total comprobado: **8 páginas HTML** en `_book/`.

## Cotejo de cifras del manuscrito

- `capitulos/datos.qmd` toma los conteos y tablas descriptivas de `resultados/resumen_manuscrito.rds`, regenerado por 05 tras 03/04; el render procesó correctamente los chunks de muestra, cobertura y descriptivos. N total: **37.028**, según la base reconstruida y el objeto del manuscrito.
- `capitulos/resultados.qmd` carga directamente las tablas regeneradas. El ICC, coeficientes ML1/ML2, valores p y chequeo `ML1_cell_id` concuerdan con `resultados/tablas/modelo_multinivel_*.csv`; el render procesó correctamente sus chunks. Porcentajes ICC: 1,73% provincial, 19,20% cantonal y 20,92% territorial acumulado.
- `git check-ignore` confirmó que `bases/base_maestra_bachillerato.rds` está ignorado; no se generaron RDS no rastreados. Los RDS de caché/artefactos ya rastreados no son nuevos.

## SHA-256 de scripts y productos de la corrida

Hashes calculados tras las ejecuciones y el render. Cubren los seis scripts (03–08), la prueba, todas las tablas en `resultados/tablas/`, los RDS/reportes principales en `resultados/` y las figuras generadas.

| Archivo | SHA-256 |
|---|---|
| `bases/03_preparacion_base_maestra.R` | `44625a2dd5ac4b12f118f5a94b0a3f15aaf5deb504b2c56a21851d2493904fc5` |
| `scripts/04_modelos_econometricos.R` | `f3332c06cf334e055ce62b4c776eacb72bd7e95e41f4c13c59adc454aba06563` |
| `scripts/05_resultados_manuscrito.R` | `90e215b9541d32829a674236bab2d259fde4a9ebb6cfd230508707f7677404a6` |
| `scripts/06_sensibilidad_geografica.R` | `73dc242c0d5ec37bdd03dc2a0e2ac1d445239f8a7d668551a9b7c5dd8708b6e2` |
| `scripts/07_diagnosticos_territoriales.R` | `5c27d5f0e17e87bd83db468c27f4f0bc2709ed8979a98dc44fd64e63c086f7b1` |
| `scripts/08_modelo_multinivel.R` | `fda14955fa1419b9330f27e623d89bff1857ad71e75da16f1d254c612f09f4d3` |
| `tests/test_ventanas_temporales.R` | `e437214002d7171104f99d339a7ac59f47f6214af5aad076b175b7cd0c5278fa` |
| `resultados/tablas/auditoria_diseno_muestral.csv` | `39c52249529e62c3ff1bd55d06d2477651046122ce1f56869465b4366b31c417` |
| `resultados/tablas/breusch_pagan_m4.csv` | `22f548cb0bf28314279f45f193c891325983eba58d0e9d1593dd2ef0fecf3959` |
| `resultados/tablas/cobertura_manuscrito.csv` | `8fc2e12e1cefdc67e10302cd069b51f63478cc40d9d4a1bb5d58615b50a865c5` |
| `resultados/tablas/cobertura_subdominios.csv` | `5b6bc68329a24621be126fad1b01467cda322332210cd49cca68e0ff1e201ddf` |
| `resultados/tablas/correlaciones_bivariadas.csv` | `4e4055f30a93ecb96fe4bc6cac05727bb5f217c12824c7e7041f2acea341a827` |
| `resultados/tablas/diagnostico_colinealidad.csv` | `035ef6c1afa260308d0ebc9755bcdfb8ec205a02c315166cd0e3e137f75d6dc9` |
| `resultados/tablas/diagnostico_muestra_modelos_principales.csv` | `0abc785a16c2f925cde5d0cae3aa9796ce4bde37a5db18d8efd919f101f4455f` |
| `resultados/tablas/diagnostico_subdominios.csv` | `71b9bce6a547c770e8677274a539f0c5b6e3f8b27b5b43dc8ad6df3da2840016` |
| `resultados/tablas/diagnostico_variacion_celdas.csv` | `07a81d9ea2dc3f79e19d4b5a775d957c4cc8d06bd6e8bb5a7048a9a2969f4094` |
| `resultados/tablas/diagnostico_variacion_grupos.csv` | `68d90da4dc9eef7b879a6246fc53c15ad320061dae66f62bbc98dae66614c644` |
| `resultados/tablas/diagnostico_variacion_residual.csv` | `a0ba7e683704223f7e2f7368a1c9466fc2abfcb400b6764592ddfb1393ad41c9` |
| `resultados/tablas/disponibilidad_puntajes.csv` | `2540124a0e12f5bbda131321ea4b58bccf8bb2aa6812fc22ac5cd74396e74e75` |
| `resultados/tablas/estadisticos_cantonales.csv` | `3d8aaa27394e5a23c3a5ed09c380ba6667dfe539622d287b5985065e504dbdc6` |
| `resultados/tablas/estadisticos_unidades_provinciales.csv` | `ab1d42bb4e3c3c79835343ad7e489c560655efe6c471a3d9edba5a5cc1f84e5c` |
| `resultados/tablas/inferencia_wildcluster_provincia.csv` | `d6d7fa2a30573e8dffbe89e5cf96d67e5dc2f2849a94b40ce6c9d44150f1dc85` |
| `resultados/tablas/matriz_correlaciones_pearson.csv` | `3aa796752fd6961605d96131107c043cda3316f436aecfe57ef7071e15981fb9` |
| `resultados/tablas/matriz_correlaciones_spearman.csv` | `a5c553722307b6c44ad72b3274d61196dfd12459cb04437fab009ad3f52863c9` |
| `resultados/tablas/modelo_multinivel_coeficientes.csv` | `b7d9b6e78461cc153b03e48bc8edc3cb9754ff19509d6212662ac7947c07721e` |
| `resultados/tablas/modelo_multinivel_icc.csv` | `cb2f4fd0afda236a44635fe3c0b656da41a32d90ab91ce9b1c7b8f98b22f4f63` |
| `resultados/tablas/modelo_multinivel_lrt.csv` | `4d951c5bf05a108f88dd9476ea0573f1805229b006889a6bc6647dfe20a4e310` |
| `resultados/tablas/modelo_multinivel_pendientes_unidades_provinciales.csv` | `1f920e6bb460e370abfa4b9c9f69683c0f65bb304d135d809cc631f7206ee134` |
| `resultados/tablas/modelos_fe_cantonal.csv` | `2a87382fd2959039fceb488a8ca80689de8f75872ce19fc73ffe18b149f04014` |
| `resultados/tablas/modelos_principales_manuscrito.csv` | `b75c2516275898cf76a200b5730eb5ed90e461f4ff8beee1e32eac9db1799006` |
| `resultados/tablas/modelos_secundarios_subdominios.csv` | `55fd9a483223e2e6d1120cf9c6202d6b43e89b2bb473bdf781440aae4c54dce9` |
| `resultados/tablas/modelos_sensibilidad_2015_2020.csv` | `3e1d7ce706166a5a9ac68c5c4d554728dc600879c2806f9bb8e2b76b308ea68f` |
| `resultados/tablas/modelos_sensibilidad_sin_zona_no_delimitada.csv` | `ad2f85a0312fb68d251af70145e92bf9ca83ec626db3c9e2e7157404bad4b2ac` |
| `resultados/tablas/modelos_sensibilidad_umbrales.csv` | `9b32c55f901c7c9e795a776ef3440ab64fe7b66c6b4c9000d00686ac15920319` |
| `resultados/tablas/pruebas_diferencias_medias.csv` | `c4502789e015d0c6316da5fc24e9fdb263093017411ec8f9dd3f9c5e40a51b16` |
| `resultados/tablas/pruebas_territoriales.csv` | `20768e4d8528e839d7997732383da8ad206f3f0c5e3caa9c3601e3db47d2b9f6` |
| `resultados/tablas/resumen_cantonales.csv` | `163077adfa44af29ba11dff2b080c16bed68ec347702e878233d0f73807343dc` |
| `resultados/tablas/resumen_ciclo_regimen.csv` | `96d78aeb5a8cadd49727a882ee66ff1dda4725bf3c330187cd142df6ab250bac` |
| `resultados/tablas/sensibilidad_geografica_issue2.csv` | `880c8610819f0f96e17c24991f8c105fb43ac8b798d189d359c98582e81858d7` |
| `resultados/tablas/sensibilidad_geografica_issue2_diagnostico.csv` | `9c769042dd12a5be8e8d3c92e6c486d3534e537ba91c670df6d97febe23ab1b7` |
| `resultados/tablas/tabla1_principal.csv` | `0a9926445defe4f79ef7d371ee3379968f44d933953db1279088a2e92f75a76e` |
| `resultados/tablas/tabla2_regimen_materias.csv` | `1aa0aba64cfa69f30d4f6d39789f7d44183244587e0192289aee0140532caf14` |
| `resultados/tablas/tabla3_bins_ventanas_placebo.csv` | `be9f52a0b45174277c1924b65b32c99187d1958bad4edc576cefa0c9ba73f74e` |
| `resultados/tablas/tabla4_heterogeneidad.csv` | `726efa628adb8fac6bcc9770699931e4fc60c0bf00c753c827bc2dafd887b7fe` |
| `resultados/tablas/tabla5_robustez.csv` | `6f968cbf3f6fe6441092c9c006ede2f72a10c2269eae57d946a385c22a8ec0e7` |
| `resultados/modelos_econometricos.rds` | `49db1d2d5f5e343dd7963abc31dd87f4f0534c58cad07c70ade65d5ed1a28cf6` |
| `resultados/resumen_manuscrito.rds` | `8b393d7bfd774b2825d0b4c1ab025d9dd6e77ecba801f5fb7eb2c4cf70f7b658` |
| `resultados/sensibilidad_geografica_issue2.rds` | `7813160c52a322084f1dba2a978721ecd3ac5505fcb6782c7acb6009cec27989` |
| `resultados/reporte_resultados_econometricos.txt` | `49ce0468191878129be49db957733a149a4d321e50a0ef5489a126b814fb986e` |
| `resultados/reporte_resultados_manuscrito.txt` | `931f5065dede1588010a72faed4e2b5846ca565f9d9052eababc7413210027d6` |
| `resultados/figuras/figura_modelos_principales.png` | `70e8fdbc99e1f1a25af409011d8e542e5be21850e63467a7ee9ccec04c3dedce` |
| `resultados/figuras/figura_resumen_ciclo_regimen.png` | `8f81a3aec393456f96e6caba802076b294224ffdaf0093d0b4dcc195846f213e` |

Manifiesto actualizado: 2026-12-06 (UTC−05:00).
