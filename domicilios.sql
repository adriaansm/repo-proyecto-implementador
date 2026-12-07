DROP DATABASE IF EXISTS domicilios;
CREATE DATABASE domicilios
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_spanish_ci;
USE domicilios;

CREATE TABLE comuna (
    id_comuna   INT          NOT NULL,
    nombre      VARCHAR(30)  NOT NULL,
    CONSTRAINT pk_comuna        PRIMARY KEY (id_comuna),
    CONSTRAINT uk_comuna_nombre UNIQUE (nombre)
);

CREATE TABLE barrio (
    id_barrio   INT          NOT NULL,
    nombre      VARCHAR(50)  NOT NULL,
    id_comuna   INT          NOT NULL,
    CONSTRAINT pk_barrio        PRIMARY KEY (id_barrio),
    CONSTRAINT fk_barrio_comuna FOREIGN KEY (id_comuna)
        REFERENCES comuna (id_comuna)
        ON UPDATE CASCADE ON DELETE RESTRICT
);

CREATE TABLE cliente (
    id_cliente         VARCHAR(20)   NOT NULL,
    nombre_completo    VARCHAR(100)  NOT NULL,
    telefono           VARCHAR(15)   NOT NULL,
    correo             VARCHAR(100)  NOT NULL,
    direccion_entrega  VARCHAR(100)  NOT NULL,
    CONSTRAINT pk_cliente        PRIMARY KEY (id_cliente),
    CONSTRAINT uk_cliente_correo UNIQUE (correo)
);

CREATE TABLE establecimiento_aliado (
    id_establecimiento  VARCHAR(20)   NOT NULL,
    nombre_comercial    VARCHAR(100)  NOT NULL,
    tipo                VARCHAR(30)   NOT NULL,
    ubicacion           VARCHAR(100)  NOT NULL,
    id_barrio           INT           NOT NULL,
    telefono            VARCHAR(15)   NOT NULL,
    correo              VARCHAR(100)  NULL,
    CONSTRAINT pk_establecimiento        PRIMARY KEY (id_establecimiento),
    CONSTRAINT fk_establecimiento_barrio FOREIGN KEY (id_barrio)
        REFERENCES barrio (id_barrio)
        ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT ck_establecimiento_tipo
        CHECK (tipo IN ('restaurante', 'farmacia', 'supermercado', 'tienda', 'otro'))
);

CREATE TABLE domiciliario (
    id_domiciliario   VARCHAR(20)   NOT NULL,
    identificacion    VARCHAR(20)   NOT NULL,
    nombre_completo   VARCHAR(100)  NOT NULL,
    telefono          VARCHAR(15)   NOT NULL,
    correo            VARCHAR(100)  NOT NULL,
    medio_transporte  VARCHAR(20)   NOT NULL,
    estado            VARCHAR(10)   NOT NULL DEFAULT 'activo',
    CONSTRAINT pk_domiciliario      PRIMARY KEY (id_domiciliario),
    CONSTRAINT uk_domiciliario_ident UNIQUE (identificacion),
    CONSTRAINT ck_domiciliario_transporte
        CHECK (medio_transporte IN ('motocicleta', 'bicicleta', 'carro', 'a pie')),
    CONSTRAINT ck_domiciliario_estado
        CHECK (estado IN ('activo', 'inactivo'))
);

