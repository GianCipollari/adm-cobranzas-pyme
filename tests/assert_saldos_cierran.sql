-- Control contable: por cada factura, total = cobrado valido + saldo.
select factura_id, importe_total, cobrado_valido, saldo
from {{ ref('int_saldos_facturas') }}
where abs(importe_total - cobrado_valido - saldo) > 0.01
