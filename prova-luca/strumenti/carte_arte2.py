"""Illustrazioni delle undici carte di BattagliaPotenziata (v0.135) e del Colpo speciale, con gli attrezzi, le luci e i materiali di carte_arte.py. Nessun asset esterno.
Uso: python carte_arte2.py CARTELLA_USCITA [nomi separati da virgola] [campioni]   (RIS=50 per una bozza)"""
from carte_arte import *
TUTTE = ["mira_fine", "colpo_forte", "canna_lunga", "silenziatore", "pastiglie", "chirurgico", "elmetto", "scarponi", "razione", "bibita", "nastro", "colpo"]

def liscia(m, **v):
    """Toglie la grana a un materiale (vetro, liquidi, smalto) e mette i valori che si vogliono."""
    n = m.node_tree; b = n.nodes["Principled BSDF"]; [n.links.remove(l) for k in ("Normal", "Roughness") for l in list(b.inputs[k].links)]
    for k, x in v.items(): b.inputs[k.replace("_", " ")].default_value = x
    return m
def vetro(col=(.92, .96, 1), r=.03): return liscia(mat(col, 0, r), Transmission_Weight=1, IOR=1.35, Roughness=r)
def buio(): return liscia(mat((0, 0, 0), 0, 1), Roughness=1, Specular_IOR_Level=0)
def luce_punto(loc, en, col, dim=.2):
    l = bpy.data.lights.new("p", "POINT"); l.energy = en; l.color = col; l.shadow_soft_size = dim; o = bpy.data.objects.new("p", l); bpy.context.collection.objects.link(o); o.location = loc
def vuoto(o):
    """Toglie i tappi a un tornio: il profilo si chiude su se stesso e il buco resta un buco."""
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if len(f.verts) > 4], context="FACES_ONLY"); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def goccia(loc, r, m, s=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, segments=20, ring_count=12, location=loc); o = bpy.context.object; o.scale = s; o.data.materials.append(m); o.data.shade_smooth(); return o
def strati(anelli, m, tappi=True, liscio=True):
    """Una pelle tesa fra anelli con lo stesso numero di punti."""
    n = len(anelli[0]); vs = [p for a in anelli for p in a]; fs = [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for k in range(len(anelli) - 1) for i in range(n)]
    if tappi: fs += [tuple(range(n))[::-1], tuple((len(anelli) - 1) * n + i for i in range(n))]
    return mesh(vs, fs, m, liscio)
def ottone(): return mat((.62, .36, .10), 1, .22, .3, .004, 50, bordo=(.95, .75, .4))
def croce(l, m, loc, rot=(90, 0, 0), sp=.03): return lega([box((l, l * .33, sp), m, w=.006), box((l * .33, l, sp * 1.3), m, w=.006)], loc, rot)

