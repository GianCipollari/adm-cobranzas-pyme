-- Cada linea de cobro con las banderas de control.
-- es_valida: el cobro cuenta para bajar el saldo de la factura.
-- Un cobro con monto sospechoso no cuenta hasta que alguien lo revise.

with cobranzas as (
    select * from {{ ref('stg_cobranzas') }}
),

facturas as (
    select factura_id, cliente_id, importe_total from {{ ref('stg_facturas') }}
),

contracargos as (
    select distinct cupon_nro from {{ ref('stg_liquidaciones') }} where es_contracargo
),

marcadas as (
    select
        c.*,
        f.importe_total                                             as factura_importe_total,
        f.cliente_id                                                as factura_cliente_id,
        sum(c.importe) over (partition by c.factura_id) - c.importe as otros_cobros_factura,

        c.factura_id is null                                        as es_sin_imputar,
        coalesce(c.medio = 'cheque' and c.cheque_estado = 'rechazado', false)
                                                                    as es_cheque_rechazado,
        coalesce(c.medio = 'tarjeta' and c.cupon_nro in (select cupon_nro from contracargos), false)
                                                                    as es_contracargo,
        coalesce(c.medio = 'tarjeta' and c.cupon_nro is not null
            and row_number() over (partition by c.cupon_nro order by c.cobranza_id) > 1, false)
                                                                    as es_cupon_duplicado
    from cobranzas c
    left join facturas f on c.factura_id = f.factura_id
)

select
    *,
    -- Monto mal tipeado: supera la factura, o multiplicado por 10 da justo lo que se debia
    coalesce(
        importe > factura_importe_total + 0.01
        or abs(importe * 10 - (factura_importe_total - otros_cobros_factura)) < 1
        or abs(importe * 10 - factura_importe_total) < 1,
        false
    )                                                               as es_monto_sospechoso,
    coalesce(factura_cliente_id <> cliente_id, false)               as es_factura_de_otro_cliente
from marcadas
