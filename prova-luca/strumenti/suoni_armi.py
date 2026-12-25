"""Spari, code d'ambiente e spari lontani: solo registrazioni di armi vere (fonti e licenze in docs/CREDITI-AUDIO.md).
Uso: python suoni_armi.py FONTI USCITA [armi, oppure altri suoni, separati da virgola]   (serve ffmpeg con libvorbis)
FONTI/ffsl = The Free Firearm Sound Library estratta; FONTI/fs/N/N.ogg = suono N di freesound.
Un'arma registrata da vicino e uno schiocco di 10 millesimi: qui la coda vera, che c'e ma e bassissima, viene alzata fino a una curva scelta (modella)."""
import sys, os, subprocess, numpy as np
from concurrent.futures import ProcessPoolExecutor
from scipy.signal import butter, sosfiltfilt, sosfilt, fftconvolve, resample_poly, lfilter
R = 44100
def n(s): return int(round(s * R))
def db(x): return 10 ** (x / 20)

# --- leggere e ripulire
def leggi(f, da=0.0, dura=None, canale=None):
    a = ["ffmpeg", "-v", "error"] + (["-ss", "%.4f" % da] if da > 0 else []) + (["-t", "%.4f" % dura] if dura else []) + ["-i", f]
    if canale is None: a += ["-ac", "1"]
    else: a += ["-af", "pan=mono|c0=c%d" % canale]   # un microfono solo: sommare i due lati cancella le alte
    x = np.frombuffer(subprocess.run(a + ["-ar", str(R), "-f", "f32le", "-"], capture_output=True, check=True).stdout, "<f4").astype(float)
    assert len(x) > 100, f; return x
def filtra(x, da=None, a=None, ordine=2):
    if da and a: return sosfiltfilt(butter(ordine, [da, a], "band", fs=R, output="sos"), x)
    return sosfiltfilt(butter(ordine, da or a, "high" if da else "low", fs=R, output="sos"), x)
def passa(x, da=None, a=None, ordine=2): return sosfilt(butter(ordine, da or a, "high" if da else "low", fs=R, output="sos"), x)   # senza preavviso prima del colpo
def campana(x, f, guadagno, q=.9):
    A = db(guadagno / 2); w = 2 * np.pi * f / R; al = np.sin(w) / (2 * q); b = np.array([1 + al * A, -2 * np.cos(w), 1 - al * A]); a = np.array([1 + al / A, -2 * np.cos(w), 1 - al / A]); return lfilter(b / a[0], a / a[0], x)
def colpo(f, t, dura, canale=0, anticipo=.0012):
    """Taglia dal file il colpo che parte intorno a t, allineato all'attacco."""
    x = leggi(f, max(0, t - .06), dura + .16, canale); z = np.abs(x[:n(.16)]); i = int(np.argmax(z > z.max() * .22)); x = x[max(0, i - n(anticipo)):][:n(dura)].copy()
    k = n(.0006); x[:k] *= np.linspace(0, 1, k); return x / np.abs(x).max()
def intona(x, quanto):
    """quanto < 1: piu grave e piu lungo, come un calibro piu grosso."""
    if abs(quanto - 1) < .004: return x
    p = int(round(1000 / quanto)); return resample_poly(x, p, 1000)
def livello(x, ms):
    k = max(1, n(ms / 1000)); w = np.hanning(k * 2 + 1); w /= w.sum(); return np.sqrt(np.maximum(np.convolve(x * x, w, "same"), 1e-14))
def modella(x, curva, tetto=40.0):
    """Porta l'inviluppo sulla curva {millesimi: dB}. I transitori piu corti di 2 ms restano quelli della registrazione."""
    y = filtra(x, 28); e = 20 * np.log10(livello(y, 2.2) + 1e-7); T = np.maximum(np.arange(len(y)) / R * 1000, .5); p = sorted(curva.items())
    voluto = np.interp(np.log(T), np.log([a for a, _ in p]), [b for _, b in p]); g = np.clip(voluto - e, -30, tetto); k = n(.003); g = np.convolve(np.r_[np.full(k, g[0]), g, np.full(k, g[-1])], np.ones(2 * k + 1) / (2 * k + 1), "valid"); return y * db(g)
