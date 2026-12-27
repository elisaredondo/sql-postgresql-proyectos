#!/usr/bin/env python3
"""Generador reproducible de datos semilla para Centro de Mascotas (Esquema V2, PostgreSQL 18).

Solo utiliza la librería estándar de Python y fija random.seed(42).
Ejecutar desde la raíz del repo o desde v2/:
    python v2/generate_seed.py
Genera v2/02_seed.sql en el mismo directorio que este script.
"""

from __future__ import annotations

import calendar
import random
import unicodedata
from collections import Counter, defaultdict
from datetime import date, datetime, timedelta, timezone
from pathlib import Path

# ============================================================
# CONFIGURACIÓN GLOBAL
# ============================================================

SEED = 42
START_DATE = date(2024, 1, 1)
END_DATE = date(2026, 12, 20)

TARGET_CLIENTES = 450
TARGET_MASCOTAS = 650
TARGET_CITAS_HIST = 1700
TARGET_CITAS_AGENDADAS = 55
TARGET_CITAS_DISPONIBLES = 45
TARGET_TICKETS = 6000

BATCH_SIZE = 500
OUTPUT_PATH = Path(__file__).resolve().parent / "02_seed.sql"

# ============================================================
# HELPERS DE FECHAS (ESPANA CET/CEST SIN DEPENDER DE TZDATA)
# ============================================================


def last_sunday(year: int, month: int) -> int:
    last_day = calendar.monthrange(year, month)[1]
    weekday = datetime(year, month, last_day).weekday()  # lun=0 .. dom=6
    return last_day - ((weekday - 6) % 7)


def spain_offset_hours(dt_utc: datetime) -> int:
    year = dt_utc.year
    dst_start = datetime(year, 3, last_sunday(year, 3), 1, 0, 0, tzinfo=timezone.utc)
    dst_end = datetime(year, 10, last_sunday(year, 10), 1, 0, 0, tzinfo=timezone.utc)
    return 2 if dst_start <= dt_utc < dst_end else 1


def local_spain_to_utc(
    year: int, month: int, day: int, hour: int, minute: int, second: int = 0
) -> datetime:
    naive = datetime(year, month, day, hour, minute, second)
    guess_utc = naive.replace(tzinfo=timezone.utc) - timedelta(hours=1)
    offset = spain_offset_hours(guess_utc)
    return naive.replace(tzinfo=timezone.utc) - timedelta(hours=offset)


def utc_to_local_date(dt_utc: datetime) -> date:
    return (dt_utc + timedelta(hours=spain_offset_hours(dt_utc))).date()


CUTOFF_UTC = local_spain_to_utc(2026, 12, 20, 22, 30, 0)
DATE_2025_START_UTC = local_spain_to_utc(2025, 1, 1, 0, 0, 0)
DATE_2026_START_UTC = local_spain_to_utc(2026, 1, 1, 0, 0, 0)

# ============================================================
# HELPERS DE FORMATEO SQL
# ============================================================


def sql_str(val: str | None) -> str:
    if val is None:
        return "NULL"
    return "'" + val.replace("'", "''") + "'"


def sql_int(val: int | None) -> str:
    return "NULL" if val is None else str(val)


def sql_num(val: float | None) -> str:
    return "NULL" if val is None else f"{val:.2f}"


def sql_date(val: date | None) -> str:
    return "NULL" if val is None else f"'{val.isoformat()}'"


def sql_timestamptz(dt_utc: datetime | None) -> str:
    if dt_utc is None:
        return "NULL"
    offset = spain_offset_hours(dt_utc)
    dt_local = dt_utc + timedelta(hours=offset)
    return f"'{dt_local.strftime('%Y-%m-%d %H:%M:%S')}+{offset:02d}:00'"


def slugify(text: str) -> str:
    norm = unicodedata.normalize("NFKD", text).encode("ascii", "ignore").decode("ascii")
    return "".join(ch for ch in norm.lower() if ch.isalnum())


def write_inserts(
    lines: list[str], table: str, cols: list[str], rows: list[str], batch_size: int = BATCH_SIZE
) -> None:
    if not rows:
        return
    col_str = ", ".join(cols)
    for i in range(0, len(rows), batch_size):
        chunk = rows[i : i + batch_size]
        lines.append(f"INSERT INTO {table} ({col_str}) VALUES")
        for idx, row in enumerate(chunk):
            sep = ";" if idx == len(chunk) - 1 else ","
            lines.append(f"    ({row}){sep}")
        lines.append("")


# ============================================================
# CATÁLOGOS FIJOS Y DATOS DE APOYO EN ESPAÑOL
# ============================================================

CIUDADES = [
    (1, "Madrid"),
    (2, "Valladolid"),
    (3, "Valencia"),
    (4, "Sevilla"),
    (5, "Barcelona"),
]

CENTROS = [
    (1, 1, "Calle de Alcalá 142, 28009 Madrid", "910123401", "madrid@centromascotas.es"),
    (2, 2, "Paseo de Zorrilla 58, 47006 Valladolid", "983123402", "valladolid@centromascotas.es"),
    (3, 3, "Avenida del Reino de Valencia 34, 46005 Valencia", "960123403", "valencia@centromascotas.es"),
    (4, 4, "Avenida de la Constitución 22, 41004 Sevilla", "954123404", "sevilla@centromascotas.es"),
    (5, 5, "Calle de Balmes 185, 08006 Barcelona", "930123405", "barcelona@centromascotas.es"),
]

CENTRO_CIUDAD = {centro_id: ciudad_id for centro_id, ciudad_id, *_ in CENTROS}
CIUDAD_CENTRO = {ciudad_id: centro_id for centro_id, ciudad_id, *_ in CENTROS}
CIUDAD_NOMBRE = {cid: nom for cid, nom in CIUDADES}

ESPECIES = [
    (1, "Perro"),
    (2, "Gato"),
    (3, "Ave"),
    (4, "Roedor"),
]

# 20 razas coherentes con su especie_id
RAZAS = [
    (1, 1, "Labrador Retriever", "Grande", "Corto"),
    (2, 1, "Pastor Alemán", "Grande", "Medio"),
    (3, 1, "Bulldog Francés", "Pequeño", "Corto"),
    (4, 1, "Golden Retriever", "Grande", "Largo"),
    (5, 1, "Beagle", "Mediano", "Corto"),
    (6, 1, "Chihuahua", "Pequeño", "Corto"),
    (7, 1, "Teckel", "Pequeño", "Corto"),
    (8, 1, "Yorkshire Terrier", "Pequeño", "Largo"),
    (9, 2, "Europeo Común", "Mediano", "Corto"),
    (10, 2, "Siamés", "Mediano", "Corto"),
    (11, 2, "Persa", "Mediano", "Largo"),
    (12, 2, "Maine Coon", "Grande", "Largo"),
    (13, 2, "Ragdoll", "Grande", "Largo"),
    (14, 2, "Bengalí", "Mediano", "Corto"),
    (15, 3, "Periquito", "Pequeño", "Corto"),
    (16, 3, "Ninfa", "Pequeño", "Medio"),
    (17, 3, "Agapornis", "Pequeño", "Corto"),
    (18, 4, "Hámster Sirio", "Pequeño", "Corto"),
    (19, 4, "Cobaya Americana", "Pequeño", "Corto"),
    (20, 4, "Chinchilla", "Pequeño", "Denso"),
]

