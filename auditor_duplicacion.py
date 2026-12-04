# -*- coding: utf-8 -*-
"""
Auditor de solo lectura: reproduce la construccion de tabla_ventanas -> hist_ventana
y hist_ventana_pre2021 de bases/03_preparacion_base_maestra.R para CUANTIFICAR
cuantas veces se repite cada (celda, fecha, regimen, ventana) en la referencia.

NO modifica ningún archivo del repositorio. Solo lee CSVs existentes.
"""
import os
import pandas as pd

ROOT = r"c:\Users\ASUS\OneDrive\Escritorio\Scritp 1\clima-y-educacion"
CLIMA_CSV = os.path.join(ROOT, "bases", "clima_nasa_diario_nodos.csv")
BASE_CSV = os.path.join(ROOT, "bases", "base_maestra_bachillerato.csv")
FECHAS_CSV = os.path.join(ROOT, "data", "fechas_aplicacion_sest.csv")

VENTANAS = ["lectivo", "cierre_3m", "cierre_2m", "placebo_post6m", "previo_30d", "previo_90d"]

REGIMEN_ES = {"Costa-Galapagos": "1", "Sierra-Amazonia": "2"}


def inicio_lectivo(ciclo, regimen):
    if regimen == "Costa-Galapagos":
        anio_ini = int(ciclo[:4])
        return pd.Timestamp(f"{anio_ini}-05-01")
    else:
        return pd.Timestamp(f"{int(ciclo[:4])}-09-01")


def mmdd(ts):
    return int(ts.strftime("%m%d"))


def ventana_fechas(clave, fechas_app):
    cell_id, ciclo, es_regeva, regimen = clave
    app = fechas_app[
        (fechas_app["ciclo"] == ciclo) & (fechas_app["regimen"] == regimen)
    ]
    if len(app) != 1:
        raise ValueError(f"Se esperaba 1 fila de aplicacion para {clave}: {len(app)}")
    app = app.iloc[0]
    fecha_inicio_app = pd.Timestamp(app["fecha_inicio"])
    fecha_fin_app = pd.Timestamp(app["fecha_fin"])

    ini_lec = inicio_lectivo(ciclo, regimen)
    fin_lec = fecha_fin_app
    cierre_3 = max(ini_lec, fecha_fin_app - pd.Timedelta(days=89))
    cierre_2 = max(ini_lec, fecha_fin_app - pd.Timedelta(days=59))
    anio_fin = int(ciclo[6:10])

    if regimen == "Costa-Galapagos":
        plc = (pd.Timestamp(f"{anio_fin}-03-01"), pd.Timestamp(f"{anio_fin}-08-31"))
    else:
        plc = (pd.Timestamp(f"{anio_fin}-07-01"), pd.Timestamp(f"{anio_fin}-12-31"))

    fechas = {
        "lectivo": (ini_lec, fin_lec),
        "cierre_3m": (cierre_3, fin_lec),
        "cierre_2m": (cierre_2, fin_lec),
        "placebo_post6m": plc,
        "previo_30d": (
            fecha_inicio_app - pd.Timedelta(days=30),
            fecha_inicio_app - pd.Timedelta(days=1),
        ),
        "previo_90d": (
            fecha_inicio_app - pd.Timedelta(days=90),
            fecha_inicio_app - pd.Timedelta(days=1),
        ),
    }

    out = {}
    for v in VENTANAS:
        ini, fin = fechas[v]
        fin = min(fin, fecha_fin_app)
        if ini > fin:
            if v == "placebo_post6m":
                continue
            raise ValueError(f"Ventana invalida {v} para {clave}: {ini} a {fin}")
        out[v] = (ini, fin)
    return out


def mmdd_match(mmdd_val, ini_mmdd, fin_mmdd):
    if ini_mmdd <= fin_mmdd:
        return ini_mmdd <= mmdd_val <= fin_mmdd
    return mmdd_val >= ini_mmdd or mmdd_val <= fin_mmdd


