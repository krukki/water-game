"""Furniture for the market and the house, things to use in a mission, and the submarines."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model
from mathutils import Vector

TAU = math.tau


def one(name):
    m = Model(name)
    return m, m.part("body", (0, 0, 0))


# --- The market.
def stall():
    m, p = one("stall")
    p.box((3.9, 1.0, 0.9), (0, 0.52, 0), "7a3b1f", "wood", bevel=0.03)
    p.box((4.0, 0.08, 1.0), (0, 1.06, 0), "d9b36c", "wood", bevel=0.02)
    for i in range(5):
        p.box((0.66, 0.6, 0.05), (-1.55 + i * 0.78, 0.52, -0.46), ["c8b13a", "2f8f9c"][i % 2], "wood", bevel=0.01)
        p.box((0.66, 0.6, 0.05), (-1.55 + i * 0.78, 0.52, 0.46), ["2f8f9c", "c8b13a"][i % 2], "wood", bevel=0.01)
    for x in (-1.9, 1.9):
        for z in (-1.35, 1.35):
            p.cyl(0.05, 2.66, (x, 1.33, z), "4a5058", "metal", sides=6)
    for x in (-1.2, 0, 1.2):
        p.cyl(0.012, 0.35, (x, 2.5, 0), "15171b", "rubber", sides=4)
        p.ball(0.15, (x, 2.24, 0), "ffffff", "glow", size=(1, 1.2, 1), detail=1)
    # Boxes of odd fish and fruit.
    for i, colour in enumerate(["ff6a3a", "8fe04a", "e04a9c", "f2d13a"]):
        x = -1.45 + i * 0.95
        p.box((0.8, 0.12, 0.62), (x, 1.14, 0), "5a3a22", "wood", bevel=0.01)
        for k in range(9):
            p.ball(0.095, (x - 0.26 + (k % 3) * 0.26, 1.24, -0.2 + (k // 3) * 0.2), colour, "plain", detail=1)
    m.save()


def vending():
    m, p = one("vending")
    p.box((0.96, 2.05, 0.86), (0, 1.04, 0), "c8203a", "plate", bevel=0.05)
    p.box((0.62, 1.25, 0.04), (-0.10, 1.25, 0.43), "0b1a28", "glass", bevel=0.01)
    for row in range(4):
        for k in range(4):
            p.cyl(0.055, 0.17, (-0.33 + k * 0.155, 0.82 + row * 0.30, 0.46), ["ffd23a", "3af0ff", "ff4ad0", "8fff4a"][(row + k) % 4], "lit", sides=6)
    p.box((0.16, 0.5, 0.04), (0.35, 1.3, 0.44), "e8e2d0", "plate", bevel=0.01)
    p.box((0.10, 0.10, 0.03), (0.35, 1.45, 0.47), "ffffff", "glow", bevel=0)
    p.box((0.8, 0.22, 0.05), (0, 2.0, 0.43), "ffffff", "glow", bevel=0)
    p.box((0.5, 0.2, 0.05), (-0.1, 0.32, 0.43), "15171b", "rubber", bevel=0.01)
    m.save()


def crate():
    m, p = one("crate")
    p.box((0.9, 0.98, 0.9), (0, 0.52, 0), "9a6a34", "wood", bevel=0.01)
    for x in (-0.44, 0.44):
        for z in (-0.44, 0.44):
            p.box((0.1, 1.08, 0.1), (x, 0.54, z), "5b6672", "metal", bevel=0.01)
    for y in (0.08, 1.02):
        p.box((0.97, 0.1, 0.97), (0, y, 0), "5b6672", "metal", bevel=0.01)
    p.box((0.4, 0.3, 0.02), (0, 0.55, 0.46), "ffffff", "tint", bevel=0)
    p.box((0.4, 0.3, 0.02), (0, 0.55, -0.46), "ffffff", "tint", bevel=0)
    m.save()


def planter():
    """Stiff leaves that keep inside their pot, so that they reach through nothing."""
    m, p = one("planter")
    p.cyl(0.36, 0.7, (0, 0.38, 0), "5a5470", "plate", sides=8, top=0.45, bevel=0.03)
    p.cyl(0.47, 0.1, (0, 0.76, 0), "8a84a4", "metal", sides=8, bevel=0.02)
    p.cyl(0.41, 0.03, (0, 0.8, 0), "2a1c12", "wood", sides=8)
    p.cyl(0.40, 0.035, (0, 0.2, 0), "ffffff", "glow", sides=8)
    for i in range(13):
        ring = i % 3
        a = TAU * (i // 3) / (5, 4, 4)[ring] + ring * 0.7
        r = (0.06, 0.18, 0.28)[ring]
        high = (1.25, 0.98, 0.66)[ring] + 0.09 * (i % 4)
        lean = (2, 8, 15)[ring]
        at = (math.cos(a) * r, 0.78 + high / 2, math.sin(a) * r)
        turn = (lean, 90 - math.degrees(a), 0)
        p.box((0.17, high, 0.022), at, ["2f8f4a", "3fae5a", "277a4e"][i % 3], "plain", turn=turn, bevel=0.004, top=(0.12, 1))
        p.box((0.07, high * 0.9, 0.028), at, ["a6e04a", "c8f07a"][i % 2], "plain", turn=turn, bevel=0, top=(0.1, 1))
    m.save()


def fish_tank():
    m, p = one("fish_tank")
    p.box((2.96, 0.55, 0.96), (0, 0.28, 0), "3b2f5c", "plate", bevel=0.04)
    p.box((2.96, 0.12, 0.96), (0, 1.94, 0), "3b2f5c", "plate", bevel=0.03)
    for x in (-1.42, 1.42):
        for z in (-0.42, 0.42):
            p.box((0.1, 1.4, 0.1), (x, 1.2, z), "c9a24a", "metal", bevel=0.01)
    p.box((2.7, 0.12, 0.8), (0, 0.62, 0), "e8c98a", "plain", bevel=0.01)
    for i in range(6):
        p.tube([(-1.2 + i * 0.48, 0.66, 0.1), (-1.15 + i * 0.48, 0.95, 0.15), (-1.25 + i * 0.48, 1.2 + 0.1 * (i % 3), 0.05)], 0.035, ["ff4a7a", "3fd0a0"][i % 2], "plain", end=0.008)
    p.box((2.6, 0.03, 0.5), (0, 1.86, 0), "ffffff", "glow", bevel=0)
    m.save()


def noodle_bar():
    # Four metres long, facing +z after the game turns it.
    m, p = one("noodle_bar")
    p.box((3.9, 1.02, 1.5), (0, 0.52, -0.1), "a3172f", "wood", bevel=0.03)
    p.box((4.0, 0.1, 1.95), (0, 1.1, 0), "f0d9a8", "wood", bevel=0.03)
    p.box((3.9, 0.1, 0.05), (0, 0.8, 0.68), "ffffff", "glow", bevel=0)
    for i in range(3):
        p.cyl(0.22, 0.32, (-1.3 + i * 0.8, 1.3, -0.45), "8a93a3", "metal", sides=10, bevel=0.02)
        p.ball(0.2, (-1.3 + i * 0.8, 1.46, -0.45), "f2e2b0", "plain", size=(1, 0.3, 1), detail=1)
    for i in range(4):
        p.cyl(0.16, 0.12, (-1.4 + i * 0.95, 1.21, 0.5), "f4f0e4", "plate", sides=8, top=0.2)
        p.ball(0.15, (-1.4 + i * 0.95, 1.27, 0.5), "e07a2a", "plain", size=(1, 0.25, 1), detail=1)
        p.cyl(0.19, 0.08, (-1.4 + i * 0.95, 0.62, 1.35), "2f8f9c", "rubber", sides=10)
        p.cyl(0.04, 0.6, (-1.4 + i * 0.95, 0.3, 1.35), "8a93a3", "metal", sides=6)
    for x in (-1.85, 1.85):
        p.cyl(0.06, 1.9, (x, 2.05, -0.8), "8a93a3", "metal", sides=6)
    p.box((4.2, 0.6, 0.18), (0, 3.0, -0.8), "a3172f", "wood", bevel=0.03)
    m.save()


def statue():
    """A drowned saint of the market, holding up the light."""
    m, p = one("statue")
    p.cyl(0.98, 1.0, (0, 0.5, 0), "4f8d80", "plate", sides=8, bevel=0.05)
    p.cyl(0.8, 0.9, (0, 1.4, 0), "3b6e66", "plate", sides=8, bevel=0.05)
    p.cyl(0.62, 2.2, (0, 2.9, 0), "5fa394", "plate", sides=10, top=0.34, bevel=0.03)
    p.ball(0.42, (0, 4.05, 0), "5fa394", "plate", size=(1.2, 0.9, 0.9))
    p.ball(0.27, (0, 4.62, 0), "7fc0ae", "plate", size=(0.9, 1.15, 1))
    p.ring(0.42, 0.04, (0, 4.75, 0.1), "ffffff", "glow", turn=(80, 0, 0), sides=20)
    for side in (1, -1):
        p.tube([(0.4 * side, 4.1, 0), (0.75 * side, 4.4, -0.15), (0.45 * side, 5.2, -0.25), (0.12 * side, 5.7, -0.2)], 0.13, "5fa394", "plate", end=0.08)
    p.ball(0.36, (0, 6.05, -0.2), "ffffff", "glow", detail=2)
    for i in range(6):
        a = TAU * i / 6
        p.tube([(math.cos(a) * 0.6, 1.8, math.sin(a) * 0.6), (math.cos(a) * 0.95, 1.2, math.sin(a) * 0.95), (math.cos(a + 0.5) * 1.05, 0.5, math.sin(a + 0.5) * 1.05), (math.cos(a + 0.9) * 1.2, 0.05, math.sin(a + 0.9) * 1.2)], 0.12, "c24c6a", "plain", end=0.03)
    m.save()


def reactor_core():
    m, p = one("reactor_core")
    p.cyl(1.0, 0.4, (0, 0.2, 0), "3b4452", "metal", sides=12, bevel=0.05)
    p.cyl(0.55, 2.5, (0, 1.65, 0), "ffffff", "glow", sides=12)
    p.cyl(0.95, 0.4, (0, 3.1, 0), "3b4452", "metal", sides=12, bevel=0.05)
    for i in range(6):
        a = TAU * i / 6
        p.box((0.16, 2.6, 0.16), (math.cos(a) * 0.82, 1.65, math.sin(a) * 0.82), "e8c23a", "metal", turn=(0, -math.degrees(a), 0), bevel=0.02)
    for y in (0.9, 1.65, 2.4):
        p.ring(0.78, 0.05, (0, y, 0), "8a93a3", "metal", sides=18)
    m.save()


def arcade():
    m, p = one("arcade")
    p.box((0.9, 1.85, 0.7), (0, 0.93, -0.1), "4a1f6b", "plate", bevel=0.03)
    p.box((0.9, 0.12, 0.45), (0, 0.95, 0.3), "2a1240", "plate", turn=(15, 0, 0), bevel=0.02)
    p.box((0.7, 0.55, 0.03), (0, 1.33, 0.26), "ffffff", "glow", turn=(-12, 0, 0), bevel=0)
    p.box((0.86, 0.24, 0.08), (0, 1.75, 0.26), "ffffff", "tint", bevel=0.01)
    p.cyl(0.02, 0.12, (-0.2, 1.05, 0.33), "c8203a", "metal", sides=6)
    p.ball(0.04, (-0.2, 1.12, 0.33), "ff3a4a", "plain", detail=1)
    for i in range(3):
        p.cyl(0.03, 0.03, (0.08 + i * 0.1, 1.03, 0.34), ["ffd23a", "3af0ff", "8fff4a"][i], "lit", sides=8)
    m.save()


def shelf():
    m, p = one("shelf")
    for x in (-0.93, 0.93):
        p.box((0.08, 2.15, 0.7), (x, 1.08, 0), "5b4632", "wood", bevel=0.01)
    colours = ["c8203a", "2f8f9c", "e8c23a", "8a5ac0", "8fd62c", "e07a2a"]
    for y in (0.1, 0.75, 1.4, 2.1):
        p.box((1.86, 0.06, 0.7), (0, y, 0), "8a6a42", "wood", bevel=0.01)
    for row, y in enumerate((0.13, 0.78, 1.43)):
        x = -0.8
        for k in range(6):
            w = 0.18 + 0.07 * ((k * 3 + row) % 3)
            h = 0.25 + 0.09 * ((k + row * 2) % 3)
            if (k + row) % 3 == 0:
                p.cyl(w / 2, h, (x + w / 2, y + h / 2, 0.1), colours[(k + row) % 6], "metal", sides=8)
            else:
                p.box((w, h, 0.35), (x + w / 2, y + h / 2, 0.08), colours[(k * 2 + row) % 6], "plain", bevel=0.01)
            x += w + 0.05
    m.save()


def fridge():
    m, p = one("fridge")
    p.box((0.92, 1.95, 0.8), (0, 0.99, 0), "bfe0d8", "plate", bevel=0.07)
    p.box((0.94, 0.03, 0.82), (0, 1.35, 0), "3b4452", "metal", bevel=0)
    p.box((0.05, 0.4, 0.06), (0.35, 1.05, 0.43), "8a93a3", "metal")
    p.box((0.05, 0.25, 0.06), (0.35, 1.6, 0.43), "8a93a3", "metal")
    p.box((0.2, 0.05, 0.02), (-0.2, 1.7, 0.41), "ffffff", "glow", bevel=0)
    m.save()


def tank_tall():
    """Something is asleep in there."""
    m, p = one("tank_tall")
    p.cyl(0.46, 0.35, (0, 0.18, 0), "3b4452", "metal", sides=12, bevel=0.03)
    p.cyl(0.46, 0.35, (0, 2.22, 0), "3b4452", "metal", sides=12, bevel=0.03)
    p.cyl(0.2, 1.1, (0, 1.15, 0), "c24c6a", "plain", sides=8, top=0.1)
    p.ball(0.24, (0, 1.6, 0), "e07a8a", "plain", size=(1, 0.9, 1))
    p.ball(0.07, (0.1, 1.63, 0.19), "ffffff", "glow", detail=1, mirror=True)
    for i in range(5):
        a = TAU * i / 5
        p.tube([(math.cos(a) * 0.1, 0.75, math.sin(a) * 0.1), (math.cos(a) * 0.25, 0.55, math.sin(a) * 0.25), (math.cos(a) * 0.18, 0.4, math.sin(a) * 0.18)], 0.05, "c24c6a", "plain", end=0.015)
    for i in range(4):
        a = TAU * i / 4 + 0.4
        p.box((0.05, 1.75, 0.05), (math.cos(a) * 0.43, 1.2, math.sin(a) * 0.43), "c9a24a", "metal", bevel=0)
    m.save()


def washer():
    m, p = one("washer")
    p.box((0.94, 1.05, 0.86), (0, 0.53, 0), "f0ece0", "plate", bevel=0.04)
    p.ring(0.28, 0.05, (0, 0.5, 0.43), "8a93a3", "metal", turn=(90, 0, 0), sides=16)
    p.cyl(0.27, 0.03, (0, 0.5, 0.43), "123a5a", "glass", turn=(90, 0, 0), sides=14)
    p.box((0.7, 0.09, 0.02), (0, 0.93, 0.44), "ffffff", "glow", bevel=0)
    m.save()


def bed():
    m, p = one("bed")
    p.box((1.9, 0.35, 0.92), (0, 0.2, 0), "4a5058", "metal", bevel=0.03)
    p.box((1.86, 0.22, 0.9), (0, 0.46, 0), "e07a9a", "cloth", bevel=0.07)
    p.box((0.4, 0.15, 0.7), (-0.66, 0.6, 0), "f4f0e4", "cloth", bevel=0.05)
    p.box((1.0, 0.09, 0.96), (0.4, 0.56, 0), "2f5f9c", "cloth", bevel=0.03)
    m.save()


def table():
    m, p = one("table")
    p.box((1.95, 0.1, 0.95), (0, 0.9, 0), "c2803f", "wood", bevel=0.02)
    for x in (-0.82, 0.82):
        p.box((0.12, 0.85, 0.7), (x, 0.43, 0), "4a5058", "metal", bevel=0.01)
    p.cyl(0.07, 0.24, (-0.5, 1.07, 0.1), "3fae6a", "glass", sides=8, top=0.03)
    p.cyl(0.08, 0.12, (0.2, 1.01, -0.2), "f4f0e4", "plate", sides=8)
    p.box((0.3, 0.05, 0.22), (0.6, 0.97, 0.15), "c8203a", "plain", bevel=0.01, turn=(0, 20, 0))
    m.save()


def lantern():
    m, p = one("lantern")
    p.cyl(0.012, 0.5, (0, 0.55, 0), "15171b", "rubber", sides=4)
    p.ball(0.26, (0, 0.05, 0), "ffffff", "glow", size=(1, 1.15, 1), detail=2)
    p.cyl(0.12, 0.05, (0, 0.33, 0), "c9a24a", "metal", sides=8)
    p.cyl(0.12, 0.05, (0, -0.24, 0), "c9a24a", "metal", sides=8)
    p.cyl(0.03, 0.25, (0, -0.38, 0), "c8203a", "cloth", sides=5)
    m.save()


def lift():
    """The platform. The top of its floor is at zero."""
    m, p = one("lift")
    p.box((3.96, 0.3, 3.96), (0, -0.15, 0), "e8c23a", "plate", bevel=0.02)
    p.box((3.5, 0.02, 3.5), (0, 0.005, 0), "5b6672", "metal", bevel=0)
    for z in (-1.9, 1.9):
        p.box((3.9, 0.07, 0.07), (0, 1.0, z), "e8c23a", "metal", bevel=0.01)
        for x in (-1.9, -0.65, 0.65, 1.9):
            p.box((0.07, 1.0, 0.07), (x, 0.5, z), "e8c23a", "metal", bevel=0.01)
    p.box((0.3, 1.1, 0.25), (0, 0.55, 1.6), "3b4452", "metal", bevel=0.02)
    p.box((0.22, 0.16, 0.05), (0, 1.0, 1.46), "ffffff", "glow", turn=(-25, 0, 0), bevel=0)
    for x in (-1.75, 1.75):
        p.box((0.06, 0.03, 3.6), (x, 0.02, 0), "ffffff", "glow", bevel=0)
    m.save()


def lift_button():
    m, p = one("lift_button")
    p.box((0.16, 1.1, 0.16), (0, 0.55, 0), "3b4452", "metal", bevel=0.02)
    p.box((0.3, 0.36, 0.12), (0, 1.2, 0), "e8c23a", "plate", bevel=0.03)
    for z in (-0.07, 0.07):
        p.cyl(0.08, 0.03, (0, 1.2, z), "ffffff", "glow", turn=(90, 0, 0), sides=10)
    m.save()


# --- Things to use.
def arc(outer, inner, squash, low=0.0, steps=9):
    """The outline of a curved lid seen from the side: out over the top and back on the inside."""
    spots = [(-math.cos(math.pi * i / steps) * outer, math.sin(math.pi * i / steps) * outer * squash + low) for i in range(steps + 1)]
    return spots + [(math.cos(math.pi * i / steps) * inner, math.sin(math.pi * i / steps) * inner * squash + low) for i in range(steps + 1)]


def chest():
    """Hollow, with a lid that swings open and light at the bottom."""
    m, p = one("chest")
    dark, gold, steel = "3a2a4a", "e8b63a", "8a90a6"
    # Four walls, a floor, and light on it that shows when the lid is up.
    p.box((1.08, 0.08, 0.68), (0, 0.13, 0), "241a30", "metal", bevel=0.01)
    for z in (-0.33, 0.33):
        p.box((1.1, 0.46, 0.06), (0, 0.33, z), dark, "metal", bevel=0.012)
        for k in range(3):
            p.box((0.27, 0.24, 0.03), (-0.31 + k * 0.31, 0.32, z * 1.1), "57406e", "plate", bevel=0.012)
    for x in (-0.53, 0.53):
        p.box((0.06, 0.46, 0.68), (x, 0.33, 0), dark, "metal", bevel=0.012)
        p.box((0.03, 0.22, 0.4), (x * 1.07, 0.32, 0), "57406e", "plate", bevel=0.012)
        p.tube([(x * 1.08, 0.4, -0.13), (x * 1.18, 0.33, -0.11), (x * 1.18, 0.33, 0.11), (x * 1.08, 0.4, 0.13)], 0.022, gold, "metal")
    p.box((0.96, 0.02, 0.58), (0, 0.19, 0), "ffffff", "glow", bevel=0)
    # A gold frame: corners with feet, and a rim that the lid closes on.
    for x in (-0.53, 0.53):
        for z in (-0.33, 0.33):
            p.box((0.13, 0.5, 0.13), (x, 0.31, z), gold, "metal", bevel=0.025)
            p.cyl(0.075, 0.08, (x, 0.04, z), "2a2436", "rubber", sides=8, top=0.09, bevel=0.01)
            p.ball(0.028, (x, 0.44, z * 1.21), "fff0b0", "metal", detail=1)
            p.ball(0.028, (x, 0.18, z * 1.21), "fff0b0", "metal", detail=1)
    for z in (-0.35, 0.35):
        p.box((1.0, 0.045, 0.07), (0, 0.545, z), gold, "metal", bevel=0.01)
    for x in (-0.55, 0.55):
        p.box((0.07, 0.045, 0.6), (x, 0.545, 0), gold, "metal", bevel=0.01)
    # The lid is hollow too.
    lid = m.part("lid", (0, 0.58, -0.36), p)
    lid.cut([(z + 0.36, y) for z, y in arc(0.36, 0.30, 0.8)], 1.06, (0, 0, 0), "4a3560", "metal", bevel=0)
    for x in (-0.52, 0.52):
        lid.cut([(z + 0.36, y) for z, y in arc(0.35, 0.0, 0.8)], 0.05, (x, 0, 0), dark, "metal", bevel=0)
    for x, wide in ((-0.52, 0.11), (-0.17, 0.05), (0.17, 0.05), (0.52, 0.11)):
        lid.cut([(z + 0.36, y) for z, y in arc(0.39, 0.345, 0.8)], wide, (x, 0, 0), gold, "metal", bevel=0)
    lid.cut([(z + 0.36, y) for z, y in arc(0.366, 0.34, 0.8)], 0.10, (0, 0, 0), "ffffff", "glow", bevel=0)
    for z in (0.0, 0.72):
        lid.box((1.04, 0.05, 0.05), (0, 0.02, z), gold, "metal", bevel=0.01)
    for x in (-0.3, 0.3):
        p.cyl(0.04, 0.16, (x, 0.57, -0.4), steel, "metal", turn=(0, 0, 90), sides=8)
    # A round lock on the front, which drops when it opens.
    latch = m.part("latch", (0, 0.05, 0.75), lid)
    latch.cyl(0.13, 0.06, (0, -0.07, 0.01), gold, "metal", turn=(90, 0, 0), sides=12, bevel=0.012)
    latch.cyl(0.085, 0.07, (0, -0.07, 0.02), "2a2436", "metal", turn=(90, 0, 0), sides=12)
    latch.cyl(0.06, 0.08, (0, -0.07, 0.025), "ffffff", "glow", turn=(90, 0, 0), sides=8)
    m.save()


def gun_chest():
    """A long case for guns, with one drawn in light on it, so that nobody takes it for a common chest."""
    m, p = one("gun_chest")
    dark, steel, red = "26302e", "8a929c", "c8283a"
    p.box((1.86, 0.08, 0.66), (0, 0.13, 0), "15171b", "rubber", bevel=0.01)
    for z in (-0.33, 0.33):
        p.box((1.9, 0.42, 0.06), (0, 0.31, z), "2f3d3a", "metal", bevel=0.012)
        for x in (-0.68, 0.68):
            p.box((0.36, 0.26, 0.03), (x, 0.31, z * 1.1), "3f524e", "plate", bevel=0.012)
    for x in (-0.93, 0.93):
        p.box((0.06, 0.42, 0.68), (x, 0.31, 0), "2f3d3a", "metal", bevel=0.012)
        p.tube([(x * 1.03, 0.4, -0.16), (x * 1.1, 0.34, -0.13), (x * 1.1, 0.34, 0.13), (x * 1.03, 0.4, 0.16)], 0.026, "15171b")
        for z in (-0.33, 0.33):
            p.box((0.14, 0.5, 0.13), (x, 0.29, z), steel, "metal", bevel=0.03)
            p.cyl(0.07, 0.07, (x, 0.035, z), "15171b", "rubber", sides=8, top=0.085)
    # Foam with light under it, and a bed the shape of a gun.
    p.box((1.76, 0.03, 0.56), (0, 0.19, 0), "ffffff", "glow", bevel=0)
    for z in (-0.21, 0.21):
        p.box((1.76, 0.16, 0.16), (0, 0.27, z), dark, "rubber", bevel=0.02)
    for x in (-0.74, 0.74):
        p.box((0.28, 0.16, 0.3), (x, 0.27, 0), dark, "rubber", bevel=0.02)
    for z in (-0.35, 0.35):
        p.box((1.76, 0.04, 0.06), (0, 0.53, z), steel, "metal", bevel=0.01)
    lid = m.part("lid", (0, 0.56, -0.35), p)
    lid.box((1.9, 0.05, 0.7), (0, 0.17, 0.35), "3a4c48", "metal", bevel=0.02)
    for z in (0.02, 0.68):
        lid.box((1.9, 0.18, 0.05), (0, 0.09, z), "3a4c48", "metal", bevel=0.012)
    for x in (-0.93, 0.93):
        lid.box((0.05, 0.18, 0.68), (x, 0.09, 0.35), "3a4c48", "metal", bevel=0.012)
        lid.box((0.13, 0.21, 0.73), (x, 0.1, 0.35), steel, "metal", bevel=0.03)
    for x in (-0.45, 0.45):
        lid.box((0.07, 0.05, 0.7), (x, 0.19, 0.35), steel, "metal", bevel=0.012)
    lid.box((1.7, 0.02, 0.52), (0, 0.14, 0.35), "15171b", "rubber", bevel=0)
    def gun(part, middle, flat):
        for at, size in (((0.06, 0.05), (0.62, 0.09)), ((-0.27, -0.05), (0.15, 0.16)), ((0.02, -0.07), (0.08, 0.15)), ((0.43, 0.05), (0.13, 0.04))):
            x, y, z = middle
            if flat:
                part.box((size[0], 0.02, size[1]), (x + at[0], y, z - at[1]), "ffffff", "glow", bevel=0)
            else:
                part.box((size[0], size[1], 0.02), (x + at[0], y + at[1], z), "ffffff", "glow", bevel=0)
    gun(lid, (-0.04, 0.2, 0.35), True)
    for z in (-0.365, 0.365):
        gun(p, (-0.04, 0.32, z), False)
    # Two clasps on the front.
    latch = m.part("latch", (0, 0.02, 0.71), lid)
    for x in (-0.68, 0.68):
        latch.box((0.13, 0.17, 0.04), (x, -0.03, 0.02), red, "metal", bevel=0.012)
        latch.box((0.07, 0.04, 0.03), (x, -0.07, 0.045), "e8e2d0", "metal", bevel=0.008)
    m.save()


def terminal():
    m, p = one("terminal")
    p.box((1.3, 1.0, 0.7), (0, 0.5, 0), "46607a", "metal", bevel=0.05, top=(0.85, 0.8))
    p.box((1.3, 0.08, 0.5), (0, 1.03, 0.28), "2a3a4a", "plate", turn=(18, 0, 0), bevel=0.02)
    for i in range(8):
        p.box((0.11, 0.04, 0.09), (-0.45 + i * 0.13, 1.08, 0.3), "e8e2d0", "plain", turn=(18, 0, 0), bevel=0)
    for x, w in ((-0.62, 0.5), (0, 0.72), (0.62, 0.5)):
        for z in (0.06, -0.06):
            p.box((w, 0.5 if x else 0.62, 0.04), (x, 1.6 if x else 1.7, -0.06 + z), "ffffff", "glow", turn=(0, -x * 28, 0), bevel=0)
        p.box((w + 0.08, 0.58 if x else 0.70, 0.07), (x, 1.6 if x else 1.7, -0.06), "1c2430", "plate", turn=(0, -x * 28, 0), bevel=0.01)
    p.box((0.12, 0.5, 0.12), (0, 1.25, -0.06), "4a5058", "metal")
    for i in range(3):
        p.tube([(-0.3 + i * 0.3, 0.6, -0.3), (-0.35 + i * 0.35, 0.3, -0.6), (-0.4 + i * 0.4, 0.03, -0.9)], 0.04, ["c8203a", "e8c23a", "15171b"][i])
    m.save()


def valve():
    m, p = one("valve")
    p.cyl(0.32, 1.1, (0, 0.55, 0), "2f6f9c", "metal", sides=12, bevel=0.03)
    for y in (0.12, 1.0):
        p.cyl(0.43, 0.12, (0, y, 0), "1f4a6a", "metal", sides=12, bevel=0.02)
    p.cyl(0.2, 1.8, (0, 0.45, 0), "2f6f9c", "metal", turn=(0, 0, 90), sides=10)
    wheel = m.part("wheel", (0, 1.3, 0), p)
    wheel.ring(0.5, 0.065, (0, 0, 0), "ffffff", "glow", sides=20)
    for i in range(3):
        wheel.box((0.95, 0.06, 0.08), (0, 0, 0), "e8c23a", "metal", turn=(0, i * 60, 0), bevel=0.01)
    wheel.cyl(0.07, 0.3, (0, -0.12, 0), "e8c23a", "metal", sides=8)
    # A handle, so that you see it go around.
    wheel.cyl(0.045, 0.24, (0.5, 0.15, 0), "e8c23a", "metal", sides=8)
    wheel.ball(0.095, (0.5, 0.3, 0), "d8283a", "plain", detail=1)
    m.save()


def seal():
    m, p = one("seal")
    p.cyl(0.75, 0.3, (0, 0.15, 0), "3b2f5c", "plate", sides=8, bevel=0.05)
    p.cyl(0.18, 2.2, (0, 1.35, 0), "ffffff", "glow", sides=8, top=0.1)
    for i in range(5):
        p.ring(0.62 - i * 0.09, 0.055, (0, 0.6 + i * 0.4, 0), "c9a24a", "metal", turn=(8 * (-1) ** i, 0, 6), sides=16)
    for i in range(4):
        a = TAU * i / 4
        p.tube([(math.cos(a) * 0.7, 0.2, math.sin(a) * 0.7), (math.cos(a) * 0.95, 1.0, math.sin(a) * 0.95), (math.cos(a) * 0.35, 2.3, math.sin(a) * 0.35)], 0.07, "8a5ac0", "plain", end=0.02)
    m.save()


def vault():
    m, p = one("vault")
    p.box((1.6, 1.9, 1.3), (0, 0.95, 0), "5b6672", "metal", bevel=0.08)
    for z in (0.66, -0.66):
        p.cyl(0.6, 0.12, (0, 1.0, z), "3b4452", "metal", turn=(90, 0, 0), sides=20, bevel=0.02)
        p.cyl(0.2, 0.16, (0, 1.0, z), "ffffff", "glow", turn=(90, 0, 0), sides=12)
        for i in range(5):
            a = TAU * i / 5
            p.box((0.09, 0.42, 0.08), (math.sin(a) * 0.3, 1.0 + math.cos(a) * 0.3, z * 1.12), "e8c23a", "metal", turn=(0, 0, -math.degrees(a)), bevel=0.01)
    m.save()


def bomb():
    m, p = one("bomb")
    p.ball(0.42, (0, 0.45, 0), "2b2f36", "metal", detail=3)
    p.ring(0.43, 0.05, (0, 0.45, 0), "e8c23a", "metal", sides=20)
    for i in range(10):
        a = TAU * i / 10
        p.cyl(0.05, 0.16, (math.cos(a) * 0.4, 0.45 + 0.24 * (-1) ** i, math.sin(a) * 0.4), "c8203a", "metal", turn=(0, 0, 0), sides=6, top=0.02)
    p.cyl(0.18, 0.1, (0, 0.88, 0), "ffffff", "glow", sides=10)
    p.tube([(0.1, 0.9, 0), (0.35, 1.0, 0.1), (0.4, 0.6, 0.2)], 0.03, "c8203a")
    p.tube([(-0.1, 0.9, 0), (-0.35, 1.0, -0.1), (-0.4, 0.6, -0.2)], 0.03, "3af0ff")
    m.save()


def cage():
    m, p = one("cage")
    for y in (0.06, 2.12):
        p.box((1.5, 0.12, 1.5), (0, y, 0), "3b4452", "metal", bevel=0.03)
    for i in range(5):
        x = -0.68 + i * 0.34
        for spot in ((x, 0.7), (x, -0.7), (0.7, x), (-0.7, x)):
            p.cyl(0.03, 2.0, (spot[0], 1.09, spot[1]), "8a93a3", "metal", sides=6)
    p.cyl(0.2, 0.12, (0, 2.24, 0), "ffffff", "glow", sides=10)
    m.save()


def relay():
    """The alarm post: a cabinet with a red lamp that turns, two horns, and a big lever."""
    m, p = one("relay")
    p.box((0.86, 0.14, 0.56), (0, 0.07, 0), "2a2c36", "metal", bevel=0.02)
    p.box((0.76, 1.5, 0.42), (0, 0.88, -0.02), "b8322e", "metal", bevel=0.045)
    p.box((0.62, 0.62, 0.04), (0, 1.22, 0.2), "15171b", "plate", bevel=0.015)
    # A bell drawn in light.
    p.cyl(0.13, 0.2, (0, 1.25, 0.225), "ffffff", "glow", sides=10, top=0.07, squash=0.12)
    p.box((0.34, 0.035, 0.02), (0, 1.13, 0.225), "ffffff", "glow", bevel=0)
    p.box((0.07, 0.05, 0.02), (0, 1.075, 0.225), "ffffff", "glow", bevel=0)
    for x in (-0.24, 0.24):
        p.box((0.028, 0.2, 0.02), (x, 1.27, 0.225), "ffffff", "glow", turn=(0, 0, -14 if x > 0 else 14), bevel=0)
    # Yellow and black, so that you see it from afar.
    for i in range(5):
        p.box((0.1, 0.13, 0.03), (-0.28 + i * 0.14, 0.72, 0.195), ["e8c23a", "15171b"][i % 2], "plate", bevel=0)
    for z in (-0.18, 0.14):
        for x in (-0.34, 0.34):
            p.box((0.07, 1.54, 0.07), (x, 0.88, z), "6a7080", "metal", bevel=0.012)
    # Cables that go into the floor.
    for i, x in enumerate((-0.2, 0.0, 0.2)):
        p.tube([(x, 0.62, 0.17), (x * 1.1, 0.42, 0.25), (x * 1.3, 0.16, 0.24), (x * 1.3, 0.02, 0.26)], 0.03, ["e8c23a", "15171b", "3af0ff"][i])
    # Two horns on a short mast, and the lamp.
    p.cyl(0.05, 0.5, (0, 1.85, -0.02), "6a7080", "metal", sides=8)
    for x in (-1, 1):
        p.cyl(0.05, 0.26, (x * 0.19, 1.86, 0.02), "d8d2c4", "plate", turn=(0, 0, 90 * x), sides=10, top=0.13, bevel=0)
        p.cyl(0.13, 0.03, (x * 0.33, 1.86, 0.02), "15171b", "rubber", turn=(0, 0, 90), sides=10)
    p.cyl(0.17, 0.06, (0, 2.1, -0.02), "2a2c36", "metal", sides=12, bevel=0.01)
    beacon = m.part("beacon", (0, 2.13, -0.02), p)
    beacon.ball(0.14, (0, 0.04, 0), "ffffff", "glow", detail=2, size=(1, 1.25, 1))
    beacon.box((0.02, 0.2, 0.3), (0, 0.08, 0), "2a2c36", "metal", bevel=0)
    for i in range(4):
        a = TAU * i / 4 + 0.4
        p.tube([(math.cos(a) * 0.17, 2.1, math.sin(a) * 0.17 - 0.02), (math.cos(a) * 0.18, 2.26, math.sin(a) * 0.18 - 0.02), (0, 2.38, -0.02)], 0.012, "6a7080", "metal", sides=5)
    # The lever falls when you have cut it.
    lever = m.part("lever", (0.4, 1.0, 0.02), p)
    lever.cyl(0.07, 0.07, (0.02, 0, 0), "6a7080", "metal", turn=(0, 0, 90), sides=10)
    lever.box((0.04, 0.4, 0.06), (0.04, 0.2, 0), "6a7080", "metal", bevel=0.01)
    lever.cyl(0.05, 0.16, (0.04, 0.42, 0), "e8c23a", "rubber", sides=10, bevel=0.015)
    m.save()


def market():
    """The black market: a booth made of what the sea left over. The shutter goes up when it opens."""
    m, p = one("market")
    p.box((2.3, 0.1, 1.24), (0, 0.05, 0), "2a2c36", "metal", bevel=0.02)
    p.box((2.3, 2.2, 0.09), (0, 1.15, -0.56), "43305e", "wood", bevel=0.02)
    for x in (-1.1, 1.1):
        p.box((0.09, 2.2, 1.1), (x, 1.15, 0.02), "38284f", "wood", bevel=0.02)
        p.cyl(0.035, 2.3, (x, 1.18, 0.58), "c9a24a", "metal", sides=6)
    # The counter, patched with plates and with things that are for sale.
    p.box((2.16, 0.9, 0.34), (0, 0.5, 0.42), "5a3a22", "wood", bevel=0.02)
    for i in range(4):
        p.box((0.48, 0.62, 0.03), (-0.79 + i * 0.527, 0.5, 0.595), ["6d3a8a", "2f8f9c", "8a3a22", "3a5a4a"][i], "plate", bevel=0.01, turn=(0, 0, (-2, 1.5, -1, 2)[i]))
    p.box((2.26, 0.06, 0.46), (0, 0.97, 0.4), "c2803f", "wood", bevel=0.015)
    for i, colour in enumerate(("3af0ff", "ff4ad0", "8fff4a")):
        p.box((0.16, 0.05, 0.13), (-0.85 + i * 0.22, 1.025, 0.42), "15171b", "plate", bevel=0.008)
        p.cyl(0.045, 0.02, (-0.85 + i * 0.22, 1.055, 0.42), colour, "lit", sides=6)
    p.cyl(0.09, 0.2, (0.62, 1.1, 0.4), "9fd8d0", "glass", sides=10)
    p.ball(0.05, (0.62, 1.08, 0.4), "ff5a8a", "plain", detail=1)
    p.box((0.2, 0.16, 0.16), (0.88, 1.08, 0.38), "b8322e", "metal", bevel=0.02)
    # Shelves with jars behind the seller.
    for y in (1.35, 1.78):
        p.box((2.0, 0.04, 0.18), (0, y, -0.43), "c2803f", "wood", bevel=0.008)
        for i in range(7):
            p.cyl(0.055, 0.2, (-0.84 + i * 0.28, y + 0.12, -0.42), ["8fff4a", "ff4ad0", "3af0ff", "ffd23a"][(i + int(y * 5)) % 4], "lit" if (i + int(y * 9)) % 3 == 0 else "plate", sides=8, bevel=0.01)
    # A roof of old sails, an eye that never closes, and lamps.
    for i in range(6):
        p.box((0.39, 0.05, 1.36), (-0.95 + i * 0.38, 2.36, 0.04), ["6d3a8a", "e0b545"][i % 2], "cloth", turn=(7, 0, 0), bevel=0.01)
        p.box((0.38, 0.17, 0.03), (-0.95 + i * 0.38, 2.2, 0.71), ["6d3a8a", "e0b545"][i % 2], "cloth", bevel=0.01, top=(1, 1))
    p.ball(0.2, (0, 2.5, 0.52), "f2e2c8", "plain", detail=2)
    p.ball(0.125, (0, 2.51, 0.62), "ffffff", "glow", detail=2)
    p.ball(0.06, (0, 2.51, 0.715), "0a0a0c", "plain", size=(0.6, 1.4, 0.8), detail=1)
    for x in (-0.95, 0.95):
        p.cyl(0.01, 0.16, (x, 2.1, 0.62), "15171b", "rubber", sides=4)
        p.ball(0.075, (x, 1.98, 0.62), "ffffff", "glow", size=(1, 1.25, 1), detail=1)
    shutter = m.part("shutter", (0, 2.1, 0.5), p)
    for i in range(9):
        shutter.box((2.1, 0.115, 0.035), (0, -0.06 - i * 0.12, 0), ["6a7080", "5b6170"][i % 2], "metal", bevel=0.01)
    shutter.box((2.1, 0.05, 0.06), (0, -1.09, 0.01), "e8c23a", "metal", bevel=0.01)
    m.save()


def bench():
    m, p = one("bench")
    p.box((1.9, 0.12, 0.95), (0, 0.9, 0), "c2803f", "wood", bevel=0.02)
    for x in (-0.8, 0.8):
        p.box((0.18, 0.85, 0.8), (x, 0.43, 0), "4a5058", "metal", bevel=0.02)
    p.box((1.9, 0.9, 0.08), (0, 1.4, -0.45), "5b6672", "metal", bevel=0.02)
    for i in range(5):
        p.box((0.06, 0.35 + 0.08 * (i % 3), 0.05), (-0.7 + i * 0.35, 1.45, -0.38), ["c8203a", "e8c23a", "3b4452"][i % 3], "metal", bevel=0.01)
    p.tube([(-0.5, 0.95, 0), (-0.55, 1.35, 0), (-0.15, 1.6, 0), (0.05, 1.3, 0)], 0.05, "e8c23a", "metal")
    p.cyl(0.03, 0.2, (0.05, 1.2, 0), "ffffff", "glow", sides=6, top=0.06)
    p.cyl(0.18, 0.2, (0.6, 1.05, 0.1), "8a93a3", "metal", sides=10)
    m.save()


def idol():
    m, p = one("idol")
    p.cyl(0.55, 0.3, (0, 0.15, 0), "3b2f5c", "plate", sides=8, bevel=0.04)
    p.ball(0.5, (0, 0.75, 0), "2f8f6c", "plain", size=(1, 0.95, 0.9))
    p.ball(0.42, (0, 1.4, 0), "3fae7c", "plain", size=(1.1, 0.95, 1))
    for z in (0.33, -0.33):
        for x in (-0.18, 0.18):
            p.ball(0.12, (x, 1.48, z), "ffffff", "glow", detail=2)
        p.box((0.36, 0.05, 0.05), (0, 1.22, z * 1.15), "f4e6c0", "plain", bevel=0)
    for i in range(8):
        a = TAU * i / 8
        p.tube([(math.cos(a) * 0.35, 0.8, math.sin(a) * 0.35), (math.cos(a) * 0.75, 0.55, math.sin(a) * 0.75), (math.cos(a + 0.4) * 0.7, 0.2, math.sin(a + 0.4) * 0.7), (math.cos(a + 0.8) * 0.95, 0.25, math.sin(a + 0.8) * 0.95)], 0.09, "2f8f6c", "plain", end=0.02)
    for i in range(3):
        p.cyl(0.05, 0.22, (0.4 * (i - 1), 0.42, 0.45), "f4e6c0", "plain", sides=6)
    m.save()


def pod():
    """A security camera on a post, with a box at hand height where you can break into it."""
    m, p = one("camera")
    p.cyl(0.24, 0.1, (0, 0.05, 0), "2a2c36", "metal", sides=10, bevel=0.02)
    p.cyl(0.055, 3.3, (0, 1.7, 0), "6a7080", "metal", sides=8)
    p.cyl(0.09, 0.12, (0, 2.3, 0), "e8c23a", "metal", sides=8, bevel=0.01)
    p.box((0.34, 0.46, 0.2), (0, 1.2, 0.1), "e8e2d0", "plate", bevel=0.03)
    p.box((0.24, 0.2, 0.03), (0, 1.27, 0.2), "ffffff", "glow", bevel=0.005)
    for i in range(3):
        p.box((0.05, 0.05, 0.03), (-0.08 + i * 0.08, 1.07, 0.2), ["c8283a", "e8c23a", "3aff8a"][i], "plate", bevel=0.005)
    p.tube([(0, 1.42, 0.12), (0.12, 1.7, 0.08), (0.07, 2.1, 0.05), (0.07, 3.1, 0.05)], 0.018, "15171b")
    head = m.part("head", (0, 3.42, 0), p)
    head.cyl(0.1, 0.14, (0, 0, 0), "2a2c36", "metal", sides=10, bevel=0.015)
    head.box((0.26, 0.26, 0.56), (0, 0.2, -0.06), "e8e2d0", "plate", bevel=0.04)
    head.box((0.32, 0.04, 0.68), (0, 0.35, -0.1), "8a90a6", "metal", bevel=0.01)
    head.cyl(0.11, 0.1, (0, 0.19, -0.36), "15171b", "rubber", turn=(90, 0, 0), sides=12, bevel=0.01)
    head.cyl(0.075, 0.04, (0, 0.19, -0.41), "ffffff", "glow", turn=(90, 0, 0), sides=12)
    head.box((0.05, 0.05, 0.02), (0.08, 0.28, 0.23), "ffffff", "glow", bevel=0)
    m.save()


def chip():
    """A coin with a circuit in it, standing on its edge."""
    m, p = one("chip")
    p.cyl(0.3, 0.05, (0, 0, 0), "14382e", "plate", turn=(90, 0, 0), sides=20)
    p.ring(0.3, 0.036, (0, 0, 0), "f0c84a", "metal", turn=(90, 0, 0), sides=20)
    p.ring(0.225, 0.014, (0, 0, 0.026), "ffffff", "glow", turn=(90, 0, 0), sides=20)
    p.ring(0.225, 0.014, (0, 0, -0.026), "ffffff", "glow", turn=(90, 0, 0), sides=20)
    p.box((0.2, 0.2, 0.09), (0, 0, 0), "ffffff", "glow", turn=(0, 0, 45), bevel=0.01)
    p.box((0.1, 0.1, 0.11), (0, 0, 0), "14382e", "plate", turn=(0, 0, 45), bevel=0)
    for i in range(8):
        a = TAU * i / 8
        p.box((0.05, 0.05, 0.075), (math.cos(a) * 0.3, math.sin(a) * 0.3, 0), "fff0b0", "metal", turn=(0, 0, math.degrees(a)), bevel=0.008)
    m.save()


def coin():
    """What salvage looks like when it flies out of a chest."""
    m, p = one("coin")
    p.cyl(0.075, 0.022, (0, 0, 0), "f0c84a", "metal", turn=(90, 0, 0), sides=12, bevel=0.005)
    p.box((0.045, 0.045, 0.03), (0, 0, 0), "8a5a1a", "metal", turn=(0, 0, 45), bevel=0)
    m.save()


def fern():
    """Wide leaves that bend over, for the beds of the greenhouse."""
    m, p = one("fern")
    for i in range(15):
        a = TAU * i / 15 * 4 + (i % 3) * 0.3
        far = (0.62, 0.45, 0.24)[i % 3]
        high = (0.55, 0.85, 1.1)[i % 3] + 0.05 * (i % 4)
        before = (0.0, 0.0)
        for k in range(1, 6):
            t = k / 5
            here = (far * t, high * math.sin(t * 1.9) / math.sin(1.571))
            long = math.hypot(here[0] - before[0], here[1] - before[1])
            lean = math.degrees(math.atan2(here[0] - before[0], here[1] - before[1]))
            mid = ((here[0] + before[0]) / 2, (here[1] + before[1]) / 2)
            wide = (0.07, 0.13, 0.15, 0.11, 0.05)[k - 1]
            p.box((wide, long * 1.12, 0.014), (math.cos(a) * mid[0], mid[1], math.sin(a) * mid[0]), ["2f8f4a", "4fae4a", "277a4e", "8fd04a"][(i + k // 4) % 4], "plain", turn=(lean, 90 - math.degrees(a), 0), bevel=0)
            before = here
    m.save()


def ivy():
    """Hangs down from its own place. Broad leaves in pairs, smaller towards the tips."""
    m, p = one("ivy")
    for i in range(4):
        x, z = -0.27 + i * 0.18, 0.05 * (-1) ** i
        long = (1.0, 1.35, 0.8, 1.15)[i]
        many = int(long / 0.1)
        points = [(x + math.sin(k * 0.9 + i) * 0.03, -long * k / many, z + math.cos(k * 0.7 + i) * 0.03) for k in range(many + 1)]
        p.tube(points, 0.012, "2a5a34", "plain", end=0.005, sides=4)
        for k in range(1, many + 1):
            q = points[k]
            size = 0.15 * (1 - 0.5 * k / many)
            for side in (-1, 1):
                p.box((size, size * 0.8, 0.008), (q[0] + side * size * 0.5, q[1] - 0.02, q[2] + 0.025 * side * (-1) ** k), ["3f9a4a", "2f7a44", "6abf4a"][(k + i) % 3], "plain", turn=(-25, (k * 47 + i * 31) % 70 - 35, side * 32), bevel=0, top=(0.35, 1))
    m.save()


def snack():
    """Health: a can of something alive."""
    m, p = one("health")
    p.cyl(0.13, 0.3, (0, 0, 0), "d8e8d0", "metal", sides=12, bevel=0.02)
    p.cyl(0.135, 0.16, (0, 0, 0), "ffffff", "glow", sides=12)
    p.tube([(0, 0.15, 0), (0.06, 0.28, 0.02), (0.16, 0.3, 0), (0.18, 0.2, 0.02)], 0.035, "ff5a7a", "plain", end=0.01)
    p.tube([(0, 0.15, 0), (-0.05, 0.3, 0), (-0.12, 0.36, 0.03)], 0.03, "ff5a7a", "plain", end=0.01)
    m.save()


def fish(name, body, belly, fin, size=(0.45, 0.8, 1.5), stripes=None):
    m = Model(name)
    p = m.part("body", (0, 0, 0))
    p.ball(0.2, (0, 0, 0), body, "plain", size=size, detail=2)
    p.ball(0.19, (0, -0.02, 0), belly, "plain", size=(size[0] * 0.98, size[1] * 0.85, size[2] * 0.97), detail=2)
    p.ball(0.035, (0.2 * size[0] * 0.8, 0.04, -0.2 * size[2] * 0.62), "f8f8f0", "plain", detail=1, mirror=True)
    p.ball(0.02, (0.2 * size[0] * 0.98, 0.04, -0.2 * size[2] * 0.66), "101010", "plain", detail=1, mirror=True)
    p.cut([(-0.12, 0.2 * size[1] * 0.8), (0.0, 0.2 * size[1] + 0.12), (0.16, 0.2 * size[1] * 0.6)], 0.015, (0, 0, 0), fin, "plain", bevel=0)
    for s in stripes or []:
        p.ring(0.2 * size[1] * 0.82, 0.012, (0, 0, s), fin, "plain", turn=(90, 0, 0), sides=12)
    tail = m.part("tail", (0, 0, 0.2 * size[2] * 0.9), p)
    tail.cut([(0, 0.03), (0.2, 0.16), (0.14, 0), (0.2, -0.16), (0, -0.03)], 0.015, (0, 0, 0), fin, "plain", bevel=0)
    m.save()


def big_fish():
    """Something large and slow, with a lamp."""
    m = Model("angler")
    p = m.part("body", (0, 0, 0))
    p.ball(1.0, (0, 0, 0), "3b2f5c", "plain", size=(0.75, 0.95, 1.3), detail=3)
    p.ball(0.8, (0, -0.35, -0.75), "5a3a6c", "plain", size=(0.8, 0.5, 0.8), detail=2)
    for i in range(9):
        a = math.radians(-60 + i * 15)
        p.cyl(0.05, 0.4, (math.sin(a) * 0.6, -0.02, -0.75 - math.cos(a) * 0.55), "f4f0e0", "plain", sides=5, top=0.005)
    p.ball(0.16, (0.55, 0.35, -0.75), "ffffff", "glow", detail=2, mirror=True)
    p.tube([(0, 0.85, -0.5), (0, 1.6, -1.0), (0, 1.5, -1.8), (0, 1.1, -2.0)], 0.05, "3b2f5c", "plain", end=0.02)
    p.ball(0.18, (0, 1.05, -2.0), "ffffff", "glow", detail=2)
    p.cut([(-0.3, 0.7), (0.3, 1.4), (0.8, 0.5)], 0.06, (0, 0, 0), "7a4a8c", "plain", bevel=0.01)
    tail = m.part("tail", (0, 0, 1.2), p)
    tail.cut([(0, 0.15), (1.0, 0.9), (0.75, 0), (1.0, -0.9), (0, -0.15)], 0.06, (0, 0, 0), "7a4a8c", "plain", bevel=0.01)
    m.save()


def jelly():
    m = Model("jelly")
    p = m.part("body", (0, 0, 0))
    p.ball(0.5, (0, 0, 0), "ffffff", "glow", detail=3, size=(1, 0.75, 1), keep=lambda c: c.z > -0.05)
    p.ball(0.3, (0, 0.05, 0), "ff8ad0", "plain", detail=2, size=(1, 0.6, 1))
    arms = m.part("tail", (0, 0, 0), p)
    for i in range(9):
        a = TAU * i / 9
        r = 0.36 if i % 2 else 0.18
        arms.tube([(math.cos(a) * r, 0, math.sin(a) * r), (math.cos(a) * r * 1.2, -0.5, math.sin(a) * r), (math.cos(a + 0.4) * r, -1.0, math.sin(a + 0.4) * r), (math.cos(a) * r * 1.2, -1.6, math.sin(a) * r)], 0.025, "ffb0e0", "plain", end=0.006)
    m.save()


def submarine():
    """Yours. The hull takes the paint, and the trim glows in its colour."""
    m = Model("submarine")
    p = m.part("body", (0, 0, 0))
    p.ball(1.4, (0, 0, 0), "ffffff", "tint", size=(1, 0.95, 2.5), detail=4)
    for z in (-1.6, -0.5, 0.6, 1.7):
        r = 1.4 * math.sqrt(max(0, 1 - (z / 3.5) ** 2))
        p.ring(r, 0.055, (0, 0, z), "8a93a3", "metal", turn=(90, 0, 0), sides=28, squash=0.95)
    p.ball(0.95, (0, 0.1, -2.7), "0b2a35", "glass", size=(1, 0.95, 0.9), detail=3)
    p.ring(0.95, 0.12, (0, 0.1, -2.55), "c9a24a", "metal", turn=(90, 0, 0), sides=24)
    # Brass bars over the nose, bent like the glass under them.
    for a in range(0, 360, 60):
        x, y = math.sin(math.radians(a)), math.cos(math.radians(a))
        bend = [math.radians(d) for d in (14, 28, 42, 56, 70, 82)]
        p.tube([(0.965 * math.sin(d) * x, 0.1 + 0.917 * math.sin(d) * y, -2.7 - 0.868 * math.cos(d)) for d in bend], 0.036, "c9a24a", "metal")
    p.ring(0.235, 0.04, (0, 0.1, -3.542), "c9a24a", "metal", turn=(90, 0, 0), sides=16)
    p.box((1.0, 0.95, 1.9), (0, 1.65, 0.2), "ffffff", "tint", bevel=0.18, top=(0.8, 0.8))
    p.cyl(0.06, 1.1, (0.15, 2.5, 0.3), "5b6672", "metal", sides=8)
    p.box((0.22, 0.16, 0.3), (0.15, 3.05, 0.22), "5b6672", "metal", bevel=0.03)
    p.cyl(0.07, 0.03, (0.15, 3.05, 0.06), "ffffff", "glow", turn=(90, 0, 0), sides=8)
    # One big round window between each two hoops, bulging out of the hull and turned the way the hull is there.
    for z in (-1.05, 0.05, 1.15):
        y = 0.30
        x = 1.4 * math.sqrt(1 - (y / 1.33) ** 2 - (z / 3.5) ** 2)
        out = Vector((x / 1.4 ** 2, y / 1.33 ** 2, z / 3.5 ** 2)).normalized()
        turn = tuple(math.degrees(a) for a in Vector((0, 1, 0)).rotation_difference(out).to_euler("YXZ"))
        at = Vector((x, y, z))
        p.cyl(0.40, 0.10, tuple(at + out * 0.02), "5b6672", "metal", turn=turn, sides=24, bevel=0.02, mirror=True)
        p.ring(0.33, 0.062, tuple(at + out * 0.075), "c9a24a", "metal", turn=turn, sides=24, mirror=True)
        p.ball(0.30, tuple(at + out * 0.07), "ffd98a", "lit", size=(1, 0.34, 1), turn=turn, detail=4, mirror=True, keep=lambda c: c.y > 0)
        for i in range(8):
            a = math.tau * (i + 0.5) / 8
            side = Vector((math.cos(a) * 0.33, 0, math.sin(a) * 0.33))
            side.rotate(Vector((0, 1, 0)).rotation_difference(out))
            p.ball(0.026, tuple(at + out * 0.135 + side), "f0d890", "metal", detail=0, mirror=True)
    p.box((1.5, 0.14, 0.9), (1.6, 0, 2.2), "5b6672", "metal", bevel=0.04, top=(0.8, 0.7), mirror=True)
    p.box((0.14, 1.5, 0.9), (0, 0.95, 2.7), "5b6672", "metal", bevel=0.04)
    p.ring(0.75, 0.1, (0, 0, 3.55), "c9a24a", "metal", turn=(90, 0, 0), sides=20)
    p.tube([(1.4 * math.sqrt(1 - (0.45 / 1.33) ** 2 - (z / 3.5) ** 2) + 0.01, -0.45, z) for z in [i * 0.4 - 2.4 for i in range(13)]], 0.035, "ffffff", "glow", mirror=True)
    for x in (-0.55, 0.55):
        p.cyl(0.2, 0.3, (x, -0.95, -2.35), "5b6672", "metal", turn=(90, 0, 0), sides=10)
        p.cyl(0.16, 0.04, (x, -0.95, -2.51), "fff6d0", "lit", turn=(90, 0, 0), sides=10)
    p.tube([(-1.1, -1.2, -1.8), (-1.15, -1.45, 0), (-1.1, -1.2, 1.8)], 0.09, "5b6672", "metal", mirror=True)
    for z in (-1.3, 0, 1.3):
        p.tube([(0.62, -1.0, z), (1.12, -1.45 + abs(z) * 0.13, z)], 0.06, "5b6672", "metal", mirror=True)
    screw = m.part("screw", (0, 0, 3.55), p)
    for i in range(4):
        screw.box((0.2, 0.68, 0.05), (math.sin(i * TAU / 4) * 0.34, math.cos(i * TAU / 4) * 0.34, 0), "c9a24a", "metal", turn=(0, 30, -i * 90), bevel=0.01)
    screw.cyl(0.13, 0.4, (0, 0, 0), "8a93a3", "metal", turn=(90, 0, 0), sides=10, top=0.06)
    m.save()


def freighter():
    """Somebody else's, passing by."""
    m = Model("freighter")
    p = m.part("body", (0, 0, 0))
    p.ball(2.0, (0, 0, -6), "6a5a4a", "metal", size=(1, 0.95, 1.4), detail=3)
    p.cyl(2.0, 12, (0, 0, 0), "6a5a4a", "metal", turn=(90, 0, 0), sides=20, squash=0.95)
    p.cyl(1.9, 3.0, (0, 0, 7.4), "5a4a3c", "metal", turn=(90, 0, 0), sides=20, top=0.6)
    for i in range(5):
        p.box((3.0, 1.3, 1.9), (0, 2.1, -4.6 + i * 2.2), ["c8203a", "2f8f9c", "e8c23a", "5a8a3c", "c8643a"][i], "metal", bevel=0.04)
    p.box((2.0, 1.8, 2.0), (0, 2.5, 6.4), "d9d2c4", "plate", bevel=0.1)
    p.box((1.7, 0.4, 0.05), (0, 2.8, 5.38), "fff0b0", "lit", bevel=0)
    for i in range(7):
        p.cyl(0.22, 0.05, (1.98, 0.3, -5 + i * 1.6), "ffe9a0", "lit", turn=(0, 0, 90), sides=10, mirror=True)
    p.cyl(0.5, 0.05, (0, -0.4, -8.75), "fff6d0", "lit", turn=(90, 0, 0), sides=12)
    p.box((0.2, 3.4, 1.4), (0, 0, 8.6), "5a4a3c", "metal", bevel=0.04)
    p.box((3.4, 0.2, 1.4), (0, 0, 8.6), "5a4a3c", "metal", bevel=0.04)
    screw = m.part("screw", (0, 0, 9.3), p)
    for i in range(3):
        screw.box((0.4, 1.4, 0.08), (math.sin(i * TAU / 3) * 0.7, math.cos(i * TAU / 3) * 0.7, 0), "c9a24a", "metal", turn=(0, 30, -i * 120), bevel=0.01)
    m.save()


