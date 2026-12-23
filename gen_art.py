"""Beautiful sprite generation for The Warren Below.

Hand-painted-feel 2D sprites: soft gradients, organic noise texture,
warm painterly palette per the spec (§5 "Handcrafted Bramble-Punk").
All sprites are 64x64 (2x the old 32px) for crisper rendering.
"""
import math
import random
from PIL import Image, ImageDraw, ImageFilter

S = 64  # sprite size

def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))

def noise_field(w, h, scale, seed):
    """Smooth value-noise field in [0,1]."""
    rng = random.Random(seed)
    gw, gh = max(2, w // scale), max(2, h // scale)
    grid = [[rng.random() for _ in range(gw)] for _ in range(gh)]
    img = Image.new('L', (gw, gh))
    img.putdata([int(grid[y][x] * 255) for y in range(gh) for x in range(gw)])
    return img.resize((w, h), Image.BICUBIC)

def tile(name, base_top, base_bottom, seed, speckle=None, speckle_color=None):
    """A terrain tile with vertical gradient + organic noise + speckles."""
    img = Image.new('RGBA', (S, S))
    px = img.load()
    noise = noise_field(S, S, 8, seed)
    fine = noise_field(S, S, 3, seed + 100)
    for y in range(S):
        for x in range(S):
            t = y / S
            base = lerp(base_top, base_bottom, t)
            n = noise.getpixel((x, y)) / 255.0
            f = fine.getpixel((x, y)) / 255.0
            # blend noise into the base (multiply-ish)
            r = int(base[0] * (0.85 + 0.3 * n) * (0.95 + 0.1 * f))
            g = int(base[1] * (0.85 + 0.3 * n) * (0.95 + 0.1 * f))
            b = int(base[2] * (0.85 + 0.3 * n) * (0.95 + 0.1 * f))
            px[x, y] = (max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)), 255)
    # speckles (pebbles, roots, crystals)
    if speckle and speckle_color:
        draw = ImageDraw.Draw(img)
        rng = random.Random(seed + 7)
        for _ in range(speckle):
            cx = rng.randint(4, S - 5)
            cy = rng.randint(4, S - 5)
            rad = rng.randint(1, 3)
            col = tuple(max(0, min(255, int(c + rng.randint(-20, 20)))) for c in speckle_color) + (255,)
            draw.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=col)
    return img

def save(img, path):
    img.save(path)
    print('wrote', path)

import os
os.makedirs('art/tiles', exist_ok=True)
os.makedirs('art/chars', exist_ok=True)
os.makedirs('art/deployables', exist_ok=True)
os.makedirs('art/charms', exist_ok=True)

# --- Terrain tiles: warm painterly palette (spec §5) ---
# soil: sunlit bank clay, warm browns
save(tile('soil', (122, 92, 62), (94, 68, 44), 1, speckle=14, speckle_color=(70, 50, 32)), 'art/tiles/soil.png')
# clay: cooler, denser
save(tile('clay', (140, 104, 76), (108, 78, 56), 2, speckle=10, speckle_color=(88, 62, 44)), 'art/tiles/clay.png')
# rock: blue-grey stone with mineral flecks
save(tile('rock', (96, 98, 110), (70, 72, 84), 3, speckle=18, speckle_color=(130, 134, 150)), 'art/tiles/rock.png')
# rootmat: living earth, green with root veins
img = tile('rootmat', (92, 118, 62), (64, 88, 44), 4, speckle=8, speckle_color=(120, 150, 80))
draw = ImageDraw.Draw(img)
rng = random.Random(44)
for _ in range(6):
    x0, y0 = rng.randint(0, S), rng.randint(0, S)
    x1, y1 = rng.randint(0, S), rng.randint(0, S)
    draw.line([x0, y0, x1, y1], fill=(150, 180, 100, 200), width=2)
