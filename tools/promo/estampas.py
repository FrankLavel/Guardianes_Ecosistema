"""Hojas de estampas para regalar (tamaño carta, 300 dpi): estampas redondas de 5.5 cm con un personaje o
una especie de la bitácora y su nombre, del color de su zona, y el logo recortado por su contorno.

    python tools/promo/estampas.py
Deja builds/promo/estampas/estampas_carta.pdf (para imprimir al 100 %, "tamaño real") y una imagen por hoja.
Cada estampa lleva una línea gris delgada por donde se recorta.
"""
from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

RAIZ = Path(__file__).resolve().parents[2]
SALIDA = RAIZ / "builds/promo/estampas"
DPI = 300
HOJA = (2550, 3300)  # carta: 8.5 × 11 in
MARGEN = 150  # media pulgada: lo que casi toda impresora deja sin imprimir
CM = DPI / 2.54
DIAMETRO = round(5.5 * CM)
FUENTE = "C:/Windows/Fonts/seguibl.ttf"
CORTE = (175, 175, 175)
TINTA = (20, 52, 30)

# Color de fondo y del aro de cada grupo.
ZONAS = {
    "personaje": ((255, 244, 214), (196, 120, 40)),
    "rio": ((214, 236, 250), (40, 110, 170)),
    "bosque": ((222, 242, 210), (46, 120, 56)),
    "lago": ((210, 240, 236), (24, 128, 120)),
    "lema": ((255, 236, 190), (210, 80, 50)),
}
PERSONAJES = [
    ("Guardiana", "characters/nina/nina_retrato.png"),
    ("Guardián", "characters/gara/gara_retrato.png"),
    ("Don Chucho", "characters/don_chucho/don_chucho_retrato.png"),
    ("Mari", "characters/mari/mari_retrato.png"),
    ("Achi", "characters/achi/achi_retrato.png"),
]
IDS = {"Acocil": "acocil", "Garza blanca": "garza", "Martín pescador": "martin_pescador", "Pececillo de río": "pez_rio",
       "Mariposa monarca": "monarca", "Oyamel": "oyamel", "Pino": "pino", "Encino": "encino", "Venado cola blanca": "venado",
       "Pájaro carpintero": "carpintero", "Achoque": "achoque", "Pato mexicano": "pato_mexicano",
       "Pescado blanco": "pescado_blanco", "Tule": "tule"}


def _ajustar(img: Image.Image, lado: int) -> Image.Image:
    """Lo recorta a lo que tiene dibujo y lo escala sin difuminar el pixel art."""
    img = img.convert("RGBA")
    img = img.crop(img.getbbox())
    factor = lado / max(img.size)
    filtro = Image.Resampling.NEAREST if factor >= 1.5 else Image.Resampling.LANCZOS
    return img.resize((max(1, round(img.width * factor)), max(1, round(img.height * factor))), filtro)


def _texto_ajustado(dibujo: ImageDraw.ImageDraw, texto: str, ancho: int, tam: int) -> ImageFont.FreeTypeFont:
    while tam > 20:
        fuente = ImageFont.truetype(FUENTE, tam)
        if dibujo.textlength(texto, font=fuente) <= ancho:
            return fuente
        tam -= 2
    return ImageFont.truetype(FUENTE, tam)


def estampa(arte: Image.Image | None, nombre: str, zona: str, retrato: bool) -> Image.Image:
    """Redonda: margen blanco para recortar, aro de color, el dibujo y su nombre en una cinta."""
    fondo, aro = ZONAS[zona]
    d = DIAMETRO
    img = Image.new("RGBA", (d, d))
    capa = ImageDraw.Draw(img)
    capa.ellipse((0, 0, d - 1, d - 1), fill="white")
    m = round(0.18 * CM)
    capa.ellipse((m, m, d - 1 - m, d - 1 - m), fill=aro)
    m2 = m + round(0.22 * CM)
    capa.ellipse((m2, m2, d - 1 - m2, d - 1 - m2), fill=fondo)
    if arte is None:
        return img
    # El dibujo, recortado al círculo de adentro (los retratos llegan hasta la orilla de abajo).
    dentro = Image.new("L", (d, d))
    ImageDraw.Draw(dentro).ellipse((m2, m2, d - 1 - m2, d - 1 - m2), fill=255)
    lado = round(d * (0.78 if retrato else 0.6))
    pieza = _ajustar(arte, lado)
    x = (d - pieza.width) // 2
    y = (d - m2 - pieza.height) if retrato else round(d * 0.47 - pieza.height / 2)
    hoja = Image.new("RGBA", (d, d))
    hoja.alpha_composite(pieza, (x, y))
    hoja.putalpha(ImageChops.multiply(hoja.getchannel("A"), dentro))
    img.alpha_composite(hoja)
    # Cinta con el nombre, abajo.
    capa = ImageDraw.Draw(img)
    fuente = _texto_ajustado(capa, nombre, round(d * 0.66), 64)
    ancho = capa.textlength(nombre, font=fuente) + 70
    caja = ((d - ancho) / 2, d * 0.72, (d + ancho) / 2, d * 0.72 + 88)
    capa.rounded_rectangle(caja, 26, fill="white", outline=aro, width=8)
    capa.text((d / 2, (caja[1] + caja[3]) / 2), nombre, font=fuente, fill=TINTA, anchor="mm")
    return img


