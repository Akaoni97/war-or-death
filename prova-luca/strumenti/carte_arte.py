"""Illustrazioni delle carte, tutte modellate qui e rese con Blender (modulo bpy, Cycles). Nessun asset esterno.
Uso: python carte_arte.py CARTELLA_USCITA [nomi separati da virgola] [campioni] [assalto.bin da posa_per_carta.gd]"""
import bpy, bmesh, os, sys, math, numpy as np
from mathutils import Vector, Euler
OUT = sys.argv[1]; NOMI = sys.argv[2].split(",") if len(sys.argv) > 2 and sys.argv[2] else []
CAMP = int(sys.argv[3]) if len(sys.argv) > 3 else 48; POSA = sys.argv[4] if len(sys.argv) > 4 else ""
ATT, DIF, TAT, CUR = (1.0, .30, .07), (.16, .42, 1.0), (1.0, .62, .16), (.18, 1.0, .42)

def pulisci():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene; s.render.engine = "CYCLES"; s.cycles.device = "CPU"; s.cycles.samples = CAMP; s.cycles.use_denoising = True
    s.cycles.volume_step_rate = 2; s.cycles.max_bounces = 6; s.render.resolution_x = 640; s.render.resolution_y = 904; s.render.resolution_percentage = int(os.environ.get("RIS", 100)); s.render.threads_mode = "FIXED"; s.render.threads = 2
    s.view_settings.view_transform = "AgX"; s.view_settings.look = "AgX - Punchy"; s.render.image_settings.file_format = "PNG"; s.render.image_settings.color_mode = "RGB"

# --- materiali
def mat(col, metal=0.0, ruvido=.5, usura=0.0, grana=.02, scala=30, luce=0.0, bordo=None, vcol=False):
    m = bpy.data.materials.new("m"); m.use_nodes = True; n = m.node_tree; b = n.nodes["Principled BSDF"]; L = n.links.new
    b.inputs["Base Color"].default_value = (*col, 1); b.inputs["Metallic"].default_value = metal; b.inputs["Roughness"].default_value = ruvido
    if luce: b.inputs["Emission Color"].default_value = (*col, 1); b.inputs["Emission Strength"].default_value = luce; return m
    tc = n.nodes.new("ShaderNodeTexCoord"); no = n.nodes.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = scala; no.inputs["Detail"].default_value = 8; L(tc.outputs["Object"], no.inputs["Vector"])
    bu = n.nodes.new("ShaderNodeBump"); bu.inputs["Strength"].default_value = .35; bu.inputs["Distance"].default_value = grana; L(no.outputs["Fac"], bu.inputs["Height"]); L(bu.outputs["Normal"], b.inputs["Normal"])
    mr = n.nodes.new("ShaderNodeMapRange"); mr.inputs["To Min"].default_value = max(.05, ruvido - .18); mr.inputs["To Max"].default_value = min(1, ruvido + .2); L(no.outputs["Fac"], mr.inputs["Value"]); L(mr.outputs["Result"], b.inputs["Roughness"])
    base = None
    if vcol:
        a = n.nodes.new("ShaderNodeVertexColor"); a.layer_name = "Col"; base = a.outputs["Color"]; L(base, b.inputs["Base Color"])
    if usura:   # spigoli consumati e macchie scure
        g = n.nodes.new("ShaderNodeNewGeometry"); r = n.nodes.new("ShaderNodeValToRGB"); r.color_ramp.elements[0].position = .515; r.color_ramp.elements[1].position = .57
        L(g.outputs["Pointiness"], r.inputs["Fac"]); n2 = n.nodes.new("ShaderNodeTexNoise"); n2.inputs["Scale"].default_value = 5; n2.inputs["Detail"].default_value = 10; L(tc.outputs["Object"], n2.inputs["Vector"])
        mu = n.nodes.new("ShaderNodeMath"); mu.operation = "MULTIPLY"; L(r.outputs["Color"], mu.inputs[0]); L(n2.outputs["Fac"], mu.inputs[1]); mu2 = n.nodes.new("ShaderNodeMath"); mu2.operation = "MULTIPLY"; mu2.inputs[1].default_value = usura * 1.6; mu2.use_clamp = True; L(mu.outputs[0], mu2.inputs[0])
        sp = n.nodes.new("ShaderNodeMix"); sp.data_type = "RGBA"; r2 = n.nodes.new("ShaderNodeValToRGB"); r2.color_ramp.elements[0].position = .35; r2.color_ramp.elements[1].position = .65
        r2.color_ramp.elements[0].color = (*[c * .45 for c in col], 1); r2.color_ramp.elements[1].color = (*[min(1, c * 1.15) for c in col], 1); L(n2.outputs["Fac"], r2.inputs["Fac"])
        L(mu2.outputs[0], sp.inputs[0]); L(base or r2.outputs["Color"], sp.inputs[6]); sp.inputs[7].default_value = (*(bordo or (.45, .45, .43)), 1); L(sp.outputs[2], b.inputs["Base Color"])
    return m

# --- forme
def ogg(nome, me, m, loc=(0, 0, 0), rot=(0, 0, 0), liscio=True):
    o = bpy.data.objects.new(nome, me); bpy.context.collection.objects.link(o); o.location = loc; o.rotation_euler = Euler([math.radians(a) for a in rot]); me.materials.append(m)
    if liscio: me.shade_smooth()
    return o
def smussa(o, w, seg=3):
    b = o.modifiers.new("b", "BEVEL"); b.width = w; b.segments = seg; b.limit_method = "ANGLE"; b.angle_limit = math.radians(35); b.harden_normals = True; return o
def box(d, m, loc=(0, 0, 0), rot=(0, 0, 0), w=.03):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); [setattr(v, "co", Vector((v.co.x * d[0], v.co.y * d[1], v.co.z * d[2]))) for v in bm.verts]; me = bpy.data.meshes.new("b"); bm.to_mesh(me); bm.free()
    return smussa(ogg("b", me, m, loc, rot), w)
def tornio(prof, m, loc=(0, 0, 0), rot=(0, 0, 0), n=96, w=0):
    """prof: lista (raggio, z). Gira attorno a Z."""
    vs = []; fs = []
    for r, z in prof: vs += [(r * math.cos(2 * math.pi * i / n), r * math.sin(2 * math.pi * i / n), z) for i in range(n)]
    for k in range(len(prof) - 1): fs += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
    if prof[0][0] > 1e-4: fs.append(tuple(range(n))[::-1])
    if prof[-1][0] > 1e-4: fs.append(tuple((len(prof) - 1) * n + i for i in range(n)))
    me = bpy.data.meshes.new("t"); me.from_pydata(vs, [], fs); me.validate(); bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = ogg("t", me, m, loc, rot); smussa(o, w or .012, 2); return o
def cil(r, h, m, loc=(0, 0, 0), rot=(0, 0, 0), n=64, w=.012): return tornio([(r, -h / 2), (r, h / 2)], m, loc, rot, n, w)
def tubo(punti, r, m, ciclo=False):
    c = bpy.data.curves.new("c", "CURVE"); c.dimensions = "3D"; c.bevel_depth = r; c.bevel_resolution = 6; s = c.splines.new("NURBS"); s.points.add(len(punti) - 1); s.use_cyclic_u = ciclo; s.use_endpoint_u = True; s.order_u = 3
    for p, q in zip(s.points, punti): p.co = (*q, 1)
    o = bpy.data.objects.new("c", c); bpy.context.collection.objects.link(o); c.materials.append(m); return o
def anello(R, r, m, loc, rot): 
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=72, minor_segments=16, location=loc, rotation=[math.radians(a) for a in rot]); o = bpy.context.object; o.data.materials.append(m); o.data.shade_smooth(); return o
def lastra(cont, sp, m, loc=(0, 0, 0), rot=(0, 0, 0), w=.03, curva=0.0, passi=40):
    """Contorno in XZ con spessore in Y; curva: quanto i lati vanno all'indietro."""
    bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x, 0, z)) for x, z in cont]); r = bmesh.ops.extrude_face_region(bm, geom=[f]); [setattr(v, "co", v.co + Vector((0, sp, 0))) for v in r["geom"] if isinstance(v, bmesh.types.BMVert)]
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if curva:
        xs = [x for x, z in cont]
        for i in range(1, passi):
            x = min(xs) + (max(xs) - min(xs)) * i / passi; bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(x, 0, 0), plane_no=(1, 0, 0))
        for v in bm.verts: v.co.y += curva * v.co.x ** 2
    me = bpy.data.meshes.new("l"); bm.to_mesh(me); bm.free(); return smussa(ogg("l", me, m, loc, rot), w)
def testo(t, dim, m, loc, rot, sp=.004):
    c = bpy.data.curves.new("x", "FONT"); c.body = t; c.size = dim; c.extrude = sp; c.align_x = "CENTER"; c.align_y = "CENTER"; o = bpy.data.objects.new("x", c); bpy.context.collection.objects.link(o); o.location = loc; o.rotation_euler = [math.radians(a) for a in rot]; c.materials.append(m)
    try: c.font = bpy.data.fonts.load(FONT)
    except Exception: pass
    return o
def lega(objs, loc=(0, 0, 0), rot=(0, 0, 0), s=1.0):
    e = bpy.data.objects.new("e", None); bpy.context.collection.objects.link(e)
    for o in objs:
        if o.parent is None: o.parent = e
    e.location = loc; e.rotation_euler = [math.radians(a) for a in rot]; e.scale = (s,) * 3; return e
FONT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../interfaccia/font/BlackOpsOne-Regular.ttf")

