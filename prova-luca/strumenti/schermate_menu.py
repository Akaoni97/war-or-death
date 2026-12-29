"""Le schermate delle modalita del menu (GIOCA, DeathMatch, Zombie, Cooperativa, Incursione, Estrazione, Come si gioca, Opzioni, Crediti): pannelli di metallo modellati e resi in Blender.
schermate_menu.py CARTELLA nome [campioni=96] [fili=4] [solo: base,rilievo,t0...]     poi: schermate_menu.py CARTELLA nome monta      ("pezzi": cursore e levette delle Opzioni)
Il gioco non riceve una foto, ma i pezzi per rifare la luce da solo (interfaccia/schermate/schermata.gdshader):
  NOME_base      il pannello coi tasti spenti; dove c'e la finestra e bucato
  NOME_rilievo   direzione (R, G) e altezza (B) di ogni punto: servono a inclinarlo e a farci scorrere la luce
  NOME_luci1/2   una lampada per canale, da accendere e sommare: tasto 1, 2, 3 / INDIETRO e due luci della scena
Misure in pixel di uno schermo 1920x1080. Le scritte dei tasti NON sono qui: le mette il gioco (interfaccia/schermate/schermata.gd). Serve bpy (pip install bpy)."""
import sys, os, math, json, numpy as np
ARG = sys.argv[1:]; sys.argv = ["x", ARG[0]]; QUI = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, QUI)
from carte_arte import *
import carte_arte as CA
from PIL import Image, ImageFilter
D = ARG[0]; NOME = ARG[1]; CAMPIONI = int(ARG[2]) if len(ARG) > 2 and ARG[2].isdigit() else 96; FILI = int(ARG[3]) if len(ARG) > 3 else 4; SOLO = ARG[4].split(",") if len(ARG) > 4 else []
TIT = os.path.join(QUI, "../interfaccia/font/BlackOpsOne-Regular.ttf")
QUADRO = (675, 30, 1215, 1000) if NOME != "albero" else (0, 0, 1920, 1080); SCALA = int(os.environ.get("SCALA", 125))          # che pezzo di schermo, e quanto piu fitto di 1920x1080
rg = np.random.default_rng(5)
X = lambda x: (x - 960) / 100
Z = lambda y: (540 - y) / 100
# --- lampade: ogni luce e ogni materiale acceso ricorda a quale strato appartiene
STRATO = "base"; ACCESI = []; LAMPADE = []; ZONE = {}
def strato(k, zona=None):
    global STRATO; STRATO = k
    if zona: ZONE[k] = zona
def mat(*a, **k):
    m = CA.mat(*a, **k)
    if k.get("luce"): ACCESI.append((STRATO, m, k["luce"], a[0]))
    return m
def _nuova(o): LAMPADE.append((STRATO, o)); return o
def area(*a): prima = set(bpy.data.objects); CA.area(*a); [_nuova(o) for o in set(bpy.data.objects) - prima]

def lin(*c): return tuple((v / 255) ** 2.2 for v in c)
def R(x, y, w, h, sp, m, fronte, sm=.03, rot=0): return box((w / 100, sp, h / 100), m, (X(x + w / 2), -fronte + sp / 2, Z(y + h / 2)), (0, rot, 0), sm)
def smusso(x, y, w, h, c, sp, m, fronte, sm=.04):
    """piastra con gli angoli tagliati"""
    q = [(x + c, y), (x + w - c, y), (x + w, y + c), (x + w, y + h - c), (x + w - c, y + h), (x + c, y + h), (x, y + h - c), (x, y + c)]
    return lastra([(X(a), Z(b)) for a, b in q][::-1], sp, m, (0, -fronte, 0), w=sm)
def cornice(x, y, w, h, b, sp, m, fronte): return [R(x - b, y - b, w + 2 * b, b, sp, m, fronte), R(x - b, y + h, w + 2 * b, b, sp, m, fronte), R(x - b, y, b, h, sp, m, fronte), R(x + w, y, b, h, sp, m, fronte)]
def bullone(x, y, r, m, fronte):
    a = rg.uniform(0, 60); cil(r / 100 * 1.35, .03, m, (X(x), -fronte - .012, Z(y)), (90, 0, 0), w=.006); cil(r / 100, .10, m, (X(x), -fronte - .05, Z(y)), (90, a, 0), n=6, w=.012); cil(r / 260, .02, mat((.01, .01, .01), 0, .9), (X(x), -fronte - .098, Z(y)), (90, 0, 0), n=6, w=.002)
_f = {}
def scritta(t, x, y, alto, m, fronte, sp=.012, font=None, a="CENTER", largo=0, bordo=0.0, spazio=1.0):
    """alto: altezza delle maiuscole in pixel; y: centro."""
    font = font or TIT; c = bpy.data.curves.new("x", "FONT"); c.body = t; c.font = _f.setdefault(font, bpy.data.fonts.load(font)); c.size = 1; c.align_x = a; c.align_y = "BOTTOM_BASELINE"; c.space_character = spazio
    o = bpy.data.objects.new("x", c); bpy.context.collection.objects.link(o); q = c.body; c.body = "H"; bpy.context.view_layer.update(); k = alto / 100 / o.dimensions.y; c.body = q; bpy.context.view_layer.update()
    if largo and o.dimensions.x * k * 100 > largo: k = largo / 100 / o.dimensions.x
    c.size = k; c.extrude = sp; c.bevel_depth = bordo; c.bevel_resolution = 2; c.materials.append(m); bpy.context.view_layer.update(); o.location = (X(x), -fronte, Z(y) - alto / 200); o.rotation_euler = (math.pi / 2, 0, 0); return o
def neon(t, x, y, alto, col, forza, fronte, largo=0, r=.018):
    m = mat(col, luce=forza); o = scritta(t, x, y, alto, m, fronte, 0, largo=largo); o.data.fill_mode = "NONE"; o.data.bevel_depth = r; o.data.bevel_resolution = 3; return o
def foro(x, y, w, h, fronte):
    """La finestra: qui il pannello e bucato e il gioco ci mette la scena viva."""
    fronte = max(fronte, .185); m = bpy.data.materials.new("foro"); m.use_nodes = True; n = m.node_tree; n.nodes.clear(); h_ = n.nodes.new("ShaderNodeHoldout"); u = n.nodes.new("ShaderNodeOutputMaterial"); n.links.new(h_.outputs[0], u.inputs[0])
    me = bpy.data.meshes.new("v"); me.from_pydata([(X(x), -fronte, Z(y + h)), (X(x + w), -fronte, Z(y + h)), (X(x + w), -fronte, Z(y)), (X(x), -fronte, Z(y))], [], [(0, 1, 2, 3)]); me.materials.append(m); o = bpy.data.objects.new("foro", me); bpy.context.collection.objects.link(o)
def luce(x, y, davanti, col, en, dim, verso=None): area((X(x), -davanti, Z(y)), (X(verso[0]), 0, Z(verso[1])) if verso else (X(x), 0, Z(y)), col, en, dim)
def punto(x, y, davanti, col, en, r=.1): l = bpy.data.lights.new("p", "POINT"); l.energy = en; l.color = col; l.shadow_soft_size = r; o = bpy.data.objects.new("p", l); bpy.context.collection.objects.link(o); o.location = (X(x), -davanti, Z(y)); _nuova(o)
def liscia(m, scala, scuro, chiaro):
    n = m.node_tree
    for q in n.nodes:
        if q.type == "TEX_NOISE" and abs(q.inputs["Scale"].default_value - 5) < .01: q.inputs["Scale"].default_value = scala
        if q.type == "VALTORGB" and abs(q.color_ramp.elements[0].position - .35) < .01:
            b = [v / 1.15 for v in q.color_ramp.elements[1].color[:3]]; q.color_ramp.elements[0].color = (*[v * scuro for v in b], 1); q.color_ramp.elements[1].color = (*[v * chiaro for v in b], 1); q.color_ramp.elements[0].position = .30; q.color_ramp.elements[1].position = .72
    return m
