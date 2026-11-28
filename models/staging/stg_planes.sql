select
    plan_id::varchar                as plan_id,
    procesadora::varchar            as procesadora,
    lower(tarjeta_tipo::varchar)    as tarjeta_tipo,
    cuotas::integer                 as cuotas,
    comision_pct::double            as comision_pct,
    costo_financiero_pct::double    as costo_financiero_pct,
    dias_acreditacion::integer      as dias_acreditacion
from {{ source('sheets', 'planes_tarjetas') }}
