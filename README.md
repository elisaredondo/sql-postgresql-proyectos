# Proyectos de SQL y PostgreSQL

Portfolio en PostgreSQL con proyectos propios ejecutables y apuntes prácticos de formación (modelado relacional, consultas SQL, PL/pgSQL e integración con Python).

## Proyectos propios (`proyectos-propios/`)

### Centro de Mascotas (`centro-mascotas/`) *(en desarrollo)*
Base de datos relacional para una cadena de centros de mascotas con tienda, peluquería y veterinario (14 tablas normalizadas: ubicación, clientes/mascotas, catálogo, stock por centro, citas y facturación mixta).

*Scripts ejecutables en orden: `01_schema.sql` → `02_seed.sql` → `03_queries.sql`.*

- `README.md` — Planteamiento, decisiones de diseño y diagrama E-R en Mermaid.
- `01_schema.sql` — Esquema DDL con claves primarias/foráneas, restricciones (`CHECK`, `UNIQUE`) e índices únicos parciales.
- `02_seed.sql` *(pendiente)* — Datos de prueba del dominio (incluyendo mascotas mestizas y tickets mixtos).
- `03_queries.sql` *(pendiente)* — Consultas de negocio sobre stock, disponibilidad de citas y facturación.

## Apuntes de formación (`apuntes-curso/`)

### Bookify (`01-proyecto-bookify/`) *(completado — diciembre 2026)*
Caso práctico de una librería online desarrollado en *Aprende SQL y Bases de Datos desde Cero con PostgreSQL y MySQL* (Udemy). *Organizado por bloques de referencia (no ejecutables de principio a fin en una sola pasada).*

| Archivo | Contenido principal |
| :--- | :--- |
| `01_schema.sql` | Esquema DDL, claves primarias/foráneas, integridad referencial y restricciones (`UNIQUE`, `CHECK`) |
| `02_consultas.sql` | Filtrado, funciones de texto, agregaciones (`GROUP BY`, `HAVING`), `JOIN` y conjuntos (`UNION`, `EXCEPT`) |
| `03_dml_y_transacciones.sql` | DML avanzado (`UPDATE ... FROM`, `DELETE ... USING`, `RETURNING`), `TRUNCATE` y transacciones (`SAVEPOINT`) |
| `04_subconsultas_ctes_y_case.sql` | Subconsultas, `IN`/`NOT EXISTS`, CTEs encadenadas (`WITH`) y lógica condicional (`CASE`) |
| `05_indices_vistas_funciones_y_triggers.sql` | Índices (B-tree, Hash, GIN), Full-Text Search, vistas, funciones SQL y triggers en PL/pgSQL |
| `06_cli_psql_y_python.md` | CLI (`psql`), importación/exportación CSV (`\copy`/`COPY`) e integración con Python (`psycopg` 3, prevención de SQL Injection) |

## Stack tecnológico

- **Motor y entorno:** PostgreSQL, pgAdmin 4, CLI (`psql`)
- **Lenguajes y librerías:** SQL, PL/pgSQL, Python (`psycopg` 3)
- **Control de versiones:** Git, GitHub

## Contexto

- **Proyectos propios:** Diseños desarrollados a partir de requisitos de negocio (modelado E-R, normalización y scripts ejecutables).
- **Apuntes del curso:** Código comentado y consultas practicadas de forma incremental a partir de *Aprende SQL y Bases de Datos desde Cero con PostgreSQL y MySQL* (Udemy).

*Se ha utilizado IA como apoyo de revisión (formato Markdown, erratas, legibilidad y validación del diseño).*