def tavolozza(corpo=(.050, .054, .036), bordo=(.30, .29, .24)):
    M.update(corpo=mat(corpo, .35, .52, 1.0, .010, 22, bordo=bordo), telaio=mat(tuple(c * .55 for c in corpo), .5, .48, 1.0, .008, 26, bordo=(.34, .33, .29)), buio=mat((.012, .012, .012), .3, .6, .6, .008, 30, bordo=(.12, .12, .11)), ferro=acciaio(.34), acc=mat((.66, .65, .62), .75, .36, .8, .006, 40, bordo=(.9, .9, .88)), crema=mat(lin(245, 228, 190), 0, .55, .25, .002, 60, bordo=lin(160, 148, 120)), grigia=mat(lin(188, 180, 158), 0, .6), ottone=mat((.55, .33, .10), 1, .28, .7, .005, 50, bordo=(.95, .75, .42)))
    for k in ("corpo", "telaio"): liscia(M[k], .8, .62, 1.12)
    liscia(M["acc"], 1.5, .72, 1.1); liscia(M["ferro"], 2, .7, 1.1)
    ACCESI.append(("base", M["crema"], .22, None)); b = M["crema"].node_tree.nodes["Principled BSDF"]; b.inputs["Emission Color"].default_value = (*lin(245, 226, 185), 1); b.inputs["Emission Strength"].default_value = .22
    ACCESI.append(("base", M["grigia"], .30, None)); b = M["grigia"].node_tree.nodes["Principled BSDF"]; b.inputs["Emission Color"].default_value = (*lin(200, 190, 165), 1); b.inputs["Emission Strength"].default_value = .30
M = {}
def icona(q, x, y, r, m, fr):
    if q in ("schermo", "voce"): return _icone(q, x, y, r, m, fr)
    s = lambda pts, sp=.03: lastra([(X(x + a * r), Z(y + b * r)) for a, b in pts][::-1], sp, m, (0, -fr - .03, 0), w=.004); c = lambda a, b, d: cil(d * r / 100, .035, m, (X(x + a * r), -fr - .015, Z(y + b * r)), (90, 0, 0), w=.004)
    if q == "pc": s([(-1, -.75), (1, -.75), (1, .4), (-1, .4)]); s([(-.25, .4), (.25, .4), (.35, .78), (-.35, .78)]); R(x - .82 * r, y - .58 * r, 1.64 * r, .80 * r, .02, M["buio"], fr + .045, .003); anello(.24 * r / 100, .016, m, (X(x), -fr - .05, Z(y - .18 * r)), (90, 0, 0)); cil(.07 * r / 100, .02, m, (X(x), -fr - .05, Z(y - .18 * r)), (90, 0, 0), w=.002)
    if q == "crea": anello(.16 * r / 100, .02, m, (X(x), -fr - .02, Z(y - .15 * r)), (90, 0, 0)); c(0, -.15, .15); s([(-.07, 0), (.07, 0), (.24, .95), (-.24, .95)])
    if q == "crea":
        for k in (.5, .85):
            for lato in (0, math.pi): tubo([(X(x + k * r * math.cos(a + lato)), -fr - .02, Z(y - .15 * r + k * r * math.sin(a + lato))) for a in np.linspace(-.85, .85, 12)], .028, m)
    if q == "entra": s([(.05, -.95), (.95, -.95), (.95, .95), (.05, .95), (.05, .65), (.62, .65), (.62, -.65), (.05, -.65)]); s([(-.95, -.18), (-.25, -.18), (-.25, -.52), (.38, 0), (-.25, .52), (-.25, .18), (-.95, .18)])
    if q == "due":
        for a, k in ((-.45, .9), (.45, .9)): c(a, -.45, .30 * k); s([(a - .42, .78), (a - .42, .25), (a - .25, .0), (a + .25, .0), (a + .42, .25), (a + .42, .78)])
    if q == "squadra":
        for a, b, k in ((-.62, .05, .75), (.62, .05, .75), (0, -.1, 1.0)): c(a, b - .42 * k, .27 * k); s([(a - .36 * k, b + .85 * k), (a - .36 * k, b + .22 * k), (a - .2 * k, b), (a + .2 * k, b), (a + .36 * k, b + .22 * k), (a + .36 * k, b + .85 * k)])
    if q == "indietro": s([(-.95, 0), (-.1, -.72), (-.1, -.24), (.95, -.24), (.95, .24), (-.1, .24), (-.1, .72)])
    if q == "lucchetto": s([(-.7, -.05), (.7, -.05), (.7, .9), (-.7, .9)]); tubo([(X(x + a * r), -fr - .02, Z(y + b * r)) for a, b in ((-.42, 0), (-.42, -.55), (0, -.98), (.42, -.55), (.42, 0))], .035, m)
def vetro_acceso(k, col, luce): strato(k); m = mat(col, luce=luce); strato("base"); return m
def tasto(k, x, y, w, h, ic, col, fr=.30):
    """Tasto vero: vano, piastra, viti, icona e spia. Il bordo di luce e i due faretti sono lo strato k."""
    R(x - 7, y - 7, w + 14, h + 14, .12, M["buio"], fr - .06, .02); strato(k, (x - 70, y - 90, w + 140, h + 180)); lu = mat(col, luce=.92)
    for q in ((x - 5, y - 5, w + 10, 5), (x - 5, y + h, w + 10, 5), (x - 5, y, 5, h), (x + w, y, 5, h)): R(*q, .05, lu, fr + .03, .008)
    luce(x + w * .30, y - 6, .75, col, 11, .5, (x + w * .3, y + h)); luce(x + w * .75, y + h + 4, .7, col, 6, .5, (x + w * .7, y)); sx = x + w - h * .5; f = fr + .08; punto(sx, y + h / 2, f + .28, col, 1.6)
    spia = mat(col, luce=1.0); strato("base"); smusso(x, y, w, h, 12, .16, M["tasto"], f); R(x + h * .98, y + 9, w - h * 1.98, h - 18, .03, M["buio"], f + .008, .01)
    for a in (x + 13, x + w - 13):
        for b in (y + 13, y + h - 13): bullone(a, b, 4.2, M["ferro"], f)
    icona(ic, x + h * .5, y + h * .5, h * .27, M["crema"], f)
    anello(h * .19 / 100, .035, M["ferro"], (X(sx), -f - .02, Z(y + h / 2)), (90, 0, 0)); tornio([(h * .165 / 100, 0), (h * .13 / 100, .05), (.0001, .075)], spia, (X(sx), -f, Z(y + h / 2)), (90, 0, 0), 32)
def graffi(x=705, y=52, w=1150, h=960, fr=.161, n=110):
    r = np.random.default_rng(31); g = mat((.30, .30, .27), .7, .5); s = mat((.020, .021, .016), .2, .7)
    for i in range(n): l = r.uniform(12, 110) * r.random() ** .5; R(x + r.uniform(30, w - 130), y + r.uniform(20, h - 30), l, r.uniform(.8, 2.0), .004, g if i % 3 else s, fr, .0004, r.normal(-24, 26))
    for i in range(110):   # vernice saltata lungo gli spigoli
        k = i % 4; u = r.uniform(.05, .95); d = 21 + abs(r.normal(0, 7)); a, b = ((x + u * w, y + d), (x + u * w, y + h - d), (x + d, y + u * h), (x + w - d, y + u * h))[k]; q = r.uniform(1.5, 6.5); al = (2.2, 1) if k < 2 else (1, 2.2); p = [(X(a + q * al[0] * r.uniform(.82, 1) * math.cos(t)), Z(b + q * al[1] * r.uniform(.82, 1) * math.sin(t))) for t in -np.linspace(0, 2 * math.pi, 9, endpoint=False)]; lastra(p, .004, g, (0, -fr, 0), w=.0004)
def sangue(x, y, r_, fr, n=16, seme=1, cola=3):
    r = np.random.default_rng(seme); m = mat((.16, .004, .003), 0, .12); b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Coat Weight"].default_value = .8
    def go(a, b_, q, st=1.0): bpy.ops.mesh.primitive_uv_sphere_add(radius=1, segments=24, ring_count=12, location=(X(a), -fr, Z(b_))); o = bpy.context.object; o.scale = (q / 100 * st, .022, q / 100); o.data.materials.append(m); o.data.shade_smooth()
    for i in range(n): d = r_ * r.random() ** .8 * (2.2 if i % 4 == 0 else 1); t = r.uniform(0, 6.28); go(x + d * math.cos(t), y + d * math.sin(t) * .7, r_ * (.45 if d < r_ * .6 else .10) * r.uniform(.5, 1.2), r.uniform(.8, 1.4))
    for i in range(cola): a = x + r.uniform(-.7, .7) * r_; l = r_ * r.uniform(1.0, 3.6); q = r_ * r.uniform(.05, .10); tubo([(X(a), -fr, Z(y)), (X(a + 1), -fr, Z(y + l * .5)), (X(a), -fr, Z(y + l))], q / 100, m); go(a, y + l, q * 1.5)
