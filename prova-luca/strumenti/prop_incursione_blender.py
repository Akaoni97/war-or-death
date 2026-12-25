# Prop Incursione/Magazzino generati con Blender headless (Morpheus per Luca, 25/12/2026).
# Uso:
#   blender -b --factory-startup --python strumenti/prop_incursione_blender.py -- \
#       --out mappe/modelli/prop_incursione --render /tmp/prop_incursione.png
# Scala: 1 unita = 1 casella del gioco (come i prop esistenti in mappe/modelli/).
# Origine di ogni prop: centro della base, appoggiato a terra (z=0 in Blender).
# Esporta .glb (binario) e .gltf (testo, buffer incorporato) per ogni prop:
# il .gltf e quello versionato nella repo, il .glb resta per uso locale.
import argparse
import base64
import json
import math
import os
import sys

import bpy
from mathutils import Vector

MATERIALI = {}


def materiale(nome, colore, rugosita=0.8, metallico=0.0):
    if nome in MATERIALI:
        return MATERIALI[nome]
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*(c ** 2.2 for c in colore), 1.0)  # sRGB -> lineare
    bsdf.inputs["Roughness"].default_value = rugosita
    bsdf.inputs["Metallic"].default_value = metallico
    MATERIALI[nome] = m
    return m


def pulisci():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete()
    for blocco in (bpy.data.meshes, bpy.data.cameras, bpy.data.lights):
        for item in list(blocco):
            blocco.remove(item)
    MATERIALI.clear()


def _finisci(obj, mat, collezione):
    if mat:
        obj.data.materials.append(mat)
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    collezione.objects.link(obj)
    return obj


def scatola(col, nome, centro, dimensioni, mat, rot_z=0.0, smusso=0.008):
    bpy.ops.mesh.primitive_cube_add(location=centro)
    obj = bpy.context.active_object
    obj.name = nome
    obj.dimensions = dimensioni
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if rot_z:
        obj.rotation_euler[2] = math.radians(rot_z)
    if smusso > 0:
        mod = obj.modifiers.new("smusso", "BEVEL")
        mod.width = min(smusso, min(dimensioni) * 0.45)
        mod.segments = 2
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return _finisci(obj, mat, col)


def cilindro(col, nome, centro, raggio, altezza, mat, rot=(0.0, 0.0, 0.0), vertici=20):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertici, radius=raggio, depth=altezza, location=centro)
    obj = bpy.context.active_object
    obj.name = nome
    obj.rotation_euler = tuple(math.radians(a) for a in rot)
    return _finisci(obj, mat, col)


