# The Warren Below — Build Progress

Canonical spec: `game-proposal/the-warren-below-design-spec.md` (v1.6)

## Status: Prototype phase, week 1 (greybox)

### Done
- **World simulation** (`tests/world_sim.py`): deterministic Python core —
  cell terrain, digging, gravity/clinging (§4.6), rising-line flood surge
  (§4.7), fire spread, drowning/burning, run state machine.
- **Tests** (`tests/test_world_sim.py`): 10/10 passing — generation,
  dig/move, gravity fall, narrow-shaft cling, surge rise + flooding,
  drowning, surfacing, fire spread, carry-penalty cap.
- **Godot greybox scene** (`game/main.gd`, `main.tscn`): Godot 4.7.2,
  GL Compatibility renderer. 60×40 grid, tap-to-dig / tap-to-move,
  gravity + cling, surge phases (calm → stirring → surge → fury),
  HUD. Verified headless + on-device render path (Apple M1, Metal via
  Compatibility/OpenGL).
- **Screenshots** (`docs/`): start state (calm, rabbit on surface) and
  mid-surge (flood line risen to y=4, hill mostly flooded). Verified
  pixel-level: start = 850 water / 45925 soil; mid-surge = 42710 water.
- **Bug fixed:** surge rise rate was 4× too slow (reached fury in ~400s);
  corrected to ~40s.

### Next (prototype week 2)
- iOS export spike — **hard gate**: TestFlight build on a real iPhone.
- Renderer decision: Compatibility (OpenGL) vs Mobile (Metal), with
  lighting on (§2, §8, §17).
- Greybox playtest: does the escape race feel tense? (§9)

### Notes
- Screenshot harness (`game/render_shot.gd`) renders cells directly to an
  Image for headless verification; not part of the game.
- Godot binary: `/Users/sprite/ci/tools/godot-4.7.2-standard/Godot.app`.