def indietro(x, y, w, h, col):
    R(x - 6, y - 6, w + 12, h + 12, .10, M["buio"], .26, .02); strato("indietro", (x - 60, y - 70, w + 120, h + 140)); lu = mat(col, luce=.92)
    for q in ((x - 4, y - 4, w + 8, 4), (x - 4, y + h, w + 8, 4), (x - 4, y, 4, h), (x + w, y, 4, h)): R(*q, .05, lu, .30, .008)
    luce(x + w * .4, y - 5, .75, col, 5, .4, (x + w * .4, y + h)); luce(x + w * .7, y + h + 4, .7, col, 3, .4, (x + w * .6, y)); strato("base")
    smusso(x, y, w, h, 12, .16, M["tasto"], .36); icona("indietro", x + h * .55, y + h * .5, h * .26, M["crema"], .36)
    for a in (x + 11, x + w - 11): bullone(a, y + 12, 3.6, M["ferro"], .36); bullone(a, y + h - 12, 3.6, M["ferro"], .36)
def strisce(x, y, w, h, fr, col=(.62, .36, .02)):
    g = mat(col, .1, .6, 1.0, .006, 30, bordo=(.20, .19, .17)); R(x, y, w, h, .03, M["buio"], fr, .006); p = h * .9; k = 0
    while k * p * 2 < w + h:
        a = x + k * p * 2; q = [(a, y + h), (a + p, y + h), (a + p + h, y), (a + h, y)]; q = [(min(max(b, x), x + w), c) for b, c in q]; k += 1
        if max(b for b, _ in q) - min(b for b, _ in q) > 4: lastra([(X(b), Z(c)) for b, c in q][::-1], .01, g, (0, -fr - .008, 0), w=.001)
def telaio(x=705, y=52, w=1150, h=960, c=46):
    smusso(x, y, w, h, c, .5, M["telaio"], .0, .06); smusso(x + 12, y + 12, w - 24, h - 24, c - 6, .3, M["corpo"], .16, .05)
    for a, b in ((x + 40, y + 40), (x + w - 40, y + 40), (x + 40, y + h - 40), (x + w - 40, y + h - 40)): cil(.27, .05, M["buio"], (X(a), -.17, Z(b)), (90, 0, 0)); bullone(a, b, 15, M["ferro"], .19)
    graffi()
def luci(col1, col2, chiave=1.0, lati=230):
    luce(900, -250, 6, (1, .90, .76), 820 * chiave, 3, (1200, 420)); luce(1280, 60, 5, (1, .93, .84), 120, 2.2, (1280, 130)); luce(1900, 1250, 5, (.55, .68, 1), 160 * chiave, 4, (1300, 700)); luce(1150, 1150, 7, (1, .90, .78), 330 * chiave, 4, (1280, 820)); strato("latoA"); luce(560, 400, 2.2, col1, lati, 3, (900, 430)); strato("latoB"); luce(2000, 400, 2.2, col2, lati, 3, (1650, 430)); strato("base")
AMB, BLU, ROS, VER = (1, .27, .008), (.06, .28, 1), (1, .05, .03), (.35, 1, .10)

# --- pezzi delle scene
def proiettile(x, y, ang, l, fr):
    k = l / 270; P = [tornio([(.27, 0), (.30, .02), (.30, .07), (.255, .09), (.255, .13), (.30, .17), (.29, 1.35), (.20, 1.58), (.20, 1.8)], M["ottone"]), tornio([(.19, 1.78), (.192, 1.95), (.165, 2.2), (.09, 2.52), (.012, 2.73), (.0001, 2.735)], mat((.45, .16, .06), 1, .25, .3, .004, 50))]
    return lega(P, (X(x) - math.sin(math.radians(ang)) * 1.36 * k, -fr, Z(y) - math.cos(math.radians(ang)) * 1.36 * k), (0, ang, 0), k)
def titolo(t, y, alto): scritta(t, 1280, y, alto, M["acc"], .24, .07, bordo=.014, largo=930, spazio=1.03)
def targhe(y, h=72): [smusso(742 + q * 364, y, 348, h, 10, .08, M["buio"], .24, .015) for q in range(3)]
def olio(): tavolozza(); M["tasto"] = mat((.062, .066, .046), .35, .5, 1.0, .008, 26, bordo=(.34, .33, .28))

# --- le schermate
def deathmatch():
    olio(); telaio(); luci(BLU, ROS); x, y, w, h = 742, 212, 1076, 330; foro(x, y, w, h, .10); cornice(x, y, w, h, 13, .36, M["telaio"], .40)
    for q in range(5): bullone(x + 20 + q * (w - 40) / 4, y - 7, 4.5, M["ferro"], .40); bullone(x + 20 + q * (w - 40) / 4, y + h + 7, 4.5, M["ferro"], .40)
    # medaglione VS sopra due colpi incrociati
    cx, cy = x + w / 2, y + h / 2; proiettile(cx, cy, 52, 340, .34); proiettile(cx, cy, -52, 340, .40)
    cil(1.02, .22, M["telaio"], (X(cx), -.78, Z(cy)), (90, 0, 0)); anello(.95, .085, M["acc"], (X(cx), -.88, Z(cy)), (90, 0, 0)); cil(.80, .10, M["corpo"], (X(cx), -.88, Z(cy)), (90, 0, 0)); anello(.835, .018, vetro_acceso("latoB", ROS, 1.0), (X(cx), -.935, Z(cy)), (90, 0, 0))
    [bullone(cx + 95 * math.cos(t), cy + 95 * math.sin(t), 5, M["ferro"], .955) for t in np.arange(8) * math.pi / 4 + .39]; scritta("VS", cx, cy, 72, M["acc"], .97, .06, bordo=.012); luce(cx - 60, cy - 130, 2.4, (1, .9, .8), 26, .8, (cx, cy))
    titolo("DEATHMATCH", 122, 84)
    for sx in (-1, 1): R(1280 + sx * 330 - 130, 182, 260, 3, .02, vetro_acceso("latoB" if sx > 0 else "latoA", ROS if sx > 0 else BLU, 1.0), .20, .004)
    smusso(762, 487, 236, 40, 9, .06, M["buio"], .20, .01); smusso(1562, 487, 236, 40, 9, .06, M["buio"], .20, .01)
    tasto("t0", 742, 584, 1076, 92, "pc", AMB); tasto("t1", 742, 706, 526, 92, "crea", AMB); tasto("t2", 1292, 706, 526, 92, "entra", AMB)
    smusso(742, 838, 760, 112, 12, .08, M["buio"], .20, .015)
    for q, n in enumerate("123"): u = 796 + q * 236; cil(.20, .05, mat(AMB, luce=.9), (X(u), -.23, Z(908)), (90, 0, 0)); scritta(n, u, 908, 20, mat((.01, .008, .004), 0, .8), .26, .006)
    indietro(1534, 838, 284, 112, AMB); strisce(742, 968, 1076, 16, .18)
