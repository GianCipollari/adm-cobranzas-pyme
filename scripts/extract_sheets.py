"""Extrae las pestañas de la planilla de Google Sheets a CSV (data/sheets/).

Lee los valores sin formato (numeros como numeros, fechas como fechas), asi el
resultado no depende de la configuracion regional de la planilla.

Requiere dos variables de entorno:
    GOOGLE_SA_JSON  ruta al archivo de la cuenta de servicio (fuera del repo)
    SHEET_ID        ID de la planilla (el codigo de la URL entre /d/ y /edit)

Uso: python scripts/extract_sheets.py
"""
import os
from datetime import date, timedelta
from pathlib import Path

import gspread
import pandas as pd
from gspread.utils import DateTimeOption, ValueRenderOption

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "data" / "sheets"

PESTANAS = [
    "vendedores", "clientes", "pedidos", "facturas",
    "cobranzas", "liquidaciones_tarjeta", "planes_tarjetas",
]
COLUMNAS_TEXTO = {"cupon_nro", "cheque_numero"}   # numeros que en realidad son codigos
EPOCH_SHEETS = date(1899, 12, 30)                  # dia 0 de las fechas de Google Sheets


def es_fecha(columna: str) -> bool:
    return columna.startswith("fecha") or columna.endswith("_fecha_pago")


def a_fecha(valor):
    if valor == "" or valor is None:
        return None
    if isinstance(valor, (int, float)):
        return (EPOCH_SHEETS + timedelta(days=int(valor))).isoformat()
    return str(valor)  # ya venia como texto: se deja igual


def a_texto(valor):
    if valor == "" or valor is None:
        return None
    if isinstance(valor, float) and valor.is_integer():
        return str(int(valor))
    return str(valor)


def leer_pestana(planilla, nombre: str) -> pd.DataFrame:
    valores = planilla.worksheet(nombre).get_values(
        value_render_option=ValueRenderOption.unformatted,
        date_time_render_option=DateTimeOption.serial_number,
    )
    encabezado, filas = valores[0], valores[1:]
    filas = [f + [""] * (len(encabezado) - len(f)) for f in filas if any(v != "" for v in f)]
    df = pd.DataFrame(filas, columns=encabezado)
    for col in df.columns:
        if es_fecha(col):
            df[col] = df[col].map(a_fecha)
        elif col in COLUMNAS_TEXTO or col.endswith("_id"):
            df[col] = df[col].map(a_texto)
    return df.replace("", None)


def main():
    cliente = gspread.service_account(filename=os.environ["GOOGLE_SA_JSON"])
    planilla = cliente.open_by_key(os.environ["SHEET_ID"])
    OUT.mkdir(parents=True, exist_ok=True)
    for nombre in PESTANAS:
        df = leer_pestana(planilla, nombre)
        df.to_csv(OUT / f"{nombre}.csv", index=False)
        print(f"{nombre + '.csv':<28} {len(df):>6} filas")


if __name__ == "__main__":
    main()
