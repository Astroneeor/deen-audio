"""Regenerates the app icons (Windows .ico, macOS AppIcon set; Linux packaging reuses the 256 px PNG;
the web app's favicon, manifest icons and apple-touch-icon)
from the Sakina eight-pointed star: brass star on the night ground, in a
rounded square.

Run from the repo root: python3 tool/generate_app_icons.py
Needs Pillow."""
import math
from PIL import Image, ImageDraw

NIGHT = (0x14, 0x2D, 0x32, 255)   # SakinaTokens.night.bg
RAISED = (0x1D, 0x3B, 0x41, 255)  # a lifted ring, so the edge reads on dark taskbars
BRASS = (0xC9, 0xAD, 0x72, 255)   # SakinaTokens.night.brassText


def icon(size, bleed=False, star=0.36):
    """The icon at `size` px. `bleed`: an opaque square of the night ground
    with no rounded frame, for platforms that cut their own shape (maskable
    web icons, iOS home screen). `star`: the star's radius as a share of the
    side."""
    ss = 4
    S = size * ss
    img = Image.new("RGBA", (S, S), NIGHT if bleed else (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    if not bleed:
        rad = S * 0.22
        d.rounded_rectangle([0, 0, S - 1, S - 1], radius=rad, fill=RAISED)
        inset = max(ss, S * 0.025)
        d.rounded_rectangle([inset, inset, S - 1 - inset, S - 1 - inset],
                            radius=rad - inset, fill=NIGHT)
    c = S / 2
    r = S * star
    pts = []
    for i in range(16):
        a = -math.pi / 2 + i * math.pi / 8
        rr = r if i % 2 == 0 else r * 0.7
        pts.append((c + rr * math.cos(a), c + rr * math.sin(a)))
    d.polygon(pts, fill=BRASS)
    if size >= 24:
        k = r * 0.24
        d.ellipse([c - k, c - k, c + k, c + k], fill=NIGHT)
    return img.resize((size, size), Image.LANCZOS)


icon(256).save("windows/runner/resources/app_icon.ico",
               sizes=[(s, s) for s in (16, 20, 24, 32, 40, 48, 64, 128, 256)])
mac = "macos/Runner/Assets.xcassets/AppIcon.appiconset"
for s in (16, 32, 64, 128, 256, 512, 1024):
    icon(s).save(f"{mac}/app_icon_{s}.png")

# Web app (web/manifest.json, web/index.html).
icon(48).save("web/favicon.png")
for s in (192, 512):
    icon(s).save(f"web/icons/Icon-{s}.png")
    # Maskable: full bleed, the star inside the central 80 % safe zone.
    icon(s, bleed=True, star=0.29).convert("RGB").save(f"web/icons/Icon-maskable-{s}.png")
# iOS: opaque (transparency turns black), corners rounded by the system.
icon(180, bleed=True, star=0.33).convert("RGB").save("web/icons/apple-touch-icon.png")
print("ok")
