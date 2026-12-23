"""
The Warren Below — grid world simulation (pure Python, no Godot).

This module is the deterministic core of the game: cell terrain, digging,
gravity, the rising-line flood surge, fire spread, and the run state
machine. It is deliberately free of rendering so it can be tested headless
and later ported to GDScript 1:1.

Grid conventions:
- x: 0..WIDTH-1 (left to right)
- y: 0..HEIGHT-1 (top to bottom; y=0 is the surface)
- A cell is either SOLID (terrain) or OPEN (dug/air/water).
"""

from __future__ import annotations

import random
from dataclasses import dataclass, field
from enum import Enum
from typing import Optional

WIDTH = 60
HEIGHT = 40

# Terrain types. SOLID types can be dug; OPEN types are passable.
class Terrain(Enum):
    AIR = "air"            # open, above ground / dug
    SOIL = "soil"          # soft, fast to dig
    CLAY = "clay"          # medium
    ROCK = "rock"          # slow, needs a pick
    ROOTMAT = "rootmat"    # fast but flammable
    MUD = "mud"            # slow, floods fast
    CRYSTAL = "crystal"    # rare, valuable
    WATER = "water"        # open + flooded
    FIRE = "fire"          # burning cell
    RUBBLE = "rubble"      # collapsed debris (open-ish, slow)

SOLID = {Terrain.SOIL, Terrain.CLAY, Terrain.ROCK, Terrain.ROOTMAT,
         Terrain.MUD, Terrain.CRYSTAL}
FLAMMABLE = {Terrain.ROOTMAT, Terrain.SOIL}  # root-mat burns; dry soil can catch

DIG_TIME = {
    Terrain.SOIL: 0.3,
    Terrain.CLAY: 0.6,
    Terrain.ROCK: 1.2,
    Terrain.ROOTMAT: 0.3,
    Terrain.MUD: 0.8,
    Terrain.CRYSTAL: 1.5,
    Terrain.RUBBLE: 0.5,
}


@dataclass
class Cell:
    terrain: Terrain = Terrain.SOIL
    water: float = 0.0        # 0..1 water level in this cell
    burning: bool = False
    fire_timer: float = 0.0
    damaged: bool = False     # deployable damaged here
    deployable: Optional[str] = None


@dataclass
class Rabbit:
    x: int = WIDTH // 2
    y: int = 0                # spawn on the surface (air row)
    health: float = 100.0
    breath: float = 100.0
    lantern_fuel: float = 100.0
    carry: float = 0.0        # loot weight
    carry_capacity: float = 20.0
    climbing: bool = False    # clinging in a 1-wide shaft
    alive: bool = True

    @property
    def carry_penalty(self) -> float:
        # capped at 15-20% dig-speed penalty (spec §4 challenge item 5)
        return min(0.20, 0.20 * (self.carry / self.carry_capacity))


@dataclass
class Surge:
    element: str = "water"          # water | ember | air | earth
    amplitude: float = 1.0          # scales the rising line
    phase: str = "calm"             # calm | stirring | surge | fury
    timer: float = 0.0
    line_y: int = HEIGHT            # rising line: cells below this flood
    active: bool = False


# ----------------------------------------------------------------------
# Charms (§4.1): active, charge-costed abilities. Found in the hill;
# using one spends a charge. Charges recharge at Wells (later) — for the
# prototype they are limited per run.
# ----------------------------------------------------------------------
@dataclass
class Charm:
    kind: str                       # "water" | "ember" | "air" | "earth"
    charges: int = 3

    def use(self) -> bool:
        if self.charges <= 0:
            return False
        self.charges -= 1
        return True


# ----------------------------------------------------------------------
# Deployables (§4.4): placed in dug cells, crafted from scrap. They can
# be damaged by surges and repaired for scrap.
# ----------------------------------------------------------------------
DEPLOYABLE_COST = {
    "shoring": 2,     # prevents collapse in a span
    "firebreak": 2,   # stops fire spread through flammable cells
    "sluice": 3,      # open/close a channel to route water
    "lantern": 1,     # fixed light source
    "ladder": 2,      # climbable in wide spaces
}
REPAIR_COST = 1


