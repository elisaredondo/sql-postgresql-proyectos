-- ============================================================================
-- BOOKIFY - CONSULTAS DE PRÁCTICA (PostgreSQL)
-- ============================================================================

SET search_path TO public;

-- ----------------------------------------------------------------------------
-- 1. CÁLCULOS, FILTROS Y FUNCIONES DE TEXTO
-- ----------------------------------------------------------------------------

-- Libros con stock inferior a 20 unidades y cuántas faltan para reponer
SELECT 
    id AS libro_id,
    titulo,
    stock,
    (20 - stock) AS unidades_a_reponer
FROM libros
WHERE stock < 20
ORDER BY unidades_a_reponer DESC;

-- Líneas de pedido con importe bruto mayor de 40 €
SELECT 
    pedido_id,
    libro_id,
    cantidad,
    precio_unitario,
    (precio_unitario * cantidad) AS importe_bruto_pedido
FROM detalles_pedido
WHERE (precio_unitario * cantidad) > 40
ORDER BY importe_bruto_pedido DESC;

-- Título e idioma concatenados
SELECT 
    CONCAT(titulo, ' (', idioma, ')') AS titulo_idioma,
    precio,
    stock
FROM libros
ORDER BY titulo ASC;


-- ----------------------------------------------------------------------------
-- 2. AGRUPACIONES (GROUP BY Y HAVING)
-- ----------------------------------------------------------------------------

-- Pedidos e ingresos por ciudad (sin cancelados, entre 2 y 9 pedidos)
SELECT  
    ciudad_envio,
    COUNT(*) AS numero_pedidos,
    SUM(total) AS ingresos
FROM pedidos
WHERE estado != 'cancelado'
GROUP BY ciudad_envio
HAVING COUNT(*) >= 2 AND COUNT(*) < 10
ORDER BY numero_pedidos DESC;


-- ----------------------------------------------------------------------------
-- 3. COMBINACIÓN DE TABLAS (JOIN)
-- ----------------------------------------------------------------------------

-- Libros con su categoría (incluyendo los que no tienen categoría asignada)
SELECT 
    l.titulo,
    l.precio,
    COALESCE(c.nombre, 'Sin categoría') AS categoria
FROM libros AS l
LEFT JOIN categorias AS c ON l.categoria_id = c.id
ORDER BY l.titulo ASC;

-- Desglose completo de cada pedido (cliente, fecha y libros comprados)
SELECT
    p.numero_pedido,
    c.nombre || ' ' || c.apellidos AS cliente,
    p.fecha_pedido,
    l.titulo,
    dp.cantidad,
    dp.precio_unitario,
    dp.subtotal_linea
FROM pedidos AS p
JOIN clientes AS c ON p.cliente_id = c.id
JOIN detalles_pedido AS dp ON p.id = dp.pedido_id
JOIN libros AS l ON dp.libro_id = l.id
ORDER BY p.numero_pedido ASC, l.titulo ASC;

-- Unidades e importe vendido por línea y categoría
SELECT 
    l.titulo,
    c.nombre AS categoria,
    dp.cantidad,
    dp.subtotal_linea
FROM libros AS l
JOIN categorias AS c ON l.categoria_id = c.id
JOIN detalles_pedido AS dp ON l.id = dp.libro_id
ORDER BY dp.subtotal_linea DESC;

-- Total de libros comprados y gasto acumulado por cliente
SELECT
    cl.nombre,
    cl.apellidos,
    SUM(dp.cantidad) AS total_libros,
    SUM(dp.subtotal_linea) AS total_gastado
FROM clientes AS cl
JOIN pedidos AS p ON cl.id = p.cliente_id
JOIN detalles_pedido AS dp ON p.id = dp.pedido_id
GROUP BY cl.id, cl.nombre, cl.apellidos
ORDER BY total_gastado DESC;


-- ----------------------------------------------------------------------------
-- 4. OPERADORES DE CONJUNTOS (UNION, UNION ALL Y EXCEPT)
-- ----------------------------------------------------------------------------

-- Listado conjunto de autores y clientes
SELECT
    nombre,
    apellidos,
    'Autor' AS tipo
FROM autores

UNION

SELECT
    nombre,
    apellidos,
    'Cliente' AS tipo
FROM clientes

ORDER BY apellidos ASC, nombre ASC;

-- Categorías que tienen libros en catálogo pero ninguna venta
SELECT c.nombre AS categoria_sin_ventas
FROM categorias AS c
JOIN libros AS l ON c.id = l.categoria_id

EXCEPT

SELECT c.nombre
FROM categorias AS c
JOIN libros AS l ON c.id = l.categoria_id
JOIN detalles_pedido AS dp ON l.id = dp.libro_id

ORDER BY categoria_sin_ventas ASC;

-- Combinación de novedades y libros con 10 o más unidades vendidas
SELECT
    'Novedad' AS destacado,
    l.titulo,
    c.nombre AS categoria,
    l.precio,
    0 AS unidades_vendidas
FROM libros AS l
JOIN categorias AS c ON l.categoria_id = c.id
WHERE l.created_at >= CURRENT_DATE - INTERVAL '1000 days'

UNION ALL

SELECT
    'Bestseller' AS destacado,
    l.titulo,
    c.nombre AS categoria,
    l.precio,
    SUM(dp.cantidad) AS unidades_vendidas
FROM libros AS l
JOIN categorias AS c ON l.categoria_id = c.id
JOIN detalles_pedido AS dp ON l.id = dp.libro_id
GROUP BY l.id, l.titulo, c.nombre, l.precio
HAVING SUM(dp.cantidad) >= 10

ORDER BY destacado ASC, unidades_vendidas DESC;

-- Combinación de clientes con gasto superior a 50 € y clientes registrados desde marzo de 2024
SELECT
    'VIP' AS segmento,
    cl.nombre,
    cl.apellidos,
    SUM(dp.subtotal_linea) AS valor
FROM clientes AS cl
JOIN pedidos AS p ON cl.id = p.cliente_id
JOIN detalles_pedido AS dp ON p.id = dp.pedido_id
GROUP BY cl.id, cl.nombre, cl.apellidos
HAVING SUM(dp.subtotal_linea) > 50

UNION ALL

SELECT
    'Nuevo' AS segmento,
    cl.nombre,
    cl.apellidos,
    0 AS valor
FROM clientes AS cl
WHERE cl.fecha_registro >= '2024-03-01'

ORDER BY segmento ASC, valor DESC;