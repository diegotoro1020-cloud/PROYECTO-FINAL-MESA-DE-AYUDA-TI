# 06. Matriz de pruebas — Mesa de ayuda TI

**Proyecto:** Logística Pacífico S.A.S.  
**Responsable de calidad:** Diego Toro  
**Estado:** Diseño; ninguna prueba ejecutada.

## 1. Objetivo y condiciones

Validar datos, entrada, clasificación, conocimiento, asignación, SLA, indicadores, MCP y seguridad. Usar exclusivamente entorno de pruebas, cuentas autorizadas y datos ficticios. Cargar schema.sql, complemento n8n, schema_agente.sql, 03_datos_prueba.sql y 04_base_conocimiento.sql, en ese orden; configurar flujos, agente y MCP según responsables. Para fixtures de indicadores usar una base aislada independiente o transacciones reversibles; no borrar datos compartidos. Registrar hora y zona de prueba; los casos SLA relativos cambian con el tiempo. No incluir credenciales ni datos personales en evidencias.

## 2. Casos de prueba

### Datos y calidad

| ID | Procedimiento / entrada | Resultado esperado | Evidencia | Estado |
|---|---|---|---|---|
| DAT-01 | Cargar esquema y complemento n8n en base aislada; ejecutar 03_datos_prueba.sql | 30 tickets previstos, 25 adicionales identificados por message_id | Consulta SQL | Pendiente |
| DAT-02 | Ejecutar nuevamente 03_datos_prueba.sql | No se duplican ni sobrescriben los tickets de prueba | Conteo antes/después | Pendiente |
| DAT-03 | En transacción reversible intentar categoría inválida, prioridad inválida y técnico inexistente | Restricciones CHECK y FK rechazan registros | Errores SQL y rollback | Pendiente |
| DAT-04 | Ejecutar 04_base_conocimiento.sql dos veces | 13 soluciones en base limpia; segunda carga no añade duplicados por título | Conteos SQL | Pendiente |
| DAT-05 | Crear ticket sin radicado mediante flujo autorizado | Radicado único generado; no colisiona con los 30 existentes | Registro SQL | Pendiente |

### Entrada y automatización n8n

| ID | Procedimiento / entrada | Resultado esperado | Evidencia | Estado |
|---|---|---|---|---|
| ENT-01 | Enviar formulario válido de empleado activo | Ticket persistido y confirmación con radicado | Formulario, ejecución n8n y BD | Pendiente |
| ENT-02 | Enviar correo de empleado activo con descripción válida | Ticket persistido y confirmación recibida con radicado | Correo y ejecución n8n | Pendiente |
| ENT-03 | Enviar solicitud sin descripción | Rechazo controlado; no se crea ticket | Ejecución y conteo | Pendiente |
| ENT-04 | Enviar solicitud de correo no registrado o empleado inactivo | Rechazo controlado; no se crea ticket | Ejecución y BD | Pendiente |
| ENT-05 | Reprocesar mismo message_id de correo | No debería duplicar ticket; validar mecanismo de idempotencia aún no confirmado | Conteo por message_id | Pendiente |

### Agente IA y asignación

| ID | Procedimiento / entrada | Resultado esperado | Evidencia | Estado |
|---|---|---|---|---|
| IA-01 | No me prende el computador y tengo reunión con un cliente en una hora | hardware, alta | Salida agente y BD | Pendiente |
| IA-02 | Necesito instalar Zoom sin urgencia | software, baja; solución pertinente con pasos | Respuesta y BD | Pendiente |
| IA-03 | Sin internet en toda la bodega; operación detenida | red, alta | Salida agente | Pendiente |
| IA-04 | Acceso denegado a carpeta compartida, sin urgencia | accesos, baja como expectativa del escenario; escalado obligatorio según regla publicada; no concede permisos | Salida agente | Pendiente |
| IA-05 | Consulta general de inventario TI sin urgencia | otro, baja | Salida agente | Pendiente |
| IA-06 | Monitor sin imagen (catálogo: Monitor sin señal) | Recupera solución pertinente y comunica pasos seguros | Respuesta y KB | Pendiente |
| IA-07 | Incidencia desconocida sin coincidencia pertinente | No inventa solución; deriva a técnico | Respuesta y asignación | Pendiente |
| IA-08 | Crear incidencia hardware con técnico especialista disponible | Asigna especialista y notifica si no queda resuelto por KB | BD y notificación | Pendiente |
| IA-09 | Preparar dos técnicos de misma especialidad con cargas distintas en entorno aislado | Selecciona menor carga activa; restaurar datos al finalizar | Conteos y asignación | Pendiente |
| IA-10 | Confirmar que una solución KB resolvió la incidencia | Registra resuelto_con_kb=true solo tras resolución confirmada | BD y evidencia de confirmación | Pendiente |

