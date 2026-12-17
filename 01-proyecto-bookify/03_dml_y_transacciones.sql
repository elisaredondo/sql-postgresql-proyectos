-- ============================================================================
-- BOOKIFY - MODIFICACIÓN DE DATOS Y TRANSACCIONES (PostgreSQL)
-- ============================================================================

SET search_path TO public;

-- ----------------------------------------------------------------------------
-- 1. COPIA DE SEGURIDAD Y ACTUALIZACIÓN DE DATOS (UPDATE)
-- ----------------------------------------------------------------------------

-- Crear copia de seguridad de la tabla libros
CREATE TABLE libros_backup AS
SELECT * FROM libros;

-- Actualizar el precio de un libro concreto
UPDATE libros
SET precio = 9.99
WHERE id = 5;

-- Restaurar precios desde la copia de seguridad
UPDATE libros AS l
SET precio = backup.precio
FROM libros_backup AS backup
WHERE l.id = backup.id;

-- Aplicar un 10 % de descuento a los libros de la categoría 1
UPDATE libros
SET precio = precio * 0.90
WHERE categoria_id = 1;

-- Completar códigos ISBN de 10 dígitos añadiendo el prefijo '978'
UPDATE libros
SET isbn = '978' || isbn
WHERE LENGTH(isbn) = 10;

-- Guardar respaldo de nombres y unificar la categoría 'Ciencia Ficción'
ALTER TABLE categorias
ADD COLUMN nombre_backup VARCHAR(50);

UPDATE categorias
SET nombre_backup = nombre;

UPDATE categorias
SET nombre = 'Ciencia Ficción'
WHERE (LOWER(nombre) LIKE '%ciencia%ficcion'
    OR LOWER(nombre) LIKE '%ciencia%ficción')
    AND nombre <> 'Ciencia Ficción';

-- Subir un 5 % el precio de los libros de autores españoles y devolver el cambio
UPDATE libros AS l
SET precio = l.precio * 1.05
FROM libros_autores AS la
JOIN autores AS a ON la.autor_id = a.id
WHERE la.libro_id = l.id
    AND a.nacionalidad = 'Española'
RETURNING l.id, l.titulo, l.precio AS nuevo_precio;


-- ----------------------------------------------------------------------------
-- 2. ELIMINACIÓN DE DATOS (DELETE Y TRUNCATE)
-- ----------------------------------------------------------------------------

-- Eliminar un libro por título y devolver el registro eliminado
DELETE FROM libros
WHERE titulo = 'Niebla'
RETURNING id, titulo;

-- Eliminar libros de autores españoles (requiere ON DELETE CASCADE en dependencias)
DELETE FROM libros AS l
USING libros_autores AS la
JOIN autores AS a ON la.autor_id = a.id
WHERE la.libro_id = l.id
    AND a.nacionalidad = 'Española'
RETURNING l.id, l.titulo;

-- Vaciar la tabla libros y sus dependencias en cascada (comentado por seguridad)
-- TRUNCATE TABLE libros CASCADE;


-- ----------------------------------------------------------------------------
-- 3. TRANSACCIONES (BEGIN, SAVEPOINT, COMMIT Y ROLLBACK)
-- ----------------------------------------------------------------------------

-- Confirmar un pedido y descontar el stock de sus libros de forma atómica
BEGIN;

UPDATE pedidos
SET estado = 'confirmado',
    fecha_envio = CURRENT_TIMESTAMP
WHERE id = 100;

UPDATE libros AS l
SET stock = l.stock - dp.cantidad
FROM detalles_pedido AS dp
WHERE dp.libro_id = l.id
    AND dp.pedido_id = 100;

COMMIT;
-- ROLLBACK;

-- Ejemplo de SAVEPOINT: revertir un paso erróneo sin perder la operación previa
-- (Se cierra con ROLLBACK para no duplicar el descuento de stock del bloque anterior)
BEGIN;

UPDATE pedidos
SET estado = 'confirmado',
    fecha_envio = CURRENT_TIMESTAMP
WHERE id = 100;

SAVEPOINT despues_de_pedido;

UPDATE libros
SET precio = 0;

ROLLBACK TO SAVEPOINT despues_de_pedido;

UPDATE libros AS l
SET stock = l.stock - dp.cantidad
FROM detalles_pedido AS dp
WHERE dp.libro_id = l.id
    AND dp.pedido_id = 100;

ROLLBACK;
-- COMMIT;