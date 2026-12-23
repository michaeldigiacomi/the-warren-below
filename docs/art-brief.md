# The Warren Below — Art Brief (v2)

*For a human artist or an AI asset pipeline. Goal: replace the procedural
prototype art with a cohesive, beautiful sprite set. Every asset below is
specified with size, palette, and constraints so output can be dropped into
the Godot project (`game/art/`) without rework.*

**v2 update (2026-12-23):** Owner approved three Gemini-generated reference
images as the style target — stored in `art/style-refs/` (ref1.jpg =
sprite strip with chroma-key magenta, ref2.gif = 30-frame animation, ref3.jpg
= the warm earthy storybook palette). The locked palette is in
`art/style-refs/PALETTE.md`: deep browns `#3F2D21`/`#523B29`, dark umber
`#221A1E`, warm mid-browns `#745942`/`#6B4D31`, olive-sage `#A8A973`/
`#69755C`, pale cream `#DADEB8`. **All generated assets must match this
palette and the ref1/ref2 rendering style** (soft painterly texture, warm
low-key lighting, chunky organic shapes).

## Style target

**"Handcrafted Bramble-Punk"** — chunky, stylized, organic low-to-mid-poly
feel rendered in 2D; hand-painted or hand-textured surfaces; natural
materials (bound wood, rope ties, woven straw, clay pipes, hand-chiseled
stone, glowing lanterns). Warm, cozy, storybook — think *Timberborn* meets
a children's illustrated book. Soft directional light from above-left.
Slight grain/texture on every surface so nothing looks flat.

**Palette (global):**
- Spring teal `#2E9BB0` (water, crystals, charm glow)
- Ember orange `#EB7832` (fire, lantern light, ember charm)
- Moss green `#7BA05B` (grass, root-mat, forage)
- Clay brown `#8A6A48` / `#5E4430` (soil, tunnels, wood)
- Dusk amber `#E8C878` (background sky, highlights)
- Deep indigo `#2A2440` (the deep, darkness)

**Lighting rule:** every sprite must work under a warm `PointLight2D`
lantern glow and in near-darkness. No sprite may rely on baked lighting
that fights a dynamic light.

## Asset list

All sprites: **64×64 px**, transparent background (RGBA PNG), unless noted.
Grid: 1 world cell = 24 px on screen; sprites are drawn at 64 px and scaled.

### 1. Terrain tiles (9 base + variations)
| Tile | Notes |
|---|---|
| `soil` | warm bank clay, soft, diggable; 3 variants (`soil_v0..2`) to break repetition |
| `clay` | cooler, denser; 3 variants |
| `rock` | blue-grey stone with mineral flecks; 3 variants |
| `rootmat` | living earth, green with root veins; flammable |
| `mud` | wet dark earth, floods fast |
| `crystal` | glowing violet-blue facets; rare, valuable |
| `water` | teal with surface shimmer; **4 animation frames** (`water_f0..3`) that loop |
| `rubble` | broken debris from quakes |
| `air` | soft dark with faint depth gradient (the "empty" look) |
| `soil_grass` | surface tile: grass-topped soil with wildflowers and grass blades |

### 2. Character
| Asset | Notes |
|---|---|
| `rabbit` | the hero, **Pip**: small fluffy cream rabbit, long ears (pink inner), silhouette-first so it reads at 24 px on screen. Carries a lantern. Needs: idle, dig, climb, swim, hurt — 4–8 frames each if animated. |

### 3. Deployables (5)
| Asset | Notes |
|---|---|
| `shoring` | crossed timber beams, prevents collapse |
| `firebreak` | cleared dirt trench with stone edge, stops fire |
| `sluice` | framed water gate, routes floods |
| `lantern` | glowing warm light source (casts `PointLight2D`) |
| `ladder` | rung ladder, climbs any width |

### 4. Charms (4 elemental orbs)
| Asset | Notes |
|---|---|
| `charm_water` | teal orb, inner highlight, sparkles |
| `charm_ember` | orange orb |
| `charm_air` | pale silver-blue orb |
| `charm_earth` | brown-gold orb |

### 5. FX / atmosphere
| Asset | Notes |
|---|---|
| `light` | radial white→transparent falloff for `PointLight2D` (128×128) |
| `background` | 512×512 parallax gradient: dusk sky → deep earth |
| `dust` | soft brown puff (digging juice, 32×32) |
| `bubble` | underwater bubble (16×16) |
| `ember` | ember spark (16×16) |
| `mote` | ambient dust mote (8×8) |

### 6. Realm palettes (stretch — the four visual worlds)
Each realm re-tints the same tile set with a distinct palette + signature
visual:
- **Meadow Hill** — sunlit golds, spring teal; aquifer glow, sun shafts
- **Emberdeep** — ember orange, deep maroon; magma cracks, ember-lit caverns
- **Windcliff** — pale gold, grey-blue; sky light shafts, dust motes
- **Rootdeep** — deep indigo, crystal violet; bioluminescent veins
- **The Heart** — all four palettes converging

## Constraints for any pipeline (human or AI)

1. **Consistency is the hard part.** Same light angle, same grain, same
   palette across every asset. One artist or one tightly-controlled style
   reference — not per-asset random generation.
2. **Transparency + clean edges.** No background bleed; tiles must tile
   seamlessly (especially soil/clay/rock/water).
3. **Readability at 24 px.** The rabbit and deployables must be recognizable
   when small on screen. Silhouette first, detail second.
4. **Tileable.** Terrain tiles must repeat without visible seams.
5. **Animation frames must loop.** Water shimmer, rabbit idle.
6. **Deliver as PNG spritesheets or individual PNGs** named exactly as above,
   placed in `game/art/tiles/`, `game/art/chars/`, `game/art/deployables/`,
   `game/art/charms/`, `game/art/fx/`.

## What "done" looks like

A screenshot of the game where: the surface reads as a sunlit meadow, the
tunnel network reads as hand-dug warrens with warm lantern glow, the rabbit
is unmistakably a cute rabbit at a glance, water shimmers, and the whole
frame looks like a premium indie game — not a prototype.
