"""Miniatura de YouTube (1280x720): logo, lema y retratos sobre una escena del juego desenfocada.

    python tools/trailer/miniatura.py <carpeta con fondo_mini.png>
El fondo es un cuadro del video de tomas, p. ej.: ffmpeg -ss 34.5 -i builds/promo/demo_1.0.0-rc5.mp4 -frames:v 1 fondo_mini.png
"""
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
R="C:/proyectos/guardianes-del-ultimo-ecosistema-/"; S=sys.argv[1]
W,H=1280,720
bg=Image.open(S+'/fondo_mini.png').convert("RGB").resize((W,H)).filter(ImageFilter.GaussianBlur(9)).convert("RGBA")
# degradado oscuro a la izquierda para el texto
g=Image.new("L",(W,1)); g.putdata([int(max(70,200-x*0.18)) for x in range(W)])
bg.alpha_composite(Image.merge("RGBA",[Image.new("L",(W,H),8)]*3+[g.resize((W,H))]))
logo=Image.open(R+"assets/ui/logo.png").convert("RGBA"); lw=640
logo=logo.resize((lw,round(logo.height*lw/logo.width)),Image.LANCZOS); bg.alpha_composite(logo,(30,20))
d=ImageDraw.Draw(bg); f=ImageFont.truetype("C:/Windows/Fonts/seguibl.ttf",96)
for i,(t,c) in enumerate([("¡SALVA",(255,255,255)),("MICHOACÁN!",(255,214,102))]):
    d.text((50,330+i*110),t,font=f,fill=c,stroke_width=8,stroke_fill=(8,25,14))
f2=ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf",40)
caja=(50,585,600,650); d.rounded_rectangle(caja,18,fill=(15,46,27,240),outline=(246,232,196),width=4)
d.text(((caja[0]+caja[2])//2,(caja[1]+caja[3])//2),"Juego educativo · Gratis",font=f2,fill=(246,232,196),anchor="mm")
for i,p in enumerate(["gara","nina"]):
    r=Image.open(R+f"assets/characters/{p}/{p}_retrato.png").convert("RGBA").resize((390,390),Image.LANCZOS)
    sombra=Image.new("RGBA",r.size,(0,0,0,0)); sombra.putalpha(r.getchannel("A").point(lambda a:a*0.6)); sombra=sombra.filter(ImageFilter.GaussianBlur(10))
    x=640+i*250; bg.alpha_composite(sombra,(x+10,H-390+10)); bg.alpha_composite(r,(x,H-390))
bg.convert("RGB").save(R+"builds/promo/miniatura_youtube.jpg",quality=92)
