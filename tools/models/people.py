"""Everyone who walks, floats or shoots. The game bends the joints, so every limb is its own piece."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import Model


class Person(Model):
    """The joints every person shares. Right is +x, and they look towards -z."""

    def __init__(self, name, wide=1.0):
        super().__init__(name)
        w = wide
        self.hips = self.part("hips", (0, 0.95, 0))
        self.torso = self.part("torso", (0, 0.08, 0), self.hips)
        self.head = self.part("head", (0, 0.465, 0), self.torso)
        self.arms, self.fores, self.hands, self.legs, self.shins, self.feet = [], [], [], [], [], []
        for side, mark in ((1, "R"), (-1, "L")):
            arm = self.part("arm" + mark, (0.27 * w * side, 0.40, 0), self.torso)
            fore = self.part("fore" + mark, (0, -0.28, 0), arm)
            hand = self.part("hand" + mark, (0, -0.26, 0), fore)
            leg = self.part("leg" + mark, (0.12 * w * side, -0.04, 0), self.hips)
            shin = self.part("shin" + mark, (0, -0.42, 0), leg)
            foot = self.part("foot" + mark, (0, -0.41, 0), shin)
            for group, one in zip((self.arms, self.fores, self.hands, self.legs, self.shins, self.feet), (arm, fore, hand, leg, shin, foot)):
                group.append(one)

    def limbs(self, sleeve, glove, trousers, boot, pad=None, thick=1.0, cloth="cloth"):
        t = thick
        for i, side in ((0, 1), (1, -1)):
            self.arms[i].box((0.14 * t, 0.30, 0.15 * t), (0, -0.13, 0), sleeve, cloth, bevel=0.03, top=(1.12, 1.1))
            self.arms[i].ball(0.085 * t, (0, -0.28, 0), glove, "rubber", detail=1)
            self.fores[i].box((0.13 * t, 0.25, 0.14 * t), (0, -0.13, 0), sleeve, cloth, bevel=0.03, top=(0.9, 0.92))
            self.fores[i].cyl(0.075 * t, 0.07, (0, -0.225, 0), glove, "rubber", sides=8, bevel=0.01)
            self.hands[i].box((0.095 * t, 0.11, 0.12 * t), (0, -0.045, 0), glove, "rubber", bevel=0.025)
            self.hands[i].box((0.09 * t, 0.07, 0.05), (0, -0.10, -0.035), glove, "rubber", bevel=0.018, turn=(25, 0, 0))
            self.hands[i].box((0.035, 0.07, 0.04), (-0.055 * side * t, -0.05, -0.05), glove, "rubber", bevel=0.012, turn=(30, 0, 0))
            self.legs[i].box((0.18 * t, 0.42, 0.21 * t), (0, -0.19, 0), trousers, cloth, bevel=0.04, top=(1.1, 1.1))
            # A knee, so that nothing opens when the leg bends.
            self.shins[i].ball(0.10 * t, (0, 0.0, 0.0), trousers, cloth, detail=1)
            self.shins[i].box((0.15 * t, 0.36, 0.17 * t), (0, -0.19, 0.01), trousers, cloth, bevel=0.035, top=(1.05, 1.05))
            self.shins[i].cyl(0.10 * t, 0.16, (0, -0.33, 0.01), boot, "rubber", sides=8, bevel=0.015, top=0.115 * t)
            self.feet[i].box((0.15 * t, 0.10, 0.30 * t), (0, -0.02, -0.05), boot, "rubber", bevel=0.03, top=(0.85, 0.75), slide=(0, 0.03))
            self.feet[i].box((0.16 * t, 0.035, 0.32 * t), (0, -0.062, -0.05), "15171b", "rubber", bevel=0.008)
            if pad:
                self.legs[i].box((0.05, 0.22, 0.17 * t), (0.10 * t * side, -0.17, 0), pad, "plate", bevel=0.015)
                self.shins[i].box((0.12 * t, 0.13, 0.05), (0, 0.0, -0.09 * t), pad, "plate", bevel=0.02, turn=(-8, 0, 0))
                self.fores[i].box((0.05, 0.19, 0.13 * t), (0.065 * t * side, -0.12, 0), pad, "plate", bevel=0.015)


def rifle(part, at, metal, dark, glow=True):
    """A stubby gun that points forward out of a hand."""
    x, y, z = at
    part.box((0.07, 0.11, 0.42), (x, y, z - 0.12), metal, "plate", bevel=0.012)
    part.box((0.05, 0.17, 0.08), (x, y - 0.12, z - 0.20), dark, "metal", turn=(12, 0, 0))
    part.box((0.055, 0.10, 0.24), (x, y - 0.01, z + 0.18), dark, "metal", top=(1, 0.8))
    part.cyl(0.022, 0.30, (x, y + 0.015, z - 0.46), dark, "metal", turn=(90, 0, 0), sides=8)
    part.cyl(0.036, 0.09, (x, y + 0.015, z - 0.60), metal, "metal", turn=(90, 0, 0), sides=8)
    part.box((0.03, 0.045, 0.16), (x, y + 0.08, z - 0.08), dark, "metal")
    if glow:
        part.box((0.076, 0.022, 0.22), (x, y + 0.02, z - 0.14), "ffffff", "glow", bevel=0)


def diver():
    """Your friends, your crew and whoever sits in a cage: a patched wetsuit, a heavy jacket and a round visor."""
    m = Person("diver")
    m.limbs("33475c", "23272e", "2b3542", "1c2026", pad="6d7f8f")
    m.hips.box((0.36, 0.20, 0.25), (0, 0, 0), "2b3542", "cloth", bevel=0.05)
    m.hips.box((0.40, 0.07, 0.28), (0, 0.07, 0), "4a3423", "rubber", bevel=0.015)
    m.hips.box((0.09, 0.08, 0.03), (0, 0.07, -0.15), "c9a24a", "metal")
    m.hips.box((0.10, 0.13, 0.07), (0.20, -0.02, -0.06), "4a3423", "cloth", bevel=0.02, mirror=True)
    m.hips.box((0.13, 0.13, 0.07), (0.02, -0.01, 0.16), "4a3423", "cloth", bevel=0.02)
    t = m.torso
    t.box((0.42, 0.44, 0.27), (0, 0.22, 0), "33475c", "cloth", bevel=0.07, top=(1.12, 0.95))
    t.box((0.12, 0.42, 0.04), (0.15, 0.20, -0.14), "c4a27a", "cloth", bevel=0.015, turn=(2, 0, 4), mirror=True)
    t.box((0.50, 0.10, 0.30), (0, 0.42, 0.01), "26364a", "cloth", bevel=0.04)
    t.ring(0.135, 0.045, (0, 0.47, 0.01), "c4a27a", "cloth", sides=12, squash=1.05)
    t.box((0.17, 0.15, 0.05), (0, 0.27, -0.15), "6d7f8f", "plate", bevel=0.02)
    t.cyl(0.045, 0.03, (0, 0.27, -0.18), "ffffff", "glow", turn=(90, 0, 0), sides=10)
    t.box((0.05, 0.42, 0.05), (0.13, 0.22, 0.0), "4a3423", "rubber", mirror=True, bevel=0.01)
    # Twin tanks on the back, joined by a hose to the mask.
    t.cyl(0.075, 0.40, (0.085, 0.22, 0.21), "d98b2b", "metal", sides=10, bevel=0.025, mirror=True)
    t.cyl(0.03, 0.06, (0.085, 0.45, 0.21), "6d7f8f", "metal", sides=8, mirror=True)
    t.box((0.32, 0.05, 0.17), (0, 0.14, 0.19), "23272e", "rubber", bevel=0.01)
    t.box((0.32, 0.05, 0.17), (0, 0.32, 0.19), "23272e", "rubber", bevel=0.01)
    t.box((0.05, 0.20, 0.025), (0, 0.22, 0.285), "ffffff", "glow", bevel=0)
    t.tube([(0.085, 0.48, 0.21), (0.19, 0.53, 0.14), (0.20, 0.50, -0.02), (0.13, 0.47, -0.14)], 0.02, "15171b", mirror=True)
    for i, side in ((0, 1), (1, -1)):
        m.arms[i].box((0.18, 0.13, 0.20), (0.02 * side, -0.01, 0), "6d7f8f", "plate", bevel=0.04, top=(0.8, 0.8))
        m.arms[i].box((0.02, 0.05, 0.12), (0.115 * side, -0.01, 0), "ffffff", "glow", bevel=0)
    m.fores[1].box((0.06, 0.11, 0.09), (-0.06, -0.10, -0.03), "15171b", "plate")
    m.fores[1].box((0.012, 0.08, 0.06), (-0.095, -0.10, -0.03), "ffffff", "glow", bevel=0)
    h = m.head
    h.cyl(0.07, 0.10, (0, 0.03, 0.01), "23272e", "rubber", sides=8)
    # The skull is open in front, and the glass is a dome of its own that stands out of the ring.
    h.ball(0.165, (0, 0.18, 0), "8fa1ad", "plate", size=(0.95, 1.05, 1.05), detail=4, keep=lambda c: c.z > -0.085 or math.hypot(c.x, c.y) > 0.125)
    h.cyl(0.125, 0.02, (0, 0.18, -0.080), "10151d", "rubber", turn=(90, 0, 0), sides=18)
    h.ball(0.119, (0, 0.18, -0.085), "0b2a35", "glass", size=(1, 1, 1.05), detail=4, keep=lambda c: c.z < 0.0)
    h.ring(0.122, 0.030, (0, 0.18, -0.105), "c9a24a", "metal", turn=(90, 0, 0), sides=20)
    h.box((0.12, 0.020, 0.012), (0, 0.205, -0.205), "ffffff", "glow", bevel=0)
    h.cyl(0.045, 0.06, (0.155, 0.17, 0.01), "23272e", "rubber", turn=(0, 0, 90), sides=8, mirror=True)
    h.box((0.05, 0.08, 0.10), (0.10, 0.31, -0.03), "23272e", "metal")
    h.cyl(0.021, 0.02, (0.10, 0.325, -0.085), "fff2c0", "lit", turn=(90, 0, 0), sides=8)
    for i in range(5):
        # The crest follows the skull.
        a = math.radians(-46 + i * 23)
        h.box((0.035, 0.05, 0.085), (0, 0.18 + math.cos(a) * 0.180, math.sin(a) * 0.180), "ffffff", "tint", turn=(math.degrees(a), 0, 0), bevel=0.01)
    m.save()


def hero():
    """You. The suit, the helmet and the back are pieces of their own: the game shows the ones that were picked.
    Everything painted "tint" takes the colour of the suit, and "glow" the colour of the lights."""
    m = Person("hero", 1.06)
    m.limbs("d8d8d8", "23272e", "8c8c8c", "1c2026", pad="4a525e", thick=1.08, cloth="tint")
    m.hips.box((0.38, 0.20, 0.27), (0, 0, 0), "8c8c8c", "tint", bevel=0.05)
    m.hips.box((0.42, 0.07, 0.30), (0, 0.07, 0), "23272e", "rubber", bevel=0.015)
    m.hips.box((0.11, 0.06, 0.03), (0, 0.07, -0.155), "ffffff", "glow", bevel=0)
    m.hips.box((0.10, 0.15, 0.09), (0.215, -0.02, -0.02), "3a2c22", "cloth", bevel=0.02, mirror=True)
    t = m.torso
    t.box((0.42, 0.44, 0.27), (0, 0.22, 0), "c8c8c8", "tint", bevel=0.07, top=(1.14, 0.95))
    t.box((0.02, 0.36, 0.02), (0, 0.20, -0.137), "23272e", "metal", bevel=0)
    for i, side in ((0, 1), (1, -1)):
        # A stripe of light down each arm and leg.
        m.arms[i].box((0.018, 0.20, 0.03), (0.082 * side, -0.14, 0), "ffffff", "glow", bevel=0)
        m.legs[i].box((0.018, 0.22, 0.03), (0.132 * side, -0.17, 0), "ffffff", "glow", bevel=0)
        m.fores[i].box((0.17, 0.07, 0.18), (0, -0.17, 0), "e8e8e8", "tint", bevel=0.02)
    neck = m.head
    neck.cyl(0.075, 0.10, (0, 0.03, 0.01), "23272e", "rubber", sides=8)

    def worn(name, on):
        return m.part(name, (0, 0, 0), on)

    # --- Suits.
    a = worn("suit_jacket", t)
    a.box((0.17, 0.44, 0.05), (0.14, 0.20, -0.135), "f0f0f0", "tint", bevel=0.02, turn=(2, 0, 5), mirror=True)
    a.box((0.50, 0.40, 0.10), (0, 0.22, 0.115), "e0e0e0", "tint", bevel=0.04, top=(1.05, 1))
    a.ring(0.155, 0.060, (0, 0.455, 0.015), "ded2b8", "cloth", sides=14, squash=1.05)
    a.box((0.46, 0.06, 0.31), (0, -0.01, 0), "ded2b8", "cloth", bevel=0.025)
    a.box((0.09, 0.07, 0.03), (0.15, 0.12, -0.165), "23272e", "cloth", bevel=0.01, mirror=True)
    a.box((0.07, 0.03, 0.02), (-0.15, 0.31, -0.168), "ffffff", "glow", bevel=0)
    a = worn("suit_armour", t)
    a.box((0.40, 0.27, 0.12), (0, 0.29, -0.115), "f0f0f0", "tint", bevel=0.05, top=(0.94, 0.7))
    a.box((0.28, 0.07, 0.08), (0, 0.13, -0.125), "4a525e", "plate", bevel=0.02)
    a.box((0.24, 0.07, 0.08), (0, 0.05, -0.12), "4a525e", "plate", bevel=0.02)
    a.cyl(0.055, 0.03, (0, 0.30, -0.185), "ffffff", "glow", turn=(90, 0, 0), sides=6)
    a.box((0.46, 0.09, 0.32), (0, 0.45, 0.01), "4a525e", "plate", bevel=0.035)
    a.box((0.22, 0.17, 0.25), (0.335, 0.40, 0), "f0f0f0", "tint", bevel=0.05, top=(0.7, 0.8), turn=(0, 0, -10), mirror=True)
    a.box((0.20, 0.025, 0.255), (0.355, 0.33, 0), "ffffff", "glow", bevel=0, turn=(0, 0, -10), mirror=True)
    a = worn("suit_poncho", t)
    a.cyl(0.46, 0.50, (0, 0.23, 0.0), "e4e4e4", "tint", sides=9, top=0.17, squash=0.78)
    a.cyl(0.475, 0.05, (0, 0.03, 0.0), "23272e", "cloth", sides=9, top=0.45, squash=0.78)
    a.cyl(0.40, 0.045, (0, 0.13, 0.0), "ffffff", "glow", sides=9, top=0.372, squash=0.78)
    a.ring(0.150, 0.055, (0, 0.46, 0.01), "8c8c8c", "tint", sides=12)
    a = worn("suit_vest", t)
    for k in range(4):
        a.box((0.17, 0.105, 0.13), (0.125, 0.06 + k * 0.108, -0.125), "f4f4f4" if k % 2 else "d8d8d8", "tint", bevel=0.045, mirror=True)
        a.box((0.45, 0.105, 0.12), (0, 0.06 + k * 0.108, 0.125), "f4f4f4" if k % 2 else "d8d8d8", "tint", bevel=0.045)
    a.box((0.10, 0.10, 0.30), (0.17, 0.46, 0), "d8d8d8", "tint", bevel=0.04, mirror=True)
    a.box((0.50, 0.035, 0.40), (0, 0.17, 0), "23272e", "rubber", bevel=0.01)
    a.box((0.06, 0.05, 0.03), (0, 0.17, -0.205), "e8c23a", "metal", bevel=0.005)
    a.box((0.30, 0.03, 0.02), (0, 0.33, 0.19), "ffffff", "glow", bevel=0)

    # --- Helmets.
    def eyes_band(part, y, z, wide):
        part.box((wide, 0.022, 0.012), (0, y, z), "ffffff", "glow", bevel=0)

    a = worn("helmet_bubble", m.head)
    a.ball(0.235, (0, 0.215, 0), "123a48", "glass", detail=4)
    a.ring(0.19, 0.045, (0, 0.075, 0), "f0f0f0", "tint", sides=20)
    a.ring(0.236, 0.016, (0, 0.215, 0), "f0f0f0", "tint", turn=(90, 90, 0), sides=26)
    a.box((0.10, 0.015, 0.02), (-0.09, 0.31, -0.196), "ffffff", "lit", turn=(-28, 0, 14), bevel=0)
    eyes_band(a, 0.215, -0.236, 0.15)
    a.cyl(0.035, 0.07, (0.175, 0.08, -0.06), "ffffff", "glow", turn=(90, 0, 0), sides=8, mirror=True)
    a = worn("helmet_brass", m.head)
    a.ball(0.195, (0, 0.19, 0), "c98a3c", "metal", detail=4)
    for turn, spot, r in (((90, 0, 0), (0, 0.19, -0.175), 0.095), ((90, 75, 0), (-0.175, 0.19, -0.045), 0.065), ((90, -75, 0), (0.175, 0.19, -0.045), 0.065), ((0, 0, 0), (0, 0.375, 0), 0.055)):
        a.ring(r, 0.024, spot, "8a5a22", "metal", turn=turn, sides=16)
        a.cyl(r - 0.012, 0.02, spot, "ffffff", "glow", turn=turn, sides=14)
    for x in (-0.03, 0.03):
        a.box((0.012, 0.17, 0.02), (x, 0.19, -0.197), "8a5a22", "metal", bevel=0)
    a.box((0.17, 0.012, 0.02), (0, 0.19, -0.200), "8a5a22", "metal", bevel=0)
    a.cyl(0.22, 0.05, (0, 0.03, 0), "c98a3c", "metal", sides=16, bevel=0.012)
    for i in range(8):
        b = math.tau * i / 8
        a.ball(0.018, (math.sin(b) * 0.20, 0.06, math.cos(b) * 0.20), "f0f0f0", "tint", detail=0)
    a = worn("helmet_visor", m.head)
    a.box((0.27, 0.30, 0.33), (0, 0.19, 0.01), "f0f0f0", "tint", bevel=0.09, top=(0.8, 0.75), slide=(0, 0.02))
    a.box((0.25, 0.115, 0.10), (0, 0.205, -0.125), "101318", "glass", bevel=0.03)
    a.box((0.258, 0.075, 0.085), (0, 0.205, -0.137), "ffffff", "glow", bevel=0.02)
    a.box((0.17, 0.10, 0.12), (0, 0.08, -0.12), "4a525e", "plate", bevel=0.03, top=(1.15, 1))
    a.cut([(-0.02, -0.05), (0.06, -0.06), (0.24, 0.16), (0.09, 0.06)], 0.022, (0.145, 0.22, 0.0), "4a525e", "plate", mirror=True)
    a.box((0.045, 0.05, 0.30), (0, 0.345, 0.04), "4a525e", "plate", bevel=0.015, turn=(-6, 0, 0))
    a = worn("helmet_octopus", m.head)
    a.ball(0.20, (0, 0.17, 0), "f0f0f0", "tint", detail=3)
    a.ball(0.215, (0, 0.36, 0.09), "e0e0e0", "tint", size=(1, 1.05, 1.15), detail=3)
    a.ball(0.075, (0.115, 0.215, -0.135), "f0f0f0", "tint", detail=2, mirror=True)
    a.ball(0.060, (0.120, 0.220, -0.165), "ffffff", "glow", detail=2, mirror=True)
    a.box((0.075, 0.018, 0.02), (0.120, 0.220, -0.222), "101318", "plain", bevel=0, mirror=True)
    for i in range(7):
        b = math.radians(-105 + i * 35)
        out, side = -math.cos(b), math.sin(b)
        a.tube([(side * 0.14, 0.08, out * 0.14), (side * 0.20, -0.03, out * 0.20), (side * 0.19, -0.14, out * 0.215), (side * 0.25, -0.20, out * 0.26)], 0.040, "d0d0d0", "tint", sides=6, end=0.012, shade=True)
    for spot in ((0.09, 0.50, -0.05), (-0.12, 0.46, -0.03), (0.0, 0.55, 0.08), (0.17, 0.42, 0.08), (-0.18, 0.40, 0.12)):
        a.ball(0.026, spot, "ffffff", "glow", detail=0)
    a = worn("helmet_angler", m.head)
    a.ball(0.215, (0, 0.18, 0.01), "e8e8e8", "tint", size=(1.05, 0.95, 1.05), detail=3)
    a.ball(0.150, (0, 0.165, -0.105), "0b1a22", "glass", size=(1.15, 0.72, 0.9), detail=3)
    a.ring(0.150, 0.022, (0, 0.165, -0.125), "4a525e", "metal", turn=(90, 0, 0), sides=18, squash=0.68)
    a.ball(0.036, (0.075, 0.175, -0.215), "ffffff", "glow", detail=1, mirror=True)
    a.tube([(0, 0.36, 0.02), (0, 0.52, -0.02), (0, 0.60, -0.15), (0, 0.55, -0.29), (0, 0.49, -0.33)], 0.016, "4a525e", "metal", end=0.009)
    a.ball(0.058, (0, 0.455, -0.335), "ffffff", "glow", detail=2)
    for i in range(4):
        a.cut([(-0.05, 0), (0.07, 0), (0.05, 0.11), (0.02, 0.13)], 0.018, ((i - 1.5) * 0.05, 0.365 - abs(i - 1.5) * 0.02, 0.05), "c0c0c0", "tint", turn=(-12, 0, -(i - 1.5) * 14))
    a = worn("helmet_catfish", m.head)
    a.box((0.31, 0.27, 0.30), (0, 0.18, 0.01), "f0f0f0", "tint", bevel=0.10, top=(0.92, 0.9))
    a.box((0.26, 0.15, 0.08), (0, 0.19, -0.125), "101318", "glass", bevel=0.05)
    a.box((0.05, 0.075, 0.03), (0.065, 0.195, -0.158), "ffffff", "glow", bevel=0.012, mirror=True)
    a.box((0.04, 0.012, 0.02), (0, 0.145, -0.165), "ffffff", "glow", bevel=0)
    a.cut([(-0.05, 0), (0.05, 0), (0.0, 0.17)], 0.085, (0.105, 0.29, 0.0), "e0e0e0", "tint", turn=(0, 90, -12), mirror=True, bevel=0.012)
    a.cut([(-0.03, 0), (0.03, 0), (0.0, 0.10)], 0.02, (0.105, 0.30, -0.044), "ffffff", "glow", turn=(0, 90, -12), mirror=True, bevel=0)
    for y, down in ((0.12, -0.02), (0.09, -0.08)):
        a.tube([(0.13, y, -0.12), (0.24, y + down * 0.4, -0.15), (0.34, y + down, -0.10)], 0.011, "23272e", "rubber", mirror=True, end=0.004)

    # --- Backs.
    a = worn("back_tanks", t)
    a.cyl(0.085, 0.44, (0.095, 0.22, 0.235), "f0f0f0", "tint", sides=12, bevel=0.03, mirror=True)
    a.cyl(0.035, 0.06, (0.095, 0.47, 0.235), "4a525e", "metal", sides=8, mirror=True)
    a.box((0.36, 0.05, 0.19), (0, 0.12, 0.21), "23272e", "rubber", bevel=0.01)
    a.box((0.36, 0.05, 0.19), (0, 0.33, 0.21), "23272e", "rubber", bevel=0.01)
    a.box((0.045, 0.24, 0.025), (0, 0.22, 0.30), "ffffff", "glow", bevel=0)
    a = worn("back_props", t)
    a.box((0.20, 0.34, 0.14), (0, 0.24, 0.20), "f0f0f0", "tint", bevel=0.03)
    a.tube([(0.08, 0.30, 0.20), (0.22, 0.34, 0.24)], 0.025, "4a525e", "metal", mirror=True)
    a.ring(0.135, 0.026, (0.30, 0.34, 0.26), "e0e0e0", "tint", turn=(90, 0, 0), sides=18, mirror=True)
    for k in range(3):
        a.box((0.22, 0.045, 0.012), (0.30, 0.34, 0.26), "4a525e", "metal", turn=(0, 0, k * 60), bevel=0, mirror=True)
    a.cyl(0.03, 0.06, (0.30, 0.34, 0.26), "ffffff", "glow", turn=(90, 0, 0), sides=8, mirror=True)
    a.box((0.10, 0.05, 0.02), (0, 0.32, 0.275), "ffffff", "glow", bevel=0)
    a = worn("back_shell", t)
    a.cyl(0.20, 0.10, (0, 0.24, 0.19), "707070", "tint", turn=(90, 0, 0), sides=16, bevel=0.02)
    for i in range(20):
        # A nautilus seen from behind: chambers that shrink towards the middle.
        b = math.radians(-50 + i * 30)
        r = 0.20 * 0.915 ** i
        a.ball(0.088 * 0.915 ** i, (math.cos(b) * r, 0.24 + math.sin(b) * r, 0.235 + i * 0.003), "ffffff" if i % 2 else "8c8c8c", "tint", size=(1, 1, 0.9), detail=2)
    a.ball(0.038, (0, 0.24, 0.30), "ffffff", "glow", detail=1)
    a.box((0.30, 0.05, 0.14), (0, 0.22, 0.12), "23272e", "rubber", bevel=0.01)
    a = worn("back_radio", t)
    a.box((0.34, 0.38, 0.17), (0, 0.23, 0.215), "4a525e", "plate", bevel=0.03)
    a.box((0.28, 0.13, 0.03), (0, 0.33, 0.30), "f0f0f0", "tint", bevel=0.01)
    a.box((0.20, 0.03, 0.02), (0, 0.33, 0.318), "ffffff", "glow", bevel=0)
    for k in range(3):
        a.box((0.06, 0.07, 0.03), (-0.09 + k * 0.09, 0.17, 0.30), ["e8c23a", "f0f0f0", "e0503a"][k], "plate", bevel=0.01)
    a.cyl(0.010, 0.72, (0.13, 0.76, 0.24), "23272e", "metal", sides=5)
    a.ball(0.026, (0.13, 1.13, 0.24), "ffffff", "glow", detail=1)
    a.box((0.006, 0.13, 0.20), (0.13, 0.98, 0.345), "f0f0f0", "tint", bevel=0)
    a.cyl(0.05, 0.36, (0, 0.49, 0.22), "ded2b8", "cloth", turn=(0, 0, 90), sides=9, bevel=0.01)
    m.save()


def raider():
    """Someone who breaks into your dive: a hunter in a red shark suit, hood up, jaws open around the face."""
    m = Person("raider", 0.96)
    m.limbs("b3202c", "15171b", "5e1119", "15171b", thick=0.92)
    m.hips.box((0.33, 0.20, 0.24), (0, 0, 0), "5e1119", "cloth", bevel=0.05)
    m.hips.box((0.37, 0.06, 0.27), (0, 0.07, 0), "15171b", "rubber", bevel=0.015)
    # The tail of the suit hangs behind, with its fin.
    m.hips.tube([(0, 0.04, 0.10), (0, -0.10, 0.24), (0, -0.22, 0.42)], 0.095, "b3202c", "cloth", sides=8, end=0.035, shade=True)
    m.hips.cut([(0.0, 0.0), (0.20, 0.24), (0.13, 0.02), (0.18, -0.17)], 0.03, (0, -0.22, 0.38), "8e1822", "cloth", bevel=0.008)
    for k in range(4):
        m.hips.cyl(0.018, 0.07, (-0.12 + k * 0.08, 0.02, -0.145), "ece4d0", "plain", sides=5, top=0.002, turn=(180, 0, 0))
    t = m.torso
    t.box((0.38, 0.45, 0.25), (0, 0.22, 0), "b3202c", "cloth", bevel=0.07, top=(1.18, 1))
    # A pale belly, as sharks have.
    t.box((0.23, 0.40, 0.04), (0, 0.20, -0.118), "ece4d0", "cloth", bevel=0.03, top=(1.25, 1))
    for k in range(3):
        t.box((0.10, 0.016, 0.02), (0.15, 0.30 - k * 0.045, -0.128), "ffffff", "glow", bevel=0, turn=(0, 0, -24), mirror=True)
    t.box((0.06, 0.50, 0.03), (0.02, 0.22, -0.145), "15171b", "rubber", bevel=0.008, turn=(0, 0, 38))
    # The big fin on the back.
    t.cut([(0.08, 0.02), (0.13, 0.46), (0.42, 0.62), (0.31, 0.36), (0.27, 0.04)], 0.045, (0, 0.03, 0.0), "8e1822", "cloth", bevel=0.012)
    t.box((0.050, 0.26, 0.018), (0, 0.30, 0.215), "ffffff", "glow", bevel=0, turn=(-14, 0, 0))
    for i, side in ((0, 1), (1, -1)):
        m.arms[i].box((0.17, 0.12, 0.19), (0.02 * side, 0.0, 0), "8e1822", "cloth", bevel=0.05, top=(0.8, 0.8))
        # Fins on the forearms and the calves.
        m.fores[i].cut([(0.04, 0.02), (0.20, 0.10), (0.14, -0.06), (0.05, -0.18)], 0.022, (0.02 * side, -0.02, 0.0), "8e1822", "cloth", bevel=0.006)
        m.fores[i].box((0.145, 0.03, 0.155), (0, -0.19, 0), "ffffff", "glow", bevel=0)
        m.shins[i].cut([(0.05, -0.04), (0.19, 0.02), (0.13, -0.12), (0.06, -0.25)], 0.022, (0, 0, 0.02), "8e1822", "cloth", bevel=0.006)
        # Flippers.
        m.feet[i].box((0.20, 0.03, 0.24), (0.01 * side, -0.055, -0.27), "15171b", "rubber", bevel=0.01, top=(1.0, 1.0))
    h = m.head
    h.cyl(0.07, 0.10, (0, 0.03, 0.01), "15171b", "rubber", sides=8)
    # The face: black glass deep inside, and two narrow eyes.
    h.ball(0.135, (0, 0.155, -0.02), "0b0d12", "glass", detail=3)
    h.box((0.075, 0.020, 0.02), (0.052, 0.170, -0.150), "ffffff", "glow", bevel=0, turn=(0, 0, 16), mirror=True)
    h.box((0.10, 0.06, 0.05), (0, 0.075, -0.13), "2b2f36", "metal", bevel=0.02)
    # The hood is the upper jaw: a long nose that reaches out over the face.
    h.ball(0.175, (0, 0.20, 0.035), "b3202c", "cloth", size=(0.98, 1.0, 1.1), detail=4, keep=lambda c: c.z > -0.03 or c.y > 0.085)
    h.box((0.27, 0.12, 0.38), (0, 0.315, -0.135), "b3202c", "cloth", bevel=0.05, top=(0.55, 0.62), slide=(0, 0.09), turn=(7, 0, 0))
    h.box((0.21, 0.03, 0.30), (0, 0.252, -0.165), "ece4d0", "cloth", bevel=0.01, turn=(7, 0, 0))
    h.ball(0.020, (0.105, 0.325, -0.13), "ffffff", "glow", detail=1, mirror=True)
    for k in range(5):
        # Teeth down each side of the jaw, and across the front.
        h.cyl(0.018, 0.060, (0.100, 0.222 - k * 0.004, -0.09 - k * 0.048), "ffffff", "plain", sides=4, top=0.002, turn=(180, 0, 0), mirror=True, shade=False)
    for x in (-0.055, 0.0, 0.055):
        h.cyl(0.018, 0.060, (x, 0.200, -0.310), "ffffff", "plain", sides=4, top=0.002, turn=(180, 0, 0), shade=False)
    # The lower jaw is a collar with teeth that point up.
    h.ring(0.150, 0.036, (0, 0.045, -0.01), "ece4d0", "cloth", sides=16)
    for k in range(7):
        b = math.radians(-66 + k * 22)
        h.cyl(0.018, 0.065, (math.sin(b) * 0.155, 0.095, -0.01 - math.cos(b) * 0.155), "ffffff", "plain", sides=4, top=0.002, shade=False)
    for k in range(3):
        h.box((0.012, 0.085, 0.02), (0.165, 0.19, 0.03 + k * 0.045), "ffffff", "glow", bevel=0, turn=(12, 0, 0), mirror=True)
    m.save()


def seller():
    """Whoever runs the black market: a long coat with too many pockets, a wide hat, and a face that is all beard of tentacles."""
    m = Person("seller", 1.0)
    m.limbs("4a2f6a", "15171b", "2b2233", "1c1a22", thick=0.95)
    m.hips.box((0.36, 0.20, 0.26), (0, 0, 0), "3a2453", "cloth", bevel=0.05)
    for x in (-0.13, 0.13):
        m.hips.box((0.24, 0.60, 0.03), (x, -0.24, 0.14), "3a2453", "cloth", turn=(-7, 0, x * 22), bevel=0.01)
        m.hips.box((0.13, 0.56, 0.03), (x * 1.4, -0.22, -0.13), "4a2f6a", "cloth", turn=(6, 0, x * 30), bevel=0.01)
    t = m.torso
    t.box((0.42, 0.46, 0.27), (0, 0.22, 0), "4a2f6a", "cloth", bevel=0.07, top=(1.14, 1))
    t.box((0.16, 0.44, 0.03), (0, 0.20, -0.13), "d8c29a", "cloth", bevel=0.01, top=(1.3, 1))
    for i in range(3):
        for side in (-1, 1):
            t.box((0.09, 0.075, 0.03), (0.145 * side, 0.08 + i * 0.13, -0.14), "2b1a40", "cloth", bevel=0.01)
            t.box((0.05, 0.016, 0.014), (0.145 * side, 0.115 + i * 0.13, -0.158), "ffffff", "glow", bevel=0)
    t.tube([(-0.16, 0.42, -0.10), (0.0, 0.26, -0.19), (0.16, 0.42, -0.10)], 0.012, "e0b545", "metal")
    t.cyl(0.045, 0.016, (0, 0.245, -0.195), "e0b545", "metal", turn=(90, 0, 0), sides=12)
    t.ring(0.15, 0.055, (0, 0.46, 0.01), "2b1a40", "cloth", sides=12)
    h = m.head
    h.cyl(0.07, 0.10, (0, 0.03, 0.01), "2f8f7c", "plain", sides=8)
    h.ball(0.155, (0, 0.17, 0), "3aa890", "plain", size=(0.95, 1.1, 1.0), detail=3)
    h.ball(0.045, (0.062, 0.20, -0.125), "ffffff", "glow", detail=2, mirror=True)
    h.box((0.045, 0.012, 0.02), (0.062, 0.20, -0.168), "0a0a0c", "plain", bevel=0, mirror=True)
    for i in range(7):
        a = math.radians(-60 + i * 20)
        x, z = math.sin(a) * 0.12, -math.cos(a) * 0.12
        h.tube([(x, 0.11, z), (x * 1.35, 0.0, z * 1.5), (x * 1.2 + 0.02 * (-1) ** i, -0.12, z * 1.45), (x * 1.5, -0.20 - 0.03 * (i % 3), z * 1.7)], 0.030, ["3aa890", "2f8f7c"][i % 2], "plain", sides=6, end=0.008, shade=True)
    h.cyl(0.30, 0.03, (0, 0.29, 0), "2b1a40", "cloth", sides=16, bevel=0.01)
    h.cyl(0.165, 0.17, (0, 0.385, 0), "2b1a40", "cloth", sides=12, top=0.14, bevel=0.015)
    h.cyl(0.170, 0.035, (0, 0.325, 0), "e0b545", "cloth", sides=12)
    m.save()


def scrapper():
    """A drowned scavenger in a yellow raincoat, with a saw for a hand."""
    m = Person("scrapper", 1.05)
    m.limbs("d8a21f", "3a2a20", "5b4632", "2a2320", thick=1.0)
    m.hips.box((0.36, 0.20, 0.25), (0, 0, 0), "5b4632", "cloth", bevel=0.05)
    for x, long in ((-0.17, 0.42), (0, 0.50), (0.17, 0.38)):
        m.hips.box((0.17, long, 0.03), (x, -0.16, 0.14), "c08c14", "cloth", turn=(-9, 0, x * 20), bevel=0.01)
    m.hips.box((0.15, 0.34, 0.03), (0.15, -0.10, -0.13), "d8a21f", "cloth", turn=(7, 0, 8), bevel=0.01, mirror=True)
    t = m.torso
    t.box((0.44, 0.46, 0.30), (0, 0.21, 0), "d8a21f", "cloth", bevel=0.08, top=(1.1, 0.95), slide=(0, -0.04))
    t.box((0.05, 0.42, 0.02), (0, 0.18, -0.165), "3a2a20", "rubber", turn=(-5, 0, 0))
    t.box((0.40, 0.05, 0.31), (0, 0.08, 0), "3a2a20", "rubber", bevel=0.01)
    t.ball(0.20, (0, 0.40, 0.10), "c08c14", "cloth", size=(1.15, 0.7, 0.9))
    # A humming motor on the back drives the saw.
    t.box((0.28, 0.26, 0.15), (0, 0.22, 0.22), "8a3a22", "metal", bevel=0.03)
    t.cyl(0.05, 0.20, (0.09, 0.42, 0.24), "4a4e55", "metal", sides=8, top=0.065)
    t.box((0.16, 0.03, 0.02), (0, 0.26, 0.30), "ffffff", "glow", bevel=0)
    t.box((0.16, 0.03, 0.02), (0, 0.20, 0.30), "ffffff", "glow", bevel=0)
    t.tube([(0.12, 0.22, 0.27), (0.34, 0.20, 0.22), (0.37, 0.10, 0.08), (0.34, 0.0, 0.0)], 0.022, "15171b")
    h = m.head
    # A hood over a cracked copper diving helmet with one lamp eye.
    h.ball(0.20, (0, 0.13, -0.03), "9a5a34", "metal", size=(0.95, 1.0, 0.95))
    h.ball(0.245, (0, 0.15, 0.02), "d8a21f", "cloth", keep=lambda c: c.z > -0.07 or c.y > 0.15)
    h.box((0.40, 0.05, 0.10), (0, 0.31, -0.15), "d8a21f", "cloth", turn=(18, 0, 0), bevel=0.02)
    h.ring(0.092, 0.026, (0, 0.14, -0.20), "c9a24a", "metal", turn=(90, 0, 0), sides=12)
    h.cyl(0.085, 0.03, (0, 0.14, -0.20), "ffffff", "glow", turn=(90, 0, 0), sides=12)
    h.box((0.20, 0.018, 0.02), (0, 0.14, -0.228), "4a4e55", "metal", bevel=0)
    h.box((0.018, 0.20, 0.02), (0, 0.14, -0.228), "4a4e55", "metal", bevel=0)
    h.box((0.14, 0.05, 0.05), (0, 0.0, -0.17), "4a4e55", "metal")
    # Right arm: the saw. Left hand: a boat hook.
    m.fores[0].box((0.17, 0.24, 0.18), (0, -0.14, 0), "8a3a22", "metal", bevel=0.03)
    m.fores[0].box((0.18, 0.04, 0.19), (0, -0.08, 0), "e8c23a", "metal", bevel=0.006)
    saw = m.part("saw", (0, -0.20, -0.02), m.hands[0])
    saw.cyl(0.20, 0.022, (0, 0, 0), "b9c4cc", "metal", turn=(0, 0, 90), sides=18)
    saw.cyl(0.055, 0.05, (0, 0, 0), "3b3f45", "metal", turn=(0, 0, 90), sides=8)
    saw.ring(0.145, 0.011, (0, 0, 0), "ffffff", "glow", turn=(0, 0, 90), sides=18)
    for i in range(12):
        a = math.tau * i / 12
        saw.box((0.02, 0.06, 0.05), (0, math.cos(a) * 0.205, math.sin(a) * 0.205), "dfe8ee", "metal", turn=(math.degrees(a) + 25, 0, 0), bevel=0)
    m.hands[0].box((0.05, 0.22, 0.05), (0.045, -0.10, 0), "3b3f45", "metal")
    m.hands[1].cyl(0.018, 0.30, (0, -0.06, -0.12), "4a3423", "wood", turn=(90, 0, 0), sides=6)
    m.hands[1].ring(0.085, 0.017, (0, -0.06, -0.32), "b9c4cc", "metal", turn=(0, 0, 90), sides=14, sweep=250)
    m.save()


def gunner():
    """Market security: white armour over a long teal coat, and a slit visor."""
    m = Person("gunner")
    m.limbs("1f6d74", "23272e", "2a3440", "1c2026", pad="dfe4e4")
    m.hips.box((0.36, 0.20, 0.25), (0, 0, 0), "2a3440", "cloth", bevel=0.05)
    m.hips.box((0.40, 0.08, 0.28), (0, 0.07, 0), "15171b", "rubber", bevel=0.015)
    for x in (-0.13, 0.13):
        m.hips.box((0.22, 0.52, 0.03), (x, -0.20, 0.15), "1f6d74", "cloth", turn=(-8, 0, x * 25), bevel=0.01)
        m.hips.box((0.10, 0.46, 0.03), (x * 1.5, -0.17, -0.13), "1f6d74", "cloth", turn=(6, 0, x * 40), bevel=0.01)
    m.hips.box((0.12, 0.14, 0.08), (0.21, -0.02, 0), "15171b", "rubber", bevel=0.02, mirror=True)
    t = m.torso
    t.box((0.40, 0.44, 0.26), (0, 0.22, 0), "1f6d74", "cloth", bevel=0.06, top=(1.15, 1))
    t.box((0.38, 0.27, 0.10), (0, 0.30, -0.12), "dfe4e4", "plate", bevel=0.04, top=(0.9, 0.7))
    t.box((0.24, 0.12, 0.07), (0, 0.11, -0.13), "b9c2c4", "plate", bevel=0.02)
    t.box((0.20, 0.022, 0.02), (0, 0.33, -0.178), "ffffff", "glow", bevel=0, turn=(8, 0, 0))
    t.box((0.36, 0.34, 0.14), (0, 0.24, 0.20), "2a3440", "metal", bevel=0.03)
    t.cyl(0.05, 0.28, (0.14, 0.24, 0.29), "dfe4e4", "metal", sides=8, bevel=0.015, mirror=True)
    t.box((0.07, 0.20, 0.02), (0, 0.24, 0.275), "ffffff", "glow", bevel=0)
    t.cyl(0.008, 0.55, (0.15, 0.62, 0.24), "15171b", "metal", sides=5)
    t.ball(0.02, (0.15, 0.90, 0.24), "ffffff", "glow", detail=0)
    t.box((0.34, 0.09, 0.30), (0, 0.46, 0.01), "15555b", "cloth", bevel=0.04)
    for i, side in ((0, 1), (1, -1)):
        m.arms[i].box((0.21, 0.16, 0.23), (0.03 * side, 0.0, 0), "dfe4e4", "plate", bevel=0.045, top=(0.72, 0.8))
        m.arms[i].box((0.18, 0.025, 0.235), (0.04 * side, -0.045, 0), "ffffff", "glow", bevel=0)
    h = m.head
    h.cyl(0.07, 0.10, (0, 0.03, 0.01), "15171b", "rubber", sides=8)
    h.box((0.27, 0.27, 0.32), (0, 0.18, 0), "dfe4e4", "plate", bevel=0.075, top=(0.85, 0.85))
    h.box((0.25, 0.085, 0.10), (0, 0.19, -0.125), "101318", "glass", bevel=0.02)
    h.box((0.22, 0.026, 0.02), (0, 0.195, -0.178), "ffffff", "glow", bevel=0)
    h.box((0.17, 0.10, 0.10), (0, 0.07, -0.12), "4a5058", "metal", bevel=0.03, top=(1.1, 1))
    h.cyl(0.035, 0.05, (0.06, 0.06, -0.18), "23272e", "rubber", turn=(90, 0, 0), sides=8, mirror=True)
    h.box((0.05, 0.05, 0.36), (0, 0.325, 0.01), "1f6d74", "plate", bevel=0.015)
    h.box((0.045, 0.12, 0.12), (0.145, 0.18, 0.03), "4a5058", "metal", mirror=True)
    rifle(m.hands[0], (0, -0.05, -0.12), "dfe4e4", "2b2f36")
    m.save()


def enforcer():
    """A walking bulkhead: a brass-domed heavy suit, a riot door and an arm cannon."""
    m = Person("enforcer", 1.42)
    m.limbs("5b3f8c", "2b2233", "43306a", "2b2233", pad="e6dff2", thick=1.45, cloth="metal")
    m.hips.box((0.50, 0.24, 0.34), (0, 0, 0), "43306a", "metal", bevel=0.05)
    m.hips.box((0.20, 0.26, 0.08), (0, -0.10, -0.16), "e6dff2", "plate", bevel=0.03, top=(1.2, 1))
    m.hips.box((0.56, 0.07, 0.38), (0, 0.10, 0), "2b2233", "rubber", bevel=0.015)
    t = m.torso
    t.box((0.66, 0.52, 0.46), (0, 0.23, 0), "5b3f8c", "metal", bevel=0.12, top=(1.1, 0.95))
    t.box((0.56, 0.34, 0.12), (0, 0.27, -0.21), "e6dff2", "plate", bevel=0.05, top=(0.9, 0.7))
    t.cyl(0.10, 0.05, (0, 0.27, -0.28), "2b2233", "metal", turn=(90, 0, 0), sides=14)
    t.cyl(0.075, 0.06, (0, 0.27, -0.285), "ffffff", "glow", turn=(90, 0, 0), sides=12)
    t.box((0.50, 0.44, 0.22), (0, 0.26, 0.30), "3a2a5a", "metal", bevel=0.05)
    t.cyl(0.07, 0.34, (0.17, 0.52, 0.32), "7d8794", "metal", sides=8, top=0.085, mirror=True)
    t.cyl(0.05, 0.02, (0.17, 0.70, 0.32), "ffb347", "lit", sides=8, mirror=True)
    t.tube([(0.24, 0.40, 0.28), (0.40, 0.46, 0.16), (0.42, 0.34, 0.0)], 0.03, "15171b", mirror=True)
    t.ring(0.21, 0.05, (0, 0.48, 0), "c9a24a", "metal", sides=16)
    h = m.head
    h.ball(0.215, (0, 0.12, 0), "c9a24a", "metal", size=(1, 1.0, 1))
    h.cyl(0.115, 0.06, (0, 0.12, -0.19), "8a6a28", "metal", turn=(90, 0, 0), sides=12)
    h.cyl(0.09, 0.07, (0, 0.12, -0.19), "ffffff", "glow", turn=(90, 0, 0), sides=12)
    for x in (-0.05, 0, 0.05):
        h.box((0.014, 0.19, 0.02), (x, 0.12, -0.235), "8a6a28", "metal", bevel=0)
    h.cyl(0.06, 0.05, (0.19, 0.12, -0.05), "0b2a35", "glass", turn=(0, 0, 90), sides=10, mirror=True)
    h.box((0.06, 0.07, 0.14), (0, 0.33, 0), "8a6a28", "metal", bevel=0.02)
    for i, side in ((0, 1), (1, -1)):
        m.arms[i].ball(0.20, (0.04 * side, 0.02, 0), "e6dff2", "plate", size=(1.0, 0.9, 1.05), keep=lambda c: c.y > -0.09)
        m.arms[i].box((0.03, 0.05, 0.22), (0.22 * side, 0.02, 0), "ffffff", "glow", bevel=0)
        m.fores[i].cyl(0.022, 0.26, (0.10 * side, -0.10, 0.09), "b9c4cc", "metal", sides=6)
    # Right arm: a three-barrel cannon. Left arm: the shield.
    c = m.hands[0]
    c.box((0.24, 0.24, 0.44), (0, -0.06, -0.10), "7d8794", "metal", bevel=0.04)
    c.box((0.25, 0.05, 0.30), (0, 0.0, -0.10), "e8c23a", "metal", bevel=0.01)
    for a in (90, 210, 330):
        c.cyl(0.042, 0.34, (math.cos(math.radians(a)) * 0.062, -0.06 + math.sin(math.radians(a)) * 0.062, -0.45), "2b2f36", "metal", turn=(90, 0, 0), sides=8)
        c.cyl(0.028, 0.02, (math.cos(math.radians(a)) * 0.062, -0.06 + math.sin(math.radians(a)) * 0.062, -0.622), "ffffff", "glow", turn=(90, 0, 0), sides=8)
    c.ring(0.115, 0.022, (0, -0.06, -0.50), "7d8794", "metal", turn=(90, 0, 0), sides=12)
    s = m.part("shield", (0, -0.12, -0.16), m.fores[1])
    s.box((0.80, 1.34, 0.07), (0.08, 0.02, 0), "3c4654", "plate", bevel=0.03)
    s.box((0.66, 0.40, 0.03), (0.08, -0.26, -0.045), "e6dff2", "plate", bevel=0.015)
    s.box((0.52, 0.15, 0.03), (0.08, 0.40, -0.03), "0b2a35", "glass", bevel=0.01)
    for y in (0.62, 0.14):
        s.box((0.74, 0.045, 0.03), (0.08, y, -0.045), "ffffff", "glow", bevel=0)
    for i in range(5):
        s.box((0.07, 0.17, 0.012), (-0.18 + i * 0.13, 0.03, -0.042), "e8c23a", "plate", turn=(0, 0, -30), bevel=0)
    for x in (-0.28, 0.44):
        for y in (-0.60, 0.52):
            s.cyl(0.022, 0.03, (x, y, -0.045), "b9c4cc", "metal", turn=(90, 0, 0), sides=6)
    m.save()


def skimmer():
    """A robot ray. Its wings beat, and its tail lights up before it shoots."""
    m = Model("skimmer")
    b = m.part("hips", (0, 0.45, 0))
    b.ball(0.36, (0, 0, 0), "2f8f9c", "plate", size=(0.9, 0.42, 1.25), detail=3)
    b.ball(0.33, (0, -0.035, 0), "dfe9e6", "plate", size=(0.85, 0.40, 1.15), detail=3)
    b.ball(0.13, (0, 0.03, -0.38), "101820", "glass", detail=2)
    b.ball(0.085, (0, 0.03, -0.44), "ffffff", "glow", detail=2)
    b.ring(0.125, 0.022, (0, 0.03, -0.40), "e8c23a", "metal", turn=(90, 0, 0), sides=14)
    b.box((0.05, 0.10, 0.30), (0.17, 0.05, -0.34), "dfe9e6", "plate", turn=(0, 18, 0), bevel=0.02, mirror=True)
    b.box((0.05, 0.05, 0.36), (0, 0.15, 0.05), "ffffff", "glow", bevel=0.01)
    b.cyl(0.03, 0.26, (0.10, -0.13, -0.30), "23272e", "metal", turn=(90, 0, 0), sides=8, mirror=True)
    b.cyl(0.022, 0.02, (0.10, -0.13, -0.435), "ffffff", "glow", turn=(90, 0, 0), sides=8, mirror=True)
    for side, mark in ((1, "R"), (-1, "L")):
        wing = m.part("wing" + mark, (0.24 * side, 0.0, 0.0), b)
        tip = m.part("tip" + mark, (0.38 * side, 0.0, 0.03), wing)
        fan = [(-0.34, 0), (-0.22, 0.38), (0.22, 0.38), (0.36, 0)]
        wing.cut([(0, -0.30), (0.38 * side, -0.18), (0.38 * side, 0.20), (0, 0.36)][::side], 0.05, (0, 0, 0), "2f8f9c", "plate", turn=(-90, 0, 0), axis="z", bevel=0.01)
        wing.box((0.30, 0.03, 0.03), (0.19 * side, 0.03, -0.20), "ffffff", "glow", turn=(0, -18 * side, 0), bevel=0)
        tip.cut([(0, -0.20), (0.34 * side, 0.10), (0.30 * side, 0.20), (0, 0.18)][::side], 0.035, (0, 0, 0), "3fb1bd", "plate", turn=(-90, 0, 0), axis="z", bevel=0.008)
        tip.box((0.05, 0.05, 0.12), (0.31 * side, 0, -0.10), "e8c23a", "metal", bevel=0.01)
    tail = m.part("tail", (0, 0, 0.42), b)
    tail.tube([(0, 0, 0), (0, 0.03, 0.20), (0, 0.0, 0.42), (0, 0.06, 0.62)], 0.045, "23272e", "rubber", end=0.012)
    tail.ball(0.05, (0, 0.07, 0.66), "ffffff", "glow", detail=1)
    for i in range(3):
        tail.ring(0.05 - i * 0.008, 0.012, (0, 0.02, 0.10 + i * 0.14), "e8c23a", "metal", turn=(90, 0, 0), sides=8)
    m.save()


def welder():
    """Whoever keeps the others alive: a leather apron, a mask with one dark window, two gas bottles and a torch that never goes out."""
    m = Person("welder", 1.12)
    m.limbs("6b5a3e", "8a4a1e", "3a4048", "1c1a18", pad="c9632a", thick=1.12)
    m.hips.box((0.42, 0.20, 0.28), (0, 0, 0), "3a4048", "cloth", bevel=0.05)
    # The apron hangs to the knees, with burns in it.
    m.hips.box((0.40, 0.56, 0.035), (0, -0.20, -0.155), "8a4a1e", "rubber", turn=(5, 0, 0), bevel=0.012, top=(0.9, 1))
    for x, y in ((-0.10, -0.32), (0.08, -0.22), (0.12, -0.40)):
        m.hips.cyl(0.026, 0.012, (x, y, -0.175 - y * -0.05), "2b1a10", "rubber", turn=(95, 0, 0), sides=7)
    m.hips.box((0.46, 0.08, 0.31), (0, 0.07, 0), "1c1a18", "rubber", bevel=0.015)
    for k in range(3):
        m.hips.cyl(0.022, 0.15, (0.24, -0.02, -0.06 + k * 0.055), "b9c4cc", "metal", sides=6)
    t = m.torso
    t.box((0.47, 0.46, 0.30), (0, 0.22, 0), "6b5a3e", "cloth", bevel=0.07, top=(1.12, 0.95))
    t.box((0.38, 0.42, 0.035), (0, 0.19, -0.155), "8a4a1e", "rubber", bevel=0.014, top=(0.75, 1))
    t.box((0.045, 0.30, 0.03), (0.13, 0.40, -0.11), "5e3214", "rubber", bevel=0.006, turn=(-24, 0, 0), mirror=True)
    t.box((0.15, 0.05, 0.02), (0, 0.27, -0.178), "ffffff", "glow", bevel=0)
    # Two bottles of gas on the back, and the hose to the torch.
    for x, ink in ((0.115, "2f8fd0"), (-0.115, "c9322a")):
        t.cyl(0.10, 0.52, (x, 0.20, 0.26), ink, "metal", sides=12, bevel=0.035)
        t.cyl(0.035, 0.07, (x, 0.49, 0.26), "c9a24a", "metal", sides=8)
        t.cyl(0.045, 0.016, (x, 0.535, 0.26), "ffffff", "glow", sides=10)
        t.ring(0.103, 0.012, (x, 0.32, 0.26), "e8e0c8", "metal", sides=14)
    t.box((0.40, 0.06, 0.05), (0, 0.10, 0.33), "3b3f45", "metal", bevel=0.01)
    t.tube([(0.115, 0.52, 0.26), (0.30, 0.50, 0.24), (0.42, 0.30, 0.12), (0.40, 0.06, 0.02)], 0.022, "15171b")
    t.ring(0.16, 0.05, (0, 0.46, 0.01), "4a3c26", "cloth", sides=12)
    for i, side in ((0, 1), (1, -1)):
        m.arms[i].box((0.22, 0.13, 0.23), (0.03 * side, 0.01, 0), "c9632a", "plate", bevel=0.045, top=(0.75, 0.8))
        # Long gauntlets.
        m.fores[i].box((0.185, 0.16, 0.195), (0, -0.17, 0), "8a4a1e", "rubber", bevel=0.03, top=(1.2, 1.2))
    h = m.head
    h.cyl(0.075, 0.10, (0, 0.03, 0.01), "1c1a18", "rubber", sides=8)
    h.ball(0.155, (0, 0.17, 0.02), "4a3c26", "cloth", detail=3)
    # The mask: a bent plate, with a light window under a brow.
    h.box((0.30, 0.33, 0.13), (0, 0.155, -0.095), "3b444e", "plate", bevel=0.05, top=(0.95, 0.75), slide=(0, 0.02))
    h.box((0.19, 0.22, 0.05), (0, 0.105, -0.165), "2a3038", "plate", bevel=0.03, top=(1.1, 1))
    h.box((0.205, 0.095, 0.03), (0, 0.205, -0.163), "15171b", "rubber", bevel=0.012)
    h.box((0.165, 0.058, 0.02), (0, 0.205, -0.180), "ffffff", "glow", bevel=0)
    h.box((0.31, 0.035, 0.12), (0, 0.300, -0.10), "c9632a", "plate", bevel=0.012, turn=(10, 0, 0))
    for y in (0.07, 0.10, 0.13):
        h.box((0.09, 0.010, 0.012), (0, y - 0.02, -0.193), "15171b", "rubber", bevel=0)
    h.cyl(0.05, 0.05, (0.155, 0.19, -0.02), "c9632a", "metal", turn=(0, 0, 90), sides=10, mirror=True)
    # The torch.
    g = m.hands[0]
    g.box((0.06, 0.09, 0.26), (0, -0.05, -0.10), "c9632a", "metal", bevel=0.015)
    g.cyl(0.026, 0.34, (0, -0.03, -0.36), "c9a24a", "metal", turn=(90, 0, 0), sides=8)
    g.cyl(0.017, 0.10, (0, -0.045, -0.555), "c9a24a", "metal", turn=(115, 0, 0), sides=8)
    g.cyl(0.040, 0.05, (0, -0.03, -0.24), "3b3f45", "metal", turn=(90, 0, 0), sides=8)
    g.cyl(0.020, 0.05, (0, -0.062, -0.605), "ffffff", "glow", turn=(115, 0, 0), sides=8)
    g.cyl(0.035, 0.18, (0, -0.075, -0.695), "ffffff", "glow", turn=(115, 0, 0), sides=8, top=0.004)
    m.save()


def mine_crab():
    """A crab that carries a sea mine and does not know what it is. It runs at whoever it likes least."""
    m = Model("mine_crab")
    b = m.part("hips", (0, 0.36, 0))
    b.ball(0.34, (0, 0, 0), "d8431f", "plate", size=(1.25, 0.50, 0.95), detail=3)
    b.ball(0.33, (0, -0.045, 0), "f0c9a0", "plate", size=(1.15, 0.42, 0.88), detail=2)
    for i in range(5):
        a = math.radians(-60 + i * 30)
        b.cyl(0.035, 0.09, (math.sin(a) * 0.38, 0.05, -math.cos(a) * 0.29), "a32c10", "plate", turn=(-60, 0, -math.degrees(a)), sides=5, top=0.004)
    # Eyes on stalks, one of them cross.
    for side in (1, -1):
        b.tube([(0.10 * side, 0.08, -0.26), (0.12 * side, 0.21, -0.31)], 0.024, "d8431f", "plate")
        b.ball(0.058, (0.12 * side, 0.245, -0.32), "fff6d8", "plain", detail=2)
        b.ball(0.030, (0.115 * side, 0.245, -0.367), "15171b", "plain", detail=1)
        b.box((0.11, 0.030, 0.06), (0.12 * side, 0.295, -0.335), "a32c10", "plate", turn=(0, 0, 20 * side), bevel=0.006)
    # The mine, strapped on.
    n = m.part("mine", (0, 0.27, 0.06), b)
    n.ball(0.235, (0, 0, 0), "3b444e", "metal", detail=3)
    n.ring(0.238, 0.020, (0, 0, 0), "ffffff", "glow", sides=22)
    for x, y, z in ((0, 1, 0), (0.80, 0.60, 0), (-0.80, 0.60, 0), (0, 0.60, 0.80), (0, 0.60, -0.80), (0.72, -0.1, 0.69), (-0.72, -0.1, 0.69), (0.72, -0.1, -0.69), (-0.72, -0.1, -0.69)):
        n.cyl(0.036, 0.09, (x * 0.25, y * 0.25, z * 0.25), "8a939c", "metal", turn=(math.degrees(math.atan2(z, y)) if x == 0 else math.degrees(math.asin(max(-1, min(1, z)))), 0, -math.degrees(math.atan2(x, max(y, 0.001)))), sides=7, top=0.024)
        n.ball(0.030, (x * 0.305, y * 0.305, z * 0.305), "ff3020", "lit", detail=1)
    b.tube([(0.30, 0.02, 0.05), (0.27, 0.32, 0.06), (0.0, 0.545, 0.06), (-0.27, 0.32, 0.06), (-0.30, 0.02, 0.05)], 0.020, "2b2f36", "rubber")
    for side, mark in ((1, "R"), (-1, "L")):
        for i in range(3):
            z = -0.10 + i * 0.15
            leg = m.part("walk%d%s" % (i, mark), (0.32 * side, 0.0, z), b)
            leg.tube([(0, 0, 0), (0.24 * side, 0.16, (i - 1) * 0.07), (0.34 * side, 0.03, (i - 1) * 0.11), (0.40 * side, -0.34, (i - 1) * 0.15)], 0.040, "c23a18", "plate", end=0.012)
            leg.ball(0.046, (0.24 * side, 0.16, (i - 1) * 0.07), "a32c10", "plate", detail=1)
        claw = m.part("claw" + mark, (0.28 * side, 0.03, -0.22), b)
        claw.tube([(0, 0, 0), (0.17 * side, 0.06, -0.12), (0.12 * side, 0.09, -0.28)], 0.048, "c23a18", "plate")
        claw.ball(0.115, (0.10 * side, 0.10, -0.36), "d8431f", "plate", size=(0.75, 0.9, 1.25), detail=2)
        claw.cyl(0.050, 0.20, (0.05 * side, 0.15, -0.52), "f0c9a0", "plate", turn=(-75, 14 * side, 0), sides=6, top=0.008)
        claw.cyl(0.042, 0.18, (0.14 * side, 0.05, -0.51), "f0c9a0", "plate", turn=(-100, -10 * side, 0), sides=6, top=0.008)
    m.save()


def eel():
    """What lives in the canals: as long as two people, with a row of lamps down its side and too many teeth."""
    m = Model("eel")
    b = m.part("hips", (0, 0.30, 0))
    skin, dark, pale = "1f4a56", "123038", "a8d8c0"
    b.ball(0.21, (0, 0.02, -0.16), skin, "plate", size=(0.95, 0.88, 1.35), detail=3)
    b.ball(0.20, (0, 0.0, 0.10), skin, "plate", size=(1, 1.05, 1.1), detail=2)
    b.box((0.21, 0.09, 0.34), (0, 0.035, -0.42), skin, "plate", bevel=0.045, top=(0.75, 0.75), slide=(0, 0.03))
    b.box((0.17, 0.03, 0.30), (0, -0.015, -0.43), "d06a78", "plain", bevel=0.01)
    for side in (1, -1):
        b.ball(0.055, (0.125 * side, 0.115, -0.32), "ffffff", "glow", detail=2)
        b.box((0.02, 0.075, 0.03), (0.150 * side, 0.115, -0.352), "0a0a0c", "plain", bevel=0)
        for k in range(5):
            b.cyl(0.016, 0.075, (0.082 * side, -0.050, -0.32 - k * 0.055), "f4f0dc", "plain", sides=4, top=0.002, turn=(180, 0, 0), shade=False)
    for x in (-0.05, 0.0, 0.05):
        b.cyl(0.016, 0.085, (x, -0.052, -0.575), "f4f0dc", "plain", sides=4, top=0.002, turn=(180, 0, 0), shade=False)
    b.tube([(0, 0.16, -0.24), (0, 0.40, -0.34), (0, 0.42, -0.56)], 0.012, dark, "rubber")
    b.ball(0.045, (0, 0.41, -0.59), "ffffff", "glow", detail=2)
    jaw = m.part("jaw", (0, -0.075, -0.22), b)
    jaw.box((0.19, 0.055, 0.36), (0, -0.02, -0.17), dark, "plate", bevel=0.022, top=(1.1, 1.0))
    for side in (1, -1):
        for k in range(4):
            jaw.cyl(0.015, 0.075, (0.070 * side, 0.035, -0.12 - k * 0.060), "f4f0dc", "plain", sides=4, top=0.002, shade=False)
    before, back = b, 0.24
    for i in range(7):
        r = 0.20 - i * 0.022
        seg = m.part("seg%d" % i, (0, 0, back), before)
        seg.ball(r, (0, 0, 0.0), skin, "plate", size=(0.95, 1.1, 1.0), detail=2)
        seg.cyl(r, 0.27, (0, 0, 0.14), skin, "plate", turn=(90, 0, 0), sides=12, top=r - 0.022, squash=1.12)
        seg.cut([(0.0, r), (0.10, r + 0.13 - i * 0.008), (0.25, r + 0.10 - i * 0.008), (0.27, r * 0.8)], 0.02, (0, 0, 0), dark, "plain", bevel=0.004)
        seg.box((r * 1.1, 0.03, 0.24), (0, -r * 1.03, 0.13), pale, "plain", bevel=0.01)
        for side in (1, -1):
            seg.ball(0.030 - i * 0.002, ((r - 0.004) * side, 0.02, 0.13), "ffffff", "glow", detail=1)
        before, back = seg, 0.27
    tail = m.part("tail", (0, 0, 0.27), before)
    tail.cut([(0, 0.05), (0.12, 0.17), (0.36, 0.11), (0.46, 0.0), (0.36, -0.11), (0.12, -0.15), (0, -0.05)], 0.025, (0, 0, 0), dark, "plain", bevel=0.006)
    m.save()


def turret():
    m = Model("turret")
    base = m.part("base", (0, 0, 0))
    base.cyl(0.13, 0.20, (0, 0.30, 0), "4a5058", "metal", sides=10, bevel=0.02)
    for a in (90, 210, 330):
        x, z = math.cos(math.radians(a)), math.sin(math.radians(a))
        base.tube([(x * 0.09, 0.30, z * 0.09), (x * 0.26, 0.22, z * 0.26), (x * 0.36, 0.02, z * 0.36)], 0.035, "e8a02a", "metal")
        base.cyl(0.06, 0.03, (x * 0.36, 0.015, z * 0.36), "23272e", "rubber", sides=8)
    b = m.part("hips", (0, 0.44, 0))
    b.cyl(0.10, 0.10, (0, 0, 0), "23272e", "metal", sides=10)
    b.box((0.36, 0.28, 0.44), (0, 0.18, 0.02), "e8a02a", "plate", bevel=0.05, top=(0.85, 0.85))
    b.box((0.10, 0.24, 0.30), (0.22, 0.17, 0.0), "4a5058", "metal", bevel=0.02, mirror=True)
    b.cyl(0.032, 0.46, (0.08, 0.17, -0.40), "2b2f36", "metal", turn=(90, 0, 0), sides=8, mirror=True)
    b.cyl(0.045, 0.09, (0.08, 0.17, -0.60), "4a5058", "metal", turn=(90, 0, 0), sides=8, mirror=True)
    b.cyl(0.05, 0.03, (0, 0.26, -0.20), "ffffff", "glow", turn=(90, 0, 0), sides=10)
    b.box((0.20, 0.03, 0.26), (0, 0.33, 0.02), "ffffff", "glow", bevel=0)
    m.save()


def drone():
    m = Model("drone")
    b = m.part("hips", (0, 0.25, 0))
    b.ball(0.17, (0, 0, 0), "dfe9e6", "plate", size=(1, 0.8, 1))
    b.cyl(0.085, 0.06, (0, 0, -0.14), "101820", "glass", turn=(90, 0, 0), sides=12)
    b.cyl(0.05, 0.07, (0, 0, -0.145), "ffffff", "glow", turn=(90, 0, 0), sides=12)
    b.ring(0.172, 0.018, (0, 0, 0), "ffffff", "tint", sides=16)
    b.cyl(0.02, 0.16, (0, -0.12, -0.10), "2b2f36", "metal", turn=(90, 0, 0), sides=6)
    for a in (45, 135, 225, 315):
        x, z = math.cos(math.radians(a)), math.sin(math.radians(a))
        b.tube([(x * 0.12, 0.05, z * 0.12), (x * 0.30, 0.10, z * 0.30)], 0.016, "4a5058", "metal")
        b.ring(0.11, 0.013, (x * 0.36, 0.11, z * 0.36), "4a5058", "metal", sides=14)
        fan = m.part("fan%d" % a, (x * 0.36, 0.11, z * 0.36), b)
        fan.box((0.19, 0.008, 0.03), (0, 0, 0), "9fb0b8", "metal", bevel=0)
        fan.box((0.03, 0.008, 0.19), (0, 0, 0), "9fb0b8", "metal", bevel=0)
    m.save()


def warden():
    """The drowned judge: tower shoulders with police lights, and a shock trident."""
    m = Person("boss_warden", 1.25)
    m.limbs("243b66", "1c2230", "1f3050", "1c2230", pad="cfd8e6", thick=1.2)
    m.hips.box((0.44, 0.22, 0.30), (0, 0, 0), "1f3050", "cloth", bevel=0.05)
    m.hips.box((0.48, 0.08, 0.34), (0, 0.09, 0), "c9a24a", "metal", bevel=0.02)
    for x in (-0.15, 0, 0.15):
        m.hips.box((0.15, 0.66, 0.03), (x, -0.27, 0.17), "243b66", "cloth", turn=(-7, 0, x * 18), bevel=0.01)
    m.hips.box((0.20, 0.55, 0.03), (0, -0.23, -0.17), "cfd8e6", "cloth", turn=(4, 0, 0), bevel=0.01)
    m.hips.box((0.03, 0.40, 0.012), (0, -0.23, -0.19), "ffffff", "glow", turn=(4, 0, 0), bevel=0)
    t = m.torso
    t.box((0.54, 0.48, 0.34), (0, 0.22, 0), "243b66", "metal", bevel=0.08, top=(1.15, 1))
    t.cut([(-0.24, 0.12), (0.24, 0.12), (0.28, 0.02), (0.0, -0.24), (-0.28, 0.02)], 0.10, (0, 0.31, -0.16), "cfd8e6", "plate", axis="z", bevel=0.02)
    t.cut([(-0.10, 0.06), (0.10, 0.06), (0.0, -0.12)], 0.04, (0, 0.30, -0.22), "ffffff", "glow", axis="z", bevel=0)
    t.box((0.40, 0.40, 0.18), (0, 0.24, 0.24), "1c2230", "metal", bevel=0.04)
    t.ring(0.17, 0.05, (0, 0.49, 0.01), "c9a24a", "metal", sides=14)
    for i, side in ((0, 1), (1, -1)):
        a = m.arms[i]
        a.box((0.30, 0.20, 0.32), (0.06 * side, 0.04, 0), "cfd8e6", "plate", bevel=0.05, top=(0.8, 0.85))
        a.box((0.16, 0.26, 0.18), (0.09 * side, 0.25, 0), "243b66", "metal", bevel=0.03, top=(0.7, 0.7))
        a.cyl(0.07, 0.15, (0.09 * side, 0.45, 0), "ff3040" if side > 0 else "3080ff", "lit", sides=10, bevel=0.02)
        a.ring(0.075, 0.014, (0.09 * side, 0.40, 0), "1c2230", "metal", sides=10)
    h = m.head
    h.ball(0.17, (0, 0.17, 0), "cfd8e6", "plate", size=(0.95, 1.15, 1.05))
    h.box((0.22, 0.05, 0.08), (0, 0.18, -0.15), "ffffff", "glow", bevel=0)
    h.box((0.05, 0.20, 0.07), (0, 0.09, -0.16), "cfd8e6", "plate", bevel=0.012)
    h.cut([(-0.20, 0.0), (0.20, 0.0), (0.24, 0.16), (0.12, 0.09), (0.0, 0.26), (-0.12, 0.09), (-0.24, 0.16)], 0.05, (0, 0.30, -0.08), "c9a24a", "metal", axis="z", bevel=0.01)
    h.box((0.03, 0.34, 0.24), (0.17, 0.12, 0.06), "243b66", "cloth", bevel=0.01, mirror=True)
    p = m.part("trident", (0, -0.05, 0), m.hands[0])
    p.cyl(0.024, 1.75, (0, 0.10, 0), "8a93a3", "metal", sides=8)
    p.cyl(0.045, 0.10, (0, 0.92, 0), "c9a24a", "metal", sides=8)
    p.box((0.34, 0.05, 0.05), (0, 0.98, 0), "c9a24a", "metal", bevel=0.015)
    for x in (-0.15, 0, 0.15):
        p.cyl(0.028, 0.36 if x == 0 else 0.26, (x, 1.17 if x == 0 else 1.12, 0), "ffffff", "glow", sides=6, top=0.002)
    p.ball(0.05, (0, -0.80, 0), "c9a24a", "metal", detail=1)
    m.save()


def static():
    """Mother Static: a robed body under a crown of old screens."""
    m = Person("boss_static", 1.0)
    m.limbs("5a2b78", "231630", "3b1d50", "231630", thick=0.9)
    m.hips.box((0.36, 0.22, 0.28), (0, 0, 0), "3b1d50", "cloth", bevel=0.06)
    for i in range(12):
        a = math.tau * i / 12
        m.hips.box((0.16, 0.86, 0.03), (math.sin(a) * 0.27, -0.38, math.cos(a) * 0.24), "4a2264" if i % 2 else "5a2b78", "cloth", turn=(-14, math.degrees(a), 0), bevel=0.01)
    for i in range(5):
        a = math.tau * i / 5 + 0.3
        m.hips.tube([(math.sin(a) * 0.20, 0.0, math.cos(a) * 0.18), (math.sin(a) * 0.42, -0.40, math.cos(a) * 0.40), (math.sin(a + 0.5) * 0.55, -0.80, math.cos(a + 0.5) * 0.52), (math.sin(a + 0.9) * 0.72, -0.90, math.cos(a + 0.9) * 0.70)], 0.035, "15101c", end=0.012)
    t = m.torso
    t.box((0.36, 0.46, 0.24), (0, 0.22, 0), "5a2b78", "cloth", bevel=0.07, top=(1.15, 1))
    t.box((0.24, 0.20, 0.06), (0, 0.28, -0.13), "231630", "plate", bevel=0.02)
    t.box((0.19, 0.15, 0.02), (0, 0.28, -0.162), "ffffff", "glow", bevel=0)
    t.box((0.46, 0.44, 0.20), (0, 0.24, 0.22), "2c2036", "metal", bevel=0.03)
    for i in range(4):
        t.tube([(0.14, 0.40 - i * 0.09, 0.30), (0.36, 0.44 - i * 0.10, 0.34), (0.44, 0.24 - i * 0.08, 0.14), (0.30, 0.06 + i * 0.05, 0.02)], 0.018, ["b0303a", "2f8f9c", "c9a24a", "15101c"][i], mirror=True)
    h = m.head
    h.cyl(0.06, 0.12, (0, 0.03, 0.01), "15101c", "rubber", sides=8)
    # Her face is a television, with a halo of smaller ones.
    h.box((0.42, 0.34, 0.30), (0, 0.24, 0), "6d5a4a", "plate", bevel=0.05, top=(0.95, 0.9))
    h.box((0.34, 0.26, 0.03), (0, 0.25, -0.145), "15101c", "glass", bevel=0.02)
    h.box((0.29, 0.20, 0.02), (0, 0.25, -0.160), "ffffff", "glow", bevel=0)
    h.box((0.07, 0.045, 0.012), (0.07, 0.28, -0.174), "15101c", "plain", bevel=0, mirror=True)
    h.box((0.16, 0.022, 0.012), (0, 0.20, -0.174), "15101c", "plain", bevel=0)
    crown = m.part("crown", (0, 0.32, 0.10), h)
    for i in range(7):
        a = math.radians(-90 + 30 * i)
        x, y = math.sin(a) * 0.52, math.cos(a) * 0.46
        crown.box((0.21, 0.17, 0.15), (x, y, 0), ["6d5a4a", "4a5058", "7a3b3b"][i % 3], "plate", turn=(0, 0, -math.degrees(a)), bevel=0.02)
        crown.box((0.16, 0.12, 0.02), (x, y, -0.078), "ffffff", "glow" if i % 2 == 0 else "glass", turn=(0, 0, -math.degrees(a)), bevel=0)
        crown.tube([(x * 0.85, y * 0.85, 0.05), (x * 0.45, y * 0.5, 0.10), (0, 0, 0.04)], 0.016, "15101c")
    for x in (-0.09, 0.09):
        h.cyl(0.008, 0.34, (x * 1.8, 0.55, 0), "b9c4cc", "metal", turn=(0, 0, -x * 250), sides=5)
    m.save()


def anchor():
    """Anchor: a dock brute with a ship's anchor for a fist."""
    m = Person("boss_anchor", 1.55)
    m.limbs("b06a48", "2a2320", "3f4a52", "23272e", pad="8a3a22", thick=1.6, cloth="plain")
    m.hips.box((0.54, 0.24, 0.38), (0, 0, 0), "3f4a52", "cloth", bevel=0.06)
    m.hips.box((0.60, 0.10, 0.42), (0, 0.09, 0), "4a3423", "rubber", bevel=0.02)
    m.hips.cyl(0.09, 0.05, (0, 0.09, -0.22), "c9a24a", "metal", turn=(90, 0, 0), sides=10)
    t = m.torso
    t.box((0.72, 0.54, 0.48), (0, 0.22, 0), "b06a48", "plain", bevel=0.14, top=(1.15, 1), slide=(0, -0.05))
    t.box((0.30, 0.18, 0.09), (0.17, 0.33, -0.25), "bd7550", "plain", bevel=0.04, mirror=True)
    t.box((0.13, 0.62, 0.52), (0.24, 0.21, -0.02), "3f4a52", "cloth", bevel=0.03, mirror=True)
    t.ball(0.24, (0, 0.45, 0.10), "8a3a22", "metal", size=(1.7, 0.7, 1.0))
    t.box((0.50, 0.42, 0.22), (0, 0.24, 0.30), "8a3a22", "metal", bevel=0.05)
    t.cyl(0.075, 0.42, (0.16, 0.56, 0.34), "4a5058", "metal", sides=8, top=0.09, mirror=True)
    t.cyl(0.06, 0.02, (0.16, 0.775, 0.34), "ff8a30", "lit", sides=8, mirror=True)
    t.box((0.26, 0.10, 0.02), (0, 0.26, 0.415), "ffffff", "glow", bevel=0)
    for i in range(9):
        a = math.radians(-60 + 25 * i)
        t.ring(0.055, 0.018, (math.sin(a) * 0.30, 0.18 - math.cos(a) * 0.05 + i * 0.03, -0.27 + abs(i - 4) * 0.012), "8a93a3", "metal", turn=(90 if i % 2 else 0, i * 25, 40), sides=8)
    h = m.head
    h.ball(0.17, (0, 0.10, -0.06), "b06a48", "plain", size=(0.95, 1.0, 1.0))
    h.box((0.28, 0.16, 0.16), (0, 0.02, -0.13), "4a5058", "metal", bevel=0.03)
    for i in range(4):
        h.box((0.04, 0.09, 0.03), (-0.09 + i * 0.06, 0.05, -0.215), "dfe8ee", "metal", top=(0.4, 1), bevel=0.004)
    h.box((0.26, 0.045, 0.05), (0, 0.14, -0.205), "ffffff", "glow", bevel=0)
    h.box((0.31, 0.06, 0.13), (0, 0.19, -0.16), "8a5236", "plain", bevel=0.02)
    h.ball(0.18, (0, 0.17, -0.03), "c23b2e", "cloth", size=(1, 0.75, 1.05), keep=lambda c: c.y > 0.0)
    for i, side in ((0, 1), (1, -1)):
        m.arms[i].ball(0.22, (0.03 * side, 0.03, 0), "8a3a22", "metal", keep=lambda c: c.y > -0.09)
        m.arms[i].ring(0.20, 0.022, (0.03 * side, -0.05, 0), "ffffff", "glow", sides=14)
        for a in range(5):
            m.arms[i].cyl(0.02, 0.04, (0.03 * side + math.cos(a * 1.25) * 0.13, 0.19, math.sin(a * 1.25) * 0.13), "c9a24a", "metal", sides=6)
    m.fores[0].cyl(0.14, 0.22, (0, -0.12, 0), "4a5058", "metal", sides=10, bevel=0.02)
    a = m.part("trident", (0, -0.08, 0), m.hands[0])
    a.box((0.10, 1.05, 0.10), (0, -0.34, 0), "4a5058", "metal", bevel=0.02)
    a.box((0.52, 0.09, 0.09), (0, 0.04, 0), "5e6670", "metal", bevel=0.02)
    a.ring(0.36, 0.06, (0, -0.52, 0), "5e6670", "metal", turn=(90, 0, 0), sides=20, sweep=180)
    for x in (-0.36, 0.36):
        a.cut([(-0.12, -0.02), (0.12, -0.02), (0.0, 0.22)], 0.12, (x, -0.52, 0), "8a3a22", "metal", axis="z", bevel=0.015)
    a.box((0.03, 0.60, 0.115), (0, -0.34, 0), "ffffff", "glow", bevel=0)
    m.save()


