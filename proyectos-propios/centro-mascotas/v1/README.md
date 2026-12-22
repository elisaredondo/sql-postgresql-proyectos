# Centro de Mascotas (PostgreSQL)

Base de datos relacional propia *(en desarrollo)* diseñada y probada en **PostgreSQL 18** para gestionar una cadena de centros de mascotas con tienda de productos, peluquería y veterinario.

## Idea y evolución del diseño

El objetivo es modelar varios centros repartidos en distintas ciudades, con stock independiente por tienda, un catálogo de productos ampliable, gestión de citas y recibos capaces de combinar compras y servicios en la misma factura.

El borrador inicial separaba los artículos en tablas distintas (`piensos`, `collares`, `cepillos`), los servicios en tablas espejo (`veterinarios`, `peluquerias`) y las citas en dos tablas (disponibles y agendadas). Al normalizar el modelo, el esquema quedó en **14 tablas** sin duplicidades y preparado para incorporar nuevas especies, tipos de producto, servicios o centros añadiendo filas en lugar de modificar la estructura.


## Decisiones de diseño clave

- **Catálogo unificado y stock por centro:** todos los artículos comparten la tabla `productos` y se agrupan mediante `tipo_producto` (con `especie_id` opcional para productos multiespecie). El inventario de cada tienda se controla desde `stock_productos`, sin duplicar tablas.
- **Mascotas mestizas:** en `mascotas`, `raza_id` es opcional (`NULL`), pero `especie_id` es siempre obligatoria.
- **Edad sin desfase:** en lugar de guardar la edad fija, se almacena `fecha_nacimiento` (impidiendo fechas futuras) y se calcula la edad al consultar.
- **Tarifas por centro:** si `centro_servicios.precio` es `NULL`, se aplica automáticamente `tipo_servicio.precio_base`.
- **Citas sin solapamientos:** los estados están acotados (`disponible`, `agendada`, `completada`, `cancelada`) y un índice único parcial evita dos citas no canceladas a la misma hora para el mismo centro y servicio.
- **Tickets mixtos:** `tickets` y `detalle_ticket` permiten juntar productos y citas en una misma compra guardando el `precio_unitario` de ese momento. Las restricciones impiden que una línea mezcle producto y cita a la vez, fijan `cantidad = 1` para los servicios y evitan facturar dos veces la misma cita o repetir el mismo producto en líneas distintas del mismo ticket.
- **Borrado seguro:** `ON DELETE CASCADE` se usa solo en `stock_productos`, `centro_servicios` y `detalle_ticket.ticket_id`. En el resto de tablas se deja el comportamiento por defecto de PostgreSQL para proteger el histórico.
## Diagrama entidad-relación