# --- luci e fondo
def area(loc, verso, col, en, dim):
    l = bpy.data.lights.new("a", "AREA"); l.energy = en; l.color = col; l.size = dim; o = bpy.data.objects.new("a", l); bpy.context.collection.objects.link(o); o.location = loc; o.rotation_euler = (Vector(verso) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
def scena(tinta, mira=(0, 0, 1), cam=(0, -7.2, 1.7), foc=80, f=2.2, suolo=True, chiave=1.0, seme=1, fuoco=None):
    w = bpy.data.worlds.new("w"); bpy.context.scene.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.012, .02, .035, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .8
    area((3.2, -4.2, 4.2), (0, 0, .9), (1, .86, .68), 420 * chiave, 1.6); area((-4.5, 2.6, 3.0), (0, 0, 1), tinta, 750, 1.8); area((4.2, 3.2, 1.8), (0, 0, 1), tuple(.35 * c + .25 for c in tinta), 380, 1.4); area((-3.5, -5, 1.2), (0, 0, .8), (.3, .45, .8), 70, 3)
    if suolo:
        m = mat((.045, .05, .056), 0, .38, 0, .03, 6); bpy.ops.mesh.primitive_plane_add(size=60); bpy.context.object.data.materials.append(m)
    # parete lontana con alone del colore del tipo di carta, e luci sfocate
    area((0, 6.5, .3), (0, 9, 2.4), tinta, 170, 3); area((0, 6, 6), (0, 9.5, 2), (.2, .4, .8), 260, 4)
    bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 9.5, 0), rotation=(math.pi / 2, 0, 0)); bpy.context.object.data.materials.append(mat((.05, .055, .065), 0, .9, 0, .2, 1.2))
    rg = np.random.default_rng(seme)
    for i in range(12):
        c = tinta if i % 3 else (.5, .7, 1.0); bpy.ops.mesh.primitive_uv_sphere_add(radius=.035 + .03 * rg.random(), location=(rg.uniform(-4, 4), 8.6, rg.uniform(.5, 4.6))); bpy.context.object.data.materials.append(mat(c, luce=14))
    ca = bpy.data.cameras.new("c"); ca.lens = foc; ca.sensor_fit = "HORIZONTAL"; ca.shift_y = -.27; o = bpy.data.objects.new("c", ca); bpy.context.collection.objects.link(o); o.location = cam; o.rotation_euler = (Vector(mira) - Vector(cam)).to_track_quat("-Z", "Y").to_euler()
    ca.dof.use_dof = True; ca.dof.aperture_fstop = f / 12; ca.dof.focus_distance = (Vector(fuoco or mira) - Vector(cam)).length - .25; bpy.context.scene.camera = o
def nube(loc, dim, col, dens, scala=1.6, seme=0.0, taglio=.45, forma=None):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1, location=loc); o = bpy.context.object; o.scale = dim; m = bpy.data.materials.new("v"); m.use_nodes = True; n = m.node_tree; n.nodes.clear(); L = n.links.new
    out = n.nodes.new("ShaderNodeOutputMaterial"); v = n.nodes.new("ShaderNodeVolumePrincipled"); v.inputs["Color"].default_value = (*col, 1); v.inputs["Anisotropy"].default_value = .2; L(v.outputs[0], out.inputs["Volume"])
    tc = n.nodes.new("ShaderNodeTexCoord"); mp = n.nodes.new("ShaderNodeMapping"); mp.inputs["Location"].default_value = (seme, seme * 2, 0); mp.inputs["Scale"].default_value = dim; L(tc.outputs["Object"], mp.inputs[0])
    no = n.nodes.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = scala; no.inputs["Detail"].default_value = 7; no.inputs["Distortion"].default_value = .6; L(mp.outputs[0], no.inputs["Vector"])
    le = n.nodes.new("ShaderNodeVectorMath"); le.operation = "LENGTH"; L(tc.outputs["Object"], le.inputs[0]); mr = n.nodes.new("ShaderNodeMapRange"); mr.inputs[1].default_value = .2; mr.inputs[2].default_value = 1; mr.inputs[3].default_value = .3; mr.inputs[4].default_value = -.35; L(le.outputs["Value"], mr.inputs[0])
    ad = n.nodes.new("ShaderNodeMath"); L(no.outputs["Fac"], ad.inputs[0]); L(mr.outputs[0], ad.inputs[1]); r = n.nodes.new("ShaderNodeMapRange"); r.inputs[1].default_value = taglio; r.inputs[2].default_value = taglio + .3; r.inputs[3].default_value = 0; r.inputs[4].default_value = dens; L(ad.outputs[0], r.inputs[0]); L(r.outputs[0], v.inputs["Density"]); o.data.materials.append(m)

# --- soggetti
def oliva(u=.8): return mat((.075, .095, .04), .1, .5, u, .015, 40, bordo=(.32, .31, .27))
def acciaio(r=.3): return mat((.42, .43, .45), 1, r, .5, .008, 60, bordo=(.8, .8, .8))
def nero(r=.42): return mat((.018, .019, .021), .25, r, .7, .01, 60, bordo=(.22, .22, .23))

def mira():
    n = nero(.36); sc = nero(.6); P = []
    P.append(tornio([(.30, -1.5), (.33, -1.48), (.33, -1.0), (.24, -.75), (.17, -.6), (.17, .75), (.25, 1.05), (.40, 1.45), (.43, 1.5), (.43, 2.0), (.40, 2.02), (.37, 2.0), (.36, 1.7), (.0, 1.68)], n))
    v = mat((.02, .012, .03), .9, .04, 0, .0, 1); P.append(tornio([(.355, 1.80), (.25, 1.86), (.12, 1.885), (0.0001, 1.89)], v))
    ro = mat((1, .12, .03), luce=16); P.append(anello(.13, .007, ro, (0, 0, 1.93), (0, 0, 0))); P += [box(d, ro, q, w=.001) for d, q in (((.2, .012, .01), (.2, 0, 1.93)), ((.2, .012, .01), (-.2, 0, 1.93)), ((.012, .2, .01), (0, .2, 1.93)), ((.012, .2, .01), (0, -.2, 1.93)), ((.02, .02, .01), (0, 0, 1.93)))]; P.append(anello(.355, .008, mat((1, .4, .1), luce=3), (0, 0, 1.84), (0, 0, 0)))
    for z in (1.6, 1.68, 1.76): P.append(anello(.432, .008, n, (0, 0, z), (0, 0, 0)))
    for i in range(24): a = i * math.pi / 12; P.append(box((.03, .05, .38), sc, (.335 * math.cos(a), .335 * math.sin(a), -1.25), (0, 0, math.degrees(a) + 90), .008))
    for rot, pos in (((90, 0, 0), (0, -.3, .1)), ((0, 90, 0), (.3, 0, .1))):
        P.append(cil(.15, .3, n, pos, rot)); d = Vector(pos) - Vector((0, 0, .1)); q = Vector((0, 0, .1)) + d * 1.6; P.append(cil(.17, .16, sc, q, rot))
        for i in range(20): pass
    for z in (-.35, .6): P.append(cil(.225, .16, n, (0, 0, z))); P.append(box((.2, .3, .16), n, (0, .27, z)))
    P.append(box((.22, .12, 2.0), sc, (0, .47, .1)))
    for i in range(11): P.append(box((.24, .06, .09), n, (0, .42, -.8 + i * .18), w=.01))
    lega(P, (-.25, .5, 1.05), (90, 180, 30), 1.05)
    scena(ATT, (.12, 0, 1.0), (.0, -7.2, 1.35), 80, 5.5, fuoco=(.6, -1, 1))
def perforante():
    ot = mat((.62, .36, .10), 1, .22, .3, .004, 50, bordo=(.95, .75, .4)); ra = mat((.55, .22, .10), 1, .25, .2, .004, 50); ne = nero(.3)
    def colpo(loc, rot, s=1.0):
        P = [tornio([(.27, 0), (.30, .02), (.30, .07), (.255, .09), (.255, .13), (.30, .17), (.29, 1.35), (.20, 1.58), (.20, 1.8)], ot), tornio([(.19, 1.78), (.192, 1.95), (.165, 2.2), (.135, 2.34)], ra), tornio([(.135, 2.335), (.09, 2.52), (.045, 2.66), (.012, 2.73), (.0001, 2.735)], ne), anello(.193, .012, mat((.5, .02, .01), 0, .4), (0, 0, 1.83), (0, 0, 0))]
        lega(P, loc, rot, s)
    colpo((-.05, 0, 0), (0, 0, 0), .78); colpo((-.85, .5, 0), (0, 0, 0), .78); colpo((.72, .45, 0), (0, 0, 0), .78); colpo((1.55, -.6, .24), (0, -90, -28), .78); colpo((-1.25, -.75, .24), (90, 0, 62), .78)
    scena(ATT, (0, 0, 1.02), (.3, -7.2, 1.25), 82, 1.8, seme=4)
def bomba():
    """Granata a mano: corpo a spicchi, leva e anello della sicura."""
    ol = oliva(.9); ac = acciaio(.35); P = []
    prof = [(.0001, -.86)] + [(.66 * math.cos(a) ** .8, .86 * math.sin(a)) for a in np.linspace(-1.45, 1.2, 30)] + [(.24, .84), (.24, .95)]
    c = tornio(prof, ol, n=128); P.append(c)
    # solchi del corpo
    ta = []
    for z in (-.55, -.25, .05, .35, .62):
        r = .66 * math.cos(math.asin(z / .86)) ** .8; ta.append(anello(r + .006, .032, ol, (0, 0, z), (0, 0, 0)))
    for i in range(6):
        a = i * math.pi / 6; bpy.ops.mesh.primitive_torus_add(major_radius=1, minor_radius=.045, major_segments=96, rotation=(math.pi / 2, 0, a)); t = bpy.context.object; t.scale = (.675, .875, 1); ta.append(t)
    for t in ta: b = c.modifiers.new("s", "BOOLEAN"); b.operation = "DIFFERENCE"; b.object = t; b.solver = "FLOAT" if "FLOAT" in {e.identifier for e in b.bl_rna.properties["solver"].enum_items} else "EXACT"; t.hide_render = True
    c.modifiers.move(0, len(c.modifiers) - 1)
    P += ta; P.append(tornio([(.27, .9), (.27, 1.08), (.2, 1.12), (.2, 1.3), (.14, 1.34)], ac)); P.append(box((.3, .34, .16), ac, (0, 0, 1.3)))
    # leva
    prof = [(.12, 1.42), (.32, 1.40), (.52, 1.25), (.70, .85), (.78, .3), (.76, -.2)]
    vs = []; [vs.extend([(x, -.11, z), (x, .11, z)]) for x, z in prof]; me = bpy.data.meshes.new("leva"); me.from_pydata(vs, [], [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(len(prof) - 1)]); o = ogg("leva", me, ol); su = o.modifiers.new("s", "SUBSURF"); su.levels = su.render_levels = 3; so = o.modifiers.new("t", "SOLIDIFY"); so.thickness = .035; P.append(o)
    P.append(anello(.27, .026, ac, (-.42, -.16, 1.18), (78, 12, 20))); P.append(tubo([(-.17, -.1, 1.3), (0, -.2, 1.3), (.2, -.1, 1.31)], .02, ac)); P.append(tubo([(-.2, -.1, 1.33), (-.3, -.14, 1.42), (-.38, -.16, 1.42)], .018, ac))
    P.append(anello(.415, .016, mat((.8, .5, .04), 0, .5), (0, 0, .73), (0, 0, 0)))
    return P
