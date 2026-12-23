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
    """You, the rivals and the crew: a patched wetsuit, a heavy jacket and a round visor."""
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


for make in (diver, scrapper, gunner, enforcer, skimmer, turret, drone, warden, static, anchor, kingfisher, owner):
    make()