def kelp():
    m, p = one("kelp")
    for i in range(5):
        a = TAU * i / 5
        x, z = math.cos(a) * 0.25, math.sin(a) * 0.25
        high = 3.5 + (i * 7 % 3)
        points = [(x + math.sin(k * 1.1 + i) * 0.22, high * k / 6, z + math.cos(k * 0.9 + i) * 0.18) for k in range(7)]
        p.tube(points, 0.05, "2f6a2a", "plain", end=0.015, sides=5)
        for k in range(1, 7):
            q = points[k]
            p.box((0.5, 0.05, 0.16), (q[0] + 0.25 * (-1) ** k, q[1], q[2]), ["5a9a2c", "3f8a3a"][k % 2], "plain", turn=(0, i * 50, 25 * (-1) ** k), bevel=0)
    m.save()


def coral():
    m, p = one("coral")
    def grow(at, way, length, thick, depth, colour):
        end = tuple(at[k] + way[k] * length for k in range(3))
        p.tube([at, end], thick, colour, "plain", end=thick * 0.7, sides=6)
        if depth == 0:
            p.ball(thick * 1.1, end, colour, "plain", detail=1)
            return
        for i in range(3):
            a = TAU * i / 3 + depth
            w = (way[0] * 0.6 + math.cos(a) * 0.6, way[1] * 0.9 + 0.2, way[2] * 0.6 + math.sin(a) * 0.6)
            n = math.sqrt(sum(c * c for c in w))
            grow(end, tuple(c / n for c in w), length * 0.7, thick * 0.7, depth - 1, colour)
    grow((0, 0, 0), (0, 1, 0), 0.55, 0.13, 2, "ff5a5a")
    grow((0.9, 0, 0.3), (0.2, 0.98, 0), 0.4, 0.1, 2, "ffb03a")
    p.ball(0.5, (-0.8, 0.15, 0.2), "c24c9c", "plain", size=(1, 0.7, 1), detail=2)
    for i in range(5):
        p.cyl(0.13, 0.5 + 0.2 * (i % 3), (-0.3 + 0.27 * i, 0.3, -0.75), "8a5ac0", "plain", sides=8, top=0.17)
    m.save()


