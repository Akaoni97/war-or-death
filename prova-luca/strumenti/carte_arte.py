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
def granata():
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
MIMETICA = [(.36, .37, .26), (.23, .26, .17), (.45, .39, .28), (.13, .12, .09)]
def operatore(posa, squadra=(.02, .1, .7), mimetica=MIMETICA):
    """L'operatore esportato da posa_per_carta.gd, con gli stessi colori dello shader del gioco."""
    d = open(posa, "rb").read(); nv, ni = np.frombuffer(d, "<u4", 2); k = 8
    def leggi(n, c, t="<f4"):
        nonlocal k; a = np.frombuffer(d, t, n * c, k).reshape(n, c); k += a.nbytes; return a
    v = leggi(nv, 3); r = leggi(nv, 3); c = leggi(nv, 4).copy(); uv = leggi(nv, 2); u2 = leggi(nv, 2); f = leggi(ni // 3, 3, "<i4")
    def h(i): p = np.modf(np.abs(i * np.array([.1031, .1030, .0973])))[0]; p = p + (p * (p[:, [1, 0, 2]] + 33.33)).sum(1, keepdims=True); return np.modf((p[:, 0] + p[:, 1]) * p[:, 2])[0]
    def vn(p):
        i = np.floor(p); q = p - i; q = q * q * (3 - 2 * q); s = 0
        for a in (0, 1):
            for b in (0, 1):
                for e in (0, 1): s = s + h(i + [a, b, e]) * (q[:, 0] if a else 1 - q[:, 0]) * (q[:, 1] if b else 1 - q[:, 1]) * (q[:, 2] if e else 1 - q[:, 2])
        return s
    col = c[:, :3] ** 1.45; kind = np.floor(u2[:, 0] + .5); q = r * [9, 13, 9]; ca = np.tile(mimetica[0], (nv, 1)) ** 2.2
    for cc, s, a, b, o1, o2, t in ((mimetica[1], 1, 1, 2.7, 0, 0, .5), (mimetica[2], 1.25, 1, 2.5, 17, 5, .56), (mimetica[3], 1.7, 1, 2.5, 41, 9, .64)):
        n = vn(q * s + o1) * .6 + vn(q * s * b + o2) * .4; ca[n > t] = np.array(cc) ** 2.2
    col[kind == 1] = ca[kind == 1]; col[kind == 3] = squadra; col *= (.35 + .65 * c[:, 3:4]); p = np.c_[v[:, 0], -v[:, 2], v[:, 1]]
    me = bpy.data.meshes.new("op"); me.from_pydata(p.tolist(), [], f[:, ::-1].tolist()); at = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); at.data.foreach_set("color", np.c_[col, np.ones(nv)].astype("f4").ravel()); m = mat((.2, .2, .2), .05, .6, 0, .002, 160, vcol=True)
    return ogg("op", me, m), p[:, 2].max()
def scatto():
    o, alto = operatore(POSA); s = 2.3 / alto; o.scale = (s,) * 3; o.rotation_mode = "ZYX"; o.rotation_euler = (0, math.radians(9), math.radians(48)); o.location = (-.12, 0, .02)
    rg = np.random.default_rng(3)
    for i in range(26):   # scie dietro alla corsa
        z = rg.uniform(.2, 2.0); l = rg.uniform(.7, 1.9); x = -rg.uniform(.25, .9) - l / 2; y = rg.uniform(.25, .7); box((l, .008, .008), mat((1, .55, .2), luce=rg.uniform(1.5, 5)), (x, y, z), w=.002)
    nube((-1.1, .4, .12), (1.3, .6, .32), (.6, .55, .5), 3, 2.4, 2, .46)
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

