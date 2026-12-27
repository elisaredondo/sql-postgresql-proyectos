# Centro de Mascotas (PostgreSQL)

Base de datos relacional propia *(en desarrollo)* diseñada y probada en **PostgreSQL 18** para gestionar una cadena de centros de mascotas con tienda de productos (física y online), peluquería y veterinario.

## Idea y evolución del diseño

El objetivo es modelar varios centros repartidos en distintas ciudades, con stock independiente por tienda, un catálogo de productos ampliable, gestión de citas y recibos capaces de combinar compras y servicios en la misma factura, además de incorporar costes, canal de venta y logística de envíos.

- **Borrador inicial → V1 (14 tablas):** partía de tablas separadas por producto (`piensos`, `collares`, `cepillos`), servicios espejo (`veterinarios`, `peluquerias`) y dos tablas de citas. Al normalizar, quedó un esquema de 14 tablas conservado como histórico en [`v1/`](v1/) ([ver documentación V1](v1/README.md)).
- **Evolución a V2 (16 tablas, versión actual):** amplía el modelo para controlar márgenes, canales de venta y envíos:
  - añade `coste` en `productos` y `coste_unitario` histórico en `detalle_ticket`;
  - incorpora `canal` (`tienda` / `online`) en `tickets`;
  - introduce la matriz origen-destino `tarifas_envio` (coste de transporte **asumido por la tienda**);
  - añade la tabla `envios` para el seguimiento logístico de pedidos online.

## Decisiones de diseño clave

- **Catálogo unificado y stock por centro:** todos los artículos comparten la tabla `productos` y se agrupan mediante `tipo_producto` (con `especie_id` opcional para productos multiespecie). El inventario de cada tienda se controla desde `stock_productos`, sin duplicar tablas.
- **Costes históricos sin distorsión:** igual que se guarda `precio_unitario` en `detalle_ticket`, se almacena `coste_unitario` en cada línea de producto para que futuros cambios en `productos.coste` no alteren el beneficio de ventas pasadas. No se fuerza `coste <= precio` en `productos` para permitir ofertas o liquidaciones.
- **Mascotas mestizas y edad sin desfase:** en `mascotas`, `raza_id` es opcional (`NULL`) pero `especie_id` es obligatoria. Se guarda `fecha_nacimiento` (impidiendo fechas futuras) y la edad se calcula al consultar.
- **Tarifas de servicios por centro:** si `centro_servicios.precio` es `NULL`, se aplica automáticamente `tipo_servicio.precio_base`.
- **Citas sin solapamientos:** los estados están acotados (`disponible`, `agendada`, `completada`, `cancelada`) y un índice único parcial impide dos citas no canceladas a la misma hora para el mismo centro y servicio.
- **Tickets mixtos y canal de venta:** `tickets` distingue entre compras en `'tienda'` y `'online'`, y `detalle_ticket` permite juntar productos y citas en una misma compra (impidiendo mezclar ambos en la misma línea, fijando `cantidad = 1` para servicios, exigiendo `coste_unitario` solo en productos y evitando duplicar una cita o un mismo producto en líneas distintas del mismo ticket).
- **Tarifas de envío como matriz relacional:** en lugar de crear una columna por ciudad, `tarifas_envio` usa clave primaria compuesta `(ciudad_origen_id, ciudad_destino_id)` —el mismo patrón que `stock_productos`— y registra el `coste_envio` que asume la tienda (envío gratuito para el cliente).
- **Seguimiento de envíos separado:** la tabla `envios` tiene relación opcional 1:1 con `tickets` (`ticket_id UNIQUE`) para evitar columnas `NULL` en compras físicas. Controla el estado (`en_tramite`, `enviado`, `recibido`, `fallido`), guarda una foto del `coste_envio` aplicado y valida la coherencia entre `fecha_envio` y `fecha_entrega` (al consultar en SQL, conviene agregar `coste_envio` sobre `envios` antes de cruzar con `detalle_ticket` para no duplicarlo en pedidos con varios productos).
- **Origen de envíos online:** en los pedidos con `canal = 'online'`, la ciudad del centro asignado al ticket (`tickets.centro_id` → `centros.ciudad_id`) actúa como `ciudad_origen_id` al cruzar con `tarifas_envio`. La matriz `tarifas_envio` incluye también rutas locales (`ciudad_origen_id = ciudad_destino_id`) para entregas dentro de la misma ciudad.
- **Criterio de ingresos y margen según estado del envío:** los pedidos con `envios.estado = 'fallido'` no computan como venta neta (reembolsados), pero su `coste_envio` sí cuenta como pérdida logística asumida por la tienda. Los pedidos `'en_tramite'` y `'enviado'` se excluyen del margen realizado o se muestran aparte como ventas en curso.
- **Borrado seguro:** `ON DELETE CASCADE` se usa solo en `stock_productos`, `centro_servicios`, `detalle_ticket.ticket_id` y `envios.ticket_id`. En el resto de tablas se mantiene el comportamiento por defecto de PostgreSQL para proteger el histórico.