RAZAS_POR_ESPECIE: dict[int, list[int]] = defaultdict(list)
for r_id, esp_id, *_ in RAZAS:
    RAZAS_POR_ESPECIE[esp_id].append(r_id)

TIPO_PRODUCTO = [
    (1, "Pienso"),
    (2, "Comida húmeda"),
    (3, "Accesorio"),
    (4, "Higiene"),
    (5, "Juguete"),
    (6, "Antiparasitario"),
]

TIPO_SERVICIO = [
    (1, "Peluquería", 38.00),
    (2, "Baño y corte", 45.00),
    (3, "Consulta veterinaria", 40.00),
    (4, "Vacunación", 32.00),
    (5, "Desparasitación", 22.00),
]

SERVICIO_BASE = {s_id: precio for s_id, _, precio in TIPO_SERVICIO}

# 60 productos: (id, tipo_producto_id, especie_id, nombre, precio, coste, tamano, edad, color, pelaje)
PRODUCTOS = [
    # Pienso (1-12)
    (1, 1, 1, "Pienso Adulto Pollo 12 kg", 48.90, 29.50, "Grande", "Adulto", None, None),
    (2, 1, 1, "Pienso Cachorro Cordero 3 kg", 21.50, 12.80, "Pequeño", "Cachorro", None, None),
    (3, 1, 1, "Pienso Mini Razas Pequeñas 2 kg", 16.90, 9.90, "Pequeño", "Adulto", None, None),
    (4, 1, 1, "Pienso Senior Articular 7 kg", 39.50, 23.00, "Mediano", "Senior", None, None),
    (5, 1, 2, "Pienso Gato Esterilizado Salmón 4 kg", 28.90, 16.90, None, "Adulto", None, None),
    (6, 1, 2, "Pienso Gatito Pollo y Arroz 1,5 kg", 13.50, 7.60, None, "Cachorro", None, None),
    (7, 1, 2, "Pienso Gato Pelo Largo 3 kg", 24.50, 14.20, None, "Adulto", None, "Largo"),
    (8, 1, 2, "Pienso Gato Senior Renal 2 kg", 22.90, 13.10, None, "Senior", None, None),
    (9, 1, 3, "Mixtura Semillas Periquito 1 kg", 5.80, 2.90, None, "Adulto", None, None),
    (10, 1, 3, "Pienso Extrusionado Ninfas 800 g", 8.50, 4.40, None, "Adulto", None, None),
    (11, 1, 4, "Heno y Pellets Roedores 1 kg", 7.20, 3.60, None, "Adulto", None, None),
    (12, 1, 1, "Pienso Salmón Edición Invierno 4 kg", 18.00, 22.50, "Mediano", "Adulto", None, None),
    # Comida húmeda (13-22)
    (13, 2, 1, "Pack 6 Latas Ternera Perro 400 g", 14.90, 8.70, None, "Adulto", None, None),
    (14, 2, 1, "Mousse Pollo Cachorro 200 g", 4.90, 2.60, "Pequeño", "Cachorro", None, None),
    (15, 2, 1, "Lata Pavo y Verduras 400 g", 4.50, 2.30, None, "Adulto", None, None),
    (16, 2, 1, "Sobre Salmón Piel Sensible 150 g", 3.90, 1.95, None, "Adulto", None, None),
    (17, 2, 2, "Pack 12 Sobres Gato Atún 85 g", 11.90, 6.80, None, "Adulto", None, None),
    (18, 2, 2, "Lata Gourmet Pato Gato 85 g", 4.20, 2.10, None, "Adulto", None, None),
    (19, 2, 2, "Mousse Gatito Ternera 100 g", 3.80, 1.85, None, "Cachorro", None, None),
    (20, 2, 2, "Pack 6 Latas Gato Senior Pollo", 10.50, 5.90, None, "Senior", None, None),
    (21, 2, 1, "Paté Cordero Razas Medianas 300 g", 5.20, 2.75, "Mediano", "Adulto", None, None),
    (22, 2, 2, "Tarrina Salmón y Gambas Gato 100 g", 4.60, 2.30, None, "Adulto", None, None),
    # Accesorio (23-34)
    (23, 3, 1, "Arnés Ergonómico Reflectante", 26.90, 14.20, "Mediano", None, "Negro", None),
    (24, 3, 1, "Correa Extensible 5 m", 19.90, 10.50, "Mediano", None, "Azul", None),
    (25, 3, 1, "Collar de Nylon Acolchado", 9.90, 4.90, "Pequeño", None, "Rojo", None),
    (26, 3, None, "Comedero Acero Inoxidable Antideslizante", 8.90, 4.50, "Pequeño", None, "Gris", None),
    (27, 3, None, "Bebedero Automático Fuente 2 L", 32.50, 18.00, None, None, "Blanco", None),
    (28, 3, None, "Transportín Homologado Viaje", 44.00, 25.50, "Mediano", None, "Gris", None),
    (29, 3, 2, "Rascador Torre Sisal 110 cm", 59.90, 34.00, "Grande", None, "Beige", None),
    (30, 3, 2, "Cama Cueva Suave Gato", 24.90, 13.50, "Pequeño", None, "Gris", None),
    (31, 3, 3, "Jaula Amplia con Perchas", 54.00, 31.00, "Mediano", None, "Blanco", None),
    (32, 3, 4, "Rueda Silenciosa Roedores 20 cm", 12.90, 6.80, "Pequeño", None, "Verde", None),
    (33, 3, 1, "Abrigo Impermeable Invierno", 16.50, 19.80, "Mediano", None, "Azul", None),
    (34, 3, None, "Cama Térmica Colección Anterior", 21.00, 26.00, "Grande", None, "Marrón", None),
    # Higiene (35-44)
    (35, 4, 1, "Champú Avena Piel Sensible 500 ml", 14.50, 7.60, None, None, None, "Corto"),
    (36, 4, 1, "Champú Desenredante Pelo Largo 500 ml", 16.20, 8.80, None, None, None, "Largo"),
    (37, 4, None, "Toallitas Higiénicas Neutras 60 uds", 5.90, 2.80, None, None, None, None),
    (38, 4, None, "Empapadores Absorbentes 30 uds", 11.50, 6.10, None, None, None, None),
    (39, 4, None, "Limpiador Ótico Suave 125 ml", 9.80, 4.90, None, None, None, None),
    (40, 4, 2, "Arena Aglomerante Perfumada 10 L", 13.90, 7.80, None, None, "Gris", None),
    (41, 4, None, "Cortauñas de Precisión con Tope", 8.20, 3.90, None, None, "Rojo", None),
    (42, 4, None, "Carda Deslanadora Profesional", 15.90, 8.40, None, None, "Negro", "Largo"),
    (43, 4, None, "Spray Neutralizador de Olores 500 ml", 10.90, 5.40, None, None, None, None),
    (44, 4, None, "Kit Cepillado Edición Antigua", 12.00, 14.80, None, None, "Azul", "Medio"),
    # Juguete (45-52)
    (45, 5, 1, "Pelota de Caucho Macizo", 6.90, 3.20, "Mediano", None, "Naranja", None),
    (46, 5, 1, "Cuerda Trenzada Mordedor", 7.90, 3.70, "Grande", None, "Multicolor", None),
    (47, 5, 1, "Alfombra Olfativa Interactiva", 19.50, 10.20, None, None, "Verde", None),
    (48, 5, 2, "Caña Plumas con Cascabel", 5.50, 2.50, None, None, "Amarillo", None),
    (49, 5, 2, "Pack 4 Ratones con Catnip", 6.20, 2.90, None, None, "Gris", None),
    (50, 5, 2, "Circuito Interactivo con Bolas", 18.90, 9.80, None, None, "Azul", None),
    (51, 5, 3, "Columpio de Madera con Espejo", 7.40, 3.50, "Pequeño", None, "Madera", None),
    (52, 5, 4, "Túnel Extensible Roedores", 9.20, 4.40, "Pequeño", None, "Verde", None),
    # Antiparasitario (53-60)
    (53, 6, 1, "Collar Antiparasitario Perro 65 cm", 34.90, 19.80, "Grande", "Adulto", None, None),
    (54, 6, 1, "Collar Antiparasitario Perro 48 cm", 29.90, 16.90, "Pequeño", "Adulto", None, None),
    (55, 6, 1, "Pipetas Perro Mediano 4 uds", 27.50, 15.20, "Mediano", "Adulto", None, None),
    (56, 6, 1, "Pipetas Perro Pequeño 4 uds", 23.90, 13.00, "Pequeño", "Adulto", None, None),
    (57, 6, 2, "Pipetas Gato Antipulgas 4 uds", 24.50, 13.40, None, "Adulto", None, None),
    (58, 6, 2, "Collar Antiparasitario Gato", 26.50, 14.80, None, "Adulto", None, None),
    (59, 6, None, "Spray Antiparasitario Ambiental 250 ml", 15.90, 8.60, None, None, None, None),
    (60, 6, None, "Repelente Natural Citronela 200 ml", 11.20, 5.80, None, None, None, None),
]

