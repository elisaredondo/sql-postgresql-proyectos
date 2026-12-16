# 01 · Bookify — Base de Datos Relacional en PostgreSQL

Implementación paso a paso de la base de datos de una tienda de libros online (`categorias`, `autores`, `libros`, `libros_autores`, `clientes`, `pedidos` y `detalles_pedido`).

## Contenido actual

- **`01_schema.sql`**: Creación de tablas, claves primarias y foráneas, reglas de integridad referencial (`ON DELETE CASCADE`, `SET NULL`, `RESTRICT`) y restricciones (`UNIQUE`, `CHECK` con expresiones regulares).
- **`02_consultas.sql`**: Consultas de práctica con filtros, funciones de texto, agregaciones (`GROUP BY`, `HAVING`), combinaciones de tablas (`JOIN`, `LEFT JOIN`) y operadores de conjuntos (`UNION`, `UNION ALL`, `EXCEPT`).

## Hoja de ruta del proyecto

- [x] Diseño del esquema relacional y restricciones (`01_schema.sql`)
- [x] Consultas, agrupaciones, `JOIN` y operadores de conjuntos (`02_consultas.sql`)
- [ ] Manipulación de datos (`UPDATE`, `DELETE`, `TRUNCATE`, `RETURNING`) y transacciones
- [ ] Operaciones con fechas/horas y almacenamiento de archivos
- [ ] Subconsultas, CTEs (`WITH`) y expresiones `CASE`
- [ ] Optimización mediante índices (B-Tree, Hash, GIN y búsqueda de texto)
- [ ] Vistas, vistas materializadas, funciones en PL/pgSQL y triggers
- [ ] Agente Text-to-SQL con Vanna AI, gestión por CLI (`psql`) y conexión segura desde Python
