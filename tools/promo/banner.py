"""Códigos QR (a Google Play y a la versión web/PWA) con el ícono del juego al centro, y un banner para imprimir con cada uno.

    python tools/promo/banner.py
Deja en builds/promo/: qr_<versión>.png y banner_<versión>.png/.pdf (carta horizontal, 300 dpi; se puede
ampliar a lona porque el QR y los textos van a buena resolución).
"""
from __future__ import annotations

from pathlib import Path

import qrcode
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from qrcode.constants import ERROR_CORRECT_Q

RAIZ = Path(__file__).resolve().parents[2]
SALIDA = RAIZ / "builds/promo"
# nombre del archivo: enlace, fondo (y cuánto se desenfoca), título de la tarjeta y sus dos renglones.
VERSIONES = {
    "playstore": ("https://play.google.com/store/apps/details?id=mx.utom.guardianes", "builds/playstore/capturas/05_granja.png", 14,
                  "¡DESCÁRGALO GRATIS!",
                  "Escanea con la cámara de tu celular", "Disponible en Google Play · Android"),
    # El fondo del inicio de la página web, para que se distinga del banner de Play Store.
    "pwa": ("https://franklavel.github.io/PWA_Guardianes/", "tools/promo/fondo_pwa.webp", 3, "¡JUEGA GRATIS!",
            "Escanea con la cámara de tu celular", "Desde el navegador · sin descargar"),
}
NEGRA = "C:/Windows/Fonts/seguibl.ttf"
SEMI = "C:/Windows/Fonts/segoeuib.ttf"
TINTA = (8, 25, 14)
CREMA = (246, 232, 196)
AMARILLO = (255, 214, 102)
VERDE = (15, 46, 27)


def _redondear(img: Image.Image, radio: int) -> Image.Image:
    mascara = Image.new("L", img.size)
    ImageDraw.Draw(mascara).rounded_rectangle((0, 0, img.width - 1, img.height - 1), radio, fill=255)
    img = img.convert("RGBA")
    img.putalpha(mascara)
    return img


