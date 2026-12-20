/* ============================================================================
   PROYECTO: Bookify (Librería Online) — PostgreSQL
   ARCHIVO:  04_subconsultas_ctes_y_case.sql
   OBJETIVO: Consultas analíticas avanzadas con subconsultas (escalares,
             correlacionadas y tablas derivadas), operadores IN / NOT EXISTS,
             Common Table Expressions (CTEs con WITH) y lógica condicional CASE.
   ============================================================================ */


-- ============================================================================
-- 1. SUBCONSULTAS ESCALARES EN WHERE
-- ============================================================================

-- 1.1 Libros con precio superior a la media del catálogo
-- La subconsulta devuelve un único valor (escalar) que se calcula primero
-- porque SQL no permite usar funciones de agregación (AVG, MAX) en WHERE.
SELECT
    titulo,
    precio
FROM libros
WHERE precio > (
    SELECT AVG(precio)
    FROM libros
)
ORDER BY precio DESC;


-- ============================================================================
-- 2. SUBCONSULTAS CORRELACIONADAS Y TABLAS DERIVADAS EN FROM
-- ============================================================================

-- 2.1 Último pedido registrado por cada cliente (fecha e importe)
-- La subconsulta interna está correlacionada: lee p.cliente_id de la consulta
-- exterior para obtener la fecha máxima de ESE cliente concreto.
-- Así evitamos el GROUP BY directo, que no permitiría arrastrar el total real
-- de esa misma fila sin mezclarlo con pedidos anteriores.
SELECT
    c.nombre,
    c.apellidos,
    ultimos.fecha_pedido,
    ultimos.total
FROM (
    SELECT
        p.cliente_id,
        p.fecha_pedido,
        p.total
    FROM pedidos AS p
    WHERE p.fecha_pedido = (
        SELECT MAX(p2.fecha_pedido)
        FROM pedidos AS p2
        WHERE p2.cliente_id = p.cliente_id
    )
) AS ultimos
JOIN clientes AS c ON ultimos.cliente_id = c.id;

-- Nota: si un cliente hizo dos pedidos el mismo día máximo, aparecerán ambos.
-- La tabla derivada en FROM también puede simplificarse haciendo el JOIN directo
-- con pedidos y dejando el mismo WHERE al final.


-- ============================================================================
-- 3. SUBCONSULTAS EN LA CLÁUSULA SELECT
-- ============================================================================

-- 3.1 Comparativa de cada libro frente al precio medio (subconsulta independiente)
-- Se calcula una sola vez y se repite en todas las filas.
SELECT
    titulo,
    precio,
    (SELECT AVG(precio) FROM libros) AS precio_promedio,
    ROUND(precio - (SELECT AVG(precio) FROM libros), 2) AS diferencia_del_promedio
FROM libros
ORDER BY diferencia_del_promedio DESC;

-- 3.2 Conteo de libros por categoría frente al total global
-- Combina una subconsulta correlacionada (cambia por fila) y una independiente
-- (fija para toda la tabla). Usar FROM categorias conserva categorías con 0 libros.
SELECT
    nombre AS categoria,
    (
        SELECT COUNT(*)
        FROM libros
        WHERE libros.categoria_id = categorias.id
    ) AS libros_en_categoria,
    (SELECT COUNT(*) FROM libros) AS total_libros
FROM categorias
ORDER BY libros_en_categoria DESC;


-- ============================================================================
-- 4. OPERADORES DE PERTENENCIA Y EXISTENCIA: IN Y NOT EXISTS
-- ============================================================================

-- 4.1 Autores que tienen al menos un libro registrado (IN)
SELECT
    nombre,
    apellidos
FROM autores
WHERE id IN (
    SELECT autor_id
    FROM libros_autores
);

-- 4.2 Clientes sin ningún pedido realizado (NOT EXISTS)
-- EXISTS / NOT EXISTS no evalúan el valor "1": solo comprueban si la subconsulta
-- devuelve al menos una fila (cortocircuita al encontrar la primera coincidencia).
SELECT
    c.nombre,
    c.apellidos
FROM clientes AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM pedidos AS p
    WHERE p.cliente_id = c.id
);

-- 4.3 Categorías cuyos libros nunca se han vendido (NOT EXISTS con JOIN interno)
-- El JOIN con libros actúa de puente porque detalles_pedido solo guarda libro_id.
SELECT
    c.id,
    c.nombre
