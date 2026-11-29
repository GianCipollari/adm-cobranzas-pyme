"""Publica los resultados de la conciliacion en la planilla de Google Sheets.

Escribe (crea si no existen y reescribe completas):
    reporte          para leer en la planilla: indicadores + deuda real por cliente y tramo
    alertas          todo lo que no cierra, un problema por fila
    costo_tarjetas   costo de cobrar con tarjeta por procesadora y plan
    dash_*           tablas simples (una fila de titulos y datos) para Looker Studio

Lee los marts de data/cobranzas.duckdb (hay que correr antes dbt build).
Usa las mismas variables de entorno que extract_sheets.py: GOOGLE_SA_JSON y SHEET_ID.

Uso: python scripts/publish_report.py
"""
import math
import os
from datetime import date, datetime
from decimal import Decimal
from pathlib import Path

import duckdb
import gspread

ROOT = Path(__file__).resolve().parents[1]
DB = ROOT / "data" / "cobranzas.duckdb"
SCHEMA = "main_marts"
MONEDA = {"numberFormat": {"type": "CURRENCY", "pattern": "$#,##0.00"}}
NEGRITA = {"textFormat": {"bold": True}}

KPIS = [
    ("deuda_real", "Deuda real"),
    ("deuda_real_vencida", "Deuda real vencida"),
    ("saldo_por_cobrar", "Saldo bruto en facturas"),
    ("saldo_por_errores_de_carga", "Saldo por errores de carga"),
    ("dso_dias", "DSO (días)"),
    ("tarjetas_en_transito", "Tarjetas en tránsito"),
    ("costo_tarjetas_pct", "Costo tarjetas (%)"),
    ("alertas", "Alertas abiertas"),
]
DASH = {
    "dash_kpis": "mart_kpis",
    "dash_aging": "mart_aging_clientes",
    "dash_alertas": "mart_conciliacion_alertas",
    "dash_costo_tarjetas": "mart_costo_tarjetas",
}


def celda(v):
    """Convierte un valor de DuckDB a algo que la API de Sheets acepte."""
    if v is None:
        return ""
    if isinstance(v, Decimal):
        return float(v)
    if isinstance(v, float) and math.isnan(v):
        return ""
    if isinstance(v, (date, datetime)):
        return v.strftime("%Y-%m-%d")
    if isinstance(v, bool):
        return "SI" if v else ""
    return v


def consulta(con, sql):
    res = con.execute(sql)
    columnas = [d[0] for d in res.description]
    return columnas, [[celda(v) for v in fila] for fila in res.fetchall()]


def pestana(planilla, nombre, filas_min=100, cols_min=20):
    try:
        ws = planilla.worksheet(nombre)
    except gspread.WorksheetNotFound:
        ws = planilla.add_worksheet(title=nombre, rows=filas_min, cols=cols_min)
    ws.clear()
    return ws


def escribir(ws, valores, inicio="A1"):
    ws.update(values=valores, range_name=inicio, value_input_option="USER_ENTERED")


def main():
    con = duckdb.connect(str(DB), read_only=True)
    cliente = gspread.service_account(filename=os.environ["GOOGLE_SA_JSON"])
    planilla = cliente.open_by_key(os.environ["SHEET_ID"])
    ahora = datetime.now().strftime("%d/%m/%Y %H:%M")

    # --- reporte: indicadores + aging ---------------------------------------
    _, kpi = consulta(con, f"select * from {SCHEMA}.mart_kpis")
    kpi_cols = [d[0] for d in con.execute(f"select * from {SCHEMA}.mart_kpis limit 0").description]
    kpi = dict(zip(kpi_cols, kpi[0]))
    cols_aging, aging = consulta(con, f"select * from {SCHEMA}.mart_aging_clientes")

    ws = pestana(planilla, "reporte", filas_min=len(aging) + 20)
    escribir(ws, [
        [f"Reporte de cobranzas · corte {kpi['fecha_corte']} · actualizado {ahora}"],
        [],
        [etiqueta for _, etiqueta in KPIS],
        [kpi[c] for c, _ in KPIS],
        [],
        cols_aging,
        *aging,
    ])
    ws.format("A1", {"textFormat": {"bold": True, "fontSize": 12}})
    ws.format("A3:H3", NEGRITA)
    ws.format("A4:D4", MONEDA)
    ws.format("F4", MONEDA)
    ws.format("A6:Z6", NEGRITA)
    ws.format(f"F7:L{6 + len(aging)}", MONEDA)   # deuda real y tramos
    ws.format(f"N7:Q{6 + len(aging)}", MONEDA)   # saldo bruto, a cuenta, a revisar, a favor
    ws.freeze(rows=6)
    ws.columns_auto_resize(0, len(cols_aging))

    # --- alertas -------------------------------------------------------------
    cols_al, alertas = consulta(
        con, f"select * from {SCHEMA}.mart_conciliacion_alertas order by tipo_error, cliente_id, registro_id")
    ws = pestana(planilla, "alertas", filas_min=len(alertas) + 10)
    escribir(ws, [cols_al, *alertas])
    ws.format("A1:Z1", NEGRITA)
    ws.freeze(rows=1)
    ws.columns_auto_resize(0, len(cols_al))

    # --- costo de tarjetas ---------------------------------------------------
    cols_ct, costos = consulta(con, f"select * from {SCHEMA}.mart_costo_tarjetas")
    ws = pestana(planilla, "costo_tarjetas", filas_min=len(costos) + 10)
    escribir(ws, [cols_ct, *costos])
    ws.format("A1:Z1", NEGRITA)
    ws.freeze(rows=1)
    ws.columns_auto_resize(0, len(cols_ct))

    # --- tablas simples para Looker Studio ------------------------------------
    for nombre, mart in DASH.items():
        cols, filas = consulta(con, f"select * from {SCHEMA}.{mart}")
        ws = pestana(planilla, nombre, filas_min=len(filas) + 10, cols_min=len(cols) + 2)
        escribir(ws, [cols, *filas])
        ws.freeze(rows=1)

    print(f"reporte          {len(aging):>4} clientes con saldo")
    print(f"alertas          {len(alertas):>4} problemas")
    print(f"costo_tarjetas   {len(costos):>4} planes")
    print(f"dash_*           {len(DASH):>4} pestañas para Looker Studio")


if __name__ == "__main__":
    main()