def granata():
    P = bomba()
    lega(P, (0, 0, .83), (0, -9, -24), .93); scena(ATT, (.05, 0, 1.02), (0, -7.2, 1.5), 82, 2.0, seme=2)
def fumogeno():
    g = mat((.10, .115, .10), .3, .45, .8, .01, 40, bordo=(.42, .42, .4)); ac = acciaio(.35); P = [tornio([(.40, 0), (.43, .03), (.43, .12), (.40, .14), (.40, 1.42), (.43, 1.44), (.43, 1.54), (.38, 1.58), (.36, 1.58)], g)]
    P.append(cil(.405, .2, mat((.85, .42, .03), 0, .5, .5, bordo=(.4, .4, .38)), (0, 0, 1.12))); P.append(cil(.404, .05, mat((.75, .75, .72), 0, .5, .3), (0, 0, .93)))
    P += [cil(.13, .22, ac, (0, 0, 1.68)), box((.2, .24, .12), ac, (0, 0, 1.8))]
    for i in range(4): a = i * math.pi / 2 + .5; P.append(cil(.045, .02, nero(), (.24 * math.cos(a), .24 * math.sin(a), 1.585)))
    pr = [(.08, 1.88), (.28, 1.86), (.47, 1.66), (.50, 1.2), (.49, .75)]; vs = []; [vs.extend([(x, -.08, z), (x, .08, z)]) for x, z in pr]; me = bpy.data.meshes.new("leva"); me.from_pydata(vs, [], [(2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2) for i in range(4)]); o = ogg("leva", me, ac); su = o.modifiers.new("s", "SUBSURF"); su.levels = su.render_levels = 3; so = o.modifiers.new("t", "SOLIDIFY"); so.thickness = .03; P.append(o)
    lega(P, (.12, -.2, 0), (0, 0, -30), .92)
    nube((-.25, .5, 1.75), (1.75, .9, 1.25), (.72, .74, .78), 5.5, 1.5, 3, .47); nube((-1.3, .9, .6), (1.5, .9, .7), (.7, .73, .78), 4.5, 1.7, 8, .47); nube((1.5, 1.3, .7), (1.2, .7, .7), (.7, .73, .78), 4, 1.7, 5, .48)
    scena(TAT, (.0, 0, 1.12), (0, -7.4, 1.6), 78, 2.0, chiave=1.2, seme=6)
MIMETICA = [(.275, .22, .21), (.19, .145, .14), (.37, .305, .285), (.12, .09, .088)]   # la divisa dei rossi, come in mappa.gd
def operatore(posa, squadra=(.02, .1, .7), mimetica=MIMETICA):
    """L'operatore esportato da posa_per_carta.gd, con gli stessi colori dello shader del gioco."""
    d = open(posa, "rb").read(); nv, ni = np.frombuffer(d, "<u4", 2); k = 8
    def leggi(n, c, t="<f4"):
        nonlocal k; a = np.frombuffer(d, t, n * c, k).reshape(n, c); k += a.nbytes; return a
    v = leggi(nv, 3); r = leggi(nv, 3); c = leggi(nv, 4).copy(); uv = leggi(nv, 2); u2 = leggi(nv, 2); f = leggi(ni // 3, 3, "<i4")
    for _ in range(2):   # il colore sta sui vertici: senza punti in piu sulla stoffa le macchie della mimetica sparirebbero
        st = (np.floor(u2[f, 0] + .5) == 1).all(1); g = f[st]; e, dove = np.unique(np.sort(g[:, [0, 1, 1, 2, 2, 0]].reshape(-1, 2), 1), axis=0, return_inverse=True); m = dove.reshape(-1, 3) + nv
        v, r, c, uv, u2 = [np.r_[x, (x[e[:, 0]] + x[e[:, 1]]) / 2] for x in (v, r, c, uv, u2)]; nv = len(v)
        f = np.r_[f[~st], np.c_[g[:, 0], m[:, 0], m[:, 2]], np.c_[m[:, 0], g[:, 1], m[:, 1]], np.c_[m[:, 2], m[:, 1], g[:, 2]], m]
    def h(i): p = np.modf(np.abs(i * np.array([.1031, .1030, .0973])))[0]; p = p + (p * (p[:, [1, 0, 2]] + 33.33)).sum(1, keepdims=True); return np.modf((p[:, 0] + p[:, 1]) * p[:, 2])[0]
    def vn(p):
        i = np.floor(p); q = p - i; q = q * q * (3 - 2 * q); s = 0
        for a in (0, 1):
            for b in (0, 1):
                for e in (0, 1): s = s + h(i + [a, b, e]) * (q[:, 0] if a else 1 - q[:, 0]) * (q[:, 1] if b else 1 - q[:, 1]) * (q[:, 2] if e else 1 - q[:, 2])
        return s
    col = c[:, :3] ** 1.45; kind = np.floor(u2[:, 0] + .5); q = r * [5.6, 8.1, 5.6]; ca = np.tile(mimetica[0], (nv, 1)) ** 2.2
    for cc, s, a, b, o1, o2, t in ((mimetica[1], 1, 1, 2.7, 0, 0, .5), (mimetica[2], 1.25, 1, 2.5, 17, 5, .56), (mimetica[3], 1.7, 1, 2.5, 41, 9, .64)):
        n = vn(q * s + o1) * .6 + vn(q * s * b + o2) * .4; ca[n > t] = np.array(cc) ** 2.2
    col[kind == 1] = ca[kind == 1]; col[kind == 3] = squadra; sq = np.array(squadra); s6 = kind == 6; col[s6] = (sq * .8 + .2 * (sq @ [.3, .55, .15])) * .60 * (col[s6][:, :1] / .4767); col *= (.35 + .65 * c[:, 3:4]); p = np.c_[v[:, 0], -v[:, 2], v[:, 1]]
    ac = (kind[f] == 7).all(1)   # luci tattiche: pezzi a parte, accesi
    me = bpy.data.meshes.new("op"); me.from_pydata(p.tolist(), [], f[~ac][:, ::-1].tolist()); at = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); at.data.foreach_set("color", np.c_[col, np.ones(nv)].astype("f4").ravel()); m = mat((.2, .2, .2), .05, .6, 0, .002, 160, vcol=True)
    o = ogg("op", me, m)
    if ac.any(): ml = bpy.data.meshes.new("luci"); ml.from_pydata(p.tolist(), [], f[ac][:, ::-1].tolist()); ol = ogg("luci", ml, mat(tuple(squadra), luce=7)); ol.parent = o
    return o, p[:, 2].max()
def scatto():
    "solo il fondo e la polvere: il soldato in corsa e la scia li aggiunge carta_scatto.py"
    nube((-1.0, .4, .10), (1.2, .6, .26), (.6, .55, .5), 3, 2.4, 2, .46)
    scena(TAT, (-.05, 0, 1.12), (.0, -7.2, 1.0), 76, 2.4, chiave=1.5, seme=8)
def piastra():
    c = [(-.72, -1.0), (.72, -1.0), (.8, -.92), (.8, .42), (.42, 1.0), (-.42, 1.0), (-.8, .42), (-.8, -.92)]
    te = mat((.055, .07, .035), 0, .75, .35, .012, 120, bordo=(.25, .26, .2)); P = [lastra(c, .17, te, w=.05, curva=.16)]; gi = mat((.6, .57, .45), 0, .6, .3)
    P.append(testo("PIASTRA\nLIV. IV", .2, gi, (0, -.02, .55), (90, 0, 0)))
    for x, z, r in ((-.3, -.12, .15), (.28, -.45, .13), (.12, .12, .11)):   # colpi fermati
        y = .16 * x * x; P.append(tornio([(r * 1.25, 0), (r, .035), (r * .62, .02), (r * .3, -.03), (.0001, -.05)], mat((.10, .10, .10), .6, .55, .8, .03, 25, bordo=(.55, .53, .5)), (x, y - .005, z), (90, 0, 0))); P.append(tornio([(.0001, .06), (r * .3, .05), (r * .42, 0)], mat((.55, .25, .10), 1, .3, .4), (x, y - .005, z), (90, 0, 0)))
        for k in range(7): a = k * .9 + x * 9; l = r * (1.3 + .5 * (k % 3)); P.append(box((l, .004, .012), nero(), (x + math.cos(a) * (r + l / 2), .16 * (x + math.cos(a) * (r + l / 2)) ** 2 - .001, z + math.sin(a) * (r + l / 2)), (0, -math.degrees(a), 0), .001))
    lega(P, (0, 0, 1.03), (-8, 0, 26), 1.0); lega([lastra(c, .17, te, w=.05, curva=.16)], (.75, .75, 1.0), (-8, 0, 20))
    scena(DIF, (.1, 0, 1.02), (0, -7.2, 1.35), 82, 2.0, seme=5)
def kit():
    ve = mat((.055, .10, .045), 0, .8, .3, .012, 140, bordo=(.2, .27, .17)); ne = nero(.7); bi = mat((.8, .8, .76), 0, .7, .1, .004, 90); lu = mat((.05, .62, .22), 0, .45, .1); P = [box((1.9, .8, 1.25), ve, (0, 0, .64), w=.14), box((1.5, .22, .85), ve, (0, -.45, .52), w=.09)]
    P += [tubo([(-.93, -.02, .15), (-.95, -.02, 1.0), (-.8, -.02, 1.255), (.8, -.02, 1.255), (.95, -.02, 1.0), (.93, -.02, .15)], .016, ne)]
    P += [cil(.33, .03, bi, (0, -.565, .56), (90, 0, 0), w=.008), box((.42, .03, .14), lu, (0, -.59, .56), w=.01), box((.14, .03, .42), lu, (0, -.59, .56), w=.01)]
    P += [tubo([(-.35, 0, 1.24), (-.33, 0, 1.5), (0, 0, 1.56), (.33, 0, 1.5), (.35, 0, 1.24)], .045, ne)]
    for x in (-.62, .62): P += [box((.11, .84, .02), ne, (x, 0, 1.27), w=.005), box((.11, .02, 1.05), ne, (x, -.41 if abs(x) > .75 else -.565, .6), w=.005), box((.17, .05, .13), mat((.03, .03, .03), 0, .35, .4), (x, -.585, .82), w=.02)]
    lega(P, (-.1, .1, 0), (0, 0, 22), 1.0)
    be = [tornio([(.06, -.19), (.24, -.19), (.24, .19), (.06, .19)], bi)]; [be.append(anello(.05 + .03 * i, .006, mat((.55, .55, .5), 0, .8), (0, 0, .192), (0, 0, 0))) for i in range(1, 7)]; lega(be, (1.05, -.95, .24), (90, 0, 35))
    for i, x in enumerate((-1.2, -1.02)): lega([tornio([(.05, 0), (.05, .42), (.03, .46), (.03, .5)], mat((.25, .9, .5), 0, .08, 0)), cil(.035, .12, acciaio(), (0, 0, .55)), tornio([(.012, .6), (.012, .85)], acciaio())], (x, -.95 - i * .12, .055), (90, 0, 70 + i * 9), 1.1)
    scena(CUR, (0, 0, .78), (0, -7.2, 1.9), 84, 2.0, seme=9)
