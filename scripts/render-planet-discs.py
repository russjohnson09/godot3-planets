#!/usr/bin/env python3
"""Render round planet discs from equirectangular surface maps.

Inputs:  assets_raw/2k_<body>.jpg equirectangular maps
         (Solar System Scope, CC BY 4.0 - see docs/assets/used/)
         plus the NASA Pluto mosaic (public domain).
Outputs: godot/planets_godot3/assets/planets/<id>.png - the same
         256x256 RGBA disc format the Pillow-generated art used,
         so every consumer (rows, detail, karaoke) is unchanged.

Each disc is an orthographic projection of the map's front
hemisphere, hemisphere-shaded like the generated art was
(light from upper-left) and composited with the same canvas
size so the scenes do not move.

Run: python scripts/render-planet-discs.py
"""
import importlib.util
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

# Reuse the generator's helpers; the filename has a hyphen so it
# cannot be imported by name.
_spec = importlib.util.spec_from_file_location(
    "generate_planet_art",
    Path(__file__).resolve().parent / "generate-planet-art.py")
_art = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_art)
SIZE, CENTER = _art.SIZE, _art.CENTER
new_canvas, shade = _art.new_canvas, _art.shade

ROOT = Path(__file__).resolve().parent.parent
RAW_DIR = ROOT / "assets_raw"
PLANET_DIR = ROOT / "godot" / "planets_godot3" / "assets" / "planets"

# <id>: (map file, disc radius, longitude center as map u 0..1).
# u picks which face looks at the viewer - chosen for the most
# recognizable side (Earth: Americas, Jupiter: Great Red Spot).
BODIES = {
    "mercury": ("2k_mercury.jpg", 92, 0.5),
    "venus": ("2k_venus_atmosphere.jpg", 96, 0.5),
    "earth": ("2k_earth_daymap.jpg", 96, 0.22),
    "mars": ("2k_mars.jpg", 84, 0.5),
    "jupiter": ("2k_jupiter.jpg", 116, 0.35),
    "saturn": ("2k_saturn.jpg", 84, 0.5),
    "uranus": ("2k_uranus.jpg", 92, 0.5),
    "neptune": ("2k_neptune.jpg", 92, 0.5),
    "sun": ("2k_sun.jpg", 84, 0.5),
    "pluto": ("pluto_color_mapmosaic.jpg", 72, 0.5),
}


def render_disc(map_img, r, u_center):
    """Orthographic projection: sample the equirect map at the
    lat/lon each output pixel's sphere point sees."""
    w, h = map_img.size
    src = map_img.load()
    out = new_canvas()
    dst = out.load()
    cx = cy = CENTER
    for y in range(SIZE):
        ny = (y - cy) / r
        for x in range(SIZE):
            nx = (x - cx) / r
            d2 = nx * nx + ny * ny
            if d2 > 1.0:
                continue
            z = math.sqrt(1.0 - d2)
            lat = math.asin(max(-1.0, min(1.0, -ny)))
            lon_off = math.atan2(nx, z)  # -pi/2..pi/2 across the disc
            u = (u_center + lon_off / (2 * math.pi)) % 1.0
            v = (math.pi / 2 - lat) / math.pi
            dst[x, y] = src[
                min(w - 1, int(u * w)), min(h - 1, int(v * h))]
    return out


def saturn_ring(img, r):
    """The SSS ring strip is a radial color profile, not an
    edge-on image: each column is one annulus of the ring. Render
    it as concentric squashed ellipses - full ellipse behind the
    disc, bottom arc over it."""
    strip = Image.open(RAW_DIR / "2k_saturn_ring_alpha.png").convert("RGBA")
    sw, sh = strip.size
    spx = strip.load()
    outer, inner = 124.0, 96.0  # annulus radii around the r=84 disc
    squash = 0.42               # ring tilt: ellipse h = w * squash
    back = Image.new("RGBA", img.size, (0, 0, 0, 0))
    front = Image.new("RGBA", img.size, (0, 0, 0, 0))
    bd, fd = ImageDraw.Draw(back), ImageDraw.Draw(front)
    for i in range(sw):
        rad = inner + (outer - inner) * (1.0 - i / (sw - 1))
        col = spx[i, sh // 2]
        if col[3] < 8:
            continue
        bbox = [CENTER - rad, CENTER - rad * squash,
                CENTER + rad, CENTER + rad * squash]
        bd.ellipse(bbox, outline=col, width=2)
        fd.arc(bbox, 0, 180, fill=col, width=2)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.alpha_composite(back)
    out.alpha_composite(img)
    out.alpha_composite(front)
    return out


def main():
    for name, (fname, r, u_center) in BODIES.items():
        path = RAW_DIR / fname
        if not path.exists():
            print(f"SKIP {name}: {fname} missing")
            continue
        src = Image.open(path).convert("RGB")
        img = render_disc(src, r, u_center)
        if name == "sun":
            # The sun is the light source - brighten the limb
            # instead of shading it.
            img = img.filter(ImageFilter.GaussianBlur(1.0))
            d = ImageDraw.Draw(img)
            d.ellipse([CENTER - r, CENTER - r, CENTER + r, CENTER + r],
                      outline=(255, 230, 150, 220), width=3)
        else:
            img = shade(img, CENTER, CENTER, r, strength=0.45)
        if name == "saturn":
            img = saturn_ring(img, r)
        out_path = PLANET_DIR / f"{name}.png"
        img.save(out_path)
        print(f"wrote {out_path.relative_to(ROOT)}")


if __name__ == "__main__":
    main()