def kingfisher():
    """Kingfisher: a thin sniper with a beaked mask and a coat of blade feathers."""
    m = Person("boss_kingfisher", 0.95)
    m.limbs("16695f", "1d2a26", "20413a", "1d2a26", pad="e58a3a", thick=0.85)
    m.hips.box((0.32, 0.20, 0.22), (0, 0, 0), "20413a", "cloth", bevel=0.05)
    m.hips.box((0.36, 0.06, 0.26), (0, 0.08, 0), "e58a3a", "rubber", bevel=0.01)
    t = m.torso
    t.box((0.36, 0.46, 0.23), (0, 0.22, 0), "16695f", "cloth", bevel=0.06, top=(1.2, 1))
    t.cut([(-0.14, 0.14), (0.14, 0.14), (0.06, -0.16), (-0.06, -0.16)], 0.05, (0, 0.27, -0.13), "e58a3a", "plate", axis="z", bevel=0.012)
    t.box((0.12, 0.02, 0.012), (0, 0.32, -0.162), "ffffff", "glow", bevel=0)
    t.box((0.26, 0.34, 0.12), (0, 0.24, 0.17), "1d2a26", "metal", bevel=0.03)
    for side, mark in ((1, "R"), (-1, "L")):
        wing = m.part("wing" + mark, (0.13 * side, 0.36, 0.20), t)
        for i in range(6):
            long = 0.95 - i * 0.09
            wing.cut([(0, 0.05), (long * 0.85 * side, 0.03), (long * side, -0.03), (long * 0.8 * side, -0.07), (0, -0.05)][::side], 0.018, (0, 0, i * 0.022), ["2bb59c", "16695f", "1f8f7c"][i % 3], "plate", turn=(0, 0, (-14 - i * 15) * side), axis="z", bevel=0.003)
        wing.box((0.50, 0.018, 0.02), (0.30 * side, -0.07, -0.015), "ffffff", "glow", turn=(0, 0, -14 * side), bevel=0)
    h = m.head
    h.cyl(0.055, 0.12, (0, 0.03, 0.01), "1d2a26", "rubber", sides=8)
    h.ball(0.15, (0, 0.17, 0.01), "2bb59c", "plate", size=(0.95, 1.05, 1.15))
    h.cut([(-0.10, 0.045), (-0.46, -0.03), (-0.10, -0.06)], 0.09, (0, 0.15, 0), "e58a3a", "plate", bevel=0.012)
    h.ball(0.055, (0.085, 0.20, -0.10), "ffffff", "glow", detail=1, mirror=True)
    h.ring(0.06, 0.013, (0.095, 0.20, -0.105), "1d2a26", "metal", turn=(90, -35, 0), sides=10, mirror=True)
    for i in range(4):
        h.cut([(0.02, 0.03), (0.30 - i * 0.03, 0.14 - i * 0.02), (0.04, -0.03)], 0.02, (0, 0.27 - i * 0.035, 0.02), "2bb59c" if i % 2 else "e58a3a", "plate", turn=(-20 + i * 16, 0, 0), bevel=0.003)
    g = m.part("trident", (0, -0.05, -0.05), m.hands[0])
    g.box((0.06, 0.10, 0.70), (0, 0, -0.10), "1d2a26", "plate", bevel=0.012)
    g.cyl(0.02, 0.95, (0, 0.015, -0.88), "4a5058", "metal", turn=(90, 0, 0), sides=8)
    g.box((0.055, 0.05, 0.14), (0, 0.015, -1.38), "e58a3a", "metal")
    g.cyl(0.04, 0.30, (0, 0.10, -0.12), "1d2a26", "metal", turn=(90, 0, 0), sides=10)
    g.cyl(0.032, 0.01, (0, 0.10, -0.275), "ffffff", "glow", turn=(90, 0, 0), sides=10)
    g.box((0.064, 0.02, 0.50), (0, -0.01, -0.12), "ffffff", "glow", bevel=0)
    m.save()