def drone():
    n = nero(.4); gr = mat((.10, .11, .115), .3, .45, .6, bordo=(.4, .4, .4)); P = [box((.72, 1.0, .24), gr, (0, 0, 0), w=.1), box((.5, .62, .12), n, (0, .05, .16), w=.05), box((.42, .3, .1), n, (0, -.42, -.12), w=.04)]
    pal = mat((.05, .05, .055), 0, .4); vel = bpy.data.materials.new("vel"); vel.use_nodes = True; b = vel.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = (.5, .55, .6, 1); b.inputs["Alpha"].default_value = .10; b.inputs["Roughness"].default_value = .3
    for sx in (-1, 1):
        for sy in (-1, 1):
            q = (sx * 1.02, sy * .82); an = math.degrees(math.atan2(q[1], q[0])); L = math.hypot(*q); P += [box((L - .2, .11, .075), n, (q[0] * .56, q[1] * .56, .05), (0, 0, an), .03), cil(.115, .24, gr, (q[0], q[1], .11)), cil(.05, .06, acciaio(), (q[0], q[1], .26)), cil(.62, .004, vel, (q[0], q[1], .275), w=.001)]
            for a in (0, 180): r = sx * 37 + sy * 20 + a; P.append(box((.6, .075, .012), pal, (q[0] + .3 * math.cos(math.radians(r)), q[1] + .3 * math.sin(math.radians(r)), .275), (12, 0, r), .005))
            P += [box((.06, .06, .3), n, (q[0] * .95, q[1] * .95, -.12), w=.02), cil(.028, .02, mat((1, .25, .05) if sy < 0 else (.1, 1, .3), luce=25), (q[0], q[1] - .115, .1), (90, 0, 0))]
    P += [cil(.15, .2, n, (0, -.52, -.2), (90, 0, 0)), tornio([(.11, 0), (.08, .03), (.0001, .045)], mat((.02, .02, .05), .9, .03), (0, -.62, -.2), (90, 0, 0)), anello(.12, .01, mat((1, .55, .12), luce=12), (0, -.625, -.2), (90, 0, 0))]
    lega(P, (0, 0, 1.55), (14, -9, 24), .84)
    l = bpy.data.lights.new("s", "SPOT"); l.energy = 4200; l.color = (1, .72, .35); l.spot_size = math.radians(42); l.spot_blend = .3; l.shadow_soft_size = .03; o = bpy.data.objects.new("s", l); bpy.context.collection.objects.link(o); o.location = (.2, -.65, 1.2); o.rotation_euler = (math.radians(8), 0, 0)
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, .8), scale=(5, 3, 1.6)); v = bpy.data.materials.new("aria"); v.use_nodes = True; t = v.node_tree; t.nodes.clear(); u = t.nodes.new("ShaderNodeOutputMaterial"); s = t.nodes.new("ShaderNodeVolumeScatter"); s.inputs["Density"].default_value = .035; t.links.new(s.outputs[0], u.inputs["Volume"]); bpy.context.object.data.materials.append(v)
    scena(TAT, (0, 0, 1.18), (0, -7.4, 1.0), 74, 2.6, seme=7)
def giubbotto():
    te = mat((.085, .095, .055), 0, .85, .2, .012, 150, bordo=(.25, .26, .19)); sc = mat((.055, .062, .038), 0, .85, .15, .012, 150); ne = nero(.6); K = .22; P = []
    y = lambda x: K * x * x
    c = [(-.72, -.95), (.72, -.95), (.78, -.85), (.78, .28), (.5, .62), (.44, .95), (.24, .95), (.17, .78), (-.17, .78), (-.24, .95), (-.44, .95), (-.5, .62), (-.78, .28), (-.78, -.85)]
    P.append(lastra(c, .24, te, w=.07, curva=K)); P.append(lastra([(x, z) for x, z in c], .2, sc, (0, 1.0, 0), w=.07, curva=-.1))
    for s in (-1, 1):
        P.append(tubo([(s * .34, .08, .86), (s * .35, .1, 1.12), (s * .36, .45, 1.28), (s * .35, .85, 1.12), (s * .34, 1.0, .86)], .085, te)); P[-1].data.bevel_depth = .09; P.append(box((.2, .07, .13), ne, (s * .34, .0, .82), w=.02))
        P.append(tubo([(s * .74, .22, -.45), (s * .98, .45, -.45), (s * .98, .8, -.45), (s * .72, 1.0, -.45)], .13, sc))
    for z in (.42, .24): 
        for i in range(7): x = -.48 + i * .16; P.append(box((.13, .035, .1), sc, (x, y(x) - .015, z), (0, 0, math.degrees(math.atan(2 * K * x))), .012))
    P.append(box((.46, .03, .13), mat((.55, .5, .36), 0, .8, .1), (0, -.02, .60), w=.01)); P.append(testo("WOD", .13, ne, (0, -.04, .60), (90, 0, 0)))
    for x in (-.47, 0, .47):
        a = math.degrees(math.atan(2 * K * x)); P.append(box((.42, .24, .72), te, (x, y(x) - .12, -.42), (0, 0, a), .05)); P.append(box((.43, .26, .2), sc, (x, y(x) - .13, -.12), (0, 0, a), .035)); P.append(box((.09, .02, .3), ne, (x, y(x) - .262, -.2), (0, 0, a), .006)); P.append(box((.13, .04, .07), ne, (x, y(x) - .27, -.33), (0, 0, a), .015))
    P.append(cil(.085, .5, ne, (-.62, .0, .62), (0, 8, 0))); P.append(tornio([(.022, 0), (.014, .6)], ne, (-.6, 0, .86), (0, 8, 0)))
    lega(P, (0, -.2, 1.0), (0, 0, 24), .98); scena(DIF, (.05, 0, 1.12), (0, -7.4, 1.5), 78, 2.2, seme=3)

# --- pezzi per le carte di trappole e fuoco
def nodi(m): n = m.node_tree; return n, n.nodes["Principled BSDF"], n.links.new
def mesh(vs, fs, m, liscio=True):
    me = bpy.data.meshes.new("m"); me.from_pydata([tuple(map(float, v)) for v in vs], [], fs); me.validate(); return ogg("m", me, m, liscio=liscio)
def testo_su(t, dim, m, x, z, su, sp=.006):
    """Scritta in rilievo che segue una superficie curva: su(x) da la y del pezzo."""
    c = bpy.data.curves.new("x", "FONT"); c.body = t; c.size = dim; c.extrude = sp; c.bevel_depth = .002; c.align_x = "CENTER"; c.align_y = "CENTER"; c.font = bpy.data.fonts.load(FONT); o = bpy.data.objects.new("x", c); bpy.context.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    for v in me.vertices: a, b, h = v.co; v.co = (a + x, su(a + x) - h, b + z)
    me.materials.clear(); return ogg("x", me, m, liscio=False)
def legno(col, seme=0.0, asse=0):
    """Legno grezzo: venature lunghe, crepe scure, spigoli chiari."""
    m = bpy.data.materials.new("l"); m.use_nodes = True; n, b, L = nodi(m); b.inputs["Roughness"].default_value = .82; tc = n.nodes.new("ShaderNodeTexCoord"); f = []
    for lungo, fitto in ((.7, 13), (1.6, 60)):
        mp = n.nodes.new("ShaderNodeMapping"); mp.inputs["Location"].default_value = (seme, seme * 1.7, seme * .6); mp.inputs["Scale"].default_value = [lungo if k == asse else fitto for k in range(3)]; L(tc.outputs["Object"], mp.inputs[0])
        no = n.nodes.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = 1; no.inputs["Detail"].default_value = 5; no.inputs["Distortion"].default_value = .5; L(mp.outputs[0], no.inputs["Vector"]); f.append(no.outputs["Fac"])
    me = n.nodes.new("ShaderNodeMath"); me.operation = "MULTIPLY_ADD"; me.inputs[1].default_value = .55; L(f[1], me.inputs[0]); h = n.nodes.new("ShaderNodeMath"); h.operation = "MULTIPLY"; h.inputs[1].default_value = .5; L(f[0], h.inputs[0]); L(h.outputs[0], me.inputs[2])
    r = n.nodes.new("ShaderNodeValToRGB"); e = r.color_ramp.elements; e[0].position = .38; e[0].color = (*[c * .13 for c in col], 1); e[1].position = .68; e[1].color = (*[min(1, c * 1.5) for c in col], 1); q = e.new(.47); q.color = (*[c * .7 for c in col], 1); L(me.outputs[0], r.inputs[0]); L(r.outputs[0], b.inputs["Base Color"])
    bu = n.nodes.new("ShaderNodeBump"); bu.inputs["Strength"].default_value = .75; bu.inputs["Distance"].default_value = .02; L(me.outputs[0], bu.inputs["Height"]); L(bu.outputs[0], b.inputs["Normal"]); return m
def rum(x, y, s, rg_seme=0):
    """Rumore morbido per le forme (somma di onde storte)."""
    r = np.random.default_rng(rg_seme); t = 0
    for i in range(9): a = r.uniform(0, 2 * math.pi); f = s * r.uniform(.6, 2.6); t = t + np.sin((x * math.cos(a) + y * math.sin(a)) * f + r.uniform(0, 6.3)) / (1 + f / s)
    return t / 4
