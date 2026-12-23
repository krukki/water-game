"""The guns, each with the hands that hold it.

The grip is at the origin and the muzzle points to -z. Pieces that move on their own:
slide (or pump, or bolt), mag, handR, handL. "muzzle" only marks where the flash goes.
"""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model

GLOVE, SKIN, CUFF, SLEEVE = "2a2f3a", "d99a72", "ded2b8", "d8d8d8"


def hand(m, body, name, pivot, side, turn_of_arm, wrap=0.026, reach=(0, 0, 0)):
    """A gloved hand around something at its pivot, with the forearm behind it.

    side is 1 for the right hand. turn_of_arm points the forearm away from the grip.
    """
    h = m.part(name, pivot, body)
    s = side
    # Palm on the outside, four fingers around the front, thumb on the other side.
    h.box((0.028, 0.085, 0.066), (wrap * s, -0.045, 0.012), GLOVE, "rubber", bevel=0.012)
    h.box((0.05, 0.05, 0.04), (wrap * 0.4 * s, -0.035, 0.044), GLOVE, "rubber", bevel=0.016)
    for i in range(4):
        y = -0.014 - i * 0.021
        long = [0.046, 0.05, 0.047, 0.04][i]
        h.box((0.022, 0.019, 0.034), (wrap * 0.92 * s, y, -0.032), GLOVE, "rubber", bevel=0.007, turn=(0, 14 * s, 0))
        h.box((long, 0.018, 0.021), (wrap * 0.05 * s, y, -0.046), SKIN if i == 0 else GLOVE, "plain" if i == 0 else "rubber", bevel=0.007)
        h.box((0.019, 0.017, 0.028), (-wrap * 0.95 * s, y, -0.032), SKIN, "plain", bevel=0.006, turn=(0, -12 * s, 0))
    h.box((0.022, 0.024, 0.05), (-wrap * 0.9 * s, 0.004, 0.008), GLOVE, "rubber", bevel=0.009, turn=(14, 8 * s, 0))
    h.box((0.019, 0.021, 0.036), (-wrap * 0.98 * s, 0.012, -0.03), SKIN, "plain", bevel=0.008, turn=(6, -6 * s, 0))
    # The forearm: a wrist, a cuff, and a jacket sleeve with something strapped to it.
    a, b = math.radians(turn_of_arm[0]), math.radians(turn_of_arm[1])
    way = (math.sin(b) * math.cos(a), -math.sin(a), math.cos(b) * math.cos(a))
    start = (wrap * 0.55 * s, -0.05, 0.045)
    at = lambda d: tuple(start[k] + way[k] * d for k in range(3))
    h.tube([at(0), at(0.05)], 0.031, GLOVE, "rubber", sides=8, end=0.034)
    h.tube([at(0.045), at(0.075)], 0.041, CUFF, "cloth", sides=9, end=0.043)
    h.tube([at(0.07), at(0.20), at(0.42)], 0.044, SLEEVE, "tint", sides=9, end=0.062)
    c = at(0.125)
    h.box((0.075, 0.03, 0.06), (c[0], c[1] + 0.046, c[2]), "4a525e", "plate", bevel=0.008, turn=(turn_of_arm[0], turn_of_arm[1], 0))
    h.box((0.05, 0.006, 0.04), (c[0], c[1] + 0.063, c[2]), "ffffff", "glow", bevel=0, turn=(turn_of_arm[0], turn_of_arm[1], 0))
    return h


def muzzle(m, body, at):
    p = m.part("muzzle", at, body)
    p.box((0.004, 0.004, 0.004), (0, 0, 0.004), "15171b", "metal", bevel=0)


