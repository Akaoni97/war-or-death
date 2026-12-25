"""Esempi visivi delle schermate di modalita: pannelli modellati in Blender, larghi come lo schermo del menu.  pannelli.py CARTELLA nome campioni scala"""
import sys, os, math, numpy as np
ARG = sys.argv[1:]; sys.path.insert(0, "/home/user/war-or-death/prova-luca/strumenti"); sys.argv = ["x", ARG[0]]
from carte_arte import *
import carte_arte as CA
from PIL import Image, ImageFilter, ImageDraw
D = ARG[0]; NOME = ARG[1]; CAMPIONI = int(ARG[2]); SCALA = int(ARG[3]); F = "/home/user/war-or-death/prova-luca/interfaccia/font/"
TIT = F + "BlackOpsOne-Regular.ttf"; PIA = ARG[4] if len(ARG) > 4 else "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf"
rg = np.random.default_rng(5)
X = lambda x: (x - 960) / 100
Z = lambda y: (540 - y) / 100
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
def vetrina(im, x, y, w, h, fronte, forza=1.0):
    fronte = max(fronte, .185)
    f = os.path.join(D, "v_%s_%d_%d.png" % (NOME, x, y)); im.convert("RGB").save(f); m = bpy.data.materials.new("i"); m.use_nodes = True; n = m.node_tree; n.nodes.clear(); L = n.links.new; t = n.nodes.new("ShaderNodeTexImage"); t.image = bpy.data.images.load(f); e = n.nodes.new("ShaderNodeEmission"); e.inputs[1].default_value = forza; u = n.nodes.new("ShaderNodeOutputMaterial"); L(t.outputs[0], e.inputs[0]); L(e.outputs[0], u.inputs[0])
    me = bpy.data.meshes.new("v"); me.from_pydata([(X(x), -fronte, Z(y + h)), (X(x + w), -fronte, Z(y + h)), (X(x + w), -fronte, Z(y)), (X(x), -fronte, Z(y))], [], [(0, 1, 2, 3)]); uv = me.uv_layers.new(); [setattr(uv.data[i], "uv", q) for i, q in enumerate(((0, 0), (1, 0), (1, 1), (0, 1)))]; o = bpy.data.objects.new("v", me); bpy.context.collection.objects.link(o); me.materials.append(m); return o
def luce(x, y, davanti, col, en, dim, verso=None): area((X(x), -davanti, Z(y)), (X(verso[0]), 0, Z(verso[1])) if verso else (X(x), 0, Z(y)), col, en, dim)
def punto(x, y, davanti, col, en, r=.1): l = bpy.data.lights.new("p", "POINT"); l.energy = en; l.color = col; l.shadow_soft_size = r; o = bpy.data.objects.new("p", l); bpy.context.collection.objects.link(o); o.location = (X(x), -davanti, Z(y))
def fumo(w, h, s, seme):
    r = np.random.default_rng(seme); a = np.zeros((h, w)); p = 1
    for o in range(6): n = max(2, int(s * 2 ** o)); a += np.asarray(Image.fromarray((r.random((int(n * h / w) + 2, n + 2)) * 255).astype("u1")).resize((w, h), 3)) / 255 * p; p *= .55
    return (a - a.min()) / (a.max() - a.min())
def gruppo(nome, w, h, alto, cx, testa, col, seme=1, base=.05, fascio=None, scuro=.35):
    """Vetrina: fondo di fumo colorato con fasci di luce, e il gruppo davanti. alto: altezza dei soldati in pixel; testa: dove sta la testa."""
    K = 2; W, H = w * K, h * K; c = np.array(col); Y, Xx = np.mgrid[0:H, 0:W]; u = Xx / W; v = Y / H; f = fumo(W, H, 3, seme); fx, fy = fascio or (cx / w, .3)
    al = np.exp(-(((u - fx) * w / h) ** 2 + (v - fy) ** 2) / .32); an = np.arctan2(v + .35, (u - fx) * w / h); ra = np.clip(np.sin(an * 23 + seme) * .5 + np.sin(an * 41 + seme * 2) * .5, 0, 1); im = c[None, None] * (base + (al * (.35 + .9 * f) + .22 * ra * al))[..., None]
    g = Image.open(os.path.join(D, "g_%s.png" % nome)).convert("RGBA"); g = g.crop(g.getbbox()); k = alto * K / g.height; g = g.resize((round(g.width * k), round(g.height * k)), 3); t = Image.new("RGBA", (W, H)); t.paste(g, (round(cx * K - g.width / 2), round(testa * K))); q = np.asarray(t, float) / 255; m = q[..., 3:]
    alone = np.asarray(t.split()[3].filter(ImageFilter.GaussianBlur(26 * K)), float)[..., None] / 255; im = im + c[None, None] * alone * .30
    im = im * (1 - m) + q[..., :3] * m * 1.12; piano = np.clip((v - .72) / .28, 0, 1)[..., None]; im = im * (1 - piano * .6) + c[None, None] * piano * f[..., None] * .16
    vi = np.clip(1.15 - 1.0 * (np.abs(u - .5) * 2) ** 4 * scuro * 2 - .5 * np.clip(.18 - v, 0, 1) * 3, 0, 1.1)[..., None]; return np.clip(im * vi, 0, 1)
