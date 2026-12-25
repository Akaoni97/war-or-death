def proiettile(x, y, ang, l, fr):
    k = l / 270; P = [tornio([(.27, 0), (.30, .02), (.30, .07), (.255, .09), (.255, .13), (.30, .17), (.29, 1.35), (.20, 1.58), (.20, 1.8)], M["ottone"]), tornio([(.19, 1.78), (.192, 1.95), (.165, 2.2), (.09, 2.52), (.012, 2.73), (.0001, 2.735)], mat((.45, .16, .06), 1, .25, .3, .004, 50))]
    e = lega(P, (X(x) - math.sin(math.radians(ang)) * 1.36 * k, -fr, Z(y) - math.cos(math.radians(ang)) * 1.36 * k), (0, ang, 0), k); return e
def deathmatch():
    tavolozza(); M["tasto"] = mat((.062, .066, .046), .35, .5, 1.0, .008, 26, bordo=(.34, .33, .28)); telaio(); luci(BLU, ROS)
    x, y, w, h = 742, 212, 1076, 330
    a = gruppo("blu", w, h, 470, 262, 26, (.06, .26, 1.0), 3, fascio=(.24, .25)); b = gruppo("rosso", w, h, 470, w - 262, 26, (1.0, .07, .04), 8, fascio=(.76, .25)); H, W = a.shape[:2]; Yy, Xx = np.mgrid[0:H, 0:W]; s = (Xx - W / 2 + (Yy - H / 2) * .42) / 5; k = np.clip(s * .5 + .5, 0, 1)[..., None]; i = a * (1 - k) + b * k; li = np.exp(-(s / 2.2) ** 2)[..., None]; i = 1 - (1 - i) * (1 - li * np.array([1, .8, .6]) * .95) * (1 - np.exp(-np.abs(s) / 14)[..., None] * np.array([.5, .22, .18])); i = scintille(i, (1, .55, .2), 90, 4)
    vetrina(img(i), x, y, w, h, .10, 1.15); cornice(x, y, w, h, 13, .36, M["telaio"], .40)
    for q in range(5): bullone(x + 20 + q * (w - 40) / 4, y - 7, 4.5, M["ferro"], .40); bullone(x + 20 + q * (w - 40) / 4, y + h + 7, 4.5, M["ferro"], .40)
    # medaglione VS sopra due colpi incrociati
    cx, cy = x + w / 2, y + h / 2; proiettile(cx, cy, 52, 340, .34); proiettile(cx, cy, -52, 340, .40)
    cil(1.02, .22, M["telaio"], (X(cx), -.78, Z(cy)), (90, 0, 0)); anello(.95, .085, M["acc"], (X(cx), -.88, Z(cy)), (90, 0, 0)); cil(.80, .10, M["corpo"], (X(cx), -.88, Z(cy)), (90, 0, 0)); lu = mat(ROS, luce=1.0); anello(.835, .018, lu, (X(cx), -.935, Z(cy)), (90, 0, 0)); [bullone(cx + 95 * math.cos(t), cy + 95 * math.sin(t), 5, M["ferro"], .955) for t in np.arange(8) * math.pi / 4 + .39]
    scritta("VS", cx, cy, 72, M["acc"], .97, .06, bordo=.012); luce(cx - 60, cy - 130, 2.4, (1, .9, .8), 26, .8, (cx, cy))
    scritta("DEATHMATCH", 1280, 122, 84, M["acc"], .24, .07, bordo=.014, largo=930, spazio=1.03); scritta("ELIMINA LA SQUADRA NEMICA", 1280, 183, 15, mat(lin(255, 176, 70), luce=.95), .20, .003, PIA)
    for sx in (-1, 1): R(1280 + sx * 330 - 130, 182, 260, 3, .02, mat(ROS if sx > 0 else BLU, luce=1.0), .20, .004)
    smusso(762, 487, 236, 40, 9, .06, M["buio"], .20, .01); scritta("LA TUA SQUADRA", 880, 507, 15, mat(lin(110, 170, 255), luce=1.2), .22, .003); smusso(1562, 487, 236, 40, 9, .06, M["buio"], .20, .01); scritta("SQUADRA NEMICA", 1680, 507, 15, mat(lin(255, 95, 70), luce=1.2), .22, .003)
    tasto(742, 584, 1076, 92, "pc", "CONTRO IL COMPUTER", "Cinque squadre nemiche, dalla più facile alla più dura", AMB, True); tasto(742, 706, 526, 92, "crea", "CREA STANZA", "Online: dai il codice a un amico", AMB); tasto(1292, 706, 526, 92, "entra", "UNISCITI", "Online: hai già un codice", AMB)
    smusso(742, 838, 760, 112, 12, .08, M["buio"], .20, .015); scritta("DOPO SCEGLI", 772, 862, 11, M["grigia"], .215, .002, PIA, "LEFT")
    for q, (n, t) in enumerate((("1", "MAPPA"), ("2", "AVVERSARIO"), ("3", "SQUADRA"))):
        u = 796 + q * 236; cil(.20, .05, mat(AMB, luce=.9), (X(u), -.23, Z(908)), (90, 0, 0)); scritta(n, u, 908, 20, mat((.01, .008, .004), 0, .8), .26, .006); scritta(t, u + 32, 908, 19, M["crema"], .225, .006, a="LEFT", largo=165)
    indietro(1534, 838, 284, 112, AMB); strisce(742, 968, 1076, 16, .18)
