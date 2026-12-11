# Modelo de datos — Mesa de ayuda de TI

**Caso 1:** Logística Pacífico S.A.S.  
**Responsable:** Datos, calidad y documentación — Diego Toro.

## 1. Objetivo

Documentar la estructura compartida de PostgreSQL en Supabase que permite registrar solicitudes, asignar técnicos, conservar la trazabilidad y calcular indicadores de atención. El modelo se basa en `mcp-server/sql/schema.sql` y los complementos SQL de entrada de n8n y del agente IA.

## 2. Entidades

| Tabla | Clave primaria | Propósito |
|---|---|---|
| empleados | id | Identificar empleados autorizados por correo y estado activo. |
| tecnicos | id | Registrar técnicos y especialidades. |
| tickets | radicado | Almacenar solicitudes, clasificación, asignación, estado y tiempos. |
| historial_ticket | id | Conservar cambios de estado, notas, fechas y autores. |
| base_conocimiento | id | Almacenar soluciones, categorías, palabras clave y pasos. |
| bitacora_agente | id | Auditar decisiones, reglas, herramientas y duración del agente. |

## 3. Diagrama entidad-relación

```mermaid
erDiagram
    TECNICOS o|--o{ TICKETS : atiende
    TICKETS ||--o{ HISTORIAL_TICKET : registra
    TICKETS ||--o{ BITACORA_AGENTE : audita
    BITACORA_AGENTE {
        serial id PK
        text radicado FK
        timestamptz fecha
        text origen
        text modelo
        text categoria
        text prioridad
        text estado
        boolean escalado
        text motivo
        numeric confianza
        int solucion_kb_id
        text herramientas
        text reglas
        jsonb salida_ia
        int duracion_ms
    }
    EMPLEADOS {
        int id PK
        text nombre
        text correo UK
        text area
        boolean activo
    }
    TECNICOS {
        int id PK
        text nombre
        text especialidad
        text correo
    }
    TICKETS {
        text radicado PK
        timestamptz fecha
        text solicitante
        text area
        text descripcion
        text categoria
        text prioridad
        text estado
        int tecnico_id FK
        timestamptz fecha_primera_respuesta
        timestamptz fecha_cierre
        boolean resuelto_con_kb
        text correo
        text canal
        text message_id
    }
    HISTORIAL_TICKET {
        int id PK
        text radicado FK
        timestamptz fecha
        text estado_anterior
        text estado_nuevo
        text nota
        text autor
    }
    BASE_CONOCIMIENTO {
        int id PK
        text titulo
        text categoria
        text palabras_clave
        text pasos
    }
```

## 4. Relaciones e integridad

- Un técnico puede atender cero o varios tickets; un ticket puede estar sin asignar o tener un técnico.
- Un ticket puede tener cero o varios registros de historial; cada registro pertenece a un ticket existente.
- La autorización de empleados se realiza mediante la consulta del correo activo en n8n. No existe una clave foránea entre empleados y tickets.
- La base de conocimiento se consulta mediante palabras clave; no existe una clave foránea entre soluciones y tickets. El campo booleano resuelto_con_kb permite registrar si se utilizó una solución para resolver el ticket.
- Las columnas correo, canal y message_id pertenecen al complemento de n8n y son opcionales.
- El radicado se genera mediante la secuencia radicado_seq y el formato TI-0001.

- Cada decisión de bitacora_agente pertenece a un ticket; el esquema permite varias decisiones por radicado (índice no único).
- solucion_kb_id referencia lógicamente una solución, sin FK declarada. La bitácora registra origen agente/respaldo, confianza, reglas y salida JSON.

## 5. Reglas del negocio

| Prioridad | SLA |
|---|---:|
| alta | 4 horas |
| media | 24 horas |
| baja | 72 horas |

Categorías de tickets: hardware, software, red, accesos y otro.

Estados: abierto, en_progreso, escalado, resuelto y cerrado.

Las solicitudes de contraseña deben escalarse a un técnico sin revelar claves. El servidor MCP no permite cerrar tickets de prioridad alta. Estas reglas corresponden a la lógica de aplicación, no a restricciones de cierre o escalamiento del esquema SQL.

## 6. Soporte de indicadores

| Indicador | Campos |
|---|---|
| Tiempo promedio de primera respuesta | fecha, fecha_primera_respuesta |
| Cumplimiento del SLA | fecha, fecha_cierre, prioridad, estado |
| Tickets por categoría | categoria |
| Porcentaje resuelto con base de conocimiento | resuelto_con_kb, estado |

## 7. Observaciones de calidad

- Verificar que el agente y n8n registren las fechas y el uso de la base de conocimiento de manera consistente.
- Verificar el tratamiento de mensajes duplicados: message_id no tiene restricción UNIQUE en el complemento revisado.
- Verificar la asignación de técnicos y el registro de historial en todos los canales.
- El esquema principal incluye cinco tickets y tres soluciones de ejemplo; la meta es completar 30 tickets y 10 soluciones.
- La revisión es estática. No certifica que las tablas estén desplegadas ni que las pruebas hayan sido ejecutadas.

- El agente documenta procesamiento cada dos minutos; aislar los datos sintéticos de su ejecución automática.
- El agente documenta resolución automática con KB para prioridad media/baja; validar confirmación real, fecha_cierre y primera respuesta antes de interpretar KPI.

## 8. Fuentes internas

- [Esquema SQL principal](../mcp-server/sql/schema.sql).
- [Servidor MCP](../mcp-server/src/index.js).
- Complemento SQL de la pieza 1 de n8n compartido por el equipo.

- [Esquema del agente IA (rama main)](https://github.com/diegotoro1020-cloud/PROYECTO-FINAL-MESA-DE-AYUDA-TI/blob/main/agente/schema_agente.sql).
- [Documentación del agente IA](https://github.com/diegotoro1020-cloud/PROYECTO-FINAL-MESA-DE-AYUDA-TI/blob/main/agente/README.md).
