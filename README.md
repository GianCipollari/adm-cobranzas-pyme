# Administración de cobranzas para pymes

**¿Quién me debe, cuánto y desde cuándo?** Una distribuidora que hoy cruza a mano ventas, facturas y cobros en Excel pasa a cargar todo desde el celular, con controles automáticos y una conciliación diaria que muestra la deuda real. Sin cambiar de herramientas: todo vive en Google Sheets.

**[Ver el dashboard en vivo](https://datastudio.google.com/reporting/6d501ed4-31ae-4cf9-adb3-bf151fb596fd)** · 
![Resumen del dashboard](docs/img/dash1.png)

---

## El caso

**Distribuidora La Estiba** (empresa ficticia) vende alimentos y bebidas a 80 comercios de Bahía Blanca. Tres vendedores toman pedidos y cobran en la calle: en efectivo, por transferencia, con Mercado Pago, con cheques o con tarjeta en 1, 3, 6 o 12 cuotas. Las cobranzas llegan por WhatsApp, se cargan tarde y a mano, y la dueña recién sabe quién le debe cuando cierra el mes.

Caso completo: [docs/caso.md](docs/caso.md).

## Las 7 preguntas que responde

1. ¿Cuánto me deben en total y quién me debe más?
2. ¿Qué deudas están vencidas y hace cuánto?
3. ¿A quién tiene que llamar hoy cobranzas?
4. ¿Qué vendí y entregué que todavía no facturé?
5. ¿Cuántos días tardan mis clientes en pagarme (DSO)?
6. ¿Cuánta plata tengo en tránsito con las procesadoras de tarjeta?
7. ¿Cuánto me cuesta cobrar con tarjeta y me conviene ofrecer 12 cuotas?

## El hallazgo principal

**1 de cada 8 pesos que figuraban impagos eran errores de carga.**

De $93,0 millones que las facturas mostraban como impagos, $11,5 millones (12,4%) no eran deuda: eran pagos cargados sin factura, montos tipeados con un cero de más o de menos y facturas emitidas dos veces. La deuda real era de $81,5 millones.

Ordenar por antigüedad sin conciliar ponía primero en la lista de llamados a clientes de contado que ya habían pagado. Después de conciliar, quedaron 9 clientes con deuda real de más de 90 días (no 23), y los 5 morosos reales encabezan la lista.

| Indicador | Valor al 01/12/2026 |
| --- | --- |
| Saldo en facturas | $92.979.874 |
| Por errores de carga | $11.493.127 |
| **Deuda real** | **$81.486.747** |
| Deuda real vencida | $38.362.335 |
| Días promedio de cobro (DSO) | 36,5 |
| Tarjetas en tránsito | $1.663.758 |
| Costo de cobrar con tarjeta | 5,3% promedio; 25% en 12 cuotas contra 2–3% en un pago |

| A quién llamar | Qué no cierra |
| --- | --- |
| ![Lista de llamados](docs/img/dash2.png) | ![Alertas de conciliación](docs/img/dash3.png) |

## Cómo funciona

```mermaid
flowchart LR
    V[Vendedores<br/>AppSheet en el celular] --> S[(Google Sheets)]
    F[CSV del facturador<br/>y de las procesadoras] --> AS[Apps Script<br/>importa, valida, avisa]
    AS --> S
    S --> E[Python<br/>extrae la planilla]
    E --> D[dbt + DuckDB<br/>concilia y testea]
    D --> P[Python<br/>publica el reporte]
    P --> S
    S --> DS[Data Studio<br/>dashboard]
    GH[GitHub Actions<br/>todos los días] -.-> E
```

Cada herramienta hace lo que mejor sabe hacer:

| Pieza | Herramienta | Qué hace | Por qué ahí |
| --- | --- | --- | --- |
| Carga | AppSheet | Formularios de pedidos y cobranzas con foto del comprobante. Impide montos mayores que la factura, cupones repetidos y débito en cuotas | El vendedor carga desde el celular, en el momento |
| Base | Google Sheets | Clientes, pedidos, facturas, cobranzas, liquidaciones | Es lo que la pyme ya usa y puede mantener |
| Control diario | Apps Script | Importa los CSV diarios sin duplicar, valida CUIT y cobros, y manda mails con vencidas y un resumen semanal | Corre dentro de Google, sin servidor |
| Conciliación | Python, dbt, DuckDB | Cruza ventas → facturas → cobros → liquidaciones, calcula aging, DSO y deuda real, y escribe el reporte en la planilla | Necesita lógica, volumen y tests |
| Automatización | GitHub Actions | Corre extraer → conciliar → publicar todos los días | Gratis y versionado junto al código |
| Visualización | Data Studio | 4 páginas: resumen, a quién llamar, qué no cierra, tarjetas | Se conecta a la planilla y se comparte con un link |

### La conciliación

Tres criterios contables definen la deuda real:

- **Un cobro sospechoso no baja la deuda hasta revisarlo.** Si un vendedor carga 1.500.000 en una factura de 150.000, no se da por cobrado.
- **Los pagos sin factura asignada se imputan a las facturas más viejas primero** (FIFO), como en una cuenta corriente.
- **Las facturas duplicadas se informan, pero no cuentan como deuda.**

Con tarjeta, el cobro y la llegada de la plata son dos momentos distintos: cada cupón se sigue hasta su liquidación, se controla la comisión contra la pactada y se detectan contracargos. Las retenciones de IIBB, IVA y Ganancias se muestran aparte, porque no son costo: se computan como pago a cuenta.

![Costo de tarjetas por plan](docs/img/dash4.png)

## Calidad de datos

Los datos de prueba se generan con **225 errores sembrados de 12 tipos**: CUIT inválidos, pedidos sin facturar, facturas duplicadas, pagos parciales, pagos sin imputar, montos mal tipeados, cheques rechazados, deudas de más de 90 días, cupones sin liquidar, comisiones distintas de las pactadas, contracargos y cupones duplicados. Un archivo guarda cada error con el registro afectado.

**La conciliación detecta el 100% de los errores sembrados.** Un test de dbt compara las alertas contra esa lista en cada corrida. En total corren 37 tests, entre ellos dos controles contables: cada factura cierra (total = cobrado + saldo) y cada saldo cierra (saldo = a revisar + pagos a cuenta + deuda real).

## Los datos

| Dato | Volumen |
| --- | --- |
| Período | 1/8/2026 al 30/11/2026, más un día importado por Apps Script (1/12) |
| Clientes | 80 |
| Pedidos | 1.709 |
| Facturas | 1.665 |
| Cobranzas | 1.308 |
| Alertas de conciliación | 254 |

Todo es ficticio y se genera con `scripts/generate_data.py` (semilla fija). Supuestos: [docs/supuestos.md](docs/supuestos.md).

## Para un cliente real

- **AppSheet** es gratis para prototipos con hasta 10 usuarios de prueba. Un equipo que lo use en producción necesita una licencia: el plan Starter cuesta USD 5 por usuario por mes ([precios de AppSheet](https://about.appsheet.com/pricing)).
- **Tasas de tarjeta:** las comisiones, costos financieros y plazos de este proyecto son ilustrativos. Con un cliente real se reemplazan en la pestaña `planes_tarjetas`.
- **Fecha de corte:** en la demo está fija en el 1/12/2026. En producción se usa la fecha del día.

## Cómo reproducirlo

1. Generar los datos:
   ```bash
   python -m venv .venv && .venv\Scripts\activate
   pip install -r requirements.txt
   python scripts/generate_data.py
   ```
2. Crear una planilla de Google Sheets (configuración regional con punto decimal, por ejemplo México) e importar cada CSV de `data/generated/` en su propia pestaña, salvo `_errores_sembrados.csv`.
3. Pegar `apps_script/Code.gs` en **Extensiones → Apps Script** y crear en Drive la carpeta `La Estiba - entrada` con las subcarpetas `facturas`, `liquidaciones` y `procesados`.
4. Crear una cuenta de servicio de Google con la API de Sheets habilitada y compartirle la planilla como editora.
5. Correr la conciliación:
   ```bash
   set GOOGLE_SA_JSON=ruta\a\la\clave.json
   set SHEET_ID=id_de_la_planilla
   python scripts/extract_sheets.py
   dbt build
   python scripts/publish_report.py
   ```

Para automatizarlo, el workflow `.github/workflows/pipeline.yml` usa dos secretos del repo: `SHEET_ID` y `GOOGLE_SA_JSON_CONTENT`.

## Estructura

```
├── apps_script/   Automatización dentro de Google Sheets
├── ci/            Perfil de dbt para GitHub Actions
├── docs/          Caso, supuestos, decisiones y capturas
├── macros/        Validación de CUIT y días hábiles en SQL
├── models/
│   ├── staging/       Tipos y limpieza
│   ├── intermediate/  Cobros revisados, saldos, deuda real, cupones
│   └── marts/         Aging, alertas, indicadores, costo de tarjetas
├── scripts/       Generar datos, extraer la planilla, publicar el reporte
└── tests/         Controles contables y detección de errores sembrados
```

## Limitaciones

- Empresa y datos ficticios: los montos ilustran la lógica, no una empresa real.
- Los días hábiles no descuentan feriados.
- Las ventas en cuotas se liquidan en un solo pago, no cuota por cuota.
- Las tareas programadas de GitHub Actions no garantizan la hora exacta: el pipeline corre cerca de las 15:35(hora de Argentina), con demoras posibles. Para una hora garantizada se usaría un programador como Cloud Scheduler.
- Hoy solo la oficina da de alta clientes. Una mejora pensada para la realidad de una pyme: alta provisoria desde la app (también para consumidores finales sin CUIT), que la oficina completa después.

Decisiones técnicas: [docs/decisiones.md](docs/decisiones.md).

---

**Gianfranco Cipollari** · Ingeniero de datos de ingresos y rentabilidad · [LinkedIn](https://www.linkedin.com/in/gianfranco-cipollari-b61a982b4/) · [GitHub](https://github.com/GianCipollari)
