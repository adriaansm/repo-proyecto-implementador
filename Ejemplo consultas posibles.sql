-- =====================================================================
-- 4. CONSULTAS DE EJEMPLO
-- =====================================================================

-- ---------------------------------------------------------------------
-- 4.1 Consultas básicas (SELECT, WHERE, ORDER BY)
-- ---------------------------------------------------------------------

-- C1. Listado de todos los clientes ordenado por nombre
SELECT id_cliente, nombre_completo, telefono, correo
FROM cliente
ORDER BY nombre_completo;

-- C2. Solicitudes finalizadas de mayor a menor monto
SELECT numero, fecha_creacion, descripcion, monto_total
FROM solicitud
WHERE estado = 'finalizada'
ORDER BY monto_total DESC;

-- C3. Domiciliarios activos que se mueven en motocicleta
SELECT id_domiciliario, nombre_completo, telefono
FROM domiciliario
WHERE estado = 'activo'
  AND medio_transporte = 'motocicleta';

-- C4. Establecimientos que no tienen correo registrado
SELECT id_establecimiento, nombre_comercial, telefono
FROM establecimiento_aliado
WHERE correo IS NULL;

-- C5. Solicitudes creadas entre el 22 y el 26 de noviembre de 2026
SELECT numero, fecha_creacion, estado
FROM solicitud
WHERE fecha_creacion BETWEEN '2026-11-22 00:00:00' AND '2026-11-26 23:59:59';

-- ---------------------------------------------------------------------
-- 4.2 Consultas con JOIN
-- ---------------------------------------------------------------------

-- C6. Cada solicitud con el nombre del cliente y del domiciliario
--     (LEFT JOIN para incluir las que aún no tienen domiciliario)
SELECT s.numero,
       c.nombre_completo                          AS cliente,
       COALESCE(d.nombre_completo, 'Sin asignar') AS domiciliario,
       s.estado
FROM solicitud s
JOIN      cliente      c ON c.id_cliente      = s.id_cliente
LEFT JOIN domiciliario d ON d.id_domiciliario = s.id_domiciliario
ORDER BY s.numero;

-- C7. Establecimientos con su barrio y comuna
SELECT e.nombre_comercial, e.tipo, b.nombre AS barrio, co.nombre AS comuna
FROM establecimiento_aliado e
JOIN barrio b  ON b.id_barrio  = e.id_barrio
JOIN comuna co ON co.id_comuna = b.id_comuna
ORDER BY co.id_comuna, b.nombre;

-- C8. Origen de cada solicitud: establecimiento aliado o recogida externa
SELECT s.numero,
       CASE
           WHEN s.id_establecimiento IS NOT NULL THEN e.nombre_comercial
           ELSE CONCAT('Externa: ', s.recogida_externa)
       END AS origen,
       s.direccion_entrega AS destino
FROM solicitud s
LEFT JOIN establecimiento_aliado e ON e.id_establecimiento = s.id_establecimiento;

-- C9. Incidentes con los datos de la solicitud, el cliente y el domiciliario
SELECT i.id_incidente, i.tipo_incidente, i.fecha_hora,
       s.numero, c.nombre_completo AS cliente, d.nombre_completo AS domiciliario
FROM incidente i
JOIN      solicitud    s ON s.numero          = i.numero_solicitud
JOIN      cliente      c ON c.id_cliente      = s.id_cliente
LEFT JOIN domiciliario d ON d.id_domiciliario = s.id_domiciliario
ORDER BY i.fecha_hora;

-- ---------------------------------------------------------------------
-- 4.3 Agregación (COUNT, SUM, AVG, GROUP BY, HAVING)
-- ---------------------------------------------------------------------

-- C10. Cantidad de solicitudes por estado
SELECT estado, COUNT(*) AS cantidad
FROM solicitud
GROUP BY estado
ORDER BY cantidad DESC;

-- C11. Total vendido por establecimiento (solo solicitudes finalizadas)
SELECT e.nombre_comercial,
       COUNT(s.numero)    AS pedidos,
       SUM(s.monto_total) AS total_vendido
FROM establecimiento_aliado e
JOIN solicitud s ON s.id_establecimiento = e.id_establecimiento
WHERE s.estado = 'finalizada'
GROUP BY e.id_establecimiento, e.nombre_comercial
ORDER BY total_vendido DESC;

-- C12. Clientes con más de una solicitud y cuánto han gastado
SELECT c.nombre_completo,
       COUNT(*)           AS solicitudes,
       SUM(s.monto_total) AS gasto_total
FROM cliente c
JOIN solicitud s ON s.id_cliente = c.id_cliente
GROUP BY c.id_cliente, c.nombre_completo
HAVING COUNT(*) > 1
ORDER BY gasto_total DESC;

-- C13. Incidentes agrupados por tipo
SELECT tipo_incidente, COUNT(*) AS cantidad
FROM incidente
GROUP BY tipo_incidente
ORDER BY cantidad DESC;

