
-- ============================================================
-- Centro de Mascotas (V2) - Consultas SQL y comprobaciones
-- Base de datos: centro-mascotas (PostgreSQL 18)
-- ============================================================

-- ============================================================
-- 1. COMPROBACIONES DE INTEGRIDAD
-- ============================================================

-- 1.1 Ningún pedido online incluye citas
-- Listamos líneas de detalle_ticket vinculadas a tickets 'online' con cita informada.
SELECT 
	t.id as ticket_id,
	t.canal,
	dt.id as detalle_id,
	dt.cita_id
FROM tickets as t
JOIN detalle_ticket as dt ON dt.ticket_id = t.id
WHERE t.canal = 'online' AND dt.cita_id IS NOT NULL;
-- Resultado: 0 filas

-- 1.2 Solo se facturan citas con estado 'completada'
SELECT
	dt.id,
	dt.ticket_id,
	c.id,
	c.estado,
	c.fecha_hora 
FROM detalle_ticket as dt
JOIN citas as c ON c.id =  dt.cita_id
WHERE c.estado != 'completada';
-- Resultado: 0 filas
-- ============================================================
-- Centro de Mascotas (V2) - Consultas SQL y comprobaciones
-- Base de datos: centro-mascotas (PostgreSQL 18)
-- ============================================================

-- ============================================================
-- 1. COMPROBACIONES DE INTEGRIDAD
-- ============================================================

-- 1.1 Ningún pedido online incluye citas
-- Listamos líneas de detalle_ticket vinculadas a tickets 'online' con cita informada.
SELECT 
	t.id as ticket_id,
	t.canal,
	dt.id as detalle_id,
	dt.cita_id
FROM tickets as t
JOIN detalle_ticket as dt ON dt.ticket_id = t.id
WHERE t.canal = 'online' AND dt.cita_id IS NOT NULL;
-- Resultado: 0 filas

-- 1.2 Solo se facturan citas con estado 'completada'
SELECT
	dt.id,
	dt.ticket_id,
	c.id,
	c.estado,
	c.fecha_hora 
FROM detalle_ticket as dt
JOIN citas as c ON c.id =  dt.cita_id
WHERE c.estado != 'completada';
-- Resultado: 0 filas

-- ============================================================
-- 2. VENTAS, ESTACIONALIDAD Y CANAL
-- (Regla: solo tickets 'tienda' u 'online' con estado 'recibido')
-- ============================================================

-- 2.1 Evolución mensual de ventas y peso del canal online (2024-2026)
-- Mostramos mes, total de tickets, ingresos netos, ticket medio y % de tickets online.
SELECT
    DATE_TRUNC('month', t.fecha)::date AS mes,
    COUNT(DISTINCT t.id) AS total_tickets,
    ROUND(SUM(dt.cantidad * dt.precio_unitario), 2) AS ingresos_netos,
    ROUND(
        SUM(dt.cantidad * dt.precio_unitario) / COUNT(DISTINCT t.id), 2
    ) AS ticket_medio,
    ROUND(
        100.0 * COUNT(DISTINCT t.id) FILTER (WHERE t.canal = 'online') / COUNT(DISTINCT t.id), 1
    ) AS pct_tickets_online
FROM tickets AS t
JOIN detalle_ticket AS dt ON dt.ticket_id = t.id
LEFT JOIN envios AS e ON e.ticket_id = t.id
WHERE t.canal = 'tienda'
   OR e.estado = 'recibido'
GROUP BY mes
ORDER BY mes;
-- Resultado: 36 filas (dic-2026 parcial hasta el día 20); 5.856 tickets y 278.911,90 € totales.


-- 2.2 Estacionalidad mensual por tipo de producto (sin servicios)
-- Agrupamos por número de mes (1-12) y categoría para ver picos y valles de cada año.
SELECT
    EXTRACT(MONTH FROM t.fecha)::int AS mes,
    tp.nombre AS tipo_producto,
    SUM(dt.cantidad) AS unidades_vendidas,
    ROUND(SUM(dt.cantidad * dt.precio_unitario), 2) AS ingresos
FROM tickets AS t
JOIN detalle_ticket AS dt ON dt.ticket_id = t.id
LEFT JOIN envios AS e ON e.ticket_id = t.id
JOIN productos AS p ON p.id = dt.producto_id
JOIN tipo_producto AS tp ON tp.id = p.tipo_producto_id
WHERE t.canal = 'tienda'
   OR e.estado = 'recibido'
GROUP BY mes, tp.nombre
ORDER BY mes, ingresos DESC;
-- Resultado: 72 filas


-- 2.3 Comparativa anual por canal y tipo de línea (Producto vs. Servicio)
-- Desglosamos unidades e ingresos por año, canal y si la línea es producto o cita.
SELECT
    EXTRACT(YEAR FROM t.fecha)::int AS anio,
    t.canal,
    CASE
        WHEN dt.producto_id IS NOT NULL THEN 'Producto'
        ELSE 'Servicio'
    END AS tipo_linea,
    SUM(dt.cantidad) AS unidades,
    ROUND(SUM(dt.cantidad * dt.precio_unitario), 2) AS ingresos
FROM tickets AS t
JOIN detalle_ticket AS dt ON dt.ticket_id = t.id
LEFT JOIN envios AS e ON e.ticket_id = t.id
WHERE t.canal = 'tienda'
   OR e.estado = 'recibido'
GROUP BY anio, t.canal, tipo_linea
ORDER BY anio, t.canal, tipo_linea;
-- Resultado: 9 filas