# --- The house.
def chair():
    """The augmentation chair: a dentist's nightmare. The back tips on its own."""
    m = Model("chair")
    p = m.part("base", (0, 0, 0))
    p.cyl(0.6, 0.12, (0, 0.06, 0), "3b4452", "metal", sides=16, bevel=0.03)
    p.cyl(0.14, 0.42, (0, 0.3, 0), "8a93a3", "metal", sides=10)
    # Cut to the size of a diver: tests/test_house.gd checks that nobody sinks into it.
    p.box((0.66, 0.16, 0.45), (0, 0.52, 0.065), "8a1f34", "rubber", bevel=0.05)
    p.box((0.11, 0.08, 0.50), (0.40, 0.83, 0.02), "3b4452", "metal", bevel=0.02, mirror=True)
    p.box((0.09, 0.03, 0.46), (0.40, 0.875, 0.02), "8a1f34", "rubber", bevel=0.012, mirror=True)
    p.box((0.07, 0.30, 0.07), (0.40, 0.66, 0.14), "8a93a3", "metal", mirror=True)
    p.box((0.54, 0.36, 0.10), (0, 0.418, -0.228), "8a1f34", "rubber", turn=(28.6, 0, 0), bevel=0.04)
    p.box((0.6, 0.07, 0.34), (0, 0.20, -0.53), "3b4452", "metal", bevel=0.02)
    p.box((0.10, 0.07, 0.45), (0, 0.17, -0.25), "8a93a3", "metal", mirror=False)
    back = m.part("back", (0, 0.56, 0.28), p)
    back.box((0.62, 0.86, 0.15), (0, 0.42, 0.05), "8a1f34", "rubber", bevel=0.06)
    for i in range(4):
        back.box((0.55, 0.03, 0.03), (0, 0.16 + i * 0.19, -0.035), "5a1222", "rubber", bevel=0)
    back.box((0.36, 0.24, 0.14), (0, 0.99, 0.03), "a32a44", "rubber", bevel=0.05)
    back.box((0.7, 0.9, 0.06), (0, 0.45, 0.15), "3b4452", "metal", bevel=0.02)
    back.box((0.05, 0.8, 0.03), (0.33, 0.45, 0.10), "ffffff", "glow", bevel=0, mirror=True)
    # The arm that does the work, folded on its own post.
    post = m.part("post", (1.0, 0, 0.5))
    post.cyl(0.24, 0.1, (0, 0.05, 0), "3b4452", "metal", sides=12)
    post.cyl(0.09, 1.9, (0, 0.95, 0), "e8c23a", "metal", sides=10)
    upper = m.part("upper", (0, 1.9, 0), post)
    upper.ball(0.14, (0, 0, 0), "3b4452", "metal", detail=2)
    upper.box((0.13, 0.13, 0.8), (0, 0, -0.4), "e8c23a", "metal", bevel=0.03)
    lower = m.part("lower", (0, 0, -0.8), upper)
    lower.ball(0.11, (0, 0, 0), "3b4452", "metal", detail=2)
    lower.box((0.1, 0.1, 0.6), (0, 0, -0.3), "e8e2d0", "plate", bevel=0.03)
    tool = m.part("tool", (0, 0, -0.6), lower)
    tool.cyl(0.1, 0.14, (0, 0, 0), "3b4452", "metal", sides=10)
    for a in (0, 120, 240):
        tool.box((0.03, 0.22, 0.03), (math.sin(math.radians(a)) * 0.07, -0.15, math.cos(math.radians(a)) * 0.07), "b9c4cc", "metal", bevel=0)
    tool.cyl(0.025, 0.26, (0, -0.18, 0), "ffffff", "glow", sides=6, top=0.03)
    m.save()


