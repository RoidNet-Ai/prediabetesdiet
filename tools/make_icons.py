#!/usr/bin/env python3
"""Draw every icon the app ships from one generated 1024x1024 picture.

The picture comes from an image model (order item 8: a programmatically drawn
icon is not allowed). This script only cuts it down: the same art becomes the
launcher icon at every density, the adaptive icon's two layers, the iOS set and
the 512 Play listing icon. Nothing here invents a symbol.

The adaptive icon is the reason for the corner fill. Android draws the
foreground layer inside a 72dp circle of a 108dp canvas, so the symbol is cut
out of its background (flood fill from the corners, with a tolerance) and
scaled into that circle, while the background layer is the flat colour the art
sits on. An adaptive icon built by pasting a square picture into the foreground
shows its own edges on every launcher that masks it.

Usage: python3 tools/make_icons.py store/icon/source-1024.png
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "store/icon/source-1024.png"
TOLERANCE = 26          # how far from the corner colour still counts as background
SAFE = 72 / 108         # the circle Android guarantees to show, as a fraction

ANDROID = {
    "mdpi": 48,
    "hdpi": 72,
    "xhdpi": 96,
    "xxhdpi": 144,
    "xxxhdpi": 192,
}
DENSITY_SCALE = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
IOS = {
    "Icon-App-20x20@1x.png": 20, "Icon-App-20x20@2x.png": 40, "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@1x.png": 29, "Icon-App-29x29@2x.png": 58, "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@1x.png": 40, "Icon-App-40x40@2x.png": 80, "Icon-App-40x40@3x.png": 120,
    "Icon-App-60x60@2x.png": 120, "Icon-App-60x60@3x.png": 180,
    "Icon-App-76x76@1x.png": 76, "Icon-App-76x76@2x.png": 152,
    "Icon-App-83.5x83.5@2x.png": 167, "Icon-App-1024x1024@1x.png": 1024,
}


def background_colour(im):
    """The flat colour the art sits on, taken from its corners."""
    px = im.convert("RGB").load()
    w, h = im.size
    corners = [px[1, 1], px[w - 2, 1], px[1, h - 2], px[w - 2, h - 2]]
    return tuple(sorted(c[i] for c in corners)[len(corners) // 2] for i in range(3))


def cut_symbol(im, bg):
    """Make the background transparent, keeping the symbol's own colours.

    A flood fill from the border, not a colour replace: it stops at the symbol's
    outline, so a light patch inside the symbol is not punched through.
    """
    work = im.convert("RGBA")
    w, h = work.size
    px = work.load()
    mask = Image.new("L", (w, h), 0)
    mpx = mask.load()
    stack = []
    for x in range(w):
        stack += [(x, 0), (x, h - 1)]
    for y in range(h):
        stack += [(0, y), (w - 1, y)]
    seen = set()
    while stack:
        x, y = stack.pop()
        if (x, y) in seen or not (0 <= x < w and 0 <= y < h):
            continue
        seen.add((x, y))
        r, g, b, _ = px[x, y]
        if abs(r - bg[0]) > TOLERANCE or abs(g - bg[1]) > TOLERANCE or abs(b - bg[2]) > TOLERANCE:
            continue
        mpx[x, y] = 255
        stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    # Whatever the fill reached is background.
    clear = Image.eval(mask, lambda v: 255 - v)
    work.putalpha(clear)
    return work


def fitted(symbol, box):
    """Scale the symbol to fit a square box, centred, transparent elsewhere."""
    bbox = symbol.getbbox()
    art = symbol.crop(bbox) if bbox else symbol
    art.thumbnail((box, box), Image.LANCZOS)
    canvas = Image.new("RGBA", (box, box), (0, 0, 0, 0))
    canvas.paste(art, ((box - art.width) // 2, (box - art.height) // 2), art)
    return canvas


def rounded(im, radius_fraction=0.18):
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, im.width - 1, im.height - 1),
        radius=int(im.width * radius_fraction), fill=255)
    out = im.convert("RGBA")
    out.putalpha(mask)
    return out


def circular(im):
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).ellipse((0, 0, im.width - 1, im.height - 1), fill=255)
    out = im.convert("RGBA")
    out.putalpha(mask)
    return out


def main():
    if not SRC.exists():
        sys.exit(f"no source art at {SRC}")
    src = Image.open(SRC).convert("RGB")
    if src.size != (1024, 1024):
        src = src.resize((1024, 1024), Image.LANCZOS)
    bg = background_colour(src)
    print(f"source {SRC.name} {src.size} background rgb{bg}")

    symbol = cut_symbol(src, bg)
    covered = sum(1 for a in symbol.getchannel("A").getdata() if a > 8) / (1024 * 1024)
    print(f"symbol covers {covered:.0%} of the art (background removed)")
    if covered > 0.92:
        sys.exit("the flood fill found no background: the art is not a symbol on a flat field")

    # Legacy launcher icons: the picture as it is, with the launcher's own shape.
    for density, size in ANDROID.items():
        d = ROOT / f"android/app/src/main/res/mipmap-{density}"
        d.mkdir(parents=True, exist_ok=True)
        full = src.resize((size, size), Image.LANCZOS)
        rounded(full).save(d / "ic_launcher.png")
        circular(full).save(d / "ic_launcher_round.png")

    # Adaptive icon: a flat background and the symbol inside the safe circle.
    for density, scale in DENSITY_SCALE.items():
        canvas_px = int(108 * scale)
        d = ROOT / f"android/app/src/main/res/drawable-{density}"
        d.mkdir(parents=True, exist_ok=True)
        Image.new("RGB", (canvas_px, canvas_px), bg).save(d / "ic_launcher_background.png")
        fg = fitted(symbol, int(canvas_px * SAFE))
        layer = Image.new("RGBA", (canvas_px, canvas_px), (0, 0, 0, 0))
        layer.paste(fg, ((canvas_px - fg.width) // 2, (canvas_px - fg.height) // 2), fg)
        layer.save(d / "ic_launcher_foreground.png")

    # iOS: the picture, opaque, no rounded corners (the system masks it).
    ios = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    if ios.is_dir():
        for name, size in IOS.items():
            src.resize((size, size), Image.LANCZOS).save(ios / name)

    # The Play listing icon.
    (ROOT / "store/icon").mkdir(parents=True, exist_ok=True)
    src.resize((512, 512), Image.LANCZOS).save(ROOT / "store/icon/play-512.png")

    # The small sizes are the test: an icon that only reads at 192 is not one.
    print("wrote launcher icons, adaptive layers, iOS set and store/icon/play-512.png")


if __name__ == "__main__":
    main()
