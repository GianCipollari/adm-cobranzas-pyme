# Decisiones técnicas

Decisiones de diseño y problemas que aparecieron al construir el proyecto.

## Arquitectura

**Cada herramienta en su lugar.** AppSheet y Apps Script hacen lo liviano y cercano al usuario: carga, validaciones en el momento y avisos. Corren dentro de Google, sin servidor, y la pyme los puede tocar. La conciliación, que necesita lógica, volumen, tests y control de versiones, va en Python + dbt. El resultado vuelve a la planilla, que es donde trabaja el cliente.

**Sin cambiar las herramientas del cliente.** El equipo usa el celular y Google Sheets. Toda la solución vive ahí; el dashboard se comparte con un link.

## Carga y control diario

**Validar en la carga, no solo después.** El formulario de AppSheet impide tres errores antes de que entren a la planilla: un importe mayor que la factura, un cupón de tarjeta repetido y débito en cuotas. La conciliación encuentra el resto y los que ya estaban en los datos históricos.

**Lo que carga AppSheet no dispara `onEdit`.** Las validaciones "al editar" de Apps Script solo corren cuando una persona escribe directo en la planilla. Por eso hay dos niveles: `onEdit` para la oficina (CUIT) y una revisión diaria de todos los datos, que deja los problemas en la pestaña `validaciones`.

**Importación sin duplicados.** Apps Script importa los CSV diarios comparando por ID, y mueve cada archivo procesado a otra carpeta. Correrlo dos veces no duplica filas.

**Clientes de solo lectura en la app.** Los clientes los da de alta la oficina (CUIT, condición de IVA, límite de crédito). Queda anotada como mejora un alta provisoria desde la app, pensada para cómo vende una pyme en la calle.

## Datos de prueba

**Errores sembrados con hoja de respuestas.** El generador mete 12 tipos de error a propósito y guarda cada uno con el registro afectado. Un test de dbt compara las alertas contra esa lista: así se demuestra, no solo se afirma, que la conciliación los encuentra todos.

**Errores superpuestos.** Si un pago parcial además quedó sin imputar, la factura no tiene cobros asociados y el problema se informa una sola vez, como pago sin imputar. El test lo contempla.

**Columna de clave en los planes de tarjeta.** AppSheet usaba el número de fila como clave de la tabla de planes, algo frágil si alguien ordena la planilla. Se agregó `plan_id` en el generador, para que el repo siga siendo reproducible.

## Conciliación

**Deuda real separada de los errores de carga.** El primer aging ordenaba por antigüedad del saldo en facturas, y los primeros de la lista eran clientes de contado que ya habían pagado. Ahora cada saldo se divide en tres partes: a revisar (factura con un cobro sospechoso), pagos a cuenta aplicados y deuda real. La lista de llamados se ordena por deuda real.

**Pagos a cuenta imputados por FIFO.** Un cobro sin factura asignada se aplica a las facturas más viejas del cliente, como en una cuenta corriente.

**Detección de montos mal tipeados.** Un cobro es sospechoso si supera la factura, o si multiplicado por 10 da exactamente lo que se debía. Se probó contra los datos de prueba antes de pasarlo a SQL: detecta todos los casos sembrados, sin falsos positivos.

**Tarjetas: cobro y acreditación son dos momentos.** Cada cupón se sigue hasta su liquidación. La fecha esperada de acreditación se calcula en días hábiles con una macro de SQL, verificada contra la lógica del generador. Las retenciones se muestran aparte del costo, porque se computan como pago a cuenta.

## Extracción y publicación

**Valores sin formato.** El extractor pide a la API de Sheets los valores sin formato (números como números, fechas como número de serie) y los convierte en Python. Así el resultado no depende de la configuración regional de la planilla.

**Configuración regional con punto decimal.** Con la configuración de Argentina, Sheets lee `150000.50` como texto. Se usó México: punto decimal, formatos en español.

**Pestañas separadas para el dashboard.** La pestaña `reporte` está pensada para leer en la planilla (indicadores arriba, tabla abajo). Data Studio necesita tablas simples, así que el publicador escribe además cuatro pestañas `dash_*`.

## Automatización

**GitHub Actions con dos secretos.** La clave de la cuenta de servicio se guarda como secreto del repo, se escribe en un archivo temporal durante la corrida y se borra al terminar. El test de errores sembrados se excluye en GitHub, porque la hoja de respuestas no se sube al repo.

**El horario programado no es exacto.** La primera corrida automática llegó horas tarde. Las tareas programadas de GitHub se demoran cuando hay mucha carga, sobre todo en horas en punto. Se movió a un minuto "raro" (6:17 de Argentina).

**Dashboard en Data Studio y no en Power BI.** Data Studio es gratis, se conecta directo a la planilla, se actualiza solo con cada corrida del pipeline y se comparte con un link. Power BI necesitaría una cuenta con Power BI habilitado para actualizarse y compartirse.
