-- Indicadores de rendimiento de la mesa de ayuda TI.
-- Consultas de solo lectura. Ejecutar en Supabase SQL Editor.
-- Alcance: todos los tickets de la base consultada.
-- Los datos sintéticos deben mantenerse en un ambiente de pruebas.

-- KPI 1: tiempo promedio de primera respuesta (horas).
-- Excluye tickets sin respuesta registrada y fechas inconsistentes.
SELECT count(*) AS tickets_totales,
 count(*) FILTER (WHERE fecha_primera_respuesta >= fecha) AS tickets_con_respuesta_valida,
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
 round(100.0*count(*) FILTER (WHERE cumple)/nullif(count(cumple),0),2) AS porcentaje_sla
FROM evaluacion;

-- KPI 3: cantidad y porcentaje de tickets por categoría, incluyendo ceros.
WITH categorias(categoria) AS (VALUES ('hardware'),('software'),('red'),('accesos'),('otro'))
SELECT c.categoria,count(t.radicado) AS cantidad,
 round(100.0*count(t.radicado)/nullif((SELECT count(*) FROM tickets),0),2) AS porcentaje
FROM categorias c LEFT JOIN tickets t ON t.categoria=c.categoria
GROUP BY c.categoria ORDER BY cantidad DESC,c.categoria;

-- KPI 4: porcentaje de tickets resueltos mediante base de conocimiento.
-- Incluye estados resuelto y cerrado; no equivale a una mera consulta de KB.
SELECT count(*) AS tickets_finalizados,
 count(*) FILTER (WHERE resuelto_con_kb) AS resueltos_con_kb,
 round(100.0*count(*) FILTER (WHERE resuelto_con_kb)/nullif(count(*),0),2) AS porcentaje_kb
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
-- KPI 4 depende de que el agente registre resuelto_con_kb correctamente.
-- No se han ejecutado estas consultas ni se presentan resultados reales.
