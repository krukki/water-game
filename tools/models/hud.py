"""The display: a frame of rust and coral, a heart that lives in a jar, and one round for each gun.

The frame and the menu panels are rendered here to pictures. The heart and the rounds are models.
"""
import math
import os
import random
import sys

import bpy

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import HERE, Model

PICTURES = os.path.normpath(os.path.join(HERE, "..", "..", "game", "art", "textures"))
r = random.Random(21)
METALS = ["3f6a66", "2c4a50", "557a68", "7a4630", "8a5a34", "33525c", "4a3c50"]
CORALS = ["ff6a5a", "ff9a4a", "e0407a", "ffb4a0", "c83a5a"]
BONE = ["e8dcb8", "d6c49a", "f2ead0"]


def coral(m, x, y, size, count, spread=1.0):
    for _ in range(count):
        a, d = r.uniform(0, math.tau), r.uniform(0, size) * spread
        s = r.uniform(0.10, 0.26) * size
        px, py = x + math.cos(a) * d, y + math.sin(a) * d
        kind = r.random()
        if kind < 0.45:
            m.ball(s, (px, py, r.uniform(0.2, 0.55)), r.choice(CORALS), "plain", size=(1, r.uniform(0.7, 1.2), 0.8), detail=2)
        elif kind < 0.75:
            # A barnacle: a rough cone with a hole.
            m.cyl(s * 0.9, s * 1.1, (px, py, 0.55), r.choice(BONE), "plate", turn=(90 + r.uniform(-35, 35), r.uniform(-35, 35), 0), sides=8, top=s * 0.45)
            m.cyl(s * 0.36, s * 1.16, (px, py, 0.56), "2a1a20", "rubber", turn=(90 + r.uniform(-35, 35), r.uniform(-35, 35), 0), sides=8, top=s * 0.34)
        else:
            points = [(px, py, 0.4)]
            for _ in range(3):
                q = points[-1]
                points.append((q[0] + r.uniform(-0.16, 0.16) * size, q[1] + r.uniform(-0.02, 0.24) * size * (1 if y < 0 else -1), q[2] + 0.12))
            m.tube(points, 0.05 * size, r.choice(CORALS), "plain", end=0.02)


