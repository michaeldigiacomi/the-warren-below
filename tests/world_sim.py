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
            # rising line: flood cells below line_y
            s.line_y = max(0, s.line_y - int(dt * 4 * s.amplitude))
            for x in range(self.width):
                for y in range(s.line_y, self.height):
                    c = self.cells[y][x]
                    if c.terrain not in SOLID:
                        c.terrain = Terrain.WATER
                        c.water = 1.0
            if s.line_y <= 0:
                s.phase = "fury"
        # fire spread during ember surge (simplified)
        if s.element == "ember" and s.active:
            self._spread_fire(dt)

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