def glock():
    m = Model("glock")
    b = m.part("body", (0, 0, 0))
    b.cut([(-0.012, 0.012), (0.034, 0.012), (0.062, -0.105), (0.012, -0.112)], 0.031, (0, 0, 0), "20242e", "rubber", bevel=0.004)
    for i in range(6):
        b.box((0.034, 0.004, 0.036), (0, -0.018 - i * 0.014, 0.018 + i * 0.0036), "2e3440", "rubber", bevel=0)
    b.box((0.031, 0.026, 0.178), (0, 0.021, -0.066), "20242e", "plate", bevel=0.004)
    b.box((0.022, 0.010, 0.055), (0, 0.004, -0.122), "3c4352", "metal", bevel=0.001)
    b.tube([(0, 0.006, -0.082), (0, -0.026, -0.078), (0, -0.032, -0.05), (0, -0.028, -0.014)], 0.0048, "20242e", "plate", sides=6)
    b.box((0.007, 0.024, 0.007), (0, -0.009, -0.044), "ff7a1a", "plain", turn=(-14, 0, 0), bevel=0.002)
    b.cyl(0.0075, 0.10, (0, 0.044, -0.10), "e8c23a", "metal", turn=(90, 0, 0), sides=10)
    s = m.part("slide", (0, 0.046, -0.066), b)
    s.box((0.032, 0.036, 0.19), (0, 0, 0), "b6f23a", "metal", bevel=0.005, top=(0.86, 1))
    for i in range(6):
        s.box((0.0335, 0.028, 0.004), (0, -0.002, 0.058 + i * 0.0068), "3a5a12", "metal", bevel=0)
    s.box((0.018, 0.022, 0.045), (0.009, 0.008, -0.004), "15171b", "metal", bevel=0.001)
    s.cyl(0.0095, 0.006, (0, 0.001, -0.095), "15171b", "rubber", turn=(90, 0, 0), sides=10)
    s.box((0.006, 0.009, 0.007), (0, 0.022, -0.084), "ff3ad0", "lit", bevel=0)
    s.box((0.006, 0.009, 0.007), (0.008, 0.022, 0.086), "3affc0", "lit", bevel=0, mirror=True)
    g = m.part("mag", (0, -0.108, 0.037), b)
    g.box((0.034, 0.014, 0.056), (0, 0, 0), "ff7a1a", "plain", bevel=0.004, turn=(-3, 0, 0))
    g.box((0.021, 0.095, 0.034), (0, 0.05, -0.012), "8a93a3", "metal", bevel=0.002, turn=(13, 0, 0))
    muzzle(m, b, (0, 0.047, -0.175))
    hand(m, b, "handR", (0, -0.012, 0.024), 1, (32, 9), wrap=0.024)
    hand(m, b, "handL", (-0.012, -0.032, 0.006), -1, (28, -34), wrap=0.042)
    m.save()


def deagle():
    m = Model("deagle")
    b = m.part("body", (0, 0, 0))
    b.cut([(-0.016, 0.016), (0.044, 0.016), (0.07, -0.115), (0.012, -0.122)], 0.036, (0, 0, 0), "5a1030", "wood", bevel=0.006)
    b.cyl(0.013, 0.039, (0, -0.052, 0.03), "f2c53a", "metal", turn=(0, 0, 90), sides=8)
    b.box((0.036, 0.034, 0.25), (0, 0.030, -0.092), "f2c53a", "metal", bevel=0.005)
    b.tube([(0, 0.012, -0.098), (0, -0.028, -0.095), (0, -0.036, -0.06), (0, -0.03, -0.014)], 0.006, "f2c53a", "metal", sides=6)
    b.box((0.009, 0.028, 0.008), (0, -0.008, -0.052), "15171b", "metal", turn=(-14, 0, 0), bevel=0.002)
    # A heavy triangular barrel with a rail of holes on top.
    b.box((0.040, 0.046, 0.18), (0, 0.068, -0.145), "fff0c0", "metal", bevel=0.005, top=(0.45, 1))
    for i in range(5):
        b.box((0.012, 0.004, 0.014), (0, 0.092, -0.085 - i * 0.027), "15171b", "rubber", bevel=0)
    b.cyl(0.0125, 0.006, (0, 0.066, -0.236), "15171b", "rubber", turn=(90, 0, 0), sides=12)
    b.box((0.007, 0.014, 0.012), (0, 0.098, -0.222), "ff3a3a", "lit", bevel=0)
    s = m.part("slide", (0, 0.066, 0.0), b)
    s.box((0.042, 0.050, 0.115), (0, 0, 0), "f2c53a", "metal", bevel=0.005, top=(0.62, 1))
    for i in range(7):
        s.box((0.0435, 0.036, 0.004), (0, -0.004, 0.016 + i * 0.0068), "7a4a10", "metal", bevel=0)
    s.box((0.006, 0.012, 0.008), (0.009, 0.029, 0.048), "3affff", "lit", bevel=0, mirror=True)
    s.box((0.046, 0.011, 0.018), (0, 0.004, -0.008), "7a4a10", "metal", bevel=0.002)
    b.box((0.013, 0.024, 0.012), (0, 0.062, 0.066), "7a4a10", "metal", turn=(28, 0, 0), bevel=0.003)
    g = m.part("mag", (0, -0.118, 0.042), b)
    g.box((0.039, 0.014, 0.064), (0, 0, 0), "f2c53a", "metal", bevel=0.004)
    g.box((0.025, 0.10, 0.042), (0, 0.052, -0.012), "8a93a3", "metal", bevel=0.002, turn=(12, 0, 0))
    muzzle(m, b, (0, 0.066, -0.26))
    hand(m, b, "handR", (0, -0.014, 0.03), 1, (32, 9), wrap=0.027)
    hand(m, b, "handL", (-0.012, -0.034, 0.01), -1, (28, -34), wrap=0.045)
    m.save()


