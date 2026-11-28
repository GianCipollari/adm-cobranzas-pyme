-- La conciliacion tiene que encontrar todos los errores sembrados en los datos de prueba.
-- Devuelve los errores de la hoja de respuestas que no aparecen en las alertas.
-- Solo corre con datos de prueba (tag demo): con datos reales no hay hoja de respuestas.
--
-- Errores superpuestos: si un pago parcial ademas quedo sin imputar, la factura no tiene
-- cobros asociados y el problema se informa una sola vez, como pago_sin_imputar.
{{ config(tags=['demo']) }}

with esperados as (
    select tipo_error, registro_id::varchar as registro_id, detalle
    from {{ source('demo', 'errores_sembrados') }}
),

detectados as (
    select tipo_error, registro_id from {{ ref('mart_conciliacion_alertas') }}
),

superpuestos as (
    select p.registro_id
    from esperados p
    join esperados s
      on s.tipo_error = 'pago_sin_imputar'
     and s.detalle like ('%' || p.registro_id)
    where p.tipo_error = 'pago_parcial'
)

select e.*
from esperados e
left join detectados d
  on e.tipo_error = d.tipo_error and e.registro_id = d.registro_id
where d.registro_id is null
  and not (e.tipo_error = 'pago_parcial' and e.registro_id in (select registro_id from superpuestos))
