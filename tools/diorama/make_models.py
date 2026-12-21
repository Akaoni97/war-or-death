"""Modella miniature, muri, coperture e arredi del diorama con Blender (modulo bpy).

    pip install bpy==5.3.1        (Python 3.13)
    python tools/diorama/make_models.py [nome ...]

Tutto parte da forme semplici smussate. Colore, ombre negli incavi e spigoli schiariti
sono dipinti nei vertici, come su una miniatura vera: un solo materiale per tutto.
Alfa del colore = lucidita (1 opaco, 0 metallo lucido). UV.x = 1 dove va il colore di squadra.
Blender: Z in alto, fronte verso +Y. In Godot: Y in alto, fronte verso -Z.
"""
import math
import random
import sys
from pathlib import Path

import bpy  # prima di bmesh: e bpy a rendere disponibili gli altri moduli
import bmesh
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

OUT = Path(__file__).resolve().parents[2] / "assets/diorama/models"
V = Vector

# Colori sRGB.
SKIN = (0.93, 0.72, 0.56)
GUN = (0.20, 0.21, 0.23)
STEEL = (0.52, 0.54, 0.56)
OLIVE = (0.43, 0.45, 0.30)
KHAKI = (0.70, 0.62, 0.45)
LEATHER = (0.42, 0.28, 0.18)
BOOT = (0.25, 0.21, 0.18)
WHITE = (0.90, 0.89, 0.84)
GREEN = (0.10, 0.55, 0.27)
YELLOW = (0.93, 0.68, 0.10)
BLACK = (0.08, 0.08, 0.09)
WOOD = (0.62, 0.44, 0.26)
CONCRETE = (0.62, 0.61, 0.57)
TEAM = (0.80, 0.80, 0.80)  # tinta nel motore
MATTE, SATIN, METAL = 1.0, 0.6, 0.2


def linear(c):
    return tuple(x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def encode(x):
    x = min(1, max(0, x))
    return x * 12.92 if x <= 0.0031308 else 1.055 * x ** (1 / 2.4) - 0.055


def tint(c, amount):
    return tuple(min(1, max(0, x * amount)) for x in c)


class Model:
    def __init__(self, name, seed=1):
        self.name = name
        self.rng = random.Random(seed)
        self.verts, self.faces, self.colors = [], [], []

    # --- forme -------------------------------------------------------------
    def add(self, bm, matrix, color, gloss=MATTE, team=False, max_edge=0.16):
        for _ in range(4):
            long_edges = [e for e in bm.edges if e.calc_length() > max_edge]
            if not long_edges:
                break
            bmesh.ops.subdivide_edges(bm, edges=long_edges, cuts=1, use_grid_fill=True)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.verts.index_update()
        base = len(self.verts)
        self.verts += [matrix @ v.co for v in bm.verts]
        for f in bm.faces:
            self.faces.append([base + v.index for v in f.verts])
        rgba = linear(color) + (gloss,)
        self.colors += [(rgba, 1.0 if team else 0.0)] * len(bm.verts)
        bm.free()

    def box(self, size, at, color, rot=(0, 0, 0), bevel=0.012, taper=1.0, segments=1, **kw):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        for v in bm.verts:
            k = taper if v.co.z > 0 else 1.0
            v.co = V((v.co.x * size[0] * k, v.co.y * size[1] * k, v.co.z * size[2]))
        bevel = min(bevel, min(size) * 0.45)
        if bevel > 0:
            bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=segments, profile=0.6, affect="EDGES")
        self.add(bm, frame(at, rot), color, **kw)

    def ball(self, size, at, color, rot=(0, 0, 0), detail=2, **kw):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1)
        for v in bm.verts:
            v.co = V((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        self.add(bm, frame(at, rot), color, **kw)

    def dome(self, size, at, color, cut=-0.15, rot=(0, 0, 0), detail=3, **kw):
        """Calotta: elmetti e cappelli."""
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=1)
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        bmesh.ops.bisect_plane(bm, geom=geom, plane_co=(0, 0, cut), plane_no=(0, 0, -1), clear_outer=True)
        bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])
        for v in bm.verts:
            v.co = V((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
        self.add(bm, frame(at, rot), color, **kw)

    def tube(self, a, b, r1, color, r2=None, sides=10, bevel=0.0, **kw):
        """Cilindro o tronco di cono da a a b."""
        a, b = V(a), V(b)
        r2 = r1 if r2 is None else r2
        length = (b - a).length
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=r1, radius2=r2, depth=length)
        if bevel > 0:
            rims = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-5]
            bmesh.ops.bevel(bm, geom=rims, offset=bevel, segments=1, profile=0.6, affect="EDGES")
        turn = (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4()
        self.add(bm, Matrix.Translation((a + b) / 2) @ turn, color, **kw)

    def limb(self, a, b, r1, r2, color, **kw):
        """Tubo con estremita tonde: braccia e gambe."""
        self.tube(a, b, r1, color, r2, sides=10, **kw)
        self.ball((r1,) * 3, a, color, detail=2, **kw)
        self.ball((r2,) * 3, b, color, detail=2, **kw)

    def arm(self, shoulder, hand, color, r=0.052, pole=(0, 0, -1), upper=0.21, lower=0.20, **kw):
        s, h = V(shoulder), V(hand)
        d = h - s
        dist = min(d.length, (upper + lower) * 0.995)
        axis = d.normalized()
        along = (upper ** 2 - lower ** 2 + dist ** 2) / (2 * dist)
        side = V(pole) - axis * V(pole).dot(axis)
        elbow = s + axis * along + side.normalized() * math.sqrt(max(upper ** 2 - along ** 2, 0))
        self.limb(s, elbow, r * 1.12, r, color, **kw)
        self.limb(elbow, h, r, r * 0.80, color, **kw)
        self.ball((r * 0.86, r * 0.95, r * 0.8), h, (0.20, 0.19, 0.18))
        return elbow

    # --- pittura ed esportazione -------------------------------------------
    def paint(self, ground=True, zenith=0.30, rays=28, reach=0.32):
        """Ombra negli incavi, spigoli schiariti, luce dall'alto."""
        tree = BVHTree.FromPolygons(self.verts, self.faces)
        mesh = bpy.data.meshes.new("tmp")
        mesh.from_pydata(self.verts, [], self.faces)
        mesh.update()
        near = [[] for _ in self.verts]
        for e in mesh.edges:
            a, b = e.vertices
            near[a].append(b)
            near[b].append(a)
        dirs = []
        for i in range(rays):
            z = math.sqrt(1 - (i + 0.5) / rays)
            r, t = math.sqrt(1 - z * z), i * 2.399963
            dirs.append(V((r * math.cos(t), r * math.sin(t), z)))
        out = []
        for i, v in enumerate(mesh.vertices):
            n = v.normal
            turn = n.to_track_quat("Z", "Y").to_matrix()
            origin = v.co + n * 0.004
            blocked = 0.0
            for d in dirs:
                w = turn @ d
                hit = tree.ray_cast(origin, w, reach)
                if hit[0] is not None:
                    blocked += 1 - 0.6 * hit[3] / reach
                elif ground and w.z < -0.02 and origin.z / -w.z < reach:
                    blocked += 0.8
            ao = 1 - 0.66 * min(1, blocked / rays * 1.2)
            curve = sum((mesh.vertices[j].co - v.co).normalized().dot(n) for j in near[i]) / max(1, len(near[i]))
            edge = max(0, min(1, (-curve - 0.12) * 2.2))
            dust = 0.92 + 0.16 * noise.noise(v.co * 9)
            light = 1 + zenith * (n.z * 0.5)
            (r, g, b, gloss), team = self.colors[i]
            k = ao * light * dust
            lift = 0.10 * edge * ao
            out.append(((r * k * (1 + 0.45 * edge) + lift * 0.5, g * k * (1 + 0.45 * edge) + lift * 0.48,
                         b * k * (1 + 0.45 * edge) + lift * 0.43, gloss), team))
        bpy.data.meshes.remove(mesh)
        return out

    def export(self, **paint_options):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        colors = self.paint(**paint_options)
        mesh = bpy.data.meshes.new(self.name)
        mesh.from_pydata(self.verts, [], self.faces)
        mesh.update()
        layer = mesh.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
        # Godot tiene i colori di vertice a 8 bit: in sRGB gli scuri non fanno gradini. Decodifica lo shader.
        for i, (rgba, _) in enumerate(colors):
            layer.data[i].color = [encode(c) for c in rgba[:3]] + [rgba[3]]
        uv = mesh.uv_layers.new(name="Team")
        for loop in mesh.loops:
            uv.data[loop.index].uv = (colors[loop.vertex_index][1], 0.5)
        mesh.shade_smooth()
        mesh.set_sharp_from_angle(angle=math.radians(38))
        obj = bpy.data.objects.new(self.name, mesh)
        bpy.context.scene.collection.objects.link(obj)
        path = OUT / f"{self.name}.glb"
        bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_yup=True, export_apply=True,
                                  export_materials="NONE", export_vertex_color="ACTIVE", export_animations=False)
        tris = sum(len(f) - 2 for f in self.faces)
        print(f"{self.name}: {tris} triangoli, {path.stat().st_size // 1024} KB", flush=True)


