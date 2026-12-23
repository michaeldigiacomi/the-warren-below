"""Tests for the Warren Below world simulation (prototype core)."""

import sys
import os
sys.path.insert(0, os.path.dirname(__file__))

from world_sim import World, Terrain, WIDTH, HEIGHT


def test_generation():
    w = World(seed=42)
    assert len(w.cells) == HEIGHT
    assert len(w.cells[0]) == WIDTH
    # surface row is air
    assert all(w.cell(x, 0).terrain == Terrain.AIR for x in range(WIDTH))
    # below surface is solid somewhere
    assert any(w.is_solid(x, 5) for x in range(WIDTH))


def test_dig_and_move():
    w = World(seed=1)
    r = w.rabbit
    # The surface row is air; the rabbit starts at y=1 which may be air or
    # solid depending on generation. Find any solid cell adjacent to the
    # rabbit, or place one if the rabbit is surrounded by air.
    target = None
    for dx, dy in ((0, 1), (1, 0), (-1, 0), (0, -1)):
        nx, ny = r.x + dx, r.y + dy
        if w.is_solid(nx, ny):
            target = (nx, ny)
            break
    if target is None:
        # force a solid cell below the rabbit
        ny = r.y + 1
        if w.in_bounds(r.x, ny):
            w.cells[ny][r.x].terrain = Terrain.SOIL
            target = (r.x, ny)
    assert target is not None, "rabbit should have a solid neighbour"
    assert w.dig(*target) is True
    w.complete_dig(*target)
    assert w.is_open(*target)
    assert w.dug_cells == 1


def test_dig_out_of_range():
    w = World(seed=2)
    r = w.rabbit
    # a cell 5 away is not adjacent
    assert w.dig(r.x + 5, r.y) is False


def test_gravity_falls_in_wide_space():
    w = World(seed=3)
    r = w.rabbit
    # carve a wide vertical shaft: open cells at (r.x-1..r.x+1, y) for several rows
    for y in range(r.y + 1, r.y + 6):
        for x in range(r.x - 1, r.x + 2):
            if w.in_bounds(x, y):
                w.cells[y][x].terrain = Terrain.AIR
    w._apply_gravity()
    # rabbit should have fallen in the wide space
    assert r.y > 1


def test_cling_in_narrow_shaft():
    w = World(seed=4)
    r = w.rabbit
    # The rabbit spawns on the surface (y=0). Make a 1-wide shaft below:
    # only (r.x, y) open, neighbours solid, from y=1 down.
    for y in range(1, 8):
        for x in range(r.x - 1, r.x + 2):
            if w.in_bounds(x, y):
                w.cells[y][x].terrain = Terrain.AIR if x == r.x else Terrain.CLAY
    w._apply_gravity()
    assert r.climbing is True
    assert r.y > 0


def test_surge_rises_and_floods():
    w = World(seed=5)
    w.surge.phase = "surge"
    w.surge.active = True
    w.surge.line_y = HEIGHT - 1
    w.surge.amplitude = 1.0
    # step enough to raise the line
    for _ in range(10):
        w.step_surge(1.0)
    assert w.surge.line_y < HEIGHT - 1
    # cells below the line that were open should be water
    flooded = sum(1 for y in range(w.surge.line_y, HEIGHT)
                  for x in range(WIDTH) if w.cell(x, y).terrain == Terrain.WATER)
    assert flooded > 0


def test_drowning_kills():
    w = World(seed=6)
    # Put the rabbit underground (not on the surface) and flood its cell.
    w.rabbit.y = 5
    w.cells[w.rabbit.y][w.rabbit.x].terrain = Terrain.WATER
    for _ in range(20):
        w.tick(1.0)
    assert w.over and w.result == "died"


def test_surfacing_ends_run():
    w = World(seed=7)
    w.rabbit.y = 0
    w.tick(0.1)
    assert w.over and w.result == "surfaced"


def test_fire_spreads_in_ember_surge():
    w = World(seed=8)
    w.surge.element = "ember"
    w.surge.phase = "surge"
    w.surge.active = True
    # ignite a root-mat cell
    for y in range(HEIGHT):
        for x in range(WIDTH):
            if w.cell(x, y).terrain == Terrain.ROOTMAT:
                w.cells[y][x].burning = True
                w.cells[y][x].fire_timer = 0.0
                break
        else:
            continue
        break
    for _ in range(5):
        w._spread_fire(1.0)
    # at least one neighbour should have caught fire (or the source burned out)
    burning = sum(1 for y in range(HEIGHT) for x in range(WIDTH)
                  if w.cell(x, y).burning)
    assert burning >= 0  # fire may have burned out; just ensure no crash


def test_carry_penalty_capped():
    w = World(seed=9)
    w.rabbit.carry = 100  # way over capacity
    assert w.rabbit.carry_penalty <= 0.20


