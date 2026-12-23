"""Flat, readable tile pass for The Warren Below.

The AI-generated tiles are busy/painterly and turn to mush at 24px cells.
This pass generates FLAT, high-contrast tiles with clear silhouettes and
strong per-type identity, so terrain reads instantly at phone size.

Style: flat fills + subtle vertical gradient + minimal detail (a few
pebbles/veins max), bold distinct hues per terrain type.
"""
import math
import random
from PIL import Image, ImageDraw

S = 64  # tile size (renders at 24px cells, 2.6x downscale = crisp)

def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))

def flat_tile(name, top, bottom, seed, detail=None, detail_color=None,
              edge=None, edge_color=None):
    """Flat tile: vertical gradient, optional sparse detail, optional top edge."""
    img = Image.new('RGBA', (S, S))
    px = img.load()
    rng = random.Random(seed)
    for y in range(S):
        t = y / S
        base = lerp(top, bottom, t)
        for x in range(S):
            # tiny deterministic jitter to avoid banding, keep it FLAT
            j = (rng.random() - 0.5) * 8
            c = tuple(max(0, min(255, int(base[i] + j))) for i in range(3))
            px[x, y] = c + (255,)
    draw = ImageDraw.Draw(img)
    if detail and detail_color:
        for _ in range(detail):
            cx = rng.randint(6, S - 7)
            cy = rng.randint(6, S - 7)
            rad = rng.randint(2, 4)
            col = tuple(max(0, min(255, int(c + rng.randint(-15, 15)))) for c in detail_color) + (255,)
            draw.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=col)
    if edge and edge_color:
        # a bold top edge band (e.g. grass line on soil)
        draw.rectangle([0, 0, S, edge], fill=edge_color + (255,))
    return img

def save(img, path):
    img.save(path)
    print('wrote', path)

import os
os.makedirs('game/art/tiles/flat', exist_ok=True)

# --- Flat terrain tiles: bold, distinct, readable ---
# soil: warm brown with a grass-green top edge (the surface tile)
save(flat_tile('soil', (150, 110, 70), (120, 86, 52), 1,
               detail=6, detail_color=(90, 64, 40),
               edge=8, edge_color=(96, 140, 64)),
     'game/art/tiles/flat/soil.png')
# clay: denser, cooler brown-orange
save(flat_tile('clay', (170, 120, 82), (134, 94, 62), 2,
               detail=8, detail_color=(104, 72, 48)),
     'game/art/tiles/flat/clay.png')
# rock: blue-grey stone, bold mineral flecks
save(flat_tile('rock', (110, 114, 128), (82, 86, 100), 3,
               detail=12, detail_color=(150, 156, 176)),
     'game/art/tiles/flat/rock.png')
# rootmat: living green earth with root veins
img = flat_tile('rootmat', (104, 140, 70), (76, 108, 50), 4,
                detail=6, detail_color=(140, 176, 92))
draw = ImageDraw.Draw(img)
rng = random.Random(44)
for _ in range(7):
    x0, y0 = rng.randint(0, S), rng.randint(0, S)
    x1, y1 = rng.randint(0, S), rng.randint(0, S)
    draw.line([x0, y0, x1, y1], fill=(170, 205, 120, 220), width=3)
save(img, 'game/art/tiles/flat/rootmat.png')
# mud: wet dark earth
save(flat_tile('mud', (96, 74, 52), (66, 50, 36), 5,
               detail=8, detail_color=(52, 40, 30)),
     'game/art/tiles/flat/mud.png')
# crystal: glowing violet-blue with bold facets
img = flat_tile('crystal', (124, 144, 205), (92, 108, 175), 6,
                detail=6, detail_color=(180, 210, 255))
draw = ImageDraw.Draw(img)
for _ in range(6):
    cx, cy = random.Random(66 + _).randint(10, S - 10), random.Random(77 + _).randint(10, S - 10)
    draw.polygon([(cx, cy - 8), (cx + 6, cy), (cx, cy + 8), (cx - 6, cy)],
                 fill=(200, 228, 255, 235), outline=(240, 250, 255, 255))
save(img, 'game/art/tiles/flat/crystal.png')
# water: bright teal with clear surface waves
img = Image.new('RGBA', (S, S))
px = img.load()
for y in range(S):
    for x in range(S):
        wave = 0.5 + 0.5 * math.sin(x * 0.5 + y * 0.3)
        r = int(40 + 50 * wave)
        g = int(120 + 70 * wave)
        b = int(180 + 60 * wave)
        px[x, y] = (r, g, b, 235)
save(img, 'game/art/tiles/flat/water.png')
# rubble: broken debris, muted
save(flat_tile('rubble', (124, 116, 106), (94, 88, 80), 8,
               detail=16, detail_color=(76, 70, 62)),
     'game/art/tiles/flat/rubble.png')
# air: soft dark cave air with faint depth
img = Image.new('RGBA', (S, S))
px = img.load()
for y in range(S):
    t = y / S
    c = lerp((20, 28, 24), (10, 14, 12), t)
    for x in range(S):
        px[x, y] = c + (255,)
save(img, 'game/art/tiles/flat/air.png')

print('flat tile pass done')