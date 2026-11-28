select
    factura_id::varchar             as factura_id,
    tipo::varchar                   as tipo,
    numero::integer                 as numero,
    fecha_emision::date             as fecha_emision,
    cliente_id::varchar             as cliente_id,
    pedido_id::varchar              as pedido_id,
    importe_neto::decimal(14, 2)    as importe_neto,
    iva::decimal(14, 2)             as iva,
    importe_total::decimal(14, 2)   as importe_total,
    fecha_vencimiento::date         as fecha_vencimiento
from {{ source('sheets', 'facturas') }}
