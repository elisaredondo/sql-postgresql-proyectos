# 01 · Bookify — Base de Datos Relacional en PostgreSQL

Implementación incremental de la base de datos de una tienda de libros online (`categorias`, `autores`, `libros`, `libros_autores`, `clientes`, `pedidos` y `detalles_pedido`). *(En desarrollo activo.)*

## Contenido actual

- [x] **`01_schema.sql`**: Creación de tablas, claves primarias y foráneas, reglas de integridad referencial (`ON DELETE CASCADE`, `SET NULL`, `RESTRICT`) y restricciones (`UNIQUE`, `CHECK` con expresiones regulares).
- [x] **`02_consultas.sql`**: Consultas de análisis y filtrado sobre el catálogo y los pedidos, funciones de texto, agregaciones (`GROUP BY`, `HAVING`), combinaciones de tablas (`JOIN`, `LEFT JOIN`) y operadores de conjuntos (`UNION`, `UNION ALL`, `EXCEPT`).
- [x] **`03_dml_y_transacciones.sql`**: Respaldo de tablas, actualizaciones y borrados avanzados (`UPDATE ... FROM`, `DELETE ... USING`, `RETURNING`), normalización de texto, `TRUNCATE` (comentado por seguridad) y transacciones atómicas (`BEGIN`, `SAVEPOINT`, `COMMIT` y `ROLLBACK`).

## Próximos pasos

Ampliación del esquema con control temporal y almacenamiento de archivos, consultas avanzadas (CTEs y lógica condicional), optimización con índices, automatización mediante vistas, funciones en PL/pgSQL y triggers, e integración con Python mediante `psql` y un agente Text-to-SQL con Vanna AI.

## Contexto

Implementación propia desarrollada de forma incremental como portfolio de aprendizaje, tomando como base el caso práctico y los contenidos de *Aprende SQL y Bases de Datos desde Cero con PostgreSQL y MySQL* (Udemy).