def terra(cx=0, cy=0, lx=2.2, ly=1.5, alt=.12, seme=1, ciuffi=0, sassi=60):
    """Terreno smosso con sassi e ciuffi d'erba secca, sopra il pavimento del set."""
    n = 220; X, Y = np.meshgrid(np.linspace(-1, 1, n), np.linspace(-1, 1, n)); d = np.sqrt(X ** 2 + Y ** 2) + .16 * rum(X, Y, 5, seme); q = np.clip((1 - d) / .5, 0, 1); q = q * q * (3 - 2 * q)
    H = lambda x, y, q: q * (alt + alt * .35 * rum(x, y, 5, seme + 1) + .018 * rum(x, y, 34, seme + 2)) - .02
    x = X * lx + cx; y = Y * ly + cy; z = H(x, y, q); f = [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(n - 1) for i in range(n - 1)]
    m = mat((.075, .052, .034), 0, .95, .5, .035, 22, bordo=(.14, .10, .065)); mesh(np.c_[x.ravel(), y.ravel(), z.ravel()], f, m)
    rg = np.random.default_rng(seme); ms = [mat(c, 0, .85, .5, .02, 14, bordo=(.3, .28, .25)) for c in ((.12, .11, .10), (.17, .14, .11), (.08, .075, .075))]
    for i in range(sassi):
        a = rg.uniform(0, 6.28); k = rg.uniform(.1, 1.05) ** .6; u, v = k * math.cos(a), k * math.sin(a); j = min(n - 1, int((v + 1) / 2 * (n - 1))), min(n - 1, int((u + 1) / 2 * (n - 1))); r = rg.uniform(.012, .05) if i % 7 else rg.uniform(.05, .085)
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2, radius=r, location=(u * lx + cx, v * ly + cy, max(0, z[j]) + r * .3), rotation=tuple(rg.uniform(0, 6, 3))); o = bpy.context.object; o.scale = (1, rg.uniform(.6, .9), rg.uniform(.45, .8)); o.data.materials.append(ms[i % 3])
        for w in o.data.vertices: w.co *= rg.uniform(.8, 1.12)
    er = [mat(c, 0, .8) for c in ((.20, .17, .07), (.12, .13, .045), (.27, .21, .10))]
    for i in range(ciuffi):
        a = rg.uniform(0, 6.28); k = rg.uniform(.35, .95); gx, gy = k * math.cos(a) * lx + cx, k * math.sin(a) * ly + cy; vs = []; fs = []
        for g in range(16):
            b = rg.uniform(0, 6.28); l = rg.uniform(.10, .34); p = rg.uniform(.3, 1.0) * l; ox, oy = rg.normal(0, .035, 2); s = len(vs); w = rg.uniform(.004, .008)
            for t in np.linspace(0, 1, 6): px = gx + ox + math.cos(b) * p * t * t; py = gy + oy + math.sin(b) * p * t * t; pz = l * t * (1 - .25 * t) + .02; e = w * (1 - t * .92); vs += [(px - e, py, pz), (px + e, py, pz)]
            fs += [(s + 2 * h, s + 2 * h + 1, s + 2 * h + 3, s + 2 * h + 2) for h in range(5)]
        mesh(vs, fs, er[i % 3])
def fuoco(seme=4, lingue=9, b=360, h=600):
    """Fiamma a lingue: ognuna sale ondeggiando e si assottiglia, il bordo e strappato dal rumore. Torna il calore, base in basso."""
    from scipy.ndimage import map_coordinates, gaussian_filter
    rg = np.random.default_rng(seme); Y, X = np.mgrid[0:1:h * 1j, -1:1:b * 1j]; T = np.zeros((h, b))
    def r(fx, fy):   # rumore allungato verso l'alto
        g = rg.random((fy + 4, fx + 4)); a = map_coordinates(g, [Y * fy + 1, (X + 1) / 2 * fx + 1], order=3); return (a - .5) * 2
    x = X + (r(4, 5) * .30 + r(9, 11) * .11) * np.clip(Y * 1.6, 0, 1) + r(22, 26) * .035 * np.clip(Y * 3, 0, 1); y = Y + r(12, 9) * .03
    for i in range(lingue):
        c = rg.normal(0, .20) if i else 0; al = rg.uniform(.38, .80) * (1 - .7 * abs(c)) if i else .93; w = rg.uniform(.13, .22) if i else .30; f, q = rg.uniform(3, 6), rg.uniform(0, 6.3); t = np.clip(y / al, 0, 1.2)
        cx = c * (1 - .25 * t) + .10 * t * np.sin(f * t + q); la = w * np.clip(t / .16 + .35, 0, 1) * np.clip(1 - t, 0, 1) ** .72 + 1e-4; d = np.clip(1 - np.abs(x - cx) / la, 0, 1); T = np.maximum(T, (d ** .75) * (1.12 - .72 * t))
    for k in range(9):   # lembi staccati in alto
        u, v, l = rg.normal(0, .22), rg.uniform(.68, .95), rg.uniform(.02, .045); T = np.maximum(T, .45 * np.clip(1 - np.hypot((x - u) / l, (y - v) / l / 1.6), 0, 1))
    T *= 1 - .38 * np.clip(r(8, 5) + .15, 0, 1) * np.clip(Y * 2.2, 0, 1); T *= np.clip(Y / .05, 0, 1) * np.clip((1 - np.abs(X)) / .1, 0, 1); return gaussian_filter(T, 1.1)
def fiamma(loc, alta, T, forza=7.0, specchio=False, larga=1.0):
    """La fiamma simulata su un piano verso la camera: il colore va dal rosso al giallo quasi bianco con il calore."""
    h, b = T.shape; T = T[:, ::-1] if specchio else T; t = np.clip(T, 0, 1); im = np.zeros((h, b, 4), "f4"); q = np.clip(t * 1.25, 0, 1)
    im[..., 0] = np.clip(q * 2.4, 0, 1); im[..., 1] = np.clip(q ** 1.7 * .80, 0, 1); im[..., 2] = np.clip(q ** 4.2 * .42, 0, 1); im[..., 3] = np.clip((t - .035) / .30, 0, 1) ** 1.25
    i = bpy.data.images.new("f", b, h, alpha=True, float_buffer=True); i.colorspace_settings.name = "Linear Rec.709"; i.alpha_mode = "CHANNEL_PACKED"; i.pixels.foreach_set(im.ravel()); i.update(); l = alta * b / h * larga
    me = bpy.data.meshes.new("f"); me.from_pydata([(-l / 2, 0, 0), (l / 2, 0, 0), (l / 2, 0, alta), (-l / 2, 0, alta)], [], [(0, 1, 2, 3)]); uv = me.uv_layers.new(); [setattr(uv.data[k], "uv", c) for k, c in enumerate(((0, 0), (1, 0), (1, 1), (0, 1)))]
    m = bpy.data.materials.new("f"); m.use_nodes = True; n = m.node_tree; n.nodes.clear(); L = n.links.new; tx = n.nodes.new("ShaderNodeTexImage"); tx.image = i; tx.interpolation = "Cubic"; em = n.nodes.new("ShaderNodeEmission"); L(tx.outputs[0], em.inputs[0]); em.inputs[1].default_value = forza
    tr = n.nodes.new("ShaderNodeBsdfTransparent"); mx = n.nodes.new("ShaderNodeMixShader"); u = n.nodes.new("ShaderNodeOutputMaterial"); L(tx.outputs[1], mx.inputs[0]); L(tr.outputs[0], mx.inputs[1]); L(em.outputs[0], mx.inputs[2]); L(mx.outputs[0], u.inputs[0]); o = ogg("f", me, m, loc, liscio=False); o.visible_shadow = False; return o

def claymore():
    ol = oliva(1.0); ne = nero(.5); ac = acciaio(.35); K = .3; y = lambda x: K * x * x; P = []
    c = [(-.94, -.44), (.94, -.44), (1.0, -.37), (1.0, .42), (.92, .50), (-.92, .50), (-1.0, .42), (-1.0, -.37)]
    P.append(lastra(c, .26, ol, w=.045, curva=K, passi=48)); d = [(-.86, -.31), (.86, -.31), (.90, -.27), (.90, .33), (.86, .37), (-.86, .37), (-.90, .33), (-.90, -.27)]
    P.append(lastra(d, .06, ol, (0, -.035, 0), w=.03, curva=K, passi=48))
    gi = mat((.55, .50, .30), 0, .7, .8, .01, 40, bordo=(.10, .12, .05))
    for r, z, s in (("FRONTE VERSO", .17, .205), ("IL NEMICO", -.09, .235)): P.append(testo_su(r, s, gi, 0, z, lambda x: y(x) - .034, .012))
    for s in (-1, 1):
        for k in range(2): P.append(cil(.022, .03, ac, (s * .955, y(.955) + .0, -.25 + k * .5), (90, 0, s * 25), w=.005))
        for a in (-21, 21): P.append(cil(.024, 1.0, ac, (s * .62 + math.sin(math.radians(a)) * .33, y(.62) + .13, -.80), (0, a, 0), w=.005))
        P += [cil(.075, .10, ne, (s * .52, .20, .54)), cil(.058, .10, ne, (s * .52, .20, .62), n=6), tornio([(.034, .62), (.034, .90), (.026, .93), (.018, .94)], ac, (s * .52, .20, 0))]
    P += [box((.40, .13, .05), ol, (0, .13, .52), w=.015), box((.05, .13, .10), ol, (-.13, .13, .57), w=.012), box((.05, .13, .10), ol, (.13, .13, .57), w=.012)]
    P.append(tubo([(.52, .2, .92), (.56, .2, 1.05), (.75, .25, 1.10), (1.0, .4, .8), (1.12, .5, .1), (1.2, .3, -.7), (1.6, -.1, -1.0), (2.1, -.4, -1.02), (3.0, -.3, -1.05)], .019, mat((.30, .035, .02), 0, .4)))
    P.append(tubo([(-.52, .2, .92), (-.54, .24, 1.02), (-.70, .5, .95), (-.85, .7, .3), (-.8, .9, -.6), (-.4, 1.1, -1.05)], .019, mat((.30, .035, .02), 0, .4)))
    lega(P, (-.04, 0, 1.16), (-7, 0, 27), .98); terra(0, .15, 2.1, 1.25, .10, 3, 9); scena(ATT, (.0, 0, 1.0), (0, -7.0, 1.0), 78, 6.0, chiave=1.25, seme=11, fuoco=(-.1, -.2, 1.1))