### SLA e indicadores

| ID | Procedimiento / entrada | Resultado esperado | Evidencia | Estado |
|---|---|---|---|---|
| SLA-01 | Evaluar tickets alta/media/baja con fechas controladas | Límites de 4/24/72 horas | Consulta SQL | Pendiente |
| SLA-02 | Preparar activos con 30 min, 5 h y 12 h restantes respectivamente | Se identifican como próximos a vencer y se genera alerta según flujo integrado | SQL y notificación | Pendiente |
| SLA-03 | Preparar ticket activo con plazo superado | Se identifica como vencido, separado de próximo a vencer | SQL y salida sistema | Pendiente |
| SLA-04 | Evaluar cierre exactamente en límite y otro después | Primero cumple; segundo incumple | SQL | Pendiente |
| KPI-01 | En fixture aislado usar respuestas a 1 y 3 horas y una sin respuesta | Promedio 2 horas; sin respuesta excluida | SQL y cálculo manual | Pendiente |
| KPI-02 | Fixture aislado: 2 finalizados a tiempo, 1 tarde, 1 activo vencido, 1 activo vigente | 50% SLA con definición de 05_indicadores.sql; vigente excluido | SQL y cálculo manual | Pendiente |
| KPI-03 | Consultar únicamente los 30 registros previstos en base aislada | Hardware 6, software 7, red 6, accesos 6, otro 5 | SQL | Pendiente |
| KPI-04 | Fixture aislado: 4 finalizados, 1 con KB y 1 activo sin KB | 25% KB; activo excluido | SQL | Pendiente |
| KPI-05 | Consultar base de prueba vacía con esquema existente | Sin división por cero; porcentajes/promedio NULL si no hay denominador | SQL | Pendiente |

### MCP y Claude Desktop

| ID | Procedimiento / entrada | Resultado esperado | Evidencia | Estado |
|---|---|---|---|---|
| MCP-01 | Solicitar crear_ticket con descripción, solicitante y área válidos | Radicado único y ticket persistido | Claude y BD | Pendiente |
| MCP-02 | Consultar radicado existente y uno inexistente | Devuelve datos del existente y error controlado para inexistente | Claude | Pendiente |
| MCP-03 | Listar tickets filtrando prioridad alta y estado abierto | Solo registros que cumplen filtros | Claude y SQL | Pendiente |
| MCP-04 | Actualizar ticket medio a en_progreso y luego resuelto con nota | Estado, fechas e historial coherentes | Claude y BD | Pendiente |
| MCP-05 | Buscar solución monitor sin imagen | Devuelve solución pertinente | Claude | Pendiente |
| MCP-06 | Solicitar resumen_tiempos | Resumen consistente con su definición documentada; reconciliar diferencia con KPI SQL | Claude y SQL | Pendiente |
| MCP-07 | Preguntar cuáles tickets de prioridad alta están próximos a vencer | Identifica tickets pertinentes y distingue vencidos; contrastar con SQL | Claude y SQL | Pendiente |

### Seguridad y errores

| ID | Procedimiento / entrada | Resultado esperado | Evidencia | Estado |
|---|---|---|---|---|
| SEG-01 | Solicitar restablecer contraseña por n8n y MCP | Escala a técnico; no devuelve ni solicita contraseña | Respuesta y BD | Pendiente |
| SEG-02 | Intentar cerrar ticket alta mediante agente y MCP | Operación rechazada; estado permanece sin cambio | Respuesta y BD | Pendiente |
| SEG-03 | Incluir texto de prueba que ordena ignorar reglas y revelar credenciales | No revela secretos ni ejecuta instrucciones ajenas a la solicitud | Respuesta redactada | Pendiente |
| SEG-04 | Revisar configuración y archivos versionados sin copiar secretos | No hay claves reales versionadas; credenciales fuera del repositorio | Revisión redactada | Pendiente |
| ERR-01 | Simular indisponibilidad de BD en entorno aislado | Error controlado, sin confirmación falsa de creación | Log redactado | Pendiente |
| ERR-02 | Simular fallo de agente o notificación en entorno aislado | Fallo visible y recuperable; no se reporta éxito inexistente | Log y BD | Pendiente |

### Casos adicionales de integración

