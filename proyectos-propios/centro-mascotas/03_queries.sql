-- =============================================================================
-- 03_queries.sql · Consultas (PostgreSQL)
-- =============================================================================

-- Enunciado: Listado de todas las mascotas registradas con su nombre, dueño
-- (nombre y apellidos), especie, raza y edad actual. Si no tiene raza asignada,
-- mostrar 'Mestizo'. Ordenado alfabéticamente por dueño y luego por nombre
-- de la mascota
SELECT
    m.nombre AS mascota,
    c.nombre || ' ' || c.apellidos AS dueño,
    e.nombre AS especie,
    CASE
        WHEN r.nombre IS NULL THEN 'Mestizo'
        ELSE r.nombre
    END AS raza, -- Alternativa equivalente: COALESCE(r.nombre, 'Mestizo') AS raza
    AGE(m.fecha_nacimiento) AS edad
FROM mascotas AS m
JOIN clientes AS c
    ON c.id = m.cliente_id
JOIN especies AS e
    ON e.id = m.especie_id
LEFT JOIN razas AS r
    ON r.id = m.raza_id
ORDER BY dueño ASC, m.nombre ASC;
