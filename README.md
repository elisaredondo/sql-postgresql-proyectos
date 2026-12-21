# Proyectos de SQL y Bases de Datos Relacionales (PostgreSQL)

Portfolio y cuaderno de apuntes en PostgreSQL con esquemas, anotaciones técnicas, consultas SQL e integración básica con Python. *(Completado — diciembre 2026.)*

> **Nota:** Los archivos de este repositorio están organizados como apuntes y consultas de referencia por bloques; **no están pensados para ejecutarse de arriba abajo en una sola pasada**, ya que agrupan definiciones, ejemplos didácticos y pruebas que pueden depender de objetos o columnas previas.

## Proyectos

### 01 · Bookify (`01-proyecto-bookify/`)

Base de datos relacional para una librería online (`categorias`, `autores`, `libros`, `libros_autores`, `clientes`, `pedidos`, `detalles_pedido`). Cada archivo recoge apuntes prácticos, explicaciones y consultas trabajadas por tema:

- [x] **`01_schema.sql`**: Esquema DDL, claves primarias/foráneas, integridad referencial (`ON DELETE CASCADE`, `SET NULL`, `RESTRICT`) y restricciones (`UNIQUE`, `CHECK` con regex).
- [x] **`02_consultas.sql`**: Filtrado, funciones de texto, agregaciones (`GROUP BY`, `HAVING`), `JOIN`/`LEFT JOIN` y operadores de conjuntos (`UNION`, `EXCEPT`).
- [x] **`03_dml_y_transacciones.sql`**: Respaldos, `UPDATE ... FROM`, `DELETE ... USING`, `RETURNING`, normalización de texto, `TRUNCATE` y transacciones (`BEGIN`, `SAVEPOINT`, `COMMIT`, `ROLLBACK`).
- [x] **`04_subconsultas_ctes_y_case.sql`**: Subconsultas (escalares, correlacionadas, en `FROM` y `SELECT`), `IN`/`NOT EXISTS`, CTEs encadenadas (`WITH`) y lógica condicional con `CASE WHEN`.
- [x] **`05_indices_vistas_funciones_y_triggers.sql`**: Índices (`B-tree`, `Hash`, `GIN`), Full-Text Search (`to_tsvector`, `to_tsquery`, `@@`), vistas (`VIEW`), funciones en SQL puro (`IMMUTABLE`, `CASE`) y triggers en PL/pgSQL (`BEFORE INSERT OR UPDATE`, `RAISE EXCEPTION`).
- [x] **`06_cli_psql_y_python.md`**: Apuntes sobre uso de la CLI (`psql`), distinción cliente vs. servidor (`\i` y `\copy` frente a `COPY` y `pg_read_file()`), ejecución de scripts `.sql`, importación/exportación CSV e integración con Python mediante `psycopg` 3 (tuplas, `dict_row`, `executemany` y prevención de SQL Injection con `%s` y `sql.Identifier`).

## Stack tecnológico

- **Motor y entorno:** PostgreSQL, pgAdmin 4, CLI (`psql`)
- **Lenguajes y librerías:** SQL, PL/pgSQL, Python (`psycopg` 3)
- **Control de versiones:** Git, GitHub

## Contexto

Apuntes propios, código comentado y consultas practicadas de forma incremental a partir del caso práctico de *Aprende SQL y Bases de Datos desde Cero con PostgreSQL y MySQL* (Udemy). Se ha utilizado IA únicamente como apoyo de edición para revisar formato Markdown, erratas y legibilidad de las anotaciones.
