-- Complemento de las tres soluciones de schema.sql.
-- Ejecutar en Supabase de pruebas después del esquema principal.
-- No modifica soluciones existentes ni concede permisos.
BEGIN;
LOCK TABLE base_conocimiento IN SHARE ROW EXCLUSIVE MODE;
INSERT INTO base_conocimiento (titulo,categoria,palabras_clave,pasos)
SELECT v.titulo,v.categoria,v.palabras_clave,v.pasos
FROM (VALUES
('Computador no enciende','hardware','computador,equipo,enciende,alimentacion,energia','1. Compruebe que el cable de alimentación esté conectado y que la toma funcione. 2. En un portátil, conecte el cargador autorizado. 3. Intente encender el equipo. 4. Si no responde, escale a soporte; no abra el equipo. Si hay olor a quemado, desconecte si es seguro y avise al técnico.'),
('Monitor sin imagen','hardware','monitor,pantalla,imagen,video,hdmi','1. Compruebe que el monitor esté encendido. 2. Revise las conexiones externas de video y alimentación. 3. Seleccione la entrada de video correcta. 4. Si persiste, solicite revisión técnica.'),
('Computador lento','software','lentitud,lento,rendimiento,memoria,procesos','1. Guarde el trabajo. 2. Cierre aplicaciones que no utilice. 3. Revise el uso de recursos en el Administrador de tareas sin finalizar procesos desconocidos. 4. Reinicie si es posible. 5. Si persiste, contacte a soporte.'),
('Aplicación que no responde','software','aplicacion,bloqueada,congelada,responde,programa','1. Espere unos minutos y guarde el trabajo si la aplicación responde. 2. Cierre y vuelva a abrir la aplicación; tenga presente que podría perder cambios no guardados. 3. Registre el mensaje de error. 4. Si persiste, escale a soporte.'),
('Problemas de conexión WiFi','red','wifi,inalambrica,intermitente,desconexion,senal','1. Verifique que el WiFi esté habilitado y el modo avión desactivado. 2. Compruebe que esté conectado a la red corporativa autorizada. 3. Desconecte y reconecte el WiFi. 4. Compruebe si otros equipos presentan el problema. 5. Si persiste, escale a soporte sin modificar equipos de red.'),
('Acceso denegado a carpeta compartida','accesos','carpeta,compartida,denegado,permisos,lectura','1. Verifique la ruta de la carpeta y la conexión corporativa. 2. Confirme que utiliza su cuenta corporativa. 3. Registre el mensaje de acceso denegado. 4. Solicite al técnico validar los permisos con el responsable del recurso. No cambie permisos ni utilice cuentas ajenas.'),
('Problemas de sincronización del correo','software','correo,sincronizacion,outlook,bandeja,mensajes','1. Compruebe la conexión a internet. 2. Verifique que el cliente de correo no esté en modo sin conexión. 3. Actualice la bandeja y reinicie la aplicación. 4. Si persiste, registre el error y contacte a soporte. Si requiere recuperar credenciales, escale al técnico.')
) AS v(titulo,categoria,palabras_clave,pasos)
WHERE NOT EXISTS (
 SELECT 1 FROM base_conocimiento b WHERE lower(trim(b.titulo))=lower(trim(v.titulo))
);
COMMIT;

-- Verificar cantidad y distribución; se esperan al menos 10 soluciones
-- si las tres originales están presentes.
SELECT count(*) AS total_soluciones FROM base_conocimiento;
SELECT categoria,count(*) AS cantidad FROM base_conocimiento GROUP BY categoria ORDER BY categoria;
SELECT id,titulo,categoria,palabras_clave FROM base_conocimiento ORDER BY id;

-- Seguridad: las solicitudes de contraseña se escalan siempre.
-- Las soluciones son material de prueba, no resultados de ejecución.
-- La búsqueda MCP usa coincidencias de palabras; validar relevancia y
-- prioridad de escalamiento antes de enviar respuestas automáticas.