CREATE TABLE solicitud (
    numero              INT            NOT NULL AUTO_INCREMENT,
    id_cliente          VARCHAR(20)    NOT NULL,
    direccion_entrega   VARCHAR(100)   NOT NULL,
    id_establecimiento  VARCHAR(20)    NULL,
    id_domiciliario     VARCHAR(20)    NULL,
    fecha_creacion      DATETIME       NOT NULL DEFAULT CURRENT_TIMESTAMP,
    estado              VARCHAR(15)    NOT NULL DEFAULT 'pendiente',
    descripcion         VARCHAR(200)   NOT NULL,
    metodo_pago         VARCHAR(15)    NOT NULL,
    monto_total         DECIMAL(10,2)  NOT NULL DEFAULT 0,
    recogida_externa    VARCHAR(150)   NULL,
    fecha_asignacion    DATETIME       NULL,
    CONSTRAINT pk_solicitud PRIMARY KEY (numero),
    CONSTRAINT fk_solicitud_cliente FOREIGN KEY (id_cliente)
        REFERENCES cliente (id_cliente),
    CONSTRAINT fk_solicitud_establecimiento FOREIGN KEY (id_establecimiento)
        REFERENCES establecimiento_aliado (id_establecimiento),
    CONSTRAINT fk_solicitud_domiciliario FOREIGN KEY (id_domiciliario)
        REFERENCES domiciliario (id_domiciliario),
    CONSTRAINT ck_solicitud_estado
        CHECK (estado IN ('pendiente', 'asignada', 'en_camino', 'finalizada', 'cancelada')),
    CONSTRAINT ck_solicitud_metodo_pago
        CHECK (metodo_pago IN ('efectivo', 'electrónico', 'ninguno')),
    CONSTRAINT ck_solicitud_monto
        CHECK (monto_total >= 0),
    CONSTRAINT ck_solicitud_origen
        CHECK (id_establecimiento IS NOT NULL OR recogida_externa IS NOT NULL),
    CONSTRAINT ck_solicitud_asignacion
        CHECK ((id_domiciliario IS NULL) = (fecha_asignacion IS NULL)),
    CONSTRAINT ck_solicitud_fechas
        CHECK (fecha_asignacion IS NULL OR fecha_asignacion >= fecha_creacion)
);

