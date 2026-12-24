"""Ritratti degli operatori per i riquadri di partita: stessi modelli del gioco, resi con Blender come le carte.
Alla fine schiarisce e salva in operatori/ritratti. Uso, da prova-luca: python strumenti/ritratti.py CARTELLA_POSE CARTELLA_USCITA [nomi] [campioni]   (pose: NOME.bin da posa_per_carta.gd)"""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
POSE, USCITA = sys.argv[1:3]; SCELTI = sys.argv[3].split(",") if len(sys.argv) > 3 and sys.argv[3] else []; C = sys.argv[4] if len(sys.argv) > 4 else "64"
sys.argv = ["", USCITA, "", C]
import bpy, carte_arte as A
ROSSI = [(.41, .305, .26), (.31, .215, .185), (.51, .41, .345), (.22, .15, .135)]; BLU = [(.30, .345, .40), (.22, .26, .315), (.40, .44, .48), (.155, .185, .23)]   # come in mappa.gd
SQUADRE = {"blu": ((.01, .11, .89), BLU, A.DIF), "rosso": ((.82, .015, .007), ROSSI, (1, .16, .06))}
GIRO = {"assalto": 28, "medico": 20, "pesante": 24, "cecchino": 30, "genio": 22, "esploratore": 24}
for nome in GIRO:
    for sq, (col, mim, tinta) in SQUADRE.items():
        n = nome + "_" + sq
        if SCELTI and n not in SCELTI: continue
        A.pulisci(); r = bpy.context.scene.render; r.resolution_x, r.resolution_y = 304, 436
        o, alto = A.operatore(os.path.join(POSE, nome + ".bin"), col, mim); o.scale = (2.3 / alto,) * 3; o.rotation_euler = (0, 0, math.radians(GIRO[nome]))
        A.scena(tinta, (0, 0, 1.97), (0, -7.2, 2.0), 265, 9.0, suolo=False, chiave=2.1, seme=4, fuoco=(0, -.05, 2.0))
        r.filepath = os.path.join(USCITA, n + ".png"); bpy.ops.render.render(write_still=True); print("FATTO", n, flush=True)
def finisci():
    from PIL import Image
    for nome in GIRO:
        for sq in SQUADRE:
            f = os.path.join(USCITA, f"{nome}_{sq}.png")
            if os.path.exists(f): Image.open(f).convert("RGB").point([min(255, round(262 * (i / 255) ** .72)) for i in range(256)] * 3).save(f"operatori/ritratti/{nome}_{sq}.jpg", quality=92)
finisci()