def frame():
    m = Model("frame")
    b = m.part("body")
    W, H = 8.0, 4.5
    sides = [((-W, H), (W, H), (0, -1)), ((W, H), (W, -H), (-1, 0)), ((W, -H), (-W, -H), (0, 1)), ((-W, -H), (-W, H), (1, 0))]
    for (x0, y0), (x1, y1), (nx, ny) in sides:
        length = math.hypot(x1 - x0, y1 - y0)
        count = int(length / 0.27)
        tall = abs(nx) > 0
        for i in range(count + 1):
            t = i / count
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            near = min(t, 1 - t) * length
            swell = 1 + 0.55 * math.exp(-near / 0.9) + 0.18 * math.sin(i * 1.7) * math.sin(i * 0.31)
            deep = 0.20 * swell
            b.ball(0.25 * swell, (x + nx * 0.06, y + ny * 0.06, 0), r.choice(METALS), "metal", size=(1.15 if tall else 0.55, 0.55 if tall else 1.15, 0.9), detail=2)
            # Ribs that grow inward, like something is wearing the metal.
            if i % 2:
                far = deep + r.uniform(0.10, 0.26) * swell
                b.tube([(x + nx * 0.02, y + ny * 0.02, 0.25), (x + nx * far * 0.7, y + ny * far * 0.7, 0.30), (x + nx * far + ny * 0.05, y + ny * far + nx * 0.05, 0.12)], 0.055 * swell, r.choice(BONE), "plate", end=0.012)
        for k, colour in enumerate(["15171b", "8a2a3a", "2a2f3a"]):
            points = []
            for i in range(34):
                t = i / 33
                wave = 0.10 + 0.07 * k + 0.05 * math.sin(t * length * (1.7 + k * 0.6) + k * 2)
                points.append((x0 + (x1 - x0) * t + nx * wave, y0 + (y1 - y0) * t + ny * wave, 0.34 + 0.05 * k + 0.06 * math.cos(t * length * 2.3 + k)))
            b.tube(points, 0.045 - k * 0.006, colour, "rubber", sides=7)
    coral(b, -W + 0.15, H - 0.15, 0.95, 20)
    coral(b, W - 0.15, H - 0.15, 0.95, 20)
    coral(b, -W + 0.1, -H + 1.95, 0.55, 9)
    coral(b, W - 0.1, -H + 1.95, 0.55, 9)
    for x in (-5.2, 5.3, 2.9, -2.8):
        coral(b, x, H - 0.05, 0.34, 6)
    for y in (0.4, -0.9):
        coral(b, -W + 0.05, y, 0.36, 5)
        coral(b, W - 0.05, y + 0.5, 0.36, 5)

    # The clock plate, with five lamps for the danger.
    b.box((3.5, 0.86, 0.3), (0, 4.12, 0.42), "c9973a", "metal", bevel=0.12)
    b.box((2.30, 0.60, 0.2), (0, 4.12, 0.54), "101c22", "rubber", bevel=0.05)
    for x in (-1.45, 1.45):
        for y in (3.87, 4.37):
            b.cyl(0.06, 0.1, (x, y, 0.58), "7a5218", "metal", turn=(90, 0, 0), sides=6)
    b.box((2.5, 0.32, 0.24), (0, 3.60, 0.36), "7a4630", "metal", bevel=0.10)
    for i in range(5):
        x = (i - 2) * 0.46
        b.ring(0.125, 0.036, (x, 3.60, 0.50), "c9973a", "metal", turn=(90, 0, 0), sides=14)
        b.ball(0.11, (x, 3.60, 0.45), "1a1016", "glass", size=(1, 1, 0.6))
    # Sockets for the jar and for the round, and a plate for each number.
    for side in (-1, 1):
        x, y = 6.78 * side, -3.32
        b.ring(1.0, 0.15, (x, y, 0.36), "c9973a", "metal", turn=(90, 0, 0), sides=26)
        b.ring(0.88, 0.07, (x, y, 0.42), "7a4630", "metal", turn=(90, 0, 0), sides=26)
        b.cyl(0.92, 0.06, (x, y, 0.10), "0c1418", "rubber", turn=(90, 0, 0), sides=26)
        for i in range(8):
            a = i * math.tau / 8 + 0.2
            b.cyl(0.075, 0.12, (x + math.cos(a) * 1.0, y + math.sin(a) * 1.0, 0.52), "7a5218", "metal", turn=(90, 0, 0), sides=6)
        b.box((2.35, 0.94, 0.26), (4.72 * side, -3.86, 0.22), "3f6a66", "metal", bevel=0.10)
        b.box((2.02, 0.68, 0.2), (4.68 * side, -3.86, 0.30), "101c22", "rubber", bevel=0.05)
        coral(b, 7.75 * side, -4.25, 0.55, 12)
    # A slot for the surge, above the left plate, and a tray for the abilities.
    b.box((2.35, 0.24, 0.2), (-4.72, -3.24, 0.20), "7a4630", "metal", bevel=0.06)
    b.box((2.10, 0.13, 0.14), (-4.72, -3.24, 0.26), "101c22", "rubber", bevel=0.02)
    b.box((6.5, 0.70, 0.26), (0, -4.14, 0.16), "2c4a50", "metal", bevel=0.09)
    for x in (-3.1, 3.1):
        b.cyl(0.055, 0.1, (x, -4.14, 0.32), "c9973a", "metal", turn=(90, 0, 0), sides=6)
    m.save(export=False)
    render("hud_frame", 16, 9, 1280, 720)


def panel(name, wide, high, metal, inside, edge, pixels):
    """A plate with a thick rim, which the game stretches from its middle."""
    m = Model(name)
    b = m.part("body")
    b.box((wide, high, 0.3), (0, 0, 0), metal, "metal", bevel=min(0.10, high * 0.16))
    b.box((wide - edge * 2, high - edge * 2, 0.2), (0, 0, 0.09), inside, "rubber", bevel=0.03)
    if edge > 0.15:
        for x in (-1, 1):
            for y in (-1, 1):
                b.cyl(0.06, 0.1, (x * (wide / 2 - edge / 2), y * (high / 2 - edge / 2), 0.18), "7a5218", "metal", turn=(90, 0, 0), sides=6)
    m.save(export=False)
    render(name, wide, high, int(wide * pixels), int(high * pixels))


