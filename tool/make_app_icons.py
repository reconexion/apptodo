"""Genera los iconos de la app a partir de las imagenes de assets/.

    python tool/make_app_icons.py

Necesita Pillow. Para agregar un icono: sumarlo a ICONS, a AppIcon
(lib/core/settings/app_icon.dart), al AndroidManifest y a los textos.
"""

from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
RES = ROOT / "android/app/src/main/res"
IOS = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
DENSITIES = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}

# nombre: (imagen cuadrada, capa adaptable ya hecha o None)
ICONS = {
    "cat": ("assets/imagen.png", None),
    "computer": (
        "assets/icon/glossy_round.png",
        "assets/icon/retro_computer_launcher_1024.png",
    ),
    "amber": ("assets/icon/icon_amber.png", None),
    "green": ("assets/icon/icon_nes.png", None),
    "blue": ("assets/icon/iconer.png", None),
    "white": ("assets/icon/iconer_white.png", None),
    "nyan": ("assets/cat.png", None),
    "anime": ("assets/anime.png", None),
    "simple": ("assets/icon/iconosimple.png", None),
    "gothic": ("assets/gotico.jpg", None),
    "fear": ("assets/icon/miedo.jpg", None),
    "panda": ("assets/icon/panda.jpg", None),
    "happy": ("assets/icon/iconozzz.jpg", None),
    "nekodark": ("assets/icon/gato.png", None),
    "nekolight": ("assets/icon/gatob.png", None),
    "nekoflag": ("assets/icon/gatoia.jpeg", None),
    "nekoflagdark": ("assets/icon/gatoianegro.jpeg", None),
}
DEFAULT = "cat"

# Parte de cada orilla que se recorta, para imagenes que ya traen marco.
CROP = {"nyan": 0.04}

# Cuadro (izq, arriba, der, abajo) para imagenes que no son cuadradas.
BOX = {
    "gothic": (0, 10, 736, 746),
    "fear": (3, 0, 732, 729),
    "panda": (66, 12, 566, 512),
    "happy": (5, 3, 295, 293),
}

# Radio de las esquinas (sobre el ancho) de imagenes que ya vienen
# recortadas: lo de afuera se rellena con el color de la orilla.
CORNERS = {"happy": 0.21}


# Margen extra (de 432) para que un icono redondo no corte la imagen.
MARGIN = {"nekodark": 20, "nekolight": 20, "nekoflag": 20, "nekoflagdark": 20}


def adaptive(img, margin=0):
    """Android solo muestra el centro (72 de 108): la imagen va ahi y sus
    orillas se estiran para rellenar lo que sobra."""
    size, pad = 432, 72 + margin
    inner = size - pad * 2
    img = img.convert("RGB").resize((inner, inner), Image.LANCZOS)
    out = Image.new("RGB", (size, size))
    end = inner - 1
    wide = Image.new("RGB", (size, inner))
    wide.paste(img.crop((0, 0, 1, inner)).resize((pad, inner)), (0, 0))
    wide.paste(img, (pad, 0))
    wide.paste(img.crop((end, 0, inner, inner)).resize((pad, inner)), (pad + inner, 0))
    out.paste(wide.crop((0, 0, size, 1)).resize((size, pad)), (0, 0))
    out.paste(wide, (0, pad))
    out.paste(wide.crop((0, end, size, inner)).resize((size, pad)), (0, pad + inner))
    return out


def fill_corners(img, ratio):
    img = img.convert("RGB")
    px, n = img.load(), img.width
    r = n * ratio
    for y in range(n):
        dy = max(r - y, y - (n - 1 - r), 0)
        inset = int(r - max(r * r - dy * dy, 0) ** 0.5) + 3 if dy else 0
        for x in range(inset):
            px[x, y] = px[inset, y]
            px[n - 1 - x, y] = px[n - 1 - inset, y]
    return img


def rounded(img, size):
    img = img.convert("RGBA").resize((size, size), Image.LANCZOS)
    mask = Image.new("L", (size * 4, size * 4))
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, size * 4 - 1, size * 4 - 1), radius=size * 4 * 0.22, fill=255
    )
    mask = mask.resize((size, size), Image.LANCZOS)
    out = Image.new("RGBA", (size, size))
    out.paste(img, (0, 0), Image.composite(img.getchannel("A"), Image.new("L", img.size), mask))
    return out


def save(img, path):
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, optimize=True)


for name, (source, layer) in ICONS.items():
    image = Image.open(ROOT / source)
    if name in BOX:
        image = image.crop(BOX[name])
    cut = int(image.width * CROP.get(name, 0))
    image = image.crop((cut, cut, image.width - cut, image.height - cut))
    if name in CORNERS:
        image = fill_corners(image, CORNERS[name])
    full = Image.open(ROOT / layer).convert("RGB") if layer else adaptive(image, MARGIN.get(name, 0))
    res = "ic_launcher" if name == DEFAULT else f"ic_launcher_{name}"
    for density, scale in DENSITIES.items():
        folder = RES / f"mipmap-{density}"
        save(rounded(image, int(48 * scale)), folder / f"{res}.png")
        side = int(108 * scale)
        save(full.resize((side, side), Image.LANCZOS), folder / f"{res}_layer.png")
    xml = RES / "mipmap-anydpi-v26" / f"{res}.xml"
    xml.parent.mkdir(exist_ok=True)
    xml.write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '    <background android:drawable="@android:color/black" />\n'
        f'    <foreground android:drawable="@mipmap/{res}_layer" />\n'
        "</adaptive-icon>\n",
        encoding="utf-8",
        newline="\n",
    )
    save(rounded(image, 192), ROOT / f"assets/icon/preview/{name}.png")

# iOS: solo el icono principal, en los tamanos que ya existen.
base = Image.open(ROOT / ICONS[DEFAULT][0]).convert("RGB")
for f in IOS.glob("*.png"):
    with Image.open(f) as old:
        size = old.size
    save(base.resize(size, Image.LANCZOS), f)