def frame(at, rot):
    turn = Matrix.Rotation(rot[2], 4, "Z") @ Matrix.Rotation(rot[1], 4, "Y") @ Matrix.Rotation(rot[0], 4, "X")
    return Matrix.Translation(V(at)) @ turn


# === Miniature ==============================================================

def base(m):
    """Basetta tonda: bordo del colore di squadra, sopra terra e macerie."""
    m.tube((0, 0, 0), (0, 0, 0.075), 0.43, TEAM, 0.39, sides=40, bevel=0.012, team=True, gloss=SATIN, max_edge=0.3)
    m.tube((0, 0, 0.07), (0, 0, 0.088), 0.345, (0.36, 0.33, 0.28), 0.335, sides=28, max_edge=0.12)
    for _ in range(15):
        a, r = m.rng.uniform(0, 6.28), m.rng.uniform(0.20, 0.31)
        s = m.rng.uniform(0.014, 0.04)
        m.box((s * 2, s * 1.5, s), (r * math.cos(a), r * math.sin(a), 0.09), tint((0.55, 0.52, 0.46), m.rng.uniform(0.7, 1.15)),
              rot=(m.rng.uniform(-0.4, 0.4), m.rng.uniform(-0.4, 0.4), a), bevel=0.006)


def legs(m, cloth, wide=1.0, stride=0.13, knee=None):
    hip = 0.50
    for side in (-1, 1):
        lead = stride if side < 0 else -stride
        h = V((side * 0.085 * wide, 0, hip))
        k = V((side * 0.125 * wide, lead * 0.75 + 0.045, 0.305))
        f = V((side * 0.145 * wide, lead, 0.13))
        m.limb(h, k, 0.082 * wide, 0.066 * wide, cloth)
        m.limb(k, f, 0.064 * wide, 0.052 * wide, cloth)
        m.box((0.105 * wide, 0.19, 0.085), f + V((side * 0.01, 0.035, 0)), BOOT, rot=(0, 0, -side * 0.22), bevel=0.028, segments=2)
        m.box((0.10 * wide, 0.05, 0.095), k + V((0, 0.052, 0)), knee or tint(cloth, 0.55), bevel=0.018, segments=2)
    m.box((0.27 * wide, 0.19 * wide, 0.13), (0, 0, 0.515), cloth, bevel=0.04, segments=2)
    m.box((0.285 * wide, 0.205 * wide, 0.042), (0, 0, 0.565), LEATHER, bevel=0.010)


def torso(m, cloth, vest, wide=1.0, pouches=3, team_vest=True):
    m.box((0.29 * wide, 0.18 * wide, 0.33), (0, 0, 0.735), cloth, bevel=0.055, segments=2, taper=1.10)
    m.box((0.31 * wide, 0.235 * wide, 0.25), (0, 0.004, 0.755), vest, bevel=0.035, segments=2, team=team_vest)
    for i in range(pouches):
        x = (i - (pouches - 1) / 2) * 0.092 * wide
        m.box((0.076 * wide, 0.05, 0.10), (x, 0.13 * wide, 0.665), KHAKI, bevel=0.012)
        m.box((0.080 * wide, 0.055, 0.025), (x, 0.132 * wide, 0.712), tint(KHAKI, 0.75), bevel=0.006)
    m.limb((0, 0, 0.88), (0, 0.01, 0.95), 0.055, 0.05, SKIN)


def head(m, z=1.03, y=0.02):
    m.ball((0.092, 0.102, 0.112), (0, y, z), SKIN, detail=3)
    m.box((0.03, 0.03, 0.035), (0, y + 0.102, z - 0.008), SKIN, bevel=0.01)
    for side in (-1, 1):
        m.box((0.028, 0.012, 0.014), (side * 0.036, y + 0.098, z + 0.018), BLACK, bevel=0.003)


