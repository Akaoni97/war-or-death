"""I ritratti scattati senza scheda video (OpenGL di riserva) vengono piu bui degli altri: qui prendono la luce di quello dell'Assalto della stessa squadra.
Uso: python ritratti_luce.py CARTELLA_RITRATTI CARTELLA_ORIGINALI nome [nome ...]"""
import sys
import numpy as np
from PIL import Image
su, da = sys.argv[1:3]
for nome in sys.argv[3:]:
    for s in ("blu", "rosso"):
        a = np.asarray(Image.open(f"{da}/{nome}_{s}.jpg").convert("RGB"), float); r = np.asarray(Image.open(f"{su}/assalto_{s}.jpg").convert("RGB"), float)
        w = np.array([.299, .587, .114]); la, lr = a @ w, r @ w; q = np.linspace(0, 100, 101)
        nuova = np.interp(la, np.maximum.accumulate(np.percentile(la, q) + q * 1e-4), np.percentile(lr, q))   # stessa distribuzione di luce
        fondo = r[4:40, 60:100].reshape(-1, 3).mean(0); buio = np.clip(1 - la / 26, 0, 1)[..., None]
        k = np.clip((nuova + 4) / (la + 4), 1, 2.6)[..., None]; o = a * k; o = o * (1 - buio) + np.maximum(o, fondo) * buio
        Image.fromarray(np.clip(o, 0, 255).astype("uint8")).save(f"{su}/{nome}_{s}.jpg", quality=92)