CREATE TABLE incidente (
    id_incidente      VARCHAR(20)   NOT NULL,
    numero_solicitud  INT           NOT NULL,
    tipo_incidente    VARCHAR(30)   NOT NULL,
    descripcion       VARCHAR(200)  NOT NULL,
    fecha_hora        DATETIME      NOT NULL,
    CONSTRAINT pk_incidente PRIMARY KEY (id_incidente),
    CONSTRAINT fk_incidente_solicitud FOREIGN KEY (numero_solicitud)
        REFERENCES solicitud (numero)
        ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE INDEX idx_solicitud_estado ON solicitud (estado);
CREATE INDEX idx_solicitud_fecha  ON solicitud (fecha_creacion);
CREATE INDEX idx_incidente_tipo   ON incidente (tipo_incidente);

INSERT INTO comuna (id_comuna, nombre) VALUES
    (2,  'Comuna 2'),
    (3,  'Comuna 3'),
    (17, 'Comuna 17'),
    (19, 'Comuna 19');

INSERT INTO barrio (id_barrio, nombre, id_comuna) VALUES
    (1, 'Granada',        2),
    (2, 'San Fernando',  19),
    (3, 'Ciudad Jardín', 17),
    (4, 'Versalles',      2),
    (5, 'San Antonio',    3),
    (6, 'El Ingenio',    17);

INSERT INTO cliente (id_cliente, nombre_completo, telefono, correo, direccion_entrega) VALUES
    ('1001', 'Mariana Rojas Cano',   '3104567890', 'mariana.rojas@mail.com', 'Av 6N # 25-40, Apto 301'),
    ('1002', 'Andrés Felipe Ortiz',  '3157894561', 'andres.ortiz@mail.com',  'Cra 105 # 14-20, Casa esquinera'),
    ('1003', 'Valentina Gómez Ruiz', '3186543210', 'valen.gomez@mail.com',   'Calle 9 # 4-15, San Antonio'),
    ('1004', 'Santiago López Díaz',  '3007654321', 'santi.lopez@mail.com',   'Cra 85 # 15-30, El Ingenio'),
    ('1005', 'Laura Martínez Paz',   '3123456789', 'laura.mtz@mail.com',     'Av 4N # 19-22, Versalles');

INSERT INTO establecimiento_aliado
    (id_establecimiento, nombre_comercial, tipo, ubicacion, id_barrio, telefono, correo) VALUES
    ('E01', 'Restaurante El Fogón',   'restaurante',  'Av 6N # 23-10',  1, '6024451020', 'contacto@elfogon.com'),
    ('E02', 'Farmacia Salud Total',   'farmacia',     'Cra 36 # 5-12',  2, '6025530011', NULL),
    ('E03', 'Supermercado La 14 Sur', 'supermercado', 'Cra 100 # 16-20',3, '6023318800', 'servicio@la14sur.com'),
    ('E04', 'Panadería San Antonio',  'tienda',       'Calle 2 # 4-30', 5, '6028894512', NULL),
    ('E05', 'Pizzería Versalles',     'restaurante',  'Av 4N # 17-05',  4, '6026671234', 'pedidos@pizzversalles.com');

INSERT INTO domiciliario
    (id_domiciliario, identificacion, nombre_completo, telefono, correo, medio_transporte, estado) VALUES
    ('D01', '1130456789', 'Juan Pablo Mejía',  '3201234567', 'juan.mejia@mail.com',   'motocicleta', 'activo'),
    ('D02', '1144987654', 'Camila Torres',     '3159876543', 'camila.torres@mail.com','bicicleta',   'activo'),
    ('D03', '1107223344', 'Kevin Andrés Rivas','3016549870', 'kevin.rivas@mail.com',  'motocicleta', 'activo'),
    ('D04', '1112334455', 'Sofía Herrera',     '3175551122', 'sofia.herrera@mail.com','carro',       'activo'),
    ('D05', '1098765432', 'Diego Castaño',     '3149998877', 'diego.castano@mail.com','bicicleta',   'inactivo');

INSERT INTO solicitud
    (numero, id_cliente, direccion_entrega, id_establecimiento, id_domiciliario,
     fecha_creacion, estado, descripcion, metodo_pago, monto_total,
     recogida_externa, fecha_asignacion) VALUES
    (5001, '1001', 'Av 6N # 25-40, Apto 301',         'E01', 'D01',
     '2026-11-20 12:10:00', 'finalizada', 'Pedido #4582',         'electrónico', 38500.00,
     NULL, '2026-11-20 12:14:00'),
    (5002, '1001', 'Cra 36 # 5-60',                   'E02', 'D02',
     '2026-11-21 09:05:00', 'finalizada', 'Fórmula médica #9921', 'efectivo',    52000.00,
     NULL, '2026-11-21 09:08:00'),
    (5003, '1002', 'Cra 105 # 14-20, Casa esquinera', NULL,  'D01',
     '2026-11-22 18:30:00', 'cancelada',  'Paquete',              'ninguno',         0.00,
     'Calle 13 # 8-30, local 4', '2026-11-22 18:33:00'),
    (5004, '1003', 'Calle 9 # 4-15, San Antonio',     'E03', 'D03',
     '2026-11-23 13:00:00', 'finalizada', 'Mercado semanal',      'electrónico', 145000.00,
     NULL, '2026-11-23 13:06:00'),
    (5005, '1004', 'Cra 85 # 15-30, El Ingenio',      'E01', 'D02',
     '2026-11-24 20:15:00', 'finalizada', 'Pedido #4710',         'efectivo',    29000.00,
     NULL, '2026-11-24 20:17:00'),
    (5006, '1002', 'Cra 105 # 14-20, Casa esquinera', 'E04', 'D04',
     '2026-11-25 11:40:00', 'en_camino',  'Pan y lácteos',        'electrónico', 61000.00,
     NULL, '2026-11-25 11:52:00'),
    (5007, '1005', 'Av 4N # 19-22, Versalles',        'E02', NULL,
     '2026-11-26 08:20:00', 'pendiente',  'Medicamentos',         'electrónico', 18000.00,
     NULL, NULL),
    (5008, '1003', 'Calle 9 # 4-15, San Antonio',     NULL,  'D03',
     '2026-11-26 15:00:00', 'asignada',   'Sobre con documentos', 'efectivo',    12000.00,
     'Cra 100 # 11-60, Unicentro', '2026-11-26 15:09:00'),
    (5009, '1001', 'Av 6N # 25-40, Apto 301',         'E05', 'D01',
     '2026-11-27 19:45:00', 'finalizada', 'Pizza familiar',       'electrónico', 74500.00,
     NULL, '2026-11-27 19:47:00'),
    (5010, '1004', 'Cra 85 # 15-30, El Ingenio',      'E03', NULL,
     '2026-11-28 10:10:00', 'cancelada',  'Pedido cancelado por el cliente', 'ninguno', 0.00,
     NULL, NULL);

INSERT INTO incidente (id_incidente, numero_solicitud, tipo_incidente, descripcion, fecha_hora) VALUES
    ('INC-001', 5001, 'Retraso',              'Demora por lluvia en la Av 6N',               '2026-11-20 12:40:00'),
    ('INC-002', 5001, 'Producto dañado',      'Empaque del pedido derramado',                '2026-11-20 12:55:00'),
    ('INC-003', 5002, 'Dirección incorrecta', 'Portería equivocada indicada por el cliente', '2026-11-21 09:35:00'),
    ('INC-004', 5003, 'Cliente no responde',  'Sin respuesta en el punto de entrega',        '2026-11-22 18:50:00'),
    ('INC-005', 5004, 'Producto dañado',      'Huevos quebrados en la bolsa',                '2026-11-23 13:50:00'),
    ('INC-006', 5006, 'Retraso',              'Trancón en la Calle 5',                       '2026-11-25 12:20:00');

CREATE OR REPLACE VIEW vista_solicitud_detalle AS
SELECT
    s.numero,
    s.fecha_creacion,
    s.estado,
    s.descripcion,
    s.metodo_pago,
    s.monto_total,
    c.id_cliente,
    c.nombre_completo                      AS nombre_cliente,
    c.telefono                             AS telefono_cliente,
    s.direccion_entrega,
    COALESCE(e.nombre_comercial, CONCAT('Recogida externa: ', s.recogida_externa))
                                           AS origen,
    e.tipo                                 AS tipo_establecimiento,
    b.nombre                               AS barrio_establecimiento,
    co.nombre                              AS comuna_establecimiento,
    d.nombre_completo                      AS nombre_domiciliario,
    d.medio_transporte,
    s.fecha_asignacion,
    TIMESTAMPDIFF(MINUTE, s.fecha_creacion, s.fecha_asignacion) AS minutos_asignacion,
    (SELECT COUNT(*) FROM incidente i WHERE i.numero_solicitud = s.numero)
                                           AS total_incidentes
FROM solicitud s
JOIN      cliente                c  ON c.id_cliente         = s.id_cliente
LEFT JOIN establecimiento_aliado e  ON e.id_establecimiento = s.id_establecimiento
LEFT JOIN barrio                 b  ON b.id_barrio          = e.id_barrio
LEFT JOIN comuna                 co ON co.id_comuna         = b.id_comuna
LEFT JOIN domiciliario           d  ON d.id_domiciliario    = s.id_domiciliario;

DELIMITER $$

CREATE PROCEDURE sp_asignar_domiciliario (
    IN p_numero          INT,
    IN p_id_domiciliario VARCHAR(20)
)
BEGIN
    DECLARE v_estado_solicitud    VARCHAR(15);
    DECLARE v_estado_domiciliario VARCHAR(10);

    SELECT estado INTO v_estado_solicitud
    FROM solicitud WHERE numero = p_numero;

    SELECT estado INTO v_estado_domiciliario
    FROM domiciliario WHERE id_domiciliario = p_id_domiciliario;

    IF v_estado_solicitud IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La solicitud no existe';
    ELSEIF v_estado_solicitud <> 'pendiente' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Solo se pueden asignar solicitudes pendientes';
    ELSEIF v_estado_domiciliario IS NULL THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El domiciliario no existe';
    ELSEIF v_estado_domiciliario <> 'activo' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El domiciliario no está activo';
    ELSE
        UPDATE solicitud
        SET id_domiciliario  = p_id_domiciliario,
            fecha_asignacion = NOW(),
            estado           = 'asignada'
        WHERE numero = p_numero;
    END IF;
END$$

CREATE TRIGGER trg_incidente_fecha
BEFORE INSERT ON incidente
FOR EACH ROW
BEGIN
    DECLARE v_fecha_solicitud DATETIME;

    SELECT fecha_creacion INTO v_fecha_solicitud
    FROM solicitud WHERE numero = NEW.numero_solicitud;

    IF NEW.fecha_hora < v_fecha_solicitud THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'El incidente no puede ser anterior a la solicitud';
    END IF;
END$$

DELIMITER ;

SELECT id_cliente, nombre_completo, telefono, correo
FROM cliente
ORDER BY nombre_completo;

SELECT numero, fecha_creacion, descripcion, monto_total
FROM solicitud
WHERE estado = 'finalizada'
ORDER BY monto_total DESC;

SELECT id_domiciliario, nombre_completo, telefono
FROM domiciliario
WHERE estado = 'activo'
  AND medio_transporte = 'motocicleta';

SELECT id_establecimiento, nombre_comercial, telefono
FROM establecimiento_aliado
WHERE correo IS NULL;

SELECT numero, fecha_creacion, estado
FROM solicitud
WHERE fecha_creacion BETWEEN '2026-11-22 00:00:00' AND '2026-11-26 23:59:59';

SELECT s.numero,
       c.nombre_completo                          AS cliente,
       COALESCE(d.nombre_completo, 'Sin asignar') AS domiciliario,
       s.estado
FROM solicitud s
JOIN      cliente      c ON c.id_cliente      = s.id_cliente
LEFT JOIN domiciliario d ON d.id_domiciliario = s.id_domiciliario
ORDER BY s.numero;

SELECT e.nombre_comercial, e.tipo, b.nombre AS barrio, co.nombre AS comuna
FROM establecimiento_aliado e
JOIN barrio b  ON b.id_barrio  = e.id_barrio
JOIN comuna co ON co.id_comuna = b.id_comuna
ORDER BY co.id_comuna, b.nombre;

SELECT s.numero,
       CASE
           WHEN s.id_establecimiento IS NOT NULL THEN e.nombre_comercial
           ELSE CONCAT('Externa: ', s.recogida_externa)
       END AS origen,
       s.direccion_entrega AS destino
FROM solicitud s
LEFT JOIN establecimiento_aliado e ON e.id_establecimiento = s.id_establecimiento;

SELECT i.id_incidente, i.tipo_incidente, i.fecha_hora,
       s.numero, c.nombre_completo AS cliente, d.nombre_completo AS domiciliario
FROM incidente i
JOIN      solicitud    s ON s.numero          = i.numero_solicitud
JOIN      cliente      c ON c.id_cliente      = s.id_cliente
LEFT JOIN domiciliario d ON d.id_domiciliario = s.id_domiciliario
ORDER BY i.fecha_hora;

SELECT estado, COUNT(*) AS cantidad
FROM solicitud
GROUP BY estado
ORDER BY cantidad DESC;

SELECT e.nombre_comercial,
       COUNT(s.numero)    AS pedidos,
       SUM(s.monto_total) AS total_vendido
FROM establecimiento_aliado e
JOIN solicitud s ON s.id_establecimiento = e.id_establecimiento
WHERE s.estado = 'finalizada'
GROUP BY e.id_establecimiento, e.nombre_comercial
ORDER BY total_vendido DESC;

SELECT c.nombre_completo,
       COUNT(*)           AS solicitudes,
       SUM(s.monto_total) AS gasto_total
FROM cliente c
JOIN solicitud s ON s.id_cliente = c.id_cliente
GROUP BY c.id_cliente, c.nombre_completo
HAVING COUNT(*) > 1
ORDER BY gasto_total DESC;

SELECT tipo_incidente, COUNT(*) AS cantidad
FROM incidente
GROUP BY tipo_incidente
ORDER BY cantidad DESC;

SELECT d.nombre_completo, COUNT(i.id_incidente) AS incidentes
FROM domiciliario d
JOIN solicitud s ON s.id_domiciliario  = d.id_domiciliario
JOIN incidente i ON i.numero_solicitud = s.numero
GROUP BY d.id_domiciliario, d.nombre_completo
ORDER BY incidentes DESC;

SELECT d.nombre_completo,
       ROUND(AVG(TIMESTAMPDIFF(MINUTE, s.fecha_creacion, s.fecha_asignacion)), 1)
           AS promedio_minutos_asignacion
FROM solicitud s
JOIN domiciliario d ON d.id_domiciliario = s.id_domiciliario
GROUP BY d.id_domiciliario, d.nombre_completo
ORDER BY promedio_minutos_asignacion;

SELECT co.nombre AS comuna, SUM(s.monto_total) AS total
FROM solicitud s
JOIN establecimiento_aliado e ON e.id_establecimiento = s.id_establecimiento
JOIN barrio b  ON b.id_barrio  = e.id_barrio
JOIN comuna co ON co.id_comuna = b.id_comuna
WHERE s.estado = 'finalizada'
GROUP BY co.id_comuna, co.nombre;

SELECT DATE(fecha_creacion) AS dia,
       COUNT(*)             AS solicitudes,
       SUM(monto_total)     AS total
FROM solicitud
GROUP BY DATE(fecha_creacion)
ORDER BY dia;

SELECT numero, descripcion, monto_total
FROM solicitud
WHERE monto_total > (SELECT AVG(monto_total)
                     FROM solicitud
                     WHERE estado = 'finalizada');

SELECT d.id_domiciliario, d.nombre_completo, d.estado
FROM domiciliario d
WHERE NOT EXISTS (SELECT 1
                  FROM solicitud s
                  WHERE s.id_domiciliario = d.id_domiciliario);

SELECT s.numero, s.descripcion
FROM solicitud s
WHERE s.estado = 'finalizada'
  AND s.numero NOT IN (SELECT numero_solicitud FROM incidente);

SELECT s.numero, s.descripcion, d.id_domiciliario, d.nombre_completo
FROM solicitud s
CROSS JOIN domiciliario d
WHERE s.estado = 'pendiente'
  AND d.estado = 'activo'
  AND d.id_domiciliario NOT IN (SELECT id_domiciliario
                                FROM solicitud
                                WHERE estado IN ('asignada', 'en_camino')
                                  AND id_domiciliario IS NOT NULL);

SELECT numero, nombre_cliente, origen, nombre_domiciliario,
       minutos_asignacion, total_incidentes, estado
FROM vista_solicitud_detalle
ORDER BY numero;

SELECT numero, nombre_cliente, nombre_domiciliario, total_incidentes
FROM vista_solicitud_detalle
WHERE total_incidentes >= 2;

START TRANSACTION;

CALL sp_asignar_domiciliario(5007, 'D02');

UPDATE solicitud
SET estado = 'finalizada'
WHERE numero = 5006;

UPDATE domiciliario
SET estado = 'inactivo'
WHERE id_domiciliario = 'D04';

INSERT INTO incidente (id_incidente, numero_solicitud, tipo_incidente, descripcion, fecha_hora)
VALUES ('INC-007', 5008, 'Retraso', 'Fila larga en el punto de recogida', '2026-11-26 15:40:00');

DELETE FROM incidente
WHERE id_incidente = 'INC-007';

SELECT numero, estado, nombre_domiciliario
FROM vista_solicitud_detalle
WHERE numero IN (5006, 5007);

ROLLBACK;