def rifle(m, grip, length, kind):
    """Arma con l'impugnatura in `grip`, canna verso +Y. Proporzioni caricate: si legge dall'alto."""
    x, y, z = grip
    m.box((0.048, 0.24, 0.075), (x, y + 0.05, z + 0.045), GUN, bevel=0.01, gloss=SATIN)
    m.box((0.032, 0.045, 0.11), (x, y - 0.01, z - 0.03), BLACK, rot=(-0.25, 0, 0), bevel=0.008)
    tip = y + length
    if kind == "assault":
        m.box((0.042, 0.19, 0.095), (x, y - 0.17, z + 0.03), (0.22, 0.21, 0.19), bevel=0.014)
        m.box((0.036, 0.055, 0.15), (x, y + 0.115, z - 0.05), (0.24, 0.24, 0.22), rot=(0.25, 0, 0), bevel=0.008)
        m.box((0.056, 0.18, 0.062), (x, y + 0.25, z + 0.045), (0.28, 0.27, 0.23), bevel=0.012)
        m.tube((x, y + 0.3, z + 0.05), (x, tip, z + 0.05), 0.015, GUN, gloss=METAL)
        m.tube((x, tip - 0.05, z + 0.05), (x, tip + 0.02, z + 0.05), 0.024, STEEL, gloss=METAL)
        m.box((0.03, 0.075, 0.045), (x, y + 0.06, z + 0.108), BLACK, bevel=0.008)
    elif kind == "smg":
        m.box((0.036, 0.13, 0.06), (x, y - 0.12, z + 0.045), GUN, bevel=0.01)
        m.box((0.034, 0.045, 0.17), (x, y + 0.10, z - 0.05), (0.24, 0.24, 0.24), bevel=0.008)
        m.tube((x, y + 0.15, z + 0.05), (x, tip, z + 0.05), 0.024, GUN, gloss=METAL)
    elif kind == "machinegun":
        m.box((0.075, 0.30, 0.115), (x, y + 0.08, z + 0.04), (0.20, 0.21, 0.21), bevel=0.014, gloss=SATIN)
        m.box((0.055, 0.17, 0.10), (x, y - 0.17, z + 0.03), (0.25, 0.20, 0.15), bevel=0.016)
        m.tube((x, y + 0.2, z + 0.06), (x, tip, z + 0.06), 0.036, GUN, sides=12, gloss=METAL)
        for i in range(5):
            m.tube((x, y + 0.27 + i * 0.055, z + 0.06), (x, y + 0.295 + i * 0.055, z + 0.06), 0.046, STEEL, sides=12, gloss=METAL)
        m.tube((x, tip - 0.02, z + 0.06), (x, tip + 0.05, z + 0.06), 0.032, STEEL, 0.046, sides=12, gloss=METAL)
        m.box((0.13, 0.13, 0.13), (x + 0.075, y + 0.08, z - 0.045), OLIVE, bevel=0.016)
        for i in range(6):
            m.box((0.05, 0.018, 0.026), (x + 0.07 - i * 0.010, y + 0.08, z + 0.022 + i * 0.012), (0.80, 0.60, 0.22), bevel=0.004, gloss=METAL)
    elif kind == "sniper":
        m.box((0.044, 0.22, 0.095), (x, y - 0.18, z + 0.02), (0.36, 0.27, 0.17), bevel=0.016)
        m.box((0.048, 0.34, 0.06), (x, y + 0.20, z + 0.03), (0.36, 0.27, 0.17), bevel=0.014)
        m.tube((x, y + 0.2, z + 0.06), (x, tip, z + 0.06), 0.015, GUN, gloss=METAL)
        m.box((0.05, 0.085, 0.045), (x, tip, z + 0.06), STEEL, bevel=0.010, gloss=METAL)
        m.tube((x, y - 0.06, z + 0.125), (x, y + 0.18, z + 0.125), 0.025, BLACK, sides=12, gloss=SATIN)
        m.tube((x, y + 0.16, z + 0.125), (x, y + 0.215, z + 0.125), 0.028, BLACK, 0.040, sides=12, gloss=SATIN)
        m.ball((0.034, 0.008, 0.034), (x, y + 0.215, z + 0.125), (0.35, 0.75, 0.95), gloss=METAL)
        for side in (-1, 1):
            m.tube((x, y + 0.36, z + 0.03), (x + side * 0.055, y + 0.30, z - 0.09), 0.009, STEEL, gloss=METAL)
    elif kind == "shotgun":
        m.box((0.044, 0.20, 0.085), (x, y - 0.17, z + 0.02), (0.45, 0.27, 0.14), bevel=0.016)
        m.tube((x, y + 0.12, z + 0.068), (x, tip, z + 0.068), 0.023, GUN, sides=12, gloss=METAL)
        m.tube((x, y + 0.12, z + 0.022), (x, tip - 0.06, z + 0.022), 0.019, GUN, sides=12, gloss=METAL)
        m.tube((x, y + 0.20, z + 0.022), (x, y + 0.33, z + 0.022), 0.038, (0.45, 0.27, 0.14), sides=12)


def hold(m, grip, front, cloth, wide=1.0, r=0.052):
    m.arm((0.165 * wide, 0.0, 0.855), (grip[0] + 0.01, grip[1] - 0.01, grip[2] - 0.02), cloth, r=r * wide ** 0.5, pole=(0.9, -0.5, -0.8))
    m.arm((-0.165 * wide, 0.0, 0.855), front, cloth, r=r * wide ** 0.5, pole=(-0.9, -0.1, -0.8))


def assault():
    m = Model("mini_assalto", 3)
    cloth, gear = (0.55, 0.55, 0.42), (0.34, 0.35, 0.29)
    base(m)
    legs(m, cloth, stride=0.14, knee=gear)
    torso(m, cloth, TEAM)
    head(m)
    m.dome((0.128, 0.142, 0.125), (0, 0.010, 1.055), TEAM, cut=-0.10, team=True)
    m.box((0.05, 0.03, 0.045), (0, 0.150, 1.105), BLACK, bevel=0.008)
    m.box((0.19, 0.035, 0.052), (0, 0.118, 1.098), BLACK, bevel=0.014, gloss=SATIN)
    m.box((0.15, 0.018, 0.034), (0, 0.137, 1.098), (0.95, 0.62, 0.20), bevel=0.008, gloss=METAL)
    for side in (-1, 1):
        m.ball((0.026, 0.045, 0.05), (side * 0.118, 0.01, 1.03), gear)
        m.box((0.10, 0.12, 0.075), (side * 0.185, 0, 0.885), TEAM, rot=(0, side * 0.35, 0), bevel=0.025, segments=2, team=True)
    m.box((0.23, 0.11, 0.24), (0, -0.155, 0.775), OLIVE, bevel=0.03, segments=2)
    m.box((0.17, 0.05, 0.11), (0, -0.222, 0.73), tint(OLIVE, 0.8), bevel=0.016)
    m.tube((-0.13, -0.16, 0.925), (0.13, -0.16, 0.925), 0.042, KHAKI, sides=12, bevel=0.01)
    grip = (0.075, 0.17, 0.80)
    rifle(m, grip, 0.50, "assault")
    hold(m, grip, (0.05, 0.40, 0.815), cloth)
    m.box((0.055, 0.10, 0.10), (0.165, 0.01, 0.46), BLACK, bevel=0.012)
    m.export()


