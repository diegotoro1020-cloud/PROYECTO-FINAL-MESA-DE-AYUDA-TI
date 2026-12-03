-- Esquema compartido: lo usan n8n, el agente y el servidor MCP.
-- Ejecutar en Supabase > SQL Editor.

create sequence if not exists radicado_seq;

create table if not exists tecnicos (
  id serial primary key,
  nombre text not null,
  especialidad text not null check (especialidad in ('hardware','software','red','accesos','otro')),
  correo text
);

create table if not exists tickets (
  radicado text primary key default ('TI-' || lpad(nextval('radicado_seq')::text, 4, '0')),
  fecha timestamptz not null default now(),
  solicitante text not null,
  area text not null,
  descripcion text not null,
  categoria text not null default 'otro' check (categoria in ('hardware','software','red','accesos','otro')),
  prioridad text not null default 'media' check (prioridad in ('alta','media','baja')),
  estado text not null default 'abierto' check (estado in ('abierto','en_progreso','escalado','resuelto','cerrado')),
  tecnico_id int references tecnicos(id),
  fecha_primera_respuesta timestamptz,
  fecha_cierre timestamptz,
  resuelto_con_kb boolean not null default false
);

create table if not exists historial_ticket (
  id serial primary key,
  radicado text not null references tickets(radicado),
  fecha timestamptz not null default now(),
  estado_anterior text,
  estado_nuevo text not null,
  nota text,
  autor text not null default 'mcp'
);

create table if not exists base_conocimiento (
  id serial primary key,
  titulo text not null,
  categoria text not null,
  palabras_clave text not null,   -- separadas por coma
  pasos text not null
);

-- Datos mínimos para probar el MCP (el rol de Datos completa los 30 tickets y las 10 soluciones)
insert into tecnicos (nombre, especialidad, correo) values
 ('Carlos Rivas','hardware','carlos@logpacifico.test'),
 ('Marta León','software','marta@logpacifico.test'),
 ('Andrés Paz','red','andres@logpacifico.test');

insert into tickets (radicado, fecha, solicitante, area, descripcion, categoria, prioridad, estado) values
 ('TI-0001','2026-11-03 08:15-05','Laura Gómez','Contabilidad','No abre el programa contable','software','alta','abierto'),
 ('TI-0002','2026-11-03 09:40-05','Pedro Ruiz','Bodega','La impresora de etiquetas no imprime','hardware','media','abierto'),
 ('TI-0003','2026-11-04 10:05-05','Ana Torres','Ventas','Olvidé mi contraseña del correo','accesos','media','escalado'),
 ('TI-0004','2026-11-04 14:30-05','Jorge Mejía','Gerencia','No hay internet en la sala de juntas','red','alta','abierto'),
 ('TI-0005','2026-11-05 07:55-05','Diana Rojas','Talento humano','Necesito instalar Zoom','software','baja','abierto');

-- Que el próximo radicado automático siga después de los de prueba
select setval('radicado_seq', (select max(substring(radicado from 4)::int) from tickets));

insert into base_conocimiento (titulo, categoria, palabras_clave, pasos) values
 ('Impresora no imprime','hardware','impresora,imprime,etiquetas,cola',
  '1. Verifique que esté encendida y con papel. 2. Apáguela 30 segundos. 3. En Windows, abra Impresoras y cancele los trabajos en cola. 4. Imprima una página de prueba.'),
 ('Instalar Zoom','software','zoom,instalar,videollamada,reunion',
  '1. Entre a zoom.us/download. 2. Descargue "Zoom Workplace". 3. Ejecute el instalador. 4. Inicie sesión con su correo corporativo.'),
 ('Sin internet en una sala','red','internet,wifi,red,conexion,sala',
  '1. Confirme si otros equipos tienen internet. 2. Olvide y vuelva a conectar la red WiFi. 3. Reinicie el equipo. 4. Si persiste, el técnico revisa el punto de acceso.');