def mira_fine():
    """Occhio di falco: il cannocchiale guarda chi lo guarda, e dentro la lente c'e l'occhio del rapace."""
    n = nero(.34); sc = nero(.6); oro = mat((.85, .50, .10), 1, .25, .4, .004, 50, bordo=(1, .8, .4)); P = []
    P.append(tornio([(.62, -2.6), (.66, -2.55), (.66, -1.9), (.40, -1.5), (.36, -.2), (.44, .1), (.84, .75), (.93, .85), (.93, 1.50), (.98, 1.53), (.98, 1.68), (.93, 1.70), (.87, 1.70), (.84, 1.40), (.84, 1.30), (.0001, 1.29)], n, n=128))
    for z in (.95, 1.05, 1.15, 1.25, 1.35): P.append(anello(.935, .017, n, (0, 0, z), (0, 0, 0)))
    P.append(anello(.955, .020, oro, (0, 0, 1.455), (0, 0, 0)))
    for a in (0, 90): P += [cil(.27, .42, n, (.0 if a == 0 else -.48, .48 if a == 0 else 0, -.85), (90, 0, a)), cil(.31, .22, sc, (.0 if a == 0 else -.74, .74 if a == 0 else 0, -.85), (90, 0, a))]
    for i in range(28): a = i * math.pi / 14; P.append(box((.05, .025, .20), sc, (.315 * math.cos(a), .74, -.85 + .315 * math.sin(a)), (90, 0, 0), .005))
    # l'occhio: iride a raggi, pupilla, palpebre di piume scure
    vs, fs, cc = [], [], []; rg = np.random.default_rng(5); N = 260; cerchi = [(.255, .02), (.31, .22), (.42, .75), (.56, 1.0), (.68, .62), (.76, .10), (.835, .02)]
    for i in range(N):
        g = rg.uniform(.55, 1.15) * (1.25 if i % 9 == 0 else 1)
        for r, f in cerchi: a = 2 * math.pi * i / N + rg.normal(0, .004); vs.append((r * math.cos(a), r * math.sin(a), 1.36 + .10 * (1 - (r / .85) ** 2))); cc.append((min(1, 1.0 * f * g), min(1, .27 * f * g * (1.15 if r < .6 else .7)), .006 * f * g, 1))
    k = len(cerchi); fs = [(i * k + j, ((i + 1) % N) * k + j, ((i + 1) % N) * k + j + 1, i * k + j + 1) for i in range(N) for j in range(k - 1)]
    ir = bpy.data.materials.new("iride"); ir.use_nodes = True; t = ir.node_tree; b = t.nodes["Principled BSDF"]; v = t.nodes.new("ShaderNodeVertexColor"); v.layer_name = "Col"; t.links.new(v.outputs["Color"], b.inputs["Base Color"]); t.links.new(v.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = .75; b.inputs["Roughness"].default_value = .35
    o = mesh(vs, fs, ir); at = o.data.color_attributes.new("Col", "FLOAT_COLOR", "POINT"); at.data.foreach_set("color", np.asarray(cc, "f4").ravel()); P.append(o)
    P.append(tornio([(.262, 1.455), (.20, 1.475), (.0001, 1.485)], liscia(mat((.001, .001, .001), 0, .05), Roughness=.05)))
    P.append(goccia((-.13, .15, 1.50), .060, mat((1, .93, .8), luce=9), (1, .8, .25))); P.append(goccia((.12, -.13, 1.50), .022, mat((1, .93, .8), luce=5), (1, 1, .25)))
    lu = mat((1, .55, .08), luce=8)   # tacche sottili: il mirino sta attorno all'occhio, non sopra
    for a in range(4): c, s = math.cos(a * math.pi / 2), math.sin(a * math.pi / 2); P.append(box((.24, .010, .006), lu, (.70 * c, .70 * s, 1.52), (0, 0, a * 90), .001))
    P.append(anello(.60, .0045, lu, (0, 0, 1.52), (0, 0, 0)))
    for z in (-1.15, -.42): P += [cil(.42, .20, n, (0, 0, z)), box((.36, .42, .20), n, (0, -.50, z))]
    P.append(box((.40, .14, 1.9), sc, (0, -.74, -.8)))
    lega(P, (.10, .55, 1.12), (90, 0, 14), .88); luce_punto((.25, -2.6, 1.5), 16, (1, .75, .4), .4)
    scena(ATT, (.0, 0, 1.06), (0, -7.4, 1.25), 78, 6.0, chiave=.9, seme=33, fuoco=(.25, -.75, 1.1))

def colpo_forte():
    """Colpo pesante: un proiettile enorme con la punta rovente, due cartucce da pistola accanto per dare la misura, la lastra bucata dietro."""
    ot = ottone(); ne = nero(.3); ra = mat((.55, .22, .10), 1, .25, .3, .004, 50, bordo=(.9, .5, .3)); ac = mat((.20, .21, .22), 1, .42, .8, .012, 18, bordo=(.55, .53, .5))
    cal = mat((1, .16, .01), 0, .4); n, b, L = nodi(cal); tc = n.nodes.new("ShaderNodeTexCoord"); sx = n.nodes.new("ShaderNodeSeparateXYZ"); r = n.nodes.new("ShaderNodeMapRange"); r.inputs[1].default_value = 1.60; r.inputs[2].default_value = 2.22; r.inputs[3].default_value = 0; r.inputs[4].default_value = 1
    L(tc.outputs["Object"], sx.inputs[0]); L(sx.outputs["Z"], r.inputs[0]); q = n.nodes.new("ShaderNodeMath"); q.operation = "POWER"; q.inputs[1].default_value = 1.5; L(r.outputs[0], q.inputs[0]); q2 = n.nodes.new("ShaderNodeMath"); q2.operation = "MULTIPLY"; q2.inputs[1].default_value = 5.5; cr = n.nodes.new("ShaderNodeValToRGB"); e = cr.color_ramp.elements; e[0].position = .15; e[0].color = (1, .03, 0, 1); e[1].position = .95; e[1].color = (1, .42, .05, 1); L(r.outputs[0], cr.inputs[0]); L(cr.outputs[0], b.inputs["Emission Color"]); L(q.outputs[0], q2.inputs[0]); b.inputs["Base Color"].default_value = (.20, .07, .03, 1); b.inputs["Metallic"].default_value = 1; b.inputs["Emission Color"].default_value = (1, .085, .002, 1); L(q2.outputs[0], b.inputs["Emission Strength"])
    og = [(.30, 1.38), (.305, 1.55)] + [(.305 * (1 - t ** 2.2) + .0, 1.55 + .80 * t) for t in np.linspace(.08, .985, 22)] + [(.0001, 2.352)]
    lega([tornio([(.36, 0), (.40, .03), (.40, .09), (.335, .12), (.335, .17), (.40, .22), (.385, 1.06), (.31, 1.24), (.31, 1.42)], ot, n=128), tornio(og, cal, n=128), anello(.313, .018, mat((.8, .10, .01), 0, .4), (0, 0, 1.44), (0, 0, 0)), anello(.394, .010, ne, (0, 0, .75), (0, 0, 0))], (-.30, -.30, 0), (0, 4, 0), .96)
    luce_punto((-.26, -.85, 2.05), 24, (1, .30, .06), .15)
    for x, y, an in ((-1.12, -.62, 0), (.62, -.80, 0)): lega([tornio([(.17, 0), (.19, .02), (.19, .05), (.16, .07), (.16, .10), (.185, .13), (.18, .72)], ot), tornio([(.172, .70)] + [(.172 * math.cos(t), .80 + .24 * math.sin(t)) for t in np.linspace(0, 1.56, 12)], ra)], (x, y, 0), (0, 0, an), .62)
    # la lastra: buco coi bordi strappati verso di noi
    N, K = 72, 26; rg = np.random.default_rng(8); fr = np.convolve(np.tile(rg.uniform(.75, 1.25, N), 3), np.ones(3) / 3, "same")[N:2 * N]; vs = []
    for j in range(K):
        t = j / (K - 1)
        for i in range(N):
            a = 2 * math.pi * i / N; pe = .5 + .5 * math.cos(a * 7); q = max(abs(math.cos(a)), abs(math.sin(a))); fuori = 1.42 / q; r0 = .36 * fr[i]; r = r0 + (fuori - r0) * t ** 1.6; y = -(.34 * fr[i] * (.45 + .75 * pe)) * math.exp(-((r - r0) / .13)); vs.append((r * math.cos(a), y, r * math.sin(a)))
    o = mesh(vs, [(j * N + i, j * N + (i + 1) % N, (j + 1) * N + (i + 1) % N, (j + 1) * N + i) for j in range(K - 1) for i in range(N)], ac); o.modifiers.new("s", "SOLIDIFY").thickness = .06
    P = [o] + [cil(.085, .07, ac, (x, -.05, z), (90, 0, 0), n=6) for x in (-1.2, 1.2) for z in (-1.2, 1.2)]; lega(P, (.62, 1.25, 1.36), (-7, 0, 14), .96); luce_punto((.65, 2.3, 1.4), 170, (1, .36, .10), .3)
    for i in range(26): goccia((rg.normal(-.2, .42), rg.uniform(-.9, .3), 2.1 + rg.normal(.12, .30)), rg.uniform(.004, .010), mat((1, .28, .03), luce=rg.uniform(4, 12)))
    scena(ATT, (0, 0, 1.12), (.2, -7.4, 1.35), 76, 4.0, seme=41, fuoco=(0, -.5, 1.3))

def canna_lunga():
    """Canna lunga: la canna scanalata viene verso di noi in diagonale, col freno di bocca, appoggiata sul suo bipiede."""
    ac = mat((.085, .088, .095), 1, .30, .8, .006, 60, bordo=(.55, .55, .56)); ne = nero(.42); br = mat((.23, .235, .24), .85, .36, .7, .004, 60, bordo=(.85, .85, .85)); ol = mat((.105, .085, .050), .1, .55, .6, .012, 45, bordo=(.36, .33, .27)); P = []
    # canna: sezione a otto scanalature
    N = 96; an = []
    for z, r, sc in [(-3.4, .235, 0), (-2.0, .235, 0), (-1.9, .205, 0), (-1.8, .20, .030)] + [(z, .20 - .012 * (z + 1.8) / 3, .030) for z in np.linspace(-1.7, 1.1, 15)] + [(1.2, .186, 0), (1.52, .186, 0)]:
        an.append([(((r - sc * max(0, math.cos(8 * a)) ** .6)) * math.cos(a), ((r - sc * max(0, math.cos(8 * a)) ** .6)) * math.sin(a), z) for a in (2 * math.pi * i / N for i in range(N))])
    P.append(strati(an, ac))
    P += [tornio([(.215, 1.44), (.235, 1.46), (.235, 1.58), (.215, 1.60)], br)]
    # freno di bocca: tre camere aperte ai lati
    P += [cil(.155, .98, br, (0, 0, 2.05)), vuoto(tornio([(.115, 2.45), (.115, 2.59), (.13, 2.60), (.27, 2.60), (.30, 2.57), (.30, 2.48), (.27, 2.45), (.115, 2.45)], br)), cil(.118, .02, buio(), (0, 0, 2.550))]
    for z in (1.66, 1.93, 2.20, 2.47): P.append(box((.60, .50, .085), br, (0, 0, z), w=.03))
    for s in (-1, 1): P.append(box((.44, .055, .95), br, (0, s * .235, 2.05), w=.02))
    P += [box((.62, .40, 1.5), ol, (0, -.06, -2.75), w=.07), box((.30, .10, 1.4), ne, (0, .30, -2.7), w=.01)] + [box((.32, .06, .06), ne, (0, .37, -3.3 + .13 * i), w=.008) for i in range(11)]
    P += [cil(.265, .22, ne, (0, 0, -.55)), box((.30, .22, .20), ne, (0, -.28, -.55), w=.03)]
    e = lega(P, (-.66, .45, 1.60), (90, 0, 0), .98); e.rotation_euler = (math.radians(97), 0, math.radians(40)); bpy.context.view_layer.update()
    a = e.matrix_world @ Vector((0, -.36, -.55)); d = e.matrix_world.to_3x3() @ Vector((1, 0, 0))
    for s in (-1, 1): f = Vector((a.x + d.x * s * .72, a.y + d.y * s * .72 - .12, .05)); asta(a, a.lerp(f, .58), .060, ne); asta(a.lerp(f, .50), f, .038, br); asta(a.lerp(f, .55), a.lerp(f, .62), .075, ne); goccia(f, .085, mat((.02, .02, .02), 0, .85), (1, 1, .7))
    b = e.matrix_world @ Vector((0, 0, 2.62)); area(b + Vector((.7, -1.6, .9)), b, (1, .72, .45), 60, .7); luce_punto(b + Vector((-.6, -.5, -.5)), 9, (1, .40, .14), .2)
    scena(ATT, (.02, 0, 1.12), (0, -7.6, 1.55), 72, 5.5, chiave=1.35, seme=52, fuoco=tuple(b))

def silenziatore():
    """Silenziatore: il cilindro nero avvitato sulla canna, un filo di fumo che esce piano, un bossolo per terra."""
    ne = nero(.38); op = nero(.62); ac = mat((.10, .105, .11), 1, .28, .8, .006, 60, bordo=(.6, .6, .6)); oro = mat((.80, .46, .10), 1, .28, .3, .004, 50); P = []
    P.append(tornio([(.17, 1.52), (.36, 1.52), (.41, 1.47), (.41, 1.10), (.385, 1.08), (.385, 1.03), (.41, 1.01), (.41, -.75), (.385, -.77), (.385, -.82), (.41, -.84), (.41, -1.25), (.37, -1.32), (.24, -1.34)], ne, n=128)); P.append(cil(.135, .02, buio(), (0, 0, 1.528))); P.append(vuoto(tornio([(.125, 1.44), (.17, 1.525), (.20, 1.53), (.215, 1.52)], ac)))
    for i in range(40): a = i * math.pi / 20; P.append(box((.030, .022, .34), op, (.410 * math.cos(a), .410 * math.sin(a), -1.045), (0, 0, math.degrees(a) + 90), .006))
    for i in range(6): a = i * math.pi / 3; P.append(cil(.028, .03, buio(), (.29 * math.cos(a), .29 * math.sin(a), 1.512)))
    for z in (-.55, .82): P.append(anello(.411, .012, oro, (0, 0, z), (0, 0, 0)))
    P += [cil(.145, 1.5, ac, (0, 0, -2.0)), tornio([(.20, -1.52), (.22, -1.50), (.22, -1.36), (.20, -1.34)], ac), box((.52, .56, 1.0), op, (0, -.02, -2.75), w=.08)]
    for i in range(4): P.append(box((.54, .10, .13), buio(), (0, .02, -2.45 - .22 * i), w=.03))
    e = lega(P, (-.22, .15, 1.26), (0, 0, 0), .92); e.rotation_euler = (math.radians(94), math.radians(0), math.radians(58)); bpy.context.view_layer.update(); b = e.matrix_world @ Vector((0, 0, 1.60))
    fu = bpy.data.materials.new("fumo"); fu.use_nodes = True; n = fu.node_tree; n.nodes.clear(); L = n.links.new; u = n.nodes.new("ShaderNodeOutputMaterial"); v = n.nodes.new("ShaderNodeVolumePrincipled"); v.inputs["Color"].default_value = (.80, .82, .86, 1); L(v.outputs[0], u.inputs["Volume"])
    tc = n.nodes.new("ShaderNodeTexCoord"); no = n.nodes.new("ShaderNodeTexNoise"); no.inputs["Scale"].default_value = 5; no.inputs["Detail"].default_value = 6; L(tc.outputs["Object"], no.inputs["Vector"]); mr = n.nodes.new("ShaderNodeMapRange"); mr.inputs[1].default_value = .40; mr.inputs[2].default_value = .66; mr.inputs[3].default_value = .6; mr.inputs[4].default_value = 13; L(no.outputs["Fac"], mr.inputs[0]); sx = n.nodes.new("ShaderNodeSeparateXYZ"); ge = n.nodes.new("ShaderNodeNewGeometry"); L(ge.outputs["Position"], sx.inputs[0]); sv = n.nodes.new("ShaderNodeMapRange"); sv.inputs[1].default_value = b.z + .25; sv.inputs[2].default_value = b.z + .95; sv.inputs[3].default_value = 1; sv.inputs[4].default_value = 0; L(sx.outputs["Z"], sv.inputs[0]); mo = n.nodes.new("ShaderNodeMath"); mo.operation = "MULTIPLY"; L(mr.outputs[0], mo.inputs[0]); L(sv.outputs[0], mo.inputs[1]); L(mo.outputs[0], v.inputs["Density"])
    for f, gr in ((0, 1.0), (1.9, .7), (3.6, .5)):   # tre fili che si intrecciano salendo e si allargano
        q = []
        for i in range(16): t = i / 15; q.append(tuple(b + Vector((.03 + .14 * t * math.sin(6.5 * t + f) - .30 * t, -.02 + .06 * t * math.cos(5 * t + f), .02 + 1.05 * t))))
        c = tubo(q, .055 * gr, fu)
        for i, x in enumerate(c.data.splines[0].points): x.radius = .35 + 1.5 * i / 15
    ot = ottone(); lega([tornio([(.0001, 0), (.17, .0), (.19, .02), (.19, .05), (.16, .07), (.16, .10), (.185, .13), (.18, .78), (.155, .78), (.155, .2), (.0001, .2)], ot)], (.62, -1.25, .115), (90, 0, 62), .62); lega([tornio([(.0001, 0), (.17, .0), (.19, .02), (.19, .05), (.16, .07), (.16, .10), (.185, .13), (.18, .78), (.155, .78), (.155, .2), (.0001, .2)], ot)], (-.55, -.95, .115), (90, 0, -35), .62)
    box((1.5, .62, .52), mat((.055, .062, .038), 0, .95, .15, .012, 90), (-.75, .75, .26), (0, 0, -32), .16); box((1.2, .56, .40), mat((.075, .080, .050), 0, .95, .15, .012, 90), (-.80, .72, .68), (0, 0, -28), .15)
    scena(TAT, (.02, 0, 1.12), (0, -7.4, 1.5), 76, 5.0, chiave=1.25, seme=61, fuoco=tuple(b))

def pastiglie():
    """Antidolorifici: flacone arancione mezzo vuoto, tappo tolto, pastiglie rovesciate, un blister."""
    ar = liscia(mat((1, .30, .02), 0, .05), Transmission_Weight=.85, IOR=1.2, Roughness=.06); bi = mat((.82, .81, .77), 0, .5, .15, .004, 60, bordo=(.6, .58, .5)); ca = mat((.80, .79, .73), 0, .75, .2, .003, 60, bordo=(.55, .5, .4)); ve = mat((.03, .55, .18), 0, .5, .1); ne = mat((.03, .03, .03), 0, .6); pa = [mat((.88, .87, .82), 0, .45, 0, .004, 70), mat((.55, .85, .62), 0, .45, 0, .004, 70)]
    P = [tornio([(.0001, .02), (.50, .02), (.54, .0), (.56, .03), (.56, 1.22), (.52, 1.34), (.42, 1.40), (.42, 1.62), (.38, 1.62), (.38, 1.38), (.49, 1.30), (.52, 1.20), (.52, .07), (.0001, .07)], ar, n=128)]
    for z in (1.46, 1.54): P.append(anello(.425, .018, ar, (0, 0, z), (0, 0, 0)))
    P.append(tornio([(.5645, .22), (.5645, 1.08)], ca, n=128, w=.001)); su = lambda x: -math.sqrt(max(.0001, .570 ** 2 - x * x))
    for d in ((.36, .12), (.12, .36)):
        k = 10; xs = np.linspace(-d[0] / 2, d[0] / 2, k); P.append(mesh([(x, su(x) - .003, .80 + h) for h in (-d[1] / 2, d[1] / 2) for x in xs], [(j, j + 1, k + j + 1, k + j) for j in range(k - 1)], ve, False))
    P += [testo_su("DOLORE", .175, ne, 0, .495, su, .002), testo_su("ZERO", .175, ne, 0, .330, su, .002)]
    rg = np.random.default_rng(4)
    def pasta(loc, rot, m): return lega([tornio([(.0001, -.035), (.085, -.035), (.105, -.018), (.105, .018), (.085, .035), (.0001, .035)], m, n=40), box((.17, .010, .008), mat((.45, .45, .42), 0, .8), (0, 0, .034), w=.002)], loc, rot, 1.0)
    for i in range(26): a, r = rg.uniform(0, 6.28), .40 * math.sqrt(rg.random()); P.append(pasta((r * math.cos(a), r * math.sin(a), .13 + .022 * i), (rg.uniform(-60, 60), rg.uniform(-60, 60), rg.uniform(0, 180)), pa[i % 5 == 0]))
    lega(P, (-.12, .10, 0), (0, 0, 10), 1.06)
    P = [tornio([(.0001, .30), (.44, .30), (.47, .27), (.47, .0), (.43, .0), (.43, .25), (.0001, .25)], bi)] + [box((.03, .025, .24), bi, (.473 * math.cos(a), .473 * math.sin(a), .14), (0, 0, math.degrees(a) + 90), .006) for a in np.linspace(0, 6.283, 45)[:-1]]
    lega(P, (.98, -.10, .44), (72, 0, 28), .92)
    for i, (x, y) in enumerate(((.42, -.92), (.66, -.72), (.80, -1.08), (.18, -1.10), (1.05, -.80), (-.95, -.82), (.52, -1.25), (.95, -1.32), (-.05, -.80))): pasta((x, y, .038 if i != 1 else .10), (0, 0, rg.uniform(0, 180)) if i != 1 else (58, 0, 20), pa[i % 4 == 0])
    al = mat((.62, .64, .66), 1, .28, .2, .010, 25); P = [box((1.0, .52, .02), al, (0, 0, 0), w=.03)]
    for i in range(4):
        for j in range(2): P.append(lega([tornio([(.105, 0), (.10, .045), (.08, .062), (.0001, .066)], vetro(), n=40), tornio([(.0001, .004), (.078, .004), (.078, .040), (.0001, .045)], pa[1], n=40)], (-.36 + .24 * i, -.12 + .24 * j, .01), (0, 0, 0)))
    lega(P, (-.98, -.95, .08), (7, 0, 24), .92); luce_punto((-.3, .9, .8), 30, (1, .45, .12), .3)
    scena(CUR, (.02, 0, .98), (0, -7.4, 1.85), 78, 5.0, chiave=1.05, seme=70, fuoco=(-.1, -.5, .9))

def chirurgico():
    """Kit chirurgico: valigetta aperta, ferri d'acciaio infilati nella spugna, croce sul coperchio, bisturi davanti."""
    ro = mat((.17, .004, .004), 0, .42, .5, .006, 60, bordo=(.42, .30, .26)); sp = mat((.012, .030, .022), 0, .95, 0, .012, 120); ac = acciaio(.20); ne = nero(.5); bi = mat((.82, .82, .78), 0, .6, .2, .004, 60); ve = mat((.03, .60, .20), 0, .4, .1); P = []
    W, D, H = 2.15, 1.20, .42
    P += [box((W, D, H), ro, (0, 0, H / 2), w=.09), box((W - .16, D - .16, .06), sp, (0, 0, H - .005), w=.02)]
    cop = [box((W, H * .62, D), ro, (0, H * .31, D / 2), w=.09), box((W - .16, .05, D - .16), sp, (0, .0, D / 2), w=.02), cil(.36, .03, bi, (0, -.035, D / 2 + .02), (90, 0, 0), w=.008), croce(.48, ve, (0, -.060, D / 2 + .02))]
    # sul coperchio: due elastici con le bende e le fiale
    for x in (-.74, .74): cop += [box((.36, .03, .05), ne, (x, -.075, .72), w=.01), box((.36, .03, .05), ne, (x, -.075, .42), w=.01)]
    for i in range(3): cop += [lega([tornio([(.0001, 0), (.045, 0), (.045, .44), (.028, .50), (.028, .56)], liscia(mat([(.25, .9, .5), (1, .45, .05), (.4, .65, 1)][i], 0, .05), Transmission_Weight=.6, Roughness=.05)), cil(.034, .06, ac, (0, 0, .59))], (.62 + .12 * i, -.06, .30), (0, 0, 0))]
    cop.append(tornio([(.05, -.17), (.15, -.17), (.15, .17), (.05, .17)], bi, (-.74, -.13, .57), (0, 90, 0)))
    P.append(lega(cop, (0, D / 2 - .03, H), (-14, 0, 0)))
    for x in (-.6, .6): P += [box((.20, .05, .16), ac, (x, -D / 2 - .01, .30), w=.012), cil(.05, .5, ac, (x, D / 2, H), (0, 90, 0))]
    z = H + .055
    def forbice(curva=0.0, lama=.40):
        q = []
        for s in (-1, 1): q += [anello(.105, .022, ac, (s * .115, -.50, 0), (0, 0, 0)), tubo([(s * .085, -.40, 0), (s * .055, -.22, 0), (s * .012, 0, 0), (-s * .012, .10, 0)], .026, ac), tubo([(-s * .010, .06, s * .006), (-s * .020, .06 + lama * .55, .0 + curva * .4), (-s * .006, .06 + lama, curva)], .021, ac)]
        return q + [cil(.034, .05, ac, (0, .03, 0))]
    P.append(lega(forbice(), (-.72, .06, z), (0, 0, 6), .92)); P.append(lega(forbice(.05, .34), (-.36, .05, z), (0, 0, -5), .90))
    def bisturi(): return [lastra([(-.034, -.50), (.034, -.50), (.030, .16), (-.030, .16)], .035, ac, (0, 0, -.0175), (-90, 0, 0), .010), lastra([(-.026, .12), (.024, .12), (.036, .24), (.030, .36), (-.020, .50)], .010, mat((.75, .77, .80), 1, .10), (0, 0, -.005), (-90, 0, 0), .002)] + [box((.050, .008, .010), ne, (0, y, .018), w=.002) for y in np.linspace(-.05, .09, 6)]
    P.append(lega(bisturi(), (-.04, .02, z), (0, 0, 0), 1.0)); P.append(lega(bisturi(), (.14, .02, z), (0, 0, 0), 1.0))
    P.append(lega([tubo([(s * .012, -.48, 0), (s * .075, -.10, 0), (s * .045, .26, 0), (s * .006, .46, 0)], .024, ac) for s in (-1, 1)], (.38, .02, z), (0, 0, 3), 1.0))
    P.append(lega([cil(.05, .52, mat((.10, .62, .30), 0, .35), (0, -.18, 0), (90, 0, 0)), tubo([(0, .06, 0), (0, .30, 0), (.10, .42, 0), (.06, .52, 0)], .016, ac)], (.68, .02, z), (0, 0, -4), 1.0))
    lega(P, (.0, .22, .0), (0, 0, 17), 1.10)
    lega(bisturi(), (.10, -1.15, .05), (0, 8, 68), 1.25)
    ga = mat((.80, .80, .76), 0, .95, 0, .012, 90); lega([box((.46, .46, .035), ga, (0, 0, .02 + .036 * i), (0, 0, rg), .012) for i, rg in enumerate((0, 6, -5))], (1.02, -.85, 0), (0, 0, 24), 1.0)
    scena(CUR, (0, 0, .90), (0, -7.0, 3.1), 78, 6.0, chiave=1.25, seme=77, fuoco=(-.1, -.5, .6))

def elmetto():
    """Casco balistico: guscio coi tagli sopra le orecchie, binari, attacco davanti, sottogola che pende, un colpo fermato."""
    te = mat((.085, .095, .055), 0, .80, .35, .010, 130, bordo=(.27, .27, .20)); sc = mat((.050, .056, .036), 0, .85, .2, .010, 130); ne = nero(.5); im = mat((.012, .013, .013), 0, .95, 0, .012, 90); ac = acciaio(.35); P = []
    N, K = 128, 44
    def orlo(a):   # a = 0 davanti; quanto scende il guscio
        c = math.cos(a); return -.30 + .20 * max(0, c) ** 2 - .26 * max(0, -c) ** 1.5 + .22 * math.exp(-((abs(math.sin(a)) - 1) / .10) ** 2) * (1 if c > -.55 else 0)
    def punto(a, t, g=0.0):
        z0 = orlo(a); f = t * math.pi / 2; z = z0 + (.92 - z0) * math.sin(f) ** .92; h = max(0, (z + .05) / .97); r = math.sqrt(max(0, 1 - h ** 2.35)) if z > -.05 else 1 + .06 * (-.05 - z)
        return ((.80 - g) * r * math.sin(a), -(.98 - g) * r * math.cos(a), z - (g if h > .5 else 0))
    vs = [punto(2 * math.pi * i / N, j / (K - 1)) for j in range(K) for i in range(N)]
    o = mesh(vs, [(j * N + i, j * N + (i + 1) % N, (j + 1) * N + (i + 1) % N, (j + 1) * N + i) for j in range(K - 1) for i in range(N)], te); q = o.modifiers.new("s", "SOLIDIFY"); q.thickness = .07; q.offset = -1; P.append(o)
    P.append(tubo([(x * 1.012, y * 1.012, z + .005) for x, y, z in (punto(2 * math.pi * i / 90, 0) for i in range(90))], .030, ne, True))
    d = mesh([punto(2 * math.pi * i / N, j / (K - 1), .075) for j in range(K) for i in range(N)], [(j * N + i, j * N + (i + 1) % N, (j + 1) * N + (i + 1) % N, (j + 1) * N + i) for j in range(K - 1) for i in range(N)], im); P.append(d)
    su = lambda a, t, k=1.0: Vector(punto(a, t)) * k
    # tela: cuciture dal davanti al dietro e una fascia di velcro
    for s in (-.42, .42):
        q = []
        for i in range(40): w = -1 + 2 * i / 39; y = w * .88; x = s * (1 - .25 * abs(w) ** 3); h2 = 1 - math.sqrt((x / .80) ** 2 + (y / .98) ** 2) ** 2; q.append((x, y, -.05 + .97 * max(.02, h2) ** (1 / 2.35) + .004))
        P.append(tubo(q, .011, sc))
    for s in (-1, 1):   # binari, con le tacche e le viti
        an = [s * x for x in np.linspace(1.02, 2.05, 14)]; q = [su(a, .13, 1.03) for a in an]; P.append(tubo([tuple(x) for x in q], .050, ne)); P += [box((.05, .05, .13), ne, tuple(x * 1.02), (0, 0, math.degrees(math.atan2(x.y, x.x))), .012) for x in q[1:-1:2]] + [goccia(tuple(x * 1.055), .024, ac) for x in (q[0], q[-1])]
    # attacco davanti
    f = su(0, .30, 1.0); P += [lastra([(-.20, -.18), (.20, -.18), (.24, .02), (.14, .20), (-.14, .20), (-.24, .02)], .07, ne, (f.x, f.y - .075, f.z + .02), (-17, 0, 0), .03), box((.20, .07, .19), sc, (0, f.y - .085, f.z), (-17, 0, 0), .02), box((.09, .05, .22), buio(), (0, f.y - .105, f.z + .01), (-17, 0, 0), .01)] + [cil(.022, .03, ac, (x, f.y - .080, f.z - .10), (73, 0, 0), n=6) for x in (-.15, .15)]
    # il colpo fermato: ammaccatura con la palla schiacciata
    a = .62; c = su(a, .42, 1.0); n0 = Vector((c.x / .64, c.y / .96, c.z / .85)).normalized(); e = lega([tornio([(.0001, .025), (.055, .022), (.085, .008), (.105, .015), (.135, .0), (.15, -.02)], ac, n=40), tornio([(.0001, .055), (.04, .045), (.058, .02), (.06, 0)], mat((.55, .22, .10), 1, .3, .2, .004, 50), n=24)], tuple(c + n0 * .004), (0, 0, 0)); e.rotation_euler = n0.to_track_quat("Z", "Y").to_euler()
    P.append(e)
    # sottogola: quattro fettucce, mentoniera
    for s in (-1, 1):
        for w, t in ((.95, .02), (2.15, .02)):
            u = su(s * w, 0, .96); P.append(tubo([tuple(u + Vector((0, 0, .08))), tuple(u), (s * .60, (u.y + .02) * .55, -.62), (s * .50, -.28, -.86)], .028, ne))
        P += [box((.05, .15, .13), ne, (s * .515, -.28, -.84), w=.02), tubo([(s * .50, -.28, -.88), (s * .40, -.42, -1.06), (s * .16, -.50, -1.13), (0, -.50, -1.14)], .034, ne)]
    P.append(tubo([(-.26, -.49, -1.12), (0, -.55, -1.15), (.26, -.49, -1.12)], .070, sc))
    lega(P, (.02, .10, 1.22), (4, 0, -30), 1.08); cil(.62, .10, nero(.6), (.02, .10, .05), w=.03); cil(.055, 1.35, acciaio(.3), (.02, .14, .72)); goccia((.02, .12, 1.62), .52, im, (1, 1.15, .75))
    scena(DIF, (.02, 0, 1.10), (0, -7.4, 1.40), 80, 5.0, chiave=1.15, seme=84, fuoco=(-.1, -.8, 1.4))

def scarponi():
    """Scarponi: un anfibio di profilo e il compagno dietro, polvere che si alza."""
    cu = mat((.150, .092, .045), 0, .62, .6, .012, 45, bordo=(.40, .30, .19)); te = mat((.115, .085, .052), 0, .92, .3, .010, 140, bordo=(.30, .24, .16)); go = mat((.020, .019, .018), 0, .80, .5, .010, 40, bordo=(.13, .12, .10)); la = mat((.20, .155, .095), 0, .85, 0, .006, 90); lg = mat((.075, .055, .034), 0, .9, 0, .008, 90); ac = mat((.42, .32, .17), 1, .32, .4, .004, 50)
    # sezioni lungo z: (z, x tallone, x punta, mezza larghezza)
    prof = [(.10, -.60, 1.08, .315), (.20, -.62, 1.12, .335), (.32, -.60, 1.09, .325), (.42, -.575, .98, .300), (.52, -.55, .80, .275), (.62, -.53, .58, .255), (.74, -.51, .38, .240), (.88, -.50, .27, .235), (1.05, -.51, .22, .245), (1.25, -.54, .20, .265), (1.45, -.565, .195, .285), (1.62, -.58, .20, .295)]
    def scarpone():
        P = []; N = 72
        def anel(z, x0, x1, w, g=0.0):
            c, l = (x0 + x1) / 2, (x1 - x0) / 2 + g; q = []
            for i in range(N): a = 2 * math.pi * i / N; ca, sa = math.cos(a), math.sin(a); al = 1.0 if z > .7 else 1.0 + .10 * (ca > 0) * ca; k = .86 if z < .7 else .95; q.append((c + l * math.copysign(abs(ca) ** k, ca), (w + g) * al * math.copysign(abs(sa) ** .86, sa) * (1 - (.16 * max(0, -ca) if z < .6 else 0)), z))
            return q
        zz = np.array([p[0] for p in prof]); it = lambda z: [float(np.interp(z, zz, [p[k] for p in prof])) for k in (1, 2, 3)]; Z = list(np.linspace(.10, 1.62, 46))
        lis = [np.convolve(np.pad([it(z)[k] for z in Z], 3, "edge"), np.ones(7) / 7, "valid") for k in range(3)]; B = [anel(z, lis[0][i], lis[1][i], lis[2][i]) for i, z in enumerate(Z)]
        inn = [anel(z, lis[0][-1], lis[1][-1], lis[2][-1], -.055) for z in (1.62, 1.2)]
        o = strati(B[:18], cu); P.append(o); P.append(strati(B[16:] + inn, te)); g = lambda z: min(range(len(Z)), key=lambda i: abs(Z[i] - z))
        def fascia(z0, z1, m, gr=.014, da=0, a_=N):
            q = [anel(Z[i], lis[0][i], lis[1][i], lis[2][i], gr) for i in range(g(z0), g(z1) + 1)]; c = list(range(da, a_ + 1)); v = [r[i % N] for r in q for i in c]; n = len(c); o = mesh(v, [(j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i) for j in range(len(q) - 1) for i in range(n - 1)], m); so = o.modifiers.new("s", "SOLIDIFY"); so.thickness = .022; so.offset = 1; return o
        P += [fascia(1.40, 1.62, cu), fascia(.10, .44, cu, .016, 57, 87), fascia(.10, .74, cu, .014, 26, 46), fascia(.62, 1.42, cu, .010, 31, 41)]
        P += [tubo([tuple(p) for p in anel(1.63, lis[0][-1], lis[1][-1], lis[2][-1], .012)], .034, cu, True)]
        # suola: intersuola, carro armato, tacco
        def pianta(z, g): return [(x, y, z) for x, y, _ in anel(.10, -.60, 1.08, .315, g)]
        P += [strati([pianta(.035, .035), pianta(.05, .05), pianta(.135, .05), pianta(.15, .035)], go)]
        bordo = sorted((x, abs(y)) for x, y, _ in pianta(0, .05)); lx = [q[0] for q in bordo]; ly = [q[1] for q in bordo]
        for i in range(13):
            x = -.55 + .132 * i; w = float(np.interp(x, lx, ly))
            if -.12 < x < .08: continue
            P += [box((.098, .15, .15), go, (x, s * (w - .072), .0), w=.014) for s in (-1, 1)] + [box((.080, max(.05, w * 1.1), .12), go, (x, 0, .015), w=.01)]
        # linguetta e lacci sul davanti
        pf = lambda z: float(np.interp(z, Z, lis[1])); P.append(tubo([(pf(z) + .012, 0, z) for z in np.linspace(.50, 1.60, 14)] + [(pf(1.6) + .03, 0, 1.70)], .060, lg)); P[-1].scale = (1, 1.9, 1)
        for i in range(8):
            z = .53 + .135 * i; x = pf(z); d = .115
            for s in (-1, 1): P += [goccia((x - .055 - .02 * (z < .7), s * (d + .035), z), .024, ac)]
            P.append(tubo([(x - .06, -d - .03, z), (x + .080, -.06, z + .02), (x + .090, .06, z + .06), (x - .02, d + .03, z + .125)], .016, la)); P.append(tubo([(x - .06, d + .03, z), (x + .080, .06, z + .02), (x + .090, -.06, z + .06), (x - .02, -d - .03, z + .125)], .016, la))
        x = pf(1.5); P += [tubo([(x + .05, 0, 1.52), (x + .16, s * .11, 1.60), (x + .20, s * .20, 1.48), (x + .10, s * .10, 1.45), (x + .06, 0, 1.51)], .015, la) for s in (-1, 1)] + [tubo([(x + .05, 0, 1.51), (x + .13, s * .08, 1.36), (x + .11, s * .13, 1.16)], .013, la) for s in (-1, 1)] + [goccia((x + .06, 0, 1.515), .034, la)]
        P += [tubo([(-.575, -.03, 1.50), (-.68, 0, 1.68), (-.575, .03, 1.66)], .020, te)]
        return P
    lega(scarpone(), (.10, .85, .10), (0, 0, -52), 1.02); lega(scarpone(), (-.24, -.15, .11), (0, 0, -26), 1.08)
    terra(.1, .1, 2.2, 1.6, .05, 9, 5, 110)
    for x, y, z, d in ((-1.05, .25, .22, .55), (1.25, .35, .18, .50), (-.55, .95, .28, .6)): nube((x, y, z), (d, d * .6, .30), (.62, .50, .36), 3.0, 2.0, x * 3, .50)
    scena(TAT, (.0, 0, 1.0), (0, -7.4, 1.55), 78, 5.0, chiave=1.3, seme=90, fuoco=(.1, -.7, .9))

def razione():
    """Razione: scatoletta aperta che fuma, coperchio arrotolato, busta militare e forchetta."""
    la = mat((.46, .46, .45), 1, .28, .5, .006, 40, bordo=(.8, .8, .78)); ol = mat((.085, .105, .050), .0, .55, .5, .008, 60, bordo=(.42, .42, .36)); bu = mat((.26, .19, .105), 0, .62, .25, .012, 12, bordo=(.42, .34, .22)); ne = mat((.025, .022, .018), 0, .7); bi = mat((.78, .75, .64), 0, .8, .2, .004, 60); P = []
    R = .72; H = .92; pr = [(.0001, .03), (R - .06, .03), (R - .02, 0), (R + .015, .02), (R + .015, .06), (R - .01, .08)] + [(R - .012 * (i % 2), .10 + .028 * i) for i in range(27)] + [(R - .01, H - .05), (R + .02, H - .03), (R + .02, H + .01), (R - .02, H + .015), (R - .03, H - .02), (R - .035, .3), (.0001, .3)]
    P.append(tornio(pr, la, n=128)); P.append(tornio([(R + .006, .14), (R + .006, .82)], ol, n=128, w=.001)); su = lambda x: -math.sqrt(max(.0001, (R + .011) ** 2 - x * x))
    P += [testo_su("RAZIONE", .225, bi, 0, .60, su, .003), testo_su("CARNE E FAGIOLI", .092, bi, 0, .41, su, .002), testo_su("24 ORE", .092, bi, 0, .27, su, .002)]
    # dentro: sugo, fagioli e pezzi di carne
    su_ = liscia(mat((.26, .040, .008), 0, .18), Roughness=.16); fa = [liscia(mat(c, 0, .25), Roughness=.22) for c in ((.38, .085, .022), (.50, .17, .05), (.30, .050, .014))]; ca = mat((.20, .075, .035), 0, .45, .3, .03, 14, bordo=(.36, .17, .09)); rg = np.random.default_rng(12); P.append(tornio([(.0001, .84), (R - .036, .835), (R - .036, .5)], su_, n=96))
    for i in range(70): a, r = rg.uniform(0, 6.283), (R - .13) * math.sqrt(rg.random()); o = goccia((r * math.cos(a), r * math.sin(a), .845 + .055 * rg.random()), .068, fa[i % 3], (1.35, .85, .75)); o.rotation_euler = tuple(rg.uniform(-.5, .5, 2)) + (rg.uniform(0, 3.1),); P.append(o)
    for i in range(8): a = i * .8; P.append(box((.21, .17, .13), ca, (.40 * math.cos(a), .38 * math.sin(a), .90), tuple(rg.uniform(-25, 25, 3)), .045))
    # coperchio alzato, con la linguetta
    N = 40; vs = []; 
    for j in range(16):
        t = j / 15; y = -R + 1.86 * R * t; w = math.sqrt(max(0, R * R - y * y)); an = 1.75 * (1 - t) ** 1.0; 
        for i in range(N): x = w * (-1 + 2 * i / (N - 1)) * .955; s_ = 1.86 * R * (1 - t); vs.append((x, .86 * R - (math.sin(an) / max(an, 1e-3)) * s_ * .45 + .0, H + .01 + (1 - math.cos(an)) / max(an, 1e-3) * s_ * .92 + .05 * s_))
    o = mesh(vs, [(j * N + i, j * N + i + 1, (j + 1) * N + i + 1, (j + 1) * N + i) for j in range(15) for i in range(N - 1)], la); o.modifiers.new("s", "SOLIDIFY").thickness = .014; P.append(o)
    lega(P, (-.28, .0, .02), (0, 0, 12), .92)
    # busta dietro, forchetta piantata, cracker
    N, K = 34, 40; vs = []
    for lato in (1, -1):
        for j in range(K):
            for i in range(N): u, v = -1 + 2 * i / (N - 1), -1 + 2 * j / (K - 1); g = max(0, 1 - abs(u) ** 5) * max(0, 1 - abs(v / .88) ** 6 if abs(v) < .88 else 0); vs.append((u * .56, -lato * (.004 + .14 * g ** .6) + .004 * math.sin(u * 9 + v * 5) * g, v * .80))
    f = [(l * N * K + j * N + i, l * N * K + j * N + i + 1, l * N * K + (j + 1) * N + i + 1, l * N * K + (j + 1) * N + i) for l in (0, 1) for j in range(K - 1) for i in range(N - 1)]
    B = [mesh(vs, f, bu), testo("PASTO", .24, ne, (0, -.159, .22), (90, 0, 0), .003), testo("COMPLETO", .135, ne, (0, -.159, .04), (90, 0, 0), .003), box((.62, .010, .016), ne, (0, -.159, -.09), w=.001), testo("1 PERSONA", .085, ne, (0, -.159, -.20), (90, 0, 0), .003)]
    lega(B, (.82, .62, .80), (-10, 5, -14), 1.0)
    fo = [lastra([(-.022, -.80), (.022, -.80), (.030, -.05), (.075, .10), (.075, .20), (-.075, .20), (-.075, .10), (-.030, -.05)], .022, la, w=.008)] + [lastra([(x - .012, .18), (x + .012, .18), (x + .006, .46), (x - .006, .46)], .020, la, w=.004) for x in (-.062, -.021, .021, .062)]
    lega(fo, (.10, -.10, 1.34), (-12, 206, -14), .92)
    cr = mat((.60, .40, .17), 0, .85, .4, .012, 40, bordo=(.75, .58, .33))
    for i, (x, y, r) in enumerate(((.98, -.42, 14), (1.02, -.45, -8))): lega([box((.46, .46, .055), cr, (0, 0, 0), w=.015)] + [cil(.012, .062, ne, (-.14 + .14 * a, -.14 + .14 * b, 0), n=8, w=.001) for a in range(3) for b in range(3)], (x, y, .035 + .062 * i), (0, 0, r))
    nube((-.30, .05, 1.62), (.42, .30, .62), (.80, .82, .84), 1.6, 2.4, 6, .50)
    scena(CUR, (.02, 0, .98), (0, -7.2, 2.25), 78, 6.0, chiave=1.25, seme=96, fuoco=(-.1, -.7, .8))

def bibita():
    """Bibita energetica: lattina appena aperta, gelata, con le goccioline, il fulmine e lo spruzzo."""
    bl = mat((.010, .045, .155), .75, .30, .3, .003, 60, bordo=(.5, .55, .6)); al = acciaio(.24); gi = mat((1, .50, .015), 0, .30, 0, .002, 60); ne = nero(.5); P = []; R = .50
    P.append(tornio([(.0001, .06), (.30, .05), (.37, .0), (.40, .015), (R - .03, .13), (R, .22), (R, 1.62), (R - .03, 1.72), (.405, 1.83), (.395, 1.85)], bl, n=128)); P.append(tornio([(.395, 1.845), (.425, 1.87), (.425, 1.90), (.405, 1.905), (.385, 1.86), (.375, 1.82), (.0001, 1.825)], al, n=128)); P.append(tornio([(.0001, .055), (.30, .045), (.37, -.004), (.405, .012), (.425, .045)], al, n=128))
    su = lambda x: -math.sqrt(max(.0001, (R + .004) ** 2 - x * x))
    def curva(cont, m, z, sp=.006, k=1.0):
        bm = bmesh.new(); bm.faces.new([bm.verts.new((x * k, 0, z + y * k)) for x, y in cont])
        for i in range(1, 30): bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(-.48 + i * .032, 0, 0), plane_no=(1, 0, 0))
        for v in bm.verts: v.co.y = su(v.co.x) - sp
        me = bpy.data.meshes.new("f"); bm.to_mesh(me); bm.free(); o = ogg("f", me, m); o.modifiers.new("s", "SOLIDIFY").thickness = .006; return o
    ful = [(.10, .62), (-.27, -.06), (-.05, -.06), (-.14, -.62), (.27, .13), (.04, .13), (.22, .62)]; P.append(curva(ful, ne, .94, .003, .90)); P.append(curva(ful, gi, .94, .010, .86))
    P += [tornio([(R + .004, .30), (R + .004, .36)], gi, n=128, w=.001), tornio([(R + .004, 1.52), (R + .004, 1.58)], gi, n=128, w=.001), testo_su("+2", .20, mat((.85, .85, .82), 0, .5), .30, .50, su, .003)]
    P += [lastra([(-.07, -.13), (.07, -.13), (.085, .05), (.04, .13), (-.04, .13), (-.085, .05)], .012, al, (0, -.02, 1.865), (-78, 0, 0), .01), cil(.03, .03, al, (0, .02, 1.85)), goccia((0, -.21, 1.832), .11, buio(), (.8, 1, .06))]
    rg = np.random.default_rng(7); ac = liscia(mat((.95, .98, 1), 0, .02), Transmission_Weight=1, IOR=1.33, Roughness=.02)   # gocce di condensa, piu fitte in basso
    for i in range(330): a = rg.uniform(-math.pi, 0); z = .20 + 1.45 * rg.random() ** 1.25; r = rg.uniform(.005, .017); P.append(goccia((R * math.cos(a) * 1.002, R * math.sin(a) * 1.002, z), r, ac, (1, 1, rg.uniform(1, 1.5))))
    for i in range(9): a = rg.uniform(-2.6, -.5); z = rg.uniform(.5, 1.4); l = rg.uniform(.10, .30); P += [tubo([(R * 1.002 * math.cos(a), R * 1.002 * math.sin(a), z), (R * 1.002 * math.cos(a + .01), R * 1.002 * math.sin(a + .01), z - l)], .006, ac), goccia((R * 1.004 * math.cos(a + .01), R * 1.004 * math.sin(a + .01), z - l), .019, ac, (1, 1, 1.4))]
    lega(P, (.02, .0, .0), (0, 0, 8), 1.0); liq = liscia(mat((1, .50, .03), 0, .04), Transmission_Weight=.92, IOR=1.3, Roughness=.03, Emission_Color=(1, .36, .01, 1), Emission_Strength=.22); b = Vector((-.02, -.20, 1.86))
    for q in range(9):   # spruzzo: cinque getti che si aprono e si rompono in gocce
        vx, vy, vz = rg.normal(0, .36), rg.normal(-.05, .20), rg.uniform(1.1, 1.6); g = lambda t: b + Vector((vx * t, vy * t, vz * t - 1.55 * t * t)); c = tubo([tuple(g(t)) for t in np.linspace(0, rg.uniform(.18, .40), 9)], .011, liq)
        for i, x in enumerate(c.data.splines[0].points): x.radius = 1.3 - .10 * i
        for t in np.linspace(.34, .95, 11): p = g(t) + Vector(rg.normal(0, .035, 3)); goccia(tuple(p), rg.uniform(.005, .018), liq, (1, 1, rg.uniform(1, 1.7)))
    gh = liscia(mat((.90, .96, 1), 0, .08), Transmission_Weight=1, IOR=1.31, Roughness=.10)
    for x, y, d, a in ((-.92, -.30, .34, 20), (-.70, -.66, .27, 48), (.80, -.48, .32, 12), (1.10, -.12, .30, 60), (.52, -.82, .20, 35), (-1.18, .05, .28, 70), (-.40, -.92, .15, 10)): box((d, d, d * .85), gh, (x, y, d * .42), (0, 0, a), .035)
    for i in range(40): goccia((rg.uniform(-1.3, 1.3), rg.uniform(-1.1, .3), .004), rg.uniform(.012, .045), ac, (1, 1, .30))
    luce_punto((.0, -1.0, 2.3), 10, (1, .75, .35), .3); luce_punto((-.7, .8, .5), 22, (.35, .65, 1), .3)
    scena(TAT, (.02, 0, 1.06), (0, -7.4, 1.95), 80, 5.0, chiave=1.05, seme=103, fuoco=(0, -.5, 1.1))

