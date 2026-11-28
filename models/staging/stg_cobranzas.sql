-- Una linea de cobro. Un recibo que cubre varias facturas tiene varias lineas.
select
    cobranza_id::varchar            as cobranza_id,
    recibo_nro::varchar             as recibo_nro,
    fecha::date                     as fecha,
    cliente_id::varchar             as cliente_id,
    vendedor_id::varchar            as vendedor_id,
    lower(medio::varchar)           as medio,
    importe::decimal(14, 2)         as importe,
    nullif(factura_id::varchar, '') as factura_id,
    cheque_numero::varchar          as cheque_numero,
    cheque_banco::varchar           as cheque_banco,
    cheque_fecha_pago::date         as cheque_fecha_pago,
    lower(cheque_estado::varchar)   as cheque_estado,
    lower(tarjeta_tipo::varchar)    as tarjeta_tipo,
    cuotas::integer                 as cuotas,
    procesadora::varchar            as procesadora,
    cupon_nro::varchar              as cupon_nro
from {{ source('sheets', 'cobranzas') }}
