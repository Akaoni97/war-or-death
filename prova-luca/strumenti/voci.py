"""Le voci degli operatori (fonti e licenze in docs/CREDITI-AUDIO.md). In inglese sono persone vere registrate; in italiano sono sei voci create per il gioco
(voci_crea.py): gli originali puliti stanno in voci_it/, quindi per rifare l'italiano non serve scaricare niente.
Uso: python voci.py FONTI ../audio/voci [pezzo del nome]     taglia, pulisce e passa tutto per la stessa radio, poi scrive ../audio/battute.gd
Serve ffmpeg con libvorbis e rubberband. La tabella delle battute e in voci_battute.txt: lingua voce evento | file | da a | corpo | testo.
corpo < 1 = persona piu grossa: scende il tono, la durata quasi no. Un file di voci_it/ si prende intero (0 0)."""
import sys, os, re, subprocess, numpy as np
from concurrent.futures import ProcessPoolExecutor
from scipy.signal import butter, sosfiltfilt, stft, istft, lfilter
from scipy.ndimage import uniform_filter1d, minimum_filter1d
R = 44100; QUI = os.path.dirname(os.path.abspath(__file__)); TABELLA = os.path.join(QUI, "voci_battute.txt")
RUOLI = ["assalto", "medico", "pesante", "cecchino", "genio", "esploratore"]
def n(s): return int(round(s * R))
def db(x): return 10 ** (x / 20)
def ff(*a, dentro=None): return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", *a, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"], input=dentro, capture_output=True, check=True).stdout, "<f4").astype(float)
def leggi(f, da=0.0, dura=None): return ff(*(["-ss", "%.3f" % da] if da > 0 else []), *(["-t", "%.3f" % dura] if dura else []), "-i", f)
def filtra(x, f, tipo, ordine=2): return sosfiltfilt(butter(ordine, f, tipo, fs=R, output="sos"), x)
def campana(x, f, g, q):
    w = 2 * np.pi * f / R; a = np.sin(w) / 2 / q; A = db(g / 2); b = np.array([1 + a * A, -2 * np.cos(w), 1 - a * A]); c = np.array([1 + a / A, -2 * np.cos(w), 1 - a / A]); return lfilter(b / c[0], c / c[0], x)