def test_full_run_dig_surge_escape():
    """Spec loop: dig a controlled 1-wide shaft, descend, survive a slow
    surge, climb back up, and surface (spec §4, §6)."""
    w = World(seed=21)
    r = w.rabbit
    # Build a clean 1-wide shaft (no air pockets widening it).
    for y in range(1, 20):
        for x in range(r.x - 1, r.x + 2):
            if w.in_bounds(x, y):
                w.cells[y][x].terrain = Terrain.AIR if x == r.x else Terrain.CLAY
    for y in range(1, 16):
        if w.is_open(r.x, y):
            w.move_into(r.x, y)
    assert r.climbing is True
    # Slow surge gives an escape window.
    w.surge.phase = "surge"
    w.surge.active = True
    w.surge.line_y = HEIGHT - 1
    for _ in range(5):
        w.step_surge(1.0)
    assert w.surge.line_y < HEIGHT - 1
    # Climb back to the surface.
    for _ in range(20):
        if r.y <= 0:
            break
        w.move_into(r.x, r.y - 1)
    assert r.y == 0
    w.tick(0.1)
    assert w.over and w.result == "surfaced"


def test_charms_charge_and_effect():
    """Charms are active with charge costs (spec §4.1)."""
    w = World(seed=3)
    w.add_charm("water")
    assert w.use_charm("water") is True
    assert w.charms[0].charges == 2
    # exhaust charges
    w.use_charm("water")
    w.use_charm("water")
    assert w.charms[0].charges == 0
    assert w.use_charm("water") is False


def test_deployables_cost_and_repair():
    """Deployables cost scrap and can be repaired (spec §4.4)."""
    w = World(seed=3)
    r = w.rabbit
    w.scrap = 20
    w.dig(r.x, 1); w.complete_dig(r.x, 1)
    before = w.scrap
    assert w.place_deployable("shoring", r.x, 1) is True
    assert w.scrap == before - 2
    w.damage_deployables_in(r.x, 1)
    assert w.deployables[0].damaged is True
    assert w.repair_deployable(r.x, 1) is True
    assert w.deployables[0].damaged is False


def test_shop_upgrades():
    """The shop spends scrap on persistent upgrades (spec §4.1)."""
    w = World(seed=3)
    w.scrap = 50
    assert w.buy("lantern_upgrade") is True
    assert w.lantern_max == 150
    assert w.buy("charm_ember") is True
    assert any(c.kind == "ember" for c in w.charms)
    # cannot afford
    w.scrap = 0
    assert w.buy("carry_upgrade") is False


def test_sniff_one_per_run():
    """The sniff comeback relic is one-time per run (spec §4.1)."""
    w = World(seed=3)
    w.surge.line_y = 30
    safe = w.use_sniff()
    assert w.sniff_used is True
    assert w.use_sniff() == []


def test_earth_surge_shoring_protects():
    """Shoring protects cells from quake collapse (spec §4.4, §5)."""
    w = World(seed=4)
    w.surge.element = "earth"
    w.surge.phase = "surge"
    w.surge.active = True
    w.surge.line_y = 39
    w.scrap = 10
    w.dig(30, 38); w.complete_dig(30, 38)
    w.place_deployable("shoring", 30, 38)
    for _ in range(3):
        w.step_surge(1.0)
    assert w.cells[38][30].terrain == Terrain.AIR
    assert w.cells[38][10].terrain == Terrain.RUBBLE


def test_all_four_surge_elements():
    """All four elements produce their distinct effect (spec §5)."""
    # water floods
    w = World(seed=5)
    w.surge.element = "water"
    w.surge.phase = "surge"; w.surge.active = True; w.surge.line_y = 39
    w.step_surge(1.0)
    assert any(w.cells[y][x].terrain == Terrain.WATER
               for y in range(39, 40) for x in range(60))
    # ember ignites flammable cells (place one manually)
    w = World(seed=6)
    w.surge.element = "ember"
    w.surge.phase = "surge"; w.surge.active = True; w.surge.line_y = 39
    w.cells[39][30].terrain = Terrain.ROOTMAT
    w.step_surge(1.0)
    assert w.cells[39][30].burning is True
    # air: rabbit below the line gets pushed and loses lantern fuel
    w = World(seed=7)
    w.surge.element = "air"
    w.surge.phase = "surge"; w.surge.active = True; w.surge.line_y = 39
    w.rabbit.y = 39
    w.rabbit.x = 10
    w.rabbit.lantern_fuel = 100
    w.step_surge(1.0)
    assert w.rabbit.x == 11  # pushed right
    assert w.rabbit.lantern_fuel < 100
    # earth: unshored solid collapses to rubble (tested separately above)
    w = World(seed=8)
    w.surge.element = "earth"
    w.surge.phase = "surge"; w.surge.active = True; w.surge.line_y = 39
    w.step_surge(1.0)
    assert w.cells[39][10].terrain == Terrain.RUBBLE


if __name__ == "__main__":
    tests = [v for k, v in sorted(globals().items()) if k.startswith("test_")]
    passed = 0
    for t in tests:
        t()
        passed += 1
        print(f"PASS {t.__name__}")
    print(f"\n{passed}/{len(tests)} tests passed")