def zombie():
    tavolozza((.060, .040, .028), (.26, .16, .09)); M["tasto"] = mat((.070, .060, .046), .3, .6, 1.0, .010, 22, bordo=(.30, .19, .11)); rug = mat((.17, .066, .026), .35, .78, 1.0, .02, 14, bordo=(.34, .30, .26)); telaio(); luci((.25, 1, .12), (1, .12, .05), .8)
    x, y, w, h = 742, 196, 1076, 440; foro(x, y, w, h, .02)
    # guide della saracinesca e doghe arrotolate in alto, storte
    for a in (x - 22, x + w): R(a, y - 60, 22, h + 74, .5, M["telaio"], .46)
    for q in range(4): cil(.125, 10.78, rug, (X(x + w / 2), -.24, Z(y - 22 + q * 21 + (0, 0, 1, 3)[q])), (0, 90 + (0, 0, .15, .5)[q], 0), n=40, w=.01)
    R(x, y + 60, w, 15, .2, M["ferro"], .38, .02, .55); [R(x + w * f, y + 58 + 10 * (f - .5), 60, 26, .1, M["telaio"], .50, .02) for f in (.12, .82)]
    # assi inchiodate
    for k, (cx, cy, l, a, s) in enumerate(((1010, 582, 620, -5, 3), (1560, 598, 580, 6, 7), (1745, 430, 390, 74, 11))):
        n = 14; zz = np.linspace(-.25, .25, n); L_ = l / 200; dx = L_ + rg.uniform(-.09, .06, n); sx = -L_ + rg.uniform(-.06, .09, n); lastra([(dx[j], zz[j]) for j in range(n)] + [(sx[j], zz[j]) for j in range(n)][::-1], .10, legno(((.25, .155, .085), (.20, .13, .08), (.29, .19, .11))[k], s * 3.1), (X(cx), -.56 - .11 * (k == 1), Z(cy)), (0, a, 0), .010)
        for e in (-1, 1): r = math.radians(a); [bullone(cx + e * l * .44 * math.cos(r) + d, cy + e * l * .44 * math.sin(r) + d * .3, 4, M["ferro"], .56 + .11 * (k == 1)) for d in (-9, 9)]
    # insegna al neon: il rosso e il verde si accendono da soli
    smusso(822, 62, 916, 140, 20, .16, M["buio"], .40, .03)
    for k, t, cy, alto, sp, c, lar, tubi, col, en, dim in (("latoB", "SOPRAVVIVENZA", 97, 42, 1.0, (1, .02, .006), 840, .012, (1, .06, .03), 34, .8), ("latoA", "ZOMBIE", 158, 54, 1.12, (.08, 1, .01), 0, .016, (.22, 1, .05), 14, .4)):
        strato(k); scritta(t, 1280, cy, alto, mat(c, 0, .85, luce=.75), .405, .004, largo=lar, spazio=sp); neon(t, 1280, cy, alto, col, 1.12, .46, lar, tubi).data.space_character = sp; punto(1280, cy + 20, 1.3, col, en, dim); strato("base")
    [bullone(a, b, 6, M["ferro"], .40) for a in (848, 1712) for b in (88, 176)]; sangue(1270, 908, 15, .175, 16, 3, 2); sangue(1772, 216, 16, .40, 14, 5, 3); sangue(800, 640, 9, .175, 8, 8, 0)
    targhe(664); tasto("t0", 742, 772, 1076, 108, "squadra", (1, .16, .04))
    gr = mat((.62, .60, .55), .9, .35)   # tacche delle orde graffiate nel metallo
    for q in range(10): u = 1010 + q * 25 + (q // 5) * 34; q % 5 == 4 or R(u, 916, 4, 48, .012, gr, .172, .002, rg.uniform(-5, 5))
    for c in (1056, 1215): R(c - 60, 938, 118, 4, .012, gr, .174, .002, -24)
    indietro(776, 906, 212, 62, AMB); strisce(1340, 930, 478, 18, .18)
def cooperativa():
    tavolozza((.040, .052, .056), (.30, .32, .31)); M["tasto"] = mat((.052, .066, .070), .35, .5, 1.0, .008, 26, bordo=(.34, .36, .35)); telaio(); CI, AR = (.05, .52, 1), (1, .36, .03); luci(CI, AR)
    x, y, w, h = 742, 196, 1076, 372; foro(x, y, w, h, .08); cornice(x, y, w, h, 13, .36, M["telaio"], .40)
    # due piastrine legate dalla stessa catena
    for s, (cx, col, t) in enumerate(((905, CI, "1"), (1655, AR, "2"))):
        k = ("latoA", "latoB")[s]; W2, H2 = 1.02, 1.5; q = [(W2 * np.sign(math.cos(k_)) * abs(math.cos(k_)) ** .55, H2 * np.sign(math.sin(k_)) * abs(math.sin(k_)) ** .62) for k_ in np.linspace(0, 2 * math.pi, 64, endpoint=False)]
        P = [lastra(q, .09, M["acc"], (0, -.045, 0), w=.03), tubo([(b * .94, -.06, c * .95) for b, c in q] + [(q[0][0] * .94, -.06, q[0][1] * .95)], .030, M["acc"]), cil(.13, .10, M["buio"], (0, -.02, 1.18), (90, 0, 0))]
        for te, z, al in (("GIOCATORE", .66, .22), (t, -.28, .98)): o = scritta(te, 960, 540, al * 100, mat((.012, .012, .014), 0, .9) if te != t else vetro_acceso(k, col, .95), 0, .004, largo=165); o.location = (0, -.052, z - al / 2); P.append(o)
        lega(P, (X(cx), -.70, Z(392)), (0, (-7, 7)[s], 0), 1.0); strato(k); punto(cx, 400, 1.7, col, 10, .3); strato("base")
    for i in range(62):
        t = i / 61; bpy.ops.mesh.primitive_uv_sphere_add(radius=.052, segments=16, ring_count=10, location=(X(887 + t * 786), -.80, Z(272 - 74 * math.sin(math.pi * t)))); bpy.context.object.data.materials.append(M["acc"]); bpy.context.object.data.shade_smooth()
    titolo("COOPERATIVA", 112, 72); tasto("t0", 742, 610, 1076, 92, "due", AMB); tasto("t1", 742, 732, 526, 92, "crea", AMB); tasto("t2", 1292, 732, 526, 92, "entra", AMB); smusso(742, 858, 760, 96, 12, .08, M["buio"], .20, .015)
    for q in range(5): u = 1010 + q * 104; anello(.30, .045, M["ferro"], (X(u), -.23, Z(906)), (90, 0, 0)); cil(.27, .05, vetro_acceso(("latoA", "latoB")[q % 2], (CI, AR)[q % 2], .95), (X(u), -.215, Z(906)), (90, 0, 0)); scritta(str(q % 2 + 1), u, 906, 25, M["buio"], .25, .01); q < 4 and R(u + 38, 904, 28, 4, .02, M["ferro"], .22, .004)
    indietro(1534, 858, 284, 96, AMB); strisce(742, 972, 1076, 14, .18)
def incursione():
    tavolozza((.055, .056, .058), (.36, .36, .35)); M["tasto"] = mat((.066, .064, .060), .4, .5, 1.0, .008, 26, bordo=(.36, .35, .32)); telaio(); luci((1, .32, .04), (1, .10, .03))
    x, y, w, h = 832, 204, 896, 372; foro(x, y, w, h, .02); cornice(x, y, w, h, 34, .34, M["telaio"], .40)
    for q in range(8): [bullone(x - 17 + q * (w + 34) / 7, b, 7, M["ferro"], .40) for b in (y - 17, y + h + 17)]
    for b in (y + 90, y + h / 2, y + h - 90): bullone(x - 17, b, 7, M["ferro"], .40); bullone(x + w + 17, b, 7, M["ferro"], .40)
    for b in (260, 480): R(712, b, 74, 92, .3, M["telaio"], .42); cil(.17, 1.12, M["ferro"], (X(726), -.46, Z(b + 46))); [cil(.19, .05, M["buio"], (X(726), -.46, Z(b + 46 + d))) for d in (-30, 0, 30)]   # cardini
    for s in range(3): bz = 320 + s * 62; cil(.13, 1.3, M["acc"], (X(1772), -.52, Z(bz)), (0, 90, 0)); R(1728, bz - 24, 34, 48, .3, M["telaio"], .62)   # catenacci
    # la carica: il conto alla rovescia lo scrive il gioco
    ex, ey = 1628, 520; [R(ex - 92 + k * 62, ey - 58, 56, 116, .28, mat((.33, .25, .13), 0, .75, .5, .01, 30, bordo=(.45, .37, .24)), .70, .03) for k in range(3)]; na = mat((.02, .02, .022), .1, .5); R(ex - 98, ey - 36, 192, 18, .33, na, .74, .02); R(ex - 98, ey + 26, 192, 18, .33, na, .74, .02); R(ex - 60, ey - 26, 118, 50, .16, M["buio"], .86, .02)
    strato("latoB"); punto(ex, ey, 1.35, (1, .06, .02), 7, .2); strato("base")
    for k, c in enumerate(((.45, .02, .01), (.02, .05, .35), (.45, .30, .02))): tubo([(X(ex - 40 + k * 38), -.86, Z(ey - 24)), (X(ex - 60 + k * 50), -1.05, Z(ey - 80)), (X(ex - 20 + k * 40), -.95, Z(ey - 95)), (X(ex - 60 + k * 62), -.72, Z(ey - 50))], .022, mat(c, 0, .4))
    titolo("INCURSIONE", 104, 60); strisce(742, 636, 1076, 30, .20); tasto("t0", 742, 696, 1076, 104, "squadra", AMB); targhe(830); indietro(782, 922, 250, 60, AMB); strisce(1060, 946, 758, 18, .18)
def estrazione():
    TE = (.10, 1, .55); tavolozza((.036, .054, .050), (.28, .33, .31)); M["tasto"] = mat((.050, .068, .062), .35, .5, 1.0, .008, 26, bordo=(.32, .37, .35)); telaio(); luci(TE, (1, .55, .12))
    x, y, w, h = 802, 204, 956, 392; foro(x, y, w, h, .02); cornice(x, y, w, h, 24, .34, M["telaio"], .40)
    for q in range(9): [bullone(x - 12 + q * (w + 24) / 8, b, 5.5, M["ferro"], .40) for b in (y - 12, y + h + 12)]
    # l'insegna dell'uscita, appesa a due catenelle
    for a in (1412, 1640): [anello(.05, .016, M["ferro"], (X(a), -.56, Z(212 + q * 9)), (90 * (q % 2), 0, 90)) for q in range(4)]
    smusso(1376, 246, 300, 84, 10, .14, M["buio"], .60, .02); strato("latoA"); neon("USCITA", 1490, 288, 40, TE, 1.12, .66, 180, .015); fr = mat(TE, luce=1.05)
    lastra([(X(a), Z(b)) for a, b in ((1596, 280), (1624, 280), (1624, 266), (1654, 288), (1624, 310), (1624, 296), (1596, 296))][::-1], .02, fr, (0, -.64, 0), w=.002); punto(1520, 300, 1.5, TE, 18, .5); strato("base")
    # la chiave che apre: grossa, di ottone, col cartellino
    ot = M["ottone"]; P = [anello(.52, .12, ot, (0, 0, 1.0), (90, 0, 0)), cil(.20, .22, ot, (0, 0, .36), w=.03), cil(.115, 2.1, ot, (0, 0, -.62), w=.02), cil(.16, .10, ot, (0, 0, .12), w=.02)] + [box((l, .13, .17), ot, (l / 2 + .05, 0, -1.55 + q * .25), w=.02) for q, l in enumerate((.52, .34, .46))]
    lega(P, (X(900), -.80, Z(404)), (0, 13, 0), 1.0); [anello(.13, .035, M["ferro"], (X(868 - q * 5), -.80, Z(268 - q * 19)), (90 * (q % 2), 0, 90)) for q in range(5)]
    strato("latoB"); punto(840, 380, 2.0, (1, .6, .2), 12, .4); strato("base")
    titolo("ESTRAZIONE", 106, 62); strisce(742, 646, 1076, 26, .20); tasto("t0", 742, 700, 1076, 104, "squadra", (.14, 1, .50)); targhe(832); indietro(782, 924, 250, 60, AMB); strisce(1060, 948, 758, 18, .18)
def bottino():
    """Il Bottino (Luca, 29/12/2026): il sacco appeso alla catena, le mazzette sul davanzale, l'insegna col dollaro."""
    VI, VE = (.58, .16, 1), (.30, 1, .16); tavolozza((.056, .044, .058), (.36, .31, .35)); M["tasto"] = mat((.066, .054, .068), .35, .5, 1.0, .008, 26, bordo=(.38, .33, .37)); telaio(); luci(VI, (1, .55, .12))
    x, y, w, h = 802, 204, 956, 392; foro(x, y, w, h, .02); cornice(x, y, w, h, 24, .34, M["telaio"], .40)
    for q in range(9): [bullone(x - 12 + q * (w + 24) / 8, b, 5.5, M["ferro"], .40) for b in (y - 12, y + h + 12)]
    for a in (1572, 1684): [anello(.05, .016, M["ferro"], (X(a), -.56, Z(212 + q * 9)), (90 * (q % 2), 0, 90)) for q in range(4)]
    smusso(1546, 246, 164, 132, 10, .14, M["buio"], .60, .02); strato("latoA"); neon("$", 1628, 312, 84, VE, 1.12, .66, 120, .020); punto(1628, 312, 1.5, VE, 12, .5); strato("base")
    # il sacco: tela, corda, dollaro stampato
    te = mat((.30, .22, .12), 0, .95, .5, .02, 60, bordo=(.42, .33, .20)); co = mat((.42, .33, .18), 0, .9); prof = [(.0001, -1.02), (.44, -1.00), (.68, -.84), (.76, -.52), (.70, -.14), (.50, .22), (.26, .46), (.17, .56), (.24, .70), (.36, .84), (.30, .86), (.0001, .74)]
    P = [tornio(prof, te, n=96)] + [anello(.20, .035, co, (0, 0, .53 + d), (d * 60, 0, 0)) for d in (0, .06)] + [scritta("$", 960, 540, 62, M["buio"], 0, .012)]
    P[-1].location = (0, -.752, -.80); lega(P, (X(906), -.98, Z(432)), (0, 7, 0), 1.18); [anello(.13, .035, M["ferro"], (X(893 - q * 2), -.92, Z(344 - q * 19)), (90 * (q % 2), 0, 90)) for q in range(8)]
    # mazzette in fila sulla cornice di sotto
    ca = mat((.10, .27, .09), 0, .85, .4, .01, 90, bordo=(.42, .55, .36)); fa = mat((.62, .55, .38), 0, .8)
    for q, (a, b, r_) in enumerate(((1010, 588, 4), (1096, 588, -3), (1184, 588, 2), (1052, 562, -5), (1140, 562, 5), (1098, 536, -2))): lega([box((.80, .36, .235), ca, w=.02), box((.20, .372, .247), fa, w=.004)], (X(a), -.72, Z(b)), (0, r_ * .5, r_), 1.0)
    strato("latoB"); punto(850, 360, 2.2, (1, .6, .2), 14, .4); punto(1096, 500, 1.9, (1, .7, .3), 8, .4); strato("base")
    titolo("BOTTINO", 106, 66); strisce(742, 646, 1076, 26, .20); tasto("t0", 742, 700, 1076, 104, "squadra", VI); targhe(832); indietro(782, 924, 250, 60, AMB); strisce(1060, 948, 758, 18, .18)
def _gioca(voci):
    olio(); telaio(); luci(AMB, AMB); titolo("GIOCA", 118, 82)
    for k, (x, y, W, H, col) in enumerate(voci):
        R(x - 8, y - 8, W + 16, H + 16, .12, M["buio"], .24, .02); foro(x, y, W, H, .27); cornice(x + 8, y + 8, W - 16, H - 16, 10, .14, M["telaio"], .36)
        strato("t%d" % k, (x - 70, y - 70, W + 140, H + 140)); lu = mat(col, luce=.92); [R(*q, .05, lu, .40, .008) for q in ((x - 7, y - 7, W + 14, 5), (x - 7, y + H + 2, W + 14, 5), (x - 7, y - 2, 5, H + 4), (x + W + 2, y - 2, 5, H + 4))]; punto(x + W / 2, y + H + 16, .9, col, 12, .4); punto(x + W / 2, y - 16, .9, col, 8, .4); spia = mat(col, luce=1.0); strato("base")
        for a in (x + 3, x + W - 3): [bullone(a, b, 6, M["ferro"], .40) for b in (y + 3, y + H - 3)]
        R(x + 26, y + H - 90, 5, 58, .03, mat(col, luce=1.0), .31, .004); sx = x + W - 44; sy = y + H - 56; anello(.17, .035, M["ferro"], (X(sx), -.34, Z(sy)), (90, 0, 0)); cil(.14, .05, spia, (X(sx), -.33, Z(sy)), (90, 0, 0))
    indietro(782, 906, 250, 62, AMB); strisce(1060, 930, 758, 20, .18)
CIA, RSS, TEA = (.05, .52, 1), (1, .25, .03), (.10, 1, .55)
def gioca4(): _gioca([(742, 210, 516, 308, AMB), (1302, 210, 516, 308, VER), (742, 556, 516, 308, CIA), (1302, 556, 516, 308, RSS)])
def gioca5(): _gioca([(742, 210, 516, 308, AMB), (1302, 210, 516, 308, VER), (742, 556, 336, 308, CIA), (1112, 556, 336, 308, RSS), (1482, 556, 336, 308, TEA)])

ORO, VIO = (1, .80, .08), (.58, .16, 1)
def gioca7(): _gioca([(742, 210, 336, 308, AMB), (1112, 210, 336, 308, VER), (1482, 210, 336, 308, ORO), (742, 556, 244, 308, CIA), (1019, 556, 244, 308, RSS), (1297, 556, 244, 308, TEA), (1574, 556, 244, 308, VIO)])

# --- come si gioca, opzioni, crediti
def _icone(q, x, y, r, m, fr):
    s = lambda pts: lastra([(X(x + a * r), Z(y + b * r)) for a, b in pts][::-1], .03, m, (0, -fr - .03, 0), w=.004); c = lambda a, b, d, me=m, su=.015: cil(d * r / 100, .035, me, (X(x + a * r), -fr - su, Z(y + b * r)), (90, 0, 0), w=.004)
    if q == "elmo": s([(-.95, .35), (-.90, -.15), (-.62, -.62), (-.2, -.85), (.2, -.85), (.62, -.62), (.90, -.15), (.95, .35), (.62, .35), (.55, .72), (.40, .72), (.40, .12), (-.40, .12), (-.40, .72), (-.55, .72), (-.62, .35)])
    if q == "colpo":
        for a in (-.55, 0, .55): s([(a - .2, .85), (a + .2, .85), (a + .2, -.25), (a + .12, -.65), (a, -.9), (a - .12, -.65), (a - .2, -.25)]); R(x + (a - .24) * r, y + .52 * r, .48 * r, .10 * r, .02, M["buio"], fr + .045, .002)
    if q == "carta": s([(-.75, -.60), (-.02, -.85), (.38, .55), (-.35, .80)]); s([(.12, -.78), (.80, -.60), (.44, .82), (.52, .50)])
    if q == "tasti":
        s([(-1, -.6), (1, -.6), (1, .6), (-1, .6)])
        for b in range(2): [R(x + (-.84 + a * .44) * r, y + (-.44 + b * .34) * r, .32 * r, .24 * r, .02, M["buio"], fr + .045, .002) for a in range(4)]
        R(x - .5 * r, y + .24 * r, r, .22 * r, .02, M["buio"], fr + .045, .002)
    if q == "schermo":
        for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)): s([(a * .95, b * .75), (a * .35, b * .75), (a * .35, b * .52), (a * .70, b * .52), (a * .70, b * .20), (a * .95, b * .20)][::a * b])
        s([(-.38, -.25), (.38, -.25), (.38, .25), (-.38, .25)])
    if q == "voce":
        s([(-.95, -.28), (-.55, -.28), (-.08, -.75), (-.08, .75), (-.55, .28), (-.95, .28)])
        for k in (.38, .72): tubo([(X(x + (.05 + k * math.cos(a)) * r), -fr - .02, Z(y + k * math.sin(a) * r)) for a in np.linspace(-.8, .8, 10)], .028, m)
    if q == "libro": s([(-.95, -.65), (-.12, -.50), (-.12, .75), (-.95, .60)]); s([(.12, -.50), (.95, -.65), (.95, .60), (.12, .75)])