def shotgun():
    m = Model("shotgun")
    b = m.part("body", (0, 0, 0))
    b.box((0.052, 0.082, 0.24), (0, 0.038, -0.10), "c21a3a", "metal", bevel=0.010)
    b.box((0.054, 0.022, 0.20), (0, 0.046, -0.10), "6a1fa0", "plate", bevel=0.004)
    b.cut([(-0.012, 0.006), (0.045, 0.012), (0.075, -0.10), (0.024, -0.112)], 0.038, (0, 0, 0), "6a1fa0", "rubber", bevel=0.008)
    b.cut([(0.0, 0.07), (0.30, 0.03), (0.31, -0.085), (0.24, -0.09), (0.05, 0.005)], 0.040, (0, 0, 0.02), "c21a3a", "wood", bevel=0.010)
    b.box((0.044, 0.13, 0.024), (0, -0.026, 0.34), "15171b", "rubber", bevel=0.007, turn=(-3, 0, 0))
    b.tube([(0, 0.0, -0.10), (0, -0.036, -0.095), (0, -0.040, -0.05), (0, -0.03, -0.012)], 0.006, "15171b", "metal", sides=6)
    b.box((0.009, 0.03, 0.008), (0, -0.012, -0.052), "f2c53a", "metal", turn=(-14, 0, 0), bevel=0.002)
    # Two fat tubes over each other, and a wide mouth.
    b.cyl(0.021, 0.50, (0, 0.062, -0.46), "3c4352", "metal", turn=(90, 0, 0), sides=14)
    b.cyl(0.018, 0.42, (0, 0.018, -0.42), "8a93a3", "metal", turn=(90, 0, 0), sides=12)
    b.cyl(0.022, 0.03, (0, 0.018, -0.635), "f2c53a", "metal", turn=(90, 0, 0), sides=12)
    b.cyl(0.028, 0.07, (0, 0.062, -0.715), "c21a3a", "metal", turn=(90, 0, 0), sides=14, top=0.034)
    b.cyl(0.0205, 0.004, (0, 0.062, -0.752), "0a0a0c", "rubber", turn=(90, 0, 0), sides=14)
    b.box((0.05, 0.02, 0.03), (0, 0.042, -0.60), "c21a3a", "metal", bevel=0.004)
    b.box((0.012, 0.006, 0.44), (0, 0.086, -0.44), "15171b", "metal", bevel=0)
    b.ball(0.006, (0, 0.094, -0.69), "3aff6a", "lit", detail=1)
    # Spare shells on the side.
    for i in range(5):
        b.cyl(0.0105, 0.052, (-0.036, 0.040, -0.03 - i * 0.028), ["ffd23a", "3affc0"][i % 2], "plain", sides=8)
        b.cyl(0.0112, 0.013, (-0.036, 0.013, -0.03 - i * 0.028), "f2c53a", "metal", sides=8)
    b.box((0.005, 0.030, 0.07), (0.0275, 0.050, -0.10), "15171b", "rubber", bevel=0)
    s = m.part("slide", (0, 0.012, -0.36), b)
    s.box((0.060, 0.056, 0.17), (0, 0, 0), "6a1fa0", "wood", bevel=0.014)
    for i in range(6):
        s.box((0.064, 0.060, 0.010), (0, 0, -0.065 + i * 0.026), "8a3ac8", "wood", bevel=0.006)
    s.box((0.006, 0.008, 0.18), (0.024, 0.01, 0.16), "8a93a3", "metal", bevel=0, mirror=True)
    g = m.part("mag", (0, -0.012, -0.12), b)
    g.cyl(0.0105, 0.055, (0, 0, 0), "ffd23a", "plain", turn=(90, 0, 0), sides=8)
    g.cyl(0.0112, 0.014, (0, 0, 0.024), "f2c53a", "metal", turn=(90, 0, 0), sides=8)
    muzzle(m, b, (0, 0.062, -0.77))
    hand(m, b, "handR", (0, -0.012, 0.03), 1, (26, 9), wrap=0.028)
    hand(m, b, "handL", (0, 0.0, -0.345), -1, (20, -24), wrap=0.040)
    m.save()


