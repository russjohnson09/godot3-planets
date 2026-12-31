#!/usr/bin/env python3
"""Regenerate every planet texture and app icon (Pillow only).

Planet textures land in godot/planets_godot3/assets/planets/<id>.png
(256x256 RGBA, transparent outside the disc); the sun and pluto
discs for the karaoke display land there too (EXTRA_BODIES - not
part of the eight-planet data set). The portrait app backdrop lands
in assets/backgrounds/space.png (1080x2400). App icons land in
godot/planets_godot3/assets/icons/:

    app_icon_512.png        master tile (flat square)
    app_icon_192.png        standard launcher icon
    app_icon_round_192.png  round launcher icon
    app_icon_fg_432.png     adaptive-icon foreground (disc only)
    app_icon_bg_432.png     adaptive-icon background (starfield)
    icon.png                project.godot config/icon

Run: python scripts/generate-planet-art.py
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
PLANET_DIR = ROOT / "godot" / "planets_godot3" / "assets" / "planets"
ICON_DIR = ROOT / "godot" / "planets_godot3" / "assets" / "icons"
BG_DIR = ROOT / "godot" / "planets_godot3" / "assets" / "backgrounds"

SIZE = 256
CENTER = SIZE / 2

# Hemisphere shading: light from upper-left. Applied as a multiply
# gradient after the surface features are painted.
def shade(img, cx, cy, r, strength=0.45):
    grad = Image.new("L", (img.width, img.height), 0)
    px = grad.load()
    for y in range(img.height):
        for x in range(img.width):
            d = math.hypot(x - cx, y - cy) / r
            if d > 1.0:
                continue
            # -1 lit limb .. +1 shadow limb, plus a dark rim.
            lit = ((cx - x) + (cy - y)) / (2 * r)
            v = lit * 0.7 - max(0.0, d - 0.55) * 1.6
            px[x, y] = int(max(-1.0, min(1.0, v)) * 127 + 128)
    dark = Image.new("RGBA", img.size, (0, 0, 0, 255))
    light = Image.new("RGBA", img.size, (255, 255, 240, 255))
    shaded = Image.composite(light, dark, grad.point(lambda v: v))
    return Image.blend(img, Image.alpha_composite(img, shaded), strength)


def new_canvas():
    return Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))


def disc(draw, cx, cy, r, fill):
    draw.ellipse([cx - r, cy - r, cx + r, cy + r], fill=fill)


def clip_to_disc(img, cx, cy, r):
    mask = Image.new("L", img.size, 0)
    ImageDraw.Draw(mask).ellipse([cx - r, cy - r, cx + r, cy + r], fill=255)
    out = new_canvas()
    out.paste(img, (0, 0), mask)
    return out


def bands(draw, cx, cy, r, colors, rng, wobble=6):
    y = cy - r
    i = 0
    while y < cy + r:
        h = rng.randint(8, 18)
        color = colors[i % len(colors)]
        half = math.sqrt(max(r * r - (y + h / 2 - cy) ** 2, 0))
        draw.ellipse(
            [cx - half - wobble, y, cx + half + wobble, y + h],
            fill=color,
        )
        y += h - rng.randint(0, 4)
        i += 1


def blotches(draw, cx, cy, r, rng, count, color, alpha=70, smin=6, smax=22):
    for _ in range(count):
        a = rng.uniform(0, math.tau)
        d = rng.uniform(0, r * 0.85)
        x, y = cx + math.cos(a) * d, cy + math.sin(a) * d * 0.9
        s = rng.uniform(smin, smax)
        draw.ellipse([x - s, y - s * 0.6, x + s, y + s * 0.6],
                     fill=color + (alpha,))


def planet_mercury(rng):
    img = new_canvas()
    d = ImageDraw.Draw(img)
    r = 92
    disc(d, CENTER, CENTER, r, (154, 139, 128, 255))
    blotches(d, CENTER, CENTER, r, rng, 26, (110, 98, 90), 110, 4, 16)
    blotches(d, CENTER, CENTER, r, rng, 14, (185, 170, 158), 90, 3, 9)
    img = clip_to_disc(img, CENTER, CENTER, r)
    return shade(img, CENTER, CENTER, r)


def planet_venus(rng):
    img = new_canvas()
    d = ImageDraw.Draw(img)
    r = 96
    disc(d, CENTER, CENTER, r, (232, 196, 110, 255))
    bands(d, CENTER, CENTER, r,
          [(232, 196, 110, 255), (222, 178, 92, 255), (240, 210, 140, 255)],
          rng, wobble=30)
    img = img.filter(ImageFilter.GaussianBlur(4))
    img = clip_to_disc(img, CENTER, CENTER, r)
    return shade(img, CENTER, CENTER, r)


def planet_earth(rng):
    img = new_canvas()
    d = ImageDraw.Draw(img)
    r = 96
    disc(d, CENTER, CENTER, r, (45, 96, 178, 255))
    blotches(d, CENTER, CENTER, r, rng, 10, (72, 132, 72), 235, 14, 34)
    blotches(d, CENTER, CENTER, r, rng, 6, (146, 120, 74), 200, 8, 18)
    blotches(d, CENTER, CENTER, r, rng, 16, (255, 255, 255), 60, 10, 30)
    d.ellipse([CENTER - 30, CENTER - r - 4, CENTER + 30, CENTER - r + 34],
              fill=(245, 250, 255, 220))
    d.ellipse([CENTER - 26, CENTER + r - 30, CENTER + 26, CENTER + r + 4],
              fill=(245, 250, 255, 200))
    img = img.filter(ImageFilter.GaussianBlur(2))
    img = clip_to_disc(img, CENTER, CENTER, r)
    return shade(img, CENTER, CENTER, r)


def planet_mars(rng):
    img = new_canvas()
    d = ImageDraw.Draw(img)
    r = 84
    disc(d, CENTER, CENTER, r, (190, 87, 47, 255))
    blotches(d, CENTER, CENTER, r, rng, 12, (140, 58, 32), 120, 10, 26)
    blotches(d, CENTER, CENTER, r, rng, 10, (222, 120, 70), 90, 6, 18)
    d.ellipse([CENTER - 22, CENTER - r - 4, CENTER + 22, CENTER - r + 26],
              fill=(250, 245, 240, 230))
    img = img.filter(ImageFilter.GaussianBlur(1.5))
    img = clip_to_disc(img, CENTER, CENTER, r)
    return shade(img, CENTER, CENTER, r)


def planet_jupiter(rng):
    img = new_canvas()
    d = ImageDraw.Draw(img)
    r = 116
    disc(d, CENTER, CENTER, r, (216, 165, 103, 255))
    bands(d, CENTER, CENTER, r,
          [(226, 206, 168, 255), (200, 148, 92, 255), (234, 216, 182, 255),
           (176, 118, 74, 255), (222, 190, 140, 255)],
          rng, wobble=24)
    # Great Red Spot.
    d.ellipse([CENTER + 18, CENTER + 22, CENTER + 62, CENTER + 46],
              fill=(196, 84, 52, 235))
    d.ellipse([CENTER + 26, CENTER + 28, CENTER + 54, CENTER + 42],
              fill=(214, 110, 74, 235))
    img = img.filter(ImageFilter.GaussianBlur(2))
    img = clip_to_disc(img, CENTER, CENTER, r)
    return shade(img, CENTER, CENTER, r)


def planet_saturn(rng):
    img = new_canvas()
    d = ImageDraw.Draw(img)
    r = 84
    # Back half of the ring (behind the disc).
    ring_box = [CENTER - 122, CENTER - 40, CENTER + 122, CENTER + 40]
    d.ellipse(ring_box, outline=(214, 196, 150, 235), width=16)
    d.ellipse([ring_box[0] + 8, ring_box[1] + 8, ring_box[2] - 8,
               ring_box[3] - 8], outline=(170, 150, 110, 200), width=6)
    disc(d, CENTER, CENTER, r, (224, 199, 139, 255))
    bands(d, CENTER, CENTER, r,
          [(232, 210, 156, 255), (214, 186, 128, 255), (238, 220, 176, 255)],
          rng, wobble=16)
    img = img.filter(ImageFilter.GaussianBlur(1.5))
    img = clip_to_disc(img, CENTER, CENTER, r)
    img = shade(img, CENTER, CENTER, r)
    # Front half of the ring redrawn over the disc.
    d = ImageDraw.Draw(img)
    d.arc(ring_box, 0, 180, fill=(224, 208, 164, 245), width=16)
    d.arc([ring_box[0] + 8, ring_box[1] + 8, ring_box[2] - 8,
           ring_box[3] - 8], 0, 180, fill=(186, 166, 126, 220), width=6)
    return img


def planet_uranus(rng):
    img = new_canvas()
    d = ImageDraw.Draw(img)
    r = 92
    disc(d, CENTER, CENTER, r, (143, 211, 216, 255))
    bands(d, CENTER, CENTER, r,
          [(143, 211, 216, 255), (132, 200, 207, 255), (155, 220, 224, 255)],
          rng, wobble=10)
    img = img.filter(ImageFilter.GaussianBlur(3))
    img = clip_to_disc(img, CENTER, CENTER, r)
    return shade(img, CENTER, CENTER, r, strength=0.35)


def planet_neptune(rng):
    img = new_canvas()
    d = ImageDraw.Draw(img)
    r = 92
    disc(d, CENTER, CENTER, r, (63, 95, 217, 255))
    bands(d, CENTER, CENTER, r,
          [(63, 95, 217, 255), (52, 82, 200, 255), (78, 112, 230, 255)],
          rng, wobble=14)
    d.ellipse([CENTER - 40, CENTER - 8, CENTER - 6, CENTER + 18],
              fill=(38, 58, 160, 220))
    blotches(d, CENTER, CENTER, r, rng, 6, (255, 255, 255), 50, 8, 20)
    img = img.filter(ImageFilter.GaussianBlur(2))
    img = clip_to_disc(img, CENTER, CENTER, r)
    return shade(img, CENTER, CENTER, r)


def body_sun(_rng):
    # Radiant disc with a soft corona - no hemisphere shading
    # (it is the light source).
    img = new_canvas()
    r = 84
    glow = Image.new("L", (SIZE, SIZE), 0)
    gd = ImageDraw.Draw(glow)
    gd.ellipse([CENTER - 118, CENTER - 118, CENTER + 118, CENTER + 118],
               fill=140)
    glow = glow.filter(ImageFilter.GaussianBlur(26))
    img.paste(Image.new("RGBA", img.size, (255, 140, 30, 255)),
              (0, 0), glow)
    d = ImageDraw.Draw(img)
    disc(d, CENTER, CENTER, r, (255, 196, 66, 255))
    blotches(d, CENTER, CENTER, r, _rng, 10, (255, 150, 40), 90, 8, 22)
    disc(d, CENTER - 8, CENTER - 10, int(r * 0.62), (255, 226, 140, 235))
    img = img.filter(ImageFilter.GaussianBlur(1.5))
    # Re-apply the corona: the blur pass softened it.
    img.paste(Image.new("RGBA", img.size, (255, 120, 20, 255)),
              (0, 0), glow.point(lambda v: int(v * 0.5)))
    d = ImageDraw.Draw(img)
    d.ellipse([CENTER - r, CENTER - r, CENTER + r, CENTER + r],
              outline=(255, 230, 150, 200), width=3)
    return img


def body_pluto(rng):
    # Cream/tan dwarf planet with the pale heart (Tombaugh Regio)
    # and the dark equatorial band (Cthulhu Macula).
    img = new_canvas()
    d = ImageDraw.Draw(img)
    r = 72
    disc(d, CENTER, CENTER, r, (196, 171, 138, 255))
    bands(d, CENTER, CENTER - r * 0.55, int(r * 0.55),
          [(150, 112, 82, 255), (168, 128, 95, 255)], rng, wobble=8)
    blotches(d, CENTER, CENTER, r, rng, 10, (160, 130, 100), 80, 5, 14)
    # The heart: two overlapping pale lobes, lower-left of center.
    d.ellipse([CENTER - 42, CENTER - 6, CENTER - 2, CENTER + 40],
              fill=(236, 222, 198, 235))
    d.ellipse([CENTER - 18, CENTER - 10, CENTER + 30, CENTER + 36],
              fill=(232, 216, 190, 225))
    img = img.filter(ImageFilter.GaussianBlur(2))
    img = clip_to_disc(img, CENTER, CENTER, r)
    return shade(img, CENTER, CENTER, r)


# Extra bodies shown by the karaoke display - not part of the
# eight-planet data set, so they live outside PLANETS.
EXTRA_BODIES = {
    "sun": body_sun,
    "pluto": body_pluto,
}


PLANETS = {
    "mercury": planet_mercury,
    "venus": planet_venus,
    "earth": planet_earth,
    "mars": planet_mars,
    "jupiter": planet_jupiter,
    "saturn": planet_saturn,
    "uranus": planet_uranus,
    "neptune": planet_neptune,
}


def starfield(size, rng, stars=120):
    img = Image.new("RGBA", (size, size), (10, 14, 34, 255))
    d = ImageDraw.Draw(img)
    for _ in range(stars):
        x, y = rng.uniform(0, size), rng.uniform(0, size)
        s = rng.uniform(0.6, 2.2)
        a = rng.randint(90, 230)
        d.ellipse([x - s, y - s, x + s, y + s], fill=(255, 255, 255, a))
    return img


BG_SIZE = (1080, 2400)


def space_background(rng):
    """Portrait app backdrop: deep-navy starfield + faint nebula
    washes. Deliberately dark and low-contrast - every screen's text
    has to stay readable on top of it."""
    w, h = BG_SIZE
    img = Image.new("RGBA", (w, h), (8, 10, 26, 255))
    # Nebula washes: radial blobs painted at 1/8 scale and upscaled -
    # the bicubic stretch is a cheap soft gradient.
    small = Image.new("RGBA", (w // 8, h // 8), (0, 0, 0, 0))
    sd = ImageDraw.Draw(small)
    for _ in range(6):
        x = rng.uniform(0, w // 8)
        y = rng.uniform(0, h // 8)
        r = rng.uniform(w // 24, w // 8)
        col = rng.choice([(64, 80, 160), (110, 60, 140), (36, 110, 130)])
        sd.ellipse([x - r, y - r, x + r, y + r], fill=col + (24,))
    small = small.filter(ImageFilter.GaussianBlur(w // 40))
    img = Image.alpha_composite(img, small.resize((w, h), Image.BICUBIC))
    d = ImageDraw.Draw(img)
    for _ in range(700):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        s = rng.uniform(0.5, 2.0)
        a = rng.randint(60, 190)
        d.ellipse([x - s, y - s, x + s, y + s], fill=(255, 255, 255, a))
    # A sparse set of brighter stars with cross glints.
    for _ in range(60):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        s = rng.uniform(1.6, 3.2)
        d.ellipse([x - s, y - s, x + s, y + s], fill=(255, 255, 255, 230))
        g = s * 3.5
        d.line([x - g, y, x + g, y], fill=(255, 255, 255, 70), width=1)
        d.line([x, y - g, x, y + g], fill=(255, 255, 255, 70), width=1)
    return img


def make_icons(rng):
    ICON_DIR.mkdir(parents=True, exist_ok=True)
    # Master tile: Saturn art centered on a starfield.
    master = starfield(512, rng, 200)
    planet = PLANETS["saturn"](rng).resize((380, 380), Image.LANCZOS)
    master.alpha_composite(planet, (66, 66))
    master.save(ICON_DIR / "app_icon_512.png")
    master.resize((192, 192), Image.LANCZOS).save(ICON_DIR / "app_icon_192.png")
    master.resize((64, 64), Image.LANCZOS).save(ICON_DIR / "icon.png")

    round_icon = master.resize((192, 192), Image.LANCZOS)
    mask = Image.new("L", (192, 192), 0)
    ImageDraw.Draw(mask).ellipse([0, 0, 192, 192], fill=255)
    out = Image.new("RGBA", (192, 192), (0, 0, 0, 0))
    out.paste(round_icon, (0, 0), mask)
    out.save(ICON_DIR / "app_icon_round_192.png")

    # Adaptive icon: foreground planet at ~66% of the 432 canvas,
    # background a plain starfield tile.
    bg = starfield(432, rng, 140)
    bg.save(ICON_DIR / "app_icon_bg_432.png")
    fg = Image.new("RGBA", (432, 432), (0, 0, 0, 0))
    fg_planet = PLANETS["saturn"](rng).resize((300, 300), Image.LANCZOS)
    fg.alpha_composite(fg_planet, (66, 66))
    fg.save(ICON_DIR / "app_icon_fg_432.png")


def main():
    rng = random.Random(20261230)
    PLANET_DIR.mkdir(parents=True, exist_ok=True)
    for name, fn in PLANETS.items():
        img = fn(rng)
        path = PLANET_DIR / f"{name}.png"
        img.save(path)
        print(f"wrote {path.relative_to(ROOT)}")
    for name, fn in EXTRA_BODIES.items():
        img = fn(rng)
        path = PLANET_DIR / f"{name}.png"
        img.save(path)
        print(f"wrote {path.relative_to(ROOT)}")
    BG_DIR.mkdir(parents=True, exist_ok=True)
    space_background(rng).save(BG_DIR / "space.png")
    print(f"wrote {(BG_DIR / 'space.png').relative_to(ROOT)}")
    make_icons(rng)
    for p in sorted(ICON_DIR.glob("*.png")):
        print(f"wrote {p.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