def linguetta(k, x, y, w, h, ic, col, fr=.28):
    """Capitolo del manuale: piastra con icona, posto per il nome e spia."""
    R(x - 7, y - 7, w + 14, h + 14, .12, M["buio"], fr - .06, .02); strato(k, (x - 70, y - 80, w + 140, h + 160)); lu = mat(col, luce=.92)
    for q in ((x - 5, y - 5, w + 10, 5), (x - 5, y + h, w + 10, 5), (x - 5, y, 5, h), (x + w, y, 5, h)): R(*q, .05, lu, fr + .03, .008)
    luce(x + w * .5, y - 6, .75, col, 6, .5, (x + w * .5, y + h)); luce(x + w * .6, y + h + 4, .7, col, 4, .5, (x + w * .5, y)); f = fr + .08; sx = x + w - 30; punto(sx, y + h / 2, f + .25, col, .9)
    spia = mat(col, luce=1.0); strato("base"); smusso(x, y, w, h, 12, .16, M["tasto"], f); R(x + 82, y + 9, w - 138, h - 18, .03, M["buio"], f + .008, .01)
    for a in (x + 11, x + w - 11): [bullone(a, b, 3.6, M["ferro"], f) for b in (y + 11, y + h - 11)]
    _icone(ic, x + 45, y + h * .5, 23, M["crema"], f); anello(.13, .028, M["ferro"], (X(sx), -f - .02, Z(y + h / 2)), (90, 0, 0)); tornio([(.115, 0), (.09, .04), (.0001, .06)], spia, (X(sx), -f, Z(y + h / 2)), (90, 0, 0), 32)
