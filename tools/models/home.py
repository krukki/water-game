"""Things for the ocean house, and what swims and lies around it."""
import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model

TAU = math.tau
r = random.Random(5)


def one(name):
    m = Model(name)
    return m, m.part("body", (0, 0, 0))


def whale():
    """Twenty metres of old whale, with barnacles and a town's worth of scars. The nose points to -z."""
    m, p = one("whale")
    for z, wide, high, y in ((-8.2, 1.3, 1.0, 0.1), (-6.8, 2.1, 1.7, 0.1), (-4.6, 2.6, 2.3, 0.1), (-2.0, 2.7, 2.5, 0.1), (0.8, 2.3, 2.1, 0.2), (3.4, 1.6, 1.5, 0.35), (5.4, 0.95, 0.95, 0.5)):
        p.ball(1, (0, y, z), "3a5a78", "rubber", size=(wide, high, 2.6), detail=3)
        p.ball(1, (0, y - high * 0.30, z), "c8d4cc", "rubber", size=(wide * 0.90, high * 0.78, 2.4), detail=3)
    for i in range(9):
        x = (i - 4) * 0.42
        p.tube([(x * 0.7, -1.1, -8.4), (x, -1.9 + abs(x) * 0.25, -6.0), (x, -2.2 + abs(x) * 0.3, -3.0), (x * 0.8, -1.8 + abs(x) * 0.3, 0)], 0.06, "7a8c96", "rubber", end=0.02)
    p.tube([(1.0, 0.25, -9.4), (2.2, -0.1, -7.6), (2.6, 0.2, -5.6)], 0.10, "22384c", "rubber", mirror=True)
    p.ball(0.24, (2.45, 0.65, -5.6), "f6f2d8", "plain", detail=2, mirror=True)
    p.ball(0.14, (2.62, 0.66, -5.68), "15171b", "plain", detail=2, mirror=True)
    for _ in range(40):
        a, z = r.uniform(0.1, math.pi - 0.1), r.uniform(-8.5, 3)
        size = 2.65 * math.sqrt(max(0.05, 1 - ((z + 2.4) / 8.6) ** 2))
        p.cyl(r.uniform(0.10, 0.24), 0.2, (math.cos(a) * size, 0.1 + math.sin(a) * size * 0.93, z), r.choice(["e8dcb8", "f2ead0", "c9b48a"]), "plate", turn=(0, 0, math.degrees(a) - 90), sides=7, top=0.07)
    for _ in range(9):
        a, z = r.uniform(0.5, 2.6), r.uniform(-7, 2)
        p.ball(1, (math.cos(a) * 2.3, 0.1 + math.sin(a) * 2.15, z), "5a8a4a", "cloth", size=(r.uniform(0.4, 0.9), 0.22, r.uniform(0.5, 1.3)), turn=(0, 0, math.degrees(a) - 90), detail=2)
    p.box((0.16, 0.9, 1.5), (0, 1.9, 2.8), "2c465e", "rubber", bevel=0.06, top=(0.5, 0.4))
    for side, name in ((1, "finR"), (-1, "finL")):
        f = m.part(name, (2.3 * side, -0.9, -4.2), p)
        f.box((3.6, 0.22, 1.3), (1.7 * side, -0.35, 0.5), "31506c", "rubber", turn=(0, -24 * side, -14 * side), bevel=0.09)
    tail = m.part("tail", (0, 0.5, 6.2), p)
    tail.ball(1, (0, 0, 0.6), "3a5a78", "rubber", size=(0.6, 0.62, 1.9), detail=2)
    tail.box((3.0, 0.2, 1.5), (1.4, 0.1, 2.9), "31506c", "rubber", turn=(0, -28, 0), bevel=0.08, mirror=True)
    m.save()


def wreck():
    """A cargo boat that did not make it, broken in two."""
    m, p = one("wreck")
    hull = ["6a3a2a", "7a4a30", "5a3a34"]
    for i in range(9):
        z = -7 + i * 1.7 + (1.6 if i > 4 else 0)
        wide = 3.0 * math.sqrt(max(0.1, 1 - (abs(i - 4) / 5.2) ** 2))
        tip = -10 if i > 4 else 7
        for side in (-1, 1):
            p.box((0.22, 3.0 - (i % 3) * 0.5, 1.64), (wide * side, 1.1 - (i % 3) * 0.2, z), hull[i % 3], "metal", turn=(0, 0, tip - 14 * side), bevel=0.02)
        p.tube([(-wide, 2.4, z), (-wide * 0.8, 0.1, z), (0, -0.4, z), (wide * 0.8, 0.1, z), (wide, 2.7, z)], 0.13, "4a2a24", "metal")
        if i % 4 != 2:
            p.box((wide * 1.9, 0.16, 1.5), (0, 1.5, z), "7a5a3a", "wood", turn=(0, 0, tip), bevel=0.02)
    p.box((2.6, 2.4, 2.4), (0.3, 3.0, -4.6), "8a9aa0", "plate", turn=(0, 8, 9), bevel=0.05)
    for x in (-0.6, 0.6):
        p.cyl(0.32, 0.08, (x + 0.1, 3.4, -3.36), "ffd98a", "lit", turn=(90, 0, 9), sides=12)
    p.cyl(0.5, 2.4, (1.0, 4.9, -5.0), "c8503a", "metal", turn=(0, 0, -16), sides=12)
    p.tube([(-0.6, 1.5, 4.0), (-1.4, 5.0, 4.6), (-1.8, 7.4, 4.8)], 0.13, "5b6672", "metal")
    for i in range(6):
        p.box((0.9, 0.8, 0.9), (r.uniform(-5, 5), 0.2, r.uniform(-6, 6)), r.choice(["c8823a", "3a7a8a", "8a3a5a"]), "wood", turn=(r.uniform(-20, 20), r.uniform(0, 90), r.uniform(-20, 20)), bevel=0.03)
    for i in range(16):
        p.ball(1, (r.uniform(-1.9, 1.9), r.choice([0.1, 1.6]), r.uniform(-5, 6)), r.choice(["5a8a4a", "4a7a5a", "ff7a6a"]), "cloth", size=(r.uniform(0.3, 0.9), r.uniform(0.15, 0.4), r.uniform(0.3, 0.9)), detail=2)
    m.save()