def filo():
    ac = acciaio(.28); P = bomba(); g = lega(P, (-.60, -.02, .80), (0, 5, 172), .43)
    P = [box((.24, .22, 2.3), legno((.20, .125, .065), 3, 2), (-.93, .16, .95), (0, 4, 14), .03), box((.13, .13, 1.0), legno((.17, .11, .06), 8, 2), (1.62, 2.3, .42), (0, -7, 20), .02)]
    na = mat((.055, .058, .062), .1, .55, .3, .004, 80)   # nastro telato attorno al palo e alla granata
    from scipy.spatial import ConvexHull
    for z, h, k in ((.66, .085, .0), (.735, .07, .012), (.86, .06, .0)):
        q = np.array([(-.60 + (.292 + k) * math.cos(a), -.02 + (.292 + k) * math.sin(a)) for a in np.linspace(0, 6.28, 48)] + [(-.95 + dx * (.135 + k), .16 + dy * (.13 + k)) for dx in (-1, 1) for dy in (-1, 1)]); q = q[ConvexHull(q).vertices]; n = len(q); t = [.018 * math.sin(z * 90 + 3 * x) + .05 * (x + .7) * (1 if k else -1) for x, y in q]
        o = mesh([(x, y, z - h / 2 + e) for (x, y), e in zip(q, t)] + [(x, y, z + h / 2 + e) for (x, y), e in zip(q, t)], [(a, (a + 1) % n, n + (a + 1) % n, n + a) for a in range(n)], na, False); o.modifiers.new("s", "SOLIDIFY").thickness = .01
    # il filo: teso dalla sicura al paletto in fondo, all'altezza delle gambe
    A = Vector((-.43, -.12, 1.30)); fe = mat((.75, .74, .70), 1, .22, luce=0); fe.node_tree.nodes["Principled BSDF"].inputs["Emission Color"].default_value = (1, .72, .45, 1); fe.node_tree.nodes["Principled BSDF"].inputs["Emission Strength"].default_value = .55
    B = Vector((1.60, 2.18, .80)); tubo([tuple(A.lerp(B, t) + Vector((0, 0, -.03 * math.sin(math.pi * t)))) for t in np.linspace(0, 1, 9)], .0065, fe)
    for i in range(4): anello(.095, .009, ac, (1.60, 2.28, .77 + i * .02), (0, -7, 0))
    for i in range(5): t = .012 + i * .007; anello(.016, .006, fe, tuple(A.lerp(B, t)), (60, 40, 20))
    if POSA:   # chi sta per passarci
        o, alto = operatore(POSA, (.75, .03, .02)); s = 2.35 / alto; o.scale = (s,) * 3; o.rotation_mode = "ZYX"; o.rotation_euler = (0, math.radians(6), math.radians(-28)); o.location = (.95, 4.0, .0); area((3.4, 5.6, 2.6), (.95, 4.0, 1.2), (1, .30, .10), 700, 1.0); area((-.6, 1.6, 3.0), (.95, 4.0, 1.1), (1, .8, .62), 170, 1.0)
    terra(-.2, 1.0, 2.6, 1.9, .07, 7, 16, 80); scena(ATT, (.0, 0, 1.0), (.35, -6.6, 1.25), 74, 6.5, chiave=1.3, seme=12, fuoco=(-.6, -.25, 1))
def lembo(punti, largo, m, seme=0):
    """Striscia di stoffa a pieghe lungo un percorso, con il fondo sfilacciato."""
    q = np.array(punti, float); t = np.linspace(0, len(q) - 1, 46); c = np.stack([np.interp(t, range(len(q)), q[:, k]) for k in range(3)], 1)
    for _ in range(5): c[1:-1] = (c[:-2] + c[2:] + 2 * c[1:-1]) / 4
    rg = np.random.default_rng(seme); d = np.gradient(c, axis=0); d /= np.linalg.norm(d, axis=1)[:, None]; n = 22; vs = []; a0 = np.array([.45, 1, 0]) / 1.097; u = np.linspace(-1, 1, n); fr = rg.uniform(-.5, 1, n)
    for i in range(46):
        k = i / 45; a = a0 - d[i] * (a0 @ d[i]); a /= np.linalg.norm(a); b = np.cross(d[i], a); w = largo * (.55 + .6 * min(1, k * 1.8)); pi = .22 * np.sin(u * 5.5 + seme + k * 2.2) + .10 * np.sin(u * 11 + 2 * seme - k * 3)
        for j in range(n): vs.append(c[i] + a * u[j] * w + b * pi[j] * w + d[i] * (.05 * fr[j] if i == 45 else 0))
    o = mesh(vs, [(i * n + j, i * n + j + 1, (i + 1) * n + j + 1, (i + 1) * n + j) for i in range(45) for j in range(n - 1)], m); o.modifiers.new("s", "SOLIDIFY").thickness = .010; return o
def molotov():
    ve = mat((.7, .36, .10), 0, .03); b = ve.node_tree.nodes["Principled BSDF"]; b.inputs["Transmission Weight"].default_value = 1; b.inputs["IOR"].default_value = 1.35; bn = b.inputs["Normal"]; [ve.node_tree.links.remove(l) for l in list(bn.links)]
    P = [tornio([(.0001, .05), (.20, .03), (.33, 0), (.37, .05), (.375, .10), (.375, .86), (.35, .98), (.27, 1.12), (.17, 1.28), (.135, 1.40), (.128, 1.62), (.155, 1.63), (.16, 1.70), (.15, 1.73), (.115, 1.735), (.105, 1.62), (.105, 1.40), (.14, 1.27), (.24, 1.10), (.32, .96), (.345, .85), (.345, .11), (.0001, .08)], ve)]
    li = mat((.95, .42, .05), 0, .02); b = li.node_tree.nodes["Principled BSDF"]; b.inputs["Transmission Weight"].default_value = .75; b.inputs["IOR"].default_value = 1.2; b.inputs["Emission Color"].default_value = (1, .30, .03, 1); b.inputs["Emission Strength"].default_value = .10; [li.node_tree.links.remove(l) for l in list(b.inputs["Normal"].links)]
    P.append(tornio([(.0001, .085), (.338, .115), (.340, .80), (.335, .82), (.0001, .815)], li))
    ca = mat((.50, .42, .27), 0, .85, .8, .012, 34, bordo=(.62, .55, .4)); n = 60; an = np.linspace(-1.75, 1.75, n); rg = np.random.default_rng(2); st = rg.uniform(-.012, .012, (2, n))
    vs = [(.379 * math.sin(a), -.379 * math.cos(a), z) for k, z0 in enumerate((.26, .66)) for i, a in enumerate(an) for z in (z0 + st[k][i],)]; o = mesh(vs, [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], ca); P.append(o); so = o.modifiers.new("s", "SOLIDIFY"); so.thickness = .006; so.offset = 1
    ro = mat((.28, .03, .015), 0, .8, .7, bordo=(.5, .42, .27)); su = lambda x: -math.sqrt(max(.0001, .387 ** 2 - x * x)); P.append(testo_su("WOD", .235, ro, 0, .46, su, .003))
    # straccio: piu lembi ritorti che escono dal collo
    st = mat((.44, .38, .28), 0, .95, .8, .03, 60, bordo=(.62, .56, .45)); ne = mat((.03, .022, .018), 0, .95, .5, .03, 60)
    P.append(tubo([(0, 0, .95), (.02, 0, 1.3), (0, 0, 1.70)], .075, st))
    for k, (p, l, m) in enumerate((([(0, .02, 1.66), (.05, -.02, 1.83), (.16, -.08, 1.85), (.235, -.12, 1.70), (.25, -.13, 1.50), (.30, -.12, 1.30)], .125, st), ([(0, 0, 1.66), (.02, -.08, 1.82), (.08, -.17, 1.80), (.12, -.20, 1.62), (.11, -.19, 1.47)], .10, st), ([(0, 0, 1.64), (-.03, 0, 1.82), (-.06, -.02, 1.96)], .10, ne), ([(0, 0, 1.64), (.04, .02, 1.84), (.05, .01, 1.94)], .09, ne))): P.append(lembo(p, l, m, k))
    lega(P, (.05, 0, .01), (0, -11, -12), .98); fiamma((-.31, -.04, 1.66), 1.12, fuoco(4), 2.6, larga=1.5); fiamma((-.20, -.26, 1.70), .66, fuoco(9, 6), 2.0, True, 1.5)
    rg = np.random.default_rng(8)
    for i in range(26): h = rg.random(); bpy.ops.mesh.primitive_uv_sphere_add(radius=rg.uniform(.004, .010), segments=8, ring_count=6, location=(-.36 + rg.normal(0, .12 + .35 * h), rg.uniform(-.5, .3), 2.0 + h * 1.1)); bpy.context.object.data.materials.append(mat((1, .32, .05), luce=rg.uniform(6, 18)))
    for z, e in ((2.1, 55), (2.45, 35)): l = bpy.data.lights.new("p", "POINT"); l.energy = e; l.color = (1, .42, .10); l.shadow_soft_size = .16; o = bpy.data.objects.new("p", l); bpy.context.collection.objects.link(o); o.location = (-.40, -.40, z)
    scena(ATT, (-.05, 0, 1.18), (0, -7.4, 1.4), 74, 2.2, chiave=.8, seme=13)