def owner():
    """The Owner: a gold deep-sea helmet on a very good suit."""
    m = Person("boss_owner", 1.1)
    m.limbs("f1ead8", "c9a24a", "f1ead8", "2a1a14", thick=1.05)
    m.hips.box((0.38, 0.20, 0.26), (0, 0, 0), "f1ead8", "cloth", bevel=0.05)
    m.hips.box((0.41, 0.06, 0.29), (0, 0.08, 0), "2a1a14", "rubber", bevel=0.01)
    for x in (-0.12, 0.12):
        m.hips.box((0.22, 0.34, 0.03), (x, -0.10, 0.14), "f1ead8", "cloth", turn=(-8, 0, x * 25), bevel=0.01)
    t = m.torso
    t.box((0.46, 0.46, 0.29), (0, 0.22, 0), "f1ead8", "cloth", bevel=0.07, top=(1.15, 1))
    t.cut([(-0.10, 0.20), (0.10, 0.20), (0.0, -0.14)], 0.03, (0, 0.24, -0.145), "7a1626", "cloth", axis="z", bevel=0.004)
    t.box((0.045, 0.24, 0.02), (0, 0.28, -0.165), "c9a24a", "cloth", bevel=0.008)
    t.box((0.10, 0.36, 0.03), (0.12, 0.27, -0.15), "ddd2b8", "cloth", turn=(0, 0, 15), mirror=True, bevel=0.01)
    t.cyl(0.02, 0.012, (0, 0.08, -0.155), "c9a24a", "metal", turn=(90, 0, 0), sides=8)
    # A heavy red cape.
    for i in range(5):
        x = (i - 2) * 0.13
        t.box((0.15, 1.10, 0.03), (x * 1.15, -0.10, 0.20 + abs(i - 2) * -0.02), "7a1626" if i % 2 else "931b2e", "cloth", turn=(-7, 0, x * 14), bevel=0.01)
    t.ring(0.19, 0.06, (0, 0.47, 0.02), "c9a24a", "metal", sides=16)
    for i, side in ((0, 1), (1, -1)):
        m.arms[i].box((0.24, 0.07, 0.25), (0.03 * side, 0.05, 0), "c9a24a", "metal", bevel=0.02)
        for k in range(5):
            m.arms[i].box((0.022, 0.09, 0.022), (0.14 * side, 0.0, -0.09 + k * 0.045), "c9a24a", "metal", bevel=0)
    h = m.head
    h.ball(0.225, (0, 0.18, 0), "e0b545", "metal", detail=3)
    for turn, spot in (((90, 0, 0), (0, 0.18, -0.20)), ((90, 70, 0), (-0.19, 0.18, -0.07)), ((90, -70, 0), (0.19, 0.18, -0.07))):
        h.ring(0.10 if spot[0] == 0 else 0.07, 0.022, spot, "9a7626", "metal", turn=turn, sides=14)
    h.cyl(0.095, 0.03, (0, 0.18, -0.205), "ffffff", "glow", turn=(90, 0, 0), sides=14)
    for x in (-0.05, 0.0, 0.05):
        h.box((0.012, 0.19, 0.02), (x, 0.18, -0.228), "9a7626", "metal", bevel=0)
    for i in range(7):
        a = math.tau * i / 7
        h.cyl(0.026, 0.16, (math.sin(a) * 0.14, 0.42, math.cos(a) * 0.14), "e0b545", "metal", turn=(0, 0, 0), sides=5, top=0.004)
        h.ball(0.017, (math.sin(a) * 0.14, 0.505, math.cos(a) * 0.14), "ff3050", "lit", detail=0)
    h.ring(0.14, 0.024, (0, 0.36, 0), "e0b545", "metal", sides=16)
    c = m.part("trident", (0, -0.05, 0), m.hands[0])
    c.cyl(0.02, 1.0, (0, -0.30, 0), "2a1a14", "wood", sides=8)
    c.ball(0.06, (0, 0.22, 0), "ffffff", "glow", detail=2)
    c.ring(0.05, 0.014, (0, 0.17, 0), "e0b545", "metal", sides=10)
    m.save()


only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for make in (diver, hero, raider, seller, scrapper, gunner, enforcer, skimmer, welder, mine_crab, eel, turret, drone, warden, static, anchor, kingfisher, owner):
    if not only or make.__name__ in only:
        make()
