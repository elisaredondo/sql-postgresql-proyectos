# 05 · CLI (`psql`) y Conexión desde Python (`psycopg`)

Apuntes sobre el uso de PostgreSQL desde la terminal (`psql`), importación/exportación de CSV y acceso programático seguro desde Python con `psycopg` 3.

> **Seguridad:** No incluir contraseñas reales, cadenas de conexión con credenciales ni archivos `.env` / `.venv` en el repositorio.

---

## 1. Conexión y meta-comandos esenciales en `psql`

Para conectarse pidiendo la contraseña de forma interactiva (sin escribirla en la terminal):

```bash
psql -U USUARIO -d BASE_DE_DATOS
```

Alternativa con URI (sin guardar credenciales reales en documentación):

```bash
psql "postgresql://USUARIO:PASSWORD@HOST:PUERTO/BASE_DE_DATOS"
```

### Meta-comandos principales (empiezan por `\`)

| Comando | Qué hace |
| :--- | :--- |
| `\l` | Lista todas las bases de datos. |
| `\c nombre_bd` | Cambia la conexión a otra base de datos (ej.: `\c pagila`, `\c bookify`). |
| `\dt` | Lista las tablas del esquema actual (`search_path`). |
| `\d nombre_tabla` | Muestra la estructura de una tabla (columnas, tipos, índices, restricciones). |
| `\df` | Lista las funciones disponibles. |
| `\dv` / `\dn` | Lista vistas (`\dv`) y esquemas (`\dn`). |
| `\dy` | Lista *event triggers* (disparadores de eventos). |
| `\du` | Lista los roles (usuarios y permisos). |
| `\conninfo` | Muestra los datos de la conexión actual. |
| `\q` | Sale de `psql`. |

Ejemplo de consulta SQL directa dentro de `psql`:

```sql
SELECT *
FROM autores
WHERE nacionalidad = 'Colombiano';
```

---

## 2. Regla clave: Cliente (`psql`) vs. Servidor (PostgreSQL)

* **Barra invertida (`\i`, `\copy`, `\dt`, `\l`):** son meta-comandos que ejecuta el **cliente (`psql`)** en la máquina local. Por eso, en `\i archivo.sql`, es `psql` quien lee el archivo y envía las sentencias al servidor. Si aparece `Permission denied`, el problema son los permisos del usuario del sistema operativo bajo el que corre `psql`.
* **SQL puro (`COPY`, `pg_read_file()`):** se ejecuta en el **servidor de PostgreSQL**. Las rutas y los permisos aplican al usuario del servicio de base de datos en el servidor, no al usuario local.

---

## 3. Ejecutar archivos `.sql` y trabajar con CSV

### Ejecutar un script `.sql` desde `psql`

1. Crear el archivo en la carpeta de trabajo (fuera de `psql`, por ejemplo en Windows con `notepad consulta.sql`):

```sql
SELECT
    nombre,
    apellidos,
    nacionalidad
FROM autores;
```

2. Ejecutarlo dentro de `psql`:

```sql
\i consulta.sql
```

### Exportar e importar CSV dentro de `psql` (`\copy`, lado cliente)

```sql
-- Exportar el resultado de una consulta a CSV
-- (usar DELIMITER ';' si se va a abrir directamente en Excel en español)
\copy (SELECT * FROM libros) TO 'libros.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',');

-- Importar datos desde un CSV a una tabla existente
\copy productos (nombre, precio) FROM 'ruta/al/archivo.csv' WITH (FORMAT csv, HEADER true, DELIMITER ',');
```

### Ejecutar un `.sql` y exportar a CSV en un solo comando (fuera de `psql`)

```bash
psql -U USUARIO -d BASE_DE_DATOS --csv -f consulta.sql -o resultado.csv
```

*(Útil para automatizar exportaciones desde scripts sin entrar en la sesión interactiva.)*

---

## 4. Acceso a PostgreSQL desde Python (`psycopg` 3)

### Preparación del entorno virtual

```bash
python -m venv .venv
# Windows (PowerShell): .venv\Scripts\Activate.ps1
# Linux / macOS:        source .venv/bin/activate
pip install "psycopg[binary]"
```

> En VS Code, seleccionar el intérprete de Python ubicado dentro de `.venv` para que reconozca las librerías instaladas y no dé `ModuleNotFoundError`.

### Lectura e inserción de datos