def qr(lado: int, enlace: str) -> Image.Image:
    """QR con el ícono al centro (20 % del ancho). Corrección Q (aguanta ~25 % tapado): con H el código
    sube a versión 9, cuyo patrón de alineación central queda bajo el ícono y muchos lectores fallan."""
    codigo = qrcode.QRCode(error_correction=ERROR_CORRECT_Q, box_size=1, border=4)
    codigo.add_data(enlace)
    codigo.make(fit=True)
    img = codigo.make_image(fill_color="black", back_color="white").convert("RGBA")
    # Escala entera: todos los cuadritos del mismo tamaño (si no, algunos lectores fallan).
    lado = img.width * (lado // img.width)
    img = img.resize((lado, lado), Image.Resampling.NEAREST)
    icono_lado = round(lado * 0.2)
    marco = round(icono_lado * 0.1)
    icono = Image.open(RAIZ / "builds/playstore/icono_512.png").resize((icono_lado, icono_lado), Image.Resampling.LANCZOS)
    fondo = _redondear(Image.new("RGB", (icono_lado + 2 * marco,) * 2, "white"), round(icono_lado * 0.3))
    fondo.alpha_composite(_redondear(icono, round(icono_lado * 0.22)), (marco, marco))
    centro = (lado - fondo.width) // 2
    img.alpha_composite(fondo, (centro, centro))
    return img


def _texto(d: ImageDraw.ImageDraw, pos, texto, tam, color, fuente=NEGRA, borde=0, ancla="la"):
    d.text(pos, texto, font=ImageFont.truetype(fuente, tam), fill=color, anchor=ancla,
           stroke_width=borde, stroke_fill=TINTA)


def banner(enlace: str, ruta_fondo: str, desenfoque: int, titulo: str, renglon1: str, renglon2: str) -> Image.Image:
    W, H = 3300, 2550  # carta horizontal a 300 dpi
    fondo = Image.open(RAIZ / ruta_fondo).convert("RGB")
    escala = max(W / fondo.width, H / fondo.height)
    fondo = fondo.resize((round(fondo.width * escala), round(fondo.height * escala)), Image.Resampling.LANCZOS)
    fondo = fondo.crop(((fondo.width - W) // 2, (fondo.height - H) // 2, (fondo.width + W) // 2, (fondo.height + H) // 2))
    img = fondo.filter(ImageFilter.GaussianBlur(desenfoque)).convert("RGBA")
    # Oscurece la izquierda, donde va el texto.
    g = Image.new("L", (W, 1))
    g.putdata([int(max(90, 215 - x * 0.06)) for x in range(W)])
    img.alpha_composite(Image.merge("RGBA", [Image.new("L", (W, H), 8)] * 3 + [g.resize((W, H))]))
    d = ImageDraw.Draw(img)

    logo = Image.open(RAIZ / "assets/ui/logo.png").convert("RGBA")
    lw = 1750
    logo = logo.resize((lw, round(logo.height * lw / logo.width)), Image.Resampling.LANCZOS)
    img.alpha_composite(logo, (110, 90))

    y = 90 + logo.height + 60
    _texto(d, (150, y), "¡SALVA", 230, (255, 255, 255), borde=18)
    _texto(d, (150, y + 250), "MICHOACÁN!", 230, AMARILLO, borde=18)
    y += 580
    for linea in ["Limpia el río y conoce al achoque", "Recorre el bosque de la mariposa monarca",
                  "Cuida tu granja y a tus animales"]:
        d.ellipse((160, y + 30, 210, y + 80), fill=AMARILLO)
        _texto(d, (250, y), linea, 76, (255, 255, 255), fuente=SEMI, borde=6)
        y += 125
    caja = (150, y + 50, 1300, y + 200)
    d.rounded_rectangle(caja, 40, fill=VERDE + (240,), outline=CREMA, width=10)
    _texto(d, ((caja[0] + caja[2]) // 2, (caja[1] + caja[3]) // 2), "Juego educativo · Gratis", 84, CREMA,
           fuente=SEMI, ancla="mm")

    # Tarjeta blanca con el QR, a la derecha.
    lado = 950
    tx, ty = W - lado - 240, 210
    tarjeta = (tx - 90, ty - 90, tx + lado + 90, ty + lado + 440)
    sombra = Image.new("RGBA", (W, H))
    ImageDraw.Draw(sombra).rounded_rectangle([c + 25 for c in tarjeta], 80, fill=(0, 0, 0, 150))
    img.alpha_composite(sombra.filter(ImageFilter.GaussianBlur(30)))
    d.rounded_rectangle(tarjeta, 80, fill="white", outline=AMARILLO, width=18)
    codigo = qr(lado, enlace)
    img.alpha_composite(codigo, (tx + (lado - codigo.width) // 2, ty + (lado - codigo.width) // 2))
    cx = (tarjeta[0] + tarjeta[2]) // 2
    _texto(d, (cx, ty + lado + 110), titulo, 92, VERDE, ancla="mm")
    _texto(d, (cx, ty + lado + 225), renglon1, 58, (60, 60, 60), fuente=SEMI, ancla="mm")
    _texto(d, (cx, ty + lado + 310), renglon2, 58, (60, 60, 60), fuente=SEMI, ancla="mm")

    # Los dos personajes abajo de la tarjeta.
    for i, p in enumerate(["gara", "nina"]):
        r = Image.open(RAIZ / f"assets/characters/{p}/{p}_retrato.png").convert("RGBA").resize((780, 780), Image.Resampling.NEAREST)
        sombra = Image.new("RGBA", r.size)
        sombra.putalpha(r.getchannel("A").point(lambda a: a * 0.6))
        x = cx - 720 + i * 660
        img.alpha_composite(sombra.filter(ImageFilter.GaussianBlur(20)), (x + 20, H - 780 + 20))
        img.alpha_composite(r, (x, H - 780))
    return img.convert("RGB")


def main() -> None:
    SALIDA.mkdir(parents=True, exist_ok=True)
    for nombre, (enlace, *textos) in VERSIONES.items():
        qr(1800, enlace).convert("RGB").save(SALIDA / f"qr_{nombre}.png", dpi=(300, 300))
        final = banner(enlace, *textos)
        final.save(SALIDA / f"banner_{nombre}.png", dpi=(300, 300))
        final.save(SALIDA / f"banner_{nombre}.pdf", resolution=300)
        print("Listo:", SALIDA / f"qr_{nombre}.png", SALIDA / f"banner_{nombre}.pdf")


if __name__ == "__main__":
    main()
