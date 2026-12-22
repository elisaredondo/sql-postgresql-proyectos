
-- =============================================================================
-- 02_seed.sql · Carga de datos de prueba para Centro de Mascotas (PostgreSQL)
-- Orden de inserción: tablas base -> entidades principales -> puente/operación
--
-- Nota: Datos ficticios generados con apoyo de IA a partir de los casos de
-- prueba definidos para el esquema (mascotas mestizas, productos multiespecie,
-- tarifas NULL, stock a 0, citas cancelada/reagendada y tickets mixtos con
-- precio histórico).
-- =============================================================================



BEGIN;

-- 1. Tablas base
INSERT INTO ciudades (nombre) VALUES
    ('Madrid'),
    ('Valencia');

INSERT INTO especies (nombre) VALUES
    ('perro'),
    ('gato'),
    ('conejo');

INSERT INTO tipo_producto (nombre) VALUES
    ('pienso'),
    ('collar'),
    ('cepillo'),
    ('juguete');

INSERT INTO tipo_servicio (nombre, precio_base) VALUES
    ('consulta veterinaria', 45.00),
    ('vacunación', 35.00),
    ('peluquería básica', 30.00),
    ('corte de uñas', 15.00);

-- 2. Nivel 1: centros, razas, clientes y productos
INSERT INTO centros (ciudad_id, direccion, telefono, correo) VALUES
    ((SELECT id FROM ciudades WHERE nombre = 'Madrid'),   'Calle Alcalá 120',    '910112233', 'madrid.centro@centromascotas.es'),
    ((SELECT id FROM ciudades WHERE nombre = 'Madrid'),   'Avenida Burgos 45',   '910445566', 'madrid.norte@centromascotas.es'),
    ((SELECT id FROM ciudades WHERE nombre = 'Valencia'), 'Avenida del Puerto 88', '960778899', 'valencia.turia@centromascotas.es');

INSERT INTO razas (especie_id, nombre, tamano, pelaje) VALUES
    ((SELECT id FROM especies WHERE nombre = 'perro'),  'Labrador Retriever', 'grande',  'corto'),
    ((SELECT id FROM especies WHERE nombre = 'perro'),  'Caniche Toy',        'pequeño', 'rizado'),
    ((SELECT id FROM especies WHERE nombre = 'gato'),   'Común Europeo',      'mediano', 'corto'),
    ((SELECT id FROM especies WHERE nombre = 'gato'),   'Maine Coon',         'grande',  'largo'),
    ((SELECT id FROM especies WHERE nombre = 'conejo'), 'Belier',             'pequeño', 'medio');

INSERT INTO clientes (ciudad_id, nombre, apellidos, correo, telefono, direccion, fecha_registro) VALUES
    ((SELECT id FROM ciudades WHERE nombre = 'Madrid'),   'Lucía',  'Fernández Gómez', 'lucia.fg@ejemplo.es', '600111222', 'Calle Goya 34',        '2025-10-12'),
    ((SELECT id FROM ciudades WHERE nombre = 'Madrid'),   'Carlos', 'Navarro Ruiz',    'carlos.nr@ejemplo.es','600333444', 'Calle Serrano 91',     '2026-01-20'),
    ((SELECT id FROM ciudades WHERE nombre = 'Valencia'), 'Sofía',  'Morales Díaz',    'sofia.md@ejemplo.es', '600555666', 'Calle Colón 18',       '2026-03-08'),
    ((SELECT id FROM ciudades WHERE nombre = 'Valencia'), 'Diego',  'Herrera López',   'diego.hl@ejemplo.es', '600777888', 'Calle Ruzafa 52',      '2026-09-15');

INSERT INTO productos (tipo_producto_id, especie_id, nombre, precio, tamano, edad, color, pelaje) VALUES
    ((SELECT id FROM tipo_producto WHERE nombre = 'pienso'),  (SELECT id FROM especies WHERE nombre = 'perro'),  'Pienso Adulto Salmón 12 kg',      49.90, 'grande',  'adulto',   'marrón',  'corto'),
    ((SELECT id FROM tipo_producto WHERE nombre = 'pienso'),  (SELECT id FROM especies WHERE nombre = 'gato'),   'Pienso Esterilizado Pollo 4 kg',  24.50, 'mediano', 'adulto',   'marrón',  'corto'),
    ((SELECT id FROM tipo_producto WHERE nombre = 'pienso'),  (SELECT id FROM especies WHERE nombre = 'conejo'), 'Heno Natural Premium 1 kg',        7.95, 'pequeño', 'todas',    'verde',   'corto'),
    -- Productos multiespecie (especie_id = NULL)
    ((SELECT id FROM tipo_producto WHERE nombre = 'collar'),  NULL,                                              'Collar Reflectante Ajustable M',  14.90, 'mediano', 'todas',    'rojo',    'todos'),
    ((SELECT id FROM tipo_producto WHERE nombre = 'cepillo'), NULL,                                              'Cepillo Carda Suave',             12.50, 'mediano', 'todas',    'azul',    'largo'),
    ((SELECT id FROM tipo_producto WHERE nombre = 'juguete'), (SELECT id FROM especies WHERE nombre = 'perro'),  'Pelota Mordedor Caucho',           9.95, 'mediano', 'cachorro', 'naranja', 'todos');