def board():
    """The mission board: a crowded desk of old screens, dials and pinned paper."""
    m = Model("board")
    p = m.part("body", (0, 0, 0))
    p.box((5.2, 0.9, 1.0), (0, 0.45, 0), "3f5a52", "metal", bevel=0.04)
    p.box((5.3, 0.08, 1.15), (0, 0.94, 0.04), "8a6a42", "wood", bevel=0.02)
    p.box((5.2, 0.35, 0.5), (0, 1.08, 0.1), "2f443e", "metal", turn=(28, 0, 0), bevel=0.02)
    p.box((5.4, 2.5, 0.16), (0, 2.35, -0.42), "2f443e", "metal", bevel=0.04)
    for x in (-2.7, 2.7):
        p.box((0.2, 3.7, 0.3), (x, 1.85, -0.42), "c9a24a", "metal", bevel=0.04)
    p.box((5.6, 0.24, 0.36), (0, 3.68, -0.4), "c9a24a", "metal", bevel=0.05)
    # Knobs, keys and lights along the slope.
    for i in range(30):
        x = -2.4 + i * 0.165
        if i % 5 == 0:
            p.cyl(0.055, 0.08, (x, 1.25, 0.2), "e8e2d0", "plate", turn=(28, 0, 0), sides=10)
        elif i % 5 < 3:
            p.box((0.1, 0.05, 0.1), (x, 1.24, 0.2), ["ff4a3a", "ffd23a", "3af0c0"][i % 3], "lit", turn=(28, 0, 0), bevel=0)
        else:
            p.box((0.1, 0.05, 0.1), (x, 1.24, 0.2), "d9d2c4", "plain", turn=(28, 0, 0), bevel=0.01)
        p.box((0.11, 0.05, 0.09), (x, 1.14, 0.34), "b0a890", "plain", turn=(28, 0, 0), bevel=0.01)
    for x in (-2.15, 2.15):
        p.cyl(0.02, 0.5, (x, 1.3, 0.3), "8a93a3", "metal", turn=(-30, 0, 0), sides=6)
        p.ball(0.06, (x, 1.52, 0.17), "c8203a", "plain", detail=1)
    # Cables hanging off both sides, and a mug.
    for i in range(5):
        p.tube([(-2.5 + i * 0.25, 3.6, -0.3), (-2.7 - i * 0.1, 2.6 - i * 0.3, -0.15), (-2.9, 1.2, -0.2 + i * 0.05), (-2.95 - i * 0.05, 0.05, 0.1)], 0.028, ["c8203a", "e8c23a", "15171b", "2f8f9c", "15171b"][i], mirror=i % 2 == 0)
    p.cyl(0.07, 0.15, (1.5, 1.05, 0.5), "f4f0e4", "plate", sides=10)
    p.ring(0.045, 0.012, (1.59, 1.05, 0.5), "f4f0e4", "plate", turn=(90, 0, 0), sides=8)
    lamp = [(2.0, 0.98, 0.45), (2.15, 1.35, 0.4), (1.9, 1.62, 0.5)]
    p.tube(lamp, 0.025, "c9a24a", "metal")
    p.cyl(0.14, 0.14, (1.85, 1.6, 0.52), "c9a24a", "metal", turn=(20, 0, 30), sides=10, top=0.05)
    p.ball(0.05, (1.83, 1.54, 0.53), "fff2c0", "lit", detail=1)
    m.save()


