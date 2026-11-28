select
    pedido_id::varchar              as pedido_id,
    fecha_pedido::date              as fecha_pedido,
    cliente_id::varchar             as cliente_id,
    vendedor_id::varchar            as vendedor_id,
    importe_total::decimal(14, 2)   as importe_total,
    lower(estado::varchar)          as estado,
    fecha_entrega::date             as fecha_entrega
from {{ source('sheets', 'pedidos') }}