-- 3. Nivel 2: mascotas, stock por centro y catálogo de servicios por centro
INSERT INTO mascotas (cliente_id, especie_id, raza_id, nombre, fecha_nacimiento, color) VALUES
    ((SELECT id FROM clientes WHERE correo = 'lucia.fg@ejemplo.es'),  (SELECT id FROM especies WHERE nombre = 'perro'),  (SELECT id FROM razas WHERE nombre = 'Labrador Retriever'), 'Toby',    '2021-04-12', 'dorado'),
    -- Mascota mestiza (raza_id = NULL, especie_id obligatoria)
    ((SELECT id FROM clientes WHERE correo = 'lucia.fg@ejemplo.es'),  (SELECT id FROM especies WHERE nombre = 'perro'),  NULL,                                                       'Nala',    '2023-09-05', 'atigrado'),
    ((SELECT id FROM clientes WHERE correo = 'carlos.nr@ejemplo.es'), (SELECT id FROM especies WHERE nombre = 'gato'),   (SELECT id FROM razas WHERE nombre = 'Maine Coon'),         'Bigotes', '2020-11-18', 'gris'),
    ((SELECT id FROM clientes WHERE correo = 'sofia.md@ejemplo.es'),  (SELECT id FROM especies WHERE nombre = 'perro'),  (SELECT id FROM razas WHERE nombre = 'Caniche Toy'),        'Coco',    '2025-02-20', 'blanco'),
    ((SELECT id FROM clientes WHERE correo = 'sofia.md@ejemplo.es'),  (SELECT id FROM especies WHERE nombre = 'conejo'), (SELECT id FROM razas WHERE nombre = 'Belier'),             'Tambor',  '2024-06-15', 'marrón'),
    ((SELECT id FROM clientes WHERE correo = 'diego.hl@ejemplo.es'),  (SELECT id FROM especies WHERE nombre = 'gato'),   (SELECT id FROM razas WHERE nombre = 'Común Europeo'),      'Misu',    '2022-08-30', 'negro');