def ak47():
    m = Model("ak47")
    b = m.part("body", (0, 0, 0))
    wood = "d9691a"
    b.box((0.042, 0.062, 0.27), (0, 0.030, -0.095), "2e3440", "metal", bevel=0.005)
    b.box((0.038, 0.024, 0.24), (0, 0.068, -0.085), "46506a", "metal", bevel=0.009, top=(0.7, 1))
    b.cut([(-0.004, 0.0), (0.038, 0.0), (0.072, -0.10), (0.032, -0.108)], 0.032, (0, 0, 0), wood, "wood", bevel=0.007)
    b.cut([(0.03, 0.052), (0.30, 0.018), (0.30, -0.10), (0.262, -0.10), (0.05, 0.0)], 0.034, (0, 0, 0.01), wood, "wood", bevel=0.008)
    b.box((0.036, 0.122, 0.010), (0, -0.040, 0.314), "2e3440", "metal", bevel=0.002)
    b.tube([(0, 0.0, -0.075), (0, -0.034, -0.07), (0, -0.038, -0.03), (0, -0.026, 0.004)], 0.005, "2e3440", "metal", sides=6)
    b.box((0.008, 0.026, 0.007), (0, -0.012, -0.03), "ff3ad0", "plain", turn=(-14, 0, 0), bevel=0.002)
    # Wooden handguard above and below, gas tube, barrel.
    b.box((0.048, 0.042, 0.17), (0, 0.022, -0.315), wood, "wood", bevel=0.011)
    b.box((0.036, 0.028, 0.14), (0, 0.066, -0.31), wood, "wood", bevel=0.010)
    b.box((0.052, 0.012, 0.03), (0, 0.022, -0.30), "2e3440", "metal", bevel=0)
    b.cyl(0.0105, 0.10, (0, 0.068, -0.43), "46506a", "metal", turn=(90, 0, 0), sides=10)
    b.cyl(0.0105, 0.33, (0, 0.036, -0.55), "2e3440", "metal", turn=(90, 0, 0), sides=10)
    b.cyl(0.015, 0.05, (0, 0.036, -0.715), "46506a", "metal", turn=(90, 0, 0), sides=8, top=0.012)
    b.box((0.022, 0.05, 0.022), (0, 0.056, -0.47), "2e3440", "metal", bevel=0.003)
    b.box((0.016, 0.055, 0.018), (0, 0.066, -0.64), "2e3440", "metal", bevel=0.002)
    b.box((0.004, 0.030, 0.004), (0, 0.10, -0.64), "3aff6a", "lit", bevel=0)
    b.box((0.022, 0.018, 0.05), (0, 0.086, -0.205), "2e3440", "metal", bevel=0.003)
    b.box((0.004, 0.034, 0.10), (0.023, 0.036, -0.02), "46506a", "metal", bevel=0.001, turn=(-6, 0, 0))
    s = m.part("slide", (0.022, 0.058, -0.10), b)
    s.box((0.034, 0.011, 0.012), (0.014, 0, 0), "b9c4cc", "metal", bevel=0.003)
    s.box((0.005, 0.018, 0.09), (0, 0, 0.012), "b9c4cc", "metal", bevel=0.001)
    # The banana magazine, in pieces that curve forward, with somebody's sticker on it.
    g = m.part("mag", (0, -0.002, -0.125), b)
    y, z = -0.02, 0.0
    for i in range(6):
        g.box((0.026, 0.040, 0.058), (0, y, z), ["b0202a", "c22a34"][i % 2], "metal", bevel=0.004, turn=(8 + i * 6, 0, 0))
        y -= 0.030 * math.cos(math.radians(8 + i * 6))
        z -= 0.030 * math.sin(math.radians(8 + i * 6))
    g.ball(0.016, (0.010, -0.075, -0.022), "ffe03a", "plain", size=(0.4, 1, 1), detail=1, mirror=True)
    g.box((0.004, 0.005, 0.005), (0.0165, -0.071, -0.028), "15171b", "plain", bevel=0, mirror=True)
    g.box((0.004, 0.005, 0.005), (0.0165, -0.071, -0.017), "15171b", "plain", bevel=0, mirror=True)
    muzzle(m, b, (0, 0.036, -0.75))
    hand(m, b, "handR", (0, -0.014, 0.026), 1, (26, 9), wrap=0.025)
    hand(m, b, "handL", (0, 0.004, -0.315), -1, (20, -24), wrap=0.034)
    m.save()