> **Nota de integridad entre tablas:** las reglas de negocio «solo los tickets con `canal = 'online'` generan fila en `envios`» y «los pedidos `online` solo incluyen productos (no citas)» no se expresan con un `CHECK` entre tablas; se garantizan en la carga de datos o mediante triggers.

## Diagrama entidad-relación (V2)

```mermaid
erDiagram
    ciudades ||--o{ centros : "ubica"
    ciudades ||--o{ clientes : "reside"
    ciudades ||--o{ tarifas_envio : "origen_de"
    ciudades ||--o{ tarifas_envio : "destino_de"
    ciudades ||--o{ envios : "recibe"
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
    tickets ||--o| envios : "genera"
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
        numeric coste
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
        text canal
        timestamptz fecha
    }
    detalle_ticket {
        int id PK
        int ticket_id FK
        int producto_id FK "opcional"
        int cita_id FK "opcional, unique"
        int cantidad
        numeric precio_unitario
        numeric coste_unitario "opcional"
    }
    tarifas_envio {
        int ciudad_origen_id PK, FK
        int ciudad_destino_id PK, FK
        numeric coste_envio
    }
    envios {
        int id PK
        int ticket_id FK "unique"
        int ciudad_destino_id FK
        text direccion_envio
        numeric coste_envio
        text estado
        timestamptz fecha_envio "opcional"
        timestamptz fecha_entrega "opcional"
    }
```

## Conexión con Power BI (Análisis visual)

Esta base de datos y las consultas de `v2/03_queries.sql` están planteadas como **fuente de datos y línea base de validación** para el dashboard interactivo del repositorio de Business Intelligence ([`power-bi-proyectos`](<https://github.com/elisaredondo/power-bi-proyectos>)).

- **Fuente directa:** Power BI Desktop se conecta a esta instancia de PostgreSQL (`Import`) para construir un modelo en estrella con tabla de calendario y medidas DAX.
- **Validación cruzada:** los resultados obtenidos en `v2/03_queries.sql` (evolución mensual, estacionalidad, comparativa de canal, márgenes netos y entregas fallidas) sirven de referencia para comprobar que las medidas DAX coinciden con la lógica SQL.

## Estructura y estado actual

```text
centro-mascotas/
├── README.md          ← documentación actual (V2)
├── v1/                ← versión inicial congelada (14 tablas)
│   ├── README.md
│   ├── 01_schema.sql
│   ├── 02_seed.sql
│   └── 03_queries.sql
└── v2/                ← versión actual (16 tablas)
    ├── 01_schema.sql
    ├── generar_seed.py
    ├── 02_seed.sql
    └── 03_queries.sql
```

- [x] `v1/` — Esquema inicial de 14 tablas, datos de prueba y documentación congelada
- [x] `v2/01_schema.sql` — Esquema DDL de 16 tablas con costes, canales, tarifas de envío y seguimiento logístico
- [x] Diagrama ER en Mermaid de la V2 integrado en el README
- [x] `v2/generar_seed.py` — Script reproducible en Python (solo librería estándar, `seed = 42`) con patrones de negocio y cambios históricos
- [x] `v2/02_seed.sql` — Datos históricos de 3 años (ventas físicas y online, citas, envíos y tarifas entre ciudades)
- [ ] `v2/03_queries.sql` — *En curso*: comprobaciones de integridad y análisis de ventas/estacionalidad; pendiente añadir rentabilidad neta por canal/ciudad y tasa de entregas fallidas
- [ ] Integración con Power BI — Modelo dimensional, medidas DAX y dashboard en [`power-bi-proyectos`](<URL-de-tu-repo-power-bi>)
- [ ] Posibles mejoras futuras: FK compuesta `(raza_id, especie_id)` en `mascotas`, FK `(centro_id, tipo_servicio_id)` en `citas`, trigger de validación de canal/envío y descuento de stock

## Cómo ejecutarlo

Crea una base de datos vacía llamada `centro_mascotas_v2` y ejecuta los archivos en orden desde el Query Tool de pgAdmin 4 o con `psql`:

```bash
psql -d centro_mascotas_v2 -f v2/01_schema.sql
psql -d centro_mascotas_v2 -f v2/02_seed.sql
# En desarrollo (ejecutar bloque a bloque o al completarlo):
# psql -d centro_mascotas_v2 -f v2/03_queries.sql
```

*(Opcional: si quieres regenerar los datos semilla desde cero con la misma semilla aleatoria, ejecuta `python v2/generar_seed.py` antes de cargar `02_seed.sql`.)*

Para probar la versión anterior por separado, usa una base de datos distinta (`centro_mascotas`) siguiendo las instrucciones de [`v1/README.md`](v1/README.md).

## Uso de IA

Se ha utilizado IA como apoyo para diseñar el script reproducible de datos ficticios (`v2/generar_seed.py`, que genera `v2/02_seed.sql`), revisar el formato Markdown, corregir erratas y validar el diseño y las consultas.
