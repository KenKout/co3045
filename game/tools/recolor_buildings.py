#!/usr/bin/env python3
"""Makes Saigon-coloured variants of Kenney City Kit (Commercial) colormap.png.

Kenney models are UV-mapped onto a palette texture. The white swatch (x 192-255, y 256-383)
paints the facades; recolouring it (keeping its vertical shading) turns the grey-white office
blocks into yellow / teal / pink shophouses. Dark roof swatch (x 64-127, y 256-383) can go terracotta.
Run from repo root: python3 game/tools/recolor_buildings.py
"""
import os
from PIL import Image

HERE = os.path.dirname(__file__)
SRC = os.path.join(HERE, "..", "assets", "kenney", "city-kit-commercial", "Textures", "colormap.png")
VARIANTS = {
    "yellow": ("f2c46d", None),
    "teal": ("8fc1b5", "b5523b"),
    "pink": ("e8a58a", None),
    "cream": ("f3e2bf", "b5523b"),
    "mint": ("b7d39a", None),
    "blue": ("9cc3e0", "b5523b"),
}


def tint(im, box, hexcol):
    r0, g0, b0 = (int(hexcol[i:i + 2], 16) for i in (0, 2, 4))
    px = im.load()
    x0, y0, x1, y1 = box
    for y in range(y0, y1):
        for x in range(x0, x1):
            r, g, b, a = px[x, y]
            v = (r + g + b) / (3 * 255)
            px[x, y] = (int(r0 * v), int(g0 * v), int(b0 * v), a)


def main():
    base = Image.open(SRC).convert("RGBA")
    for name, (wall, roof) in VARIANTS.items():
        im = base.copy()
        tint(im, (192, 256, 256, 384), wall)
        if roof:
            # roof greys are darker; normalise so the darkest becomes the roof colour
            px = im.load()
            r0, g0, b0 = (int(roof[i:i + 2], 16) for i in (0, 2, 4))
            for y in range(256, 384):
                for x in range(64, 128):
                    r, g, b, a = px[x, y]
                    v = min(1.0, (r + g + b) / (3 * 80))
                    px[x, y] = (int(r0 * v), int(g0 * v), int(b0 * v), a)
        out = SRC.replace("colormap.png", "colormap_%s.png" % name)
        im.save(out)
        print("wrote", out)


if __name__ == "__main__":
    main()
