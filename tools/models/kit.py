"""A small modelling kit for Blender. Everything is written in the game's own directions:
x is right, y is up, and forward is minus z. One unit is one metre.

    blender --background --python tools/models/people.py
"""
import math
import os
import random

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, "..", "..", "game", "art", "models"))
SURFACES = ["metal", "plate", "cloth", "rubber", "wood", "tint", "glow", "lit", "glass", "plain"]
TO_BLENDER = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))
rng = random.Random(7)


def hexed(text):
    """A colour such as "c0562a" as linear light, which is what the file format wants."""
    parts = [int(text[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple(p / 12.92 if p <= 0.04045 else ((p + 0.055) / 1.055) ** 2.4 for p in parts)


class Part:
    """One rigid piece. Its shapes are placed relative to its pivot."""

    def __init__(self, name, pivot=(0, 0, 0), parent=None):
        self.name, self.pivot, self.parent = name, Vector(pivot), parent
        self.mesh = bmesh.new()
        self.colour = self.mesh.loops.layers.float_color.new("Col")
        self.uv = self.mesh.loops.layers.uv.new("UV")

    def world(self):
        return self.pivot + (self.parent.world() if self.parent else Vector())

    def _take(self, shape, at, turn, colour, surface, shade, mirror):
        """Copies a finished shape into this piece, once or on both sides."""
        base = hexed(colour)
        move = Matrix.Translation(Vector(at)) @ Euler([math.radians(a) for a in turn], "YXZ").to_matrix().to_4x4()
        for side in ((1, -1) if mirror else (1,)):
            points = {}
            low = min(v.co.y for v in shape.verts)
            high = max(v.co.y for v in shape.verts)
            for v in shape.verts:
                spot = move @ v.co
                points[v] = self.mesh.verts.new((spot.x * side, spot.y, spot.z))
            for face in shape.faces:
                corners = [points[l.vert] for l in face.loops]
                heights = [l.vert.co.y for l in face.loops]
                if side < 0:
                    corners.reverse()
                    heights.reverse()
                made = self.mesh.faces.new(corners)
                made.smooth = True
                made.material_index = SURFACES.index(surface)
                made.normal_update()
                axis = max(range(3), key=lambda i: abs(made.normal[i]))
                u, w = [(2, 1), (0, 2), (0, 1)][axis]
                jitter = 1 + rng.uniform(-0.05, 0.05)
                for loop, height in zip(made.loops, heights):
                    # Darker towards the bottom of each shape: cheap, soft shadowing.
                    fade = 1.0
                    if shade and surface not in ("glow", "lit"):
                        fade = (0.72 + 0.34 * ((height - low) / (high - low) if high > low else 1)) * jitter
                    loop[self.colour] = (base[0] * fade, base[1] * fade, base[2] * fade, 1)
                    loop[self.uv].uv = (loop.vert.co[u], loop.vert.co[w])
        shape.free()

    def box(self, size, at=(0, 0, 0), colour="808080", surface="metal", turn=(0, 0, 0), bevel=0.015, top=(1, 1), slide=(0, 0), mirror=False, shade=True):
        """A box with softened edges. `top` narrows its upper face, `slide` moves it."""
        shape = bmesh.new()
        bmesh.ops.create_cube(shape, size=1)
        for v in shape.verts:
            v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
            if v.co.y > 0:
                v.co.x = v.co.x * top[0] + slide[0]
                v.co.z = v.co.z * top[1] + slide[1]
        bevel = min(bevel, min(size) * 0.45)
        if bevel > 0:
            bmesh.ops.bevel(shape, geom=shape.edges[:], offset=bevel, segments=1, affect="EDGES")
        self._take(shape, at, turn, colour, surface, shade, mirror)
        return self

    def cyl(self, radius, height, at=(0, 0, 0), colour="808080", surface="metal", turn=(0, 0, 0), sides=10, top=None, bevel=0.0, mirror=False, shade=True, squash=1.0):
        shape = bmesh.new()
        bmesh.ops.create_cone(shape, cap_ends=True, segments=sides, radius1=radius, radius2=radius if top is None else max(top, 0.0005), depth=height)
        bmesh.ops.rotate(shape, verts=shape.verts, matrix=Matrix.Rotation(-math.pi / 2, 3, "X"))
        for v in shape.verts:
            v.co.z *= squash
        if bevel > 0:
            rims = [e for e in shape.edges if abs(e.verts[0].co.y - e.verts[1].co.y) < 1e-5]
            bmesh.ops.bevel(shape, geom=rims, offset=bevel, segments=1, affect="EDGES")
        self._take(shape, at, turn, colour, surface, shade, mirror)
        return self

    def ball(self, radius, at=(0, 0, 0), colour="808080", surface="metal", size=(1, 1, 1), turn=(0, 0, 0), detail=2, mirror=False, shade=True, keep=None):
        """`keep` drops the faces for which it returns False, for domes and bowls."""
        shape = bmesh.new()
        bmesh.ops.create_uvsphere(shape, u_segments=6 + detail * 3, v_segments=4 + detail * 2, radius=radius)
        bmesh.ops.rotate(shape, verts=shape.verts, matrix=Matrix.Rotation(-math.pi / 2, 3, "X"))
        for v in shape.verts:
            v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        if keep:
            bmesh.ops.delete(shape, geom=[f for f in shape.faces if not keep(f.calc_center_median())], context="FACES")
        self._take(shape, at, turn, colour, surface, shade, mirror)
        return self

    def tube(self, points, radius, colour="202020", surface="rubber", sides=6, mirror=False, shade=False, end=None, closed=False):
        """A hose, cable or pipe through some points."""
        path = [Vector(p) for p in points]
        shape = bmesh.new()
        rings = []
        count = len(path)
        side = None
        for i, spot in enumerate(path):
            before = path[i - 1] if i or closed else spot
            after = path[(i + 1) % count] if i + 1 < count or closed else spot
            way = (after - before).normalized()
            if side is None:
                side = way.cross(Vector((0, 1, 0)))
                if side.length < 0.1:
                    side = way.cross(Vector((1, 0, 0)))
            side = (side - way * side.dot(way)).normalized()
            up = side.cross(way)
            r = radius + ((end - radius) * i / (count - 1) if end is not None else 0)
            rings.append([shape.verts.new(spot + (side * math.cos(a) + up * math.sin(a)) * r) for a in [math.tau * k / sides for k in range(sides)]])
        for i in range(count if closed else count - 1):
            a, b = rings[i], rings[(i + 1) % count]
            for k in range(sides):
                shape.faces.new((a[k], a[(k + 1) % sides], b[(k + 1) % sides], b[k]))
        if not closed:
            shape.faces.new(rings[0][::-1])
            shape.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(shape, faces=shape.faces)
        self._take(shape, (0, 0, 0), (0, 0, 0), colour, surface, shade, mirror)
        return self

    def ring(self, radius, thick, at=(0, 0, 0), colour="808080", surface="metal", turn=(0, 0, 0), sides=16, sweep=360, mirror=False, squash=1.0):
        """A ring lying flat. `sweep` below 360 makes an arc."""
        steps = max(3, int(sides * sweep / 360))
        spots = [(math.cos(math.radians(sweep * i / steps)) * radius, 0, math.sin(math.radians(sweep * i / steps)) * radius * squash) for i in range(steps + (0 if sweep == 360 else 1))]
        turned = Matrix.Translation(Vector(at)) @ Euler([math.radians(a) for a in turn], "YXZ").to_matrix().to_4x4()
        return self.tube([turned @ Vector(s) for s in spots], thick, colour, surface, 6, mirror, False, None, sweep == 360)

    def cut(self, outline, thick, at=(0, 0, 0), colour="808080", surface="metal", turn=(0, 0, 0), bevel=0.004, mirror=False, shade=True, axis="x"):
        """A flat outline given a thickness. Points are (z, y) seen from the side, or (x, y) with axis "z"."""
        shape = bmesh.new()
        flat = [shape.verts.new((-thick / 2, y, z) if axis == "x" else (z, y, -thick / 2)) for z, y in outline]
        face = shape.faces.new(flat)
        moved = bmesh.ops.extrude_face_region(shape, geom=[face])
        way = Vector((thick, 0, 0) if axis == "x" else (0, 0, thick))
        bmesh.ops.translate(shape, vec=way, verts=[g for g in moved["geom"] if isinstance(g, bmesh.types.BMVert)])
        bmesh.ops.recalc_face_normals(shape, faces=shape.faces)
        if bevel > 0:
            rims = [e for e in shape.edges if len(e.link_faces) == 2 and any(len(f.verts) != 4 or abs(f.normal.x if axis == "x" else f.normal.z) > 0.9 for f in e.link_faces)]
            bmesh.ops.bevel(shape, geom=rims, offset=bevel, segments=1, affect="EDGES", clamp_overlap=True)
        bmesh.ops.triangulate(shape, faces=[f for f in shape.faces if len(f.verts) > 4])
        self._take(shape, at, turn, colour, surface, shade, mirror)
        return self


class Model:
    def __init__(self, name):
        self.name = name
        self.parts = []

    def part(self, name, pivot=(0, 0, 0), parent=None):
        made = Part(name, pivot, parent)
        self.parts.append(made)
        return made

    def save(self, export=True):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        paints = [bpy.data.materials.new(name) for name in SURFACES]
        made = {}
        faces = 0
        for part in self.parts:
            mesh = bpy.data.meshes.new(part.name)
            for edge in part.mesh.edges:
                edge.smooth = len(edge.link_faces) == 2 and edge.calc_face_angle(0) < math.radians(38)
            for v in part.mesh.verts:
                v.co = TO_BLENDER @ v.co
            used = sorted({f.material_index for f in part.mesh.faces})
            for face in part.mesh.faces:
                face.material_index = used.index(face.material_index)
            part.mesh.to_mesh(mesh)
            faces += len(mesh.polygons)
            for index in used:
                mesh.materials.append(paints[index])
            if mesh.color_attributes:
                mesh.color_attributes.active_color = mesh.color_attributes[0]
            thing = bpy.data.objects.new(part.name, mesh if used else None)
            bpy.context.collection.objects.link(thing)
            thing.location = TO_BLENDER @ part.pivot
            if part.parent:
                thing.parent = made[part.parent]
            made[part] = thing
            part.mesh.free()
        if not export:
            return
        os.makedirs(OUT, exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, self.name + ".glb"), export_format="GLB", export_yup=True,
                                  export_vertex_color="NAME", export_vertex_color_name="Col", export_all_vertex_colors=False, export_animations=False, export_tangents=False)
        print("MODEL %s: %d pieces, %d faces" % (self.name, len(self.parts), faces))