PROD_INFO = {
    p[0]: {
        "tipo_id": p[1],
        "especie_id": p[2],
        "nombre": p[3],
        "precio": p[4],
        "coste": p[5],
    }
    for p in PRODUCTOS
}

# 4 productos en liquidación en 2026 (precio < coste en tabla productos y en ventas de 2026)
LIQUIDACION_IDS = {12, 33, 34, 44}
PRECIO_PRE_2026_LIQ = {
    12: 36.90,
    33: 31.90,
    34: 42.90,
    44: 24.50,
}

# 10 productos que subieron de coste el 2025-01-01 (snapshot histórico en 2024)
SUBIDA_COSTE_2025_IDS = {1, 2, 3, 5, 13, 14, 23, 35, 53, 54}
COSTE_PRE_2025 = {pid: round(PROD_INFO[pid]["coste"] / 1.18, 2) for pid in SUBIDA_COSTE_2025_IDS}

# Productos baratos (margen bruto < coste envío en rutas lejanas)
PROD_BARATOS_IDS = [
    pid for pid, info in PROD_INFO.items()
    if pid not in LIQUIDACION_IDS and info["precio"] <= 11.50
]

# Centro_servicios: 10 NULL (~40%) y 15 precios específicos
CENTRO_SERVICIOS_MAP: dict[tuple[int, int], float | None] = {
    # Madrid (1) - algo más caro
    (1, 1): 44.00, (1, 2): 52.00, (1, 3): 46.00, (1, 4): None, (1, 5): None,
    # Valladolid (2) - algo más económico o base
    (2, 1): 34.00, (2, 2): None, (2, 3): 37.00, (2, 4): 29.00, (2, 5): None,
    # Valencia (3) - mezcla
    (3, 1): None, (3, 2): 46.00, (3, 3): 42.00, (3, 4): 33.00, (3, 5): None,
    # Sevilla (4) - mezcla
    (4, 1): 35.00, (4, 2): 42.00, (4, 3): None, (4, 4): None, (4, 5): 20.00,
    # Barcelona (5) - algo más caro
    (5, 1): 45.00, (5, 2): 53.00, (5, 3): 47.00, (5, 4): None, (5, 5): None,
}

EFFECTIVE_SERVICE_PRICE = {
    (c_id, s_id): (precio if precio is not None else SERVICIO_BASE[s_id])
    for (c_id, s_id), precio in CENTRO_SERVICIOS_MAP.items()
}

# Matriz tarifas_envio vigente en 2026 (5x5 incluyendo rutas locales)
TARIFAS_2026: dict[tuple[int, int], float] = {
    (1, 1): 3.50, (1, 2): 5.80, (1, 3): 6.50, (1, 4): 7.90, (1, 5): 7.40,
    (2, 1): 5.80, (2, 2): 3.20, (2, 3): 7.80, (2, 4): 8.90, (2, 5): 8.20,
    (3, 1): 6.50, (3, 2): 7.80, (3, 3): 3.40, (3, 4): 8.40, (3, 5): 6.50,
    (4, 1): 7.90, (4, 2): 8.90, (4, 3): 8.40, (4, 4): 3.40, (4, 5): 9.80,
    (5, 1): 7.40, (5, 2): 8.20, (5, 3): 6.50, (5, 4): 9.80, (5, 5): 3.80,
}

# Subida histórica de tarifas a partir de 2026-01-01 en rutas largas y hacia Sevilla
RUTAS_SUBIDA_2026 = {
    (1, 4), (4, 1),
    (2, 4), (4, 2),
    (3, 4), (4, 3),
    (5, 4), (4, 5),
    (2, 5), (5, 2),
}

TARIFAS_PRE_2026: dict[tuple[int, int], float] = {
    ruta: (round(coste - (1.80 if ruta in {(4, 5), (5, 4)} else 1.50), 2) if ruta in RUTAS_SUBIDA_2026 else coste)
    for ruta, coste in TARIFAS_2026.items()
}

# Nombres y direcciones españoles
NOMBRES = [
    "Lucía", "Martín", "Sofía", "Hugo", "Paula", "Mateo", "Valeria", "Daniel",
    "Alba", "Pablo", "Sara", "Álvaro", "Julia", "Adrián", "Noa", "Diego",
    "Elena", "Javier", "Clara", "Mario", "Irene", "David", "Carmen", "Sergio",
    "Laura", "Carlos", "Marta", "Alejandro", "Raquel", "Rubén", "Patricia", "Iván",
    "Cristina", "Jorge", "Nuria", "Marcos", "Beatriz", "Miguel", "Andrea", "Alberto",
    "Isabel", "Fernando", "Rocío", "Óscar", "Silvia", "Manuel", "Alicia", "Enrique",
]

APELLIDOS = [
    "García", "Rodríguez", "González", "Fernández", "López", "Martínez", "Sánchez", "Pérez",
    "Gómez", "Martín", "Jiménez", "Ruiz", "Hernández", "Díaz", "Moreno", "Muñoz",
    "Álvarez", "Romero", "Alonso", "Gutiérrez", "Navarro", "Torres", "Domínguez", "Vázquez",
    "Ramos", "Gil", "Ramírez", "Serrano", "Blanco", "Molina", "Morales", "Suárez",
    "Ortega", "Delgado", "Castro", "Ortiz", "Rubio", "Marín", "Sanz", "Iglesias",
]

