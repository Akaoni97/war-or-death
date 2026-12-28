"""Crea le voci italiane degli operatori: sei uomini che non esistono, descritti a parole (voci_it/voci.json). Nessuna persona vera e stata copiata.
Gira in locale con VoxCPM2 di OpenBMB (Apache 2.0). Le voci le ha scelte Nicholas a orecchio il 28/12/2026.
  python voci_crea.py disegna VOXCPM2 PROVE            provini di ogni voce, uno per seme. Quello scelto va in voci_it/riferimenti/<ruolo>.flac
  python voci_crea.py recita  VOXCPM2 PROVE [ruolo..]  ogni frase di voci_copione.txt con la sua voce. La riascolta (whisper): se le parole non tornano la rifa, fino a 4 volte
  python voci_crea.py metti   PROVE                    le frasi vanno in voci_it/ e la parte italiana di voci_battute.txt si riscrive
Poi: python voci.py FONTI ../audio/voci it_
Servono voxcpm, torch, faster-whisper, librosa, soundfile e ffmpeg con rubberband. Senza scheda video circa 20 secondi a frase."""
import sys, os, json, glob, subprocess, difflib, unicodedata, warnings; warnings.filterwarnings("ignore")
QUI = os.path.dirname(os.path.abspath(__file__)); IT = os.path.join(QUI, "voci_it"); TABELLA = os.path.join(QUI, "voci_battute.txt")
STILE = {"g": "shouting loudly in combat, urgent, soldier under fire", "d": "in pain, hit by a bullet, breathing hard"}
def voci(): return json.load(open(os.path.join(IT, "voci.json"), encoding="utf8"))
def copione():
    """[(nome, ruolo, evento, modo, frase)]"""
    o = []; quante = {}
    for r in open(os.path.join(QUI, "voci_copione.txt"), encoding="utf8"):
        if not r.strip() or r[0] == "#": continue
        a, t = [x.strip() for x in r.split("|")]; ruolo, evento, modo = a.split(); k = "it_%s_%s" % (ruolo, evento); quante[k] = quante.get(k, 0) + 1; o.append(("%s_%d" % (k, quante[k]), ruolo, evento, modo, t))
    return o
def modello(cartella):
    import torch; torch.jit.script = getattr(torch.jit, "script", lambda f=None, *a, **k: f); from voxcpm import VoxCPM
    torch.set_num_threads(os.cpu_count()); return torch, VoxCPM.from_pretrained(cartella, load_denoiser=False, optimize=False)

def disegna(mod, prove):
    import soundfile as sf; torch, m = modello(mod); V = voci(); os.makedirs(prove, exist_ok=True)
    for k, d in V["voci"].items():
        for s in range(5): torch.manual_seed(s * 17 + 3); sf.write(os.path.join(prove, "%s_%d.wav" % (k, s)), m.generate(text="(%s)%s" % (d["descrizione"], V["provino"]), cfg_value=2.2, inference_timesteps=16), 48000)

def recita(mod, prove, solo):
    import numpy as np, soundfile as sf, librosa; from faster_whisper import WhisperModel
    torch, m = modello(mod); W = WhisperModel("large-v3-turbo", device="cpu", compute_type="int8"); T0 = voci()["provino"]; os.makedirs(prove, exist_ok=True)
    puro = lambda t: "".join(c for c in unicodedata.normalize("NFD", t.lower()) if c.isalpha() and not unicodedata.combining(c))
    for nome, ruolo, _, modo, t in copione():
        f = os.path.join(prove, nome + ".wav"); rif = os.path.join(IT, "riferimenti", ruolo + ".flac"); meglio = (-1,)
        if os.path.exists(f) or (solo and ruolo not in solo): continue
        for k in range(4):
            torch.manual_seed(7 + k * 13)
            if modo == "r": y = m.generate(text=t, prompt_wav_path=rif, prompt_text=T0, reference_wav_path=rif, cfg_value=2.4, inference_timesteps=10)
            else: y = m.generate(text="(%s)%s" % (STILE[modo], t), reference_wav_path=rif, cfg_value=2.4, inference_timesteps=10)
            y = np.asarray(y, dtype="float32"); s, _ = W.transcribe(librosa.resample(y, orig_sr=48000, target_sr=16000), language="it", beam_size=1); d = "".join(x.text for x in s)
            v = difflib.SequenceMatcher(None, puro(d), puro(t)).ratio() - (.3 if len(y) / 48000 > 1.2 + len(t) * .11 else 0)
            if v > meglio[0]: meglio = (v, y, d)
            if v > .93: break
        sf.write(f, meglio[1], 48000); print("%.2f %s | %s | %s" % (meglio[0], nome, t, meglio[2].strip()), flush=True)

def metti(prove):
    """Il tono si ritocca qui, senza cambiare la gola (formant=preserved): nella tabella il corpo resta 1."""
    V = voci()["voci"]; C = copione()
    for f in glob.glob(os.path.join(IT, "it_*.ogg")): os.remove(f)
    for nome, ruolo, *_ in C:
        t = V[ruolo].get("tono", 1); filtro = ["-af", "rubberband=pitch=%.3f:formant=preserved" % t] if t != 1 else []
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", os.path.join(prove, nome + ".wav"), *filtro, "-ac", "1", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "6", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", os.path.join(IT, nome + ".ogg")], check=True)
    vecchie = open(TABELLA, encoding="utf8").read().split("\n"); nuove = ["it %s %s | voci_it/%s.ogg | 0 0 | 1 | %s" % (r, e, n, t) for n, r, e, _, t in C]
    i = next(k for k, r in enumerate(vecchie) if "voci_it/it_" in r); resto = [r for r in vecchie if "voci_it/it_" not in r]
    open(TABELLA, "w", encoding="utf8").write("\n".join(resto[:i] + nuove + resto[i:]))

if __name__ == "__main__":
    c, a = sys.argv[1], sys.argv[2:]
    if c == "disegna": disegna(*a)
    elif c == "recita": recita(a[0], a[1], a[2:])
    elif c == "metti": metti(a[0])
