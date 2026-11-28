-- Deuda de cada cliente a la fecha de corte, por tramo de antiguedad.
-- Responde: cuanto me deben, quien me debe mas, que esta vencido y hace cuanto.
-- No incluye facturas duplicadas: son un error de carga, no deuda real.

with saldos as (
    select * from {{ ref('int_saldos_facturas') }}
    where not es_duplicada and tramo <> 'cancelada'
),

clientes as (
    select * from {{ ref('stg_clientes') }}
),

vendedores as (
    select * from {{ ref('stg_vendedores') }}
)

select
    s.cliente_id,
    c.razon_social,
    c.condicion_pago,
    v.nombre                                                                    as vendedor,
    count(*)                                                                    as facturas_abiertas,
    round(sum(s.saldo), 2)                                                      as saldo_total,
    round(sum(case when s.tramo = 'a_vencer' then s.saldo else 0 end), 2)       as a_vencer,
    round(sum(case when s.tramo = 'vencida_1_30' then s.saldo else 0 end), 2)   as vencido_1_30,
    round(sum(case when s.tramo = 'vencida_31_60' then s.saldo else 0 end), 2)  as vencido_31_60,
    round(sum(case when s.tramo = 'vencida_61_90' then s.saldo else 0 end), 2)  as vencido_61_90,
    round(sum(case when s.tramo = 'vencida_mas_90' then s.saldo else 0 end), 2) as vencido_mas_90,
    greatest(max(s.dias_vencida), 0)                                            as max_dias_vencida,
    round(sum(case when s.dias_vencida > 0 then s.saldo else 0 end), 2) > c.limite_credito
                                                                                as supera_limite_credito
from saldos s
left join clientes c on s.cliente_id = c.cliente_id
left join vendedores v on c.vendedor_id = v.vendedor_id
group by s.cliente_id, c.razon_social, c.condicion_pago, v.nombre, c.limite_credito
order by max_dias_vencida desc, saldo_total desc