CALLES_POR_CIUDAD = {
    1: ("280", ["Calle de Serrano", "Calle de Velázquez", "Calle de Arturo Soria", "Calle de Goya", "Calle de Bravo Murillo", "Calle de Embajadores", "Calle de López de Hoyos", "Avenida de América"]),
    2: ("470", ["Calle de Santiago", "Calle de Gamazo", "Calle de Teresa Gil", "Avenida de Palencia", "Calle de Parquesol", "Calle de María de Molina", "Calle del Campo", "Avenida de Segovia"]),
    3: ("460", ["Calle de Colón", "Calle de Ruzafa", "Avenida del Cid", "Avenida de Blasco Ibáñez", "Calle de la Paz", "Calle de San Vicente Mártir", "Gran Vía del Marqués del Turia", "Calle de Serrería"]),
    4: ("410", ["Calle de Sierpes", "Avenida de Eduardo Dato", "Calle de San Jacinto", "Calle de Asunción", "Avenida de la Buhaira", "Calle de Tetuán", "Calle de Betis", "Avenida de la Palmera"]),
    5: ("080", ["Carrer de Provença", "Carrer de Muntaner", "Carrer de Aribau", "Avenida Diagonal", "Carrer de Sants", "Gran Via de les Corts Catalanes", "Carrer del Clot", "Carrer de Valencia"]),
}

NOMBRES_MASCOTA = {
    1: ["Luna", "Max", "Nala", "Toby", "Kira", "Thor", "Lola", "Rocky", "Coco", "Bimba", "Leo", "Bruma", "Tango", "Zeus", "Mia", "Simba", "Canela", "Bruno", "Duna", "Buddy"],
    2: ["Milo", "Michi", "Lúa", "Oreo", "Nina", "Oliver", "Sombra", "Pelusa", "Puma", "Cleo", "Gato", "Nube", "Félix", "Gala", "Kiko", "Zoe", "Bola", "Chispas", "Tigre", "Misi"],
    3: ["Paco", "Kiki", "Pipo", "Lola", "Kiwi", "Sunny", "Rio", "Blue", "Pico", "Pipa", "Mango", "Flori"],
    4: ["Bolita", "Nuez", "Copito", "Pelusita", "Chispa", "Pompón", "Canelita", "Bigotes", "Ham", "Pipas", "Mochi", "Cookie"],
}

COLORES_MASCOTA = [
    "Negro", "Blanco", "Marrón", "Dorado", "Gris", "Crema", "Tricolor", "Atigrado",
    "Canela", "Manchado", "Naranja", "Bicolor", "Chocolate", "Azul grisáceo",
]


def generar_direccion(ciudad_id: int) -> str:
    prefijo, calles = CALLES_POR_CIUDAD[ciudad_id]
    calle = random.choice(calles)
    numero = random.randint(1, 185)
    piso = random.randint(1, 7)
    puerta = random.choice(["A", "B", "C", "D", "Izq", "Dcha"])
    cp = f"{prefijo}{random.randint(1, 19):02d}"
    return f"{calle} {numero}, {piso}º {puerta}, {cp} {CIUDAD_NOMBRE[ciudad_id]}"


def precio_y_coste_en_fecha(pid: int, dt_utc: datetime) -> tuple[float, float]:
    info = PROD_INFO[pid]
    if pid in LIQUIDACION_IDS:
        precio = info["precio"] if dt_utc >= DATE_2026_START_UTC else PRECIO_PRE_2026_LIQ[pid]
    else:
        precio = info["precio"]

    if pid in SUBIDA_COSTE_2025_IDS and dt_utc < DATE_2025_START_UTC:
        coste = COSTE_PRE_2025[pid]
    else:
        coste = info["coste"]

    return precio, coste


def elegir_producto_para_fecha(
    dt_utc: datetime, used_ids: set[int], solo_baratos: bool = False
) -> int:
    if solo_baratos:
        candidatos = [pid for pid in PROD_BARATOS_IDS if pid not in used_ids]
        if candidatos:
            return random.choice(candidatos)

    mes = (dt_utc + timedelta(hours=spain_offset_hours(dt_utc))).month
    en_temporada_antiparasitario = 3 <= mes <= 8
    en_2026 = dt_utc >= DATE_2026_START_UTC

    ids = []
    pesos = []
    for pid, info in PROD_INFO.items():
        if pid in used_ids:
            continue
        peso = 1.0
        if info["tipo_id"] == 6:  # Antiparasitario
            peso = 4.6 if en_temporada_antiparasitario else 0.55
        elif pid in SUBIDA_COSTE_2025_IDS:
            peso = 1.7  # Buena presencia antes y después de 2025
        elif pid in LIQUIDACION_IDS:
            peso = 1.35 if en_2026 else 0.45
        elif info["tipo_id"] in (1, 2):
            peso = 1.35
        ids.append(pid)
        pesos.append(peso)

    return random.choices(ids, weights=pesos, k=1)[0]