def render(name, wide, high, across, down):
    """Lights whatever is in the scene from the top left, and saves it with a clear background."""
    for paint in bpy.data.materials:
        tree = paint.node_tree
        if tree is None:
            paint.use_nodes = True
            tree = paint.node_tree
        tree.nodes.clear()
        out = tree.nodes.new("ShaderNodeOutputMaterial")
        skin = tree.nodes.new("ShaderNodeBsdfPrincipled")
        colour = tree.nodes.new("ShaderNodeVertexColor")
        colour.layer_name = "Col"
        noise = tree.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 5.5
        noise.inputs["Detail"].default_value = 6
        ramp = tree.nodes.new("ShaderNodeValToRGB")
        ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = 0.40, 0.62
        ramp.color_ramp.elements[0].color = (0.35, 0.22, 0.16, 1) if paint.name == "metal" else (0.55, 0.45, 0.5, 1)
        ramp.color_ramp.elements[1].color = (1.25, 1.25, 1.2, 1)
        mix = tree.nodes.new("ShaderNodeMix")
        mix.data_type, mix.blend_type = "RGBA", "MULTIPLY"
        mix.inputs[0].default_value = 0.85
        tree.links.new(noise.outputs["Fac"], ramp.inputs[0])
        tree.links.new(colour.outputs["Color"], mix.inputs[6])
        tree.links.new(ramp.outputs[0], mix.inputs[7])
        tree.links.new(mix.outputs[2], skin.inputs["Base Color"])
        bump = tree.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.35
        bump.inputs["Distance"].default_value = 0.08
        tree.links.new(noise.outputs["Fac"], bump.inputs["Height"])
        tree.links.new(bump.outputs["Normal"], skin.inputs["Normal"])
        skin.inputs["Metallic"].default_value = 0.55 if paint.name == "metal" else 0.0
        skin.inputs["Roughness"].default_value = {"metal": 0.34, "plain": 0.25, "plate": 0.4, "glass": 0.05}.get(paint.name, 0.55)
        tree.links.new(skin.outputs[0], out.inputs[0])
    scene = bpy.context.scene
    camera = bpy.data.objects.new("eye", bpy.data.cameras.new("eye"))
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = max(wide, high)
    camera.location, camera.rotation_euler = (0, -20, 0), (math.pi / 2, 0, 0)
    scene.collection.objects.link(camera)
    scene.camera = camera
    for energy, turn, colour in ((4.5, (50, 0, -38), (1, 0.93, 0.8)), (1.6, (115, 0, 60), (0.45, 0.8, 1)), (1.2, (75, 0, 150), (1, 0.4, 0.7))):
        sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
        sun.data.energy, sun.data.color, sun.data.angle = energy, colour, 0.15
        sun.rotation_euler = [math.radians(a) for a in turn]
        scene.collection.objects.link(sun)
    sky = bpy.data.worlds.new("sky")
    scene.world = sky
    sky.use_nodes = True
    sky.node_tree.nodes["Background"].inputs[0].default_value = (0.35, 0.5, 0.62, 1)
    sky.node_tree.nodes["Background"].inputs[1].default_value = 0.7
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 40
    scene.cycles.use_denoising = False
    scene.render.film_transparent = True
    scene.view_settings.view_transform = "Standard"
    scene.render.resolution_x, scene.render.resolution_y, scene.render.resolution_percentage = across, down, 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.render.filepath = os.path.join(PICTURES, name + ".png")
    bpy.ops.render.render(write_still=True)
    print("PICTURE", name)


def heart():
    """It has a face, it beats, and it is not well."""
    m = Model("hud_heart")
    base = m.part("base")
    base.cyl(0.80, 0.16, (0, -0.92, 0), "c9973a", "metal", sides=18, bevel=0.03)
    base.cyl(0.70, 0.12, (0, 0.98, 0), "c9973a", "metal", sides=18, bevel=0.03)
    base.cyl(0.24, 0.14, (0, 1.10, 0), "7a4630", "metal", sides=10, bevel=0.02)
    liquid = m.part("liquid", (0, -0.84, 0))
    liquid.cyl(0.68, 1.74, (0, 0.87, 0), "ffffff", "tint", sides=18)
    glass = m.part("glass")
    glass.cyl(0.74, 1.78, (0, 0.03, 0), "bfeaf0", "glass", sides=18)
    b = m.part("heart", (0, 0.05, 0))
    b.ball(0.34, (0.15, 0.16, 0), "ffffff", "tint", size=(0.95, 1.0, 0.9), detail=3)
    b.ball(0.32, (-0.16, 0.15, 0.02), "ffffff", "tint", size=(0.95, 1.0, 0.9), detail=3)
    b.ball(0.38, (0, -0.06, 0), "ffffff", "tint", size=(0.95, 1.05, 0.85), detail=3)
    b.ball(0.22, (0.03, -0.32, 0), "ffffff", "tint", size=(0.9, 1.1, 0.8), detail=2)
    b.tube([(0.02, 0.36, 0), (0.0, 0.58, -0.02), (0.16, 0.68, 0.0), (0.27, 0.58, 0.04)], 0.095, "c83a5a", "plain", sides=9, end=0.075)
    b.tube([(-0.17, 0.38, 0.03), (-0.20, 0.55, 0.05), (-0.28, 0.64, 0.02)], 0.065, "4a6ae0", "plain", sides=8, end=0.05)
    b.tube([(0.10, 0.36, -0.05), (0.02, 0.50, -0.14), (-0.10, 0.60, -0.16)], 0.055, "c83a5a", "plain", sides=8)
    for points in ([(0.30, 0.25, 0.24), (0.18, 0.05, 0.33), (0.22, -0.15, 0.27)], [(-0.36, 0.16, 0.20), (-0.30, -0.04, 0.27), (-0.18, -0.24, 0.24)], [(0.02, 0.24, 0.30), (0.0, 0.10, 0.34)]):
        b.tube(points, 0.018, "4a6ae0", "plain", sides=6, end=0.007)
    eyes = m.part("eyes", (0, 0.02, 0.27), b)
    eyes.ball(0.105, (0.135, 0, 0.03), "fff6d8", "plain", detail=3, mirror=True)
    pupils = m.part("pupils", (0, 0, 0.105), eyes)
    pupils.ball(0.050, (0.135, 0, 0.0), "15171b", "plain", size=(1, 1.25, 0.6), detail=2, mirror=True)
    lids = m.part("lids", (0, 0, 0.03), eyes)
    lids.ball(0.116, (0.135, 0, 0), "ffffff", "tint", detail=2, mirror=True, keep=lambda c: c.y > 0.01)
    mouth = m.part("mouth", (0, -0.17, 0.32), b)
    mouth.tube([(-0.08, 0.02, 0), (0, -0.02, 0.01), (0.08, 0.02, 0)], 0.016, "5a1020", "plain", sides=6)
    for i, x in enumerate((-0.16, -0.05, 0.07, 0.17)):
        t = m.part("arm%d" % i, (x, -0.40, 0), b)
        t.tube([(0, 0.05, 0), (x * 0.3, -0.14, 0.02), (x * 0.1, -0.26, -0.02), (x * 0.6, -0.36, 0)], 0.045, "c83a5a", "plain", sides=7, end=0.012)
    m.save()