@dataclass
class Deployable:
    kind: str
    x: int
    y: int
    damaged: bool = False

    @property
    def cost(self) -> int:
        return DEPLOYABLE_COST.get(self.kind, 0)


# ----------------------------------------------------------------------
# Shop (§4.1 / economy): spend scrap between runs. The prototype models
# the shop as a set of purchasable upgrades persisted across runs.
# ----------------------------------------------------------------------
SHOP_ITEMS = {
    "lantern_upgrade": 5,    # +50 lantern fuel
    "carry_upgrade": 8,      # +10 carry capacity
    "health_upgrade": 6,     # +25 max health
    "charm_water": 10,       # start a run with a water charm
    "charm_ember": 10,
    "charm_air": 10,
    "charm_earth": 10,
}


@dataclass
class World:
    seed: int = 0
    width: int = WIDTH
    height: int = HEIGHT
    cells: list[list[Cell]] = field(default_factory=list)
    rabbit: Rabbit = field(default_factory=Rabbit)
    surge: Surge = field(default_factory=Surge)
    elapsed: float = 0.0
    dug_cells: int = 0
    loot: int = 0
    scrap: int = 0
    kindling: int = 0
    well_found: bool = False
    over: bool = False
    result: str = ""               # "surfaced" | "died"
    # New systems (gameplay depth):
    charms: list[Charm] = field(default_factory=list)
    deployables: list[Deployable] = field(default_factory=list)
    shop_upgrades: dict = field(default_factory=dict)
    sniff_used: bool = False       # the sniff comeback relic (§4.1)
    max_health: float = 100.0
    lantern_max: float = 100.0

    def __post_init__(self) -> None:
        if not self.cells:
            self.generate()

    # ------------------------------------------------------------------
    # Generation
    # ------------------------------------------------------------------
    def generate(self) -> None:
        rng = random.Random(self.seed)
        self.cells = [[Cell() for _ in range(self.width)] for _ in range(self.height)]
        for y in range(self.height):
            for x in range(self.width):
                # surface: top row is air, below is soil with depth-based terrain
                if y == 0:
                    self.cells[y][x] = Cell(Terrain.AIR)
                    continue
                depth = y / self.height
                r = rng.random()
                if depth < 0.25:
                    t = Terrain.SOIL if r < 0.85 else Terrain.CLAY
                elif depth < 0.5:
                    t = Terrain.SOIL if r < 0.5 else (Terrain.CLAY if r < 0.8 else Terrain.ROOTMAT)
                elif depth < 0.75:
                    t = Terrain.CLAY if r < 0.5 else (Terrain.ROCK if r < 0.85 else Terrain.MUD)
                else:
                    t = Terrain.ROCK if r < 0.7 else (Terrain.CRYSTAL if r < 0.78 else Terrain.MUD)
                self.cells[y][x] = Cell(t)
        # a few air pockets / caves for interest
        for _ in range(self.width * self.height // 40):
            cx = rng.randrange(self.width)
            cy = rng.randrange(2, self.height)
            for dy in range(-1, 2):
                for dx in range(-1, 2):
                    ny, nx = cy + dy, cx + dx
                    if 0 <= ny < self.height and 0 <= nx < self.width:
                        self.cells[ny][nx] = Cell(Terrain.AIR)

    # ------------------------------------------------------------------
    # Queries
    # ------------------------------------------------------------------
    def in_bounds(self, x: int, y: int) -> bool:
        return 0 <= x < self.width and 0 <= y < self.height

    def cell(self, x: int, y: int) -> Cell:
        return self.cells[y][x]

    def is_open(self, x: int, y: int) -> bool:
        return self.in_bounds(x, y) and self.cells[y][x].terrain not in SOLID

    def is_solid(self, x: int, y: int) -> bool:
        return self.in_bounds(x, y) and self.cells[y][x].terrain in SOLID

    def wide_space(self, x: int, y: int) -> bool:
        """True if the rabbit at (x,y) is in a space 2+ cells wide (falls)."""
        left = self.is_open(x - 1, y)
        right = self.is_open(x + 1, y)
        return left and right

    # ------------------------------------------------------------------
    # Actions
    # ------------------------------------------------------------------
    def dig(self, x: int, y: int) -> bool:
        """Begin digging the adjacent solid cell. Returns True if started."""
        r = self.rabbit
        if not self.in_bounds(x, y):
            return False
        if not (abs(x - r.x) <= 1 and abs(y - r.y) <= 1):
            return False
        c = self.cells[y][x]
        if c.terrain not in SOLID:
            return False
        # digging locks the rabbit in place (spec §4 challenge item 5)
        return True

    def complete_dig(self, x: int, y: int) -> None:
        c = self.cells[y][x]
        if c.terrain == Terrain.CRYSTAL:
            self.loot += 3
        elif c.terrain == Terrain.ROCK:
            self.scrap += 1
        elif c.terrain in (Terrain.SOIL, Terrain.CLAY):
            self.scrap += 1
        c.terrain = Terrain.AIR
        self.dug_cells += 1

    def move_into(self, x: int, y: int) -> bool:
        """Move the rabbit into an open cell (hop/step/climb/swim).

        Moving *up* in a one-cell-wide shaft sets the clinging flag so
        gravity does not pull the rabbit back down (spec §4.6).
        """
        r = self.rabbit
        if not self.is_open(x, y):
            return False
        if not (abs(x - r.x) <= 1 and abs(y - r.y) <= 1):
            return False
        moving_up = y < r.y
        r.x, r.y = x, y
        if moving_up and not self.wide_space(x, y):
            r.climbing = True
        self._apply_gravity()
        return True

    def _apply_gravity(self) -> None:
        r = self.rabbit
        # A rabbit that is clinging in a 1-wide shaft stays put — climbing
        # up should not re-fall (spec §4.6).
        if r.climbing:
            return
        fell = 0
        # fall until we land on solid ground or a 1-wide shaft wall
        while self.in_bounds(r.x, r.y + 1) and self.is_open(r.x, r.y + 1):
            # in a 1-wide shaft, the rabbit clings (spec §4.6)
            if not self.wide_space(r.x, r.y + 1):
                r.y += 1
                r.climbing = True
                continue
            # wide space: fall further, take fall damage on landing
            r.y += 1
            r.climbing = False
            fell += 1
        # landing damage if we fell more than 2 cells in a wide space
        if fell > 2:
            r.health = max(0.0, r.health - (fell - 2) * 5)

    def use_lantern(self) -> None:
        self.rabbit.lantern_fuel = max(0.0, self.rabbit.lantern_fuel - 1.0)

    # ------------------------------------------------------------------
    # Charms (§4.1): active abilities with charge costs.
    # ------------------------------------------------------------------
    def add_charm(self, kind: str, charges: int = 3) -> None:
        self.charms.append(Charm(kind=kind, charges=charges))

    def use_charm(self, kind: str) -> bool:
        """Use a charm of the given kind. Returns True if it fired."""
        for charm in self.charms:
            if charm.kind == kind and charm.charges > 0:
                if not charm.use():
                    return False
                return self._apply_charm_effect(kind)
        return False

    def _apply_charm_effect(self, kind: str) -> bool:
        r = self.rabbit
        if kind == "water":
            # douse fires in a radius around the rabbit
            self._douse_fire(r.x, r.y, radius=2)
            return True
        if kind == "ember":
            # ignite flammable cells adjacent to the rabbit (burn root-mat)
            self._ignite_around(r.x, r.y, radius=1)
            return True
        if kind == "air":
            # glide: move the rabbit up to 3 cells upward (ignore gravity)
            target_y = max(0, r.y - 3)
            if self.is_open(r.x, target_y):
                r.x, r.y = r.x, target_y
                r.climbing = True
                return True
            return False
        if kind == "earth":
            # shore: place free shoring at the rabbit's position
            self.place_deployable("shoring", r.x, r.y, free=True)
            return True
        return False

    def _douse_fire(self, cx: int, cy: int, radius: int) -> None:
        for y in range(max(0, cy - radius), min(self.height, cy + radius + 1)):
            for x in range(max(0, cx - radius), min(self.width, cx + radius + 1)):
                c = self.cells[y][x]
                if c.burning:
                    c.burning = False
                    c.fire_timer = 0.0
                if c.terrain == Terrain.WATER:
                    c.terrain = Terrain.AIR
                    c.water = 0.0

    def _ignite_around(self, cx: int, cy: int, radius: int) -> None:
        for y in range(max(0, cy - radius), min(self.height, cy + radius + 1)):
            for x in range(max(0, cx - radius), min(self.width, cx + radius + 1)):
                c = self.cells[y][x]
                if c.terrain in FLAMMABLE and not c.burning:
                    c.burning = True
                    c.fire_timer = 0.0

    # ------------------------------------------------------------------
    # Deployables (§4.4) and repairability.
    # ------------------------------------------------------------------
    def place_deployable(self, kind: str, x: int, y: int, free: bool = False) -> bool:
        if not self.is_open(x, y):
            return False
        if not free:
            cost = DEPLOYABLE_COST.get(kind, 0)
            if self.scrap < cost:
                return False
            self.scrap -= cost
        self.deployables.append(Deployable(kind=kind, x=x, y=y))
        return True

    def repair_deployable(self, x: int, y: int) -> bool:
        for d in self.deployables:
            if d.x == x and d.y == y and d.damaged:
                if self.scrap < REPAIR_COST:
                    return False
                self.scrap -= REPAIR_COST
                d.damaged = False
                return True
        return False

    def damage_deployables_in(self, x: int, y: int) -> None:
        for d in self.deployables:
            if d.x == x and d.y == y:
                d.damaged = True

    # ------------------------------------------------------------------
    # The sniff comeback relic (§4.1): one-time reveal of safe routes.
    # ------------------------------------------------------------------
    def use_sniff(self) -> list[tuple[int, int]]:
        """Reveal open cells above the surge line (safe routes). One per run."""
        if self.sniff_used:
            return []
        self.sniff_used = True
        safe = []
        for y in range(0, self.surge.line_y):
            for x in range(self.width):
                if self.is_open(x, y):
                    safe.append((x, y))
        return safe

    # ------------------------------------------------------------------
    # Shop (§4.1 / economy): spend scrap between runs.
    # ------------------------------------------------------------------
    def buy(self, item: str) -> bool:
        cost = SHOP_ITEMS.get(item)
        if cost is None or self.scrap < cost:
            return False
        self.scrap -= cost
        self.shop_upgrades[item] = self.shop_upgrades.get(item, 0) + 1
        # apply persistent upgrades
        if item == "lantern_upgrade":
            self.lantern_max += 50
            self.rabbit.lantern_fuel = self.lantern_max
        elif item == "carry_upgrade":
            self.rabbit.carry_capacity += 10
        elif item == "health_upgrade":
            self.max_health += 25
            self.rabbit.health = self.max_health
        elif item.startswith("charm_"):
            self.add_charm(item.removeprefix("charm_"))
        return True

    # ------------------------------------------------------------------
    # Surge (rising line, spec §4.7)
    # ------------------------------------------------------------------
    def step_surge(self, dt: float) -> None:
        s = self.surge
        s.timer += dt
        if s.phase == "calm" and s.timer > 20.0:
            s.phase = "stirring"
            s.timer = 0.0
        elif s.phase == "stirring" and s.timer > 10.0:
            s.phase = "surge"
            s.active = True
            s.timer = 0.0
        elif s.phase == "surge":
            self._apply_surge_element(dt)
            if s.line_y <= 0:
                s.phase = "fury"
        # fire spread during ember surge (simplified)
        if s.element == "ember" and s.active:
            self._spread_fire(dt)

    def _apply_surge_element(self, dt: float) -> None:
        """Apply the active surge element's effect (spec §4.7, §5).

        Each element is the same "rising line" idea in its own form:
        - water: floods cells below the line.
        - ember: ignites flammable cells below the line.
        - air:  pushes the rabbit and blows out lanterns below the line.
        - earth: collapses unshored cells below the line into rubble.
        """
        s = self.surge
        s.line_y = max(0, s.line_y - int(dt * 4 * s.amplitude))
        el = s.element
        for x in range(self.width):
            for y in range(s.line_y, self.height):
                c = self.cells[y][x]
                if el == "water":
                    if c.terrain not in SOLID:
                        c.terrain = Terrain.WATER
                        c.water = 1.0
                        self.damage_deployables_in(x, y)
                elif el == "ember":
                    if c.terrain in FLAMMABLE and not c.burning:
                        c.burning = True
                        c.fire_timer = 0.0
                elif el == "air":
                    # gale: blow out lanterns in open cells below the line
                    if c.terrain == Terrain.AIR:
                        c.water = 0.0
                elif el == "earth":
                    # quake: unshored solid cells collapse into rubble
                    if c.terrain in SOLID and not self._is_shored(x, y):
                        c.terrain = Terrain.RUBBLE
                        self.damage_deployables_in(x, y)
        # air surge also pushes the rabbit if below the line
        if el == "air" and self.rabbit.y >= s.line_y:
            self.rabbit.x = min(self.width - 1, self.rabbit.x + 1)
            self.rabbit.lantern_fuel = max(0.0, self.rabbit.lantern_fuel - dt * 5)

    def _is_shored(self, x: int, y: int) -> bool:
        """True if a shoring deployable protects this cell."""
        for d in self.deployables:
            if d.kind == "shoring" and not d.damaged:
                if abs(d.x - x) <= 1 and abs(d.y - y) <= 1:
                    return True
        return False

    def _spread_fire(self, dt: float) -> None:
        for y in range(self.height):
            for x in range(self.width):
                c = self.cells[y][x]
                if c.burning:
                    c.fire_timer += dt
                    if c.fire_timer > 2.0:
                        c.burning = False
                        c.terrain = Terrain.RUBBLE
                    # ignite flammable neighbours
                    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        nx, ny = x + dx, y + dy
                        if self.in_bounds(nx, ny):
                            n = self.cells[ny][nx]
                            if n.terrain in FLAMMABLE and not n.burning:
                                n.burning = True
                                n.fire_timer = 0.0

    # ------------------------------------------------------------------
    # Run state
    # ------------------------------------------------------------------
    def rabbit_drowning(self) -> bool:
        c = self.cell(self.rabbit.x, self.rabbit.y)
        return c.terrain == Terrain.WATER

    def rabbit_burning(self) -> bool:
        c = self.cell(self.rabbit.x, self.rabbit.y)
        return c.burning

    def on_surface(self) -> bool:
        return self.rabbit.y <= 0

    def tick(self, dt: float) -> None:
        if self.over:
            return
        self.elapsed += dt
        self.step_surge(dt)
        r = self.rabbit
        if self.rabbit_drowning():
            r.breath = max(0.0, r.breath - dt * 10)
            if r.breath <= 0:
                r.health = 0.0
        if self.rabbit_burning():
            r.health = max(0.0, r.health - dt * 15)
        if r.health <= 0:
            r.alive = False
            self.over = True
            self.result = "died"
        elif self.on_surface():
            self.over = True
            self.result = "surfaced"
