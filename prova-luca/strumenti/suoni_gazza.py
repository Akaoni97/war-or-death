"""La voce della GAZZA, la pistola d'oro nascosta: il colpo grosso del TASSO tirato un poco su, con l'otturatore dorato che tintinna. Nessuna registrazione nuova: parte dai file gia in audio/armi/.
Uso, da prova-luca/:  python strumenti/suoni_gazza.py      serve ffmpeg"""
import subprocess, numpy as np
D = "audio/armi/"; SR = 44100
def leggi(n): return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", D + n + ".ogg", "-f", "f32le", "-ac", "1", "-ar", str(SR), "-"], capture_output=True, check=True).stdout, np.float32).astype(float)
def scrivi(n, x): subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "1", "-ar", str(SR), "-i", "-", "-c:a", "libvorbis", "-b:a", "96k", D + n + ".ogg"], input=x.astype(np.float32).tobytes(), check=True)
def tono(x, k): return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)
def tintinna(n, quando, forte, giro=0):
    t = np.arange(n) / SR - quando; su = t > 0; y = np.zeros(n)
    for f, a, d in ((2637, 1, .11), (4186 + 40 * giro, .7, .08), (6271, .45, .05), (8820, .25, .03)): y[su] += a * np.sin(2 * np.pi * f * t[su]) * np.exp(-t[su] / d)
    return y * forte * np.clip(t / .002, 0, 1)
def sfuma(x, ms=25): k = int(SR * ms / 1000); x = x.copy(); x[-k:] *= np.linspace(1, 0, k); return x
def tetto(x, p): return x * p / max(1e-6, np.abs(x).max())
for i in (1, 2):
    a = leggi(f"sparo_tasso_{i}"); x = tono(a, 1.07); x = np.concatenate([x, np.zeros(int(.12 * SR))]); scrivi(f"sparo_gazza_{i}", sfuma(tetto(x + tintinna(len(x), .055, .10 * np.abs(a).max(), i), np.abs(a).max())))
    b = leggi(f"bossoli_tasso_{i}"); scrivi(f"bossoli_gazza_{i}", sfuma(tono(b, 1.12)))
a = leggi("sparo_tasso_lontano"); scrivi("sparo_gazza_lontano", sfuma(tono(a, 1.05)))
for l in ("capannone", "uffici", "sala", "strada", "monte"): scrivi("coda_gazza_" + l, sfuma(tono(leggi("coda_tasso_" + l), 1.05)))
r = leggi("ricarica_tasso"); scrivi("ricarica_gazza", sfuma(r + tintinna(len(r), len(r) / SR * .82, .06 * np.abs(r).max())))
