-- Separa la deuda real de la que se explica por errores de carga.
--
-- Por factura abierta (sin duplicadas):
--   saldo_a_revisar  facturas con un cobro de monto sospechoso: probablemente cobradas, mal cargadas
--   aplicado_a_cuenta  pagos del cliente sin factura asignada, imputados a las facturas
--                      mas viejas primero (criterio FIFO, como en una cuenta corriente)
--   saldo_real       lo que el cliente efectivamente debe
-- Siempre cierra: saldo = saldo_a_revisar + aplicado_a_cuenta + saldo_real

with abiertas as (
    select * from {{ ref('int_saldos_facturas') }}
    where not es_duplicada and tramo <> 'cancelada'
),

cobros as (
    select * from {{ ref('int_cobranzas_revisadas') }}
),

facturas_a_revisar as (
    select distinct factura_id from cobros where es_monto_sospechoso and factura_id is not null
),

pagos_a_cuenta as (
    select cliente_id, sum(importe) as pagos_a_cuenta
    from cobros
    where es_sin_imputar and not (es_cheque_rechazado or es_contracargo or es_cupon_duplicado)
    group by cliente_id
),

marcadas as (
    select
        a.*,
        a.factura_id in (select factura_id from facturas_a_revisar)         as es_a_revisar,
        case when a.factura_id in (select factura_id from facturas_a_revisar)
             then 0 else a.saldo end                                         as saldo_imputable
    from abiertas a
),

fifo as (
    select
        m.*,
        coalesce(p.pagos_a_cuenta, 0)                                        as pagos_a_cuenta_cliente,
        sum(m.saldo_imputable) over (
            partition by m.cliente_id
            order by m.fecha_vencimiento, m.numero, m.factura_id
            rows between unbounded preceding and 1 preceding
        )                                                                    as imputable_anterior
    from marcadas m
    left join pagos_a_cuenta p on m.cliente_id = p.cliente_id
)

select
    *,
    case when es_a_revisar then saldo else 0 end                             as saldo_a_revisar,
    least(saldo_imputable,
          greatest(pagos_a_cuenta_cliente - coalesce(imputable_anterior, 0), 0)) as aplicado_a_cuenta,
    saldo_imputable
        - least(saldo_imputable,
                greatest(pagos_a_cuenta_cliente - coalesce(imputable_anterior, 0), 0)) as saldo_real
from fifo
