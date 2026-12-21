# Proyectos de SQL y Bases de Datos Relacionales (PostgreSQL)

Portfolio en PostgreSQL organizado en proyectos propios ejecutables y apuntes prácticos de formación, con esquemas relacionales, consultas SQL, PL/pgSQL e integración básica con Python.

## Proyectos propios (`proyectos-propios/`)

### Centro de Mascotas (`proyectos-propios/centro-mascotas/`) *(en desarrollo)*
Proyecto propio de base de datos relacional para gestionar una cadena de centros de mascotas con tienda, peluquería y veterinario (14 tablas normalizadas: ubicación, especies/razas, clientes/mascotas, catálogo unificado, stock por centro, servicios/citas y recibos mixtos).

> **Nota:** Los scripts de este proyecto están pensados para ejecutarse de arriba abajo en orden (`01_schema.sql` → `02_seed.sql` → `03_queries.sql`).

- `README.md`: Planteamiento del dominio, decisiones de diseño y diagrama entidad-relación en Mermaid.
- `01_schema.sql`: Esquema DDL ejecutable con claves primarias (simples y compuestas), claves foráneas, `ON DELETE CASCADE`, restricciones `CHECK`/`UNIQUE` e índices únicos parciales.
- `02_seed.sql` *(pendiente)*: Carga de datos de prueba realistas (incluyendo mascotas mestizas y tickets mixtos).
- `03_queries.sql` *(pendiente)*: Consultas de negocio sobre stock, disponibilidad de citas y facturación.

## Apuntes del curso (`apuntes-curso/`)

### Bookify (`apuntes-curso/01-proyecto-bookify/`) *(completado — diciembre 2026)*
Anotaciones y caso práctico del curso *Aprende SQL y Bases de Datos desde Cero con PostgreSQL y MySQL* (Udemy), basado en una librería online (`categorias`, `autores`, `libros`, `libros_autores`, `clientes`, `pedidos`, `detalles_pedido`).

> **Nota:** Estos archivos están organizados como apuntes y consultas de referencia por bloques; no están pensados para ejecutarse de arriba abajo en una sola pasada, ya que agrupan definiciones, ejemplos didácticos y pruebas que pueden depender de objetos o columnas previas.

- `01_schema.sql`: Esquema DDL, claves primarias/foráneas, integridad referencial (`ON DELETE CASCADE`, `SET NULL`, `RESTRICT`) y restricciones (`UNIQUE`, `CHECK` con regex).
- `02_consultas.sql`: Filtrado, funciones de texto, agregaciones (`GROUP BY`, `HAVING`), `JOIN`/`LEFT JOIN` y operadores de conjuntos (`UNION`, `EXCEPT`).
- `03_dml_y_transacciones.sql`: Respaldos, `UPDATE ... FROM`, `DELETE ... USING`, `RETURNING`, normalización de texto, `TRUNCATE` y transacciones (`BEGIN`, `SAVEPOINT`, `COMMIT`, `ROLLBACK`).
- `04_subconsultas_ctes_y_case.sql`: Subconsultas (escalares, correlacionadas, en `FROM` y `SELECT`), `IN`/`NOT EXISTS`, CTEs encadenadas (`WITH`) y lógica condicional con `CASE WHEN`.
- `05_indices_vistas_funciones_y_triggers.sql`: Índices (B-tree, Hash, GIN), Full-Text Search (`to_tsvector`, `to_tsquery`, `@@`), vistas (`VIEW`), funciones en SQL puro (`IMMUTABLE`, `CASE`) y triggers en PL/pgSQL (`BEFORE INSERT OR UPDATE`, `RAISE EXCEPTION`).
- `06_cli_psql_y_python.md`: Apuntes sobre uso de la CLI (`psql`), distinción cliente vs. servidor (`\i` y `\copy` frente a `COPY` y `pg_read_file()`), ejecución de scripts `.sql`, importación/exportación CSV e integración con Python mediante `psycopg` 3 (tuplas, `dict_row`, `executemany` y prevención de SQL Injection con `%s` y `sql.Identifier`).

## Stack tecnológico

- **Motor y entorno:** PostgreSQL, pgAdmin 4, CLI (`psql`)
- **Lenguajes y librerías:** SQL, PL/pgSQL, Python (`psycopg` 3)
- **Control de versiones:** Git, GitHub

## Contexto

- **Proyectos propios:** Diseños desarrollados a partir de requisitos de negocio (modelado entidad-relación, normalización y scripts ejecutables).
- **Apuntes del curso:** Código comentado y consultas practicadas de forma incremental a partir de *Aprende SQL y Bases de Datos desde Cero con PostgreSQL y MySQL* (Udemy).

Se ha utilizado IA como apoyo de revisión (formato Markdown, erratas, legibilidad y validación del diseño).
