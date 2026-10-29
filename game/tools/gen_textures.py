#!/usr/bin/env python3
"""Procedural ground textures: Saigon sidewalk pavers and a hint of grime.
Run from repo root: python3 game/tools/gen_textures.py  (needs numpy, Pillow)"""
import os
import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "textures")
rng = np.random.default_rng(3)


def pavers(size=512, n=4, base=(0.80, 0.72, 0.62), accent=(0.74, 0.55, 0.45), grout=(0.52, 0.47, 0.42)):
    """n x n square pavers (one texture tile = one 2 m map tile -> 25 cm pavers)."""
    img = np.zeros((size, size, 3))
    cell = size // n
    for j in range(n):
        for i in range(n):
            # checker of two warm greys with a terracotta diagonal band, like many HCMC sidewalks
            c = np.array(base)
            if (i + j) % 2:
                c = c * 0.96
            if (i + 2 * j) % 7 == 0:
                c = np.array(accent) * (0.95 + 0.1 * rng.random())
            c = c * (0.94 + 0.12 * rng.random())
            img[j * cell:(j + 1) * cell, i * cell:(i + 1) * cell] = c
    # grout lines
    g = max(2, size // 128)
    for k in range(n + 1):
        img[max(0, k * cell - g // 2):k * cell + g // 2 + 1, :] = grout
        img[:, max(0, k * cell - g // 2):k * cell + g // 2 + 1] = grout
    # fine noise + soft grime blotches
    img *= 1.0 + 0.05 * rng.standard_normal((size, size, 1))
    blot = Image.fromarray((rng.random((size // 16, size // 16)) * 255).astype(np.uint8)).resize((size, size), Image.BICUBIC)
    blot = np.asarray(blot.filter(ImageFilter.GaussianBlur(size / 40))) / 255.0
    img *= (0.9 + 0.12 * blot)[:, :, None]
    return Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8))


def main():
    os.makedirs(OUT, exist_ok=True)
    pavers().save(os.path.join(OUT, "sidewalk.png"))
    pavers(base=(0.66, 0.66, 0.68), accent=(0.55, 0.40, 0.38), grout=(0.42, 0.42, 0.44)).save(os.path.join(OUT, "sidewalk_cool.png"))
    print("wrote textures to", OUT)


if __name__ == "__main__":
    main()
