-- 25 tickets sintéticos adicionales (TI-0006 a TI-0030).
-- Ejecutar SOLO en una base de pruebas, después del esquema principal
-- y de los complementos n8n y agente. Coordinar con el equipo antes de ejecutar.
-- Usar una base aislada, sin automatizaciones activas ni correo real.
-- El agente selecciona tickets abiertos con correo no nulo, sin técnico y sin bitácora.
-- Para preservar escenarios abiertos sin asignar, estos fixtures llevan correo NULL.
-- No insertar bitácoras ficticias ni ejecutar contra la base compartida activa.
-- Las fechas son relativas al momento de la primera carga.
-- No sobrescribe tickets existentes; aborta si un radicado pertenece a otro registro.
BEGIN;
LOCK TABLE tickets IN SHARE ROW EXCLUSIVE MODE;
CREATE TEMP TABLE datos_demo ON COMMIT DROP AS
SELECT * FROM (VALUES
  (6, 'hardware', 'alta', 'resuelto', 3, 0.5, 2, false, 'Equipo no enciende antes de reunión'),
  (7, 'hardware', 'media', 'cerrado', 30, 2, 20, true, 'Impresora de etiquetas atascada'),
  (8, 'hardware', 'baja', 'resuelto', 80, 5, 60, false, 'Teclado con teclas dañadas'),
  (9, 'hardware', 'alta', 'abierto', 3.5, NULL, NULL, false, 'Computador de despacho no enciende'),
  (10, 'hardware', 'media', 'en_progreso', 26, 2, NULL, false, 'Monitor sin imagen'),
  (11, 'software', 'alta', 'resuelto', 8, 1, 6, false, 'Aplicación contable bloqueada'),
  (12, 'software', 'media', 'resuelto', 30, 1, 5, true, 'Zoom no inicia'),
  (13, 'software', 'baja', 'cerrado', 80, 4, 48, true, 'Instalación de Zoom'),
  (14, 'software', 'media', 'abierto', 19, NULL, NULL, false, 'Error al abrir hoja de cálculo'),
  (15, 'software', 'baja', 'en_progreso', 20, 3, NULL, false, 'Actualización de navegador'),
  (16, 'red', 'alta', 'en_progreso', 3.2, 0.3, NULL, false, 'Sin internet en bodega'),
  (17, 'red', 'alta', 'abierto', 5, NULL, NULL, false, 'Caída de red en despacho'),
  (18, 'red', 'media', 'resuelto', 30, 2, 12, true, 'WiFi intermitente en sala'),
  (19, 'red', 'baja', 'cerrado', 90, 6, 75, false, 'Revisión de punto de red'),
  (20, 'red', 'media', 'abierto', 4, NULL, NULL, false, 'Conexión lenta en ventas'),
  (21, 'accesos', 'alta', 'escalado', 3.5, 0.5, NULL, false, 'Restablecimiento de contraseña urgente'),
  (22, 'accesos', 'media', 'escalado', 20, 2, NULL, false, 'Olvidé mi contraseña del correo'),
  (23, 'accesos', 'baja', 'resuelto', 80, 8, 40, false, 'Permiso de lectura de carpeta'),
  (24, 'accesos', 'media', 'resuelto', 40, 3, 30, false, 'Acceso a aplicación denegado'),
  (25, 'accesos', 'baja', 'abierto', 60, NULL, NULL, false, 'Solicitud de acceso a carpeta'),
  (26, 'otro', 'alta', 'escalado', 6, 1, NULL, false, 'Incidencia crítica sin diagnóstico'),
  (27, 'otro', 'media', 'cerrado', 30, 2, 18, false, 'Consulta sobre soporte de equipo'),
  (28, 'otro', 'baja', 'resuelto', 90, 6, 50, false, 'Orientación sobre inventario TI'),
  (29, 'otro', 'media', 'en_progreso', 10, 1, NULL, false, 'Solicitud de revisión técnica'),
  (30, 'otro', 'baja', 'abierto', 10, NULL, NULL, false, 'Consulta sobre mantenimiento preventivo')
) AS v(n,categoria,prioridad,estado,antiguedad_h,respuesta_h,cierre_h,kb,descripcion);
DO $$
BEGIN
 IF EXISTS (SELECT 1 FROM datos_demo d JOIN tickets t ON t.radicado='TI-'||lpad(d.n::text,4,'0')
 WHERE t.message_id IS DISTINCT FROM ('demo-datos-calidad-'||d.n)) THEN
   RAISE EXCEPTION 'Radicados de prueba ocupados. No se insertaron datos; coordinar otra base o rango.';
 END IF;
 IF (SELECT count(*) FROM tickets WHERE radicado IN ('TI-0001','TI-0002','TI-0003','TI-0004','TI-0005')) <> 5 THEN
   RAISE EXCEPTION 'Faltan los cinco tickets iniciales del esquema.';
 END IF;
