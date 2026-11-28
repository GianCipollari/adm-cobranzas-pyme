-- Una liquidacion de cupon. Los contracargos vienen como una fila extra en negativo.
select
    liquidacion_id::varchar             as liquidacion_id,
    procesadora::varchar                as procesadora,
    fecha_pago::date                    as fecha_pago,
    cupon_nro::varchar                  as cupon_nro,
    fecha_operacion::date               as fecha_operacion,
    cuotas::integer                     as cuotas,
    importe_bruto::decimal(14, 2)       as importe_bruto,
    comision::decimal(14, 2)            as comision,
    costo_financiero::decimal(14, 2)    as costo_financiero,
    iva::decimal(14, 2)                 as iva,
    ret_iibb::decimal(14, 2)            as ret_iibb,
    ret_iva::decimal(14, 2)             as ret_iva,
    ret_ganancias::decimal(14, 2)       as ret_ganancias,
    importe_neto::decimal(14, 2)        as importe_neto,
    es_contracargo::boolean             as es_contracargo
from {{ source('sheets', 'liquidaciones_tarjeta') }}
