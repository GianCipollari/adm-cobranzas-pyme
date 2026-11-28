select
    cliente_id::varchar                 as cliente_id,
    razon_social::varchar               as razon_social,
    cuit::varchar                       as cuit,
    {{ cuit_valido('cuit::varchar') }}  as cuit_es_valido,
    condicion_iva::varchar              as condicion_iva,
    condicion_pago::varchar             as condicion_pago,
    vendedor_id::varchar                as vendedor_id,
    limite_credito::decimal(14, 2)      as limite_credito,
    localidad::varchar                  as localidad
from {{ source('sheets', 'clientes') }}
