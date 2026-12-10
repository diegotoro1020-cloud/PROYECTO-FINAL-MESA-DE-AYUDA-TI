# Datos, calidad y documentación — Mesa de ayuda TI

**Responsable:** Diego Toro  
**Caso:** Logística Pacífico S.A.S.  
**Estado:** preparación documental y SQL; integración y ejecución pendientes.

## Aporte

| Archivo | Propósito |
|---|---|
| [01_modelo_datos.md](01_modelo_datos.md) | Modelo y relaciones |
| [02_diccionario_datos.md](02_diccionario_datos.md) | Campos y restricciones |
| [03_datos_prueba.sql](03_datos_prueba.sql) | 25 tickets adicionales para completar 30 |
| [04_base_conocimiento.sql](04_base_conocimiento.sql) | 7 soluciones adicionales para completar 10 |
| [05_indicadores.sql](05_indicadores.sql) | Cuatro KPI y controles |
| [06_matriz_pruebas.md](06_matriz_pruebas.md) | 42 casos diseñados |
| [07_resultados_pruebas.md](07_resultados_pruebas.md) | Registro pendiente de ejecución |
| [evidencias](evidencias/README.md) | Convenciones de evidencias |
| [08_guion_sustentacion.md](08_guion_sustentacion.md) | Guion provisional |

## Arquitectura prevista

Formulario/correo → n8n → radicación en Supabase → agente IA → clasificación, KB, asignación y notificaciones. MCP permite consultar y operar tickets desde Claude Desktop. SQL permite medir calidad. La conexión efectiva entre componentes debe verificarse.

## Preparación y ejecución

1. Coordinar con responsables y disponer de Supabase aislado, sin datos reales. Revisar versiones integradas y permisos.
2. En una base nueva ejecutar [schema.sql](../mcp-server/sql/schema.sql) una sola vez; aplicar complemento n8n que crea empleados y columnas correo, canal, message_id. Confirmar los cinco empleados de ejemplo activos y los tres técnicos.
3. Ejecutar 03_datos_prueba.sql. Esperar 30 tickets en una base limpia; si hay colisiones, detenerse y coordinar. No sobrescribir datos.
4. Ejecutar 04_base_conocimiento.sql. Esperar al menos diez soluciones.
5. Ejecutar 05_indicadores.sql y guardar resultados. Las consultas abarcan toda la base consultada.
6. Configurar n8n, agente y MCP con los responsables; consultar [documentación MCP](../mcp-server/README.md). Mantener credenciales fuera de GitHub.
7. Ejecutar matriz, registrar resultados, corregir defectos y repetir pruebas. Los tickets próximos a SLA dependen de la hora de carga; preparar fixtures controlados para repetir.
8. Revisar evidencias y acordar integración mediante pull request; no fusionar sin revisión.

## Definiciones

Primera respuesta: promedio en horas de fechas registradas válidas. SLA de resolución: finalizados a tiempo / (finalizados válidos + activos vencidos); activos vigentes excluidos. Categorías: conteo y proporción del total. KB: finalizados con resuelto_con_kb / total finalizados. Sin denominador, resultado NULL. Acordar definición SLA con equipo: MCP puede calcularla de manera diferente.

## Seguridad y pendientes

Escalar contraseñas sin divulgarlas; impedir cierre de prioridad alta por agente; verificar permisos, notificaciones, deduplicación y registro efectivo de primera respuesta y resolución KB. Los scripts no han sido ejecutados por el autor de esta documentación en Supabase; los datos son sintéticos y no constituyen resultados reales. No publicar secretos ni información personal. El README general del proyecto y video final requieren integración y evidencia.