def harpoon():
    """A spear gun from a dive shop: a long rail, rubber bands, and a gas bottle."""
    m = Model("harpoon")
    b = m.part("body", (0, 0, 0))
    b.box((0.042, 0.060, 0.26), (0, 0.030, -0.08), "15a0a8", "metal", bevel=0.010)
    b.box((0.044, 0.018, 0.20), (0, 0.030, -0.08), "ffd23a", "plate", bevel=0.003)
    b.cut([(-0.010, 0.006), (0.038, 0.008), (0.070, -0.100), (0.026, -0.110)], 0.034, (0, 0, 0), "20242e", "rubber", bevel=0.007)
    for i in range(5):
        b.box((0.037, 0.004, 0.038), (0, -0.020 - i * 0.016, 0.022 + i * 0.004), "ff7a1a", "rubber", bevel=0)
    b.tube([(0, 0.0, -0.085), (0, -0.036, -0.08), (0, -0.040, -0.04), (0, -0.028, -0.008)], 0.0055, "20242e", "metal", sides=6)
    b.box((0.008, 0.028, 0.008), (0, -0.012, -0.045), "ff3ad0", "plain", turn=(-14, 0, 0), bevel=0.002)
    # A skeleton stock.
    b.tube([(0, 0.045, 0.04), (0, 0.035, 0.22), (0, -0.055, 0.24), (0, -0.030, 0.06)], 0.009, "8a93a3", "metal", sides=8)
    b.box((0.034, 0.12, 0.018), (0, -0.010, 0.245), "ff7a1a", "rubber", bevel=0.007)
    # The rail, with a prong at the mouth where the bands are tied.
    b.box((0.026, 0.026, 0.52), (0, 0.040, -0.45), "15a0a8", "metal", bevel=0.005)
    b.box((0.012, 0.007, 0.50), (0, 0.055, -0.45), "20242e", "rubber", bevel=0)
    b.box((0.105, 0.024, 0.028), (0, 0.040, -0.690), "ffd23a", "metal", bevel=0.008)
    b.ring(0.022, 0.007, (0, 0.066, -0.700), "ffd23a", "metal", sides=12)
    for s in (1, -1):
        b.tube([(0.050 * s, 0.044, -0.69), (0.030 * s, 0.056, -0.45), (0.010 * s, 0.062, -0.22)], 0.0075, "ff7a1a", "rubber", sides=6)
        b.box((0.005, 0.012, 0.16), (0.024 * s, 0.030, -0.09), "ffffff", "glow", bevel=0)
    b.box((0.016, 0.040, 0.012), (0, 0.082, -0.16), "20242e", "metal", bevel=0.002)
    b.ring(0.013, 0.003, (0, 0.108, -0.16), "20242e", "metal", turn=(90, 0, 0), sides=12)
    b.ball(0.0045, (0, 0.108, -0.660), "3aff6a", "lit", detail=1)
    b.box((0.004, 0.036, 0.004), (0, 0.090, -0.660), "20242e", "metal", bevel=0)
    # A reel of line under the rail.
    b.cyl(0.040, 0.030, (0, 0.000, -0.235), "20242e", "metal", turn=(0, 0, 90), sides=14)
    b.cyl(0.032, 0.036, (0, 0.000, -0.235), "9af0ff", "cloth", turn=(0, 0, 90), sides=14)
    b.cyl(0.010, 0.050, (0, 0.000, -0.235), "ffd23a", "metal", turn=(0, 0, 90), sides=8)
    # The harpoon itself.
    s = m.part("slide", (0, 0.064, -0.30), b)
    s.cyl(0.0065, 0.62, (0, 0, -0.14), "dfe8ee", "metal", turn=(90, 0, 0), sides=8)
    s.cyl(0.016, 0.085, (0, 0, -0.490), "dfe8ee", "metal", turn=(-90, 0, 0), sides=6, top=0.001)
    for side in (1, -1):
        s.box((0.005, 0.007, 0.060), (0.015 * side, 0, -0.435), "ffffff", "glow", turn=(0, 24 * side, 0), bevel=0)
        s.box((0.022, 0.003, 0.045), (0.010 * side, 0, 0.145), "ff3ad0", "plain", bevel=0)
    # A gas bottle that you change with every reload.
    g = m.part("mag", (0, -0.030, -0.125), b)
    g.cyl(0.021, 0.100, (0, -0.040, 0), "ffd23a", "metal", sides=12, bevel=0.006)
    g.cyl(0.012, 0.022, (0, 0.018, 0), "8a93a3", "metal", sides=10)
    g.ring(0.0212, 0.003, (0, -0.040, 0), "ff3a3a", "plain", sides=14)
    muzzle(m, b, (0, 0.064, -0.80))
    hand(m, b, "handR", (0, -0.012, 0.026), 1, (26, 9), wrap=0.026)
    hand(m, b, "handL", (0, 0.010, -0.390), -1, (20, -24), wrap=0.030)
    m.save()


