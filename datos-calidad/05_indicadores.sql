-- Indicadores de rendimiento de la mesa de ayuda TI.
-- Consultas de solo lectura. Ejecutar en Supabase SQL Editor.
-- Alcance: todos los tickets de la base consultada.
-- Los datos sintéticos deben mantenerse en un ambiente de pruebas.

-- KPI 1: tiempo promedio de primera respuesta (horas).
-- Excluye tickets sin respuesta registrada y fechas inconsistentes.
SELECT count(*) AS tickets_totales,
 count(*) FILTER (WHERE fecha_primera_respuesta >= fecha AND fecha_primera_respuesta <= now()) AS tickets_con_respuesta_valida,
 round(avg(extract(epoch FROM (fecha_primera_respuesta-fecha))/3600)
 FILTER (WHERE fecha_primera_respuesta >= fecha),2) AS promedio_horas
FROM tickets;

-- KPI 2: cumplimiento SLA de resolución.
-- Se consideran tickets finalizados con fecha válida y activos vencidos.
-- Activos dentro del plazo y finalizados sin fecha válida se excluyen.
-- Se muestran aparte los excluidos para transparencia.
WITH tiempos AS (
 SELECT *, fecha + CASE prioridad WHEN 'alta' THEN interval '4 hours'
 WHEN 'media' THEN interval '24 hours' WHEN 'baja' THEN interval '72 hours' END AS limite
 FROM tickets
), evaluacion AS (
 SELECT *, CASE
 WHEN estado IN ('resuelto','cerrado') AND fecha_cierre >= fecha AND fecha_cierre <= now()
 THEN fecha_cierre <= limite
 WHEN estado IN ('abierto','en_progreso','escalado') AND now()>limite THEN false
 ELSE NULL END AS cumple
 FROM tiempos
)
SELECT count(*) AS total_tickets,
 count(cumple) AS evaluados,
 count(*) FILTER (WHERE cumple) AS a_tiempo,
 count(*) FILTER (WHERE cumple=false) AS fuera_de_tiempo,
 count(*) FILTER (WHERE cumple IS NULL) AS no_evaluados,
 count(*) FILTER (WHERE estado IN ('resuelto','cerrado') AND (fecha_cierre IS NULL OR fecha_cierre<fecha OR fecha_cierre>now())) AS finalizados_sin_cierre_valido,
 count(*) FILTER (WHERE estado IN ('abierto','en_progreso','escalado') AND now()<=limite) AS activos_en_plazo,
 round(100.0*count(*) FILTER (WHERE cumple)/nullif(count(cumple),0),2) AS porcentaje_sla
FROM evaluacion;

-- KPI 3: cantidad y porcentaje de tickets por categoría, incluyendo ceros.
WITH categorias(categoria) AS (VALUES ('hardware'),('software'),('red'),('accesos'),('otro'))
SELECT c.categoria,count(t.radicado) AS cantidad,
 round(100.0*count(t.radicado)/nullif((SELECT count(*) FROM tickets),0),2) AS porcentaje
FROM categorias c LEFT JOIN tickets t ON t.categoria=c.categoria
GROUP BY c.categoria ORDER BY cantidad DESC,c.categoria;

-- KPI 4: porcentaje de tickets resueltos mediante base de conocimiento.
-- Incluye estados resuelto y cerrado; mide la marca registrada por el sistema.
-- El agente puede marcar resuelto al enviar pasos, sin confirmación del usuario.
-- No existe un campo de confirmación independiente en el esquema publicado.
SELECT count(*) AS tickets_finalizados,
 count(*) FILTER (WHERE resuelto_con_kb) AS resueltos_con_kb,
 round(100.0*count(*) FILTER (WHERE resuelto_con_kb)/nullif(count(*),0),2) AS porcentaje_kb_registrado
FROM tickets WHERE estado IN ('resuelto','cerrado');

-- Control complementario: activos próximos a vencer (último 25% del SLA)
-- y vencidos, separados para evitar confundir ambos estados.
WITH tiempos AS (
 SELECT radicado,categoria,prioridad,estado,fecha,
 CASE prioridad WHEN 'alta' THEN interval '4 hours'
 WHEN 'media' THEN interval '24 hours' WHEN 'baja' THEN interval '72 hours' END AS sla
 FROM tickets WHERE estado IN ('abierto','en_progreso','escalado')
)
SELECT radicado,categoria,prioridad,estado,fecha+sla AS fecha_limite,
 round(extract(epoch FROM (fecha+sla-now()))/3600,2) AS horas_restantes,
 CASE WHEN now()>fecha+sla THEN 'vencido' ELSE 'por_vencer' END AS alerta
FROM tiempos WHERE now()>=fecha+sla*0.75 ORDER BY fecha_limite;