def sfera(col, nome, centro, raggio, mat, scala=(1.0, 1.0, 1.0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=12, radius=raggio, location=centro)
    obj = bpy.context.active_object
    obj.name = nome
    obj.scale = scala
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    bpy.ops.object.shade_smooth()
    return _finisci(obj, mat, col)


def collezione(nome):
    col = bpy.data.collections.new(nome)
    bpy.context.scene.collection.children.link(col)
    return col


# ---------------------------------------------------------------- prop
def cassa_munizioni():
    """Loot munizioni: cassa militare verde con coperchio, nervature e maniglie."""
    col = collezione("cassa_munizioni")
    verde = materiale("verde_militare", (0.16, 0.20, 0.12), 0.6, 0.25)
    verde_scuro = materiale("verde_scuro", (0.11, 0.14, 0.09), 0.65, 0.25)
    acciaio = materiale("acciaio", (0.22, 0.24, 0.26), 0.45, 0.8)
    etichetta = materiale("etichetta", (0.72, 0.66, 0.45), 0.85)
    scatola(col, "corpo", (0, 0, 0.21), (0.84, 0.60, 0.42), verde, smusso=0.02)
    scatola(col, "coperchio", (0, 0, 0.475), (0.88, 0.64, 0.09), verde_scuro, smusso=0.02)
    for x in (-0.28, 0.0, 0.28):
        scatola(col, "nervatura", (x, 0, 0.21), (0.05, 0.63, 0.42), verde_scuro, smusso=0.006)
    for x in (-0.28, 0.28):
        scatola(col, "chiusura", (x, -0.325, 0.42), (0.07, 0.03, 0.12), acciaio, smusso=0.005)
        cilindro(col, "maniglia", (x * 1.62, 0, 0.28), 0.018, 0.22, acciaio, rot=(90, 0, 0), vertici=12)
    scatola(col, "etichetta", (0, -0.313, 0.24), (0.30, 0.012, 0.15), etichetta, smusso=0.002)
    for i in range(3):
        scatola(col, "riga_etichetta", (0, -0.322, 0.19 + 0.05 * i), (0.22 - 0.04 * i, 0.006, 0.018), verde_scuro, smusso=0.001)
    return col


def cesta_frutta():
    """Loot vita: cesta di legno a stecche con frutta, come detto da Luca."""
    col = collezione("cesta_frutta")
    legno = materiale("legno", (0.42, 0.30, 0.18), 0.9)
    legno_scuro = materiale("legno_scuro", (0.33, 0.23, 0.13), 0.9)
    scatola(col, "fondo", (0, 0, 0.03), (0.78, 0.56, 0.06), legno_scuro)
    for lato, y in (("fronte", -0.28), ("retro", 0.28)):
        for i in range(3):
            scatola(col, f"stecca_{lato}", (0, y, 0.13 + 0.13 * i), (0.80, 0.035, 0.10), legno if i % 2 else legno_scuro)
    for lato, x in (("sinistra", -0.39), ("destra", 0.39)):
        for i in range(3):
            scatola(col, f"stecca_{lato}", (x, 0, 0.13 + 0.13 * i), (0.035, 0.56, 0.10), legno_scuro if i % 2 else legno)
    for x in (-0.39, 0.39):
        for y in (-0.28, 0.28):
            scatola(col, "montante", (x, y, 0.22), (0.055, 0.055, 0.44), legno_scuro)
    frutta = [
        ("mela", (0.62, 0.10, 0.07)), ("arancia", (0.85, 0.42, 0.05)),
        ("pera", (0.55, 0.62, 0.18)), ("mela", (0.62, 0.10, 0.07)),
        ("arancia", (0.85, 0.42, 0.05)), ("limone", (0.85, 0.72, 0.15)),
    ]
    posizioni = [(-0.24, -0.13), (0.0, -0.16), (0.24, -0.12), (-0.13, 0.10), (0.13, 0.08), (0.0, -0.02)]
    for (nome, colore), (x, y) in zip(frutta, posizioni):
        mat = materiale(f"frutta_{nome}", colore, 0.55)
        sfera(col, nome, (x, y, 0.44), 0.105, mat, scala=(1, 1, 0.92))
        cilindro(col, "picciolo", (x, y, 0.545), 0.008, 0.035, legno_scuro, vertici=8)
    return col


def scaffale():
    """Scaffale da magazzino con scatole e barattoli: loot misto, riparo alto."""
    col = collezione("scaffale")
    blu = materiale("acciaio_blu", (0.10, 0.20, 0.36), 0.5, 0.5)
    arancio = materiale("trave_arancio", (0.75, 0.30, 0.05), 0.55, 0.4)
    acciaio = materiale("acciaio", (0.22, 0.24, 0.26), 0.6, 0.5)
    cartone = materiale("cartone", (0.50, 0.37, 0.23), 0.9)
    cartone2 = materiale("cartone_scuro", (0.42, 0.31, 0.20), 0.9)
    verde = materiale("verde_militare", (0.16, 0.20, 0.12), 0.6, 0.25)
    for x in (-0.86, 0.86):
        for y in (-0.33, 0.33):
            scatola(col, "montante", (x, y, 0.775), (0.06, 0.06, 1.55), blu)
    for z in (0.15, 0.65, 1.15, 1.52):
        scatola(col, "ripiano", (0, 0, z), (1.80, 0.72, 0.04), acciaio)
        for y in (-0.35, 0.35):
            scatola(col, "trave", (0, y, z - 0.045), (1.80, 0.045, 0.07), arancio)
    scatole = [
        (-0.58, 0.17, 0.52, 0.40, 0.42, cartone, 4), (0.05, 0.17, 0.44, 0.34, 0.38, cartone2, -3),
        (0.58, 0.17, 0.40, 0.44, 0.40, verde, 2), (-0.45, 0.67, 0.62, 0.36, 0.40, cartone2, -5),
        (0.42, 0.67, 0.50, 0.40, 0.44, cartone, 3), (-0.55, 1.17, 0.46, 0.32, 0.40, verde, -2),
        (0.30, 1.17, 0.58, 0.34, 0.42, cartone, 5),
    ]
    for x, z, w, h, d, mat, rot in scatole:
        scatola(col, "scatola", (x, 0, z + h / 2), (w, d, h), mat, rot_z=rot, smusso=0.012)
    for i, x in enumerate((0.68, 0.80)):
        cilindro(col, "barattolo", (x, -0.12 + 0.24 * i, 1.27), 0.055, 0.20,
                 materiale("latta", (0.55, 0.57, 0.58), 0.35, 0.8), vertici=16)
    return col


def armadietto():
    """Armadietto metallico a due ante: loot da aprire, riparo alto stretto."""
    col = collezione("armadietto")
    grigio = materiale("metallo_grigio_verde", (0.32, 0.36, 0.33), 0.55, 0.45)
    grigio_scuro = materiale("metallo_scuro", (0.22, 0.25, 0.23), 0.6, 0.45)
    acciaio = materiale("acciaio", (0.22, 0.24, 0.26), 0.45, 0.8)
    rosso = materiale("rosso_segno", (0.65, 0.10, 0.07), 0.7)
    scatola(col, "corpo", (0, 0.02, 0.80), (0.90, 0.42, 1.60), grigio, smusso=0.015)
    scatola(col, "zoccolo", (0, 0, 0.05), (0.94, 0.48, 0.10), grigio_scuro)
    scatola(col, "tetto", (0, 0, 1.625), (0.94, 0.48, 0.05), grigio_scuro)
    for x in (-0.225, 0.225):
        scatola(col, "anta", (x, -0.205, 0.84), (0.42, 0.035, 1.46), grigio, smusso=0.008)
        for i in range(4):
            scatola(col, "feritoia", (x, -0.228, 1.38 - 0.055 * i), (0.24, 0.012, 0.022), grigio_scuro, smusso=0.002)
        cilindro(col, "maniglia", (x * 0.18, -0.25, 0.88), 0.014, 0.20, acciaio, vertici=12)
    # croce rossa piccola: dentro ci sta roba da vita, loot con senso
    scatola(col, "croce_v", (-0.225, -0.23, 0.48), (0.07, 0.014, 0.24), rosso, smusso=0.002)
    scatola(col, "croce_o", (-0.225, -0.238, 0.48), (0.24, 0.014, 0.07), rosso, smusso=0.002)
    return col


def porta_sfondare():
    """Porta da sfondare dell'Incursione: telaio, pannello a tavole, rinforzi."""
    col = collezione("porta_sfondare")
    legno = materiale("legno_porta", (0.36, 0.25, 0.15), 0.9)
    legno_scuro = materiale("legno_scuro", (0.28, 0.19, 0.11), 0.9)
    acciaio = materiale("acciaio", (0.22, 0.24, 0.26), 0.45, 0.8)
    giallo = materiale("giallo_avviso", (0.85, 0.62, 0.05), 0.7)
    for x in (-0.47, 0.47):
        scatola(col, "stipite", (x, 0, 1.05), (0.10, 0.16, 2.10), legno_scuro)
    scatola(col, "architrave", (0, 0, 2.08), (1.04, 0.16, 0.12), legno_scuro)
    for i in range(4):
        x = -0.315 + 0.21 * i
        scatola(col, "tavola", (x, 0, 1.0), (0.20, 0.055, 1.96), legno if i % 2 else legno_scuro, smusso=0.006)
    for z in (0.35, 1.0, 1.65):
        scatola(col, "traversa", (0, -0.05, z), (0.84, 0.045, 0.16), legno_scuro, smusso=0.006)
    scatola(col, "diagonale", (0, -0.085, 1.0), (0.14, 0.04, 1.55), legno, smusso=0.005)
    # ruota la diagonale sul piano della porta
    diag = col.objects["diagonale"]
    diag.rotation_euler[1] = math.radians(28)
    for z in (0.45, 1.55):
        scatola(col, "cerniera", (-0.44, -0.075, z), (0.16, 0.03, 0.09), acciaio, smusso=0.004)
    cilindro(col, "maniglia", (0.34, -0.10, 1.02), 0.016, 0.16, acciaio, rot=(0, 90, 0), vertici=12)
    scatola(col, "piastra_maniglia", (0.34, -0.055, 1.02), (0.09, 0.03, 0.24), acciaio, smusso=0.004)
    for i in range(4):
        scatola(col, "striscia_avviso", (-0.36 + 0.24 * i, -0.085, 0.10), (0.13, 0.02, 0.07), giallo, smusso=0.002)
    return col


COSTRUTTORI = [cassa_munizioni, cesta_frutta, scaffale, armadietto, porta_sfondare]


def esporta(col, cartella):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in col.objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = col.objects[0]
    base = os.path.join(cartella, col.name)
    bpy.ops.export_scene.gltf(filepath=base + ".glb", export_format="GLB", use_selection=True)
    # Blender 5.3 esporta solo GLB o glTF separato: incorporo il .bin nel .gltf
    # come data URI, cosi il file versionato nella repo resta un unico testo.
    bpy.ops.export_scene.gltf(filepath=base + ".gltf", export_format="GLTF_SEPARATE", use_selection=True)
    with open(base + ".gltf", encoding="utf-8") as f:
        gltf = json.load(f)
    for buffer in gltf.get("buffers", []):
        uri = buffer.get("uri", "")
        if uri and not uri.startswith("data:"):
            percorso_bin = os.path.join(cartella, uri)
            with open(percorso_bin, "rb") as f:
                dati = base64.b64encode(f.read()).decode("ascii")
            buffer["uri"] = "data:application/octet-stream;base64," + dati
            os.remove(percorso_bin)
    with open(base + ".gltf", "w", encoding="utf-8") as f:
        json.dump(gltf, f, separators=(",", ":"))
    tris = 0
    for obj in col.objects:
        obj.data.calc_loop_triangles()
        tris += len(obj.data.loop_triangles)
    print(f"PROP {col.name}: oggetti={len(col.objects)} triangoli={tris}")


def render(collezioni, percorso):
    scena = bpy.context.scene
    # schiera i prop in fila per la foto di famiglia
    posizioni = {"cassa_munizioni": -2.6, "cesta_frutta": -1.55, "scaffale": 0.15,
                 "armadietto": 1.75, "porta_sfondare": 2.85}
    for col in collezioni:
        for obj in col.objects:
            obj.location.x += posizioni[col.name]
    bpy.ops.mesh.primitive_plane_add(size=30, location=(0, 0, 0))
    suolo = bpy.context.active_object
    suolo.data.materials.append(materiale("suolo", (0.13, 0.13, 0.14), 0.95))
    bpy.ops.object.light_add(type="SUN", location=(4, -6, 8))
    sole = bpy.context.active_object
    sole.data.energy = 3.2
    sole.rotation_euler = (math.radians(52), 0, math.radians(35))
    bpy.ops.object.light_add(type="AREA", location=(-5, -4, 5))
    fill = bpy.context.active_object
    fill.data.energy = 500
    fill.data.size = 6
    fill.rotation_euler = (math.radians(60), 0, math.radians(-40))
    bpy.ops.object.camera_add(location=(0.2, -8.6, 3.4))
    cam = bpy.context.active_object
    direzione = Vector((0.2, 0, 0.75)) - cam.location
    cam.rotation_euler = direzione.to_track_quat("-Z", "Y").to_euler()
    scena.camera = cam
    scena.render.engine = "CYCLES"
    scena.cycles.samples = 24
    scena.cycles.device = "CPU"
    scena.render.resolution_x = 1600
    scena.render.resolution_y = 900
    scena.render.filepath = percorso
    mondo = bpy.data.worlds.new("mondo")
    mondo.use_nodes = True
    mondo.node_tree.nodes["Background"].inputs[0].default_value = (0.05, 0.06, 0.07, 1)
    mondo.node_tree.nodes["Background"].inputs[1].default_value = 0.7
    scena.world = mondo
    bpy.ops.render.render(write_still=True)
    print(f"RENDER {percorso}")


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--out", required=True)
    parser.add_argument("--render", default="")
    args = parser.parse_args(argv)
    os.makedirs(args.out, exist_ok=True)
    pulisci()
    collezioni = [costruisci() for costruisci in COSTRUTTORI]
    for col in collezioni:
        esporta(col, args.out)
    if args.render:
        render(collezioni, args.render)


if __name__ == "__main__":
    main()