def medic():
    m = Model("mini_medico", 5)
    cloth = (0.72, 0.72, 0.65)
    base(m)
    legs(m, cloth, wide=0.94, stride=0.10)
    torso(m, cloth, WHITE, wide=0.94, pouches=2, team_vest=False)
    head(m)
    m.dome((0.124, 0.136, 0.118), (0, 0.008, 1.055), WHITE, cut=-0.10)
    m.tube((0, 0.008, 1.052), (0, 0.008, 1.082), 0.1285, TEAM, 0.127, sides=28, team=True)
    # Zaino grande con croce verde anche in cima: si riconosce dall'alto.
    m.box((0.33, 0.20, 0.36), (0, -0.205, 0.80), WHITE, bevel=0.035, segments=2)
    for size in ((0.21, 0.065, 0.014), (0.065, 0.165, 0.014)):
        m.box(size, (0, -0.205, 0.984), GREEN, bevel=0.004)
    for size in ((0.21, 0.014, 0.068), (0.068, 0.014, 0.21)):
        m.box(size, (0, -0.309, 0.81), GREEN, bevel=0.004)
    for side in (-1, 1):
        m.box((0.05, 0.14, 0.20), (side * 0.185, -0.20, 0.735), tint(WHITE, 0.82), bevel=0.016)
        m.box((0.035, 0.25, 0.028), (side * 0.095, -0.01, 0.915), LEATHER, bevel=0.008)
        m.box((0.095, 0.11, 0.06), (side * 0.175, 0, 0.875), TEAM, rot=(0, side * 0.35, 0), bevel=0.022, segments=2, team=True)
    m.tube((-0.15, -0.205, 0.60), (0.15, -0.205, 0.60), 0.045, (0.75, 0.42, 0.16), sides=12, bevel=0.01)
    grip = (0.10, 0.17, 0.74)
    rifle(m, grip, 0.30, "smg")
    hold(m, grip, (0.075, 0.31, 0.775), cloth, wide=0.94)
    m.export()


def heavy():
    m = Model("mini_pesante", 7)
    cloth, plate = (0.40, 0.41, 0.39), (0.55, 0.57, 0.58)
    w = 1.36
    base(m)
    legs(m, cloth, wide=1.28, stride=0.09, knee=plate)
    torso(m, cloth, TEAM, wide=w, pouches=0)
    m.box((0.35, 0.05, 0.22), (0, 0.168, 0.775), TEAM, bevel=0.022, segments=2, team=True, gloss=SATIN)
    m.box((0.27, 0.04, 0.085), (0, 0.158, 0.625), plate, bevel=0.016, gloss=SATIN)
    m.box((0.42, 0.29, 0.085), (0, 0, 0.918), plate, bevel=0.030, segments=2, gloss=SATIN)
    head(m, z=1.055, y=0.03)
    m.dome((0.150, 0.160, 0.150), (0, 0.022, 1.075), plate, cut=-0.40, gloss=SATIN)
    m.box((0.215, 0.05, 0.062), (0, 0.158, 1.072), BLACK, bevel=0.014)
    m.box((0.175, 0.03, 0.030), (0, 0.176, 1.074), (0.98, 0.72, 0.22), bevel=0.008, gloss=METAL)
    m.box((0.05, 0.27, 0.035), (0, 0.01, 1.215), TEAM, bevel=0.012, team=True)
    for side in (-1, 1):
        m.ball((0.128, 0.150, 0.115), (side * 0.285, 0, 0.895), TEAM, team=True, detail=3, gloss=SATIN)
        m.tube((side * 0.285, 0, 0.80), (side * 0.285, 0, 0.835), 0.132, plate, 0.142, sides=20, gloss=SATIN)
        m.box((0.10, 0.09, 0.20), (side * 0.205, 0.075, 0.43), plate, bevel=0.022, segments=2, gloss=SATIN)
    m.box((0.34, 0.17, 0.32), (0, -0.215, 0.785), OLIVE, bevel=0.030, segments=2)
    for side in (-1, 1):
        m.tube((side * 0.09, -0.24, 0.93), (side * 0.09, -0.24, 0.99), 0.058, STEEL, sides=14, bevel=0.01, gloss=METAL)
    grip = (0.17, 0.13, 0.67)
    rifle(m, grip, 0.56, "machinegun")
    hold(m, grip, (0.08, 0.36, 0.70), cloth, wide=w, r=0.062)
    m.export()


def sniper():
    m = Model("mini_cecchino", 11)
    cloth, cape = (0.50, 0.49, 0.37), (0.46, 0.49, 0.29)
    base(m)
    legs(m, cloth, wide=0.90, stride=0.15)
    torso(m, cloth, tint(cloth, 0.8), wide=0.90, pouches=2, team_vest=False)
    head(m)
    # Cappuccio a punta e mantello di stracci.
    m.dome((0.128, 0.138, 0.150), (0, -0.040, 1.050), cape, cut=-0.55, rot=(0.22, 0, 0))
    m.box((0.17, 0.05, 0.022), (0, 0.100, 1.110), tint(cape, 0.7), rot=(-0.3, 0, 0), bevel=0.010)
    m.box((0.15, 0.03, 0.055), (0, 0.108, 0.985), tint(cape, 0.65), bevel=0.012)
    m.tube((0, -0.07, 1.11), (0, -0.165, 1.185), 0.085, cape, 0.012, sides=12)
    m.tube((0, -0.015, 0.89), (0, -0.015, 0.965), 0.170, TEAM, 0.125, sides=18, team=True, bevel=0.01)
    for i in range(46):
        t = i / 45
        a = math.pi * (1.06 + 0.88 * t)
        layer = i % 3
        top, bottom = 0.90 - layer * 0.12, 0.60 - layer * 0.12 - m.rng.uniform(0, 0.07)
        r1, r2 = 0.165 + layer * 0.022, 0.225 + layer * 0.03
        p1 = V((math.cos(a) * r1, math.sin(a) * r1 * 0.85, top))
        p2 = V((math.cos(a) * r2, math.sin(a) * r2, bottom))
        m.tube(p1, p2, 0.030, tint(cape, m.rng.uniform(0.70, 1.30)), 0.015, sides=5)
    grip = (0.075, 0.15, 0.835)
    rifle(m, grip, 0.80, "sniper")
    hold(m, grip, (0.055, 0.37, 0.835), cloth, wide=0.92)
    m.export()