save(img, 'art/tiles/rootmat.png')
# mud: wet dark earth
save(tile('mud', (84, 66, 48), (58, 44, 32), 5, speckle=12, speckle_color=(50, 38, 28)), 'art/tiles/mud.png')
# crystal: glowing violet-blue with facets
img = tile('crystal', (110, 130, 190), (80, 96, 160), 6, speckle=10, speckle_color=(170, 200, 250))
draw = ImageDraw.Draw(img)
for _ in range(5):
    cx, cy = random.Random(66 + _).randint(8, S - 8), random.Random(77 + _).randint(8, S - 8)
    draw.polygon([(cx, cy - 6), (cx + 5, cy), (cx, cy + 6), (cx - 5, cy)],
                 fill=(190, 220, 255, 220), outline=(230, 245, 255, 255))
save(img, 'art/tiles/crystal.png')
# water: teal with surface shimmer
img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
px = img.load()
noise = noise_field(S, S, 6, 7)
for y in range(S):
    for x in range(S):
        n = noise.getpixel((x, y)) / 255.0
        shimmer = 0.5 + 0.5 * math.sin(x * 0.4 + y * 0.25 + n * 6)
        r = int(30 + 40 * shimmer)
        g = int(90 + 60 * shimmer)
        b = int(140 + 70 * shimmer)
        px[x, y] = (r, g, b, 210)
save(img, 'art/tiles/water.png')
# rubble: broken debris
save(tile('rubble', (110, 104, 96), (84, 78, 72), 8, speckle=24, speckle_color=(70, 64, 58)), 'art/tiles/rubble.png')
# air: soft dark with faint depth gradient (the "empty" look)
img = Image.new('RGBA', (S, S))
px = img.load()
for y in range(S):
    t = y / S
    c = lerp((16, 24, 20), (8, 12, 10), t)
    for x in range(S):
        px[x, y] = c + (255,)
save(img, 'art/tiles/air.png')

# --- Rabbit character: fluffy, silhouette-first, lantern glow ---
def make_rabbit():
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    cream = (245, 233, 216, 255)
    cream_dark = (222, 202, 180, 255)
    ear_inner = (244, 190, 190, 255)
    eye = (44, 34, 34, 255)
    nose = (230, 160, 160, 255)
    # body (plump oval)
    draw.ellipse([14, 26, 50, 58], fill=cream)
    # head
    draw.ellipse([20, 12, 44, 34], fill=cream)
    # ears (long, with pink inner)
    draw.ellipse([22, 2, 30, 22], fill=cream)
    draw.ellipse([34, 2, 42, 22], fill=cream)
    draw.ellipse([24, 5, 28, 18], fill=ear_inner)
    draw.ellipse([36, 5, 40, 18], fill=ear_inner)
    # belly shading
    draw.ellipse([22, 40, 42, 56], fill=cream_dark)
    # eye + nose
    draw.ellipse([36, 20, 40, 24], fill=eye)
    draw.ellipse([38, 26, 41, 29], fill=nose)
    # tail puff
    draw.ellipse([10, 44, 20, 54], fill=cream)
    # feet
    draw.ellipse([24, 54, 32, 60], fill=cream_dark)
    draw.ellipse([36, 54, 44, 60], fill=cream_dark)
    # soft outline for readability
    outline = img.copy()
    od = ImageDraw.Draw(outline)
    # (skip complex outline; the silhouette is already readable)
    return img
save(make_rabbit(), 'art/chars/rabbit.png')

# --- Deployables: crafted objects with material character ---
def wood_panel(seed):
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    px = img.load()
    rng = random.Random(seed)
    for y in range(S):
        grain = 0.5 + 0.5 * math.sin(y * 0.6 + rng.random() * 3)
        for x in range(S):
            r = int(150 + 30 * grain)
            g = int(110 + 24 * grain)
            b = int(70 + 18 * grain)
            px[x, y] = (r, g, b, 255)
    return img