-- Madrid Norte omite Heno y Cepillo y deja Pelota a 0 para probar LEFT JOIN / agotados
INSERT INTO stock_productos (centro_id, producto_id, cantidad) VALUES
    -- Madrid Centro
    ((SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  (SELECT id FROM productos WHERE nombre = 'Pienso Adulto Salmón 12 kg'),     15),
    ((SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  (SELECT id FROM productos WHERE nombre = 'Pienso Esterilizado Pollo 4 kg'),  0),
    ((SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  (SELECT id FROM productos WHERE nombre = 'Heno Natural Premium 1 kg'),       8),
    ((SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  (SELECT id FROM productos WHERE nombre = 'Collar Reflectante Ajustable M'), 10),
    ((SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  (SELECT id FROM productos WHERE nombre = 'Cepillo Carda Suave'),             6),
    ((SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  (SELECT id FROM productos WHERE nombre = 'Pelota Mordedor Caucho'),         12),
    -- Madrid Norte
    ((SELECT id FROM centros WHERE correo = 'madrid.norte@centromascotas.es'),   (SELECT id FROM productos WHERE nombre = 'Pienso Adulto Salmón 12 kg'),      4),
    ((SELECT id FROM centros WHERE correo = 'madrid.norte@centromascotas.es'),   (SELECT id FROM productos WHERE nombre = 'Pienso Esterilizado Pollo 4 kg'), 11),
    ((SELECT id FROM centros WHERE correo = 'madrid.norte@centromascotas.es'),   (SELECT id FROM productos WHERE nombre = 'Collar Reflectante Ajustable M'),  2),
    ((SELECT id FROM centros WHERE correo = 'madrid.norte@centromascotas.es'),   (SELECT id FROM productos WHERE nombre = 'Pelota Mordedor Caucho'),          0),
    -- Valencia Turia
    ((SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), (SELECT id FROM productos WHERE nombre = 'Pienso Adulto Salmón 12 kg'),      9),
    ((SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), (SELECT id FROM productos WHERE nombre = 'Pienso Esterilizado Pollo 4 kg'),  7),
    ((SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), (SELECT id FROM productos WHERE nombre = 'Heno Natural Premium 1 kg'),      14),
    ((SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), (SELECT id FROM productos WHERE nombre = 'Collar Reflectante Ajustable M'),  5),
    ((SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), (SELECT id FROM productos WHERE nombre = 'Cepillo Carda Suave'),             3),
    ((SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), (SELECT id FROM productos WHERE nombre = 'Pelota Mordedor Caucho'),          8);

-- precio = NULL aplica tipo_servicio.precio_base
INSERT INTO centro_servicios (centro_id, tipo_servicio_id, precio) VALUES
    -- Madrid Centro
    ((SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  (SELECT id FROM tipo_servicio WHERE nombre = 'consulta veterinaria'), 50.00),
    ((SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  (SELECT id FROM tipo_servicio WHERE nombre = 'vacunación'),           NULL),
    ((SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  (SELECT id FROM tipo_servicio WHERE nombre = 'peluquería básica'),    34.00),
    ((SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  (SELECT id FROM tipo_servicio WHERE nombre = 'corte de uñas'),        NULL),
    -- Madrid Norte (no ofrece corte de uñas)
    ((SELECT id FROM centros WHERE correo = 'madrid.norte@centromascotas.es'),   (SELECT id FROM tipo_servicio WHERE nombre = 'consulta veterinaria'), NULL),
    ((SELECT id FROM centros WHERE correo = 'madrid.norte@centromascotas.es'),   (SELECT id FROM tipo_servicio WHERE nombre = 'vacunación'),           NULL),
    ((SELECT id FROM centros WHERE correo = 'madrid.norte@centromascotas.es'),   (SELECT id FROM tipo_servicio WHERE nombre = 'peluquería básica'),    NULL),
    -- Valencia Turia
    ((SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), (SELECT id FROM tipo_servicio WHERE nombre = 'consulta veterinaria'), 42.00),
    ((SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), (SELECT id FROM tipo_servicio WHERE nombre = 'vacunación'),           32.00),
    ((SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), (SELECT id FROM tipo_servicio WHERE nombre = 'peluquería básica'),    NULL),
    ((SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), (SELECT id FROM tipo_servicio WHERE nombre = 'corte de uñas'),        NULL);

-- 4. Nivel 3: citas (los 4 estados + cancelada/reagendada en el mismo hueco)
INSERT INTO citas (centro_id, tipo_servicio_id, mascota_id, fecha_hora, estado) VALUES
    -- Completadas (facturadas en tickets)
    ((SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  (SELECT id FROM tipo_servicio WHERE nombre = 'consulta veterinaria'), (SELECT id FROM mascotas WHERE nombre = 'Toby'),    '2026-11-28 10:00:00+01', 'completada'),
    ((SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  (SELECT id FROM tipo_servicio WHERE nombre = 'peluquería básica'),    (SELECT id FROM mascotas WHERE nombre = 'Nala'),    '2026-12-05 12:00:00+01', 'completada'),
    ((SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), (SELECT id FROM tipo_servicio WHERE nombre = 'vacunación'),           (SELECT id FROM mascotas WHERE nombre = 'Coco'),    '2026-12-12 17:30:00+01', 'completada'),
    -- Mismo centro, servicio y hora: una cancelada y otra agendada (permitido por uq_citas_activas)
    ((SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), (SELECT id FROM tipo_servicio WHERE nombre = 'consulta veterinaria'), (SELECT id FROM mascotas WHERE nombre = 'Tambor'),  '2026-12-23 11:00:00+01', 'cancelada'),
    ((SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), (SELECT id FROM tipo_servicio WHERE nombre = 'consulta veterinaria'), (SELECT id FROM mascotas WHERE nombre = 'Misu'),    '2026-12-23 11:00:00+01', 'agendada'),
    -- Agendada adicional
    ((SELECT id FROM centros WHERE correo = 'madrid.norte@centromascotas.es'),   (SELECT id FROM tipo_servicio WHERE nombre = 'consulta veterinaria'), (SELECT id FROM mascotas WHERE nombre = 'Bigotes'), '2026-12-28 16:00:00+01', 'agendada'),
    -- Disponibles (mascota_id = NULL)
    ((SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  (SELECT id FROM tipo_servicio WHERE nombre = 'corte de uñas'),        NULL,                                                '2026-12-29 10:30:00+01', 'disponible'),
    ((SELECT id FROM centros WHERE correo = 'madrid.norte@centromascotas.es'),   (SELECT id FROM tipo_servicio WHERE nombre = 'peluquería básica'),    NULL,                                                '2027-01-04 11:30:00+01', 'disponible'),
    ((SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), (SELECT id FROM tipo_servicio WHERE nombre = 'peluquería básica'),    NULL,                                                '2027-01-05 17:00:00+01', 'disponible');

-- 5. Tickets (Diego queda sin tickets para probar LEFT JOIN / NOT EXISTS)
INSERT INTO tickets (cliente_id, centro_id, fecha) VALUES
    -- Ticket 1: mixto (cita + productos)
    ((SELECT id FROM clientes WHERE correo = 'lucia.fg@ejemplo.es'),  (SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  '2026-11-28 10:50:00+01'),
    -- Ticket 2: mixto (cita + producto)
    ((SELECT id FROM clientes WHERE correo = 'lucia.fg@ejemplo.es'),  (SELECT id FROM centros WHERE correo = 'madrid.centro@centromascotas.es'),  '2026-12-05 13:15:00+01'),
    -- Ticket 3: solo servicio (aplica tarifa propia de Valencia Turia: 32.00 vs 35.00 base)
    ((SELECT id FROM clientes WHERE correo = 'sofia.md@ejemplo.es'),  (SELECT id FROM centros WHERE correo = 'valencia.turia@centromascotas.es'), '2026-12-12 18:05:00+01'),
    -- Ticket 4: solo productos
    ((SELECT id FROM clientes WHERE correo = 'carlos.nr@ejemplo.es'), (SELECT id FROM centros WHERE correo = 'madrid.norte@centromascotas.es'),   '2026-12-15 19:20:00+01');

-- 6. Líneas de ticket
INSERT INTO detalle_ticket (ticket_id, producto_id, cita_id, cantidad, precio_unitario) VALUES
    -- Ticket 1 (Lucía, Madrid Centro): cita Toby + pienso (precio histórico 47.50 frente a 49.90 actual) + 2 pelotas
    (
        (SELECT id FROM tickets WHERE fecha = '2026-11-28 10:50:00+01'),
        NULL,
        (SELECT id FROM citas WHERE fecha_hora = '2026-11-28 10:00:00+01' AND estado = 'completada'),
        1,
        50.00
    ),
    (
        (SELECT id FROM tickets WHERE fecha = '2026-11-28 10:50:00+01'),
        (SELECT id FROM productos WHERE nombre = 'Pienso Adulto Salmón 12 kg'),
        NULL,
        1,
        47.50
    ),
    (
        (SELECT id FROM tickets WHERE fecha = '2026-11-28 10:50:00+01'),
        (SELECT id FROM productos WHERE nombre = 'Pelota Mordedor Caucho'),
        NULL,
        2,
        9.95
    ),
    -- Ticket 2 (Lucía, Madrid Centro): cita Nala + 1 collar
    (
        (SELECT id FROM tickets WHERE fecha = '2026-12-05 13:15:00+01'),
        NULL,
        (SELECT id FROM citas WHERE fecha_hora = '2026-12-05 12:00:00+01' AND estado = 'completada'),
        1,
        34.00
    ),
    (
        (SELECT id FROM tickets WHERE fecha = '2026-12-05 13:15:00+01'),
        (SELECT id FROM productos WHERE nombre = 'Collar Reflectante Ajustable M'),
        NULL,
        1,
        14.90
    ),
    -- Ticket 3 (Sofía, Valencia Turia): solo vacunación de Coco
    (
        (SELECT id FROM tickets WHERE fecha = '2026-12-12 18:05:00+01'),
        NULL,
        (SELECT id FROM citas WHERE fecha_hora = '2026-12-12 17:30:00+01' AND estado = 'completada'),
        1,
        32.00
    ),
    -- Ticket 4 (Carlos, Madrid Norte): solo productos
    (
        (SELECT id FROM tickets WHERE fecha = '2026-12-15 19:20:00+01'),
        (SELECT id FROM productos WHERE nombre = 'Pienso Esterilizado Pollo 4 kg'),
        NULL,
        2,
        24.50
    ),
    (
        (SELECT id FROM tickets WHERE fecha = '2026-12-15 19:20:00+01'),
        (SELECT id FROM productos WHERE nombre = 'Collar Reflectante Ajustable M'),
        NULL,
        1,
        14.90
    );

COMMIT;