La cadena de conexión se lee desde la variable de entorno `DATABASE_URL` (formato: `postgresql://USUARIO:PASSWORD@HOST/BASE_DE_DATOS`), definida en local o en un archivo `.env` ignorado por Git.

```python
import os
import psycopg
from psycopg import sql
from psycopg.rows import dict_row

DATABASE_URL = os.getenv("DATABASE_URL")

with psycopg.connect(
    DATABASE_URL,
    options="-c search_path=public",
) as conn:

    # 1. Leer filas como tuplas (acceso por posición/índice)
    with conn.cursor() as cur:
        cur.execute("SELECT id, titulo, precio FROM libros;")
        for row in cur:
            print(f"{row[0]}: {row[1]} - ${row[2]}")

    # 2. Leer filas como diccionarios (acceso por nombre de columna)
    with conn.cursor(row_factory=dict_row) as cur:
        cur.execute("SELECT id, titulo, precio, stock FROM libros WHERE stock > 0;")
        for libro in cur:
            print(f"{libro['id']}: {libro['titulo']} - ${libro['precio']}")

    # 3. Insertar varias filas de golpe de forma segura (consulta parametrizada)
    with conn.cursor() as cur:
        autores = [
            ("Jorge Luis", "Borges", "Argentina", "1899-08-24"),
            ("Isabel", "Allende", "Chilena", "1942-08-02"),
        ]
        cur.executemany(
            """INSERT INTO autores (nombre, apellidos, nacionalidad, fecha_nacimiento)
               VALUES (%s, %s, %s, %s);""",
            autores,
        )

    # Al salir sin errores del bloque `with`, psycopg 3 hace commit automático
    # (y rollback si salta una excepción). Se deja explícito por claridad:
    conn.commit()
```

* `with psycopg.connect(...) as conn:` y `with conn.cursor() as cur:` garantizan que la conexión y el cursor se cierren siempre, incluso si ocurre un error.
* En consultas `SELECT` no hace falta llamar a `conn.commit()`; solo es necesario cuando se modifican datos (`INSERT`, `UPDATE`, `DELETE`).
* Preferir `dict_row` cuando el orden de las columnas pueda cambiar, para no depender de índices numéricos (`row[0]`, `row[1]`...).

---

## 5. Prevención de SQL Injection

Nunca concatenar ni interpolar entradas del usuario con *f-strings* en una consulta SQL. Según qué parte sea dinámica se usa un mecanismo distinto:

| Elemento dinámico | Cómo pasarlo de forma segura | Por qué funciona |
| :--- | :--- | :--- |
| **Valores / datos** (filtro `WHERE`, `VALUES`, `LIMIT`) | Marcador `%s` y tupla aparte: `(valor,)` | La plantilla SQL y los datos viajan separados al servidor; PostgreSQL fija la estructura antes de leer el valor y lo trata estrictamente como dato. |
| **Identificadores** (nombre de tabla o columna) | `sql.SQL(...).format(tabla=sql.Identifier(...))` | Envuelve el nombre en comillas dobles y escapa comillas internas, impidiendo inyectar código SQL. (Si viene de un usuario, validar además con una lista blanca.) |

```python
with psycopg.connect(
    DATABASE_URL,
    options="-c search_path=public",
) as conn:

    # Caso A: Valores dinámicos -> usar %s y pasar tupla (con coma si es un solo elemento)
    with conn.cursor() as cur:
        titulo = input("Buscar libro: ")
        cur.execute("SELECT * FROM libros WHERE titulo = %s;", (titulo,))
        for row in cur:
            print(row)

    # Caso B: Nombres de tabla o columna dinámicos -> usar sql.Identifier
    with conn.cursor() as cur:
        tabla = "libros"
        columna_orden = "precio"

        # Buena práctica si los nombres vienen de entrada externa:
        columnas_permitidas = {"precio", "titulo", "stock"}
        if columna_orden not in columnas_permitidas:
            raise ValueError(f"Columna no permitida: {columna_orden}")

        query = sql.SQL(
            "SELECT * FROM {tabla} ORDER BY {columna} DESC LIMIT %s;"
        ).format(
            tabla=sql.Identifier(tabla),
            columna=sql.Identifier(columna_orden),
        )
        cur.execute(query, (10,))
        for row in cur:
            print(row)
```

---

## 6. Mínimo recomendado en `.gitignore`

Si se añaden scripts de Python o archivos locales de configuración al repositorio:

```gitignore
.venv/
.env
__pycache__/
*.csv
```
