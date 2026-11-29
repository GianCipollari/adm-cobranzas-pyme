-- Todo lo que no cierra, en una sola lista: un problema por fila.
-- Los codigos de tipo_error son los mismos de la hoja de respuestas de los datos de prueba.

with clientes as (select * from {{ ref('stg_clientes') }}),
     pedidos as (select * from {{ ref('stg_pedidos') }}),
     saldos as (select * from {{ ref('int_saldos_facturas') }}),
     cobros as (select * from {{ ref('int_cobranzas_revisadas') }}),
     cupones as (select * from {{ ref('int_cupones_tarjeta') }}),
     liquidaciones as (select * from {{ ref('stg_liquidaciones') }}),

alertas as (
    select 'cuit_invalido' as tipo_error, 'clientes' as tabla, cliente_id as registro_id,
           cliente_id, null::decimal(14, 2) as importe, 'CUIT ' || cuit || ' con digito verificador invalido' as detalle
    from clientes where not cuit_es_valido

    union all
    select 'pedido_sin_factura', 'pedidos', p.pedido_id, p.cliente_id, p.importe_total,
           'Pedido entregado el ' || strftime(p.fecha_entrega, '%d/%m/%Y') || ' sin factura'
    from pedidos p
    where p.estado = 'entregado'
      and not exists (select 1 from saldos s where s.pedido_id = p.pedido_id)

    union all
    select 'factura_duplicada', 'facturas', factura_id, cliente_id, importe_total,
           'Segunda factura del pedido ' || pedido_id
    from saldos where es_duplicada

    union all
    select 'pago_parcial', 'facturas', factura_id, cliente_id, saldo,
           'Cobrada en parte: queda un saldo de ' || saldo::varchar
    from saldos where cobros_imputados > 0 and tramo <> 'cancelada' and not es_duplicada

    union all
    select 'deuda_mayor_90_dias', 'clientes', cliente_id, cliente_id, sum(saldo_real),
           'Deuda real vencida hace mas de 90 dias'
    from {{ ref('int_saldos_reales') }}
    where tramo = 'vencida_mas_90' and saldo_real > 1
    group by cliente_id

    union all
    select 'pago_sin_imputar', 'cobranzas', cobranza_id, cliente_id, importe,
           'Cobro del ' || strftime(fecha, '%d/%m/%Y') || ' sin factura asignada'
    from cobros where es_sin_imputar

    union all
    select 'monto_mal_tipeado', 'cobranzas', cobranza_id, cliente_id, importe,
           'Importe ' || importe::varchar || ' no coincide con la factura ' || factura_id || ' (posible cero de mas o de menos)'
    from cobros where es_monto_sospechoso

    union all
    select 'cheque_rechazado', 'cobranzas', cobranza_id, cliente_id, importe,
           'Cheque ' || coalesce(cheque_numero, '') || ' rechazado: la factura ' || coalesce(factura_id, '') || ' vuelve a estar impaga'
    from cobros where es_cheque_rechazado

    union all
    select 'cupon_duplicado', 'cobranzas', cobranza_id, cliente_id, importe,
           'Cupon ' || cupon_nro || ' cargado mas de una vez'
    from cobros where es_cupon_duplicado

    union all
    select 'cupon_no_liquidado', 'cobranzas', cobranza_id, cliente_id, importe_bruto,
           'Cupon ' || cupon_nro || ' de ' || procesadora || ': debia acreditarse el '
           || strftime(fecha_acreditacion_esperada, '%d/%m/%Y')
    from cupones where estado = 'vencido_sin_liquidar'

    union all
    select 'comision_distinta', 'liquidaciones_tarjeta', cupon_nro, cliente_id, comision - comision_pactada,
           'Comision liquidada ' || comision::varchar || ', pactada ' || comision_pactada::varchar
    from cupones where es_comision_distinta

    union all
    select 'contracargo', 'liquidaciones_tarjeta', l.cupon_nro, c.cliente_id, -l.importe_bruto,
           'Contracargo de ' || l.procesadora || ' el ' || strftime(l.fecha_pago, '%d/%m/%Y')
    from liquidaciones l
    left join cupones c on l.cupon_nro = c.cupon_nro
    where l.es_contracargo
)

select
    a.*,
    c.razon_social
from alertas a
left join clientes c on a.cliente_id = c.cliente_id