def engineer():
    m = Model("mini_genio", 13)
    cloth = (0.62, 0.52, 0.38)
    base(m)
    legs(m, cloth, stride=0.11, knee=YELLOW)
    torso(m, cloth, TEAM, pouches=0)
    m.box((0.33, 0.012, 0.035), (0, 0.122, 0.80), YELLOW, bevel=0.004)
    m.box((0.33, 0.012, 0.035), (0, 0.122, 0.71), YELLOW, bevel=0.004)
    head(m)
    m.dome((0.130, 0.145, 0.125), (0, 0.008, 1.060), YELLOW, cut=-0.05, gloss=SATIN)
    m.tube((0, 0.022, 1.048), (0, 0.022, 1.064), 0.168, YELLOW, 0.160, sides=28, gloss=SATIN)
    for x in (-0.045, 0, 0.045):
        m.box((0.018, 0.225, 0.022), (x, 0.005, 1.178 - abs(x) * 0.18), tint(YELLOW, 1.08), bevel=0.007, gloss=SATIN)
    m.tube((0, 0.135, 1.115), (0, 0.175, 1.115), 0.032, BLACK, sides=12)
    m.ball((0.028, 0.010, 0.028), (0, 0.176, 1.115), (1.0, 0.95, 0.75), gloss=METAL)
    # Cassa attrezzi, pala e rotolo di filo sulla schiena; mina al fianco.
    m.box((0.30, 0.16, 0.24), (0, -0.185, 0.74), (0.62, 0.20, 0.12), bevel=0.018, gloss=SATIN)
    m.box((0.31, 0.17, 0.04), (0, -0.185, 0.785), STEEL, bevel=0.008, gloss=METAL)
    m.box((0.16, 0.03, 0.03), (0, -0.185, 0.895), BLACK, bevel=0.010)
    m.tube((-0.21, -0.20, 0.42), (0.13, -0.285, 1.09), 0.016, WOOD)
    m.box((0.125, 0.018, 0.17), (0.165, -0.292, 1.15), STEEL, rot=(0, 0.46, 0), bevel=0.008, gloss=METAL)
    m.tube((0.195, 0.01, 0.485), (0.245, 0.01, 0.485), 0.085, OLIVE, sides=18, bevel=0.012)
    m.tube((0.245, 0.01, 0.485), (0.258, 0.01, 0.485), 0.030, (0.85, 0.18, 0.12), sides=12)
    for side in (-1, 1):
        m.box((0.10, 0.115, 0.07), (side * 0.182, 0, 0.88), TEAM, rot=(0, side * 0.35, 0), bevel=0.025, segments=2, team=True)
    grip = (0.075, 0.16, 0.79)
    rifle(m, grip, 0.45, "shotgun")
    hold(m, grip, (0.07, 0.41, 0.79), cloth)
    m.export()


# === Muri e coperture =======================================================

def bricks(m, length, height, seed, plaster):
    """Tratto di muro lungo X, mattoni veri sui due lati. `plaster`: quanto intonaco resta."""
    rng = random.Random(seed)
    m.box((length, 0.13, height), (0, 0, height / 2), (0.42, 0.40, 0.36), bevel=0, max_edge=0.25)
    rows, h = 9, height / 9
    w = 1.0 / 4
    for side in (-1, 1):
        for row in range(rows):
            for i in range(5):
                left = i * w - (w / 2 if row % 2 else 0)
                a, b = max(0, left), min(1, left + w)
                if b - a < 0.02:
                    continue
                x, z = (a + b) / 2 - 0.5, (row + 0.5) * h
                patch = noise.noise(V((x * 2.1 + seed * 3.7 + side * 9, z * 2.4, seed))) * 0.5 + 0.5
                if patch < plaster:
                    m.box((b - a + 0.002, 0.034, h + 0.002), (x, side * 0.081, z),
                          tint((0.76, 0.71, 0.60), rng.uniform(0.96, 1.03) * (0.80 if row == 0 else 1)), bevel=0.003)
                else:
                    tone = rng.uniform(0.72, 1.15)
                    c = (0.60, 0.38, 0.29) if rng.random() < 0.8 else (0.47, 0.33, 0.28)
                    m.box((b - a - 0.012, 0.028, h - 0.013), (x, side * (0.072 + rng.uniform(0, 0.007)), z), tint(c, tone), bevel=0.008)


def wall(name, seed, plaster):
    m = Model(name, seed)
    bricks(m, 1.0, 1.02, seed, plaster)
    # Copertina chiara: dall'alto il muro e una linea netta.
    for i in range(2):
        m.box((0.494, 0.235, 0.085), (-0.25 + i * 0.5, 0, 1.06), tint((0.80, 0.78, 0.71), m.rng.uniform(0.94, 1.05)),
              rot=(0, m.rng.uniform(-0.008, 0.008), 0), bevel=0.016)
    m.box((1.0, 0.215, 0.07), (0, 0, 0.035), (0.34, 0.33, 0.31), bevel=0.010, max_edge=0.2)
    m.export(reach=0.25)


def pillar():
    m = Model("pilastro", 2)
    m.box((0.30, 0.30, 0.10), (0, 0, 0.05), (0.36, 0.35, 0.33), bevel=0.014)
    m.box((0.25, 0.25, 1.10), (0, 0, 0.60), CONCRETE, bevel=0.020)
    for i in range(4):
        m.box((0.262, 0.262, 0.075), (0, 0, 0.175 + i * 0.075), YELLOW if i % 2 == 0 else BLACK, bevel=0.008)
    m.box((0.33, 0.33, 0.09), (0, 0, 1.165), (0.84, 0.82, 0.75), bevel=0.018)
    for x in (-1, 1):
        for y in (-1, 1):
            m.tube((x * 0.115, y * 0.115, 1.20), (x * 0.115, y * 0.115, 1.225), 0.018, STEEL, sides=6, gloss=METAL)
    m.export()