def claymore():
    ol = oliva(.8); ne = nero(.5); ac = acciaio(.35); gi = mat((.62, .60, .46), 0, .6, .3)
    c = [(-.92, -.42), (.92, -.42), (.98, -.34), (.98, .40), (.90, .50), (-.90, .50), (-.98, .40), (-.98, -.34)]
    P = [lastra(c, .2, ol, w=.05, curva=.2)]; y = lambda x: .2 * x * x
    for z in (-.27, .36): P += [box((.24, .03, .03), ol, (x, y(x) - .01, z), (0, 0, math.degrees(math.atan(.4 * x))), .01) for x in np.linspace(-.8, .8, 8)]
    for i, r in enumerate(("FRONTE VERSO", "IL NEMICO")): P.append(testo(r, .17, gi, (0, -.03, .16 - i * .2), (90, 0, 0), .008))
    for s in (-1, 1):   # gambe a forbice e detonatori
        for a in (-24, 24): P.append(cil(.022, .85, ac, (s * .6 + math.sin(math.radians(a)) * .30, .10, -.72), (0, a, 0)))
        P += [cil(.055, .16, ne, (s * .55, .16, .56)), tornio([(.035, .6), (.035, .86), (.02, .9)], ac, (s * .55, .16, 0))]
    P.append(box((.34, .10, .09), ne, (0, .1, .54), w=.02)); P.append(tubo([(.55, .16, .88), (.7, .2, 1.05), (1.0, .3, .9), (1.15, .4, .2), (1.3, .2, -.9), (1.9, -.4, -1.02), (2.6, -.2, -1.02)], .016, mat((.35, .06, .03), 0, .5)))
    lega(P, (0, 0, 1.08), (-6, 0, 20), .98); scena(ATT, (.05, 0, 1.0), (0, -7.2, 1.2), 80, 2.0, seme=11)
def filo():
    ol = oliva(.8); ac = acciaio(.3); le = mat((.17, .10, .05), 0, .85, .6, .03, 18, bordo=(.32, .22, .13)); P = []
    for x, y, a in ((-.95, .2, 4), (1.35, 1.6, -5)): P.append(box((.17, .17, 1.9), le, (x, y, .9), (0, a, 8), .025))
    z = 1.05; P.append(tubo([(-.86, .1, z), (.2, .75, z - .012), (1.28, 1.5, z)], .017, mat((.85, .86, .9), .6, .25, luce=.5)))
    # carica legata al palo, con la sicura tirata dal filo
    P += [tornio([(.0001, -.36), (.17, -.33), (.20, -.27), (.20, .22), (.16, .30), (.08, .32), (.08, .42), (.05, .46)], ol, (-.72, -.02, z - .28)), cil(.206, .05, mat((.75, .48, .04), 0, .5, .4), (-.72, -.02, z - .13))]
    P += [anello(.105, .015, ac, (-.60, -.06, z + .16), (80, 20, 40)), tubo([(-.50, -.02, z + .14), (-.2, .3, z + .02), (.1, .68, z - .01)], .0095, ac)]
    for dz in (-.42, -.2): P.append(anello(.235, .022, mat((.10, .10, .11), 0, .7), (-.80, .05, z + dz), (0, 4, 0)))
    for i in range(5): P.append(anello(.13, .011, ac, (1.33, 1.58, z - .05 + i * .025), (0, -5, 0)))
    scena(ATT, (-.12, 0, 1.0), (.5, -7.2, 1.45), 80, 2.6, seme=12, fuoco=(-.6, 0, 1))
