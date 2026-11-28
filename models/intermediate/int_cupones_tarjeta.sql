-- Cada cupon de tarjeta (sin los duplicados) con su plan, su liquidacion y su estado.

with cupones as (
    select * from {{ ref('int_cobranzas_revisadas') }}
    where medio = 'tarjeta' and not es_cupon_duplicado
),

planes as (
    select * from {{ ref('stg_planes') }}
),

liquidaciones as (
    select * from {{ ref('stg_liquidaciones') }}
    where not es_contracargo
    qualify row_number() over (partition by cupon_nro order by fecha_pago, liquidacion_id) = 1
),

base as (
    select
        c.cobranza_id,
        c.cupon_nro,
        c.cliente_id,
        c.factura_id,
        c.fecha                                                     as fecha_operacion,
        c.procesadora,
        c.tarjeta_tipo,
        c.cuotas,
        c.importe                                                   as importe_bruto,
        c.es_contracargo,
        p.comision_pct,
        p.costo_financiero_pct,
        {{ sumar_habiles('c.fecha', 'p.dias_acreditacion') }}       as fecha_acreditacion_esperada,
        l.liquidacion_id,
        l.fecha_pago,
        l.comision,
        l.costo_financiero,
        l.iva,
        l.ret_iibb + l.ret_iva + l.ret_ganancias                    as retenciones,
        l.importe_neto,
        round(c.importe * p.comision_pct, 2)                        as comision_pactada
    from cupones c
    left join planes p
        on c.procesadora = p.procesadora and c.tarjeta_tipo = p.tarjeta_tipo and c.cuotas = p.cuotas
    left join liquidaciones l on c.cupon_nro = l.cupon_nro
)

select
    *,
    case
        when es_contracargo then 'contracargo'
        when liquidacion_id is not null then 'liquidado'
        when fecha_acreditacion_esperada < date '{{ var("fecha_corte") }}' then 'vencido_sin_liquidar'
        else 'en_transito'
    end                                                             as estado,
    coalesce(abs(comision - comision_pactada) > 0.02, false)        as es_comision_distinta
from base