def mirror():
    m, p = one("mirror")
    p.cyl(0.8, 0.1, (0, 0.05, 0), "3b4452", "metal", sides=16, bevel=0.03)
    p.ring(1.0, 0.09, (0, 1.45, -0.55), "c9a24a", "metal", turn=(90, 0, 0), sides=28)
    p.cyl(0.98, 0.03, (0, 1.45, -0.57), "9fd8d0", "glass", turn=(90, 0, 0), sides=28)
    for i in range(12):
        a = TAU * i / 12
        p.ball(0.06, (math.cos(a) * 1.0, 1.45 + math.sin(a) * 1.0, -0.47), "fff2c0", "lit", detail=1)
    m.save()


def spray():
    m, p = one("spray")
    p.box((1.2, 0.8, 0.6), (0, 0.4, 0), "c8203a", "metal", bevel=0.04)
    for i in range(5):
        p.cyl(0.1, 0.3, (-0.45 + i * 0.22, 0.95, 0), ["ff8a2a", "ff3ad0", "8fd0e0", "ffd23a", "3aff8a"][i], "plate", sides=10, bevel=0.02)
        p.cyl(0.04, 0.08, (-0.45 + i * 0.22, 1.13, 0), "e8e2d0", "metal", sides=8)
    p.tube([(0.5, 0.6, 0.3), (0.8, 0.3, 0.5), (0.9, 0.04, 0.9), (0.5, 0.04, 1.1)], 0.035, "15171b")
    m.save()