def sea_lamp():
    m, p = one("sea_lamp")
    p.cyl(0.45, 0.3, (0, 0.15, 0), "5b6672", "metal", sides=10, bevel=0.03, top=0.3)
    p.tube([(0, 0.2, 0), (0, 2.6, 0), (0.15, 3.3, 0), (0.7, 3.55, 0)], 0.08, "c9a24a", "metal")
    p.cyl(0.34, 0.26, (0.8, 3.40, 0), "c9a24a", "metal", sides=12, top=0.12)
    p.ball(0.22, (0.8, 3.24, 0), "fff2c0", "lit", detail=2)
    p.ball(0.2, (0.05, 0.6, 0.05), "5a8a4a", "cloth", size=(1, 1.4, 1), detail=2)
    m.save()


def sofa():
    m, p = one("sofa")
    for x in (-0.72, 0.72):
        p.box((1.36, 0.28, 0.92), (x, 0.29, 0.08), "e0407a", "cloth", bevel=0.09)
        p.box((1.36, 0.62, 0.30), (x, 0.66, -0.36), "c83068", "cloth", turn=(-10, 0, 0), bevel=0.10)
    p.box((2.95, 0.16, 1.05), (0, 0.14, 0), "7a2048", "cloth", bevel=0.05)
    p.box((0.30, 0.56, 1.05), (1.52, 0.35, 0), "c83068", "cloth", bevel=0.10, mirror=True)
    p.box((0.42, 0.42, 0.16), (-1.05, 0.65, -0.10), "ffd23a", "cloth", turn=(-18, 0, 14), bevel=0.06)
    p.box((0.42, 0.42, 0.16), (0.9, 0.65, -0.10), "2f8f9c", "cloth", turn=(-18, 0, -10), bevel=0.06)
    for x in (-1.4, 1.4):
        for z in (-0.4, 0.42):
            p.cyl(0.05, 0.10, (x, 0.05, z), "c9a24a", "metal", sides=8)
    m.save()


def porthole():
    """A window two metres wide. The glass is see-through in the game."""
    m, p = one("porthole")
    p.ring(1.0, 0.15, (0, 0, 0), "c9a24a", "metal", turn=(90, 0, 0), sides=28)
    p.ring(1.15, 0.07, (0, 0, 0.03), "7a5218", "metal", turn=(90, 0, 0), sides=28)
    for i in range(12):
        a = i * TAU / 12
        p.cyl(0.06, 0.1, (math.cos(a) * 1.08, math.sin(a) * 1.08, 0.12), "e8d08a", "metal", turn=(90, 0, 0), sides=6)
    p.box((0.22, 0.5, 0.2), (1.12, 0, 0.1), "7a5218", "metal", bevel=0.04)
    m.save()


def jukebox():
    m, p = one("jukebox")
    p.box((1.05, 1.05, 0.62), (0, 0.55, 0), "5a2a7a", "plate", bevel=0.06)
    p.cyl(0.525, 0.6, (0, 1.10, 0), "5a2a7a", "plate", turn=(90, 0, 0), sides=26)
    for size, colour in ((0.52, "ffb03a"), (0.44, "ff3a8a"), (0.36, "3af0ff")):
        p.ring(size, 0.032, (0, 1.10, 0.31), colour, "lit", turn=(90, 0, 0), sides=26)
        p.box((0.06, 0.95, 0.06), (size, 0.60, 0.31), colour, "lit", bevel=0.01, mirror=True)
    p.box((0.62, 0.34, 0.04), (0, 0.98, 0.31), "ffffff", "glow", bevel=0.01)
    for i in range(6):
        p.box((0.60, 0.035, 0.04), (0, 0.22 + i * 0.09, 0.32), "e8c23a", "metal", bevel=0)
    m.save()


def lava_lamp():
    m, p = one("lava_lamp")
    p.cyl(0.12, 0.16, (0, 0.08, 0), "c9a24a", "metal", sides=12, top=0.07)
    p.cyl(0.10, 0.34, (0, 0.33, 0), "ffffff", "glow", sides=12, top=0.055)
    p.cyl(0.055, 0.08, (0, 0.54, 0), "c9a24a", "metal", sides=12, top=0.03)
    for y, s in ((0.24, 0.06), (0.34, 0.045), (0.43, 0.03)):
        p.ball(s, (r.uniform(-0.02, 0.02), y, 0.05), "ff3a5a", "lit", detail=2)
    m.save()


words = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for make in (whale, wreck, sea_lamp, sofa, porthole, jukebox, lava_lamp):
    if not words or make.__name__ in words:
        make()