def nastro():
    """Nastro e attrezzi: rotolo di nastro grigio col capo strappato, chiave inglese, cacciavite, bulloni."""
    na = mat((.34, .36, .38), .55, .34, 0, .005, 90); la = mat((.20, .21, .22), .5, .5, 0, .004, 120); ct = mat((.34, .22, .11), 0, .9, .2, .008, 70); ac = acciaio(.24); ro = mat((.55, .045, .015), 0, .35, .4, .004, 50, bordo=(.7, .5, .35)); ne = nero(.6); ot = ottone(); P = []
    R, r, h = .80, .43, .27; P.append(vuoto(tornio([(r + .045, -h), (R - .02, -h), (R, -h + .015), (R, h - .015), (R - .02, h), (r + .045, h), (r + .045, -h)], na, n=160))); P.append(vuoto(tornio([(r, -h - .008), (r + .045, -h - .008), (r + .045, h + .008), (r, h + .008), (r, -h - .008)], ct, n=128)))
    for i in range(13): q = r + .07 + .026 * i; P += [anello(q, .0035, la, (0, 0, s * (h + .001)), (0, 0, 0)) for s in (1,)]
    # il capo staccato: gira ancora un po', poi si stacca e finisce strappato
    M = 60; rg = np.random.default_rng(3); vs = []; Q = []
    for i in range(M):
        t = i / (M - 1)
        if t < .5: a = math.radians(30 + 62 * t * 2); Q.append(((R + .012) * math.cos(a), (R + .012) * math.sin(a), 0))
        else: u = (t - .5) * 2; a = math.radians(92); p0 = ((R + .012) * math.cos(a), (R + .012) * math.sin(a)); Q.append((p0[0] - .72 * u, p0[1] + .02 * u + .20 * u * u - .10 * math.sin(u * 5) * u, 0))
    ult = [(j, (.05 if j % 2 else 0) + .05 * rg.random()) for j in range(15)]
    for i, (x, y, _) in enumerate(Q): vs += [(x - (ult[j][1] if i == M - 1 else 0), y, -h + .01 + (2 * h - .02) * j / 14) for j in range(15)]
    o = mesh(vs, [(i * 15 + j, i * 15 + j + 1, (i + 1) * 15 + j + 1, (i + 1) * 15 + j) for i in range(M - 1) for j in range(14)], na); o.modifiers.new("s", "SOLIDIFY").thickness = .012; P.append(o)
    lega(P, (-.16, .42, .815), (90, 0, 24), 1.0)
    # chiave inglese a forchetta e ad anello
    lu = liscia(mat((.50, .51, .53), 1, .22), Roughness=.24)
    def chiave():
        c = [(-.055, -.62), (.055, -.62), (.045, .55), (.10, .64), (.20, .74), (.205, .90), (.14, 1.03), (.085, .98), (.085, .80), (-.085, .80), (-.085, .98), (-.14, 1.03), (-.205, .90), (-.20, .74), (-.10, .64), (-.045, .55)]
        q = [lastra(c, .085, lu, w=.018), vuoto(tornio([(.095, -.05), (.175, -.05), (.19, -.03), (.19, .03), (.175, .05), (.095, .05), (.095, -.05)], lu, (0, .042, -.76), (90, 0, 0))), box((.055, .012, .72), mat((.10, .10, .105), 1, .5), (0, -.002, -.04), w=.004)]; q.append(testo("WOD 13", .085, lu, (0, -.010, -.04), (90, -90, 0), .003)); return q
    lega(chiave(), (.86, -.22, .86), (-14, 13, -14), .90)
    # cacciavite appoggiato
    q = [tornio([(.0001, -.42), (.06, -.42), (.085, -.38), (.09, -.20), (.082, .0), (.095, .06), (.075, .12), (.04, .14)], ro, n=48), cil(.028, .78, ac, (0, 0, .50)), lastra([(-.028, 0), (.028, 0), (.040, .10), (.034, .16), (-.034, .16), (-.040, .10)], .016, ac, (0, -.008, .86), w=.003)] + [box((.030, .014, .36), ne, (.088 * math.cos(a), .088 * math.sin(a), -.20), (0, 0, math.degrees(a) + 90), .005) for a in np.linspace(0, 6.283, 7)[:-1]]
    lega(q, (-.62, -.86, .10), (90, 0, 66), 1.05)
    def dado(loc, rot, s): d = [strati([[(k * .10 * math.cos(math.pi / 3 * i), k * .10 * math.sin(math.pi / 3 * i), z) for i in range(6)] for k, z in ((.92, -.04), (1, -.03), (1, .03), (.92, .04))], ot, liscio=False), cil(.055, .083, buio(), (0, 0, 0), n=32, w=.001)]; return lega(d, loc, rot, s)
    dado((-1.12, -.52, .045), (0, 0, 10), 1.1); dado((.18, -1.18, .045), (0, 0, 40), 1.0); dado((.62, -.92, .10), (78, 0, 30), 1.1)
    lega([cil(.10, .07, ac, (0, 0, 0), n=6, w=.008), cil(.05, .34, ac, (0, 0, .20))] + [anello(.050, .008, ac, (0, 0, .10 + .024 * i), (0, 0, 0)) for i in range(11)], (.42, -1.22, .09), (90, 0, 110), 1.0)
    scena(DIF, (.02, 0, .98), (0, -7.4, 1.85), 78, 5.0, chiave=1.35, seme=111, fuoco=(.0, -.2, .9))

