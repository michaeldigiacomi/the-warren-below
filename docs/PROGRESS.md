# The Warren Below — Build Progress

Canonical spec: `game-proposal/the-warren-below-design-spec.md` (v1.6)

## Status: Prototype phase, week 1 (greybox) — expanded scope

**Owner directive (2026-12-23):** do NOT put this on a phone yet. The current
greybox is not playable in its current state. Build out "more of everything"
before any device packaging: real gameplay systems, real art, real feel.

### Done
- **World simulation** (`tests/world_sim.py`): deterministic Python core —
  cell terrain, digging, gravity/clinging (§4.6), rising-line flood surge
  (§4.7), fire spread, drowning/burning, run state machine.
- **Tests** (`tests/test_world_sim.py`): 11/11 passing — generation,
  dig/move, gravity fall, narrow-shaft cling, surge rise + flooding,
  drowning, surfacing, fire spread, carry-penalty cap, and a full
  dig→descend→surge→escape→surface integration test.
- **Bugs fixed (this session):**
  - Surge rise rate was 4× too slow (reached fury in ~400s); corrected
    to ~40s.
  - Rabbit spawned buried in soil (y=1); now spawns on the surface (y=0).
  - Climbing up a 1-wide shaft re-fell due to gravity; moving up in a
    narrow shaft now sets the clinging flag so it sticks (spec §4.6).
    Ported to both the Python sim and the Godot scene.
- **Godot greybox scene** (`game/main.gd`, `main.tscn`): Godot 4.7.2,
  GL Compatibility renderer. 60×40 grid, tap-to-dig / tap-to-move,
  gravity + cling, surge phases (calm → stirring → surge → fury),
  HUD. Verified headless + on-device render path (Apple M1, Metal via
  Compatibility/OpenGL).
- **Screenshots** (`docs/`): start state, mid-surge flood, dig→surge run,
  and a branching tunnel-network visualization (v17). Verified pixel-level.
- **Repo:** pushed to https://github.com/michaeldigiacomi/the-warren-below

### Next (expanded — no phone yet)
Per owner: build out more of everything before device packaging. Priority:
1. **Gameplay depth:** loot/scrap economy actually used (spend at a surface
   shop?), charms (§4.1), deployables (§4.4), repairability, the sniff
   comeback relic, carry-capacity felt cost.
2. **All four elemental surges** (water/ember/air/earth) with counterplay,
   not just the flood.
3. **Art pass:** real rabbit sprite, terrain tiles, lighting (PointLight2D),
   parallax, particles — so screenshots become meaningful.
4. **Feel:** digging juice, camera, audio hooks, forecast UI.
5. **Only then:** iOS export spike (the week-2 hard gate) and greybox
   playtest.

### Notes
- Screenshot harness (`game/render_shot.gd`) renders cells directly to an
  Image for headless verification; not part of the game.
- Godot binary: `/Users/sprite/ci/tools/godot-4.7.2-standard/Godot.app`.
- Image generation is currently rate-limited (usage limit reached); retry
  concept art later.