END $$;
INSERT INTO tickets (radicado,fecha,solicitante,area,descripcion,categoria,prioridad,estado,tecnico_id,fecha_primera_respuesta,fecha_cierre,resuelto_con_kb,correo,canal,message_id)
SELECT 'TI-'||lpad(d.n::text,4,'0'),
 now()-d.antiguedad_h*interval '1 hour',
 e.nombre,e.area,d.descripcion,d.categoria,d.prioridad,d.estado,
 CASE WHEN d.estado='abierto' THEN NULL ELSE
 (SELECT id FROM tecnicos ORDER BY (especialidad=d.categoria) DESC,id LIMIT 1) END,
 now()-(d.antiguedad_h-d.respuesta_h)*interval '1 hour',
 now()-(d.antiguedad_h-d.cierre_h)*interval '1 hour',
 d.kb,CASE WHEN d.estado='abierto' THEN NULL ELSE e.correo END,CASE WHEN d.n%2=0 THEN 'formulario' ELSE 'correo' END,
 'demo-datos-calidad-'||d.n
FROM datos_demo d
CROSS JOIN LATERAL (SELECT nombre,area,correo FROM empleados WHERE activo AND correo IN ('laura.gomez@logpacifico.test','pedro.ruiz@logpacifico.test','ana.torres@logpacifico.test','jorge.mejia@logpacifico.test','diana.rojas@logpacifico.test') ORDER BY correo OFFSET ((d.n-6)%5) LIMIT 1) e
ON CONFLICT (radicado) DO NOTHING;
DO $$
BEGIN
 IF (SELECT count(*) FROM tickets WHERE message_id LIKE 'demo-datos-calidad-%') <> 25 THEN
 RAISE EXCEPTION 'Carga incompleta: verificar empleados de ejemplo activos.';
 END IF;
 IF EXISTS (SELECT 1 FROM tickets t WHERE (t.message_id LIKE 'demo-datos-calidad-%' OR t.radicado IN ('TI-0001','TI-0002','TI-0003','TI-0004','TI-0005')) AND t.estado='abierto' AND t.tecnico_id IS NULL AND t.correo IS NOT NULL AND NOT EXISTS (SELECT 1 FROM bitacora_agente b WHERE b.radicado=t.radicado)) THEN
 RAISE EXCEPTION 'Hay fixtures elegibles para el agente; usar una base aislada limpia. No se modifican registros previos.';
 END IF;
 IF EXISTS (SELECT 1 FROM tickets t JOIN bitacora_agente b ON b.radicado=t.radicado WHERE t.message_id LIKE 'demo-datos-calidad-%' OR t.radicado IN ('TI-0001','TI-0002','TI-0003','TI-0004','TI-0005')) THEN
 RAISE EXCEPTION 'Fixtures ya procesados por el agente; preparar una base aislada limpia.';
 END IF;
END $;
-- Mantener secuencia por encima de los radicados existentes.
SELECT setval('radicado_seq', greatest((SELECT last_value FROM radicado_seq),(SELECT max(substring(radicado from 4)::bigint) FROM tickets WHERE radicado ~ '^TI-[0-9]+$')));
COMMIT;
-- Verificación: 25 adicionales; 30 incluyendo los cinco originales.
SELECT categoria, prioridad, estado, count(*) AS cantidad FROM tickets
WHERE message_id LIKE 'demo-datos-calidad-%' OR radicado IN ('TI-0001','TI-0002','TI-0003','TI-0004','TI-0005')
GROUP BY categoria,prioridad,estado ORDER BY categoria,prioridad,estado;
-- Los registros son sintéticos, no evidencias de ejecución del agente.
-- No se simula historial ni se envían notificaciones. Los casos próximos
-- al SLA cambian con el tiempo; ejecutar la demostración cerca de la carga.

-- Pruebas funcionales del agente: crear solicitudes nuevas por formulario/correo
-- con empleados de prueba autorizados y correo controlado, en un entorno separado
-- o después de capturar los KPI de referencia. No usar estos fixtures como evidencia IA.
-- El correo NULL de los abiertos conserva su estado frente al selector actual;
-- no es una barrera de seguridad ni protege de invocaciones directas del agente.
