-- Control contable: por factura, saldo = a revisar + pagos a cuenta aplicados + deuda real.
-- Y ninguna parte puede ser negativa.
select factura_id, saldo, saldo_a_revisar, aplicado_a_cuenta, saldo_real
from {{ ref('int_saldos_reales') }}
where abs(saldo - saldo_a_revisar - aplicado_a_cuenta - saldo_real) > 0.01
   or saldo_a_revisar < 0 or aplicado_a_cuenta < 0 or saldo_real < -0.01
