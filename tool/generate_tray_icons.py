"""Regenerates assets/tray/ (monochrome Sakina star tray icons).

Run from the repo root: python3 tool/generate_tray_icons.py assets/tray
Needs Pillow."""
import math, sys
from PIL import Image, ImageDraw

out = sys.argv[1]


def star(size, rgba):
    ss = 8
    S = size * ss
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    c = S / 2
    r = S / 2 * 0.94
    pts = []
    for i in range(16):
        a = -math.pi / 2 + i * math.pi / 8
        rr = r if i % 2 == 0 else r * 0.7
        pts.append((c + rr * math.cos(a), c + rr * math.sin(a)))
    d.polygon(pts, fill=rgba)
    if size >= 20:
        # A small open centre keeps the star legible as a mark, not a blob.
        k = r * 0.24
        d.ellipse([c - k, c - k, c + k, c + k], fill=(0, 0, 0, 0))
    return img.resize((size, size), Image.LANCZOS)


# SakinaTokens.night.brassText: readable on dark and on light panels.
brass = (0xC9, 0xAD, 0x72, 255)
star(64, brass).save(f"{out}/tray_icon.png")
star(64, brass).save(
    f"{out}/tray_icon.ico", sizes=[(s, s) for s in (16, 20, 24, 32, 40, 48, 64)]
)
# macOS template image: black + alpha; the system tints it.
star(36, (0, 0, 0, 255)).save(f"{out}/tray_icon_template.png")
print("ok")
