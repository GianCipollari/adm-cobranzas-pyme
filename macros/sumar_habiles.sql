-- Suma dias habiles (lunes a viernes) a una fecha. Sin feriados.
-- Si la fecha cae sabado o domingo, se cuenta desde el viernes anterior.
{% macro sumar_habiles(fecha, dias) %}
(
    (case isodow({{ fecha }}) when 6 then {{ fecha }} - 1 when 7 then {{ fecha }} - 2 else {{ fecha }} end)
    + ({{ dias }} // 5) * 7
    + ({{ dias }} % 5)
    + case
        when isodow(case isodow({{ fecha }}) when 6 then {{ fecha }} - 1 when 7 then {{ fecha }} - 2 else {{ fecha }} end)
             + ({{ dias }} % 5) > 5 then 2
        else 0
      end
)
{% endmacro %}
