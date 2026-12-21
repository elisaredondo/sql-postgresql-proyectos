# Centro de Mascotas (PostgreSQL)

Base de datos relacional propia *(en desarrollo)* diseñada y probada en **PostgreSQL 18** para gestionar una cadena de centros de mascotas con tienda de productos, peluquería y veterinario.

## Idea y evolución del diseño

El objetivo es modelar varios centros repartidos en distintas ciudades, con stock independiente por tienda, un catálogo de productos ampliable, gestión de citas y recibos capaces de combinar compras y servicios en la misma factura.

El borrador inicial separaba los artículos en tablas distintas (`piensos`, `collares`, `cepillos`), los servicios en tablas espejo (`veterinarios`, `peluquerias`) y las citas en dos tablas (disponibles y agendadas). Al normalizar el modelo, el esquema quedó en **14 tablas** sin duplicidades y preparado para incorporar nuevas especies, tipos de producto, servicios o centros añadiendo filas en lugar de modificar la estructura.

## Decisiones de diseño clave

- **Catálogo unificado y stock por centro:** `tipo_producto` agrupa las categorías ampliables y `productos` centraliza todos los artículos en una única tabla (`especie_id` opcional si sirve para varias especies). La tabla puente `stock_productos` controla la cantidad disponible de cada producto en cada centro sin crear una tabla por tienda.
- **Mascotas mestizas admitidas:** `raza_id` es opcional (`NULL`) en `mascotas`, manteniendo `especie_id` obligatoria para no perder nunca la especie del animal.
- **Edad sin desfase temporal:** se almacena `fecha_nacimiento` con la restricción `fecha_nacimiento <= CURRENT_DATE`, calculando la edad al vuelo en consulta con `AGE(fecha_nacimiento)`.
- **Tarifas configurables por centro:** `centro_servicios.precio` es opcional; si es `NULL`, se aplica `tipo_servicio.precio_base`.
- **Agenda sin solapamientos:** el estado de `citas` está acotado (`disponible`, `agendada`, `completada`, `cancelada`) y el índice único parcial `uq_citas_activas` impide dos citas no canceladas a la misma hora para el mismo centro y servicio.
- **Recibos mixtos e integridad de líneas:** `tickets` (cabecera) y `detalle_ticket` (líneas) permiten facturar productos y citas juntos. Cada línea guarda `precio_unitario` para conservar el importe histórico, exige tener **solo** `producto_id` o **solo** `cita_id` (`CHECK ((producto_id IS NULL) <> (cita_id IS NULL))`), fuerza `cantidad = 1` cuando es una cita, marca `cita_id` como `UNIQUE` para no cobrarla dos veces e incluye el índice único parcial `uq_detalle_ticket_producto` para evitar líneas duplicadas del mismo producto en un ticket.
- **Integridad al borrar:** se usa `ON DELETE CASCADE` únicamente en las tablas puente sin historial (`stock_productos`, `centro_servicios`) y en `detalle_ticket.ticket_id`; en el resto aplica el comportamiento por defecto de PostgreSQL para proteger el histórico.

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
├── 02_seed.sql
└── 03_queries.sql
```

- [x] `01_schema.sql` — Esquema DDL ejecutable con las 14 tablas, restricciones e índices únicos parciales
- [x] Diagrama ER en Mermaid integrado en el README
- [x] `02_seed.sql` — Datos de prueba realistas (mascotas mestizas, stock por centro, citas y tickets mixtos) y pruebas comentadas de restricciones
- [ ] `03_queries.sql` — Consultas de negocio con enunciado sobre catálogo, stock, disponibilidad de citas y facturación *(en progreso)*
- [ ] Posibles mejoras futuras: FK compuesta `(raza_id, especie_id)` en `mascotas`, FK `(centro_id, tipo_servicio_id)` en `citas`, vistas de facturación y trigger de descuento de stock
## Cómo ejecutarlo

Crea una base de datos vacía llamada `centro_mascotas` y ejecuta los scripts en orden desde el Query Tool de pgAdmin 4 o con `psql`:

```bash
psql -d centro_mascotas -f 01_schema.sql
psql -d centro_mascotas -f 02_seed.sql
```

## Uso de IA

Se ha utilizado IA como apoyo para generar los datos ficticios de prueba (`02_seed.sql`), revisar el formato Markdown, corregir erratas y validar el diseño y las consultas.

```bash
psql -d centro_mascotas -f 01_schema.sql
```