-- C14. Domiciliarios con más incidentes en sus entregas
SELECT d.nombre_completo, COUNT(i.id_incidente) AS incidentes
FROM domiciliario d
JOIN solicitud s ON s.id_domiciliario  = d.id_domiciliario
JOIN incidente i ON i.numero_solicitud = s.numero
GROUP BY d.id_domiciliario, d.nombre_completo
ORDER BY incidentes DESC;

-- C15. Tiempo promedio (en minutos) entre la creación y la asignación,
--      por domiciliario
SELECT d.nombre_completo,
       ROUND(AVG(TIMESTAMPDIFF(MINUTE, s.fecha_creacion, s.fecha_asignacion)), 1)
           AS promedio_minutos_asignacion
FROM solicitud s
JOIN domiciliario d ON d.id_domiciliario = s.id_domiciliario
GROUP BY d.id_domiciliario, d.nombre_completo
ORDER BY promedio_minutos_asignacion;

-- C16. Ventas finalizadas por comuna del establecimiento
SELECT co.nombre AS comuna, SUM(s.monto_total) AS total
FROM solicitud s
JOIN establecimiento_aliado e ON e.id_establecimiento = s.id_establecimiento
JOIN barrio b  ON b.id_barrio  = e.id_barrio
JOIN comuna co ON co.id_comuna = b.id_comuna
WHERE s.estado = 'finalizada'
GROUP BY co.id_comuna, co.nombre;

-- C17. Pedidos y ventas por día
SELECT DATE(fecha_creacion) AS dia,
       COUNT(*)             AS solicitudes,
       SUM(monto_total)     AS total
FROM solicitud
GROUP BY DATE(fecha_creacion)
ORDER BY dia;

-- ---------------------------------------------------------------------
-- 4.4 Subconsultas
-- ---------------------------------------------------------------------

-- C18. Solicitudes cuyo monto supera el promedio de las finalizadas
SELECT numero, descripcion, monto_total
FROM solicitud
WHERE monto_total > (SELECT AVG(monto_total)
                     FROM solicitud
                     WHERE estado = 'finalizada');

-- C19. Domiciliarios que nunca han tenido una solicitud
SELECT d.id_domiciliario, d.nombre_completo, d.estado
FROM domiciliario d
WHERE NOT EXISTS (SELECT 1
                  FROM solicitud s
                  WHERE s.id_domiciliario = d.id_domiciliario);

-- C20. Solicitudes finalizadas sin ningún incidente (entregas "perfectas")
SELECT s.numero, s.descripcion
FROM solicitud s
WHERE s.estado = 'finalizada'
  AND s.numero NOT IN (SELECT numero_solicitud FROM incidente);

-- C21. Solicitudes pendientes de asignar y domiciliarios activos libres
--      (sin solicitudes asignadas o en camino) que podrían tomarlas
SELECT s.numero, s.descripcion, d.id_domiciliario, d.nombre_completo
FROM solicitud s
CROSS JOIN domiciliario d
WHERE s.estado = 'pendiente'
  AND d.estado = 'activo'
  AND d.id_domiciliario NOT IN (SELECT id_domiciliario
                                FROM solicitud
                                WHERE estado IN ('asignada', 'en_camino')
                                  AND id_domiciliario IS NOT NULL);

-- ---------------------------------------------------------------------
-- 4.5 Uso de la vista (modelo desnormalizado)
-- ---------------------------------------------------------------------

-- C22. Reporte completo de solicitudes en una sola consulta
SELECT numero, nombre_cliente, origen, nombre_domiciliario,
       minutos_asignacion, total_incidentes, estado
FROM vista_solicitud_detalle
ORDER BY numero;

-- C23. Solicitudes con 2 o más incidentes
SELECT numero, nombre_cliente, nombre_domiciliario, total_incidentes
FROM vista_solicitud_detalle
WHERE total_incidentes >= 2;

-- ---------------------------------------------------------------------
-- 4.6 Modificación de datos (UPDATE, DELETE, procedimiento)
--     Van dentro de una transacción con ROLLBACK para que los datos
--     de prueba queden igual. Cambien ROLLBACK por COMMIT para
--     guardar los cambios.
-- ---------------------------------------------------------------------

START TRANSACTION;

-- M1. Asignar un domiciliario a la solicitud pendiente 5007
CALL sp_asignar_domiciliario(5007, 'D02');

-- M2. Marcar como finalizada la solicitud que va en camino
UPDATE solicitud
SET estado = 'finalizada'
WHERE numero = 5006;

-- M3. Desactivar a un domiciliario
UPDATE domiciliario
SET estado = 'inactivo'
WHERE id_domiciliario = 'D04';

-- M4. Registrar un nuevo incidente
INSERT INTO incidente (id_incidente, numero_solicitud, tipo_incidente, descripcion, fecha_hora)
VALUES ('INC-007', 5008, 'Retraso', 'Fila larga en el punto de recogida', '2026-11-26 15:40:00');

-- M5. Eliminar un incidente registrado por error
DELETE FROM incidente
WHERE id_incidente = 'INC-007';

-- Ver cómo quedaron los cambios antes de deshacerlos
SELECT numero, estado, nombre_domiciliario
FROM vista_solicitud_detalle
WHERE numero IN (5006, 5007);

ROLLBACK;