def main():
    clima = pd.read_csv(CLIMA_CSV)
    print("Columnas clima:", clima.columns.tolist())
    print("Filas clima:", len(clima))

    if "fecha" in clima.columns:
        clima["fecha"] = pd.to_datetime(clima["fecha"])
    elif "YYYYMMDD" in clima.columns:
        clima["fecha"] = pd.to_datetime(clima["YYYYMMDD"], format="%Y%m%d")
    else:
        raise ValueError("No hay columna de fecha en clima")

    clima["YEAR"] = clima["fecha"].dt.year
    clima["MM"] = clima["fecha"].dt.month
    clima["DD"] = clima["fecha"].dt.day
    clima["mmdd"] = (clima["MM"] * 100 + clima["DD"]).astype(int)
    print("Rango fecha clima:", clima["fecha"].min(), "a", clima["fecha"].max())
    print("Años clima:", sorted(clima["YEAR"].unique()))
    print("Celdas clima:", clima["cell_id"].nunique())

    base = pd.read_csv(BASE_CSV, dtype=str)
    print("\nColumnas base:", base.columns.tolist())
    ciclo_reg = base[["cell_id", "ciclo", "es_regeva"]].drop_duplicates().copy()
    ciclo_reg["es_regeva"] = ciclo_reg["es_regeva"].astype(str)
    ciclo_reg["regimen"] = ciclo_reg["es_regeva"].map(
        {"1": "Costa-Galapagos", "2": "Sierra-Amazonia"}
    )
    print("\nFilas ciclo_regimen (celda,ciclo,es_regeva):", len(ciclo_reg))
    print("Por ciclo:\n", ciclo_reg.groupby("ciclo").size())
    print("Por es_regeva:\n", ciclo_reg["es_regeva"].value_counts())

    fechas_app = pd.read_csv(FECHAS_CSV, dtype=str)
    fechas_app["fecha_inicio"] = pd.to_datetime(fechas_app["fecha_inicio"])
    fechas_app["fecha_fin"] = pd.to_datetime(fechas_app["fecha_fin"])

    filas = []
    for _, r in ciclo_reg.iterrows():
        clave = (r["cell_id"], r["ciclo"], r["es_regeva"], r["regimen"])
        vf = ventana_fechas(clave, fechas_app)
        for v, (ini, fin) in vf.items():
            filas.append(
                {
                    "cell_id": clave[0],
                    "ciclo": clave[1],
                    "es_regeva": clave[2],
                    "regimen": clave[3],
                    "ventana": v,
                    "fecha_inicio": ini,
                    "fecha_fin": fin,
                    "mmdd_inicio": mmdd(ini),
                    "mmdd_fin": mmdd(fin),
                }
            )
    tabla_ventanas = pd.DataFrame(filas)
    print("\n=== TABLA VENTANAS ===")
    print("Filas:", len(tabla_ventanas))
    print("Ventanas:\n", tabla_ventanas["ventana"].value_counts())
    print("Ventanas:\n", tabla_ventanas["ventana"].value_counts())

    # ---- hist_ventana (clima completo 2015-2025) ----
    clima_full = clima.copy()
    merge = tabla_ventanas.merge(
        clima_full[["cell_id", "fecha", "YEAR", "mmdd", "T2M_MAX"]],
        on="cell_id",
        how="inner",
    )
    merge["incluido"] = merge.apply(
        lambda row: mmdd_match(row["mmdd"], row["mmdd_inicio"], row["mmdd_fin"]), axis=1
    )
    sel = merge[merge["incluido"]].copy()
    mult = (
        sel.groupby(["cell_id", "fecha", "ventana"])
        .size()
        .reset_index(name="n_ciclos")
    )
    print("\n=== HIST_VENTANA: multiplicidad de (celda, fecha, ventana) ===")
    print(mult["n_ciclos"].value_counts().sort_index())
    print(
        "Registros (celda-fecha-ventana) con n_ciclos>1:",
        (mult["n_ciclos"] > 1).sum(),
        "de",
        len(mult),
    )
    print("\n--- Ejemplo Costa-Galapagos (es_regeva=1), ventana lectivo ---")
    ej = sel[(sel["es_regeva"] == "1") & (sel["ventana"] == "lectivo")].copy()
    ej_mc = ej.groupby("fecha").size().rename("total_filas").reset_index()
    mayo = ej_mc[ej_mc["fecha"].dt.month == 5].sort_values("total_filas", ascending=False)
    enero = ej_mc[ej_mc["fecha"].dt.month == 1].sort_values("total_filas", ascending=False)
    print("Mayo - top fechas por n_ciclos (filas = celda x ciclo):")
    print(mayo.head(10).to_string(index=False))
    print("Enero - top fechas por n_ciclos:")
    print(enero.head(10).to_string(index=False))
    print("\n--- Distribucion de repeticiones de (celda, fecha, regimen, ventana) ---")
    mult2 = (
        sel.groupby(["cell_id", "fecha", "es_regeva", "ventana"])
        .size()
        .reset_index(name="repeticiones")
    )
    print(mult2["repeticiones"].value_counts().sort_index())
    print("Combinaciones (celda,fecha,regimen,ventana) totales:", len(mult2))
    print("Con repeticiones > 1:", (mult2["repeticiones"] > 1).sum())
    print("Maximo de repeticiones:", mult2["repeticiones"].max())

    # ---- hist_ventana_pre2021 (2015-2020) ----
    print("\n=== HIST_VENTANA_PRE2021 (2015-2020) ===")
    pre = tabla_ventanas[
        ["cell_id", "es_regeva", "ventana", "mmdd_inicio", "mmdd_fin"]
    ].drop_duplicates()
    clima_pre = clima[(clima["YEAR"] >= 2015) & (clima["YEAR"] <= 2020)].copy()
    merge_pre = pre.merge(
        clima_pre[["cell_id", "fecha", "mmdd"]], on="cell_id", how="inner"
    )
    merge_pre["incluido"] = merge_pre.apply(
        lambda row: mmdd_match(row["mmdd"], row["mmdd_inicio"], row["mmdd_fin"]), axis=1
    )
    sel_pre = merge_pre[merge_pre["incluido"]].copy()
    mult_pre = (
        sel_pre.groupby(["cell_id", "fecha", "es_regeva", "ventana"])
        .size()
        .reset_index(name="repeticiones")
    )
    print("Filas ventana_pre2021 (distinct mmdd-rangos):", len(pre))
    print("Registros pre2021 tras filtro mmdd:", len(sel_pre))
    print("Distribucion repeticiones (celda,fecha,regimen,ventana):")
    print(mult_pre["repeticiones"].value_counts().sort_index())
    print("Combinaciones totales:", len(mult_pre))
    print("Con repeticiones > 1:", (mult_pre["repeticiones"] > 1).sum())
    print("Maximo repeticiones pre2021:", mult_pre["repeticiones"].max())


if __name__ == "__main__":
    main()