def aiuto():
    olio(); telaio(); luci(AMB, AMB); titolo("COME SI GIOCA", 118, 72)
    for q, ic in enumerate(("libro", "elmo", "colpo", "carta", "tasti")): linguetta("t%d" % q, 742, 206 + q * 128, 340, 108, ic, AMB)
    x, y, w, h = 1130, 206, 688, 620; foro(x, y, w, h, .10); cornice(x, y, w, h, 14, .30, M["telaio"], .36)
    for a in (x - 7, x + w + 7): [bullone(a, b, 5, M["ferro"], .36) for b in (y + 90, y + h / 2, y + h - 90)]
    # la pinza che tiene il foglio
    cx = x + w / 2; smusso(cx - 150, y - 26, 300, 50, 14, .22, M["ferro"], .62, .05); cil(.11, 2.5, M["acc"], (X(cx), -.66, Z(y - 22)), (0, 90, 0), w=.02); R(cx - 40, y - 44, 80, 30, .10, M["acc"], .74, .04); [bullone(cx + d, y + 4, 6, M["acc"], .62) for d in (-112, 112)]
    indietro(782, 884, 250, 62, AMB); strisce(1130, 906, 688, 20, .18)
def opzioni():
    olio(); telaio(); luci(AMB, VER, 1.0, 38); titolo("OPZIONI", 122, 84); tasto("t0", 742, 206, 1076, 96, "pc", AMB)
    for k, y, col in (("latoA", 342, AMB), ("latoB", 502, VER)):
        smusso(742, y, 1076, 130, 14, .10, M["telaio"], .26, .02); smusso(752, y + 10, 1056, 110, 10, .05, M["buio"], .28, .01); [bullone(a, b, 4, M["ferro"], .27) for a in (760, 1800) for b in (y + 18, y + 112)]
        v = vetro_acceso(k, col, 1.0); [R(1002 + q * 20, y + 28, 16, 13, .04, v, .30, .004) for q in range(24)]; strato(k); punto(1240, y + 34, .9, col, 4, .5); strato("base")
        R(988, y + 80, 504, 16, .04, M["ferro"], .30, .006); R(994, y + 84, 492, 8, .03, mat((.004, .004, .004), 0, .9), .312, .002); [R(999 + q * 48, y + 102, 2.4, 8 if q % 5 else 14, .01, M["grigia"], .29, .001) for q in range(11)]
        smusso(1516, y + 30, 124, 70, 8, .10, M["telaio"], .34, .015); R(1524, y + 38, 108, 54, .02, mat((.006, .007, .006), 0, .16), .346, .004)
        anello(.20, .05, M["ferro"], (X(1726), -.32, Z(y + 65)), (90, 0, 0)); cil(.17, .06, M["acc"], (X(1726), -.31, Z(y + 65)), (90, 0, 0), n=6, w=.01); cil(.09, .03, M["buio"], (X(1726), -.35, Z(y + 65)), (90, 0, 0))
    for k, x, ic in (("t1", 742, "schermo"), ("t2", 1292, "voce")): tasto(k, x, 672, 526, 100, ic, AMB)
    smusso(742, 822, 760, 112, 12, .08, M["buio"], .20, .015); indietro(1534, 822, 284, 112, AMB); strisce(742, 962, 1076, 16, .18)
def crediti():
    tavolozza((.040, .046, .050), (.30, .30, .28)); M["tasto"] = mat((.056, .060, .060), .35, .5, 1.0, .008, 26, bordo=(.34, .34, .32)); telaio(); luci(AMB, BLU); titolo("CREDITI", 120, 80)
    x, y, w, h = 742, 202, 1076, 500; foro(x, y, w, h, .10); cornice(x, y, w, h, 13, .36, M["telaio"], .40); [bullone(x + 20 + q * (w - 40) / 5, b, 4.5, M["ferro"], .40) for q in range(6) for b in (y - 7, y + h + 7)]
    # la targa d'ottone coi nomi, avvitata
    ot = mat((.62, .38, .13), .9, .34, 1.0, .006, 30, bordo=(1, .80, .45)); inc = mat((.035, .020, .008), .2, .7); smusso(860, 738, 840, 126, 20, .20, M["buio"], .22, .02); smusso(870, 746, 820, 110, 16, .16, ot, .34, .04); cornice(890, 762, 780, 78, 2, .01, inc, .35)
    scritta("UN GIOCO DI", 1280, 780, 14, inc, .346, .004, spazio=1.3); scritta("NICHOLAS & LUCA", 1280, 817, 36, inc, .346, .006, largo=720, spazio=1.06); [bullone(a, 801, 9, M["ferro"], .34) for a in (882 - 0, 1678)]
    indietro(782, 906, 250, 62, AMB); strisce(1060, 930, 758, 20, .18)