def planks_box(m, size, at, color, turn=0.0):
    """Cassa di assi con telaio e diagonali."""
    sx, sy, sz = size
    f = frame(at, (0, 0, turn))
    def put(s, p, c, r=(0, 0, 0), b=0.007):
        m.box(s, f @ V(p), c, rot=(r[0], r[1], r[2] + turn), bevel=b)
    put((sx * 0.94, sy * 0.94, sz * 0.96), (0, 0, sz / 2), tint(color, 0.35), b=0)
    n = 5
    for i in range(n):
        t = (i + 0.5) / n - 0.5
        for side in (-1, 1):
            put((sx * 0.95, 0.024, sz * 0.95 / n - 0.008), (0, side * sy * 0.475, (t + 0.5) * sz), tint(color, m.rng.uniform(0.78, 1.12)))
            put((0.024, sy * 0.95, sz * 0.95 / n - 0.008), (side * sx * 0.475, 0, (t + 0.5) * sz), tint(color, m.rng.uniform(0.78, 1.12)))
        put((sx * 0.95, sy * 0.95 / n - 0.008, 0.024), (0, t * sy * 0.96, sz - 0.006), tint(color, m.rng.uniform(0.80, 1.14)))
    trim = tint(color, 1.20)
    e = 0.075
    for x in (-1, 1):
        for y in (-1, 1):
            put((e, e, sz + 0.012), (x * (sx - e) / 2, y * (sy - e) / 2, sz / 2), tint(trim, m.rng.uniform(0.9, 1.05)), b=0.010)
    for z in (e / 2, sz - e / 2 + 0.012):
        for side in (-1, 1):
            put((sx - e, 0.032, e), (0, side * (sy / 2 - 0.006), z), tint(trim, m.rng.uniform(0.9, 1.05)))
            put((0.032, sy - e, e), (side * (sx / 2 - 0.006), 0, z), tint(trim, m.rng.uniform(0.9, 1.05)))
    slope = math.atan2(sz - 2 * e, sx - 2 * e)
    for side in (-1, 1):
        put((math.hypot(sx - 2 * e, sz - 2 * e), 0.028, 0.06), (0, side * (sy / 2 - 0.004), sz / 2), trim, r=(0, side * slope, 0))


def crate():
    m = Model("cop_casse", 4)
    planks_box(m, (0.86, 0.86, 0.60), (0, 0, 0), WOOD)
    planks_box(m, (0.38, 0.32, 0.17), (-0.14, 0.13, 0.61), (0.50, 0.38, 0.25), 0.3)
    m.export()


def ammo():
    m = Model("cop_munizioni", 6)
    spots = [(-0.22, -0.20, 0, 0.03), (0.22, -0.22, 0, -0.05), (-0.21, 0.21, 0, -0.03), (0.23, 0.20, 0, 0.06),
             (-0.20, -0.02, 0.29, 0.10), (0.21, 0.0, 0.29, -0.08)]
    for x, y, z, a in spots:
        c = tint(OLIVE, m.rng.uniform(0.95, 1.25))
        s = (0.41, 0.39, 0.28) if z == 0 else (0.38, 0.58, 0.26)
        f = frame((x, y, z), (0, 0, a))
        def put(size, p, color, b=0.012, g=SATIN):
            m.box(size, f @ V(p), color, rot=(0, 0, a), bevel=b, gloss=g)
        put(s, (0, 0, s[2] / 2), c)
        put((s[0] + 0.016, s[1] + 0.016, 0.05), (0, 0, s[2] - 0.055), tint(c, 1.15))
        for side in (-1, 1):
            put((0.10, 0.022, 0.06), (side * 0.10, s[1] / 2 + 0.010, s[2] - 0.075), STEEL, 0.005, METAL)
            put((0.10, 0.022, 0.06), (side * 0.10, -s[1] / 2 - 0.010, s[2] - 0.075), STEEL, 0.005, METAL)
        put((s[0] * 0.55, s[1] * 0.16, 0.008), (0, 0, s[2] + 0.002), (0.88, 0.74, 0.24), 0.002, MATTE)
        put((0.14, 0.03, 0.03), (0, s[1] * 0.28, s[2] + 0.012), BLACK, 0.008, MATTE)
    m.export()


def barrels():
    m = Model("cop_fusti", 8)
    def drum(x, y, color, lid=None):
        r, h = 0.205, 0.66
        m.tube((x, y, 0.01), (x, y, h), r, color, sides=24, bevel=0.014, gloss=SATIN, max_edge=0.17)
        for z in (0.03, 0.225, 0.435, h - 0.02):
            m.tube((x, y, z - 0.015), (x, y, z + 0.015), r + 0.013, tint(color, 1.12), sides=24, bevel=0.007, gloss=SATIN)
        m.tube((x, y, h - 0.012), (x, y, h + 0.002), r - 0.022, tint(lid or color, 0.80), sides=24, gloss=SATIN)
        m.tube((x + 0.10, y + 0.06, h), (x + 0.10, y + 0.06, h + 0.022), 0.030, STEEL, sides=10, gloss=METAL)
        m.tube((x - 0.11, y - 0.05, h), (x - 0.11, y - 0.05, h + 0.014), 0.018, STEEL, sides=8, gloss=METAL)
    drum(-0.225, -0.21, (0.78, 0.50, 0.10))
    drum(0.225, -0.19, (0.46, 0.30, 0.19))
    drum(-0.01, 0.21, (0.24, 0.40, 0.30))
    m.box((0.17, 0.012, 0.17), (-0.225, -0.418, 0.33), (0.95, 0.92, 0.85), rot=(0, 0.785, 0), bevel=0.003)
    m.box((0.30, 0.20, 0.15), (0.31, 0.29, 0.075), (0.60, 0.16, 0.10), rot=(0, 0, 0.5), bevel=0.02, gloss=SATIN)
    m.export()


def sandbags():
    m = Model("cop_sacchi", 9)
    for layer in range(4):
        z = 0.085 + layer * 0.150
        for row in range(3):
            y = (row - 1) * 0.29 * (1 - layer * 0.06)
            for i in range(2):
                x = (i - 0.5) * 0.45 + (0.05 if layer % 2 else -0.05) * (1 if row % 2 else -1)
                if layer == 3 and row == 1 and i == 1:
                    continue
                c = tint((0.66, 0.56, 0.38), m.rng.uniform(0.80, 1.14))
                a = m.rng.uniform(-0.10, 0.10)
                bm = bmesh.new()
                bmesh.ops.create_cube(bm, size=1)
                bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=4, use_grid_fill=True)
                for v in bm.verts:
                    p = v.co * 2
                    pinch = 1 - 0.22 * abs(p.x) ** 3
                    q = V((p.x * (1 - 0.10 * p.y ** 2), p.y * pinch * (1 - 0.10 * p.z ** 2), p.z * pinch * (1 - 0.32 * p.y ** 2 - 0.20 * p.x ** 2)))
                    q += V((0, 0, noise.noise(p * 1.4 + V((i, row, layer)) * 5) * 0.10))
                    v.co = V((q.x * 0.225, q.y * 0.158, q.z * 0.098))
                m.add(bm, frame((x, y, z), (m.rng.uniform(-0.05, 0.05), m.rng.uniform(-0.05, 0.05), a)), c)
                for end in (-1, 1):
                    p = frame((x, y, z), (0, 0, a)) @ V((end * 0.228, 0, 0))
                    m.box((0.016, 0.17, 0.05), p, tint(c, 0.62), rot=(0, 0, a), bevel=0.006)
    m.export()