FROM categorias AS c
WHERE NOT EXISTS (
    SELECT 1
    FROM detalles_pedido AS dp
    JOIN libros AS l ON dp.libro_id = l.id
    WHERE l.categoria_id = c.id
)
ORDER BY c.nombre ASC;


-- ============================================================================
-- 5. COMMON TABLE EXPRESSIONS (CTEs CON WITH)
-- ============================================================================
-- Se definen los alias de columna dentro del SELECT en lugar de junto al nombre
-- de la CTE para mantener compatibilidad con distintos motores y validadores SQL.

-- 5.1 Cantidad de libros caros (> 20) por categoría
WITH libros_caros AS (
    SELECT
        titulo,
        categoria_id,
        precio
    FROM libros
    WHERE precio > 20
)
SELECT
    c.nombre AS categoria,
    COUNT(*) AS cantidad_libros_caros
FROM libros_caros AS lc
JOIN categorias AS c ON lc.categoria_id = c.id
GROUP BY c.nombre
ORDER BY cantidad_libros_caros DESC;

-- 5.2 Clientes con gasto total superior al promedio general (CTEs encadenadas)
-- Se encadenan dos tablas temporales separadas por coma sin repetir WITH.
-- CROSS JOIN adjunta la única fila de promedio_gasto a cada cliente (equivale a
-- usar coma en el FROM) para poder comparar y mostrar la media en cada fila.
WITH gastos_clientes AS (
    SELECT
        c.id AS cliente_id,
        c.nombre,
        c.apellidos,
        SUM(p.total) AS total_gastado
    FROM clientes AS c
    JOIN pedidos AS p ON c.id = p.cliente_id
    GROUP BY c.id, c.nombre, c.apellidos
),
promedio_gasto AS (
    SELECT AVG(total_gastado) AS gasto_medio
    FROM gastos_clientes
)
SELECT
    gc.nombre,
    gc.apellidos,
    gc.total_gastado,
    pg.gasto_medio
FROM gastos_clientes AS gc
CROSS JOIN promedio_gasto AS pg
WHERE gc.total_gastado > pg.gasto_medio
ORDER BY gc.total_gastado DESC;


-- ============================================================================
-- 6. EXPRESIONES CONDICIONALES: CASE WHEN
-- ============================================================================

-- 6.1 Segmentación de libros por rango de precio
-- Evalúa las condiciones de arriba abajo y se detiene en la primera verdadera.
SELECT
    titulo,
    precio,
    CASE
        WHEN precio >= 50 THEN 'Premium'
        WHEN precio >= 30 THEN 'Alto'
        WHEN precio >= 15 THEN 'Medio'
        WHEN precio >= 5  THEN 'Económico'
        ELSE 'Oferta'
    END AS categoria_precio
FROM libros
ORDER BY precio DESC;

-- 6.2 Informe de inventario con múltiples columnas CASE en el mismo SELECT
SELECT
    titulo,
    stock,
    CASE
        WHEN stock = 0  THEN 'AGOTADO'
        WHEN stock < 10 THEN 'CRÍTICO'
        WHEN stock < 25 THEN 'BAJO'
        WHEN stock < 50 THEN 'NORMAL'
        ELSE 'ALTO'
    END AS estado_stock,
    CASE
        WHEN stock = 0  THEN 'Pedir urgente'
        WHEN stock < 10 THEN 'Pedir pronto'
        WHEN stock < 25 THEN 'Revisar'
        ELSE 'Sin acción'
    END AS accion
FROM libros
ORDER BY stock ASC;

-- 6.3 CTE combinada con CASE e IN para agrupar estados de envío por ciudad
-- IN ('entregado') equivale a = 'entregado'; ELSE evita valores NULL si
-- aparecieran otros estados (por ejemplo, 'cancelado').
WITH pedidos_clasificados AS (
    SELECT
        ciudad_envio AS ciudad,
        CASE
            WHEN estado IN ('entregado') THEN 'completado'
            WHEN estado IN ('enviado', 'procesando') THEN 'en proceso'
            ELSE 'otro'
        END AS estado_grupo
    FROM pedidos
)
SELECT
    ciudad,
    estado_grupo,
    COUNT(*) AS total_pedidos
FROM pedidos_clasificados
GROUP BY ciudad, estado_grupo
ORDER BY ciudad ASC, total_pedidos DESC;
