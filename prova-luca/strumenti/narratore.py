"""La voce del narratore (audio/narratore/). Uomo che non esiste: nato da una descrizione scritta, nessuna persona vera copiata.
Descrizione di partenza: "uomo italiano di 40 anni, annunciatore di un gioco sparatutto, voce molto profonda e ruvida, intenso". Il risultato e narratore/riferimento.flac.
Uso: python narratore.py PROVE [pezzo del nome]     registra tre prove per frase in PROVE, sceglie la piu profonda fra quelle dette bene e la rifinisce in ../audio/narratore
Serve: pip install voxcpm faster-whisper librosa soundfile scipy, ffmpeg con rubberband. Modello: openbmb/VoxCPM2 (Apache 2.0). Per aggiungere una frase: mettila in FRASI e in audio/narratore.gd."""
import os, subprocess, sys, warnings
import numpy as np, librosa, soundfile as sf
from scipy.signal import fftconvolve
warnings.filterwarnings("ignore")
QUI = os.path.dirname(os.path.abspath(__file__)); RIF = os.path.join(QUI, "narratore/riferimento.flac"); FUORI = os.path.join(QUI, "../audio/narratore"); R = 48000
DETTO = "La notte è lunga, e loro non dormono. Restate uniti, e forse vedrete l'alba."   # quello che dice il riferimento
O = [("Prima", "First"), ("Seconda", "Second"), ("Terza", "Third"), ("Quarta", "Fourth"), ("Quinta", "Fifth"), ("Sesta", "Sixth"), ("Settima", "Seventh"), ("Ottava", "Eighth"), ("Nona", "Ninth")]
FRASI = {"deathmatch": ("Deathmatch.", "Deathmatch."), "zombie": ("Sopravvivenza zombie.", "Zombie survival."), "difendi": ("Difendi, o muori.", "Defend, or die."), "incursione": ("Incursione.", "Incursion."),
    "estrazione": ("Estrazione.", "Extraction."), "respinta": ("Attacco respinto.", "Wave repelled."), "ultima": ("Ultima ondata.", "Final wave."), "ultimo": ("Ultimo uomo rimasto.", "Last man standing."),
    "vittoria": ("Vittoria.", "Victory."), "sconfitta": ("Sconfitta.", "Defeat."), "pareggio": ("Pareggio.", "Draw.")}
# A schermo si legge ORDA: detto a voce si capisce male (prove del 28/12), quindi si dice ondata, e attacco respinto.
FRASI.update({"orda_%d" % (i + 1): (a + " ondata.", b + " wave.") for i, (a, b) in enumerate(O)})
PROVE = 3; ALTEZZA = 105   # Hz: la voce che si cerca

def registra(dove, solo):
    import torch
    if not hasattr(torch.jit, "script"): torch.jit.script = lambda f=None, *a, **k: f
    from voxcpm import VoxCPM
    m = None
    for s in range(PROVE):
        for k, coppia in FRASI.items():
            for l, t in zip(("it", "en"), coppia):
                f = os.path.join(dove, "%s_%s-%d.wav" % (l, k, s))
                if solo not in f or os.path.exists(f): continue
                m = m or VoxCPM.from_pretrained(os.environ.get("VOXCPM", "openbmb/VoxCPM2"), load_denoiser=False, optimize=False)
                torch.manual_seed(s * 13 + 3); sf.write(f, m.generate(text=t, prompt_wav_path=RIF, prompt_text=DETTO, reference_wav_path=RIF, cfg_value=2.0, inference_timesteps=10), R)

def ff(y, filtro):
    return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-f", "f32le", "-ar", str(R), "-ac", "1", "-i", "-", "-af", filtro, "-f", "f32le", "-ar", str(R), "-ac", "1", "-"], input=y.astype("<f4").tobytes(), capture_output=True, check=True).stdout, "<f4").copy()
def altezza(y):
    p, v, _ = librosa.pyin(librosa.resample(y, orig_sr=R, target_sr=16000), fmin=50, fmax=400, sr=16000); return float(np.median(p[v])) if v.sum() > 8 else 160.0
N = int(1.2 * R); sala = ff(np.random.default_rng(3).standard_normal(N) * np.exp(-np.arange(N) / R * 6.0), "lowpass=f=4200,highpass=f=180"); sala /= np.sqrt((sala ** 2).sum())
def rifinisci(y):
    """Piu profonda, piu corpo, compressa, e un po' di sala."""
    y, _ = librosa.effects.trim(y, top_db=38)
    y = ff(y, "rubberband=pitch=0.90:formant=preserved,highpass=f=55,bass=g=5:f=120,equalizer=f=350:t=q:w=1:g=-3,equalizer=f=3600:t=q:w=1.1:g=4,acompressor=threshold=0.08:ratio=4:attack=4:release=90:makeup=3")
    y = np.concatenate([y, np.zeros(N)]); y = y + fftconvolve(y, sala)[:len(y)] * .20; y /= abs(y).max(); y = np.tanh(y * 1.6) / np.tanh(1.6) * .85
    pieno = np.where(abs(y) > .004)[0][-1]; y = y[:pieno + 1]; k = min(len(y), int(.15 * R)); y[-k:] *= np.linspace(1, 0, k) ** 2; return y

if __name__ == "__main__":
    dove = sys.argv[1]; solo = sys.argv[2] if len(sys.argv) > 2 else ""; os.makedirs(dove, exist_ok=True); os.makedirs(FUORI, exist_ok=True); registra(dove, solo)
    from faster_whisper import WhisperModel
    W = WhisperModel("large-v3-turbo", device="cpu", compute_type="int8"); puro = lambda t: "".join(c for c in t.lower() if c.isalpha())
    for k, coppia in FRASI.items():
        for l, t in zip(("it", "en"), coppia):
            if solo not in "%s_%s-" % (l, k): continue
            o = []
            for s in range(PROVE):
                y, _ = librosa.load(os.path.join(dove, "%s_%s-%d.wav" % (l, k, s)), sr=R); o.append((abs(altezza(y) - ALTEZZA), s, y))
            for d, s, y in sorted(o, key=lambda x: x[0]):
                sentito = " ".join(x.text for x in W.transcribe(librosa.resample(y, orig_sr=R, target_sr=16000), language="en" if k == "deathmatch" else l, beam_size=1)[0])
                if puro(sentito) == puro(t): break
                print("   scartata", l, k, s, sentito, flush=True)
            else: print("ERRORE nessuna prova buona:", l, k, flush=True); continue
            y = rifinisci(y); f = os.path.join(FUORI, "%s_%s.ogg" % (l, k)); sf.write(dove + "/tmp.wav", y, R)
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", dove + "/tmp.wav", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", f], check=True); print(l, k, "prova", s, "%.1f s" % (len(y) / R), round(d + 0), flush=True)