def core():
    """What a heist is about: a ball of light in a cage with two handles."""
    m, p = one("core")
    p.ball(0.15, (0, 0, 0), "ffffff", "glow", detail=2)
    for i in range(3):
        p.ring(0.178, 0.013, (0, 0, 0), "3b4452", "metal", turn=(90, 60 * i, 0), sides=18)
    p.ring(0.185, 0.020, (0, 0, 0), "e8c23a", "metal", sides=18)
    for y in (0.18, -0.18):
        p.cyl(0.085, 0.045, (0, y, 0), "3b4452", "metal", sides=12, bevel=0.01)
        p.cyl(0.060, 0.05, (0, y, 0), "ffffff", "glow", sides=12)
    for s in (1, -1):
        p.tube([(0.17 * s, 0.09, 0), (0.26 * s, 0.07, 0), (0.26 * s, -0.07, 0), (0.17 * s, -0.09, 0)], 0.016, "ff3a5a", "rubber", sides=6)
    m.save()


def cradle():
    """The stand that the core waits in."""
    m, p = one("cradle")
    p.cyl(0.62, 0.22, (0, 0.11, 0), "3b4452", "metal", sides=12, bevel=0.04)
    p.cyl(0.50, 0.05, (0, 0.235, 0), "ffffff", "glow", sides=12)
    p.cyl(0.40, 0.62, (0, 0.54, 0), "5b4a78", "plate", sides=10, top=0.24, bevel=0.03)
    p.cyl(0.27, 0.10, (0, 0.90, 0), "e8c23a", "metal", sides=12, bevel=0.02)
    p.cyl(0.15, 0.06, (0, 0.97, 0), "ffffff", "glow", sides=12)
    for i in range(4):
        a = TAU * i / 4 + TAU / 8
        c, s = math.cos(a), math.sin(a)
        p.tube([(c * 0.48, 0.22, s * 0.48), (c * 0.52, 0.80, s * 0.52), (c * 0.46, 1.30, s * 0.46), (c * 0.24, 1.72, s * 0.24)], 0.045, "8a93a3", "metal", sides=6, end=0.022)
        p.ball(0.045, (c * 0.24, 1.72, s * 0.24), "ffffff", "glow", detail=1)
    m.save()


