-- Complemento integrado de la base de conocimiento.
-- Orden obligatorio: schema.sql, schema_automatizacion.sql, schema_agente.sql, este archivo.
-- Ejecutar en ambiente de pruebas aislado y con autorización.
-- Conserva las diez soluciones del esquema principal y agente, y agrega tres.
-- No modifica ni elimina soluciones existentes ni concede permisos.
-- Si se ejecutó una versión anterior, detectar títulos equivalentes y detenerse
-- para revisión manual: no borrar IDs potencialmente usados por bitacora_agente.
BEGIN;
LOCK TABLE base_conocimiento IN SHARE ROW EXCLUSIVE MODE;
DO $$
BEGIN
 IF EXISTS (SELECT 1 FROM (VALUES
 ('Impresora no imprime'),('Instalar Zoom'),('Sin internet en una sala'),
 ('Computador no enciende'),('Computador muy lento'),('Outlook no recibe o no envía correos'),
 ('VPN no conecta'),('Monitor sin señal'),('Teclado o mouse no responde'),('Office pide activación o licencia')
 ) v(titulo) WHERE NOT EXISTS (SELECT 1 FROM base_conocimiento b WHERE lower(trim(b.titulo))=lower(trim(v.titulo))) THEN
 RAISE EXCEPTION 'Faltan soluciones originales o del agente. Revisar orden de ejecución.';
 END IF;
 IF EXISTS (SELECT 1 FROM base_conocimiento WHERE lower(trim(titulo)) IN
 ('monitor sin imagen','computador lento','problemas de sincronización del correo')) THEN
 RAISE EXCEPTION 'Existen títulos equivalentes de la versión anterior. Coordinar revisión sin eliminar referencias.';
 END IF;
 IF EXISTS (SELECT 1 FROM base_conocimiento GROUP BY lower(trim(titulo)) HAVING count(*)>1) THEN
 RAISE EXCEPTION 'Existen títulos duplicados. Revisar antes de continuar.';
 END IF;
END $$;
INSERT INTO base_conocimiento (titulo,categoria,palabras_clave,pasos)
SELECT v.titulo,v.categoria,v.palabras_clave,v.pasos
FROM (VALUES
('Aplicación que no responde','software','aplicacion,bloqueada,congelada,responde,programa','1. Espere unos minutos y guarde el trabajo si la aplicación responde. 2. Cierre y vuelva a abrir la aplicación; tenga presente que podría perder cambios no guardados. 3. Registre el mensaje de error. 4. Si persiste, escale a soporte.'),
('Problemas de conexión WiFi','red','wifi,inalambrica,intermitente,desconexion,senal','1. Verifique que el WiFi esté habilitado y el modo avión desactivado. 2. Compruebe que esté conectado a la red corporativa autorizada. 3. Desconecte y reconecte el WiFi. 4. Compruebe si otros equipos presentan el problema. 5. Si persiste, escale a soporte sin modificar equipos de red.'),
('Acceso denegado a carpeta compartida','accesos','carpeta,compartida,denegado,permisos,lectura','1. Verifique la ruta de la carpeta y la conexión corporativa. 2. Confirme que utiliza su cuenta corporativa. 3. Registre el mensaje de acceso denegado. 4. Solicite al técnico validar los permisos con el responsable del recurso. No cambie permisos ni utilice cuentas ajenas.')
) AS v(titulo,categoria,palabras_clave,pasos)
WHERE NOT EXISTS (SELECT 1 FROM base_conocimiento b WHERE lower(trim(b.titulo))=lower(trim(v.titulo)));
COMMIT;
-- En base limpia: 13 soluciones (hardware 4, software 5, red 3, accesos 1).
-- WiFi intermitente de un equipo complementa la incidencia de una sala;
-- aplicación bloqueada complementa lentitud general del equipo.
-- La solución de carpeta es referencia para el técnico: el agente escala accesos.
-- Validar relevancia de búsqueda, escalamiento y ausencia de duplicados semánticos.
SELECT count(*) AS total_soluciones FROM base_conocimiento;
SELECT categoria,count(*) AS cantidad FROM base_conocimiento GROUP BY categoria ORDER BY categoria;
SELECT id,titulo,categoria,palabras_clave FROM base_conocimiento ORDER BY id;
-- No constituye evidencia de ejecución ni de resolución real.