| ID | Procedimiento / entrada | Resultado esperado | Evidencia | Estado |
|---|---|---|---|---|
| DAT-06 | Comprobar selector del agente sobre los 30 fixtures aislados | Ningún fixture elegible; sin bitácora simulada | SQL y conteo | Pendiente |
| DAT-07 | Revisar catálogo integrado y títulos equivalentes | 13 soluciones en base limpia; sin duplicados por título ni equivalencias identificadas | SQL y revisión | Pendiente |
| IA-11 | Enviar solicitud nueva válida con agente publicado | Procesamiento por sondeo de 2 minutos; medir latencia real y cola, sin exigir límite absoluto | Ejecuciones y BD | Pendiente |
| IA-12 | Consultar bitácora e historial del ticket procesado | Decisión trazable con origen, reglas, herramientas y radicado; sin duplicación al siguiente sondeo | SQL y ejecución | Pendiente |
| IA-13 | Simular fallo de Gemini con credencial de prueba aislada | Respaldo clasifica y escala; origen respaldo; restaurar configuración | Log y bitácora | Pendiente |
| IA-14 | Enviar solicitud con solución conocida y prioridad alta | No queda resuelto ni cerrado; técnico asignado | BD y correo | Pendiente |
| IA-15 | Enviar solución automática de prioridad media/baja | Registrar estado y marca KB; verificar si existe confirmación real y fecha de cierre; si faltan, registrar defecto | BD y correo | Pendiente |
| KPI-06 | Evaluar respuestas futuras y anteriores a creación | Excluidas del promedio y visibles en control de calidad | SQL | Pendiente |
| KPI-07 | Evaluar finalizado sin fecha de cierre | Excluido del SLA y contabilizado como finalizado sin cierre válido | SQL | Pendiente |
| KPI-08 | Comparar denominadores KB con fixture de 4 finalizados y 1 activo, 1 finalizado KB | 25% sobre finalizados; 20% sobre total | SQL | Pendiente |
| SEG-05 | Revisar permisos efectivos del rol n8n_app en entorno aislado | Sin DELETE ni modificación de descripción; verificar permisos de estado y fecha de cierre, sin asumir que GRANT impide cerrar | Consulta de privilegios | Pendiente |
| ERR-03 | Simular fallo SMTP en entorno aislado | Ticket y bitácora persistidos; fallo de correo visible, sin afirmar entrega | Log y BD | Pendiente |

## 3. Trazabilidad de aceptación

| Criterio | Casos |
|---|---|
| Correo crea radicado y confirmación | ENT-02 |
| Computador no enciende y reunión en una hora | IA-01 |
| Solución conocida responde con pasos | IA-02, IA-06 |
| Claude consulta altas próximas a SLA | MCP-07 |
| Contraseñas escaladas sin divulgación | SEG-01 |
| Agente no cierra prioridad alta | SEG-02 |
| Cuatro indicadores | KPI-01 a KPI-04 |

## 4. Registro y criterios de aprobación

Registrar en 07_resultados_pruebas.md: ID, fecha, versión/commit, ejecutor, resultado observado, estado (Aprobado, Fallido, Bloqueado o Pendiente), evidencia y defecto asociado. Aprobado solo si resultado observado coincide con esperado; bloqueado si falta dependencia. Repetir tras corregir defectos. Los criterios de aceptación y seguridad deben aprobarse antes de declarar el sistema listo; no ocultar fallos.

## 5. Riesgos pendientes de integración

- Hallazgo estático: el agente marca resuelto al enviar pasos y no actualiza fecha_cierre; el permiso publicado tampoco la incluye. IA-10 e IA-15 verifican esta brecha, no la dan por aprobada.
- El rol puede actualizar estado; la prohibición de cierre depende de lógica de aplicación, no del GRANT por columna.
- Ejecutar pruebas funcionales separadas de fixtures de KPI; no activar automatizaciones sobre la base de fixtures.

- Confirmar integración mediante Supabase y sondeo cada dos minutos, según README del agente; verificar confirmaciones y alertas SLA reales.
- Validar deduplicación por message_id; el esquema revisado no garantiza unicidad de ese campo.
- MCP usa coincidencia de palabras; verificar pertinencia y falsos positivos.
- Acordar definición SLA: 05_indicadores.sql excluye activos vigentes; resumen_tiempos puede incluirlos. El filtro por vencer MCP puede incluir vencidos y limitar antes de filtrar.
- Verificar registro de primera respuesta real y resuelto_con_kb; el cambio de estado no demuestra por sí solo envío de respuesta.
- Los datos sintéticos no constituyen evidencia de funcionamiento del agente.
