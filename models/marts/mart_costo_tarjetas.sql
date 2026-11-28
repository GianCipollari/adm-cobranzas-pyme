-- Cuanto cuesta cobrar con tarjeta, por procesadora y plan.
-- Responde: me conviene ofrecer 12 cuotas?
-- Las retenciones no son costo (se computan como pago a cuenta): se muestran aparte.

select
    procesadora,
    tarjeta_tipo,
    cuotas,
    count(*)                                                                as cupones,
    round(sum(importe_bruto), 2)                                            as cobrado,
    round(sum(comision), 2)                                                 as comisiones,
    round(sum(costo_financiero), 2)                                         as costo_financiero,
    round(sum(iva), 2)                                                      as iva,
    round(sum(comision + costo_financiero + iva), 2)                        as costo_total,
    round(sum(comision + costo_financiero + iva) / sum(importe_bruto) * 100, 2) as costo_pct,
    round(sum(retenciones), 2)                                              as retenciones,
    round(sum(importe_neto), 2)                                             as neto_acreditado
from {{ ref('int_cupones_tarjeta') }}
where estado = 'liquidado'
group by procesadora, tarjeta_tipo, cuotas
order by procesadora, tarjeta_tipo, cuotas
