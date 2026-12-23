"""Small sea creatures for the aquarium and the canals. They look towards -z."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model


def eyes(part, x, y, z, size=0.03):
    part.ball(size, (x, y, z), "fff6d8", "plain", detail=1, mirror=True)
    part.ball(size * 0.55, (x * 1.12, y, z - size * 0.7), "15171b", "plain", detail=1, mirror=True)


def squid():
    m = Model("lamp_squid")
    b = m.part("body", (0, 0.35, 0))
    b.ball(0.15, (0, 0.10, 0), "ff5a8a", "plain", size=(0.9, 1.5, 0.9))
    b.ball(0.10, (0, 0.14, 0), "ffffff", "glow", size=(1, 1.7, 1.6), detail=1)
    b.cut([(0, 0.12), (0.22, 0.0), (0, -0.05)], 0.02, (0.02, 0.24, 0), "ff8ab0", "plain", axis="z", mirror=True)
    eyes(b, 0.09, 0.0, -0.10, 0.045)
    t = m.part("tail", (0, -0.08, 0), b)
    for i in range(8):
        a = i * math.pi / 4
        x, z = math.cos(a) * 0.07, math.sin(a) * 0.07
        t.tube([(x, 0, z), (x * 2.1, -0.12, z * 2.1), (x * 1.6, -0.26, z * 1.6)], 0.018, "e03a70", "plain", end=0.006)
    m.save()


def crab():
    m = Model("coin_crab")
    b = m.part("body", (0, 0.16, 0))
    b.ball(0.20, (0, 0, 0), "ff8a1a", "plate", size=(1.25, 0.55, 0.9))
    b.cyl(0.13, 0.03, (0, 0.115, 0.01), "ffffff", "glow", sides=14)
    b.box((0.03, 0.012, 0.13), (0, 0.135, 0.01), "a05a00", "metal", bevel=0)
    eyes(b, 0.07, 0.17, -0.14, 0.035)
    b.tube([(0.07, 0.06, -0.13), (0.07, 0.15, -0.14)], 0.012, "ff8a1a", mirror=True)
    for i in range(3):
        z = -0.05 + i * 0.09
        b.tube([(0.20, 0, z), (0.34, 0.06, z * 1.4), (0.40, -0.15, z * 1.7)], 0.02, "d9601a", "plate", mirror=True, end=0.008)
    b.tube([(0.19, 0.0, -0.10), (0.30, 0.04, -0.22), (0.22, 0.05, -0.30)], 0.028, "d9601a", "plate", mirror=True)
    b.ball(0.075, (0.19, 0.06, -0.35), "ff5a1a", "plate", size=(0.8, 0.6, 1.2), mirror=True)
    m.save()


def shrimp():
    m = Model("volt_shrimp")
    b = m.part("body", (0, 0.22, 0))
    for i in range(7):
        a = i * 0.33
        b.ball(0.105 - i * 0.009, (0, 0.04 - (1 - math.cos(a)) * 0.16, -0.16 + math.sin(a) * 0.30), ["3ab0ff", "ff5ad0"][i % 2], "plate", size=(0.8, 1, 0.7))
        b.tube([(0.03, -0.02 - (1 - math.cos(a)) * 0.16, -0.16 + math.sin(a) * 0.30), (0.07, -0.16 - (1 - math.cos(a)) * 0.1, -0.18 + math.sin(a) * 0.30)], 0.009, "ff5ad0", "plain", mirror=True)
    b.box((0.02, 0.10, 0.26), (0, 0.12, -0.06), "ffffff", "glow", turn=(-14, 0, 0), bevel=0)
    eyes(b, 0.06, 0.09, -0.24, 0.032)
    b.tube([(0.03, 0.08, -0.24), (0.10, 0.26, -0.36), (0.20, 0.22, -0.52)], 0.007, "ffffff", "glow", mirror=True)
    t = m.part("tail", (0, -0.18, 0.09), b)
    t.cut([(0, 0), (0.14, 0.10), (0.06, 0.16), (-0.06, 0.16), (-0.14, 0.10)], 0.02, (0, 0, 0), "3ab0ff", "plain", turn=(-60, 0, 0), axis="z")
    m.save()


def ray():
    m = Model("dart_ray")
    b = m.part("body", (0, 0.30, 0))
    b.ball(0.16, (0, 0, 0), "3adf8a", "plate", size=(0.9, 0.45, 1.5))
    b.cut([(0, -0.24), (0.34, 0.02), (0.10, 0.20), (0, 0.24)], 0.03, (0.03, 0, 0), "20a86a", "plate", turn=(-90, 0, 0), axis="z", mirror=True)
    for z in (-0.10, 0.02, 0.14):
        b.ball(0.03, (0.11, 0.06, z), "ffffff", "glow", size=(1, 0.4, 1), detail=1, mirror=True)
    eyes(b, 0.07, 0.08, -0.18, 0.032)
    t = m.part("tail", (0, 0, 0.22), b)
    t.tube([(0, 0, 0), (0, 0.02, 0.2), (0, 0, 0.42)], 0.022, "20a86a", "plain", end=0.004)
    m.save()


def eel():
    m = Model("blackwater_eel")
    b = m.part("body", (0, 0.30, 0))
    points = [(math.sin(i * 0.9) * 0.10, math.cos(i * 0.7) * 0.03, -0.36 + i * 0.10) for i in range(8)]
    b.tube(points, 0.075, "2a1a4a", "plate", sides=9, end=0.04)
    b.ball(0.10, (0, 0.03, -0.38), "3a2468", "plate", size=(0.9, 0.85, 1.4))
    b.box((0.13, 0.02, 0.10), (0, -0.02, -0.47), "e8e0d0", "plain", bevel=0.004)
    eyes(b, 0.06, 0.09, -0.44, 0.034)
    for i in range(1, 7):
        x, y, z = points[i]
        b.ball(0.026, (x, y + 0.075, z), "ffffff", "glow", detail=1)
    t = m.part("tail", points[-1], b)
    t.tube([(0, 0, 0), (0.05, 0, 0.12), (-0.02, 0, 0.26)], 0.04, "2a1a4a", "plate", end=0.004)
    m.save()


squid()
crab()
shrimp()
ray()
eel()