def fallen_anchor():
    """What Anchor throws through the roof: it stands in the floor on its flukes."""
    m, p = one("fallen_anchor")
    p.box((0.20, 2.5, 0.20), (0, 1.35, 0), "4a5058", "metal", bevel=0.04)
    p.box((1.25, 0.18, 0.18), (0, 2.25, 0), "5e6670", "metal", bevel=0.04)
    p.ball(0.14, (0.62, 2.25, 0), "8a3a22", "metal", detail=1, mirror=True)
    p.ring(0.24, 0.06, (0, 2.82, 0), "5e6670", "metal", turn=(90, 0, 0), sides=14)
    p.ring(0.85, 0.13, (0, 0.95, 0), "5e6670", "metal", turn=(90, 0, 0), sides=20, sweep=180)
    for x in (-0.85, 0.85):
        p.cut([(-0.30, -0.05), (0.30, -0.05), (0.0, 0.55)], 0.26, (x, 0.95, 0), "8a3a22", "metal", axis="z", bevel=0.03)
    p.box((0.07, 1.5, 0.23), (0, 1.40, 0), "ffffff", "glow", bevel=0)
    for i in range(5):
        p.ring(0.12, 0.035, (0.10 + i * 0.05, 3.05 + i * 0.17, 0), "8a93a3", "metal", turn=(90 if i % 2 else 0, i * 30, 30), sides=8)
    m.save()