def launcher():
    """A pump-action grenade launcher, as wide as your arm."""
    m = Model("launcher")
    b = m.part("body", (0, 0, 0))
    b.box((0.066, 0.090, 0.22), (0, 0.040, -0.09), "4a8a3a", "metal", bevel=0.014)
    b.box((0.068, 0.020, 0.16), (0, 0.058, -0.09), "ffb02a", "plate", bevel=0.003)
    b.cut([(-0.012, 0.004), (0.044, 0.010), (0.076, -0.100), (0.026, -0.112)], 0.038, (0, 0, 0), "20242e", "rubber", bevel=0.008)
    b.cut([(0.0, 0.074), (0.27, 0.036), (0.28, -0.085), (0.215, -0.09), (0.05, 0.004)], 0.046, (0, 0, 0.01), "3a2a5a", "wood", bevel=0.010)
    b.box((0.050, 0.130, 0.024), (0, -0.024, 0.298), "20242e", "rubber", bevel=0.007, turn=(-3, 0, 0))
    b.tube([(0, 0.0, -0.10), (0, -0.036, -0.095), (0, -0.040, -0.05), (0, -0.03, -0.012)], 0.006, "20242e", "metal", sides=6)
    b.box((0.009, 0.03, 0.008), (0, -0.012, -0.052), "ff3a3a", "metal", turn=(-14, 0, 0), bevel=0.002)
    # One very wide barrel over the tube with the grenades.
    b.cyl(0.040, 0.34, (0, 0.066, -0.36), "4a8a3a", "metal", turn=(90, 0, 0), sides=16)
    b.cyl(0.046, 0.045, (0, 0.066, -0.535), "ffb02a", "metal", turn=(90, 0, 0), sides=16)
    b.cyl(0.033, 0.006, (0, 0.066, -0.559), "0a0a0c", "rubber", turn=(90, 0, 0), sides=16)
    b.cyl(0.027, 0.32, (0, -0.002, -0.35), "8a93a3", "metal", turn=(90, 0, 0), sides=12)
    b.cyl(0.031, 0.03, (0, -0.002, -0.515), "ffb02a", "metal", turn=(90, 0, 0), sides=12)
    for z in (-0.25, -0.44):
        b.ring(0.041, 0.005, (0, 0.066, z), "20242e", "metal", turn=(90, 0, 0), sides=16)
    b.box((0.008, 0.012, 0.18), (0.044, 0.066, -0.36), "ffffff", "glow", bevel=0, mirror=True)
    b.box((0.010, 0.034, 0.008), (0, 0.120, -0.500), "20242e", "metal", bevel=0.001)
    b.ball(0.006, (0, 0.140, -0.500), "ff3a3a", "lit", detail=1)
    b.box((0.036, 0.040, 0.006), (0, 0.112, -0.040), "20242e", "metal", bevel=0.002)
    b.box((0.010, 0.022, 0.008), (0, 0.128, -0.040), "3affc0", "lit", bevel=0)
    # Somebody painted teeth on it.
    for side in (1, -1):
        for i in range(4):
            b.cut([(-0.010, 0.012), (0.010, 0.012), (0.0, -0.012)], 0.004, (0.0345 * side, 0.020, -0.03 - i * 0.022), "fff6d8", "plain", bevel=0)
    s = m.part("slide", (0, -0.002, -0.32), b)
    s.cyl(0.040, 0.15, (0, 0, 0), "3a2a5a", "wood", turn=(90, 0, 0), sides=12, bevel=0.008)
    for i in range(5):
        s.ring(0.040, 0.005, (0, 0, -0.052 + i * 0.026), "5a3a90", "wood", turn=(90, 0, 0), sides=12)
    s.box((0.006, 0.008, 0.16), (0.030, 0.010, 0.13), "8a93a3", "metal", bevel=0, mirror=True)
    g = m.part("mag", (0, -0.026, -0.12), b)
    g.cyl(0.019, 0.050, (0, 0, 0.006), "ffd23a", "metal", turn=(90, 0, 0), sides=10)
    g.ball(0.019, (0, 0, -0.022), "ff5a2a", "plain", detail=2)
    muzzle(m, b, (0, 0.066, -0.585))
    hand(m, b, "handR", (0, -0.012, 0.03), 1, (26, 9), wrap=0.029)
    hand(m, b, "handL", (0, -0.012, -0.305), -1, (20, -24), wrap=0.046)
    m.save()


def core_hand():
    """Your left hand under the core that you carry. The core itself is a thing of its own."""
    m = Model("core_hand")
    b = m.part("body", (0, 0, 0))
    b.box((0.05, 0.02, 0.05), (0, 0.0, 0), "20242e", "rubber", bevel=0.004)
    hand(m, b, "handL", (0, -0.02, 0.01), -1, (20, -24), wrap=0.046)
    m.save()


only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for make in (glock, deagle, shotgun, ak47, harpoon, launcher, core_hand):
    if not only or make.__name__ in only:
        make()
