-- =============================================================
--  Mesa de ayuda TI · Pieza 2 (Agente de IA)
--
--  Ejecutar en Supabase > SQL Editor DESPUÉS de:
--    1. mcp-server/sql/schema.sql             (esquema compartido)
--    2. automatizacion/schema_automatizacion.sql
--  Solo AGREGA cosas. Se puede correr varias veces sin problema.
-- =============================================================

-- 1. Bitácora de decisiones del agente (requisito de la rúbrica).
--    Una fila por cada ticket que el agente procesa.
create table if not exists bitacora_agente (
  id              serial primary key,
  radicado        text not null references tickets(radicado),
  fecha           timestamptz not null default now(),
  origen          text not null default 'agente'
                    check (origen in ('agente', 'respaldo')),  -- respaldo = la IA falló y decidieron las reglas
  modelo          text,
  categoria       text,
  prioridad       text,
  estado          text,
  escalado        boolean not null default false,
  motivo          text,
  confianza       numeric(3,2),
  solucion_kb_id  int,
  herramientas    text,         -- herramientas que usó el agente
  reglas          text,         -- reglas de seguridad del código que se aplicaron
  salida_ia       jsonb,        -- respuesta original de la IA, para auditar
  duracion_ms     int
);

create index if not exists idx_bitacora_radicado on bitacora_agente (radicado);

-- 2. Base de conocimiento: completar hasta 10 soluciones (el caso pide mínimo 10).
--    Solo inserta las que no existan (compara por título).
insert into base_conocimiento (titulo, categoria, palabras_clave, pasos)
select v.titulo, v.categoria, v.palabras_clave, v.pasos
from (values
  ('Computador no enciende', 'hardware',
   'prende,enciende,arranca,computador,pc,portatil,pantalla negra',
   '1. Revise que el cable de poder esté bien conectado al equipo y a la toma. 2. Pruebe otra toma de corriente. 3. Si es portátil, conecte el cargador y espere 5 minutos. 4. Mantenga presionado el botón de encendido 15 segundos y vuelva a intentar.'),
  ('Computador muy lento', 'software',
   'lento,demora,congela,pegado,tarda,bloquea',
   '1. Guarde su trabajo y reinicie el equipo. 2. Cierre las pestañas y programas que no esté usando. 3. Abra el Administrador de tareas (Ctrl+Shift+Esc) y revise qué programa usa más memoria. 4. Si sigue lento, el técnico revisa el disco y las actualizaciones.'),
  ('Outlook no recibe o no envía correos', 'software',
   'outlook,correo,no llegan,bandeja,sincroniza,enviar,recibir',
   '1. Revise que tenga internet abriendo una página web. 2. En Outlook, pestaña Enviar y recibir, haga clic en Enviar y recibir todas las carpetas. 3. Cierre Outlook por completo y ábralo de nuevo. 4. Revise la carpeta de correo no deseado.'),
  ('VPN no conecta', 'red',
   'vpn,remoto,conexion remota,casa,trabajo en casa',
   '1. Confirme que tiene internet sin la VPN. 2. Cierre el programa de VPN y ábralo de nuevo. 3. Reinicie el equipo. 4. Si aparece un error de usuario o clave, no la escriba en el ticket: un técnico lo contactará.'),
  ('Monitor sin señal', 'hardware',
   'monitor,sin senal,no signal,pantalla,segunda pantalla,hdmi',
   '1. Revise que el monitor esté encendido (luz del botón). 2. Desconecte y vuelva a conectar el cable HDMI o DisplayPort en ambos extremos. 3. En Windows presione Windows + P y elija Duplicar o Extender. 4. Pruebe con otro cable si tiene uno disponible.'),
  ('Teclado o mouse no responde', 'hardware',
   'teclado,mouse,raton,no responde,no escribe,inalambrico',
   '1. Desconecte y vuelva a conectar el teclado o mouse en otro puerto USB. 2. Si es inalámbrico, cambie las pilas y revise que el receptor USB esté conectado. 3. Reinicie el equipo.'),
  ('Office pide activación o licencia', 'software',
   'office,word,excel,licencia,activar,activacion,producto sin licencia',
   '1. Cierre todos los programas de Office. 2. Abra Word, vaya a Archivo > Cuenta y revise con qué cuenta inició sesión: debe ser la corporativa. 3. Haga clic en Actualizar licencia. 4. Si sigue el aviso, el técnico revisa la licencia asignada.')
) as v(titulo, categoria, palabras_clave, pasos)
where not exists (select 1 from base_conocimiento b where b.titulo = v.titulo);

-- 3. Permisos mínimos para el usuario de n8n (n8n_app, creado en la pieza 1).
--    El agente LEE la base de conocimiento, los técnicos y los tickets.
--    Solo ESCRIBE: la clasificación del ticket, el historial y la bitácora.
--    No puede borrar nada ni cambiar el texto del ticket.
grant select on base_conocimiento to n8n_app;
grant select on tecnicos to n8n_app;
grant update (categoria, prioridad, estado, tecnico_id, resuelto_con_kb, fecha_primera_respuesta)
  on tickets to n8n_app;
grant select, insert on historial_ticket to n8n_app;
grant usage on sequence historial_ticket_id_seq to n8n_app;
grant select, insert on bitacora_agente to n8n_app;
grant usage on sequence bitacora_agente_id_seq to n8n_app;

-- 4. Para la demo: pongan correos reales de ustedes en los técnicos, así les
--    llega la notificación de ticket asignado (quiten los dos guiones).
-- update tecnicos set correo = 'correo.integrante1@gmail.com' where nombre = 'Carlos Rivas';
-- update tecnicos set correo = 'correo.integrante2@gmail.com' where nombre = 'Marta León';
-- update tecnicos set correo = 'correo.integrante3@gmail.com' where nombre = 'Andrés Paz';
