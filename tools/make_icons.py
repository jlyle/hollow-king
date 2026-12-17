#!/usr/bin/env python3
"""Generate the app icons from the hero sprite in art/tiles.png (D-09, D-14, R-31).

Usage:  python3 tools/make_icons.py           desktop icon art/icon_512.png (run make_tiles.py first)
        python3 tools/make_icons.py android   Android icons made from art/icon_512.png (R-31):
            art/icon_192.png                       launcher icon (older phones)
            art/icon_fg_432.png, art/icon_bg_432.png   adaptive icon layers
Needs:  Pillow

Note: HERO_INDEX and the 16 px crop below predate the 64 px atlas (D-15), so the desktop
mode no longer finds the hero sprite. The android mode doesn't depend on it.
"""
import os

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(__file__), "..")
ART = os.path.join(ROOT, "art")
HERO_INDEX = 6          # keep in sync with make_tiles.py ORDER
GOLD = (232, 193, 112)
BG = (11, 11, 18)
GLOW = (52, 38, 18)


def hero_sprite():
    atlas = Image.open(os.path.join(ART, "tiles.png")).convert("RGBA")
    x, y = (HERO_INDEX % 8) * 16, (HERO_INDEX // 8) * 16
    return atlas.crop((x, y, x + 16, y + 16))


def background(size):
    """Dark square with a warm radial glow (matches the game's title screen)."""
    img = Image.new("RGBA", (size, size), BG + (255,))
    cx, cy = size / 2, size * 0.42
    px = img.load()
    for yy in range(size):
        for xx in range(size):
            d = ((xx - cx) ** 2 + (yy - cy) ** 2) ** 0.5 / (size * 0.62)
            t = max(0.0, 1.0 - d)
            px[xx, yy] = tuple(int(BG[i] + (GLOW[i] - BG[i]) * t) for i in range(3)) + (255,)
    return img


def framed(size, sprite_px, border=True, rounded=0.0):
    img = background(size)
    hero = hero_sprite().resize((sprite_px, sprite_px), Image.NEAREST)
    img.alpha_composite(hero, ((size - sprite_px) // 2, (size - sprite_px) // 2 + size // 40))
    if border:
        d = ImageDraw.Draw(img)
        w = max(2, size // 64)
        inset = size // 16
        d.rounded_rectangle([inset, inset, size - inset, size - inset], radius=size // 8, outline=GOLD + (200,), width=w)
    if rounded:
        mask = Image.new("L", (size, size), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, size - 1, size - 1], radius=int(size * rounded), fill=255)
        img.putalpha(mask)
    return img


def android():
    """Android launcher icons, made from the desktop icon so the two always match."""
    src = Image.open(os.path.join(ART, "icon_512.png")).convert("RGBA")
    src.resize((192, 192), Image.LANCZOS).save(os.path.join(ART, "icon_192.png"))
    background(432).save(os.path.join(ART, "icon_bg_432.png"))
    # Adaptive foreground: transparent, artwork inside the central 66% safe zone.
    fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    art = src.resize((288, 288), Image.LANCZOS)
    fg.alpha_composite(art, ((432 - 288) // 2, (432 - 288) // 2))
    fg.save(os.path.join(ART, "icon_fg_432.png"))
    print("Wrote art/icon_192.png, art/icon_fg_432.png, art/icon_bg_432.png")


def main():
    framed(512, 384, border=True, rounded=0.18).save(os.path.join(ART, "icon_512.png"))
    print("Wrote art/icon_512.png")


if __name__ == "__main__":
    import sys
    android() if sys.argv[1:] == ["android"] else main()