def lema() -> Image.Image:
    """Una estampa sin dibujo, con una frase para quien juega."""
    fondo, aro = ZONAS["lema"]
    img = estampa(None, "", "lema", False)
    capa = ImageDraw.Draw(img)
    d = DIAMETRO
    for i, (linea, tam) in enumerate([("YO CUIDO", 70), ("el agua, los", 54), ("bosques y a los", 54), ("animales", 70)]):
        fuente = ImageFont.truetype(FUENTE, tam)
        capa.text((d / 2, d * 0.25 + i * 86), linea, font=fuente, fill=aro if tam == 70 else TINTA, anchor="mm")
    corazon = _ajustar(Image.open(RAIZ / "assets/ui/granja/corazon.png"), 90)
    img.alpha_composite(corazon, ((d - corazon.width) // 2, round(d * 0.71)))
    return img


def logo(ancho_cm: float) -> Image.Image:
    """El logo recortado por su contorno, con un borde blanco para que se pueda cortar con tijeras."""
    arte = _ajustar(Image.open(RAIZ / "assets/ui/logo.png"), round(ancho_cm * CM))
    borde = round(0.25 * CM)
    lienzo = Image.new("RGBA", (arte.width + borde * 2, arte.height + borde * 2))
    lienzo.alpha_composite(arte, (borde, borde))
    contorno = lienzo.getchannel("A").filter(ImageFilter.MaxFilter(borde * 2 + 1)).filter(ImageFilter.GaussianBlur(6))
    contorno = contorno.point(lambda a: 255 if a > 100 else 0)
    blanco = Image.new("RGBA", lienzo.size, "white")
    blanco.putalpha(contorno)
    blanco.alpha_composite(lienzo)
    return blanco


def _cortar(hoja: Image.Image, pieza: Image.Image, pos: tuple[int, int]) -> None:
    """Pega la estampa y le dibuja alrededor la línea por donde se recorta."""
    linea = pieza.getchannel("A").point(lambda a: 255 if a > 0 else 0)
    orilla = ImageChops.subtract(linea.filter(ImageFilter.MaxFilter(7)), linea)
    gris = Image.new("RGBA", pieza.size, CORTE + (255,))
    gris.putalpha(orilla)
    hoja.alpha_composite(gris, pos)
    hoja.alpha_composite(pieza, pos)


def _rejilla(hoja: Image.Image, piezas: list[Image.Image], arriba: int) -> None:
    columnas = 3
    libre = HOJA[0] - 2 * MARGEN - columnas * DIAMETRO
    paso_x = DIAMETRO + libre // (columnas - 1)
    for i, pieza in enumerate(piezas):
        fila, col = divmod(i, columnas)
        _cortar(hoja, pieza, (MARGEN + col * paso_x, arriba + fila * (DIAMETRO + 70)))


def main() -> None:
    SALIDA.mkdir(parents=True, exist_ok=True)
    especies = json.loads((RAIZ / "data/especies.json").read_text(encoding="utf-8"))
    especies = especies.get("especies", especies)
    especies = especies if isinstance(especies, list) else list(especies.values())
    redondas_especies = [estampa(Image.open(RAIZ / f"assets/ui/bitacora/{IDS[e['nombre']]}.png"), e["nombre"], e["zona"], False)
                         for e in especies]
    redondas_personajes = [estampa(Image.open(RAIZ / "assets" / ruta), nombre, "personaje", True) for nombre, ruta in PERSONAJES]

    hojas = []
    # Hoja 1: el logo arriba y los personajes, más una especie de cada zona.
    hoja = Image.new("RGB", HOJA, "white").convert("RGBA")
    marca = logo(17.0)
    _cortar(hoja, marca, ((HOJA[0] - marca.width) // 2, MARGEN))
    _rejilla(hoja, redondas_personajes + [lema()] + [redondas_especies[i] for i in (4, 10, 8)],
             MARGEN + marca.height + 80)
    hojas.append(hoja)
    # Hoja 2: las 14 especies (las 12 que caben) y otra frase.
    hoja = Image.new("RGB", HOJA, "white").convert("RGBA")
    resto = [r for i, r in enumerate(redondas_especies) if i not in (4, 10, 8)]
    _rejilla(hoja, (resto + [lema()] * 2)[:12], MARGEN + 20)
    hojas.append(hoja)

    finales = [h.convert("RGB") for h in hojas]
    for i, h in enumerate(finales, 1):
        h.save(SALIDA / f"estampas_hoja{i}.png", dpi=(DPI, DPI))
    finales[0].save(SALIDA / "estampas_carta.pdf", save_all=True, append_images=finales[1:], resolution=DPI)
    print("Listo:", SALIDA / "estampas_carta.pdf", f"({len(finales)} hojas)")


if __name__ == "__main__":
    main()