def rounds():
    def cartridge(name, wide, case, neck, tip, colour, brass="e8b83a", bottle=False):
        m = Model(name)
        b = m.part("body")
        low = -(case + tip) / 2
        b.cyl(wide * 1.04, 0.07, (0, low + 0.035, 0), brass, "metal", sides=16)
        b.cyl(wide * 0.86, 0.05, (0, low + 0.09, 0), "8a5a14", "metal", sides=16)
        b.cyl(wide, case, (0, low + 0.11 + case / 2, 0), brass, "metal", sides=16, bevel=0.008)
        top = low + 0.11 + case
        if bottle:
            b.cyl(wide, 0.16, (0, top + 0.08, 0), brass, "metal", sides=16, top=neck)
            b.cyl(neck, 0.12, (0, top + 0.21, 0), brass, "metal", sides=16)
            top += 0.27
        b.cyl(neck * 0.94, tip * 0.45, (0, top + tip * 0.22, 0), colour, "metal", sides=16)
        b.cyl(neck * 0.94, tip * 0.6, (0, top + tip * 0.74, 0), colour, "metal", sides=16, top=neck * 0.22)
        b.box((0.02, case * 0.5, 0.02), (0, low + 0.11 + case / 2, wide), "ffffff", "glow", bevel=0)
        m.save()

    cartridge("round_glock", 0.27, 0.62, 0.26, 0.42, "e07a3a")
    cartridge("round_deagle", 0.33, 0.78, 0.31, 0.46, "f2f2e0")
    cartridge("round_ak47", 0.24, 0.72, 0.17, 0.48, "e07a3a", brass="6a8a4a", bottle=True)
    m = Model("round_shotgun")
    b = m.part("body")
    b.cyl(0.36, 0.06, (0, -0.72, 0), "e8b83a", "metal", sides=16)
    b.cyl(0.33, 0.30, (0, -0.55, 0), "e8b83a", "metal", sides=16, bevel=0.01)
    b.cyl(0.32, 0.98, (0, 0.08, 0), "e02a3a", "plain", sides=16)
    b.ring(0.27, 0.05, (0, 0.57, 0), "b01a2a", "plain", sides=16)
    for i in range(7):
        a = i * math.tau / 6
        b.ball(0.085, (math.cos(a) * 0.17 * (i < 6), 0.56, math.sin(a) * 0.17 * (i < 6)), "8a93a3", "metal", detail=1)
    b.box((0.30, 0.34, 0.02), (0, 0.10, 0.32), "ffffff", "glow", bevel=0)
    m.save()


words = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["models", "frame", "panels"]
if "models" in words:
    heart()
    rounds()
if "frame" in words:
    frame()
if "panels" in words:
    panel("ui_panel", 4.0, 3.0, "7a4630", "0e181e", 0.20, 80)
    panel("ui_button", 3.0, 0.6, "2c4a50", "16262e", 0.05, 80)
    panel("ui_button_hot", 3.0, 0.6, "c9973a", "5a2030", 0.05, 80)
    panel("ui_button_off", 3.0, 0.6, "2a2c34", "14161b", 0.05, 80)
