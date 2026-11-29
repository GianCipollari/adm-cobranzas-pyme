-- Deuda de cada cliente a la fecha de corte, por tramo de antiguedad.
-- Responde: cuanto me deben, quien me debe mas, que esta vencido y a quien llamar hoy.
--
-- Los tramos usan la DEUDA REAL: sin facturas duplicadas, sin facturas con cobros mal
-- cargados (a revisar) y con los pagos sin imputar aplicados a las facturas mas viejas.
-- La lista se ordena por antiguedad de la deuda real: es el orden de llamados.

with saldos as (
    select * from {{ ref('int_saldos_reales') }}
),

clientes as (
    select * from {{ ref('stg_clientes') }}
),

vendedores as (
    select * from {{ ref('stg_vendedores') }}
),

por_cliente as (
    select
        cliente_id,
        count(*) filter (where saldo_real > 1)                                          as facturas_con_deuda,
        round(sum(saldo), 2)                                                            as saldo_bruto,
        round(sum(aplicado_a_cuenta), 2)                                                as pagos_a_cuenta_aplicados,
        round(sum(saldo_a_revisar), 2)                                                  as saldo_a_revisar,
        round(sum(saldo_real), 2)                                                       as deuda_real,
        round(sum(case when tramo = 'a_vencer' then saldo_real else 0 end), 2)          as a_vencer,
        round(sum(case when tramo = 'vencida_1_30' then saldo_real else 0 end), 2)      as vencido_1_30,
        round(sum(case when tramo = 'vencida_31_60' then saldo_real else 0 end), 2)     as vencido_31_60,
        round(sum(case when tramo = 'vencida_61_90' then saldo_real else 0 end), 2)     as vencido_61_90,
        round(sum(case when tramo = 'vencida_mas_90' then saldo_real else 0 end), 2)    as vencido_mas_90,
        round(sum(case when dias_vencida > 0 then saldo_real else 0 end), 2)            as deuda_real_vencida,
        greatest(coalesce(max(case when saldo_real > 1 then dias_vencida end), 0), 0)   as max_dias_vencida,
        max(pagos_a_cuenta_cliente)                                                     as pagos_a_cuenta_total
    from saldos
    group by cliente_id
)

select
    p.cliente_id,
    c.razon_social,
    c.condicion_pago,
    v.nombre                                                    as vendedor,
    p.facturas_con_deuda,
    p.deuda_real,
    p.deuda_real_vencida,
    p.a_vencer,
    p.vencido_1_30,
    p.vencido_31_60,
    p.vencido_61_90,
    p.vencido_mas_90,
    p.max_dias_vencida,
    p.saldo_bruto,
    p.pagos_a_cuenta_aplicados,
    p.saldo_a_revisar,
    round(greatest(p.pagos_a_cuenta_total - p.pagos_a_cuenta_aplicados, 0), 2)  as saldo_a_favor,
    p.deuda_real_vencida > c.limite_credito                                     as supera_limite_credito
from por_cliente p
left join clientes c on p.cliente_id = c.cliente_id
left join vendedores v on c.vendedor_id = v.vendedor_id
order by p.max_dias_vencida desc, p.deuda_real_vencida desc