def desk():
    m = Model("cop_scrivania", 10)
    top = (0.55, 0.36, 0.21)
    m.box((0.92, 0.62, 0.045), (0, 0.10, 0.545), top, bevel=0.010, gloss=SATIN)
    for side in (-1, 1):
        m.box((0.24, 0.55, 0.52), (side * 0.31, 0.10, 0.26), (0.40, 0.42, 0.42), bevel=0.012, gloss=SATIN)
        for i in range(3):
            m.box((0.205, 0.016, 0.145), (side * 0.31, -0.180, 0.10 + i * 0.162), (0.52, 0.54, 0.53), bevel=0.006, gloss=SATIN)
            m.box((0.08, 0.020, 0.018), (side * 0.31, -0.193, 0.125 + i * 0.162), STEEL, bevel=0.005, gloss=METAL)
    m.box((0.42, 0.02, 0.42), (0, 0.36, 0.31), (0.40, 0.42, 0.42), bevel=0.004)
    # Schermo, tastiera, fogli, tazza: si legge "ufficio" al volo.
    m.box((0.16, 0.12, 0.016), (-0.12, 0.24, 0.575), BLACK, bevel=0.005)
    m.box((0.035, 0.035, 0.10), (-0.12, 0.26, 0.62), BLACK, bevel=0.006)
    m.box((0.40, 0.032, 0.25), (-0.12, 0.25, 0.755), BLACK, rot=(-0.10, 0, 0), bevel=0.010)
    m.box((0.36, 0.008, 0.21), (-0.12, 0.232, 0.755), (0.30, 0.72, 0.80), rot=(-0.10, 0, 0), bevel=0.002, gloss=METAL)
    m.box((0.30, 0.11, 0.018), (-0.12, 0.05, 0.577), (0.72, 0.71, 0.66), bevel=0.005)
    for i in range(3):
        m.box((0.15, 0.20, 0.007), (0.24 + i * 0.012, 0.08, 0.572 + i * 0.007), WHITE, rot=(0, 0, 0.2 + i * 0.22), bevel=0)
    m.tube((0.37, 0.29, 0.568), (0.37, 0.29, 0.635), 0.030, (0.75, 0.22, 0.14), sides=14, bevel=0.005)
    # Sedia.
    m.box((0.28, 0.26, 0.05), (0.02, -0.27, 0.32), (0.20, 0.21, 0.23), rot=(0, 0, 0.4), bevel=0.020, segments=2)
    m.box((0.27, 0.045, 0.27), (0.07, -0.39, 0.50), (0.20, 0.21, 0.23), rot=(0.12, 0, 0.4), bevel=0.020, segments=2)
    m.tube((0.02, -0.27, 0.05), (0.02, -0.27, 0.30), 0.020, STEEL, gloss=METAL)
    for i in range(5):
        a = i * 1.2566
        m.tube((0.02, -0.27, 0.06), (0.02 + 0.13 * math.cos(a), -0.27 + 0.13 * math.sin(a), 0.03), 0.014, BLACK, sides=6)
    m.export()


def pallet_base(m, z=0.0):
    for x in (-0.36, 0, 0.36):
        m.box((0.09, 0.82, 0.07), (x, 0, z + 0.06), tint(WOOD, 0.75), bevel=0.006)
    for i in range(6):
        m.box((0.84, 0.115, 0.024), (0, (i - 2.5) * 0.144, z + 0.108), tint(WOOD, m.rng.uniform(0.80, 1.10)), bevel=0.006)


def boxes():
    m = Model("cop_scatole", 12)
    pallet_base(m)
    card = (0.70, 0.53, 0.35)
    spots = [(-0.20, -0.19, 0.12, 0.38, 0.36, 0.30), (0.20, -0.20, 0.12, 0.36, 0.36, 0.30), (-0.20, 0.19, 0.12, 0.38, 0.36, 0.30),
             (0.20, 0.20, 0.12, 0.36, 0.34, 0.30), (-0.14, -0.05, 0.42, 0.42, 0.44, 0.26), (0.22, 0.12, 0.42, 0.26, 0.32, 0.20)]
    for x, y, z, sx, sy, sz in spots:
        a = m.rng.uniform(-0.05, 0.05)
        c = tint(card, m.rng.uniform(0.88, 1.10))
        m.box((sx, sy, sz), (x, y, z + sz / 2), c, rot=(0, 0, a), bevel=0.010)
        m.box((sx + 0.006, 0.065, sz + 0.006), (x, y, z + sz / 2), (0.86, 0.76, 0.55), rot=(0, 0, a), bevel=0.004, gloss=SATIN)
        m.box((0.10, 0.004, 0.08), (x + 0.07, y - sy / 2 - 0.004, z + sz * 0.6), WHITE, rot=(0, 0, a), bevel=0)
    m.export()


# === Arredi fuori dal campo =================================================

def container():
    m = Model("arr_container", 14)
    color = (0.23, 0.42, 0.42)
    m.box((2.6, 1.02, 1.05), (0, 0, 0.62), tint(color, 0.75), bevel=0.0, max_edge=0.3)
    n = 22
    for i in range(n):
        x = (i + 0.5) / n * 2.44 - 1.22
        for side in (-1, 1):
            m.box((0.055, 0.045, 0.93), (x, side * 0.512, 0.62), tint(color, m.rng.uniform(0.94, 1.10)), bevel=0.012, gloss=SATIN, max_edge=0.24)
        m.box((0.055, 0.96, 0.035), (x, 0, 1.145), tint(color, m.rng.uniform(0.94, 1.10)), bevel=0.010, gloss=SATIN, max_edge=0.24)
    for x in (-1, 1):
        for y in (-1, 1):
            m.box((0.085, 0.085, 1.14), (x * 1.29, y * 0.505, 0.62), tint(color, 1.15), bevel=0.012, gloss=SATIN, max_edge=0.24)
    for z in (0.09, 1.15):
        for y in (-1, 1):
            m.box((2.6, 0.085, 0.085), (0, y * 0.505, z), tint(color, 1.15), bevel=0.012, gloss=SATIN, max_edge=0.24)
        for x in (-1, 1):
            m.box((0.085, 1.0, 0.085), (x * 1.29, 0, z), tint(color, 1.15), bevel=0.012, gloss=SATIN, max_edge=0.24)
    for y in (-0.36, -0.12, 0.12, 0.36):
        m.tube((1.325, y, 0.12), (1.325, y, 1.12), 0.015, STEEL, sides=8, gloss=METAL)
        m.box((0.03, 0.10, 0.03), (1.335, y + 0.04, 0.52), STEEL, bevel=0.005, gloss=METAL)
    m.export(rays=20)


