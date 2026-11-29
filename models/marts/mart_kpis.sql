-- Indicadores generales a la fecha de corte (una sola fila).

with saldos as (
    select * from {{ ref('int_saldos_facturas') }} where not es_duplicada
),

cupones as (
    select * from {{ ref('int_cupones_tarjeta') }}
),

ventas_periodo as (
    select sum(importe_total) as ventas
    from saldos
    where fecha_emision > date '{{ var("fecha_corte") }}' - {{ var("dias_dso") }}
)

select
    date '{{ var("fecha_corte") }}'                                                     as fecha_corte,
    round(sum(case when s.tramo <> 'cancelada' then s.saldo else 0 end), 2)            as saldo_por_cobrar,
    round(sum(case when s.tramo like 'vencida%' then s.saldo else 0 end), 2)           as saldo_vencido,
    round(sum(case when s.tramo in ('vencida_31_60', 'vencida_61_90', 'vencida_mas_90')
                   then s.saldo else 0 end), 2)                                         as saldo_vencido_mas_30,
    round(sum(case when s.tramo = 'vencida_mas_90' then s.saldo else 0 end), 2)        as saldo_vencido_mas_90,
    (select round(sum(saldo_real), 2) from {{ ref('int_saldos_reales') }})              as deuda_real,
    (select round(sum(saldo_real), 2) from {{ ref('int_saldos_reales') }} where dias_vencida > 0)
                                                                                        as deuda_real_vencida,
    (select round(sum(saldo_a_revisar + aplicado_a_cuenta), 2) from {{ ref('int_saldos_reales') }})
                                                                                        as saldo_por_errores_de_carga,
    round(sum(case when s.tramo <> 'cancelada' then s.saldo else 0 end)
          / nullif(max(v.ventas), 0) * {{ var("dias_dso") }}, 1)                        as dso_dias,
    (select round(sum(importe_bruto), 2) from cupones where estado in ('en_transito', 'vencido_sin_liquidar'))
                                                                                        as tarjetas_en_transito,
    (select round(sum(comision + costo_financiero + iva) / nullif(sum(importe_bruto), 0) * 100, 2)
     from cupones where estado = 'liquidado')                                           as costo_tarjetas_pct,
    (select count(*) from {{ ref('mart_conciliacion_alertas') }})                       as alertas
from saldos s
cross join ventas_periodo v
