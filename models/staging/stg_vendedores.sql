select
    vendedor_id::varchar    as vendedor_id,
    nombre::varchar         as nombre,
    email::varchar          as email
from {{ source('sheets', 'vendedores') }}
