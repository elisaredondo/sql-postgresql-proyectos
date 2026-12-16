-- ============================================================================
-- BOOKIFY - ESQUEMA DE BASE DE DATOS (PostgreSQL)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. CONFIGURACIÓN DEL ESQUEMA
-- ----------------------------------------------------------------------------

CREATE SCHEMA IF NOT EXISTS public;
SET search_path TO public;


-- ----------------------------------------------------------------------------
-- 2. ELIMINACIÓN DE TABLAS PREVIAS (orden inverso a sus dependencias)
-- ----------------------------------------------------------------------------

DROP TABLE IF EXISTS detalles_pedido CASCADE;
DROP TABLE IF EXISTS pedidos CASCADE;
DROP TABLE IF EXISTS clientes CASCADE;
DROP TABLE IF EXISTS libros_autores CASCADE;
DROP TABLE IF EXISTS libros CASCADE;
DROP TABLE IF EXISTS autores CASCADE;
DROP TABLE IF EXISTS categorias CASCADE;


-- ----------------------------------------------------------------------------
-- 3. CREACIÓN DE TABLAS
-- ----------------------------------------------------------------------------

-- Categorías
CREATE TABLE categorias (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(50) NOT NULL UNIQUE,
    descripcion TEXT,
    activa BOOL DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Autores
CREATE TABLE autores (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    apellidos VARCHAR(100),
    nacionalidad VARCHAR(50),
    fecha_nacimiento DATE,
    biografia TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    -- Restricción compuesta
    CONSTRAINT uq_autores UNIQUE (nombre, apellidos, fecha_nacimiento)
);

-- Libros
CREATE TABLE libros (
    id SERIAL PRIMARY KEY,
    titulo VARCHAR(200) NOT NULL,
    isbn VARCHAR(13) UNIQUE,
    precio DECIMAL(10, 2) NOT NULL CHECK (precio >= 0),
    stock INTEGER DEFAULT 0 CHECK (stock >= 0),
    paginas INTEGER CHECK (paginas > 0),
    idioma VARCHAR(50) DEFAULT 'Español',
    fecha_publicacion DATE,
    categoria_id INTEGER REFERENCES categorias(id) ON DELETE SET NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Relación libros-autores (N:M)
CREATE TABLE libros_autores (
    libro_id INTEGER NOT NULL REFERENCES libros(id) ON DELETE CASCADE,
    autor_id INTEGER NOT NULL REFERENCES autores(id) ON DELETE CASCADE,
    rol VARCHAR(50) DEFAULT 'Autor' CHECK (rol IN ('Autor', 'Coautor', 'Editor', 'Traductor', 'Ilustrador')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (libro_id, autor_id)
);

-- Clientes
CREATE TABLE clientes (
    id SERIAL PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    apellidos VARCHAR(100) NOT NULL,
    email VARCHAR(150) NOT NULL UNIQUE
        CONSTRAINT chk_clientes_email CHECK (email ~* '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$'),
    telefono VARCHAR(20),
    direccion TEXT,
    ciudad VARCHAR(100),
    codigo_postal VARCHAR(10),
    pais VARCHAR(50) DEFAULT 'España',
    fecha_registro DATE DEFAULT CURRENT_DATE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Pedidos
CREATE TABLE pedidos (
    id SERIAL PRIMARY KEY,
    numero_pedido VARCHAR(20) UNIQUE,
    cliente_id INTEGER NOT NULL REFERENCES clientes(id) ON DELETE RESTRICT,
    fecha_pedido TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    estado VARCHAR(20) DEFAULT 'pendiente',
    direccion_envio TEXT,
    ciudad_envio VARCHAR(100) NOT NULL,
    codigo_postal_envio VARCHAR(10),
    pais_envio VARCHAR(50) DEFAULT 'España',
    subtotal DECIMAL(10, 2) DEFAULT 0 CHECK (subtotal >= 0),
    impuestos DECIMAL(10, 2) DEFAULT 0 CHECK (impuestos >= 0),
    gastos_envio DECIMAL(10, 2) DEFAULT 0 CHECK (gastos_envio >= 0),
    total DECIMAL(10, 2) DEFAULT 0 CHECK (total >= 0),
    notas TEXT,
    fecha_envio TIMESTAMP,
    fecha_entrega TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_estado_valido CHECK (estado IN ('pendiente', 'confirmado', 'procesando', 'enviado', 'entregado', 'cancelado'))
);

-- Detalles de pedido
CREATE TABLE detalles_pedido (
    id SERIAL PRIMARY KEY,
    pedido_id INTEGER NOT NULL REFERENCES pedidos(id) ON DELETE CASCADE,
    libro_id INTEGER NOT NULL REFERENCES libros(id) ON DELETE RESTRICT,
    cantidad INTEGER NOT NULL CHECK (cantidad > 0),
    precio_unitario DECIMAL(10, 2) NOT NULL CHECK (precio_unitario >= 0),
    descuento DECIMAL(5, 2) DEFAULT 0 CHECK (descuento >= 0 AND descuento <= 100),
    subtotal_linea DECIMAL(10, 2) NOT NULL CHECK (subtotal_linea >= 0),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT uq_pedido_libro UNIQUE (pedido_id, libro_id)
);