-- =============================================================================
-- 05 · Índices, Full-Text Search, Vistas, Funciones y Triggers
-- Dialecto: PostgreSQL | Esquema de referencia: Bookify
-- =============================================================================


-- -----------------------------------------------------------------------------
-- 1. ÍNDICES (B-tree y Hash)
-- -----------------------------------------------------------------------------

-- Índice B-tree (tipo por defecto): acelera joins, filtros y ordenaciones
CREATE INDEX idx_libros_categoria_id
ON libros (categoria_id);

-- Consulta de rango (BETWEEN) y ordenación (un índice B-tree en precio la optimizaría)
SELECT
    titulo,
    precio,
    stock
FROM libros
WHERE precio BETWEEN 10 AND 15
ORDER BY precio;

-- Índice Hash: optimizado únicamente para comparaciones de igualdad exacta (=)
CREATE INDEX idx_clientes_email_hash
ON clientes USING HASH (email);


-- -----------------------------------------------------------------------------
-- 2. FULL-TEXT SEARCH (tsvector, tsquery e índice GIN)
-- -----------------------------------------------------------------------------

-- Ejemplo de cómo transforma PostgreSQL una búsqueda en español
SELECT to_tsquery('spanish', 'ciencia & ficción');

-- Índice GIN sobre el vector de texto procesado en español
CREATE INDEX idx_autores_biografia_gin
ON autores USING GIN (to_tsvector('spanish', biografia));

-- Búsqueda de texto completo usando el operador de coincidencia @@
SELECT
    nombre || ' ' || apellidos AS autor,
    nacionalidad,
    LEFT(biografia, 100) || '...' AS biografia_preview
FROM autores
WHERE to_tsvector('spanish', biografia) @@ to_tsquery('spanish', 'premio & nobel');

-- Cómo leer el operador @@:
--   to_tsvector('spanish', biografia)  @@  to_tsquery('spanish', 'premio & nobel')
--   \_______________________________/  \/  \_____________________________________/
--    1. Normaliza el texto en español   |   3. Normaliza tu búsqueda en español
--                                  2. ¿Coincide? (TRUE / FALSE)


-- -----------------------------------------------------------------------------
-- 3. VISTAS (VIEW)
-- -----------------------------------------------------------------------------

-- Guarda la consulta con nombre; se ejecuta con datos en tiempo real al consultarla
CREATE OR REPLACE VIEW vista_libros_baratos AS
SELECT
    titulo,
    precio,
    stock
FROM libros
WHERE precio < 20;

-- Ejemplo de consulta sobre una vista preexistente (requiere vista_dashboard_pedidos)
SELECT
    numero_pedido,
    cliente,
    dias_desde_pedido,
    estado_visual
FROM vista_dashboard_pedidos
WHERE requiere_atencion = TRUE
ORDER BY dias_desde_pedido DESC;


-- -----------------------------------------------------------------------------
-- 4. FUNCIONES (LANGUAGE SQL)
-- -----------------------------------------------------------------------------

-- Calcula el precio con IVA general (21 %; para libros en España sería 4 % -> 1.04)
CREATE OR REPLACE FUNCTION calcular_precio_con_iva(precio_base DECIMAL)
RETURNS DECIMAL AS $$
    SELECT ROUND(precio_base * 1.21, 2);
$$ LANGUAGE SQL IMMUTABLE;

SELECT
    titulo,
    precio AS precio_sin_iva,
    calcular_precio_con_iva(precio) AS precio_con_iva
FROM libros;

-- Clasifica un libro según su rango de precio usando CASE
CREATE OR REPLACE FUNCTION clasificar_libro_por_precio(precio DECIMAL)
RETURNS TEXT AS $$
    SELECT CASE
        WHEN precio IS NULL THEN 'sin precio'
        WHEN precio < 10    THEN 'economico'
        WHEN precio <= 20   THEN 'precio medio'
        WHEN precio <= 40   THEN 'PRECIO ALTO'
        ELSE 'Premium'
    END;
$$ LANGUAGE SQL IMMUTABLE;

SELECT
    titulo,
    precio,
    clasificar_libro_por_precio(precio) AS rango_precio
FROM libros;


-- -----------------------------------------------------------------------------
-- 5. TRIGGERS (PL/pgSQL)
-- -----------------------------------------------------------------------------
-- Nota: requiere que la tabla libros tenga la columna actualizado_en (TIMESTAMP/TIMESTAMPTZ).

-- Paso 1: función trigger que valida el precio y sella la fecha de modificación
CREATE OR REPLACE FUNCTION validar_y_sellar_libro()
RETURNS TRIGGER AS $$
BEGIN
    IF NEW.precio < 0 THEN
        RAISE EXCEPTION 'El precio no puede ser negativo (%)', NEW.precio;
    END IF;

    NEW.actualizado_en := NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Paso 2: vincular la función a la tabla libros
CREATE TRIGGER trg_libros_validar
BEFORE INSERT OR UPDATE ON libros
FOR EACH ROW
EXECUTE FUNCTION validar_y_sellar_libro();
