-- ============================================================
-- Centro de Mascotas - Esquema V2 (PostgreSQL 18)
-- 16 tablas: añade costes de producto, canal de venta,
-- tarifas de envío entre ciudades y seguimiento de envíos.
-- ============================================================

-- ============================================================
-- 1. TABLAS BASE
-- ============================================================

CREATE TABLE ciudades (
    id SERIAL PRIMARY KEY,
    nombre TEXT NOT NULL UNIQUE
);

CREATE TABLE especies (
    id SERIAL PRIMARY KEY,
    nombre TEXT NOT NULL UNIQUE
);

CREATE TABLE tipo_producto (
    id SERIAL PRIMARY KEY,
    nombre TEXT NOT NULL UNIQUE
);

CREATE TABLE tipo_servicio (
    id SERIAL PRIMARY KEY,
    nombre TEXT NOT NULL UNIQUE,
    precio_base NUMERIC(10, 2) NOT NULL CHECK (precio_base >= 0)
);

-- ============================================================
-- 2. UBICACIÓN, RAZAS, CLIENTES Y MASCOTAS
-- ============================================================

CREATE TABLE centros (
    id SERIAL PRIMARY KEY,
    ciudad_id INT NOT NULL REFERENCES ciudades(id),
    direccion TEXT NOT NULL,
    telefono TEXT NOT NULL,
    correo TEXT NOT NULL UNIQUE
);

CREATE TABLE razas (
    id SERIAL PRIMARY KEY,
    especie_id INT NOT NULL REFERENCES especies(id),
    nombre TEXT NOT NULL,
    tamano TEXT,
    pelaje TEXT,
    UNIQUE (especie_id, nombre)
);

CREATE TABLE clientes (
    id SERIAL PRIMARY KEY,
    ciudad_id INT NOT NULL REFERENCES ciudades(id),
    nombre TEXT NOT NULL,
    apellidos TEXT NOT NULL,
    correo TEXT NOT NULL UNIQUE,
    telefono TEXT NOT NULL,
    direccion TEXT NOT NULL,
    fecha_registro DATE NOT NULL DEFAULT CURRENT_DATE
);

CREATE TABLE mascotas (
    id SERIAL PRIMARY KEY,
    cliente_id INT NOT NULL REFERENCES clientes(id),
    especie_id INT NOT NULL REFERENCES especies(id),
    raza_id INT REFERENCES razas(id),
    nombre TEXT NOT NULL,
    fecha_nacimiento DATE CHECK (fecha_nacimiento <= CURRENT_DATE),
    color TEXT
);

-- ============================================================
-- 3. CATÁLOGO Y STOCK POR CENTRO
-- ============================================================

CREATE TABLE productos (
    id SERIAL PRIMARY KEY,
    tipo_producto_id INT NOT NULL REFERENCES tipo_producto(id),
    especie_id INT REFERENCES especies(id),
    nombre TEXT NOT NULL,
    precio NUMERIC(10, 2) NOT NULL CHECK (precio >= 0),
    coste NUMERIC(10, 2) NOT NULL CHECK (coste >= 0),
    tamano TEXT,
    edad TEXT,
    color TEXT,
    pelaje TEXT
);

CREATE TABLE stock_productos (
    centro_id INT NOT NULL REFERENCES centros(id) ON DELETE CASCADE,
    producto_id INT NOT NULL REFERENCES productos(id) ON DELETE CASCADE,
    cantidad INT NOT NULL DEFAULT 0 CHECK (cantidad >= 0),
    PRIMARY KEY (centro_id, producto_id)
);

-- ============================================================
-- 4. SERVICIOS Y CITAS
-- ============================================================

CREATE TABLE centro_servicios (
    centro_id INT NOT NULL REFERENCES centros(id) ON DELETE CASCADE,
    tipo_servicio_id INT NOT NULL REFERENCES tipo_servicio(id) ON DELETE CASCADE,
    precio NUMERIC(10, 2) CHECK (precio >= 0),
    PRIMARY KEY (centro_id, tipo_servicio_id)
);

CREATE TABLE citas (
    id SERIAL PRIMARY KEY,
    centro_id INT NOT NULL REFERENCES centros(id),
    tipo_servicio_id INT NOT NULL REFERENCES tipo_servicio(id),
    mascota_id INT REFERENCES mascotas(id),
    fecha_hora TIMESTAMPTZ NOT NULL,
    estado TEXT NOT NULL DEFAULT 'agendada'
        CHECK (estado IN ('disponible', 'agendada', 'completada', 'cancelada'))
);

CREATE UNIQUE INDEX uq_citas_activas
    ON citas (centro_id, tipo_servicio_id, fecha_hora)
    WHERE estado <> 'cancelada';

-- ============================================================
-- 5. RECIBOS UNIFICADOS
-- ============================================================

CREATE TABLE tickets (
    id SERIAL PRIMARY KEY,
    cliente_id INT NOT NULL REFERENCES clientes(id),
    centro_id INT NOT NULL REFERENCES centros(id),
    canal TEXT NOT NULL DEFAULT 'tienda'
        CHECK (canal IN ('tienda', 'online')),
    fecha TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE detalle_ticket (
    id SERIAL PRIMARY KEY,
    ticket_id INT NOT NULL REFERENCES tickets(id) ON DELETE CASCADE,
    producto_id INT REFERENCES productos(id),
    cita_id INT UNIQUE REFERENCES citas(id),
    cantidad INT NOT NULL DEFAULT 1 CHECK (cantidad > 0),
    precio_unitario NUMERIC(10, 2) NOT NULL CHECK (precio_unitario >= 0),
    coste_unitario NUMERIC(10, 2) CHECK (coste_unitario >= 0),
    CHECK ((producto_id IS NULL) <> (cita_id IS NULL)),
    CHECK (cita_id IS NULL OR cantidad = 1),
    CHECK (
        (producto_id IS NOT NULL AND coste_unitario IS NOT NULL)
        OR (cita_id IS NOT NULL AND coste_unitario IS NULL)
    )
);

CREATE UNIQUE INDEX uq_detalle_ticket_producto
    ON detalle_ticket (ticket_id, producto_id)
    WHERE producto_id IS NOT NULL;

-- ============================================================
-- 6. ENVÍOS Y TARIFAS (PEDIDOS ONLINE)
-- ============================================================

CREATE TABLE tarifas_envio (
    ciudad_origen_id INT NOT NULL REFERENCES ciudades(id),
    ciudad_destino_id INT NOT NULL REFERENCES ciudades(id),
    coste_envio NUMERIC(10, 2) NOT NULL CHECK (coste_envio >= 0),
    PRIMARY KEY (ciudad_origen_id, ciudad_destino_id)
);

CREATE TABLE envios (
    id SERIAL PRIMARY KEY,
    ticket_id INT NOT NULL UNIQUE REFERENCES tickets(id) ON DELETE CASCADE,
    ciudad_destino_id INT NOT NULL REFERENCES ciudades(id),
    direccion_envio TEXT NOT NULL,
    coste_envio NUMERIC(10, 2) NOT NULL CHECK (coste_envio >= 0),
    estado TEXT NOT NULL DEFAULT 'en_tramite'
        CHECK (estado IN ('en_tramite', 'enviado', 'recibido', 'fallido')),
    fecha_envio TIMESTAMPTZ,
    fecha_entrega TIMESTAMPTZ,
    CHECK (fecha_entrega IS NULL OR (fecha_envio IS NOT NULL AND fecha_entrega >= fecha_envio))
);