def pulisci(x):
    """Abbassa il fondo della stanza: quello che c'e anche nelle pause. Di piu mangia le F e le Z."""
    k = 1024; z = np.concatenate([np.zeros(k * 2), x, np.zeros(k * 2)]); _, _, Z = stft(z, R, nperseg=k, noverlap=k * 3 // 4); A = np.abs(Z); N = np.percentile(A, 12, axis=1, keepdims=True); G = np.clip((A - 1.25 * N) / (A + 1e-12), .2, 1)
    G = uniform_filter1d(uniform_filter1d(G, 3, axis=0), 3, axis=1); _, y = istft(Z * G, R, nperseg=k, noverlap=k * 3 // 4); return y[k * 2:k * 2 + len(x)]
def comprimi(x, soglia, rap, att=.004, ril=.09):
    k = 44; e = np.sqrt(np.maximum(uniform_filter1d(x * x, 220), 1e-12))[::k]; a, r = np.exp(-k / R / att), np.exp(-k / R / ril); g = np.zeros(len(e)); s = 0.
    for i, v in enumerate(20 * np.log10(e)):
        t = min(0., -(v - soglia) * (1 - 1 / rap)); s = a * s + (1 - a) * t if t < s else r * s + (1 - r) * t; g[i] = s
    return x * db(np.interp(np.arange(len(x)), np.arange(len(e)) * k, g))
def forza(x):
    """Livello solo dove si parla."""
    k = 441; e = (x[:len(x) // k * k].reshape(-1, k) ** 2).mean(1); return 10 * np.log10(e[e > e.max() / 300].mean() + 1e-12)
def volume(x):
    """Quanto forte la sente un orecchio (LUFS, i 400 millesimi piu forti): tutte le battute devono arrivare uguali."""
    k = np.tan(np.pi * 1681.974 / R); v = db(4); w = v ** .49967; d = 1 + k / .70718 + k * k; y = lfilter([(v + w * k / .70718 + k * k) / d, 2 * (k * k - v) / d, (v - w * k / .70718 + k * k) / d], [1, 2 * (k * k - 1) / d, (1 - k / .70718 + k * k) / d], np.concatenate([x, np.zeros(n(.4))]))
    y = filtra(y, 38, "high", 1); return -.691 + 10 * np.log10(uniform_filter1d(y * y, n(.4), mode="constant").max() + 1e-12)
def livella(x, livello, tetto=.89):
    """Porta la battuta al volume giusto. Le punte si abbassano da sole, pochi millesimi prima: schiacciarle con una curva rende la voce metallica."""
    def limita(y): k = n(.004); g = minimum_filter1d(np.minimum(1, tetto / np.maximum(np.abs(y), 1e-9)), 2 * k + 1); return y * uniform_filter1d(uniform_filter1d(g, k), k)
    g = db(livello - volume(x))
    for _ in range(6): g *= db(livello - volume(limita(x * g)))
    return limita(x * g)
def tono(x, corpo):
    if abs(corpo - 1) < .004: return x
    return ff("-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-af", "rubberband=pitch=%.4f:tempo=%.4f:formant=shifted:pitchq=quality" % (corpo, corpo ** .3), dentro=x.astype("<f4").tobytes())
def bordi(x, soglia=-36.0, testa=.065, fondo=.08):
    """Dove comincia e finisce la voce, con un po' di aria: la F di "Fermi" e la prima cosa che si perde."""
    y = filtra(x, [150, 7000], "band"); k = n(.005); e = 20 * np.log10(np.sqrt((y[:len(y) // k * k].reshape(-1, k) ** 2).mean(1)) + 1e-7); on = np.flatnonzero(e > e.max() + soglia); return max(0, on[0] * k - n(testa)), min(len(x), (on[-1] + 1) * k + n(fondo))
def radio(x, corpo=1.0, livello=-13.5):
    """La stessa radio per tutti: cosi un attore e un volontario suonano nella stessa squadra."""
    x = tono(x, corpo); x = pulisci(x / np.abs(x).max() * .5); a, b = bordi(x); x = np.concatenate([np.zeros(n(.004)), x[a:b]])
    x = filtra(x, 220, "high", 1); x = campana(x, 3000, 5, .7); x = filtra(x, 6200, "low", 3); x *= db(-20 - forza(x)); x = comprimi(x, -26, 3.2); x *= db(-14 - forza(x)); x = np.tanh(x * 1.4) / 1.4; x = filtra(x, 7000, "low")
    x = livella(x, livello)
    k = n(.006); x[:k] *= np.linspace(0, 1, k); k = n(.045); x[-k:] *= np.linspace(1, 0, k) ** 2; return x
def accorcia(x, massimo):
    """Toglie il mezzo delle pause lunghe: sotto tiro non si prende fiato tra una frase e l'altra."""
    k = n(.01); m = int(massimo * 100); e = (x[:len(x) // k * k].reshape(-1, k) ** 2).mean(1); zitto = e < e.max() * db(-34) ** 2; o = []; da = i = 0
    while i < len(zitto):
        j = i
        while j < len(zitto) and zitto[j]: j += 1
        if j - i > m and i > 0 and j < len(zitto): o.append(x[da:(i + m // 2) * k]); da = (j - m + m // 2) * k
        i = max(j, i + 1)
    return np.concatenate([*o, x[da:]])
def radio_creata(x, corpo=1.0, pausa=.3, livello=-13.5):
    """Le voci create nascono pulite e profonde: niente toglirumore ne distorsione, si lascia il petto e si stringe appena la banda."""
    if abs(corpo - 1) > .004: x = np.interp(np.arange(0, len(x) - 1, corpo), np.arange(len(x)), x)
    x = accorcia(x, pausa); x = x / np.abs(x).max() * .5; a, b = bordi(x, -40); x = np.concatenate([np.zeros(n(.004)), x[a:b]])
    x = filtra(x, 150, "high", 1); x = campana(x, 230, 1, .8); x = campana(x, 2800, 4, .7); x = filtra(x, 6200, "low", 3); x *= db(-20 - forza(x)); x = comprimi(x, -24, 2.5)
    x = livella(x, livello)
    k = n(.006); x[:k] *= np.linspace(0, 1, k); k = n(.045); x[-k:] *= np.linspace(1, 0, k) ** 2; return x
_soffio = None
def soffio(i):
    """La portante che si chiude: 90 millesimi di statica vera, appena percettibile."""
    global _soffio
    if _soffio is None: _soffio = filtra(leggi(os.path.join(QUI, "../audio/effetti/radio_statica.ogg")), [500, 4200], "band")
    k = n(.09); a = (i * 7919) % max(1, len(_soffio) - k); s = _soffio[a:a + k].copy(); s *= db(-34 - 20 * np.log10(np.sqrt((s * s).mean()) + 1e-9)); s[:n(.004)] *= np.linspace(0, 1, n(.004)); return s * np.linspace(1, .1, k)
def scrivi(f, x): subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-ar", "22050", "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", f], input=x.astype("<f4").tobytes(), check=True)

def tabella():
    """[(nome, file, da, a, corpo, testo)] con le varianti numerate."""
    o = []; quante = {}
    for r in open(TABELLA, encoding="utf8"):
        if not r.strip() or r[0] == "#": continue
        chi, f, t, c, testo = [x.strip() for x in r.split("|")]; k = chi.replace(" ", "_"); quante[k] = quante.get(k, 0) + 1; a, b = map(float, t.split()); o.append(("%s_%d" % (k, quante[k]), f, a, b, float(c), testo))
    return o
def lavoro(j):
    (nome, f, a, b, c, testo), fonti, uscita = j
    if f.startswith("voci_it/"): y = radio_creata(leggi(os.path.join(QUI, f)), c)
    else: da = max(0, a - .30); x = leggi(os.path.join(fonti, f), da, b - da + .30); k = n(.09); y = radio(x[max(0, n(a - da) - k):n(b - da + .04)], c)
    y = np.concatenate([y, soffio(sum(map(ord, nome)))]); scrivi(os.path.join(uscita, nome + ".ogg"), y)
    return "%-34s %.2f s  volume %.1f  picco %.1f  %s" % (nome, len(y) / R, volume(y), 20 * np.log10(np.abs(y).max()), testo)
def elenco():
    """audio/battute.gd: il gioco sa quante varianti ci sono e che cosa dicono."""
    E = {}
    for nome, _, _, _, _, testo in tabella(): l, v, e = re.match(r"(..)_([a-z]+)_(.+)_\d+$", nome).groups(); E.setdefault(l, {}).setdefault(v, {}).setdefault(e, []).append(testo)
    s = "class_name Battute\n## Che cosa sa dire ogni operatore. Lo scrive strumenti/voci.py: si cambia strumenti/voci_battute.txt, non qui.\n## File: audio/voci/<lingua>_<voce>_<evento>_<numero da 1>.ogg\n\nconst ELENCO := {\n"
    for l in E:
        s += '\t"%s": {\n' % l
        for v in RUOLI: s += '\t\t"%s": {%s},\n' % (v, ", ".join('"%s": [%s]' % (e, ", ".join('"%s"' % t for t in E[l][v][e])) for e in E[l].get(v, {})))
        s += "\t},\n"
    open(os.path.join(QUI, "../audio/battute.gd"), "w", encoding="utf8").write(s + "}\n")
if __name__ == "__main__":
    fonti, uscita = sys.argv[1:3]; solo = sys.argv[3] if len(sys.argv) > 3 else ""; os.makedirs(uscita, exist_ok=True)
    with ProcessPoolExecutor(int(os.environ.get("N", "3"))) as ex:
        for r in ex.map(lavoro, [(t, fonti, uscita) for t in tabella() if solo in t[0]], chunksize=4): print(r)
    elenco()