def zombie():
    tavolozza((.060, .040, .028), (.26, .16, .09)); M["tasto"] = mat((.070, .060, .046), .3, .6, 1.0, .010, 22, bordo=(.30, .19, .11)); rug = mat((.17, .066, .026), .35, .78, 1.0, .02, 14, bordo=(.34, .30, .26)); telaio(); luci((.25, 1, .12), (1, .12, .05), .8)
    x, y, w, h = 742, 196, 1076, 440; i = gruppo("orda", w, h, 500, w / 2 + 10, 82, (.16, .50, .08), 6, base=.02, fascio=(.5, .28), scuro=.6) ** 1.35; i = scintille(i, (.6, 1, .3), 70, 9); vetrina(img(i), x, y, w, h, .02, 1.2)
    # guide della saracinesca e doghe arrotolate in alto, storte
    for a in (x - 22, x + w): R(a, y - 60, 22, h + 74, .5, M["telaio"], .46)
    for q in range(4): z = y - 22 + q * 21; o = cil(.125, 10.78, rug, (X(x + w / 2), -.24, Z(z + (0, 0, 1, 3)[q])), (0, 90 + (0, 0, .15, .5)[q], 0), n=40, w=.01)
    o = R(x, y + 60, w, 15, .2, M["ferro"], .38, .02, .55); [R(x + w * f, y + 58 + 10 * (f - .5), 60, 26, .1, M["telaio"], .50, .02) for f in (.12, .82)]
    # assi inchiodate
    for k, (cx, cy, l, a, s) in enumerate(((1010, 582, 620, -5, 3), (1560, 598, 580, 6, 7), (1745, 430, 390, 74, 11))):
        n = 14; zz = np.linspace(-.25, .25, n); L_ = l / 200; dx = L_ + rg.uniform(-.09, .06, n); sx = -L_ + rg.uniform(-.06, .09, n); lastra([(dx[j], zz[j]) for j in range(n)] + [(sx[j], zz[j]) for j in range(n)][::-1], .10, legno(((.25, .155, .085), (.20, .13, .08), (.29, .19, .11))[k], s * 3.1), (X(cx), -.56 - .11 * (k == 1), Z(cy)), (0, a, 0), .010)
        for e in (-1, 1): r = math.radians(a); [bullone(cx + e * l * .44 * math.cos(r) + d, cy + e * l * .44 * math.sin(r) + d * .3, 4, M["ferro"], .56 + .11 * (k == 1)) for d in (-9, 9)]
    # insegna al neon
    smusso(822, 62, 916, 140, 20, .16, M["buio"], .40, .03); scritta("SOPRAVVIVENZA", 1280, 97, 42, mat((1, .02, .006), luce=.30), .405, .004, largo=840); scritta("ZOMBIE", 1280, 158, 54, mat((.08, 1, .01), luce=.22), .405, .004, spazio=1.12); neon("SOPRAVVIVENZA", 1280, 97, 42, (1, .06, .03), 1.15, .46, 840, .012); neon("ZOMBIE", 1280, 158, 54, (.22, 1, .05), 1.1, .46, 0, .016).data.space_character = 1.12; punto(1280, 116, 1.5, (1, .16, .05), 34, .8); punto(1280, 190, .8, (.3, 1, .1), 9, .4)
    [bullone(a, b, 6, M["ferro"], .40) for a in (848, 1712) for b in (88, 176)]; sangue(1270, 908, 15, .175, 16, 3, 2); sangue(1772, 216, 16, .40, 14, 5, 3); sangue(800, 640, 9, .175, 8, 8, 0)
    # targhe: orde, uscita, notte
    for q, (t, s) in enumerate((("10 ORDE", "una più dura dell'altra"), ("UNA VIA D'USCITA", "si apre dopo l'ultima"), ("SOLO LA PISTOLA", "il resto si trova frugando"))):
        u = 742 + q * 364; smusso(u, 664, 348, 72, 10, .08, M["buio"], .24, .015); scritta(t, u + 174, 688, 19, mat(lin(255, 150, 60), luce=1.0), .26, .006, largo=320); scritta(s, u + 174, 717, 12, M["grigia"], .255, .002, PIA)
    tasto(742, 772, 1076, 108, "squadra", "SCEGLI LA SQUADRA", "Supermercato di notte  ·  gli spari chiamano i morti, il coltello no", (1, .16, .04), True)
    # tacche delle orde graffiate nel metallo
    gr = mat((.62, .60, .55), .9, .35)
    for q in range(10): u = 1010 + q * 25 + (q // 5) * 34; [None if q % 5 == 4 else R(u, 916, 4, 48, .012, gr, .172, .002, rg.uniform(-5, 5))]
    for c in (1056, 1215): R(c - 60, 938, 118, 4, .012, gr, .174, .002, -24)
    indietro(776, 906, 212, 62, AMB); strisce(1340, 930, 478, 18, .18)
def cooperativa():
    tavolozza((.040, .052, .056), (.30, .32, .31)); M["tasto"] = mat((.052, .066, .070), .35, .5, 1.0, .008, 26, bordo=(.34, .36, .35)); telaio(); luci((.05, .5, 1), (1, .38, .05)); CI, AR = (.05, .52, 1), (1, .36, .03)
    x, y, w, h = 742, 196, 1076, 372; i = gruppo("coppia", w, h, 560, w / 2, 22, (.05, .30, .42), 12, base=.04, fascio=(.5, .3)); H, W = i.shape[:2]; u = np.linspace(0, 1, W)[None, :, None]; f = fumo(W, H, 3, 4)[..., None]; i = i + np.array(CI)[None, None] * np.clip(.42 - u, 0, 1) * f * .9 + np.array(AR)[None, None] * np.clip(u - .58, 0, 1) * f * .9; i = scintille(i, (1, .7, .35), 60, 2)
    vetrina(img(i), x, y, w, h, .08, 1.15); cornice(x, y, w, h, 13, .36, M["telaio"], .40)
    # due piastrine legate dalla stessa catena
    for s, (cx, col, t) in enumerate(((905, CI, "1"), (1655, AR, "2"))):
        a = (-7, 7)[s]; W2, H2 = 1.02, 1.5; q = [(W2 * np.sign(math.cos(k)) * abs(math.cos(k)) ** .55, H2 * np.sign(math.sin(k)) * abs(math.sin(k)) ** .62) for k in np.linspace(0, 2 * math.pi, 64, endpoint=False)]
        P = [lastra(q, .09, M["acc"], (0, -.045, 0), w=.03)]; r = tubo([(b * .94, -.06, c * .95) for b, c in q] + [(q[0][0] * .94, -.06, q[0][1] * .95)], .030, M["acc"]); P.append(r); P.append(cil(.13, .10, M["buio"], (0, -.02, 1.18), (90, 0, 0))); sc = mat((.012, .012, .014), 0, .9)
        for te, z, al in (("GIOCATORE", .66, .22), (t, -.28, .98)):
            o = scritta(te, 960, 540, al * 100, sc if te != t else mat(col, luce=.95), 0, .004, largo=165); o.location = (0, -.052, z - al / 2); P.append(o)
        lega(P, (X(cx), -.70, Z(392)), (0, a, 0), 1.0); punto(cx, 400, 1.7, col, 10, .3)
    for i_ in range(62):
        t = i_ / 61; cx = 905 - 18 + t * (1655 - 905 + 36); cy = 272 - 74 * math.sin(math.pi * t) * 1.0; bpy.ops.mesh.primitive_uv_sphere_add(radius=.052, segments=16, ring_count=10, location=(X(cx), -.80, Z(cy))); bpy.context.object.data.materials.append(M["acc"]); bpy.context.object.data.shade_smooth()
    scritta("COOPERATIVA", 1280, 112, 72, M["acc"], .24, .07, bordo=.014, largo=930, spazio=1.03); scritta("IN DUE NELLA STESSA SQUADRA, CONTRO IL COMPUTER", 1280, 166, 15, mat(lin(130, 215, 255), luce=.95), .20, .003, PIA)
    tasto(742, 610, 1076, 92, "due", "STESSO COMPUTER", "Un mouse in due: un soldato a testa, a ruota", AMB, True); tasto(742, 732, 526, 92, "crea", "CREA STANZA", "Online: dai il codice a un amico", AMB); tasto(1292, 732, 526, 92, "entra", "UNISCITI", "Online: hai già un codice", AMB)
    smusso(742, 858, 760, 96, 12, .08, M["buio"], .20, .015); scritta("A CHI TOCCA", 776, 906, 17, M["crema"], .22, .004, a="LEFT")
    for q in range(5): u = 1010 + q * 104; col = (CI, AR)[q % 2]; anello(.30, .045, M["ferro"], (X(u), -.23, Z(906)), (90, 0, 0)); cil(.27, .05, mat(col, luce=.95), (X(u), -.215, Z(906)), (90, 0, 0)); scritta(str(q % 2 + 1), u, 906, 25, M["buio"], .25, .01); q < 4 and R(u + 38, 904, 28, 4, .02, M["ferro"], .22, .004)
    indietro(1534, 858, 284, 96, AMB); strisce(742, 972, 1076, 14, .18)
def incursione():
    tavolozza((.055, .056, .058), (.36, .36, .35)); M["tasto"] = mat((.066, .064, .060), .4, .5, 1.0, .008, 26, bordo=(.36, .35, .32)); telaio(); luci((1, .32, .04), (1, .10, .03))
    x, y, w, h = 832, 204, 896, 372; i = gruppo("fila", w, h, 520, w / 2 - 120, 34, (1, .30, .05), 15, base=.03, fascio=(.95, .4)); i = scintille(i, (1, .6, .2), 220, 5); vetrina(img(i), x, y, w, h, .02, 1.15); cornice(x, y, w, h, 34, .34, M["telaio"], .40)
    for q in range(8): [bullone(x - 17 + q * (w + 34) / 7, b, 7, M["ferro"], .40) for b in (y - 17, y + h + 17)]
    for b in (y + 90, y + h / 2, y + h - 90): bullone(x - 17, b, 7, M["ferro"], .40); bullone(x + w + 17, b, 7, M["ferro"], .40)
    for b in (260, 480): R(712, b, 74, 92, .3, M["telaio"], .42); cil(.17, 1.12, M["ferro"], (X(726), -.46, Z(b + 46))); [cil(.19, .05, M["buio"], (X(726), -.46, Z(b + 46 + d))) for d in (-30, 0, 30)]   # cardini
    # vetro incrinato, catenaccio, carica con il conto alla rovescia
    for s in range(3): bz = 320 + s * 62; cil(.13, 1.3, M["acc"], (X(1772), -.52, Z(bz)), (0, 90, 0)); R(1728, bz - 24, 34, 48, .3, M["telaio"], .62)
    ex, ey = 1628, 520; P = [R(ex - 92 + k * 62, ey - 58, 56, 116, .28, mat((.33, .25, .13), 0, .75, .5, .01, 30, bordo=(.45, .37, .24)), .70, .03) for k in range(3)]; na = mat((.02, .02, .022), .1, .5); R(ex - 98, ey - 36, 192, 18, .33, na, .74, .02); R(ex - 98, ey + 26, 192, 18, .33, na, .74, .02); R(ex - 60, ey - 26, 118, 50, .16, M["buio"], .86, .02); scritta("00:03", ex, ey, 27, mat((1, .03, .01), luce=1.1), .87, .004); punto(ex, ey, 1.35, (1, .06, .02), 7, .2)
    for k, c in enumerate(((.45, .02, .01), (.02, .05, .35), (.45, .30, .02))): tubo([(X(ex - 40 + k * 38), -.86, Z(ey - 24)), (X(ex - 60 + k * 50), -1.05, Z(ey - 80)), (X(ex - 20 + k * 40), -.95, Z(ey - 95)), (X(ex - 60 + k * 62), -.72, Z(ey - 50))], .022, mat(c, 0, .4))
    scritta("INCURSIONE", 1280, 104, 60, M["acc"], .24, .07, bordo=.014, largo=930, spazio=1.03); scritta("QUATTRO OPERATORI  ·  DUE STANZE  ·  UNA PORTA DA SFONDARE", 1280, 151, 13, mat(lin(255, 176, 70), luce=.95), .20, .003, PIA)
    strisce(742, 636, 1076, 30, .20); tasto(742, 696, 1076, 104, "squadra", "SCEGLI LA SQUADRA", "Contro il computer", AMB, True)
    for q, (t, s) in enumerate((("4 OPERATORI", "tutti con fumogeno e granate"), ("2 STANZE", "una vostra, una loro"), ("1 PORTA", "come entrate decide la partita"))):
        u = 742 + q * 364; smusso(u, 830, 348, 72, 10, .08, M["buio"], .24, .015); scritta(t, u + 174, 854, 19, mat(lin(255, 176, 70), luce=1.0), .26, .006, largo=320); scritta(s, u + 174, 883, 12, M["grigia"], .255, .002, PIA)
    indietro(782, 922, 250, 60, AMB); strisce(1060, 946, 758, 18, .18)
def gioca():
    tavolozza(); M["tasto"] = mat((.062, .066, .046), .35, .5, 1.0, .008, 26, bordo=(.34, .33, .28)); telaio(); luci(AMB, AMB); VI = (.45, .25, 1)
    scritta("GIOCA", 1280, 118, 82, M["acc"], .24, .07, bordo=.014, spazio=1.05); scritta("SCEGLI LA MODALITÀ", 1280, 176, 14, mat(lin(255, 176, 70), luce=.95), .20, .003, PIA)
    CI = (.05, .52, 1); W, H = 516, 288
    def due():
        a = gruppo("blu", W, H, 400, 118, 30, (.06, .26, 1.0), 3, fascio=(.2, .2)); b = gruppo("rosso", W, H, 400, W - 118, 30, (1, .07, .04), 8, fascio=(.8, .2)); h, w = a.shape[:2]; Yy, Xx = np.mgrid[0:h, 0:w]; s = (Xx - w / 2 + (Yy - h / 2) * .42) / 4; k = np.clip(s * .5 + .5, 0, 1)[..., None]; li = np.exp(-(s / 2) ** 2)[..., None]; return 1 - (1 - a * (1 - k) - b * k) * (1 - li * np.array([1, .8, .6]))
    voci = ((742, 206, "DEATHMATCH", "Cinque contro cinque", due, AMB, True), (1302, 206, "SOPRAVVIVENZA ZOMBIE", "Dieci orde, una via di fuga", lambda: gruppo("orda", W, H, 350, W / 2 + 6, 12, (.22, .62, .12), 6, fascio=(.5, .25)), VER, False), (742, 552, "COOPERATIVA", "In due nella stessa squadra", lambda: gruppo("coppia", W, H, 430, W / 2 + 70, 18, (.05, .38, .55), 12, fascio=(.6, .25)), CI, False), (1302, 552, "INCURSIONE", "Una porta da sfondare", lambda: gruppo("fila", W, H, 370, W / 2, 34, (1, .30, .05), 15, fascio=(.95, .35)), (1, .25, .03), False))
    for x, y, t, s, f, col, acc in voci:
        y += 4; hh = H + 20; R(x - 8, y - 8, W + 16, hh + 16, .12, M["buio"], .24, .02); i = f(); hy = i.shape[0]; v = np.linspace(0, 1, hy)[:, None, None]; i = i * (1 - np.clip((v - .52) / .35, 0, 1) * .88); vetrina(img(i * (1 if acc else .62)), x, y, W, hh, .27, 1.2); cornice(x + 8, y + 8, W - 16, hh - 16, 10, .14, M["telaio"], .40)
        if acc:
            lu = mat(col, luce=.92); [R(*q, .05, lu, .40, .008) for q in ((x - 7, y - 7, W + 14, 5), (x - 7, y + hh + 2, W + 14, 5), (x - 7, y - 2, 5, hh + 4), (x + W + 2, y - 2, 5, hh + 4))]; punto(x + W / 2, y + hh + 16, .9, col, 12, .4); punto(x + W / 2, y - 16, .9, col, 8, .4)
        for a in (x + 3, x + W - 3): [bullone(a, b, 6, M["ferro"], .40) for b in (y + 3, y + hh - 3)]
        R(x + 26, y + hh - 90, 5, 58, .03, mat(col, luce=1.0), .31, .004); scritta(t, x + 44, y + hh - 72, 27, M["crema"], .32, .02, a="LEFT", largo=W - 120, bordo=.003); scritta(s, x + 44, y + hh - 39, 13, M["grigia"], .31, .002, PIA, "LEFT")
        sx = x + W - 44; sy = y + hh - 56; anello(.17, .035, M["ferro"], (X(sx), -.34, Z(sy)), (90, 0, 0)); cil(.14, .05, mat(col, luce=1.0) if acc else mat((.05, .012, .008), 0, .15), (X(sx), -.33, Z(sy)), (90, 0, 0))
    indietro(782, 906, 250, 62, AMB); strisce(1060, 930, 758, 20, .18)