# shoring: crossed timber beams
img = wood_panel(11)
draw = ImageDraw.Draw(img)
draw.line([8, 8, 56, 56], fill=(120, 84, 50, 255), width=8)
draw.line([56, 8, 8, 56], fill=(120, 84, 50, 255), width=8)
draw.line([8, 8, 56, 56], fill=(160, 116, 72, 255), width=4)
draw.line([56, 8, 8, 56], fill=(160, 116, 72, 255), width=4)
save(img, 'art/deployables/shoring.png')

# firebreak: cleared dirt trench with stone edge
img = tile('firebreak', (100, 78, 58), (76, 58, 42), 12, speckle=16, speckle_color=(60, 46, 34))
draw = ImageDraw.Draw(img)
draw.rectangle([0, 24, S, 40], fill=(58, 44, 32, 255))
for x in range(0, S, 8):
    draw.ellipse([x, 22, x + 6, 28], fill=(90, 88, 96, 255))
    draw.ellipse([x + 2, 36, x + 8, 42], fill=(90, 88, 96, 255))
save(img, 'art/deployables/firebreak.png')

# sluice: water gate with wooden frame
img = wood_panel(13)
draw = ImageDraw.Draw(img)
draw.rectangle([16, 8, 48, 56], fill=(70, 110, 140, 255))
draw.rectangle([20, 12, 44, 52], fill=(100, 150, 190, 255))
for y in range(16, 52, 8):
    draw.line([20, y, 44, y], fill=(140, 190, 220, 200), width=2)
save(img, 'art/deployables/sluice.png')

# lantern: glowing warm light source
img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
draw = ImageDraw.Draw(img)
# glow halo
for rad, alpha in [(28, 40), (22, 70), (16, 110)]:
    draw.ellipse([32 - rad, 32 - rad, 32 + rad, 32 + rad], fill=(255, 210, 120, alpha))
# lantern body
draw.rectangle([26, 22, 38, 44], fill=(90, 70, 50, 255))
draw.rectangle([28, 24, 36, 42], fill=(255, 220, 140, 255))
draw.rectangle([30, 18, 34, 22], fill=(70, 54, 40, 255))
save(img, 'art/deployables/lantern.png')

# ladder: rungs between two rails
img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
draw = ImageDraw.Draw(img)
draw.rectangle([18, 4, 24, 60], fill=(150, 110, 70, 255))
draw.rectangle([40, 4, 46, 60], fill=(150, 110, 70, 255))
for y in range(10, 58, 10):
    draw.rectangle([22, y, 42, y + 5], fill=(170, 128, 84, 255))
save(img, 'art/deployables/ladder.png')

# --- Charms: elemental glowing orbs ---
def charm(name, core, glow, seed):
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    rng = random.Random(seed)
    # outer glow
    for rad, alpha in [(30, 30), (24, 55), (18, 90)]:
        draw.ellipse([32 - rad, 32 - rad, 32 + rad, 32 + rad], fill=glow + (alpha,))
    # core orb with inner highlight
    draw.ellipse([20, 20, 44, 44], fill=core + (255,))
    draw.ellipse([24, 22, 34, 32], fill=(255, 255, 255, 120))
    # sparkles
    for _ in range(6):
        a = rng.random() * math.tau
        r = rng.randint(14, 26)
        sx, sy = int(32 + r * math.cos(a)), int(32 + r * math.sin(a))
        draw.ellipse([sx - 1, sy - 1, sx + 1, sy + 1], fill=(255, 255, 255, 200))
    save(img, f'art/charms/{name}.png')

charm('water', (70, 150, 220), (120, 200, 255), 21)
charm('ember', (235, 120, 50), (255, 180, 90), 22)
charm('air', (200, 215, 230), (235, 245, 255), 23)
charm('earth', (150, 120, 80), (200, 170, 120), 24)

print('all sprites regenerated at 64px')