NODI = {(0, 0): 0, (2, 0): 0, (3, 0): 0, (0, 1): 0, (2, 1): 0, (4, 1): 0, (0, 2): 1, (1, 2): 1, (4, 2): 1, (0, 3): 1, (2, 3): 1, (4, 3): 1, (0, 4): 2, (1, 4): 2, (2, 4): 2, (0, 5): 2, (1, 5): 2, (5, 5): 2, (0, 6): 3, (4, 6): 3, (5, 6): 3}   # come carte/albero_difese.gd
def albero():
    """L'albero di sblocco di Difendi o Muori: a tutto schermo, solo il pannello. Foto, corrente e scritte le mette interfaccia/schermata_albero.gd, con le stesse misure."""
    olio(); luci(AMB, AMB, 1.25); luce(350, -200, 6, (1, .90, .76), 620, 3, (500, 420)); luce(300, 1300, 6, (.55, .68, 1), 130, 4, (500, 800))
    smusso(26, 22, 1868, 1036, 50, .5, M["telaio"], .0, .06); smusso(40, 36, 1840, 1008, 44, .3, M["corpo"], .16, .05); graffi(40, 36, 1840, 1008, .161, 170)
    for a in (72,): [(cil(.24, .05, M["buio"], (X(a), -.17, Z(b)), (90, 0, 0)), bullone(a, b, 13, M["ferro"], .19)) for b in (68, 1012)]
    scritta("ALBERO DELLE DIFESE", 756, 92, 56, M["acc"], .24, .07, bordo=.014, largo=1120, spazio=1.03)
    col = [(1.0, .34, .03), (1.0, .06, .03), (.05, .46, 1.0), (.16, 1.0, .06)]; cavo = mat((.016, .016, .018), 0, .55, .3, .004, 60); vano = mat((.010, .010, .011), .2, .75, .5, .006, 40, bordo=(.09, .09, .085)); PX, PY = lambda c: 236 + 198 * c, lambda q: 206 + 116 * q
    def canala(x0, y0, x1, y1):
        a, b = min(x0, x1), min(y0, y1); w, h = abs(x1 - x0), abs(y1 - y0); oriz = w > h
        q = (a, b - 11, w, 22) if oriz else (a - 11, b, 22, h); R(*q, .04, vano, .178, .004)
        for e in (-1, 1): R(*((a, b + e * 12 - 2, w, 4) if oriz else (a + e * 12 - 2, b, 4, h)), .06, M["telaio"], .20, .006)
        tubo([(X(x0), -.205, Z(y0)), (X(x1), -.205, Z(y1))], .050, cavo); n = int(max(w, h) // 74)
        for k in range(1, n + 1):
            t = k / (n + 1); u, v = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t; R(*((u - 5, v - 14, 10, 28) if oriz else (u - 14, v - 5, 28, 10)), .11, M["ferro"], .275, .01)
    # le bande dei giorni, appena piu scure
    for k, (c0, n, t) in enumerate(((0, 2, "GIORNO 1"), (2, 2, "GIORNO 3"), (4, 1, "GIORNO 5"), (5, 1, "GIORNO 7"))):
        x, w = PX(c0) - 13, 198 * n - 4; smusso(x, 150, w, 38, 9, .07, M["telaio"], .215, .015); scritta(t, x + w / 2, 169, 17, M["crema"], .222, .010); [bullone(a, 169, 3.4, M["ferro"], .215) for a in (x + 14, x + w - 14)]
        if k: [R(x - 3, 196 + q * 27, 2.5, 15, .012, M["grigia"], .168, .001) for q in range(30)]
    # tronco: dal generatore ai quattro rami
    canala(62, 236, 62, 958)
    for k, (r0, n) in enumerate(((0, 2), (2, 2), (4, 2), (6, 1))):
        y0, h = PY(r0), 116 * n - 20; my = y0 + h / 2; canala(62, my, 92, my); smusso(86, y0, 118, h, 12, .14, M["tasto"], .27, .025); smusso(94, y0 + 8, 102, h - 16, 8, .03, M["buio"], .276, .008); [bullone(a, b, 3.6, M["ferro"], .27) for a in (93, 197) for b in (y0 + 7, y0 + h - 7)]
        R(104, y0 + h - 22, 82, 6, .04, mat(col[k], luce=1.0), .30, .006); [canala(204, PY(r0 + q) + 48, 232, PY(r0 + q) + 48) for q in range(n)]
    cil(.27, .30, M["telaio"], (X(62), -.28, Z(206)), (90, 0, 0)); anello(.25, .05, M["ferro"], (X(62), -.44, Z(206)), (90, 0, 0)); cil(.19, .05, mat((.05, .52, 1), luce=.9), (X(62), -.43, Z(206)), (90, 0, 0))
    for a, b in (((0, 0), (2, 0)), ((2, 0), (3, 0)), ((0, 1), (2, 1)), ((2, 1), (4, 1)), ((0, 2), (1, 2)), ((1, 2), (4, 2)), ((0, 3), (2, 3)), ((2, 3), (4, 3)), ((0, 4), (1, 4)), ((1, 4), (2, 4)), ((0, 5), (1, 5)), ((1, 5), (5, 5)), ((0, 6), (4, 6)), ((4, 6), (5, 6))):
        canala(PX(a[0]) + 172, PY(a[1]) + 48, PX(b[0]), PY(b[1]) + 48)
    for (c, q), k in NODI.items():
        x, y = PX(c), PY(q); smusso(x - 9, y - 9, 190, 114, 11, .20, M["tasto"], .33, .03); R(x, y, 172, 96, .05, M["buio"], .336, .006); cornice(x, y, 172, 96, 2.5, .03, M["ferro"], .35); [bullone(a, b, 3.0, M["ferro"], .33) for a in (x - 4.5, x + 176.5) for b in (y - 4.5, y + 100.5)]
    # a destra: progetti, foto, scheda, i due tasti
    smusso(1446, 58, 408, 82, 12, .14, M["telaio"], .26, .025); smusso(1454, 66, 392, 66, 8, .04, M["buio"], .266, .008)
    smusso(1446, 158, 408, 660, 16, .16, M["telaio"], .28, .03); R(1460, 172, 380, 284, .05, M["buio"], .286, .006); cornice(1460, 172, 380, 284, 4, .05, M["ferro"], .33); smusso(1460, 470, 380, 334, 8, .04, mat((.010, .011, .010), .1, .5, .4, .004, 40, bordo=(.08, .08, .075)), .286, .008); [bullone(a, b, 5, M["ferro"], .28) for a in (1453, 1847) for b in (165, 463, 811)]
    for y, h in ((838, 92), (948, 58)): R(1448, y - 6, 404, h + 12, .10, M["buio"], .26, .02); smusso(1454, y, 392, h, 12, .16, M["tasto"], .36); [bullone(a, b, 4, M["ferro"], .36) for a in (1467, 1833) for b in (y + 13, y + h - 13)]
    strisce(236, 1016, 1168, 12, .18)
def pezzi():
    """I pezzi che si muovono, su fondo trasparente: cursore del volume e levetta su e giu."""
    olio(); luci(AMB, AMB, 1.15); smusso(978, 268, 44, 64, 8, .34, mat((.05, .05, .052), .3, .45, .8, .006, 40, bordo=(.42, .42, .40)), .60, .05); R(981, 297, 38, 6, .03, M["crema"], .62, .004); [R(984, b, 32, 2.6, .02, M["ferro"], .612, .002) for b in (278, 285, 313, 320)]
    for cy, v in ((500, -1), (700, 1)): tubo([(X(1000), -.32, Z(cy)), (X(1000), -.60, Z(cy + v * 16)), (X(1000), -.86, Z(cy + v * 30))], .058, M["acc"]); bpy.ops.mesh.primitive_uv_sphere_add(radius=.105, segments=32, ring_count=16, location=(X(1000), -.90, Z(cy + v * 32))); o = bpy.context.object; o.data.materials.append(M["acc"]); o.data.shade_smooth()
RITAGLI = {"cursore": (970, 258, 60, 84), "leva_su": (976, 444, 48, 80), "leva_giu": (976, 676, 48, 80)}

# --- resa
CANALI = [["t0", "t1", "t2"], ["indietro", "latoA", "latoB"]]
def quali(n):   # "a+b": due lampade lontane nello stesso canale, le separa schermata.gdshader dalla posizione
    if n == "gioca7": return [["t0+indietro+t6", "t1", "t2"], ["t3", "t4", "t5"]]
    return [["t0", "t1", "t2"], ["indietro", "t3", "t4"]] if n.startswith("gioca") or n == "aiuto" else CANALI
def _accendi(k):
    for s, o in LAMPADE: o.hide_render = s != k
    for s, m, f, col in ACCESI:
        b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Emission Strength"].default_value = f if s == k else 0
        if s != "base": b.inputs["Base Color"].default_value = (*[c * .10 for c in col], 1); b.inputs["Roughness"].default_value = .15
    bpy.context.scene.world.node_tree.nodes["Background"].inputs[1].default_value = .55 if k == "base" else 0
def _spara(nome, zona=None):
    s = bpy.context.scene; r = s.render; x, y, w, h = QUADRO; r.use_border = True; r.use_crop_to_border = False
    if zona: a, b, c, d = zona; x, y, w, h = max(x, a), max(y, b), min(x + w, a + c) - max(x, a), min(y + h, b + d) - max(y, b)
    r.border_min_x = x / 1920; r.border_max_x = (x + w) / 1920; r.border_min_y = 1 - (y + h) / 1080; r.border_max_y = 1 - y / 1080; r.filepath = os.path.join(D, "%s_%s.png" % (NOME, nome)); bpy.ops.render.render(write_still=True); print("FATTO", NOME, nome, flush=True)
def gira():
    pulisci(); s = bpy.context.scene; r = s.render; s.cycles.samples = CAMPIONI; r.resolution_x = 1920; r.resolution_y = 1080; r.resolution_percentage = SCALA; r.film_transparent = True; r.image_settings.color_mode = "RGBA"; r.threads_mode = "FIXED"; r.threads = FILI
    s.view_settings.view_transform = "Khronos PBR Neutral"; s.view_settings.look = "None"; s.cycles.max_bounces = 5; s.cycles.sample_clamp_indirect = 4; s.cycles.use_adaptive_sampling = True; r.use_persistent_data = True
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.10, .13, .19, 1)
    ca = bpy.data.cameras.new("c"); ca.sensor_fit = "HORIZONTAL"; ca.sensor_width = 36; ca.lens = 36 * 34 / 19.2; o = bpy.data.objects.new("c", ca); bpy.context.collection.objects.link(o); o.location = (0, -34, 0); o.rotation_euler = (math.pi / 2, 0, 0); s.camera = o
    globals()[NOME](); tutti = [k for g in quali(NOME) for c_ in g for k in c_.split("+") if any(s_ == k for s_, *_ in LAMPADE)]
    if not SOLO or "base" in SOLO: _accendi("base"); _spara("base")
    if NOME in ("pezzi", "albero"): return
    s.view_settings.view_transform = "Raw"; s.view_settings.exposure = -2; r.image_settings.color_depth = "16"; s.cycles.samples = max(16, CAMPIONI // 2)
    for k in tutti:
        if not SOLO or k in SOLO: _accendi(k); _spara(k, ZONE.get(k))
    if not SOLO or "rilievo" in SOLO:   # direzione e altezza, senza luci
        m = bpy.data.materials.new("r"); m.use_nodes = True; n = m.node_tree; n.nodes.clear(); L = n.links.new; g = n.nodes.new("ShaderNodeNewGeometry"); a, b = n.nodes.new("ShaderNodeSeparateXYZ"), n.nodes.new("ShaderNodeSeparateXYZ"); L(g.outputs["Normal"], a.inputs[0]); L(g.outputs["Position"], b.inputs[0]); c = n.nodes.new("ShaderNodeCombineXYZ")
        def f(da, per, piu, a_): q = n.nodes.new("ShaderNodeMath"); q.operation = "MULTIPLY_ADD"; L(da, q.inputs[0]); q.inputs[1].default_value = per; q.inputs[2].default_value = piu; L(q.outputs[0], c.inputs[a_])
        f(a.outputs[0], .5, .5, 0); f(a.outputs[2], .5, .5, 1); f(b.outputs[1], -1 / 1.3, 0, 2); e = n.nodes.new("ShaderNodeEmission"); u = n.nodes.new("ShaderNodeOutputMaterial"); L(c.outputs[0], e.inputs[0]); L(e.outputs[0], u.inputs[0])
        s.view_settings.exposure = 0; s.cycles.use_denoising = False; s.cycles.samples = 12; bpy.context.view_layer.material_override = m; _spara("rilievo")
def monta():
    k = SCALA / 100; x, y, w, h = [round(v * k) for v in QUADRO]; ap = lambda n: Image.open(os.path.join(D, "%s_%s.png" % (NOME, n))); FUORI = os.path.join(QUI, "../interfaccia/schermate/immagini"); os.makedirs(FUORI, exist_ok=True); taglia = lambda i: i.crop((x, y, x + w, y + h))
    if NOME == "pezzi":
        for n, (a, b_, c_, d) in RITAGLI.items(): ap("base").convert("RGBA").crop([round(v * k) for v in (a, b_, a + c_, b_ + d)]).save(os.path.join(FUORI, "pezzo_%s.webp" % n), lossless=True, method=6)
        return
    if NOME == "albero":
        i = ap("base").convert("RGBA"); a = np.asarray(i, float); al = a[..., 3:] / 255; Image.fromarray(np.clip(np.dstack([a[..., :3] * 1.0, al * 255]) + .5, 0, 255).astype("u1")).save(os.path.join(FUORI, "albero_base.webp"), quality=93, method=6)
        return
    b = taglia(ap("base").convert("RGBA")); a = np.asarray(b.split()[3], float) / 255; pieno = Image.fromarray((np.maximum(a, 0) * 255).astype("u1")); piena = np.asarray(taglia(ap("rilievo").convert("RGBA")).split()[3], float) / 255
    om = np.asarray(Image.fromarray((piena * 255).astype("u1")).filter(ImageFilter.GaussianBlur(30)), float) / 255; om = np.roll(np.roll(om, 18, 0), 8, 1) * .80 * (1 - piena); by, bx = np.mgrid[0:h, 0:w]; om *= np.clip(np.minimum(np.minimum(bx, w - 1 - bx), np.minimum(by, h - 1 - by)) / (26 * k), 0, 1)   # ombra intorno, mai dentro la finestra
    c = np.asarray(b, float)[..., :3]; al = np.clip(a + om, 0, 1); q = c * a[..., None]; bordi = np.dstack([q, al * 255]); Image.fromarray(np.clip(bordi + .5, 0, 255).astype("u1")).save(os.path.join(FUORI, NOME + "_base.webp"), quality=94, method=6, exact=True)
    r = np.asarray(taglia(ap("rilievo").convert("RGBA")), float); v = r[..., 3:] / 255; r = r[..., :3] * v + np.array([127.5, 127.5, 0]) * (1 - v); Image.fromarray(np.clip(r + .5, 0, 255).astype("u1")).resize((w // 2, h // 2), 4).save(os.path.join(FUORI, NOME + "_rilievo.webp"), lossless=True, method=6)
    import cv2
    for i, g in enumerate(quali(NOME)):
        can = []
        for n in g:
            somma = np.zeros((QUADRO[3], QUADRO[2]))
            for uno in n.split("+"):
                f = os.path.join(D, "%s_%s.png" % (NOME, uno))
                if not os.path.exists(f): continue
                im = cv2.imread(f, cv2.IMREAD_UNCHANGED).astype(float) / 65535; somma = np.maximum(somma, cv2.resize(im[y:y + h, x:x + w, :3].max(-1), (QUADRO[2], QUADRO[3]), interpolation=cv2.INTER_AREA))
            can.append(np.sqrt(np.clip(somma, 0, 1)))
        z = np.dstack(can) * 255; z[z < 2.5] = 0; Image.fromarray(np.clip(z + .5, 0, 255).astype("u1")).save(os.path.join(FUORI, "%s_luci%d.webp" % (NOME, i + 1)), lossless=True, method=6)
if __name__ == "__main__": monta() if len(ARG) > 2 and ARG[2] == "monta" else gira()