def molotov():
    ve = mat((.10, .055, .012), 0, .05); b = ve.node_tree.nodes["Principled BSDF"]; b.inputs["Transmission Weight"].default_value = .85; b.inputs["IOR"].default_value = 1.45; b.inputs["Base Color"].default_value = (.55, .26, .06, 1)
    P = [tornio([(.0001, 0), (.34, 0), (.37, .04), (.37, .86), (.34, 1.0), (.16, 1.28), (.125, 1.38), (.125, 1.66), (.15, 1.67), (.15, 1.74), (.12, 1.75)], ve)]
    P.append(tornio([(.0001, .03), (.335, .03), (.345, .07), (.345, .72), (.0001, .72)], mat((.75, .30, .04), 0, .1, luce=.35)))
    st = mat((.62, .56, .44), 0, .95, .5, .03, 26, bordo=(.7, .64, .52)); P.append(tubo([(0, 0, 1.3), (0, 0, 1.74), (.05, -.03, 1.88), (.17, -.06, 1.92), (.25, -.08, 1.78), (.27, -.09, 1.58)], .075, st)); P.append(tubo([(0, 0, 1.7), (-.04, .02, 1.9), (-.1, .02, 1.98)], .07, st))
    P.append(cil(.376, .34, mat((.52, .45, .30), 0, .8, .4, bordo=(.62, .55, .4)), (0, 0, .5), w=.004)); P.append(testo("WOD", .19, mat((.10, .05, .03), 0, .8), (0, -.385, .5), (90, 0, 0)))
    lega(P, (0, 0, .02), (0, -7, -14), .98)
    # fiamme: gocce luminose sovrapposte, calde al centro
    rg = np.random.default_rng(5)
    for i in range(34):
        h = rg.random(); r = (1 - h) * .15 + .025; x = -.12 + rg.normal(0, .07) + h * .16; z = 1.93 + h * .62; col = (1, .42 - .34 * h, .06 - .055 * h)
        bpy.ops.mesh.primitive_uv_sphere_add(radius=1, segments=24, ring_count=14, location=(x, rg.normal(-.02, .06), z), rotation=(0, rg.normal(.1, .25), 0)); o = bpy.context.object; o.scale = (r * .62, r * .62, r * 1.9); o.data.shade_smooth()
        m = bpy.data.materials.new("f"); m.use_nodes = True; n = m.node_tree; n.nodes.clear(); u = n.nodes.new("ShaderNodeOutputMaterial"); mx = n.nodes.new("ShaderNodeMixShader"); tr = n.nodes.new("ShaderNodeBsdfTransparent"); em = n.nodes.new("ShaderNodeEmission"); em.inputs[0].default_value = (*col, 1); em.inputs[1].default_value = 1.9 - .9 * h; lw = n.nodes.new("ShaderNodeLayerWeight"); lw.inputs[0].default_value = .35
        inv = n.nodes.new("ShaderNodeMath"); inv.operation = "MULTIPLY_ADD"; inv.inputs[1].default_value = -.75; inv.inputs[2].default_value = .55; inv.use_clamp = True; n.links.new(lw.outputs["Facing"], inv.inputs[0]); n.links.new(inv.outputs[0], mx.inputs[0]); n.links.new(tr.outputs[0], mx.inputs[1]); n.links.new(em.outputs[0], mx.inputs[2]); n.links.new(mx.outputs[0], u.inputs[0]); o.data.materials.append(m)
    l = bpy.data.lights.new("p", "POINT"); l.energy = 90; l.color = (1, .5, .15); l.shadow_soft_size = .15; o = bpy.data.objects.new("p", l); bpy.context.collection.objects.link(o); o.location = (.0, -.5, 2.2)
    scena(ATT, (0, 0, 1.2), (0, -7.4, 1.5), 74, 2.0, seme=13)
def barricata():
    le = lambda c: mat(c, 0, .8, .7, .03, 16, bordo=(.42, .31, .2)); ac = acciaio(.35); rg = np.random.default_rng(4); P = []
    for x in (-1.12, 1.12): P.append(box((.22, .24, 2.3), mat((.085, .09, .1), .3, .5, .8, bordo=(.4, .4, .4)), (x, .12, 1.1), w=.03))
    for i, (z, a) in enumerate(((.32, 3), (.74, -5), (1.16, 6), (1.58, -3), (1.98, 4))):
        c = ((.21, .125, .065), (.16, .09, .045), (.25, .16, .09))[i % 3]; P.append(box((2.62 - .1 * (i % 2), .075, .29), le(c), (rg.uniform(-.05, .05), -.05 - .035 * (i % 2), z), (0, a, 0), .015))
        for x in (-1.1, 1.1):
            for d in (-.06, .06): P.append(cil(.022, .03, ac, (x + d * .6, -.13, z - math.tan(math.radians(a)) * x + d), (90, 0, 0), w=.004))
    P.append(box((2.95, .08, .25), le((.19, .11, .055)), (0, -.16, 1.12), (0, 37, 0), .015))
    s = mat((.30, .27, .19), 0, .95, .3, .02, 90, bordo=(.36, .33, .25))
    for x, y, z in ((-.75, -.5, .14), (.0, -.55, .14), (.72, -.48, .14), (-.38, -.5, .37), (.4, -.5, .37)): o = box((.74, .42, .25), s, (x, y, z), (rg.uniform(-3, 3), rg.uniform(-3, 3), rg.uniform(-6, 6)), .11); o.modifiers["b"].segments = 6
    lega(P, (0, .1, 0), (0, 0, 14), .86); scena(DIF, (0, 0, .98), (0, -7.6, 1.6), 74, 2.6, chiave=1.3, seme=14)

if __name__ == "__main__":
    for nome in NOMI or ["mira", "perforante", "granata", "fumogeno", "scatto", "piastra", "kit", "drone", "giubbotto", "claymore", "filo", "molotov", "barricata"]:
        pulisci(); globals()[nome](); bpy.context.scene.render.filepath = os.path.join(OUT, nome + ".png"); bpy.ops.render.render(write_still=True); print("FATTO", nome, flush=True)
