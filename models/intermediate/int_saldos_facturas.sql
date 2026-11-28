-- Saldo de cada factura a la fecha de corte, con su tramo de aging.
-- Las facturas duplicadas se marcan y no cuentan como deuda real.

with facturas as (
    select * from {{ ref('stg_facturas') }}
),

cobros as (
    select
        factura_id,
        count(*)                                                    as cobros_imputados,
        sum(case when es_valida then importe else 0 end)            as cobrado_valido
    from (
        select
            *,
            not (es_cheque_rechazado or es_contracargo or es_cupon_duplicado or es_monto_sospechoso)
                as es_valida
        from {{ ref('int_cobranzas_revisadas') }}
        where factura_id is not null
    )
    group by factura_id
),

saldos as (
    select
        f.*,
        row_number() over (partition by f.pedido_id order by f.fecha_emision, f.numero, f.factura_id) > 1
                                                                    as es_duplicada,
        coalesce(c.cobros_imputados, 0)                             as cobros_imputados,
        coalesce(c.cobrado_valido, 0)                               as cobrado_valido,
        f.importe_total - coalesce(c.cobrado_valido, 0)             as saldo,
        date_diff('day', f.fecha_vencimiento, date '{{ var("fecha_corte") }}')
                                                                    as dias_vencida
    from facturas f
    left join cobros c on f.factura_id = c.factura_id
)

select
    *,
    case
        when saldo <= 1 then 'cancelada'
        when dias_vencida <= 0 then 'a_vencer'
        when dias_vencida <= 30 then 'vencida_1_30'
        when dias_vencida <= 60 then 'vencida_31_60'
        when dias_vencida <= 90 then 'vencida_61_90'
        else 'vencida_mas_90'
    end                                                             as tramo
from saldos
