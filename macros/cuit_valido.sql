-- CUIT valido: 11 digitos y digito verificador correcto (modulo 11).
-- Misma regla que usa Apps Script en la planilla.
{% macro cuit_valido(columna) %}
coalesce((
    length(regexp_replace({{ columna }}, '[^0-9]', '', 'g')) = 11
    and (
        case
            when (
                {%- for peso in [5, 4, 3, 2, 7, 6, 5, 4, 3, 2] %}
                {{ peso }} * try_cast(substr(regexp_replace({{ columna }}, '[^0-9]', '', 'g'), {{ loop.index }}, 1) as integer){{ ' +' if not loop.last }}
                {%- endfor %}
            ) % 11 = 0 then 0
            else 11 - (
                {%- for peso in [5, 4, 3, 2, 7, 6, 5, 4, 3, 2] %}
                {{ peso }} * try_cast(substr(regexp_replace({{ columna }}, '[^0-9]', '', 'g'), {{ loop.index }}, 1) as integer){{ ' +' if not loop.last }}
                {%- endfor %}
            ) % 11
        end
    ) = try_cast(substr(regexp_replace({{ columna }}, '[^0-9]', '', 'g'), 11, 1) as integer)
), false)
{% endmacro %}
