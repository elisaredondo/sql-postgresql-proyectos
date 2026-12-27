# Proyectos de SQL y PostgreSQL

Portfolio en PostgreSQL con proyectos propios ejecutables y apuntes prácticos de formación (modelado relacional, consultas SQL, PL/pgSQL e integración con Python).

## Proyectos propios (`proyectos-propios/`)

### Centro de Mascotas (`centro-mascotas/`) *(en desarrollo — V2)*
Base de datos relacional en **PostgreSQL 18** para una cadena de centros de mascotas con tienda (física y online), peluquería y veterinario. La versión actual (`v2/`, **16 tablas**) incorpora costes históricos, canal de venta, matriz de tarifas de envío y seguimiento logístico, y sirve además como **fuente de datos y validación SQL** para el dashboard interactivo del repositorio [`power-bi-proyectos`](<https://github.com/elisaredondo/power-bi-proyectos>). La versión inicial de 14 tablas se conserva congelada en `v1/`.

*Scripts ejecutables de la V2: `01_schema.sql` → (`generar_seed.py` →) `02_seed.sql` → `03_queries.sql`.*

- `README.md` — Planteamiento, evolución V1 → V2, decisiones de diseño, diagrama E-R en Mermaid y relación con Power BI.
- `v1/` — Esquema inicial congelado de 14 tablas y su documentación histórica.
- `v2/01_schema.sql` — Esquema DDL de 16 tablas con claves primarias/foráneas, restricciones (`CHECK`, `UNIQUE`), costes, canales, `tarifas_envio` y `envios`.
- `v2/generar_seed.py` — Script reproducible en Python (solo librería estándar, `seed = 42`) que genera 3 años de histórico con estacionalidad y anomalías de negocio.
- `v2/02_seed.sql` — Datos históricos cargados (ventas físicas y online, citas, envíos y tarifas entre ciudades).
- `v2/03_queries.sql` *(en curso)* — Comprobaciones de integridad y análisis de ventas/estacionalidad; pendiente ampliar con rentabilidad neta y logística de envíos para contrastar las medidas DAX en Power BI.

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

- **Motor y entorno:** PostgreSQL 18, pgAdmin 4, CLI (`psql`)
- **Lenguajes y librerías:** SQL, PL/pgSQL, Python (`psycopg` 3 y librería estándar para generación reproducible de datos)
- **Visualización conectada:** Power BI Desktop (ver [`power-bi-proyectos`](<URL-de-tu-repo-power-bi>))
- **Control de versiones:** Git, GitHub

## Contexto

- **Proyectos propios:** Diseños desarrollados a partir de requisitos de negocio (modelado E-R, normalización, datos sintéticos reproducibles y scripts ejecutables conectados con análisis en Power BI).
- **Apuntes del curso:** Código comentado y consultas practicadas de forma incremental a partir de *Aprende SQL y Bases de Datos desde Cero con PostgreSQL y MySQL* (Udemy).

*Se ha utilizado IA como apoyo de revisión (formato Markdown, erratas, legibilidad, validación del diseño y generación del script reproducible de datos ficticios).*