-- Control de calidad de campos necesarios para los indicadores.
SELECT radicado,estado,fecha,fecha_primera_respuesta,fecha_cierre,resuelto_con_kb
FROM tickets WHERE fecha_primera_respuesta<fecha OR fecha_primera_respuesta>now()
 OR fecha_cierre<fecha OR fecha_cierre>now()
 OR (estado IN ('resuelto','cerrado') AND fecha_cierre IS NULL)
 OR (estado IN ('abierto','en_progreso','escalado') AND resuelto_con_kb)
 OR (fecha_primera_respuesta>fecha_cierre);

-- Notas:
-- NULL en un porcentaje o promedio significa que no hay denominador válido.
-- KPI 1 usa el momento registrado, no verifica envío efectivo de una respuesta.
-- KPI 2 adopta cumplimiento de resolución y contabiliza activos vencidos como
-- incumplidos; acordar esta definición con el equipo. resumen_tiempos del MCP
-- puede diferir porque incluye activos dentro de plazo.
-- KPI 4 mide resolución registrada, no confirmada por el usuario.
-- Acordar denominador con el equipo: README del agente usa todos los tickets;
-- este KPI usa finalizados, y la consulta complementaria muestra ambos.
-- No se han ejecutado estas consultas ni se presentan resultados reales.

-- Auditoría complementaria: requiere schema_agente.sql.
-- 1. Cobertura y origen de decisiones; contar eventos y tickets por separado.
SELECT origen,count(*) AS decisiones,count(DISTINCT radicado) AS tickets_distintos,
 round(avg(duracion_ms) FILTER (WHERE duracion_ms>=0),2) AS promedio_ms,
 count(*) FILTER (WHERE escalado) AS decisiones_escaladas
FROM bitacora_agente GROUP BY origen ORDER BY origen;

-- 2. Comparar denominadores KB y distinguir resolución automática registrada.
WITH ultima AS (
 SELECT DISTINCT ON (radicado) radicado,estado,solucion_kb_id
 FROM bitacora_agente ORDER BY radicado,fecha DESC,id DESC
)
SELECT count(*) AS total_tickets,
 count(*) FILTER (WHERE t.estado IN ('resuelto','cerrado')) AS finalizados,
 count(*) FILTER (WHERE t.estado IN ('resuelto','cerrado') AND t.resuelto_con_kb) AS finalizados_kb,
 count(*) FILTER (WHERE t.resuelto_con_kb AND t.estado IN ('resuelto','cerrado') AND u.estado='resuelto' AND u.solucion_kb_id IS NOT NULL) AS finalizados_kb_con_ultima_decision_resuelta,
 round(100.0*count(*) FILTER (WHERE t.resuelto_con_kb)/nullif(count(*),0),2) AS porcentaje_marca_kb_sobre_total
FROM tickets t LEFT JOIN ultima u USING (radicado);

-- 3. Hallazgos: no inventar fecha de cierre a partir de la bitácora.
SELECT t.radicado,t.estado,t.prioridad,t.fecha_primera_respuesta,t.fecha_cierre,
 b.fecha AS fecha_decision,b.origen,b.solucion_kb_id
FROM tickets t JOIN LATERAL (
 SELECT fecha,origen,solucion_kb_id,estado FROM bitacora_agente
 WHERE radicado=t.radicado ORDER BY fecha DESC,id DESC LIMIT 1
) b ON true
WHERE (t.estado IN ('resuelto','cerrado') AND (t.fecha_cierre IS NULL OR t.fecha_cierre<t.fecha OR t.fecha_cierre>now()))
 OR (t.resuelto_con_kb AND b.estado='resuelto' AND b.solucion_kb_id IS NULL)
 OR (t.prioridad='alta' AND b.estado IN ('resuelto','cerrado'))
ORDER BY t.radicado;

-- 4. Calidad de bitácora: anomalías a revisar, no resultados de prueba.
SELECT b.id,b.radicado,b.origen,b.confianza,b.duracion_ms,b.solucion_kb_id
FROM bitacora_agente b LEFT JOIN base_conocimiento k ON k.id=b.solucion_kb_id
WHERE b.confianza NOT BETWEEN 0 AND 1 OR b.duracion_ms<0
 OR (b.solucion_kb_id IS NOT NULL AND k.id IS NULL);
SELECT radicado,count(*) AS decisiones FROM bitacora_agente
GROUP BY radicado HAVING count(*)>1;

-- Hallazgo estático: Guardar decisión del agente no actualiza fecha_cierre
-- y solo registra primera respuesta para resueltos. El GRANT tampoco incluye
-- fecha_cierre. Coordinar corrección con responsable y verificar envío real.
-- No modificar permisos ni rellenar fechas históricas sin evidencia.