def taglia(x): return x / (1 + np.abs(x) ** 3) ** (1 / 3)   # morbido: passa intero sotto meta scala, non supera mai 1
def forza(x, s=.25): return 20 * np.log10(np.sqrt((x[:n(s)] ** 2).mean()) + 1e-9)
def tocchi(x):
    """Quanto sono forti i momenti forti di una ricarica (dB), ovunque cadano."""
    k = n(.05); return 20 * np.log10(np.percentile([np.sqrt((x[i:i + k] ** 2).mean()) for i in range(0, max(1, len(x) - k), k // 4)], 92) + 1e-9)
def spingi(x, voluta, tetto, forza=forza):
    """Alza il colpo contro il limite finche nei primi 250 ms ha la forza voluta (dB): e questo che fa sentire la botta, non il picco."""
    x = picco(x, 0); a, b = -6.0, 26.0
    for _ in range(22):
        m = (a + b) / 2
        if forza(taglia(x * db(m)) * db(tetto)) < voluta: a = m
        else: b = m
    return taglia(x * db(a)) * db(tetto), a
def lungo(x, k): return np.r_[x, np.zeros(max(0, k - len(x)))][:k]
def somma(*pezzi):
    """pezzi: (secondo d'inizio, suono, dB)"""
    y = np.zeros(max(n(q) + len(x) for q, x, _ in pezzi))
    for q, x, d in pezzi: y[n(q):n(q) + len(x)] += x * db(d)
    return y
def sfuma(x, dura): k = n(dura); x = x.copy(); x[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2; return x
def picco(x, d): return x / (np.abs(x).max() + 1e-12) * db(d)

# --- le armi. vicino/mezzo: file e istanti dei colpi; tono: calibro; curva: quanto dura la botta; petto: colpo basso; schiocco: alte del colpo
L = "ffsl/Prepared SFX Library/"
ARMI = {
    # AR-15 5.56: secca, davanti, tanta aria sulle medie
    "assalto": dict(vicino=(L + "AR-15/D_32P.wav", [.703, 5.647]), mezzo=(L + "AR-15/D_24P.wav", [.548, 3.909]), varianti=4, dura=.42, tono=1.05, curva={.5: -3, 4: -4, 15: -5, 40: -7, 80: -11, 150: -19, 260: -30, 420: -46}, petto=(-13, 118, .07), eq=[(110, -3.0), (330, -3.0), (2700, 6.0), (6500, 4.0)], ferro=(263513, [4.23, 3.45], .16, 1.1, .046, -15), forza=-13.0, tetto=-1.5),
    # Carl Gustaf m/45 9 mm: mitra leggero, ferraglia che si sente, poco basso
    "medico": dict(vicino=(L + "Carl Gustav M45/G_31P.wav", [.310, 3.501, 6.727]), mezzo=(L + "Carl Gustav M45/G_20P.wav", [.347, 2.259, 5.266]), varianti=4, dura=.30, tono=1.16, curva={.5: -3, 4: -4.5, 15: -6.5, 40: -9.5, 80: -15, 150: -25, 340: -48}, petto=(-24, 150, .05), eq=[(120, -8.0), (260, -4.0), (1250, 6.5), (7500, -5.0)], ferro=(427599, [4.22, 3.39], .16, 1.25, .042, -11), forza=-16.0, tetto=-3.0),
    # AK-47 7,62x39: abbaia, piu grave e piu ruvida dell'AR
    "genio": dict(vicino=(L + "AK-47/C_28P.wav", [.611, 3.257, 6.020, 9.156]), mezzo=(L + "AK-47/C_31P.wav", [.338, 4.401]), varianti=4, dura=.46, tono=.86, curva={.5: -3, 4: -3.5, 15: -4.5, 40: -6, 80: -10.5, 150: -18, 260: -29, 460: -46}, petto=(-6, 78, .12), eq=[(115, 3.0), (620, 7.0), (2300, -5.0), (6000, -7.0)], ferro=(543597, [.47, .13], .20, .92, .050, -13), forza=-12.5, tetto=-1.2),
    # Savage .300 Blackout: colpo tondo e pieno, da tiratore
    "esploratore": dict(vicino=(L + "Savage 10 .300 Blackout/T_27P.wav", [.950, 4.968]), mezzo=(L + "Savage 10 .300 Blackout/T_17P.wav", [.861, 4.254]), varianti=4, dura=.52, tono=.97, curva={.5: -2, 4: -3.5, 15: -6, 40: -7.5, 80: -10, 150: -17, 300: -29, 520: -46}, petto=(-9, 150, .09), eq=[(200, 6.0), (850, -8.0), (1900, -6.0), (7500, 5.0)], forza=-13.5, tetto=-1.5),
    # M249 a nastro (freesound 568010) con sopra il .30-06 da vicino: la mitragliatrice pesante
    "pesante": dict(vicino=(L + "1917/B_24P.wav", [1.308, 6.731]), mezzo=("fs/568010/568010.ogg", None), varianti=5, dura=.44, tono=.88, curva={.5: -2.5, 4: -3, 15: -4, 40: -5.5, 80: -10, 150: -18, 260: -28, 440: -45}, petto=(-3, 62, .11), eq=[(90, 3.0), (430, 4.0), (1500, -2.0), (3300, 3.0)], ferro=(234520, [.60, 1.70, 5.30, 6.03, 6.67], .20, .86, .004, -5), forza=-12.0, tetto=-1.0),
    # Tikka T3 .30-06: lo schiocco e poi il tuono
    "cecchino": dict(vicino=(L + "Tikka/W_29P.wav", [.577, 5.664]), mezzo=(L + "Tikka/W_24P.wav", [.754, 5.377]), varianti=3, dura=1.10, tono=.97, curva={.5: -1.5, 4: -2.5, 15: -3.5, 40: -4.5, 90: -7, 180: -12, 350: -19, 650: -29, 1100: -48}, petto=(-5, 54, .30), eq=[(62, 4.0), (330, -4.0), (1000, -2.0), (4600, 7.0)], forza=-10.5, tetto=-.8),
    # arma speciale: calibro 12 Nova rallentata piu .30-06, un cannone portatile
    "speciale": dict(vicino=(L + "Nova/O_21P.wav", [.431, 3.465]), mezzo=(L + "1917/B_16P.wav", [.606, 5.971]), varianti=3, dura=1.25, tono=.66, curva={.5: -1, 4: -2, 15: -2.5, 40: -3.5, 90: -5.5, 180: -10, 350: -17, 700: -27, 1250: -48}, petto=(1, 41, .42), eq=[(50, 4.0), (240, 5.0), (1400, -4.0), (5000, -4.0)], forza=-9.5, tetto=-.7),

    # --- il roster (v0.71, carte/armeria.gd). I marchi qui dentro dicono solo che arma e stata registrata: nel gioco nessuna li porta
    # 9 mm: schiocco secco e corto, il carrello subito dietro
    "grillo": dict(vicino=(L + "Walther PPQ/X_39P.wav", [1.406, 6.444, 10.660]), mezzo=(L + "Walther PPQ/X_31P.wav", [1.085, 5.242]), varianti=3, dura=.30, tono=1.04, curva={.5: -2.5, 4: -4.5, 15: -7.5, 40: -12, 80: -18, 150: -28, 300: -48}, petto=(-16, 128, .06), eq=[(180, -2.0), (1500, 4.0), (4800, 5.0)], ferro=(674569, [3.50], .20, 1.20, .040, -15), forza=-16.0, tetto=-3.0),
    # .22 chiusa in un silenziatore: uno sbuffo, e soprattutto il carrello
    "civetta": dict(vicino=(L + "Ruger Mark III/R_35P.wav", [.481, 4.482]), mezzo=(L + "Ruger Mark III/R_30P.wav", [.457, 3.875]), varianti=3, dura=.24, tono=.86, curva={.5: -5, 4: -4, 15: -7, 40: -13, 80: -21, 240: -48}, petto=(-9, 118, .04), eq=[(420, 4.0)], muto=(1500, -10), ferro=(854499, [2.535], .15, 1.15, .022, -7), forza=-23.5, tetto=-6.0),
    # .45: palla lenta, un pugno tondo invece di uno schiocco
    "tasso": dict(vicino=(L + "1911/A_42P.wav", [.941, 5.001]), mezzo=(L + "1911/A_34P.wav", [1.542, 6.655]), varianti=3, dura=.42, tono=.90, curva={.5: -2.5, 4: -3.5, 15: -5.5, 40: -8.5, 80: -13, 150: -21, 260: -32, 420: -47}, petto=(-4, 86, .12), eq=[(120, 4.0), (440, 5.0), (2600, -5.0), (6500, -6.0)], ferro=(442560, [1.195], .26, 1.0, .055, -14), forza=-13.5, tetto=-1.8),
    # revolver: niente meccanica, solo la botta e la coda lunga
    "cinghiale": dict(vicino=(L + "Smith & Wesson 642/V_27P.wav", [.805, 6.218]), mezzo=(L + "Model 1894/L_17P.wav", [.595, 4.361]), varianti=3, dura=.80, tono=.88, curva={.5: -1.5, 4: -2.5, 15: -4, 40: -6, 90: -9, 180: -15, 350: -25, 800: -48}, petto=(-2, 66, .20), eq=[(80, 2.0), (420, 2.0), (1900, 6.0), (5200, 4.0)], forza=-11.2, tetto=-.9),
    # .380 a raffica: una cerniera che si chiude
    "raganella": dict(vicino=(L + "Bersa/F_47P.wav", [.334, 4.409]), mezzo=(L + "Bersa/F_41P.wav", [.438, 4.807]), varianti=3, dura=.20, tono=1.12, curva={.5: -3, 4: -5, 15: -8, 40: -13, 80: -21, 200: -46}, petto=(-18, 140, .045), eq=[(240, -4.0), (1700, 6.0), (6000, 3.0)], ferro=(393734, [10.86], .10, 1.35, .028, -14), forza=-15.0, tetto=-2.4),
    # mitra di lamiera: sordo e pieno, l'otturatore pesante che sbatte
    "calabrone": dict(vicino=(L + "PPSh/P_30P.wav", [.968, 4.387, 8.242, 11.421, 15.090]), mezzo=(L + "Carl Gustav M45/G_20P.wav", [.347, 2.259, 5.266]), varianti=5, dura=.30, tono=.90, curva={.5: -3, 4: -4, 15: -6, 40: -9.5, 80: -15, 150: -25, 300: -47}, petto=(-11, 112, .07), eq=[(300, 3.0), (900, 4.0), (3200, -3.0), (7500, -4.0)], ferro=(677160, [3.395], .16, 1.15, .045, -12), forza=-14.5, tetto=-2.2),
    # tamburo: colpi fitti e chiari, uno sull'altro
    "locusta": dict(vicino=(L + "PPSh/P_30P.wav", [4.387, 11.421, .968, 15.090, 8.242]), mezzo=(L + "PPSh/P_16P.wav", [.291, 5.250, 9.046, 12.999]), varianti=5, dura=.22, tono=1.10, curva={.5: -3, 4: -4, 15: -6.5, 40: -11, 80: -18, 220: -46}, petto=(-12, 105, .05), eq=[(140, 2.0), (2300, 6.0), (6800, 4.0)], ferro=(628693, [2.12], .12, 1.30, .030, -13), forza=-14.0, tetto=-1.9),
    # .300 dentro una canna tutta silenziatore: colpi di pugno in un cuscino, e la meccanica
    "falena": dict(vicino=(L + "Savage 10 .300 Blackout/T_27P.wav", [.950, 4.968]), mezzo=(L + "Savage 10 .300 Blackout/T_17P.wav", [.861, 4.254]), varianti=4, dura=.26, tono=.80, curva={.5: -5, 4: -3.5, 15: -6, 40: -11, 80: -19, 260: -48}, petto=(-4, 96, .05), eq=[(300, 4.0)], muto=(1150, -8), ferro=(815879, [1.655], .15, 1.25, .020, -8), forza=-21.0, tetto=-5.0),
    # bullpup 5.56: la canna corta tossisce, piu basso e piu largo del Mastino
    "volpe": dict(vicino=(L + "AR-15/D_32P.wav", [5.647, .703]), mezzo=(L + "SKS/U_19P.wav", [2.614, 8.016, 12.786]), varianti=4, dura=.36, tono=.90, curva={.5: -2.5, 4: -3, 15: -4.5, 40: -7.5, 80: -13, 150: -22, 360: -47}, petto=(-7, 98, .08), eq=[(160, 2.0), (820, 5.0), (3300, 5.0), (6400, 2.0)], ferro=(725397, [4.84], .18, 1.20, .040, -15), forza=-12.8, tetto=-1.4),
    # fucile da battaglia: calibro pieno, il colpo rotola
    "muflone": dict(vicino=(L + "Arisaka/E_25P.wav", [.523, 4.030]), mezzo=(L + "SKS/U_19P.wav", [2.614, 8.016, 12.786]), varianti=4, dura=.62, tono=.95, curva={.5: -2, 4: -3, 15: -4.5, 40: -6.5, 80: -10, 150: -16, 300: -27, 620: -47}, petto=(-4, 70, .16), eq=[(95, 3.0), (520, 3.0), (1600, 3.0), (4800, 4.0)], ferro=(675008, [2.50], .22, .95, .055, -16), forza=-11.5, tetto=-1.0),
    # calibro 12 a pompa: la botta larga dei pallini, poi clac-clac
    "istrice": dict(vicino=(L + "Model 12/K_22P.wav", [.842, 7.445]), mezzo=(L + "Mossberg/N_26P.wav", [.786, 4.574, 7.947]), varianti=3, dura=.80, tono=1.04, curva={.5: -1.5, 4: -2.5, 15: -3.5, 40: -5.5, 90: -10, 180: -17, 350: -28, 800: -48}, petto=(-4, 66, .17), eq=[(70, 2.0), (520, 3.0), (1300, 3.0), (4200, 6.0)], forza=-10.5, tetto=-.8, dopo=[(.275, 755495, 1.34, .22, -9, .95), (.435, 755495, 1.57, .50, -7, .95)]),
    # doppietta mozza: due canne quasi insieme, la piu grossa di tutte
    "talpa": dict(vicino=(L + "Mossberg/N_30P.wav", [1.696, 4.961]), mezzo=(L + "Nova/O_17P.wav", [.693, 3.708]), varianti=3, dura=.90, tono=.76, curva={.5: -1, 4: -2, 15: -3, 40: -4, 90: -7, 180: -12, 350: -21, 900: -47}, petto=(2, 46, .30), eq=[(56, 4.0), (230, 5.0), (900, -3.0), (3000, 0.0)], forza=-10.0, tetto=-.7),
    # calibro 12 automatico: piu secco, con l'otturatore che torna
    "bufalo": dict(vicino=(L + "Nova/O_21P.wav", [.431, 3.465]), mezzo=(L + "Model 12/K_17P.wav", [.907, 7.057]), varianti=4, dura=.60, tono=1.0, curva={.5: -1.5, 4: -2.5, 15: -4, 40: -6.5, 90: -11, 180: -19, 350: -30, 600: -47}, petto=(-3, 64, .15), eq=[(85, 2.0), (700, 4.0), (2500, 3.0)], ferro=(386777, [1.705], .18, .90, .080, -14), forza=-11.0, tetto=-.9),
    # .30-30 da caccia: schiocco pulito, meno tuono dell'Airone
    "gheppio": dict(vicino=(L + "Marlin 336/I_22P.wav", [.740, 7.003]), mezzo=(L + "Model 1894/L_17P.wav", [.595, 4.361]), varianti=4, dura=.70, tono=1.03, curva={.5: -2, 4: -3, 15: -4.5, 40: -6.5, 90: -10, 180: -17, 350: -27, 700: -47}, petto=(-7, 72, .17), eq=[(180, -2.0), (1300, 4.0), (5200, 6.0)], ferro=(460855, [2.10], .20, 1.10, .060, -16), forza=-12.0, tetto=-1.1),
    # calibro da blindati: il colpo piu lungo e piu basso che si porta in spalla
    "nibbio": dict(vicino=(L + "Mosin Nagant/M_21P.wav", [1.033, 5.019, 9.155]), mezzo=(L + "Arisaka/E_18P.wav", [.359, 4.486]), varianti=3, dura=1.50, tono=.72, curva={.5: -1, 4: -2, 15: -2.5, 40: -3.5, 90: -5.5, 180: -9, 350: -16, 700: -26, 1500: -48}, petto=(1, 40, .45), eq=[(48, 4.0), (230, 3.0), (1500, 2.0), (4200, 4.0)], forza=-9.3, tetto=-.7),
    # 7,62 a raffica lunga: meno ferraglia dell'Orso, piu gola
    "molosso": dict(vicino=(L + "SKS/U_14P.wav", [3.577, 6.755, 10.210, 13.291, 16.777]), mezzo=(L + "AK-47/C_31P.wav", [.338, 4.401]), varianti=5, dura=.44, tono=.84, curva={.5: -2.5, 4: -3, 15: -4, 40: -6, 80: -10.5, 150: -18, 440: -46}, petto=(-3, 66, .12), eq=[(95, 3.0), (380, 5.0), (1700, -3.0), (3600, 4.0)], ferro=(675008, [.47], .20, .85, .040, -13), forza=-12.0, tetto=-1.0),
}
# --- gli ambienti: impulsi registrati in posti veri. (file, secondi di coda, passa-basso, quanto forte sotto la botta)
ECHI = {"capannone": ("fs/732457/732457.ogg", 2.1, 5200, -9.5), "uffici": ("fs/252847/252847.ogg", .75, 7500, -9.0), "sala": ("fs/732027/732027.ogg", 1.5, 6500, -10.0), "strada": ("fs/816877/816877.ogg", 1.9, 6000, -11.5), "monte": ("fs/463607/463607.ogg", 3.0, 4200, -11.0)}

def petto(f, dura):
    """Il basso di un .30-06 vero, stretto intorno a f: da il peso."""
    x = colpo(L_FONTI(L + "Tikka/W_29P.wav"), .577, .9); x = filtra(x, 34, 190, 2); x = intona(x, f / 62.0); T = np.arange(len(x)) / R; return picco(x * np.exp(-T / dura * 2.2), 0)
def L_FONTI(f): return os.path.join(FONTI, f)
def raffica_m249():
    """Ultimo colpo di ogni raffica: e l'unico con la sua coda intera."""
    x = leggi(L_FONTI("fs/568010/568010.ogg")); k = n(.01); e = 20 * np.log10(np.sqrt((x[:len(x) // k * k].reshape(-1, k) ** 2).mean(1)) + 1e-6); p = e.max(); o = []
    for i in range(3, len(e) - 1):
        if e[i] > p - 9 and e[i] - e[max(0, i - 3):i].min() > 5 and (not o or i - o[-1] > 4): o.append(i)
    u = [a for a, b in zip(o, o[1:] + [10 ** 9]) if b - a > 45]; return x, [i * .01 for i in u]
def zittisci(y, muto, i, k):
    """Il silenziatore: via le alte e, al loro posto, il gas che esce piano. Il soffio e aria compressa vera."""
    taglio, quanto = muto; x = leggi(ferro(466311), 3.97, .5); q = np.abs(x[:n(.12)]); x = lungo(x[max(0, int(np.argmax(q > q.max() * .25)) - 60):], k); x = modella(x, {.5: -9, 3: -3, 12: -4, 35: -11, 80: -24, 200: -50}, 34)
    return somma((0, picco(passa(passa(y, a=taglio), a=taglio * 1.6), 0), 0), (.001, picco(filtra(intona(x, [1, .93, 1.06, .97][i % 4])[:k], 700, 5200), 0), quanto))
def variante(nome, i, solo=True):
    a = ARMI[nome]; f, ist = a["vicino"]; D = a["dura"] / a["tono"] + .1; rg = np.random.default_rng(100 + i * 7 + len(nome))
    # le registrazioni sono poche: ogni variante prende un altro colpo, un altro microfono e un filo di tono diverso
    t = ist[i % len(ist)]; v = colpo(L_FONTI(f), t, D, (i // len(ist)) % 2); v = intona(v, a["tono"] * (1 + [0, .018, -.022, .035, -.012][i % 5]))
    fm, im = a["mezzo"]
    if im is None: x, u = raffica_m249(); j = u[(i * 2 + 1) % len(u)]; z = x[n(max(0, j - .03)):n(j + D)]; q = np.abs(z[:n(.07)]); z = z[max(0, int(np.argmax(q > q.max() * .3)) - 40):]; m = picco(filtra(z, 60), 0)
    else: m = intona(colpo(L_FONTI(fm), im[i % len(im)], D, i % 2), a["tono"])
    k = n(a["dura"]); v = modella(lungo(v, k), a["curva"]); m = modella(lungo(m, k), {q: d - (4 if q < 15 else 0) for q, d in a["curva"].items()})
    d, fr, du = a["petto"]; y = somma((0, v, 0), (.0004, m, -1.0 if im is None else -5.0)); y = lungo(y, k)
    for fq, gu in a["eq"]: y = campana(y, fq, gu)
    if "ferro" in a:   # l'otturatore che va e viene, che da vicino si sente
        f, ti, quanto, tonoq, dopo, df = a["ferro"]; y = zittisci(y, a["muto"], i, k) if "muto" in a else y; q = intona(picco(filtra(leggi(ferro(f), ti[i % len(ti)], quanto), 300), 0), tonoq); y = lungo(somma((0, picco(y, 0), 0), (dopo, sfuma(q, .05), df)), k)
    y = picco(y, 0) + lungo(petto(fr, du), k) * db(d); y = passa(y, da=30); y, sp = spingi(y, a["forza"], a["tetto"])
    if DETTO: print("   %s_%d spinta %.1f dB, forza %.1f" % (nome, i + 1, sp, forza(y)))
    y = sfuma(y, min(.12, a["dura"] * .3))
    if solo: return y
    # cio che fanno le mani dopo il colpo (la pompa): solo da vicino, ne nell'eco ne da lontano
    return somma((0, y, 0), *[(q + [0, .006, -.005][i % 3], sfuma(picco(intona(filtra(leggi(ferro(f), da, quanto), 160), tono), 0), .08), d) for q, f, da, quanto, d, tono in a.get("dopo", [])])
def eco(nome, quale):
    f, dura, alto, sotto = ECHI[quale]; h = leggi(L_FONTI(f)); q = np.abs(h); i = int(np.argmax(q > q.max() * .2)); h = h[i:][:n(dura)].copy(); h[:n(.004)] *= np.linspace(0, 1, n(.004)); h = filtra(h, 70)
    # negli impulsi all'aperto la coda e bassissima: la si alza, se no non si sente che si e in montagna
    if quale in ("strada", "monte"): e = 20 * np.log10(livello(h, 25) + 1e-7); T = np.arange(len(h)) / R; voluto = np.interp(T, [0, .05, .3, .9, dura], [-20, -20, -25, -36, -62] if quale == "monte" else [-18, -18, -26, -42, -64]); h = h * db(np.clip(voluto - e, -20, 30))
    s = variante(nome, 0); y = fftconvolve(s, h)[:n(dura)]; y = passa(y, a=alto); y[:n(.012)] *= np.linspace(0, 1, n(.012)) ** 2; y *= db(ARMI[nome]["forza"] + sotto - forza(y, .4)); return sfuma(y / max(1, np.abs(y).max() / .7), dura * .35)
def raffica(nome, i):
    """La raffica intera: a colpi separati il ritmo dipenderebbe dai fotogrammi del PC, e una mitragliatrice zoppa si sente subito."""
    q, passo = BOSSOLI[nome][:2]; rg = np.random.default_rng(40 + i); a = ARMI[nome]
    y = somma(*[(j * passo + (rg.uniform(-.003, .003) if j else 0), variante(nome, (i + j) % a["varianti"]), -rg.uniform(.3, 1.4) if j else 0) for j in range(q)])
    return spingi(y, a["forza"] + 1.0, a["tetto"])[0]
def lontano(nome, tanti=False):
    """Chi spara dal buio o da lontano: la stessa arma, senza le alte e con la coda davanti."""
    s = raffica(nome, 1) if tanti else variante(nome, 1 % ARMI[nome]["varianti"]); a = passa(passa(s, a=1500), a=2300); h = leggi(L_FONTI("fs/463607/463607.ogg")); q = np.abs(h); h = filtra(h[int(np.argmax(q > q.max() * .2)):][:n(1.3)], 90); e = 20 * np.log10(livello(h, 25) + 1e-7); T = np.arange(len(h)) / R; h = h * db(np.clip(np.interp(T, [0, .05, .4, 1.3], [-20, -20, -29, -58]) - e, -20, 30))
    w = passa(fftconvolve(s, h)[:n(1.3) + (len(s) if tanti else 0)], a=1300); y = somma((0, picco(a, 0), 0), (.018, picco(w, 0), -7)); y, _ = spingi(y, ARMI[nome]["forza"] - 6.5, -3.0); return sfuma(y, .4)

# --- ricariche: (quando, suono di freesound, da, quanto, dB, tono). Ogni pezzo e di un'arma vera; l'ordine e quello che fanno le mani
RICARICHE = {
    # AR-15: fuori il caricatore, dentro fino in fondo, colpo al fermo dell'otturatore
    "assalto": [(0, 263513, 2.22, .30, -2, 1), (.62, 263513, 2.83, .32, 0, 1), (1.12, 263513, 4.23, .30, -1, 1)],
    # pistola AR: caricatore piccolo e carrello leggero, tutto piu acuto e svelto
    "medico": [(0, 263513, .20, .22, -6, 1.16), (.42, 427599, 2.01, .22, -1, 1.12), (.80, 427599, 3.39, .22, -5, 1.12), (1.00, 427599, 4.22, .32, 0, 1.12)],
    # AK: caricatore che si aggancia ruotando, poi l'otturatore tirato e lasciato
    "genio": [(0, 122690, 3.46, .30, -4, 1), (.66, 851748, 0, .36, 0, .94), (1.22, 543597, .13, .34, -3, .95), (1.55, 543597, .47, .36, 0, .95)],
    # AR con caricatore di plastica preso dalla tasca: velcro, scatto, otturatore che si chiude
    "esploratore": [(0, 377551, .15, .40, -3, 1), (.46, 377551, 2.05, .28, -7, 1), (.72, 377551, 2.32, .75, 0, 1)],
    # mitragliatrice: coperchio che si apre, nastro che scorre, coperchio sbattuto, manetta tirata
    "pesante": [(0, 718445, .56, .55, -4, .92), (.52, 616996, .02, .42, -9, .72), (.80, 616996, 1.18, .50, -8, .74), (1.24, 855601, .73, .40, 0, .74), (1.24, 718445, .60, .22, -7, .70), (1.74, 855599, 0, .38, -3, .88), (2.10, 855599, .43, .42, 0, .86)],
    # fucile a otturatore: su e indietro, avanti e giu. Tra i due cade il bossolo
    "cecchino": [(0, 377550, .16, .34, -1, .94), (.50, 377550, .58, .42, 0, .94), (.02, 508747, 3.44, .16, -9, .9), (.60, 508747, 1.33, .12, -9, 1)],
    # calibro enorme: la manetta di un Barrett e un caricatore da .300
    "speciale": [(0, 855599, 0, .40, -1, .76), (.62, 855601, 0, .30, -4, .78), (.98, 855601, .73, .40, 0, .72), (1.52, 855599, .42, .44, 0, .74)],

    # --- il roster: solo registrazioni di pubblico dominio (CC0). I tempi sono quelli di operatori/ricarica.gd, prima di LENTO
    # pistole: il caricatore cade, quello nuovo va in fondo, il carrello torna avanti
    "grillo": [(0, 674569, 0, .34, -5, 1.05), (.335, 674569, 1.30, .46, 0, 1.05), (.90, 674569, 3.50, .32, 0, 1.05)],
    "civetta": [(0, 854499, .33, .36, -6, 1.1), (.44, 854499, 1.50, .30, -1, 1.1), (.945, 854499, 2.535, .20, 0, 1.1)],
    "tasso": [(0, 674743, 4.47, .32, -5, .92), (.35, 674743, 2.36, .50, 0, .92), (.90, 442560, 1.195, .36, 0, .92)],
    "raganella": [(0, 674743, 9.63, .33, -5, 1.12), (.39, 674743, 11.66, .42, 0, 1.12), (.905, 393734, 10.86, .22, 0, 1.12)],
    # revolver: tamburo fuori, estrattore, sei colpi in una volta, tamburo chiuso
    "cinghiale": [(.17, 475421, 6.10, .35, -3, .95), (.40, 675956, 1.14, .34, -6, 1), (.60, 675956, 1.86, .62, -19, 1), (.90, 177863, 1.98, .36, -3, .95), (1.11, 881371, 16.02, .34, 0, .9)],
    # mitra: caricatore fuori e dentro, otturatore tirato e lasciato
    "calabrone": [(.04, 677160, 0, .48, -5, 1), (.45, 677160, 1.78, .44, 0, 1), (1.06, 677160, 2.97, .30, -2, 1), (1.19, 677160, 3.395, .33, 0, 1)],
    "locusta": [(.10, 628693, .02, .26, -4, .82), (.44, 628693, .86, .33, 0, .82), (1.08, 628693, 1.71, .21, -2, .82), (1.24, 628693, 2.12, .20, 0, .82)],
    "falena": [(.08, 815879, .02, .35, -6, 1.12), (.55, 815879, .575, .36, 0, 1.12), (1.11, 815879, 1.345, .18, -3, 1.12), (1.26, 815879, 1.655, .21, -1, 1.12)],
    "volpe": [(.06, 725397, .18, .36, -6, 1), (.46, 725397, 2.36, .46, 0, 1), (1.04, 725397, 4.12, .30, -3, 1), (1.20, 725397, 4.84, .42, 0, 1)],
    "muflone": [(.10, 276964, .13, .35, -5, .86), (.35, 276964, 1.14, .36, -1, .86), (1.00, 675008, 2.18, .29, -3, .86), (1.23, 675008, 2.50, .36, 0, .86)],
    # a pompa: una cartuccia, un'altra, clac-clac. La doppietta: canne giu, due cartucce, canne su
    "istrice": [(.24, 508746, 12.42, .38, -3, 1), (.60, 508746, 14.38, .36, -3, .97), (.98, 755495, 1.34, .22, -1, .95), (1.14, 755495, 1.57, .50, 0, .95)],
    "talpa": [(.14, 52202, 8.25, .40, -1, .92), (.66, 620929, .05, .75, -13, 1), (.84, 52202, 10.87, .30, -2, 1), (.93, 52202, 10.87, .30, -4, .9), (1.25, 52202, 2.64, .42, 0, .92)],
    "bufalo": [(.10, 386777, .06, .22, -4, .8), (.51, 386777, .77, .36, 0, .8), (1.19, 386777, 1.525, .14, -2, .8), (1.295, 386777, 1.705, .20, 0, .8)],
    "gheppio": [(.10, 326042, 7.44, .18, -5, .95), (.52, 326042, 1.10, .45, 0, .95), (1.16, 460855, 1.58, .10, -4, .95), (1.24, 460855, 2.10, .25, 0, .95)],
    # otturatore pesante: su, indietro, avanti e giu
    "nibbio": [(.085, 263459, 1.27, .08, -6, .85), (.11, 263459, 1.47, .27, -1, .85), (.10, 855599, 0, .38, -8, .7), (.46, 263459, 1.89, .40, 0, .85), (.56, 855599, .42, .40, -5, .7)],
    "molosso": [(.10, 855601, 0, .30, -5, .9), (.46, 855601, .73, .40, 0, .9), (1.03, 675008, .13, .29, -3, .8), (1.26, 675008, .47, .28, 0, .8)],
}
ROSTER = ("grillo", "civetta", "tasso", "cinghiale", "raganella", "calabrone", "locusta", "falena", "volpe", "muflone", "istrice", "talpa", "bufalo", "gheppio", "nibbio", "molosso")
LENTO = {"civetta": 1.05, "tasso": 1.1, "raganella": .95, "locusta": 1.2, "falena": 1.05, "volpe": 1.1, "muflone": 1.15, "bufalo": 1.25, "gheppio": 1.05, "nibbio": 1.35, "molosso": 1.25}   # come in carte/armeria.gd
def ferro(i): return L_FONTI("fs/%d/%d.ogg" % (i, i))
def stanza(x, dura, d):
    """Una stanza sola per tutti i pezzi: suonano presi insieme."""
    h = leggi(ferro(252847)); h = filtra(h[int(np.argmax(np.abs(h) > np.abs(h).max() * .2)):][:n(.5)], 180, 7000); w = fftconvolve(x, h)[:len(x) + n(.25)]; w[:n(.008)] = 0; return sfuma(somma((0, x, 0), (0, picco(w, 0), d)), dura)
def ricarica(nome):
    P = []
    for q, f, da, quanto, d, tono in RICARICHE[nome]:
        x = filtra(leggi(ferro(f), max(0, da), quanto), 90 if nome in ("pesante", "speciale") else 160); x = intona(x, tono); k = n(.004); x[:k] *= np.linspace(0, 1, k); P.append((q * LENTO.get(nome, 1.0), sfuma(picco(x, 0), min(.09, len(x) / R * .4)), d))
    y = stanza(somma(*P), .2, -17)
    if nome in ROSTER: return spingi(y, {"civetta": -19.0, "falena": -19.0, "nibbio": -14.5, "molosso": -14.8}.get(nome, -15.8), -3.0, tocchi)[0]
    y, _ = spingi(y, {"pesante": -21.0, "speciale": -20.0, "cecchino": -20.5}.get(nome, -22.5), -4.0); return y

# --- bossoli: ottone vero sul cemento e sulle piastrelle. Quanti ne cadono, ogni quanto, tono (grosso = grave)
BOSSOLI = {"assalto": (3, .09, 1.0, 0), "medico": (2, .12, 1.28, -3), "genio": (3, .10, .88, 0), "esploratore": (2, .11, .96, 0), "pesante": (6, .08, .80, 2), "cecchino": (1, 0, .70, 0), "speciale": (1, 0, .46, 3),
           "grillo": (2, .15, 1.36, -5), "civetta": (2, .18, 1.60, -8), "tasso": (2, .24, 1.05, -2), "cinghiale": (1, 0, 1.10, -2), "raganella": (7, .058, 1.45, -4), "calabrone": (5, .095, 1.30, -3), "locusta": (8, .066, 1.33, -2), "falena": (4, .08, 1.02, -6), "volpe": (3, .078, 1.08, 0), "muflone": (2, .20, .78, 1),
           "istrice": (1, 0, .80, 0), "talpa": (2, .05, .78, 0), "bufalo": (2, .26, .84, 0), "gheppio": (2, .24, .82, 0), "nibbio": (1, 0, .48, 3), "molosso": (5, .095, .86, 1)}
CARTUCCE = ("istrice", "talpa", "bufalo")   # plastica col fondello, non ottone
def bossoli(nome, i):
    q, passo, tono, d = BOSSOLI[nome]; prese = [(210102, .04, .66), (210102, 2.31, .62), (210102, 4.08, .92), (210102, 5.38, .95), (318964, 4.48, .70), (318964, 6.82, .60), (318964, 8.30, .60)]; rg = np.random.default_rng(31 * i + len(nome)); P = []
    if nome in CARTUCCE: prese = [(620929, .05, .34), (620929, .21, .40), (620929, .39, .45)]
    for j in range(q):
        f, da, quanto = prese[(i * 3 + j * 2) % len(prese)]; x = filtra(leggi(ferro(f), da, quanto), 700); P.append((j * passo + (rg.random() * .05 if j else 0), sfuma(picco(intona(x, tono * (1 + .06 * (rg.random() - .5))), 0), .15), -2.5 * rg.random()))
    return picco(somma(*P), -13 + d)
def bossolo(i):
    """Un tocco solo sul cemento: lo suona la fisica quando il bossolo tocca terra (audio/suoni_materiali.gd). Va in audio/effetti."""
    x = intona(filtra(leggi(ferro(210102), [.03, 9.94, 10.44][i % 3], .23), 700, 14000), [.78, .70, .84][i % 3]); q = np.abs(x); x = x[max(0, int(np.argmax(q > q.max() * .2)) - 40):]; return sfuma(picco(x, -14), .12)
def cartuccia(i):
    """Come bossolo(), ma e plastica vuota: tocca e rotola, non tintinna."""
    x = intona(filtra(leggi(ferro(620929), [.055, .215, .47][i % 3], .17), 350, 9000), [.94, .86, 1.0][i % 3]); q = np.abs(x); x = x[max(0, int(np.argmax(q > q.max() * .2)) - 40):]; return sfuma(picco(x, -13), .10)
# --- colpi che passano vicino e rimbalzi veri (calibro 22 registrato a 30 metri)
def passaggio(i):
    c = leggi(ferro(855248)); c = picco(filtra(c, 500), 0); w = leggi(ferro(789222)); a = int(np.argmax(np.abs(w))); w = picco(filtra(w[max(0, a - n(.10)):][:n(.34)], 900, 9000), 0); k = n(.04); w[:k] *= np.linspace(0, 1, k)
    y = somma((.075, intona(c, [1, .86, 1.14][i % 3]), 0), (0, sfuma(intona(w, [1, 1.22, .84][i % 3]), .16), -5)); return sfuma(picco(y, -7), .08)
def rimbalzo(i):
    da, quanto = [(.32, .75), (1.85, .85), (2.93, .80), (3.94, .85), (5.20, .52)][i % 5]; x = leggi(ferro(148827), da + .012, quanto); x = filtra(x, 700); k = n(.012); x[:k] *= np.linspace(0, 1, k); e = 20 * np.log10(livello(x, 12) + 1e-7); T = np.arange(len(x)) / R; x = x * db(np.clip(np.interp(T, [0, .06, .3, quanto], [-22, -16, -20, -48]) - e, -20, 26)); return sfuma(picco(x, -11), .25)
# --- il fucile che si alza prima di sparare: Garand maneggiato e carabina scossa
def imbraccia(i):
    f, da, quanto = [(460850, 2.98, .42), (460850, .86, .40), (460850, 13.18, .36), (460850, 11.06, .40)][i % 4]; x = filtra(leggi(ferro(f), da, quanto), 180, 9000); k = n(.02); x[:k] *= np.linspace(0, 1, k); return stanza(sfuma(picco(x, -14), .16), .2, -34)
# --- granata: dinamite vera (Chacaltaya, 5300 metri, e Valle Sacra). In presa diretta si sente lontana: qui la si porta addosso
def granata(i):
    f, t, tono = [(251401, .06, .92), (160798, .0, .80), (251401, .06, .80)][i % 3]; D = 2.0; x = leggi(ferro(f), max(0, t - .01), D / tono + .3); q = np.abs(x[:n(.4)]); x = intona(x[max(0, int(np.argmax(q > q.max() * .22)) - 50):], tono); b = lungo(picco(x, 0), n(D))
    b = modella(b, {.5: -2, 5: -3, 20: -3.5, 60: -4.5, 130: -7, 260: -12, 480: -19, 900: -28, 1500: -39, 2000: -52}, 34); s = lungo(colpo(L_FONTI(L + "Nova/O_21P.wav"), [.431, 3.465][i % 2], .5), n(.5)); s = modella(intona(s, .8), {.5: -1, 5: -3, 20: -7, 60: -14, 160: -30, 500: -50})
    y = lungo(somma((0, b, 0), (0, s, -4)), n(D)); y = campana(campana(y, 55, 3), 1800, 3); y = picco(y, 0) + lungo(petto(38, .50), n(D)) * db(0); y = passa(y, da=26); y, _ = spingi(y, -9.0, -.6); return sfuma(y, .7)
# --- coltello: lama vera in un melone, con la stoffa che si muove prima
def coltello(i):
    x = leggi(ferro(411742)); c = filtra(x[n(.355):n(.355) + n(.22)], 70); c[:n(.003)] *= np.linspace(0, 1, n(.003)); u = filtra(x[n(1.80):n(1.80) + n(.32)], 300); u[:n(.03)] *= np.linspace(0, 1, n(.03)); v = filtra(leggi(ferro(460850), [2.98, .86][i % 2], .22), 900, 9000); v[:n(.06)] *= np.linspace(0, 1, n(.06))
    y = somma((0, sfuma(picco(v, 0), .08), -19), (.12, sfuma(picco(intona(c, [.86, .78][i % 2]), 0), .08), 0), (.12, lungo(petto(95, .07), n(.2)), -9), (.34, sfuma(picco(intona(u, [1, .9][i % 2]), 0), .12), -13)); y, _ = spingi(y, -19.0, -4.0); return y
# --- fucile lanciadardi del medico: aria compressa vera
def dardo(i):
    x = leggi(ferro(466311), 3.97, .5); q = np.abs(x[:n(.12)]); x = x[max(0, int(np.argmax(q > q.max() * .25)) - 60):]; x = filtra(modella(lungo(x, n(.34)), {.5: -2, 4: -5, 20: -8, 60: -14, 140: -25, 340: -50}, 34), 220); y = somma((0, picco(campana(x, 1500, 4), 0), 0), (.035, sfuma(picco(filtra(leggi(ferro(377551), 2.32, .2), 700), 0), .1), -12)); return picco(y, -9)

def scrivi(nome, x, q=5):
    f = os.path.join(OUT, nome + ".ogg"); subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", f], input=x.astype("<f4").tobytes(), check=True); return nome, len(x) / R, os.path.getsize(f)
def lavoro(j):
    global FONTI, OUT; FONTI, OUT = sys.argv[1:3]; cosa, nome, k = j
    if cosa == "colpo": return scrivi("sparo_%s_%d" % (nome, k + 1), variante(nome, k, False))
    if cosa == "raffica": return scrivi("raffica_%s_%d" % (nome, k + 1), raffica(nome, k))
    if cosa == "raffica lontana": return scrivi("raffica_%s_lontano" % nome, lontano(nome, True), 4)
    if cosa == "coda": return scrivi("coda_%s_%s" % (nome, k), eco(nome, k), 4)
    if cosa == "ricarica": return scrivi("ricarica_" + nome, ricarica(nome))
    if cosa == "bossoli": return scrivi("bossoli_%s_%d" % (nome, k + 1), bossoli(nome, k), 4)
    if cosa == "altro": return scrivi("%s_%d" % (nome, k + 1), {"passaggio": passaggio, "rimbalzo": rimbalzo, "imbraccia": imbraccia, "granata": granata, "coltello": coltello, "dardo": dardo, "mat_bossolo": bossolo, "mat_cartuccia": cartuccia}[nome](k), 5 if nome == "granata" else 4)
    return scrivi("sparo_%s_lontano" % nome, lontano(nome), 4)
FONTI = OUT = ""; DETTO = bool(os.environ.get("DETTO"))
if __name__ == "__main__":
    A = sys.argv[3].split(",") if len(sys.argv) > 3 else list(ARMI); J = []; ALTRO = {"passaggio": 3, "rimbalzo": 5, "imbraccia": 4, "granata": 3, "coltello": 2, "dardo": 1, "mat_bossolo": 3, "mat_cartuccia": 3}
    for a in A if A[0] in ARMI else []:
        auto = BOSSOLI[a][0] > 1   # chi spara a raffica ha 3 raffiche intere e 2 colpi singoli
        J += [("colpo", a, i) for i in range(2 if auto else ARMI[a]["varianti"])] + [("raffica", a, i) for i in range(3 if auto else 0)] + [("coda", a, q) for q in ECHI] + [("lontano", a, 0)] + ([("raffica lontana", a, 0)] if auto else []) + [("ricarica", a, 0), ("bossoli", a, 0), ("bossoli", a, 1)]
    if len(sys.argv) < 4: J += [("altro", a, i) for a, q in ALTRO.items() for i in range(q)]
    elif A[0] in ALTRO: J = [("altro", a, i) for a in A for i in range(ALTRO[a])]
    with ProcessPoolExecutor(int(os.environ.get("N", "3"))) as ex:
        t = 0
        for r in ex.map(lavoro, J): t += r[2]; print("%-28s %.2f s %6d byte" % r)
    print(len(J), "file", t // 1024, "KB")