def sacco(m, loc, rot, d=(.80, .48, .30), seme=0):
    """Sacco di sabbia: pieno al centro, schiacciato sotto, bocche cucite ai lati, pieghe nella tela."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=2); bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=34, use_grid_fill=True); c = np.array([v.co for v in bm.verts]); r = (np.abs(c) ** 4.5).sum(1) ** (1 / 4.5); c = c / r[:, None]; x, y, z = c.T; e = np.clip((np.abs(x) - .72) / .28, 0, 1)
    z = z * (1 - .55 * e ** 2.2); y = y * (1 + .05 * e); z = np.where(z < 0, z * .82, z) + .07 * rum(x + seme, y, 1.3, seme); pi = np.sin(y * 19 + 3 * rum(x, y, 2, seme)) * e * .06 + .020 * rum(x * 2, y + z, 9, seme + 5); z = z + pi * np.sign(z + .01); y = y + .03 * rum(x, z, 4, seme + 9)
    for v, q in zip(bm.verts, np.c_[x * d[0] / 2, y * d[1] / 2, z * d[2] / 2]): v.co = q
    me = bpy.data.meshes.new("s"); bm.to_mesh(me); bm.free(); P = [ogg("s", me, m, loc, rot)]; cu = mat((.10, .085, .06), 0, .9)
    for s in (-1, 1): q = tubo([(s * d[0] * .47, yy * d[1] * .40, .012 * math.sin(yy * 9 + seme)) for yy in np.linspace(-1, 1, 9)], .011, cu); q.parent = P[0]
    return P
def tela(col, seme): return mat(col, 0, .97, 0, .014, 80)
def barricata():
    ac = acciaio(.4); ru = mat((.20, .11, .07), .7, .6, .6, .01, 60, bordo=(.45, .40, .36)); rg = np.random.default_rng(4); P = []; buio = mat((.008, .007, .006), 0, 1)
    for i, x in enumerate((-1.12, 1.12)): P.append(box((.21, .21, 2.35), legno((.15, .10, .06), 20 + i, 2), (x, .14, 1.1), (0, (-2, 2)[i], 0), .025))
    fori = []
    for i, (z, a) in enumerate(((.30, 2), (.70, -4), (1.10, 3), (1.50, -2), (1.90, 4))):
        c = ((.25, .155, .085), (.19, .125, .075), (.30, .20, .115))[i % 3]; l = 2.75 - .18 * (i % 2); cx = rg.uniform(-.07, .07); yy = -.02 - .045 * (i % 2); n = 14   # assi con le teste spezzate
        zz = np.linspace(-.165, .165, n); sx = -l / 2 + rg.uniform(-.05, .05, n); dx = l / 2 + rg.uniform(-.05, .05, n); P.append(lastra([(dx[k], zz[k]) for k in range(n)] + [(sx[k], zz[k]) for k in range(n)][::-1], .075, legno(c, i * 3.1), (cx, yy - .04, z), (0, a, 0), .008))
        for x in (-1.1, 1.1):
            for d in (-.08, .07): P.append(cil(.024, .02, ac, (x + d * .5, yy - .05, z - math.tan(math.radians(a)) * x + d), (90, 0, 0), w=.005))
        if i in (1, 2, 3, 4):
            for q in range(1 + i % 2): x = (-.35, .55, -.62, .2, .75, -.1)[(i + q * 2) % 6]; fori.append((x, yy - .043, z - math.tan(math.radians(a)) * x + rg.uniform(-.05, .05), c))
    P.append(box((3.0, .07, .27), legno((.22, .14, .08), 31), (0, -.15, 1.10), (0, 37, 0), .014))
    for x, z in ((-1.05, 1.9), (1.05, .31)): P += [cil(.026, .02, ac, (x + d, -.19, z + d * .4), (90, 0, 0), w=.005) for d in (-.05, .05)]
    for x, y, z, c in fori:   # colpi presi: foro scuro e legno vivo scheggiato attorno
        P.append(cil(.026, .012, buio, (x, y - .001, z), (90, 0, 0), n=14, w=.002)); k = 17; an = np.linspace(0, 6.283, k, endpoint=False); r = [(rg.uniform(.05, .13) if abs(math.cos(a)) > .6 else rg.uniform(.032, .045)) for a in an]
        o = mesh([(.027 * math.cos(a), .0, .027 * math.sin(a)) for a in an] + [(q * math.cos(a), .004, q * math.sin(a)) for a, q in zip(an, r)], [(j, (j + 1) % k, k + (j + 1) % k, k + j) for j in range(k)], mat([min(1, q * 2.1) for q in c], 0, .9, .5, .02, 60), False); o.location = (x, y - .004, z); P.append(o)
    # filo spinato in cima
    for f, r in ((0, .20), (math.pi, .18)): P.append(tubo([(-1.45 + 2.9 * t, .10 + r * math.cos(t * 41 + f), 2.33 + r * math.sin(t * 41 + f)) for t in np.linspace(0, 1, 150)], .0095, ru))
    for t in np.linspace(.01, .99, 58):
        c = Vector((-1.45 + 2.9 * t, .10 + .20 * math.cos(t * 41), 2.33 + .20 * math.sin(t * 41)))
        for q in range(2): d = Vector(rg.normal(0, 1, 3)).normalized() * .055; P.append(tubo([tuple(c - d), tuple(c), tuple(c + d)], .0055, ru))
    ts = [tela(c, i) for i, c in enumerate(((.33, .265, .165), (.27, .22, .14), (.38, .31, .20)))]; k = 0
    for z, y, xs in ((.13, -.62, (-1.12, -.37, .39, 1.13)), (.345, -.60, (-.75, .02, .77)), (.555, -.56, (-.40, .38))):
        for x in xs: P += sacco(ts[k % 3], (x, y + rg.uniform(-.03, .03), z), (rg.uniform(-3, 3), rg.uniform(-3, 3), rg.uniform(-7, 7)), seme=k); k += 1
    lega(P, (0, .15, .0), (0, 0, 17), .80); terra(0, .0, 1.9, 1.1, .035, 5, 3, 60); scena(DIF, (0, 0, .98), (0, -7.6, 1.45), 76, 5.0, chiave=1.7, seme=14)

def torretta():
    """La torretta del gioco (strumenti/gadget.py) in grande: treppiede, corpo oliva, due canne, cassetta dei colpi, occhio rosso. Una canna ha appena sparato."""
    ol = oliva(.9); ol2 = mat((.045, .058, .026), .1, .55, .8, .012, 40, bordo=(.30, .30, .25)); ac = acciaio(.32); ne = nero(.4); gom = mat((.02, .02, .02), 0, .85); ar = mat((.85, .20, .015), 0, .45, .7, .006, 50, bordo=(.30, .28, .25)); ot = mat((.62, .36, .10), 1, .24, .3, .004, 50, bordo=(.95, .75, .4)); P = []
    for a in (-90, 30, 150):   # treppiede: gamba in due pezzi, morsetto, piede di gomma, tirante
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); q = lambda r, z: (r * c, r * s, z)
        P += [asta(q(.16, 1.30), q(.66, .62), .085, ol), asta(q(.56, .76), q(1.12, .10), .052, ac), asta(q(.60, .70), q(.70, .57), .105, ne), asta(q(.10, .52), q(.62, .66), .026, ac), cil(.17, .10, gom, q(1.15, .05)), cil(.07, .10, ac, q(1.13, .13))]
        P += [cil(.022, .24, ac, q(.645, .635), (90, 0, a))]
    P += [cil(.22, .36, ol, (0, 0, 1.30)), cil(.07, .80, ac, (0, 0, .82)), cil(.27, .07, ne, (0, 0, 1.50)), cil(.235, .05, ar, (0, 0, 1.555)), cil(.20, .10, ac, (0, 0, 1.62))]
    for i in range(8): a = i * math.pi / 4; P.append(cil(.022, .03, ac, (.245 * math.cos(a), .245 * math.sin(a), 1.535), n=6))
    # testa: davanti e -y
    z = 1.98; P += [box((.34, .46, .22), ol2, (0, 0, 1.76), w=.03), lastra([(-.36, -.25), (.36, -.25), (.36, .16), (.27, .27), (-.27, .27), (-.36, .16)], 1.12, ol, (0, -.56, z), w=.035), box((.36, .56, .06), ol2, (0, .20, z + .30), w=.02), box((.40, .05, .30), ne, (0, -.575, z - .02), w=.02)]
    for s in (-1, 1):
        P += [box((.045, .60, .32), ol2, (s * .385, .10, z - .02), w=.015)] + [cil(.018, .02, ac, (s * .412, y, z + h), (0, 90, 0), n=6, w=.003) for y in (-.14, .34) for h in (-.14, .10)]
        x = s * .125; P += [cil(.050, 1.05, ac, (x, -1.08, z - .02), (90, 0, 0)), cil(.088, .52, ne, (x, -.84, z - .02), (90, 0, 0)), cil(.076, .20, ne, (x, -1.62, z - .02), (90, 0, 0)), cil(.034, .012, mat((.002, .002, .002), 0, 1), (x, -1.722, z - .02), (90, 0, 0), w=.001)]
        for i in range(6): P.append(anello(.088, .013, ne, (x, -.63 - .085 * i, z - .02), (90, 0, 0)))
        for y in (-1.57, -1.66): P.append(box((.165, .035, .035), mat((.004, .004, .004), 0, 1), (x, y, z - .02), w=.004))
    P.append(box((.40, .07, .13), ac, (0, -1.12, z - .02), w=.02))
    # cassetta dei colpi e nastro
    P += [box((.38, .62, .54), ol2, (.66, .10, z - .13), w=.035), box((.41, .65, .06), ol, (.66, .10, z + .165), w=.018), box((.05, .30, .04), ac, (.66, .10, z + .22), w=.012), box((.012, .40, .17), ar, (.857, .10, z - .13), w=.003), box((.10, .03, .16), ac, (.66, -.225, z + .06), w=.01), box((.28, .012, .13), ar, (.66, -.216, z - .18), w=.003)]
    for i in range(9): P.append(cil(.027, .30, ot, (.40 + .035 * math.sin(i * .5), -.10 - .062 * i + .20, z + .13 + .05 * math.sin(i * .42)), (90, 0, 82), w=.006))
    # occhio, antenna, tre lucine
    ro = mat((1, .006, .002), luce=5); P += [box((.27, .34, .23), ne, (-.20, -.30, z + .385), w=.035), box((.31, .40, .03), ol2, (-.20, -.32, z + .515), w=.01), cil(.105, .05, ac, (-.20, -.485, z + .385), (90, 0, 0)), cil(.075, .02, ro, (-.20, -.512, z + .385), (90, 0, 0)), anello(.082, .016, ne, (-.20, -.515, z + .385), (90, 0, 0))]
    P += [tubo([(.20, .42, z + .25), (.21, .44, z + .60), (.25, .47, z + .86)], .012, ne), cil(.028, .05, ne, (.25, .47, z + .87))] + [cil(.018, .02, mat((.10, 1, .22), luce=10), (.21 + .055 * i, -.10, z + .338)) for i in range(3)]
    e = lega(P, (-.12, .10, .0), (0, 0, 30), .93); bpy.context.view_layer.update(); b = e.matrix_world @ Vector((-.125, -1.74, z - .02)); v = (e.matrix_world.to_3x3() @ Vector((0, -1, 0))).normalized()
    VAMPE.append((tuple(b), tuple(b + v * .5)))   # la vampa si dipinge dopo la resa (vampa), qui c'e la sua luce sul metallo
    l = bpy.data.lights.new("p", "POINT"); l.energy = 60; l.color = (1, .42, .10); l.shadow_soft_size = .10; o = bpy.data.objects.new("p", l); bpy.context.collection.objects.link(o); o.location = b + v * .14
    rg = np.random.default_rng(3)
    for i in range(22): d = (v + Vector(rg.normal(0, .45, 3))).normalized() * rg.uniform(.25, .95); bpy.ops.mesh.primitive_uv_sphere_add(radius=rg.uniform(.004, .009), segments=8, ring_count=6, location=b + d); bpy.context.object.data.materials.append(mat((1, .28, .03), luce=rg.uniform(3, 9)))
    for x, y, r in ((.55, -1.15, 20), (.85, -.85, 75), (.20, -1.25, 130), (1.05, -1.05, 160), (.72, -1.42, 100), (-.95, -.95, 40)): lega([tornio([(.0001, 0), (.030, .002), (.030, .012), (.024, .018), (.030, .026), (.029, .17), (.024, .19), (.020, .19), (.020, .05), (.0001, .05)], ot, n=32)], (x, y, .034), (0, 90, r), 1.0)
    scena(ATT, (.0, 0, 1.06), (0, -7.4, 1.65), 72, 5.0, chiave=1.5, seme=17, fuoco=(-.1, -.5, 1.4))
VAMPE = []
def vampa(file, canna, davanti):
    """Vampa dello sparo sull'immagine finita: cuore bianco, quattro lingue irregolari lungo la canna e alone caldo."""
    from bpy_extras.object_utils import world_to_camera_view as wc
    from PIL import Image
    s = bpy.context.scene; im = np.asarray(Image.open(file).convert("RGB"), float) / 255; h, w = im.shape[:2]; P = [wc(s, s.camera, Vector(q)) for q in (canna, davanti)]; (x0, y0), (x1, y1) = [(q.x * w, (1 - q.y) * h) for q in P]
    k = w / 640; Y, X = np.mgrid[0:h, 0:w]; an = np.arctan2(Y - y0, X - x0); r = np.hypot(X - x0, Y - y0) / k + 1e-3; dir0 = math.atan2(y1 - y0, x1 - x0); luce = np.zeros((h, w)); rg = np.random.default_rng(12)
    for da, l, la in ((0, 118, .17), (.42, 66, .12), (-.50, 74, .12), (1.25, 52, .10), (-1.35, 58, .10), (2.6, 30, .12), (-2.5, 26, .12)):
        d = np.angle(np.exp(1j * (an - dir0 - da))) + .05 * np.sin(r / 7 + da * 9) * (r / l); luce += np.exp(-(d / (la * (1.15 - .8 * np.clip(r / l, 0, 1)))) ** 2) * np.clip(1 - r / l, 0, 1) ** .8 * 1.5
    luce += 1.9 * np.exp(-(r / 17) ** 2); al = .42 * np.exp(-r / 46) + .16 * np.exp(-r / 130); c = np.stack([luce * 1.5 + al, luce ** 1.5 * .85 + al * .42, luce ** 2.6 * .42 + al * .10], -1)
    im = 1 - (1 - im) * np.exp(-np.clip(c, 0, 6)); Image.fromarray((np.clip(im, 0, 1) * 255 + .5).astype("u1")).save(file)
