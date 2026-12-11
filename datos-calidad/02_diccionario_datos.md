# Diccionario de datos — Mesa de ayuda TI

**Responsable:** Diego Toro — Datos, calidad y documentación.

Este documento describe el esquema PostgreSQL compartido y los complementos SQL de n8n y del agente IA. PK: clave primaria; FK: clave foránea; UQ: único. «Sí» en Nulo significa que el campo admite NULL. El guion indica que no existe un valor predeterminado explícito.

## 1. tecnicos

| Campo | Tipo | Nulo | Predeterminado | Restricción y descripción |
|---|---|---|---|---|
| id | serial | No | Secuencia | PK; identificador del técnico. |
| nombre | text | No | — | Nombre del técnico. |
| especialidad | text | No | — | CHECK: hardware, software, red, accesos, otro. |
| correo | text | Sí | — | Correo del técnico para notificaciones. |

## 2. tickets

| Campo | Tipo | Nulo | Predeterminado | Restricción y descripción |
|---|---|---|---|---|
| radicado | text | No | TI- + secuencia con relleno a 4 dígitos | PK; identificador de solicitud. |
| fecha | timestamptz | No | now() | Fecha y hora de registro. |
| solicitante | text | No | — | Nombre del solicitante. |
| area | text | No | — | Área del solicitante. |
| descripcion | text | No | — | Detalle de la incidencia. |
| categoria | text | No | otro | CHECK: hardware, software, red, accesos, otro. |
| prioridad | text | No | media | CHECK: alta, media, baja. |
| estado | text | No | abierto | CHECK: abierto, en_progreso, escalado, resuelto, cerrado. |
| tecnico_id | integer | Sí | — | FK a tecnicos.id; técnico asignado. |
| fecha_primera_respuesta | timestamptz | Sí | — | Momento registrado de primera respuesta. |
| fecha_cierre | timestamptz | Sí | — | Momento registrado de resolución o cierre según la lógica MCP. |
| resuelto_con_kb | boolean | No | false | Indica resolución mediante base de conocimiento. |
| correo | text | Sí | — | Correo del solicitante; complemento n8n. |
| canal | text | Sí | — | Canal de recepción; complemento n8n. |
| message_id | text | Sí | — | Identificador del mensaje; complemento n8n, sin UNIQUE declarado. |

## 3. historial_ticket

| Campo | Tipo | Nulo | Predeterminado | Restricción y descripción |
|---|---|---|---|---|
| id | serial | No | Secuencia | PK; identificador del evento. |
| radicado | text | No | — | FK a tickets.radicado. |
| fecha | timestamptz | No | now() | Fecha y hora del evento. |
| estado_anterior | text | Sí | — | Estado previo; puede faltar en la creación. |
| estado_nuevo | text | No | — | Estado posterior; sin CHECK declarado. |
| nota | text | Sí | — | Observación del cambio. |
| autor | text | No | mcp | Autor u origen del evento. |

## 4. base_conocimiento

| Campo | Tipo | Nulo | Predeterminado | Restricción y descripción |
|---|---|---|---|---|
| id | serial | No | Secuencia | PK; identificador de solución. |
| titulo | text | No | — | Nombre de la solución. |
| categoria | text | No | — | Categoría de la solución; sin CHECK declarado. |
| palabras_clave | text | No | — | Términos separados por comas para búsqueda. |
| pasos | text | No | — | Instrucciones de solución. |

## 5. empleados (complemento n8n)

| Campo | Tipo | Nulo | Predeterminado | Restricción y descripción |
|---|---|---|---|---|
| id | serial | No | Secuencia | PK; identificador del empleado. |
| nombre | text | No | — | Nombre del empleado. |
| correo | text | No | — | UQ; correo registrado. |
| area | text | No | — | Área organizacional. |
| activo | boolean | No | true | Indica si el empleado está autorizado. |

## 6. bitacora_agente (complemento agente IA)

| Campo | Tipo | Nulo | Predeterminado | Restricción y descripción |
|---|---|---|---|---|
| id | serial | No | Secuencia | PK; identificador de decisión. |
| radicado | text | No | — | FK a tickets.radicado. |
| fecha | timestamptz | No | now() | Fecha de decisión. |
| origen | text | No | agente | CHECK: agente, respaldo. |
| modelo | text | Sí | — | Modelo utilizado. |
| categoria | text | Sí | — | Categoría registrada; sin CHECK. |
| prioridad | text | Sí | — | Prioridad registrada; sin CHECK. |
| estado | text | Sí | — | Estado registrado; sin CHECK. |
| escalado | boolean | No | false | Indica escalamiento. |
| motivo | text | Sí | — | Motivo de decisión o escalamiento. |
| confianza | numeric(3,2) | Sí | — | Confianza declarada; sin CHECK de rango. |
| solucion_kb_id | int | Sí | — | Identificador lógico de solución; sin FK. |
| herramientas | text | Sí | — | Herramientas utilizadas. |
| reglas | text | Sí | — | Reglas aplicadas. |
| salida_ia | jsonb | Sí | — | Salida original para auditoría. |
| duracion_ms | int | Sí | — | Duración en milisegundos; sin CHECK de signo. |

Índice no único idx_bitacora_radicado sobre radicado. No se garantiza una sola decisión por ticket mediante SQL. Validar confianza entre 0 y 1, duración no negativa y existencia de solucion_kb_id en aplicación.

## 7. Secuencia y reglas de negocio

La secuencia radicado_seq genera el componente numérico del radicado. El esquema usa lpad con longitud 4; debe revisarse antes de superar 9999 registros para evitar truncamiento y colisiones.

| Prioridad | SLA (horas) |
|---|---:|
| alta | 4 |
| media | 24 |
| baja | 72 |

Los SLA, el escalamiento de contraseñas y la prohibición de cierre de tickets de prioridad alta en MCP son reglas de aplicación, no restricciones SQL del esquema revisado.

## 8. Validación de calidad pendiente

- Comprobar que fecha_primera_respuesta y fecha_cierre no sean anteriores a fecha.
- Verificar que resuelto_con_kb sea actualizado cuando una solución realmente resuelva el incidente.
- Comprobar que no se dupliquen solicitudes por message_id y que el correo se normalice; UNIQUE de empleados no garantiza unicidad insensible a mayúsculas.
- NOT NULL no impide cadenas vacías; validar entradas en la aplicación.
- Verificar consistencia de categorías y estados del historial y de la base de conocimiento, que no tienen los mismos CHECK de tickets.

- Contrastar fechas y resolución automática del agente con los indicadores; revisar que salida_ia no exponga información sensible.

Estas son verificaciones propuestas, no restricciones adicionales implementadas ni resultados de pruebas.

## 9. Fuentes

- [Esquema principal](../mcp-server/sql/schema.sql).
- [Lógica MCP](../mcp-server/src/index.js).
- Complemento SQL de n8n compartido por el equipo (empleados y tres columnas adicionales de tickets).

Revisión documental del código; pendiente contrastar con la base desplegada en Supabase.

- [Esquema del agente IA (rama main)](https://github.com/diegotoro1020-cloud/PROYECTO-FINAL-MESA-DE-AYUDA-TI/blob/main/agente/schema_agente.sql).
- [Documentación del agente IA](https://github.com/diegotoro1020-cloud/PROYECTO-FINAL-MESA-DE-AYUDA-TI/blob/main/agente/README.md).