def jersey():
    m = Model("arr_barriera", 15)
    bm = bmesh.new()
    outline = [(-0.20, 0), (0.20, 0), (0.20, 0.08), (0.085, 0.24), (0.06, 0.52), (-0.06, 0.52), (-0.085, 0.24), (-0.20, 0.08)]
    face = bm.faces.new([bm.verts.new((-0.68, y, z)) for y, z in outline])
    moved = bmesh.ops.extrude_face_region(bm, geom=[face])["geom"]
    bmesh.ops.translate(bm, verts=[g for g in moved if isinstance(g, bmesh.types.BMVert)], vec=(1.36, 0, 0))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.bevel(bm, geom=bm.edges[:], offset=0.014, segments=1, profile=0.6, affect="EDGES")
    m.add(bm, Matrix.Identity(4), CONCRETE)
    for i in range(5):
        for side in (-1, 1):
            m.box((0.12, 0.012, 0.13), (-0.50 + i * 0.25, side * 0.077, 0.40), (0.80, 0.22, 0.14) if i % 2 == 0 else WHITE,
                  rot=(side * 0.09, 0, 0), bevel=0.003)
    m.export()


def cone():
    m = Model("arr_cono", 16)
    orange = (0.92, 0.36, 0.10)
    m.box((0.26, 0.26, 0.03), (0, 0, 0.015), BLACK, bevel=0.008)
    m.tube((0, 0, 0.03), (0, 0, 0.38), 0.095, orange, 0.022, sides=18)
    m.tube((0, 0, 0.14), (0, 0, 0.21), 0.0755, WHITE, 0.0605, sides=18)
    m.tube((0, 0, 0.27), (0, 0, 0.31), 0.0485, WHITE, 0.0400, sides=18)
    m.export()


def tires():
    m = Model("arr_gomme", 17)
    for i, (x, y) in enumerate(((0, 0), (0.02, 0.01), (-0.015, 0.02), (0.36, 0.12))):
        z = 0.07 + (i * 0.135 if i < 3 else 0)
        mesh = bmesh.new()
        ring, tube_n = 22, 8
        grid = []
        for a in range(ring):
            t = a / ring * math.tau
            row = []
            for b in range(tube_n):
                u = b / tube_n * math.tau
                r = 0.150 + 0.060 * math.copysign(abs(math.cos(u)) ** 0.6, math.cos(u)) + (0.006 if a % 2 else 0) * max(0, math.cos(u))
                row.append(mesh.verts.new((r * math.cos(t), r * math.sin(t), 0.064 * math.copysign(abs(math.sin(u)) ** 0.6, math.sin(u)))))
            grid.append(row)
        for a in range(ring):
            for b in range(tube_n):
                mesh.faces.new((grid[a][b], grid[(a + 1) % ring][b], grid[(a + 1) % ring][(b + 1) % tube_n], grid[a][(b + 1) % tube_n]))
        m.add(mesh, frame((x, y, z), (0, 0, i)), (0.14, 0.14, 0.145))
    m.export()


def lamp():
    m = Model("arr_lampione", 18)
    iron = (0.20, 0.23, 0.23)
    m.tube((0, 0, 0), (0, 0, 0.10), 0.10, iron, 0.075, sides=14, bevel=0.012, gloss=SATIN)
    m.tube((0, 0, 0.1), (0, 0, 1.75), 0.036, iron, 0.026, sides=10, gloss=SATIN)
    m.tube((0, 0, 1.74), (0, 0.32, 1.86), 0.022, iron, sides=8, gloss=SATIN)
    m.box((0.15, 0.30, 0.065), (0, 0.42, 1.865), iron, bevel=0.022, segments=2, gloss=SATIN)
    m.box((0.11, 0.22, 0.02), (0, 0.42, 1.828), (1.0, 0.90, 0.62), bevel=0.006)
    m.export()


def rubble(name, seed):
    m = Model(name, seed)
    for i in range(34):
        r = abs(m.rng.gauss(0, 0.24))
        a = m.rng.uniform(0, math.tau)
        s = m.rng.uniform(0.04, 0.15) * (1.15 - min(r, 0.6))
        z = max(0.01, 0.16 - r * 0.40) * m.rng.uniform(0.3, 1.1)
        c = m.rng.choice([(0.60, 0.38, 0.29), (0.54, 0.34, 0.26), CONCRETE, (0.52, 0.50, 0.46), (0.74, 0.69, 0.60)])
        m.box((s * 1.5, s, s * 0.8), (r * math.cos(a), r * math.sin(a), z), tint(c, m.rng.uniform(0.75, 1.1)),
              rot=tuple(m.rng.uniform(-0.7, 0.7) for _ in range(2)) + (a * 3,), bevel=0.010)
    m.tube((-0.22, 0.05, 0.10), (0.25, -0.12, 0.30), 0.011, (0.45, 0.27, 0.18), sides=6)
    m.export()


def bush(name, seed):
    m = Model(name, seed)
    for i in range(11):
        a, r = m.rng.uniform(0, math.tau), m.rng.uniform(0, 0.20)
        s = m.rng.uniform(0.09, 0.17)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=3, radius=1)
        for v in bm.verts:
            v.co = v.co * s * (1 + 0.42 * noise.noise(v.co * 3.6 + V((i, seed, 0))) + 0.22 * noise.noise(v.co * 8))
        m.add(bm, frame((r * math.cos(a), r * math.sin(a), s * 0.75 + (0.20 - r) * 0.55), (0, 0, 0)),
              tint((0.33, 0.38, 0.17), m.rng.uniform(0.72, 1.25)))
    m.export(zenith=0.7)


MODELS = {
    "assalto": assault, "medico": medic, "pesante": heavy, "cecchino": sniper, "genio": engineer,
    "muro_a": lambda: wall("muro_a", 21, 0.30), "muro_b": lambda: wall("muro_b", 22, 0.55),
    "muro_c": lambda: wall("muro_c", 23, 0.42), "pilastro": pillar,
    "casse": crate, "munizioni": ammo, "fusti": barrels, "sacchi": sandbags, "scrivania": desk, "scatole": boxes,
    "container": container, "barriera": jersey, "cono": cone, "gomme": tires, "lampione": lamp,
    "macerie_a": lambda: rubble("arr_macerie_a", 31), "macerie_b": lambda: rubble("arr_macerie_b", 32),
    "cespuglio_a": lambda: bush("arr_cespuglio_a", 41), "cespuglio_b": lambda: bush("arr_cespuglio_b", 42),
}

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for key in sys.argv[1:] or MODELS:
        MODELS[key]()