def main() -> None:
    random.seed(SEED)

    # ------------------------------------------------------------
    # 1. CLIENTES (450)
    # ------------------------------------------------------------
    # Reparto realista por ciudad (suma 450)
    cuotas_ciudades = {1: 120, 5: 105, 3: 85, 4: 80, 2: 60}
    ciudad_pool = []
    for cid, cnt in cuotas_ciudades.items():
        ciudad_pool.extend([cid] * cnt)
    random.shuffle(ciudad_pool)

    # Garantizar 25 clientes iniciales (5 por ciudad) el 2024-01-01
    for cid in range(1, 6):
        ciudad_pool[cid - 1] = cid
    # Ordenar los primeros 25 (5 por ciudad)
    primeros_25 = [cid for cid in range(1, 6) for _ in range(5)]
    resto_pool = ciudad_pool.copy()
    for cid in primeros_25:
        resto_pool.remove(cid)
    ciudad_clientes = primeros_25 + resto_pool

    clientes = []
    for c_id in range(1, TARGET_CLIENTES + 1):
        ciudad_id = ciudad_clientes[c_id - 1]
        nombre = random.choice(NOMBRES)
        ap1 = random.choice(APELLIDOS)
        ap2 = random.choice(APELLIDOS)
        apellidos = f"{ap1} {ap2}"
        correo = f"{slugify(nombre)}.{slugify(ap1)}.{c_id}@correo.es"
        telefono = f"6{random.randint(10, 99)}{random.randint(100000, 999999)}"
        direccion = generar_direccion(ciudad_id)

        if c_id <= 25:
            fecha_reg = date(2024, 1, 1)
        else:
            r = random.random()
            if r < 0.48:
                fecha_reg = date(2024, 1, 1) + timedelta(days=random.randint(0, 30))
            elif r < 0.70:
                fecha_reg = date(2024, 2, 1) + timedelta(days=random.randint(0, 330))
            elif r < 0.88:
                fecha_reg = date(2025, 1, 1) + timedelta(days=random.randint(0, 364))
            else:
                fecha_reg = date(2026, 1, 1) + timedelta(days=random.randint(0, 290))

        clientes.append({
            "id": c_id,
            "ciudad_id": ciudad_id,
            "nombre": nombre,
            "apellidos": apellidos,
            "correo": correo,
            "telefono": telefono,
            "direccion": direccion,
            "fecha_registro": fecha_reg,
        })

    cliente_map = {c["id"]: c for c in clientes}

    # ------------------------------------------------------------
    # 2. MASCOTAS (650; ~15% mestizas con raza_id = NULL)
    # ------------------------------------------------------------
    mascotas = []
    # Al menos 1 mascota por cliente (450) + 200 adicionales
    asignacion_clientes = list(range(1, TARGET_CLIENTES + 1)) + [
        random.randint(1, TARGET_CLIENTES) for _ in range(TARGET_MASCOTAS - TARGET_CLIENTES)
    ]

    for m_id, cli_id in enumerate(asignacion_clientes, start=1):
        esp_id = random.choices([1, 2, 3, 4], weights=[52, 34, 8, 6], k=1)[0]
        es_mestiza = random.random() < 0.15
        raza_id = None if es_mestiza else random.choice(RAZAS_POR_ESPECIE[esp_id])
        nombre = random.choice(NOMBRES_MASCOTA[esp_id])
        color = random.choice(COLORES_MASCOTA)

        if m_id <= 25:
            # Mascotas adultas para clientes iniciales desde 2024-01-01
            dias_nac = random.randint(0, (date(2023, 6, 1) - date(2016, 1, 1)).days)
            fecha_nac = date(2016, 1, 1) + timedelta(days=dias_nac)
        else:
            # Mayoria nacidas entre 2015 y 2023, algunas entre 2024 y 2026-08
            if random.random() < 0.84:
                dias_nac = random.randint(0, (date(2023, 10, 15) - date(2015, 1, 1)).days)
                fecha_nac = date(2015, 1, 1) + timedelta(days=dias_nac)
            else:
                dias_nac = random.randint(0, (date(2026, 8, 31) - date(2024, 1, 1)).days)
                fecha_nac = date(2024, 1, 1) + timedelta(days=dias_nac)

        mascotas.append({
            "id": m_id,
            "cliente_id": cli_id,
            "especie_id": esp_id,
            "raza_id": raza_id,
            "nombre": nombre,
            "fecha_nacimiento": fecha_nac,
            "color": color,
        })

    # ------------------------------------------------------------
    # 3. STOCK POR CENTRO (5 x 60 = 300)
    # ------------------------------------------------------------
    stock_rows = []
    for c_id, *_ in CENTROS:
        for p in PRODUCTOS:
            pid = p[0]
            r = random.random()
            if r < 0.05:
                qty = 0
            elif r < 0.14:
                qty = random.randint(1, 5)
            elif pid in LIQUIDACION_IDS:
                qty = random.randint(2, 18)
            else:
                qty = random.randint(10, 120)
            stock_rows.append((c_id, pid, qty))

    # ------------------------------------------------------------
    # 4. CITAS (1800: 1700 hist, 55 agendadas, 45 disponibles)
    # ------------------------------------------------------------
    horas_citas = [(9, 30), (10, 30), (11, 30), (12, 30), (16, 30), (17, 30), (18, 30), (19, 30)]
    dias_hist = [
        START_DATE + timedelta(days=d)
        for d in range((date(2026, 12, 18) - START_DATE).days + 1)
        if (START_DATE + timedelta(days=d)).weekday() != 6  # lun-sab
    ]
    pesos_dias_hist = []
    for d in dias_hist:
        peso = 1.0
        if d.month in (11, 12):
            peso *= 1.35
        elif 4 <= d.month <= 7:
            peso *= 1.2
        if d.year == 2025:
            peso *= 1.12
        elif d.year == 2026:
            peso *= 1.22
        pesos_dias_hist.append(peso)

    def elegir_mascota_para_fecha(fecha_cita: date) -> dict:
        elegibles = [
            m for m in mascotas
            if m["fecha_nacimiento"] <= fecha_cita - timedelta(days=45)
            and cliente_map[m["cliente_id"]]["fecha_registro"] <= fecha_cita
        ]
        return random.choice(elegibles)

    active_slots: set[tuple[int, int, datetime]] = set()
    citas = []

    # 4a) Citas históricas (completada / cancelada)
    for _ in range(TARGET_CITAS_HIST):
        centro_id = random.randint(1, 5)
        tipo_serv_id = random.randint(1, 5)

        # Patrón 5: tasa de cancelación alta en Madrid (1) + Peluquería (1) (~32%) vs resto (~9%)
        prob_cancel = 0.32 if (centro_id == 1 and tipo_serv_id == 1) else 0.09
        estado = "cancelada" if random.random() < prob_cancel else "completada"

        while True:
            d = random.choices(dias_hist, weights=pesos_dias_hist, k=1)[0]
            hh, mm = random.choice(horas_citas)
            slot_utc = local_spain_to_utc(d.year, d.month, d.day, hh, mm)
            if estado == "cancelada" or (centro_id, tipo_serv_id, slot_utc) not in active_slots:
                break

        if estado != "cancelada":
            active_slots.add((centro_id, tipo_serv_id, slot_utc))

        mascota = elegir_mascota_para_fecha(d)
        citas.append({
            "centro_id": centro_id,
            "tipo_servicio_id": tipo_serv_id,
            "mascota_id": mascota["id"],
            "cliente_id": mascota["cliente_id"],
            "fecha_utc": slot_utc,
            "estado": estado,
        })

    # 4b) Citas agendadas (2026-12-12 .. 2026-12-20, sin domingos)
    dias_agendadas = [
        date(2026, 12, d) for d in range(12, 21) if date(2026, 12, d).weekday() != 6
    ]
    for _ in range(TARGET_CITAS_AGENDADAS):
        centro_id = random.randint(1, 5)
        tipo_serv_id = random.randint(1, 5)
        while True:
            d = random.choice(dias_agendadas)
            hh, mm = random.choice(horas_citas)
            slot_utc = local_spain_to_utc(d.year, d.month, d.day, hh, mm)
            if (centro_id, tipo_serv_id, slot_utc) not in active_slots:
                break
        active_slots.add((centro_id, tipo_serv_id, slot_utc))
        mascota = elegir_mascota_para_fecha(d)
        citas.append({
            "centro_id": centro_id,
            "tipo_servicio_id": tipo_serv_id,
            "mascota_id": mascota["id"],
            "cliente_id": mascota["cliente_id"],
            "fecha_utc": slot_utc,
            "estado": "agendada",
        })

    # 4c) Citas disponibles (2026-12-15 .. 2026-12-20, mascota_id = NULL)
    dias_disp = [
        date(2026, 12, d) for d in range(15, 21) if date(2026, 12, d).weekday() != 6
    ]
    for _ in range(TARGET_CITAS_DISPONIBLES):
        centro_id = random.randint(1, 5)
        tipo_serv_id = random.randint(1, 5)
        while True:
            d = random.choice(dias_disp)
            hh, mm = random.choice(horas_citas)
            slot_utc = local_spain_to_utc(d.year, d.month, d.day, hh, mm)
            if (centro_id, tipo_serv_id, slot_utc) not in active_slots:
                break
        active_slots.add((centro_id, tipo_serv_id, slot_utc))
        citas.append({
            "centro_id": centro_id,
            "tipo_servicio_id": tipo_serv_id,
            "mascota_id": None,
            "cliente_id": None,
            "fecha_utc": slot_utc,
            "estado": "disponible",
        })

    # Ordenar citas cronológicamente y asignar IDs
    citas.sort(key=lambda x: (x["fecha_utc"], x["centro_id"], x["tipo_servicio_id"]))
    for c_idx, cita in enumerate(citas, start=1):
        cita["id"] = c_idx

    # ------------------------------------------------------------
    # 5. TICKETS, DETALLE_TICKET Y ENVIOS (6000 tickets)
    # ------------------------------------------------------------
    tickets_data = []

    # 5a) Un ticket 'tienda' por cada cita 'completada' (con 45% de tickets mixtos con productos)
    citas_completadas = [c for c in citas if c["estado"] == "completada"]
    for cita in citas_completadas:
        ticket_utc = cita["fecha_utc"] + timedelta(minutes=random.randint(25, 75))
        precio_serv = EFFECTIVE_SERVICE_PRICE[(cita["centro_id"], cita["tipo_servicio_id"])]
        lineas = [
            {
                "producto_id": None,
                "cita_id": cita["id"],
                "cantidad": 1,
                "precio_unitario": precio_serv,
                "coste_unitario": None,
            }
        ]
        # 45% incluye además 1-2 productos (ticket mixto)
        if random.random() < 0.45:
            used_prods: set[int] = set()
            n_prods = random.choices([1, 2], weights=[70, 30], k=1)[0]
            for _ in range(n_prods):
                pid = elegir_producto_para_fecha(ticket_utc, used_prods)
                used_prods.add(pid)
                precio_u, coste_u = precio_y_coste_en_fecha(pid, ticket_utc)
                lineas.append({
                    "producto_id": pid,
                    "cita_id": None,
                    "cantidad": random.choices([1, 2], weights=[80, 20], k=1)[0],
                    "precio_unitario": precio_u,
                    "coste_unitario": coste_u,
                })

        tickets_data.append({
            "cliente_id": cita["cliente_id"],
            "centro_id": cita["centro_id"],
            "canal": "tienda",
            "fecha_utc": ticket_utc,
            "lineas": lineas,
            "envio": None,
        })

    # 5b) Tickets solo de productos hasta llegar a TARGET_TICKETS = 6000
    n_extra = TARGET_TICKETS - len(tickets_data)
    dias_todos = [
        START_DATE + timedelta(days=d)
        for d in range((END_DATE - START_DATE).days + 1)
    ]
    estacionalidad_mes = {
        1: 0.85, 2: 0.80, 3: 0.95, 4: 1.05, 5: 1.15, 6: 1.10,
        7: 0.95, 8: 0.90, 9: 1.00, 10: 1.05, 11: 1.35, 12: 1.65,
    }
    crecimiento_anio = {2024: 1.00, 2025: 1.18, 2026: 1.34}
    prob_online_anio = {2024: 0.30, 2025: 0.44, 2026: 0.58}

    pesos_dias = [
        estacionalidad_mes[d.month] * crecimiento_anio[d.year]
        * (0.55 if d.weekday() == 6 else 1.0)
        for d in dias_todos
    ]

    # Pre-agrupar clientes por fecha_registro ordenada para filtrado rápido
    clientes_ordenados = sorted(clientes, key=lambda c: c["fecha_registro"])
    clientes_por_fecha: dict[date, list[dict]] = {}
    ptr = 0
    acum = []
    for d in dias_todos:
        while ptr < len(clientes_ordenados) and clientes_ordenados[ptr]["fecha_registro"] <= d:
            acum.append(clientes_ordenados[ptr])
            ptr += 1
        clientes_por_fecha[d] = acum.copy()

    for _ in range(n_extra):
        d = random.choices(dias_todos, weights=pesos_dias, k=1)[0]
        canal = "online" if random.random() < prob_online_anio[d.year] else "tienda"
        if canal == "tienda" and d.weekday() == 6:
            # Domingo: pasar a compra online
            canal = "online"

        hora = random.randint(9, 20)
        minuto = random.randint(0, 59)
        if d == END_DATE and hora >= 20 and minuto > 30:
            hora, minuto = 20, random.randint(0, 30)
        ticket_utc = local_spain_to_utc(d.year, d.month, d.day, hora, minuto)

        cliente = random.choice(clientes_por_fecha[d])
        cli_ciudad = cliente["ciudad_id"]

        if canal == "tienda":
            centro_id = CIUDAD_CENTRO[cli_ciudad] if random.random() < 0.95 else random.randint(1, 5)
            envio = None
            ciudad_origen_id = CENTRO_CIUDAD[centro_id]
            ciudad_destino_id = cli_ciudad
            coste_envio_vigente = 0.0
        else:
            # Online: centro emisor ponderado para generar matriz 5x5 rica con envíos interciudad
            if random.random() < 0.35:
                centro_id = CIUDAD_CENTRO[cli_ciudad]
            else:
                centro_id = random.choices([1, 2, 3, 4, 5], weights=[30, 14, 16, 15, 25], k=1)[0]

            ciudad_origen_id = CENTRO_CIUDAD[centro_id]
            if random.random() < 0.92:
                ciudad_destino_id = cli_ciudad
                direccion_envio = cliente["direccion"]
            else:
                ciudad_destino_id = random.choice([1, 2, 3, 4, 5])
                direccion_envio = (
                    cliente["direccion"]
                    if ciudad_destino_id == cli_ciudad
                    else generar_direccion(ciudad_destino_id)
                )

            tarifas_map = TARIFAS_PRE_2026 if ticket_utc < DATE_2026_START_UTC else TARIFAS_2026
            coste_envio_vigente = tarifas_map[(ciudad_origen_id, ciudad_destino_id)]

            # Logística: Sevilla (4) más lenta y con ~13.5% fallidos frente a ~3% en el resto
            es_sevilla = ciudad_destino_id == 4
            prep_h = random.randint(12, 48) if es_sevilla else random.randint(4, 28)
            transito_h = random.randint(84, 168) if es_sevilla else random.randint(24, 72)
            prob_fallo = 0.135 if es_sevilla else 0.030

            envio_utc = ticket_utc + timedelta(hours=prep_h)
            entrega_utc = envio_utc + timedelta(hours=transito_h)

            if d >= date(2026, 12, 17):
                if envio_utc <= CUTOFF_UTC and random.random() < 0.35:
                    estado_env, f_env, f_ent = "enviado", envio_utc, None
                else:
                    estado_env, f_env, f_ent = "en_tramite", None, None
            elif d >= date(2026, 12, 12):
                if envio_utc > CUTOFF_UTC:
                    estado_env, f_env, f_ent = "en_tramite", None, None
                elif entrega_utc > CUTOFF_UTC or random.random() < 0.35:
                    estado_env, f_env, f_ent = "enviado", envio_utc, None
                elif random.random() < prob_fallo:
                    estado_env, f_env, f_ent = "fallido", envio_utc, None
                else:
                    estado_env, f_env, f_ent = "recibido", envio_utc, entrega_utc
            else:
                if entrega_utc > CUTOFF_UTC:
                    estado_env, f_env, f_ent = "enviado", envio_utc, None
                elif random.random() < prob_fallo:
                    estado_env, f_env, f_ent = "fallido", envio_utc, None
                else:
                    estado_env, f_env, f_ent = "recibido", envio_utc, entrega_utc

            envio = {
                "ciudad_destino_id": ciudad_destino_id,
                "direccion_envio": direccion_envio,
                "coste_envio": coste_envio_vigente,
                "estado": estado_env,
                "fecha_envio": f_env,
                "fecha_entrega": f_ent,
            }

        # Patrón 2: pedidos online pequeños en rutas lejanas (1 unidad barata -> margen neto negativo)
        forzar_pedido_pequeno = (
            canal == "online" and coste_envio_vigente >= 7.00 and random.random() < 0.25
        )
        used_prods: set[int] = set()
        lineas = []
        if forzar_pedido_pequeno:
            pid = elegir_producto_para_fecha(ticket_utc, used_prods, solo_baratos=True)
            precio_u, coste_u = precio_y_coste_en_fecha(pid, ticket_utc)
            lineas.append({
                "producto_id": pid,
                "cita_id": None,
                "cantidad": 1,
                "precio_unitario": precio_u,
                "coste_unitario": coste_u,
            })
        else:
            n_items = random.choices([1, 2, 3, 4], weights=[40, 34, 18, 8], k=1)[0]
            for _ in range(n_items):
                pid = elegir_producto_para_fecha(ticket_utc, used_prods)
                used_prods.add(pid)
                precio_u, coste_u = precio_y_coste_en_fecha(pid, ticket_utc)
                qty = random.choices([1, 2, 3], weights=[72, 21, 7], k=1)[0]
                lineas.append({
                    "producto_id": pid,
                    "cita_id": None,
                    "cantidad": qty,
                    "precio_unitario": precio_u,
                    "coste_unitario": coste_u,
                })

        tickets_data.append({
            "cliente_id": cliente["id"],
            "centro_id": centro_id,
            "canal": canal,
            "fecha_utc": ticket_utc,
            "lineas": lineas,
            "envio": envio,
        })

    # Ordenar todos los tickets cronológicamente y asignar IDs consecutivos
    tickets_data.sort(key=lambda t: (t["fecha_utc"], t["centro_id"], t["cliente_id"]))

    ticket_rows = []
    detalle_rows = []
    envio_rows = []
    dt_id = 1
    env_id = 1

    # Contadores para resumen de patrones
    canal_anio = defaultdict(Counter)
    envios_sevilla = Counter()
    envios_resto = Counter()
    pedidos_online_margen_neg = 0
    lineas_liq_2026 = 0
    lineas_coste_dif_2024 = 0
    envios_tarifa_dif_pre2026 = 0

    for t_id, t in enumerate(tickets_data, start=1):
        ticket_rows.append((t_id, t["cliente_id"], t["centro_id"], t["canal"], t["fecha_utc"]))
        anio = utc_to_local_date(t["fecha_utc"]).year
        canal_anio[anio][t["canal"]] += 1

        margen_bruto_ticket = 0.0
        for ln in t["lineas"]:
            detalle_rows.append((
                dt_id, t_id, ln["producto_id"], ln["cita_id"],
                ln["cantidad"], ln["precio_unitario"], ln["coste_unitario"],
            ))
            dt_id += 1

            if ln["producto_id"] is not None:
                pid = ln["producto_id"]
                margen_bruto_ticket += (ln["precio_unitario"] - ln["coste_unitario"]) * ln["cantidad"]
                if anio == 2026 and ln["precio_unitario"] < ln["coste_unitario"]:
                    lineas_liq_2026 += 1
                if anio == 2024 and ln["coste_unitario"] != PROD_INFO[pid]["coste"]:
                    lineas_coste_dif_2024 += 1

        if t["envio"] is not None:
            e = t["envio"]
            envio_rows.append((
                env_id, t_id, e["ciudad_destino_id"], e["direccion_envio"],
                e["coste_envio"], e["estado"], e["fecha_envio"], e["fecha_entrega"],
            ))
            env_id += 1

            if e["ciudad_destino_id"] == 4:
                envios_sevilla[e["estado"]] += 1
            else:
                envios_resto[e["estado"]] += 1

            if e["estado"] == "recibido" and margen_bruto_ticket > 0 and (margen_bruto_ticket - e["coste_envio"]) < 0:
                pedidos_online_margen_neg += 1

            origen = CENTRO_CIUDAD[t["centro_id"]]
            if anio < 2026 and e["coste_envio"] != TARIFAS_2026[(origen, e["ciudad_destino_id"])]:
                envios_tarifa_dif_pre2026 += 1

    # ------------------------------------------------------------
    # 6. ESCRITURA DEL ARCHIVO v2/02_seed.sql
    # ------------------------------------------------------------
    lines: list[str] = [
        "-- ============================================================",
        "-- Centro de Mascotas - Datos semilla V2 (PostgreSQL 18)",
        "-- Generado automáticamente por v2/generate_seed.py (seed=42)",
        f"-- Rango temporal: {START_DATE.isoformat()} a {END_DATE.isoformat()}",
        "-- ============================================================",
        "",
        "BEGIN;",
        "",
    ]

    write_inserts(
        lines, "ciudades", ["id", "nombre"],
        [f"{sql_int(cid)}, {sql_str(nom)}" for cid, nom in CIUDADES],
    )
    write_inserts(
        lines, "especies", ["id", "nombre"],
        [f"{sql_int(eid)}, {sql_str(nom)}" for eid, nom in ESPECIES],
    )
    write_inserts(
        lines, "tipo_producto", ["id", "nombre"],
        [f"{sql_int(tid)}, {sql_str(nom)}" for tid, nom in TIPO_PRODUCTO],
    )
    write_inserts(
        lines, "tipo_servicio", ["id", "nombre", "precio_base"],
        [f"{sql_int(sid)}, {sql_str(nom)}, {sql_num(pb)}" for sid, nom, pb in TIPO_SERVICIO],
    )
    write_inserts(
        lines, "centros", ["id", "ciudad_id", "direccion", "telefono", "correo"],
        [
            f"{sql_int(cid)}, {sql_int(ciu)}, {sql_str(d)}, {sql_str(tel)}, {sql_str(cor)}"
            for cid, ciu, d, tel, cor in CENTROS
        ],
    )
    write_inserts(
        lines, "razas", ["id", "especie_id", "nombre", "tamano", "pelaje"],
        [
            f"{sql_int(rid)}, {sql_int(eid)}, {sql_str(nom)}, {sql_str(tam)}, {sql_str(pel)}"
            for rid, eid, nom, tam, pel in RAZAS
        ],
    )
    write_inserts(
        lines, "clientes",
        ["id", "ciudad_id", "nombre", "apellidos", "correo", "telefono", "direccion", "fecha_registro"],
        [
            f"{sql_int(c['id'])}, {sql_int(c['ciudad_id'])}, {sql_str(c['nombre'])}, "
            f"{sql_str(c['apellidos'])}, {sql_str(c['correo'])}, {sql_str(c['telefono'])}, "
            f"{sql_str(c['direccion'])}, {sql_date(c['fecha_registro'])}"
            for c in clientes
        ],
    )
    write_inserts(
        lines, "mascotas",
        ["id", "cliente_id", "especie_id", "raza_id", "nombre", "fecha_nacimiento", "color"],
        [
            f"{sql_int(m['id'])}, {sql_int(m['cliente_id'])}, {sql_int(m['especie_id'])}, "
            f"{sql_int(m['raza_id'])}, {sql_str(m['nombre'])}, {sql_date(m['fecha_nacimiento'])}, "
            f"{sql_str(m['color'])}"
            for m in mascotas
        ],
    )
    write_inserts(
        lines, "productos",
        ["id", "tipo_producto_id", "especie_id", "nombre", "precio", "coste", "tamano", "edad", "color", "pelaje"],
        [
            f"{sql_int(p[0])}, {sql_int(p[1])}, {sql_int(p[2])}, {sql_str(p[3])}, "
            f"{sql_num(p[4])}, {sql_num(p[5])}, {sql_str(p[6])}, {sql_str(p[7])}, "
            f"{sql_str(p[8])}, {sql_str(p[9])}"
            for p in PRODUCTOS
        ],
    )
    write_inserts(
        lines, "stock_productos", ["centro_id", "producto_id", "cantidad"],
        [f"{sql_int(c)}, {sql_int(p)}, {sql_int(q)}" for c, p, q in stock_rows],
    )
    write_inserts(
        lines, "centro_servicios", ["centro_id", "tipo_servicio_id", "precio"],
        [
            f"{sql_int(c)}, {sql_int(s)}, {sql_num(pr)}"
            for (c, s), pr in CENTRO_SERVICIOS_MAP.items()
        ],
    )
    write_inserts(
        lines, "citas", ["id", "centro_id", "tipo_servicio_id", "mascota_id", "fecha_hora", "estado"],
        [
            f"{sql_int(ct['id'])}, {sql_int(ct['centro_id'])}, {sql_int(ct['tipo_servicio_id'])}, "
            f"{sql_int(ct['mascota_id'])}, {sql_timestamptz(ct['fecha_utc'])}, {sql_str(ct['estado'])}"
            for ct in citas
        ],
    )
    write_inserts(
        lines, "tickets", ["id", "cliente_id", "centro_id", "canal", "fecha"],
        [
            f"{sql_int(tid)}, {sql_int(cid)}, {sql_int(cen)}, {sql_str(can)}, {sql_timestamptz(f)}"
            for tid, cid, cen, can, f in ticket_rows
        ],
    )
    write_inserts(
        lines, "detalle_ticket",
        ["id", "ticket_id", "producto_id", "cita_id", "cantidad", "precio_unitario", "coste_unitario"],
        [
            f"{sql_int(did)}, {sql_int(tid)}, {sql_int(pid)}, {sql_int(cid)}, "
            f"{sql_int(qty)}, {sql_num(pu)}, {sql_num(cu)}"
            for did, tid, pid, cid, qty, pu, cu in detalle_rows
        ],
    )
    write_inserts(
        lines, "tarifas_envio", ["ciudad_origen_id", "ciudad_destino_id", "coste_envio"],
        [
            f"{sql_int(o)}, {sql_int(d)}, {sql_num(ce)}"
            for (o, d), ce in TARIFAS_2026.items()
        ],
    )
    write_inserts(
        lines, "envios",
        ["id", "ticket_id", "ciudad_destino_id", "direccion_envio", "coste_envio", "estado", "fecha_envio", "fecha_entrega"],
        [
            f"{sql_int(eid)}, {sql_int(tid)}, {sql_int(cd)}, {sql_str(de)}, "
            f"{sql_num(ce)}, {sql_str(est)}, {sql_timestamptz(fe)}, {sql_timestamptz(fent)}"
            for eid, tid, cd, de, ce, est, fe, fent in envio_rows
        ],
    )

    # Actualización de las 13 secuencias SERIAL para no romper futuros INSERT
    lines.append("-- Actualización de secuencias SERIAL")
    serial_tables = [
        "ciudades", "especies", "tipo_producto", "tipo_servicio", "centros",
        "razas", "clientes", "mascotas", "productos", "citas",
        "tickets", "detalle_ticket", "envios",
    ]
    for tbl in serial_tables:
        lines.append(
            f"SELECT setval(pg_get_serial_sequence('{tbl}', 'id'), "
            f"COALESCE((SELECT MAX(id) FROM {tbl}), 1), true);"
        )

    lines.extend(["", "COMMIT;", ""])

    OUTPUT_PATH.write_text("\n".join(lines), encoding="utf-8")

    # ------------------------------------------------------------
    # 7. RESUMEN EN CONSOLA
    # ------------------------------------------------------------
    print(f"Archivo generado: {OUTPUT_PATH}")
    print("\n--- Filas generadas por tabla ---")
    conteos = [
        ("ciudades", len(CIUDADES)),
        ("especies", len(ESPECIES)),
        ("tipo_producto", len(TIPO_PRODUCTO)),
        ("tipo_servicio", len(TIPO_SERVICIO)),
        ("centros", len(CENTROS)),
        ("razas", len(RAZAS)),
        ("clientes", len(clientes)),
        ("mascotas", len(mascotas)),
        ("productos", len(PRODUCTOS)),
        ("stock_productos", len(stock_rows)),
        ("centro_servicios", len(CENTRO_SERVICIOS_MAP)),
        ("citas", len(citas)),
        ("tickets", len(ticket_rows)),
        ("detalle_ticket", len(detalle_rows)),
        ("tarifas_envio", len(TARIFAS_2026)),
        ("envios", len(envio_rows)),
    ]
    for nombre_tabla, total in conteos:
        print(f"  {nombre_tabla:<18} {total:>6}")

    # Comprobación rápida de patrones inyectados
    print("\n--- Comprobación de patrones de negocio ---")
    for anio in (2024, 2025, 2026):
        tot = canal_anio[anio]["tienda"] + canal_anio[anio]["online"]
        pct = 100.0 * canal_anio[anio]["online"] / tot if tot else 0.0
        print(f"  Peso canal online {anio}: {pct:.1f}% ({canal_anio[anio]['online']}/{tot})")

    def pct_fallo(cnt: Counter) -> float:
        resueltos = cnt["recibido"] + cnt["fallido"]
        return 100.0 * cnt["fallido"] / resueltos if resueltos else 0.0

    print(
        f"  Tasa fallidos Sevilla: {pct_fallo(envios_sevilla):.2f}% "
        f"({envios_sevilla['fallido']}/{envios_sevilla['recibido'] + envios_sevilla['fallido']} resueltos) "
        f"| resto: {pct_fallo(envios_resto):.2f}%"
    )
    est_citas_mad_pel = Counter(
        c["estado"] for c in citas
        if c["centro_id"] == 1 and c["tipo_servicio_id"] == 1 and c["estado"] in ("completada", "cancelada")
    )
    est_citas_resto = Counter(
        c["estado"] for c in citas
        if not (c["centro_id"] == 1 and c["tipo_servicio_id"] == 1) and c["estado"] in ("completada", "cancelada")
    )
    p_mad = 100.0 * est_citas_mad_pel["cancelada"] / sum(est_citas_mad_pel.values())
    p_rst = 100.0 * est_citas_resto["cancelada"] / sum(est_citas_resto.values())
    print(f"  Cancelación citas Madrid+Peluquería: {p_mad:.1f}% | resto: {p_rst:.1f}%")
    print(f"  Pedidos online recibidos con margen bruto > 0 y neto < 0: {pedidos_online_margen_neg}")
    print(f"  Líneas 2026 vendidas bajo coste (liquidación): {lineas_liq_2026}")
    print(f"  Líneas 2024 con coste_unitario distinto al actual: {lineas_coste_dif_2024}")
    print(f"  Envíos 2024-2025 con coste_envio distinto a tarifa 2026: {envios_tarifa_dif_pre2026}")
    est_env_global = Counter(row[5] for row in envio_rows)
    print(f"  Estados envíos: {dict(est_env_global)}")


if __name__ == "__main__":
    main()