def img(a): return Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype("u1"))
def scintille(a, col, n, seme):
    r = np.random.default_rng(seme); h, w = a.shape[:2]; q = Image.new("L", (w, h)); d = ImageDraw.Draw(q)
    for i in range(n): x, y = r.uniform(0, w), r.uniform(0, h); l = r.uniform(1, 9); d.line((x, y, x + l * .6, y - l), fill=int(r.uniform(90, 255)), width=int(r.integers(1, 4)))
    b = np.asarray(q, float) / 255 + np.asarray(q.filter(ImageFilter.GaussianBlur(6)), float) / 255 * 2; return 1 - (1 - a) * (1 - np.clip(b[..., None] * np.array(col), 0, 1))
# materiali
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
    b = M["crema"].node_tree.nodes["Principled BSDF"]; b.inputs["Emission Color"].default_value = (*lin(245, 226, 185), 1); b.inputs["Emission Strength"].default_value = .22
    b = M["grigia"].node_tree.nodes["Principled BSDF"]; b.inputs["Emission Color"].default_value = (*lin(200, 190, 165), 1); b.inputs["Emission Strength"].default_value = .30
M = {}
# icone dei tasti, in rilievo
def icona(q, x, y, r, m, fr):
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
def tasto(x, y, w, h, ic, t, sotto, col, acceso=False, fr=.30, spento=False):
    """Tasto vero: vano, piastra, viti, icona, scritta e spia. Acceso: bordo di luce e faretto dentro."""
    R(x - 7, y - 7, w + 14, h + 14, .12, M["buio"], fr - .06, .02)
    if acceso:
        lu = mat(col, luce=.92)
        for q in ((x - 5, y - 5, w + 10, 5), (x - 5, y + h, w + 10, 5), (x - 5, y, 5, h), (x + w, y, 5, h)): R(*q, .05, lu, fr + .03, .008)
        luce(x + w * .30, y - 6, .75, col, 11, .5, (x + w * .3, y + h)); luce(x + w * .75, y + h + 4, .7, col, 6, .5, (x + w * .7, y))
    smusso(x, y, w, h, 12, .16, M["tasto"], fr + (.03 if acceso else .10)); f = fr + (.03 if acceso else .10); R(x + h * .98, y + 9, w - h * 1.98, h - 18, .03, M["buio"], f + .008, .01)
    for a in (x + 13, x + w - 13):
        for b in (y + 13, y + h - 13): bullone(a, b, 4.2, M["ferro"], f)
    m = M["grigia"] if spento else M["crema"]; icona(ic, x + h * .5, y + h * .5, h * .27, m, f)
    scritta(t, x + h * 1.12, y + h * (.38 if sotto else .5), h * .27, m, f + .03, .014, a="LEFT", largo=w - h * 2.3)
    if sotto: scritta(sotto, x + h * 1.12, y + h * .73, h * .135, M["grigia"], f + .025, .002, PIA, "LEFT", w - h * 2.3)
    sx = x + w - h * .5; anello(h * .19 / 100, .035, M["ferro"], (X(sx), -f - .02, Z(y + h / 2)), (90, 0, 0)); s = tornio([(h * .165 / 100, 0), (h * .13 / 100, .05), (.0001, .075)], mat(col, luce=1.0) if acceso else mat((.05, .012, .008) if not spento else (.03, .03, .03), 0, .15), (X(sx), -f, Z(y + h / 2)), (90, 0, 0), 32)
    if acceso: punto(sx, y + h / 2, f + .28, col, 1.6)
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
    smusso(x, y, w, h, 12, .16, M["tasto"], .36); icona("indietro", x + h * .55, y + h * .5, h * .26, M["crema"], .36); scritta("INDIETRO", x + h * 1.0, y + h * .5, h * .27, M["crema"], .385, .012, a="LEFT", largo=w - h * 1.2)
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
def gira(nome): 
    from importlib import reload
    pulisci(); s = bpy.context.scene; s.cycles.samples = CAMPIONI; s.render.resolution_x = 1920; s.render.resolution_y = 1080; s.render.resolution_percentage = SCALA; s.render.film_transparent = True; s.render.image_settings.color_mode = "RGBA"; s.render.threads = 4 if len(ARG) < 6 else int(ARG[5])
    s.view_settings.view_transform = "Khronos PBR Neutral"; s.view_settings.look = "None"; s.cycles.max_bounces = 5; s.cycles.sample_clamp_indirect = 4; s.cycles.use_adaptive_sampling = True
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.10, .13, .19, 1); w.node_tree.nodes["Background"].inputs[1].default_value = .55
    ca = bpy.data.cameras.new("c"); ca.sensor_fit = "HORIZONTAL"; ca.sensor_width = 36; dist = 34; ca.lens = 36 * dist / 19.2; o = bpy.data.objects.new("c", ca); bpy.context.collection.objects.link(o); o.location = (0, -dist, 0); o.rotation_euler = (math.pi / 2, 0, 0); s.camera = o
    globals()[nome](); s.render.filepath = os.path.join(D, "p_%s.png" % nome); bpy.ops.render.render(write_still=True); print("FATTO", nome, flush=True)
def luci(col1, col2, chiave=1.0):
    luce(900, -250, 6, (1, .90, .76), 820 * chiave, 3, (1200, 420)); luce(1280, 60, 5, (1, .93, .84), 120, 2.2, (1280, 130)); luce(1900, 1250, 5, (.55, .68, 1), 160 * chiave, 4, (1300, 700)); luce(1150, 1150, 7, (1, .90, .78), 330 * chiave, 4, (1280, 820)); luce(560, 400, 2.2, col1, 230, 3, (900, 430)); luce(2000, 400, 2.2, col2, 230, 3, (1650, 430))
AMB, BLU, ROS, VER = (1, .27, .008), (.06, .28, 1), (1, .05, .03), (.35, 1, .10)

exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "schermate.py")).read())
gira(NOME)
