-- =============================================================
--  Mesa de ayuda TI · Complemento para la pieza 1 (n8n)
--
--  Ejecutar en Supabase > SQL Editor DESPUÉS de mcp-server/sql/schema.sql
--  (el esquema compartido de Maribel). No borra ni cambia nada de ese
--  esquema: solo AGREGA lo que necesita el flujo de entrada.
--  Se puede correr varias veces sin problema.
-- =============================================================

-- 1. Empleados autorizados para abrir tickets.
--    El flujo solo crea tickets para correos que estén aquí y activos.
create table if not exists empleados (
  id      serial primary key,
  nombre  text not null,
  correo  text not null unique,
  area    text not null,
  activo  boolean not null default true
);

-- 2. Columnas nuevas en tickets (opcionales: los tickets creados
--    desde el MCP pueden dejarlas vacías).
alter table tickets add column if not exists correo     text;
alter table tickets add column if not exists canal      text;
alter table tickets add column if not exists message_id text;

-- 3. Empleados de prueba (ficticios, mismos nombres de los tickets de muestra).
insert into empleados (nombre, correo, area) values
  ('Laura Gómez', 'laura.gomez@logpacifico.test', 'Contabilidad'),
  ('Pedro Ruiz',  'pedro.ruiz@logpacifico.test',  'Bodega'),
  ('Ana Torres',  'ana.torres@logpacifico.test',  'Ventas'),
  ('Jorge Mejía', 'jorge.mejia@logpacifico.test', 'Gerencia'),
  ('Diana Rojas', 'diana.rojas@logpacifico.test', 'Talento humano')
on conflict (correo) do nothing;

-- 4. Para la demo: agreguen los correos reales de los 4 integrantes
--    (quiten los dos guiones del inicio de cada línea y cambien los datos).
-- insert into empleados (nombre, correo, area) values
--   ('Tu Nombre', 'tucorreo@gmail.com', 'TI')
-- on conflict (correo) do nothing;

-- 5. Usuario propio para n8n con permisos mínimos (seguridad).
--    n8n NO usa el usuario "postgres": solo puede leer empleados y
--    crear/leer tickets. No puede borrar, modificar ni ver otras tablas.
--    Cambien CLAVE_SEGURA por una clave real ANTES de correrlo y
--    nunca la suban al repositorio. En n8n el usuario es:
--    n8n_app.<referencia-del-proyecto>
-- create role n8n_app with login password 'CLAVE_SEGURA';
-- grant usage on schema public to n8n_app;
-- grant select on empleados to n8n_app;
-- grant select, insert on tickets to n8n_app;
-- grant usage on sequence radicado_seq to n8n_app;