def van():
    """A small delivery van that used to hover. It lies on its pads, with its nose along x."""
    m, p = one("van")
    # The lower half, and a cabin that leans back.
    p.box((3.86, 0.62, 1.78), (0, 0.60, 0), "2a2d3a", "plate", bevel=0.09)
    p.box((3.72, 0.80, 1.70), (-0.05, 1.25, 0), "ffffff", "tint", bevel=0.10, top=(0.90, 0.90), slide=(-0.10, 0))
    p.box((1.9, 0.07, 1.2), (-0.65, 1.66, 0), "3a3f4e", "metal", bevel=0.02)
    for z in (-0.5, 0, 0.5):
        p.box((1.9, 0.05, 0.05), (-0.65, 1.71, z), "5e6670", "metal", bevel=0)
    # Glass all around the front, and a door that slides.
    p.box((0.05, 0.50, 1.36), (1.70, 1.28, 0), "0b1a28", "glass", turn=(0, 0, 11), bevel=0.02)
    for z in (-1, 1):
        p.box((0.72, 0.42, 0.04), (1.05, 1.32, z * 0.815), "0b1a28", "glass", turn=(z * -6, 0, 0), bevel=0.01)
        p.box((0.025, 1.05, 0.03), (0.52, 1.02, z * 0.875), "12141c", "rubber", bevel=0)
        p.box((0.025, 1.05, 0.03), (-0.85, 1.02, z * 0.875), "12141c", "rubber", bevel=0)
        p.box((0.22, 0.05, 0.05), (0.32, 0.98, z * 0.89), "aab4c4", "metal", bevel=0.01)
        p.box((2.9, 0.05, 0.03), (-0.1, 0.78, z * 0.90), "ffffff", "glow", bevel=0)
        # Pads instead of wheels.
        for x in (-1.32, 1.32):
            p.cyl(0.44, 0.22, (x, 0.13, z * 0.52), "1a1c26", "metal", sides=12, bevel=0.04)
            p.ring(0.36, 0.035, (x, 0.05, z * 0.52), "ffffff", "glow", sides=12)
            p.box((0.95, 0.20, 0.14), (x, 0.36, z * 0.84), "3a3f4e", "metal", bevel=0.05)
    # Lamps in front and behind.
    p.box((0.05, 0.10, 1.50), (1.94, 0.80, 0), "ffffff", "glow", bevel=0)
    p.box((0.06, 0.26, 1.10), (1.93, 0.52, 0), "15171b", "rubber", bevel=0.02)
    for k in range(5):
        p.box((0.05, 0.18, 0.04), (1.95, 0.52, -0.4 + k * 0.2), "5e6670", "metal", bevel=0)
    p.box((0.05, 0.30, 0.10), (-1.94, 0.80, 0.74), "ff2a3a", "lit", bevel=0, mirror=False)
    p.box((0.05, 0.30, 0.10), (-1.94, 0.80, -0.74), "ff2a3a", "lit", bevel=0)
    p.box((0.05, 0.62, 0.02), (-1.90, 1.16, 0), "12141c", "rubber", bevel=0)
    p.box((0.04, 0.16, 0.44), (-1.95, 0.52, 0), "f2d13a", "lit", bevel=0)
    # Rust, a patch, and tape.
    p.box((0.50, 0.32, 0.02), (-1.3, 0.62, 0.90), "7a3b1f", "metal", bevel=0)
    p.box((0.36, 0.26, 0.02), (-0.3, 0.55, -0.90), "8a93a3", "metal", bevel=0)
    m.save()


def barrier():
    """What the city puts where it does not want you."""
    m, p = one("barrier")
    p.box((1.9, 0.30, 0.62), (0, 0.15, 0), "6e7480", "plate", bevel=0.03)
    p.box((1.9, 0.72, 0.40), (0, 0.64, 0), "8a909c", "plate", bevel=0.03, top=(1, 0.62))
    for i in range(6):
        p.box((0.17, 0.20, 0.03), (-0.75 + i * 0.30, 0.60, 0.185), ["f2c21a", "15171b"][i % 2], "plain", turn=(-6, 0, 0), bevel=0)
        p.box((0.17, 0.20, 0.03), (-0.75 + i * 0.30, 0.60, -0.185), ["15171b", "f2c21a"][i % 2], "plain", turn=(6, 0, 0), bevel=0)
    p.box((1.7, 0.05, 0.10), (0, 1.02, 0), "ffffff", "glow", bevel=0)
    for x in (-0.72, 0.72):
        p.box((0.16, 0.10, 0.20), (x, 1.03, 0), "2a2d3a", "metal", bevel=0.02)
    m.save()


def scooter():
    """Left here with the key still in it."""
    m, p = one("scooter")
    p.box((1.25, 0.16, 0.34), (-0.02, 0.30, 0), "2a2d3a", "plate", bevel=0.05)
    p.box((0.74, 0.34, 0.36), (-0.42, 0.54, 0), "ffffff", "tint", bevel=0.07, top=(0.92, 0.86))
    p.box((0.70, 0.10, 0.32), (-0.44, 0.76, 0), "1c1210", "rubber", bevel=0.04)
    p.box((0.12, 0.66, 0.34), (0.56, 0.62, 0), "ffffff", "tint", turn=(0, 0, 14), bevel=0.04)
    p.cyl(0.035, 0.34, (0.42, 1.03, 0), "8a93a3", "metal", turn=(0, 0, 14), sides=6)
    p.cyl(0.028, 0.66, (0.38, 1.16, 0), "15171b", "rubber", turn=(90, 0, 0), sides=6)
    p.box((0.10, 0.14, 0.20), (0.47, 1.10, 0), "15171b", "rubber", bevel=0.03)
    p.box((0.03, 0.10, 0.16), (0.53, 1.10, 0), "ffffff", "glow", bevel=0)
    for x in (-0.56, 0.62):
        p.cyl(0.24, 0.15, (x, 0.12, 0), "1a1c26", "metal", sides=12, bevel=0.03)
        p.ring(0.20, 0.028, (x, 0.05, 0), "ffffff", "glow", sides=12)
    p.box((0.05, 0.10, 0.22), (-0.80, 0.58, 0), "ff2a3a", "lit", bevel=0)
    p.box((0.34, 0.26, 0.38), (-0.80, 0.98, 0), "c85a2a", "plate", bevel=0.03)
    m.save()


only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for name, make in list(globals().items()):
    if only and name not in only:
        continue
    if callable(make) and getattr(make, "__module__", "") == "__main__" and name not in ("one", "fish", "Model", "arc"):
        make()
if only:
    sys.exit()
fish("fish_orange", "ff7a2a", "fff0d8", "ffd23a", stripes=(-0.08, 0.06))
fish("fish_blue", "2a6af0", "9ad8ff", "f0e03a", size=(0.4, 1.0, 1.2))
fish("fish_silver", "8aa0b0", "e8f0f4", "5a7080", size=(0.4, 0.6, 1.9))
fish("fish_pink", "ff4a9c", "ffd0e8", "8a3ae0", size=(0.6, 0.9, 1.1))