def asta(a, b, r, m):
    a, b = Vector(a), Vector(b); o = cil(r, (b - a).length, m, tuple((a + b) / 2), n=40); o.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler(); return o
def adrenalina():
    """Siringa da campo: vetro, liquido ambra che fa luce, stantuffo premuto a meta, ago con le gocce. Due fiale in piedi."""
    def vetro(c=(.92, .96, 1)):
        m = mat(c, 0, .02); n = m.node_tree; b = n.nodes["Principled BSDF"]; b.inputs["Transmission Weight"].default_value = 1; b.inputs["IOR"].default_value = 1.32; [n.links.remove(l) for k in ("Normal", "Roughness") for l in list(b.inputs[k].links)]; b.inputs["Roughness"].default_value = .02; return m
    def liquido(e):
        m = mat((1, .22, .004), 0, .05); n = m.node_tree; b = n.nodes["Principled BSDF"]; b.inputs["Transmission Weight"].default_value = .55; b.inputs["Emission Color"].default_value = (1, .17, .002, 1); b.inputs["Emission Strength"].default_value = e; [n.links.remove(l) for l in list(b.inputs["Normal"].links)]; return m
    ve, li, ac, ne = vetro(), liquido(.55), acciaio(.22), nero(.45); ol = oliva(.8); gi = mat((.95, .48, .02), 0, .4, .5, .006, 50, bordo=(.35, .30, .22)); bi = mat((.80, .76, .66), 0, .7, .5, .004, 40, bordo=(.5, .45, .36)); P = []
    P += [tornio([(.27, -.80), (.27, .78), (.24, .86), (.12, .90), (.12, .84), (.235, .80), (.243, .76), (.243, -.80)], ve), tornio([(.0001, -.26), (.236, -.26), (.236, .755), (.22, .80), (.10, .83), (.0001, .83)], li)]
    P += [tornio([(.0001, -.42), (.238, -.42), (.238, -.38), (.21, -.36), (.238, -.34), (.238, -.29), (.12, -.27), (.0001, -.27)], ne), cil(.055, 1.15, ac, (0, 0, -.98)), cil(.25, .07, ac, (0, 0, -1.57)), cil(.20, .05, ne, (0, 0, -1.62))]
    P += [cil(.315, .13, ol, (0, 0, -.80)), cil(.33, .03, ac, (0, 0, -.73)), cil(.315, .09, ol, (0, 0, .80)), box((1.02, .17, .075), ac, (0, 0, -.86), w=.035)] + [anello(.115, .034, ac, (s * .50, 0, -.90), (90, 0, 0)) for s in (-1, 1)]
    for a in (45, 135, 225, 315): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); P.append(cil(.020, 1.55, ac, (.292 * c, .292 * s, 0)))
    P += [tornio([(.13, .86), (.13, .93), (.085, .96), (.075, 1.08), (.05, 1.12), (.0001, 1.12)], gi), cil(.0135, .72, ac, (0, 0, 1.44), w=.002), cil(.045, .05, ac, (0, 0, 1.13))]
    # tacche e fulmine: stanno sulla curva del vetro, dal lato della camera
    r = .274; su = lambda x: -math.sqrt(max(.0001, r * r - x * x))
    for i in range(11): l = .15 if i % 5 == 0 else .085; n = 6; xs = np.linspace(.245 - l, .245, n); P.append(mesh([(x, su(x), -.24 + i * .094 + h) for h in (0, .014) for x in xs], [(j, j + 1, n + j + 1, n + j) for j in range(n - 1)], bi, False))
    fu = [(.03, .36), (-.15, .02), (-.03, .02), (-.07, -.26), (.13, .11), (.01, .11), (.09, .36)]; bm = bmesh.new(); f = bm.faces.new([bm.verts.new((x - .03, 0, z + .24)) for x, z in fu])
    for k in range(1, 12): bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(-.2 + k * .035, 0, 0), plane_no=(1, 0, 0))
    for v in bm.verts: v.co.y = su(v.co.x) - .004
    me = bpy.data.meshes.new("f"); bm.to_mesh(me); bm.free(); o = ogg("f", me, mat((.02, .012, .006), 0, .6)); o.modifiers.new("s", "SOLIDIFY").thickness = .008; P.append(o)
    lega(P, (.10, 0, 1.09), (0, -40, 0), .82); rg = np.random.default_rng(6); d = Vector((-math.sin(math.radians(40)), 0, math.cos(math.radians(40)))); punta = Vector((.10, 0, 1.09)) + d * 1.80 * .82
    for i in range(11):   # schizzo dalla punta: gocce sempre piu rade che ricadono
        t = i / 10; bpy.ops.mesh.primitive_uv_sphere_add(radius=.030 * (1 - .55 * t) * rg.uniform(.7, 1.2), segments=20, ring_count=12, location=punta + d * (.02 + .52 * t) + Vector((rg.normal(0, .035 * t + .003), rg.normal(0, .04), -.22 * t * t))); g = bpy.context.object; g.scale = (1, 1, 1.35); g.rotation_euler = (0, -.7, 0); g.data.materials.append(liquido(.4)); g.data.shade_smooth()
    for x, y, h, a in ((-.92, .10, 0, 20), (-.38, .55, 0, -25)):   # fiale
        lega([tornio([(.0001, 0), (.20, 0), (.215, .02), (.215, .46), (.19, .54), (.11, .60), (.11, .70), (.095, .70), (.095, .60), (.17, .53), (.195, .45), (.195, .03), (.0001, .02)], ve), tornio([(.0001, .03), (.19, .035), (.19, .34), (.0001, .345)], liquido(.35)), cil(.135, .11, ac, (0, 0, .735)), cil(.10, .02, gi, (0, 0, .795)), tornio([(.2175, .10), (.2175, .30)], bi)], (x, y, h), (0, 0, a), .92)
    l = bpy.data.lights.new("p", "POINT"); l.energy = 26; l.color = (1, .50, .10); l.shadow_soft_size = .25; o = bpy.data.objects.new("p", l); bpy.context.collection.objects.link(o); o.location = (.15, -.75, .75)
    scena(TAT, (.05, 0, 1.05), (0, -7.4, 1.35), 74, 5.0, chiave=1.1, seme=21, fuoco=(.1, -.25, 1.2))

if __name__ == "__main__":
    for nome in NOMI or ["mira", "perforante", "granata", "fumogeno", "scatto", "piastra", "kit", "drone", "giubbotto", "claymore", "filo", "molotov", "barricata", "torretta", "adrenalina"]:
        pulisci(); globals()[nome](); bpy.context.scene.render.filepath = os.path.join(OUT, nome + ".png"); bpy.ops.render.render(write_still=True); [vampa(bpy.context.scene.render.filepath, *q) for q in VAMPE]; VAMPE.clear(); print("FATTO", nome, flush=True)