def colpo():
    """Colpo speciale: i tre colpi del lanciagranate, esplosivo, incendiario e stordente, ognuno col suo colore."""
    al = mat((.50, .50, .49), 1, .30, .5, .006, 50, bordo=(.85, .85, .83)); ot = ottone(); ne = nero(.45); bi = mat((.85, .82, .72), 0, .6)
    TIPI = {"ESPLOSIVO": (1, .42, .04), "INCENDIARIO": (.80, .045, .012), "STORDENTE": (.30, .62, .95)}
    def uno(tipo, loc, rot, k):
        c = TIPI[tipo]; m = mat(c, .1, .34, .55, .004, 45, bordo=(.62, .60, .56)); g = mat(c, 0, .5, luce=1.6); R = .40; P = []
        P.append(tornio([(.0001, .03), (.12, .03), (.13, .05), (.36, .05), (.44, .0), (.455, .02), (.455, .07), (.44, .10), (.395, .12), (.395, .17), (R, .19), (R, .98), (R - .015, 1.0)], ot, n=128))
        P += [tornio([(R - .03, .99), (R - .005, 1.0), (R - .005, 1.10), (R - .03, 1.11)], al, n=128), tornio([(R - .02, 1.10)] + [((R - .02) * math.cos(t) ** .75, 1.16 + .62 * math.sin(t)) for t in np.linspace(0, 1.30, 26)], m, n=128), tornio([(.17, 1.745), (.17, 1.80), (.12, 1.835), (.0001, 1.84)], al, n=64)]
        P += [tornio([(R + .003, .74), (R + .003, .84)], m, n=128, w=.001), anello(R - .006, .012, ne, (0, 0, 1.055), (0, 0, 0))]
        su = lambda x: -math.sqrt(max(.0001, (R + .003) ** 2 - x * x)); P += [testo_su(tipo, {"INCENDIARIO": .078, "ESPLOSIVO": .092, "STORDENTE": .092}[tipo], bi, 0, .55, su, .002), testo_su("40", .20, bi, 0, .36, su, .002)]
        for i in range(24): a = i * math.pi / 12; P.append(box((.018, .014, .09), al, ((R - .004) * math.cos(a), (R - .004) * math.sin(a), 1.055), (0, 0, math.degrees(a) + 90), .003))
        return lega(P, loc, rot, k)
    uno("INCENDIARIO", (-.92, .35, 0), (0, 0, 10), .86); uno("ESPLOSIVO", (-.02, -.28, 0), (0, 0, 0), 1.06); uno("STORDENTE", (.90, .35, 0), (0, 0, -10), .86)
    # due bossoli gia sparati
    for x, y, r in ((-1.0, -.80, 62), (1.02, -.86, -48)): lega([vuoto(tornio([(.36, .05), (.44, .0), (.455, .02), (.455, .07), (.44, .10), (.395, .12), (.395, .17), (.40, .19), (.40, .98), (.37, .98), (.37, .06), (.36, .05)], ot, n=96)), cil(.37, .02, ot, (0, 0, .10))], (x, y, .20), (90, 0, r), .44)
    luce_punto((-1.35, -.2, .9), 12, (1, .20, .04), .3); luce_punto((1.45, -.2, .9), 10, (.35, .65, 1), .3)
    scena(ATT, (0, 0, 1.0), (0, -7.4, 1.45), 76, 4.5, chiave=1.2, seme=121, fuoco=(0, -.65, 1.1))

if __name__ == "__main__":
    for nome in NOMI or TUTTE:
        pulisci(); globals()[nome](); bpy.context.scene.render.filepath = os.path.join(OUT, nome + ".png"); bpy.ops.render.render(write_still=True); print("FATTO", nome, flush=True)