```mermaid
erDiagram
    ciudades ||--o{ centros : "ubica"
    ciudades ||--o{ clientes : "reside"
    especies ||--o{ razas : "agrupa"
    especies ||--o{ mascotas : "clasifica"
    especies |o--o{ productos : "aplica_a"
    razas |o--o{ mascotas : "tiene"
    clientes ||--o{ mascotas : "posee"
    clientes ||--o{ tickets : "compra"
    tipo_producto ||--o{ productos : "categoriza"
    centros ||--o{ stock_productos : "gestiona"
    productos ||--o{ stock_productos : "disponible_en"
    centros ||--o{ centro_servicios : "ofrece"
    tipo_servicio ||--o{ centro_servicios : "incluido_en"
    centros ||--o{ citas : "agenda"
    tipo_servicio ||--o{ citas : "corresponde_a"
    mascotas |o--o{ citas : "asiste"
    centros ||--o{ tickets : "emite"
    tickets ||--o{ detalle_ticket : "contiene"
    productos |o--o{ detalle_ticket : "incluido_en"
    citas |o--o| detalle_ticket : "facturada_en"

    ciudades {
        int id PK
        text nombre
    }
    especies {
        int id PK
        text nombre
    }
    tipo_producto {
        int id PK
        text nombre
    }
    tipo_servicio {
        int id PK
        text nombre
        numeric precio_base
    }
    centros {
        int id PK
        int ciudad_id FK
        text direccion
        text telefono
        text correo
    }
    razas {
        int id PK
        int especie_id FK
        text nombre
        text tamano
        text pelaje
    }
    clientes {
        int id PK
        int ciudad_id FK
        text nombre
        text apellidos
        text correo
        text telefono
        text direccion
        date fecha_registro
    }
    mascotas {
        int id PK
        int cliente_id FK
        int especie_id FK
        int raza_id FK "opcional"
        text nombre
        date fecha_nacimiento
        text color
    }
    productos {
        int id PK
        int tipo_producto_id FK
        int especie_id FK "opcional"
        text nombre
        numeric precio
        text tamano
        text edad
        text color
        text pelaje
    }
    stock_productos {
        int centro_id PK, FK
        int producto_id PK, FK
        int cantidad
    }
    centro_servicios {
        int centro_id PK, FK
        int tipo_servicio_id PK, FK
        numeric precio "opcional"
    }
    citas {
        int id PK
        int centro_id FK
        int tipo_servicio_id FK
        int mascota_id FK "opcional"
        timestamptz fecha_hora
        text estado
    }
    tickets {
        int id PK
        int cliente_id FK
        int centro_id FK
        timestamptz fecha
    }
    detalle_ticket {
        int id PK
        int ticket_id FK
        int producto_id FK "opcional"
        int cita_id FK "opcional, unique"
        int cantidad
        numeric precio_unitario
    }
```


## Estructura y estado actual

```text
centro-mascotas/
├── README.md
├── 01_schema.sql
<<<<<<< HEAD
└── 02_seed.sql
=======
├── 02_seed.sql
└── 03_queries.sql
>>>>>>> 9d5f85fafbf225d02a34f72df770b95d862a59b6
```

- [x] `v1/01_schema.sql` — Esquema DDL ejecutable con las 14 tablas, restricciones e índices únicos parciales
- [x] Diagrama ER en Mermaid integrado en el README
- [x] `02_seed.sql` — Datos de prueba realistas (mascotas mestizas, stock por centro, citas y tickets mixtos) y pruebas comentadas de restricciones
<<<<<<< HEAD
- [ ] `03_queries.sql` — Consultas de negocio sobre stock, disponibilidad de citas y facturación
=======
- [ ] `03_queries.sql` — Consultas de negocio con enunciado sobre catálogo, stock, disponibilidad de citas y facturación *(en progreso)*
>>>>>>> 9d5f85fafbf225d02a34f72df770b95d862a59b6
- [ ] Posibles mejoras futuras: FK compuesta `(raza_id, especie_id)` en `mascotas`, FK `(centro_id, tipo_servicio_id)` en `citas`, vistas de facturación y trigger de descuento de stock
## Cómo ejecutarlo

Crea una base de datos vacía llamada `centro_mascotas` y ejecuta los scripts en orden desde el Query Tool de pgAdmin 4 o con `psql`:
<<<<<<< HEAD

```bash
psql -d centro_mascotas -f 01_schema.sql
psql -d centro_mascotas -f 02_seed.sql
```

## Uso de IA

Se ha utilizado IA como apoyo para generar los datos ficticios de prueba (`02_seed.sql`), revisar el formato Markdown, corregir erratas y validar el diseño y las consultas.
=======
>>>>>>> 9d5f85fafbf225d02a34f72df770b95d862a59b6

```bash
psql -d centro_mascotas -f 01_schema.sql
psql -d centro_mascotas -f 02_seed.sql
```

## Uso de IA

Se ha utilizado IA como apoyo para generar los datos ficticios de prueba (`02_seed.sql`), revisar el formato Markdown, corregir erratas y validar el diseño y las consultas.

