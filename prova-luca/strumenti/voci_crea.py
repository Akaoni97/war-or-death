"""Crea le voci italiane degli operatori: sei uomini che non esistono, descritti a parole (voci_it/voci.json). Nessuna persona vera e stata copiata.
Gira tutto in locale con modelli liberi (Apache 2.0): Qwen3-TTS VoiceDesign disegna la voce dalla descrizione, Qwen3-TTS Base le fa dire le frasi.
  python voci_crea.py disegna MODELLI PROVE 1,2       provini delle 18 voci (6 ruoli x gridata, radio, dolore), uno per seme. Il migliore va in voci_it/riferimenti/
  python voci_crea.py recita  MODELLI PROVE 1,2 [f]   ogni frase di voci_copione.txt con la sua voce, una presa per seme (f: solo le frasi elencate in quel file)
  python voci_crea.py misura  MODELLI PROVE [0/1]     altezza, naturalezza, pronuncia e somiglianza di ogni presa (0/3 1/3 2/3: tre insieme)
  python voci_crea.py scegli  MODELLI PROVE           la presa migliore di ogni frase va in voci_it/ e la parte italiana di voci_battute.txt si riscrive
Poi: python voci.py FONTI ../audio/voci it_
MODELLI contiene Qwen3-TTS-12Hz-1.7B-VoiceDesign, Qwen3-TTS-12Hz-1.7B-Base, wav2vec2-large-xlsr-53-italian (pronuncia) e utmos.jit (naturalezza).
Servono qwen-tts, torch, transformers, librosa, praat-parselmouth, resemblyzer, soundfile e ffmpeg. Senza scheda video: circa 20 minuti per seme."""
import sys, os, re, json, glob, time, difflib, subprocess, unicodedata, warnings; warnings.filterwarnings("ignore")
import numpy as np
QUI = os.path.dirname(os.path.abspath(__file__)); IT = os.path.join(QUI, "voci_it"); COPIONE = os.path.join(QUI, "voci_copione.txt"); TABELLA = os.path.join(QUI, "voci_battute.txt")
GRUPPO = int(os.environ.get("G", "24"))
## Altezza della voce (Hz) da tenere per modo: gridata, dolore, radio. Piu in alto diventa stridula.
BANDA = {"g": (130, 265), "d": (120, 285), "r": (70, 180)}

def copione():
    """{nome: (ruolo, evento, modo, frase)}"""
    o = {}; quante = {}
    for r in open(COPIONE, encoding="utf8"):
        if not r.strip() or r[0] == "#": continue
        a, t = [x.strip() for x in r.split("|")]; ruolo, evento, modo = a.split(); k = "it_%s_%s" % (ruolo, evento); quante[k] = quante.get(k, 0) + 1; o["%s_%d" % (k, quante[k])] = (ruolo, evento, modo, t)
    return o
def voci(): return json.load(open(os.path.join(IT, "voci.json"), encoding="utf8"))
def riferimento(v): return os.path.join(IT, "riferimenti", v + ".flac")
def suono(f):
    import librosa; return librosa.load(f, sr=24000, mono=True)

def modello(cartella, quale):
    import torch; from qwen_tts import Qwen3TTSModel
    torch.set_num_threads(os.cpu_count()); m = Qwen3TTSModel.from_pretrained(os.path.join(cartella, "Qwen3-TTS-12Hz-1.7B-" + quale), device_map="cpu", dtype=torch.bfloat16, attn_implementation="sdpa")
    m.model.speech_tokenizer.model.float(); return m   # il suono si disegna a precisione piena: a meta si sporca (errore a -31 dB)
def salva(cartella, nomi, suoni, sr):
    import soundfile as sf
    for n, y in zip(nomi, suoni): sf.write(os.path.join(cartella, "_.wav"), y, sr); os.replace(os.path.join(cartella, "_.wav"), os.path.join(cartella, n + ".wav"))

def disegna(mod, prove, semi):
    import torch; m = modello(mod, "VoiceDesign"); J = list(voci().items()); d = os.path.join(prove, "provini"); os.makedirs(d, exist_ok=True)
    for s in semi:
        for i in range(0, len(J), 9):
            B = J[i:i + 9]; torch.manual_seed(s * 1000 + i); w, sr = m.generate_voice_design(text=[v["frase"] for _, v in B], language=["Italian"] * len(B), instruct=[v["descrizione"] for _, v in B], max_new_tokens=int(25 + max(len(v["frase"]) for _, v in B) * 1.6))
            salva(d, ["%s_s%d" % (k, s) for k, _ in B], w, sr); print("provini", i + len(B), "seme", s, flush=True)

def di(m, frasi, P, limite):
    """Come generate_voice_clone, ma del riferimento ridisegna solo gli ultimi 25 passi (due secondi), quanto basta al decodificatore: tre volte piu svelto."""
    import torch
    with torch.no_grad():
        codici, _ = m.model.generate(input_ids=m._tokenize_texts([m._build_assistant_text(t) for t in frasi]), ref_ids=[m._tokenize_texts([m._build_ref_text(p.ref_text)])[0] for p in P], voice_clone_prompt=m._prompt_items_to_voice_clone_prompt(P), languages=["Italian"] * len(frasi), non_streaming_mode=False, **m._merge_generate_kwargs(max_new_tokens=limite)); o = []
        for c, p in zip(codici, P):
            r = p.ref_code[-25:]; (y,), sr = m.model.speech_tokenizer.decode([{"audio_codes": torch.cat([r.to(c.device), c])}]); o.append(y[int(len(r) / (len(r) + len(c)) * len(y)):])
    return o, sr
def recita(mod, prove, semi, solo=None):
    import torch; m = modello(mod, "Base"); V = voci(); C = {k: v for k, v in copione().items() if solo is None or k in solo}; d = os.path.join(prove, "prese"); os.makedirs(d, exist_ok=True); P = {}
    for k in sorted({"%s_%s" % (v[0], v[2]) for v in C.values()}):
        P[k] = m.create_voice_clone_prompt(ref_audio=suono(riferimento(k)), ref_text=V[k]["frase"])[0]
        if "timbro" in V[k]:   # chi grida prende un po' del timbro di quando parla alla radio
            a = V[k]["quanto"]; e = P[k].ref_spk_embedding; t = m.create_voice_clone_prompt(ref_audio=suono(riferimento(V[k]["timbro"])), x_vector_only_mode=True)[0].ref_spk_embedding; x = (1 - a) * e + a * t; P[k].ref_spk_embedding = x / x.norm() * e.norm()
    for s in semi:
        W = sorted([k for k in C if not os.path.exists(os.path.join(d, "%s_s%d.wav" % (k, s)))], key=lambda k: len(C[k][3])); t0 = time.time()
        for i in range(0, len(W), GRUPPO):   # frasi lunghe uguali insieme: si aspetta sempre la piu lunga
            B = W[i:i + GRUPPO]; torch.manual_seed(s * 1000 + i); w, sr = di(m, [C[k][3] for k in B], [P["%s_%s" % (C[k][0], C[k][2])] for k in B], int(13 + max(len(C[k][3]) for k in B) * 1.1))
            salva(d, ["%s_s%d" % (k, s) for k in B], w, sr); print("seme %d: %d/%d in %.0f s" % (s, i + len(B), len(W), time.time() - t0), flush=True)

class Orecchio:
    """Misura una presa: qui nessuno ascolta, quindi si contano le cose che rendono brutta una voce."""
    def __init__(self, mod):
        import torch; from transformers import Wav2Vec2ForCTC; from resemblyzer import VoiceEncoder
        d = os.path.join(mod, "wav2vec2-large-xlsr-53-italian"); self.t = torch; self.ctc = Wav2Vec2ForCTC.from_pretrained(d).eval(); self.v = json.load(open(os.path.join(d, "vocab.json"))); self.inv = {i: c for c, i in self.v.items()}; self.pad = self.ctc.config.pad_token_id
        self.mos = torch.jit.load(os.path.join(mod, "utmos.jit"), map_location="cpu").eval(); self.chi = VoiceEncoder("cpu", verbose=False)
    def pronuncia(self, x, testo):
        """(quanto manca perche i suoni siano proprio quelli del testo, che cosa si sente lettera per lettera). Senza dizionario: non indovina le parole."""
        t = self.t; x = np.concatenate([np.zeros(1600), (x - x.mean()) / (x.std() + 1e-7), np.zeros(1600)]).astype(np.float32); s = re.sub(r"\s+", " ", re.sub(r"[^a-zàèéìíòóùú' ]", " ", testo.lower().replace("’", "'"))).strip(); L = [self.v[c] for c in s.replace(" ", "|") if c in self.v]
        with t.no_grad(): p = t.log_softmax(self.ctc(t.tensor(x)[None]).logits[0].float(), -1)
        e = t.nn.functional.ctc_loss(p[:, None], t.tensor([L]), t.tensor([len(p)]), t.tensor([len(L)]), blank=self.pad, reduction="sum", zero_infinity=True); o = []; u = None
        for c in p.argmax(-1).tolist():
            if c != u and c != self.pad: o.append(self.inv[c])
            u = c
        return float(e + p.max(-1).values.sum()), "".join(o).replace("|", " ").strip()
    def impronta(self, x):
        y = x / (np.abs(x).max() + 1e-9) * .7
        while len(y) < 16000 * 1.7: y = np.concatenate([y, y])
        return self.chi.embed_utterance(y.astype(np.float32))
    def misura(self, f, testo):
        import librosa, parselmouth
        x, sr = suono(f); g, _ = librosa.effects.trim(x, top_db=38); y = librosa.resample(g, orig_sr=sr, target_sr=16000); a = parselmouth.Sound(g.astype(float), sr).to_pitch_ac(time_step=.01, pitch_floor=60, pitch_ceiling=600, octave_cost=.02, voicing_threshold=.4).selected_array["frequency"]; a = a[a > 0]
        z = y / (np.abs(y).max() + 1e-9) * .7
        with self.t.no_grad(): ut = float(self.mos(self.t.tensor((z * 32767).astype(np.int16))[None]))
        S = np.abs(librosa.stft(g, n_fft=1024, hop_length=256)) ** 2; h = librosa.fft_frequencies(sr=sr, n_fft=1024); q = S.sum(0); S = S[:, q > q.max() * .03]
        manca, sente = self.pronuncia(y, testo)
        return dict(dura=len(g) / sr, coda=(len(x) - len(g)) / sr, altezza=float(np.median(a)) if len(a) else 0., sforzo=float(10 * np.log10(S[(h >= 1000) & (h < 5000)].sum() / S[(h >= 80) & (h < 1000)].sum())), naturale=ut, manca=manca, sente=sente, chi=[round(float(v), 4) for v in self.impronta(y)])
def misure(prove):
    M = {}
    for f in glob.glob(os.path.join(prove, "misure*.json")): M.update(json.load(open(f)))
    return M
def misura(mod, prove, parte="0/1"):
    p, q = map(int, parte.split("/")); u = os.path.join(prove, "misure%d.json" % p); M = json.load(open(u)) if os.path.exists(u) else {}; fatte = misure(prove); C = copione(); o = Orecchio(mod); o.t.set_num_threads(max(1, os.cpu_count() // q)); t0 = time.time()
    F = [f for f in sorted(glob.glob(os.path.join(prove, "prese", "*_s*.wav"))) + [riferimento(k) for k in voci()] if os.path.basename(f).rsplit(".", 1)[0] not in fatte][p::q]
    for i, f in enumerate(F):
        n = os.path.basename(f).rsplit(".", 1)[0]; k = n.rsplit("_s", 1)[0]; M[n] = o.misura(f, C[k][3] if k in C else voci()[n]["frase"])
        if i % 20 == 19 or i == len(F) - 1: json.dump(M, open(u, "w"), ensure_ascii=False); print("misurate %d/%d in %.0f s" % (i + 1, len(F), time.time() - t0), flush=True)

def lettere(s): return re.sub(r"[^a-z]", "", "".join(c for c in unicodedata.normalize("NFD", s.lower()) if not unicodedata.combining(c)))
def voto(d, ruolo, modo, testo, rif):
    """Naturalezza, meno quello che non va: parole mangiate, voce troppo alta, lenta, tagliata, o che non sembra la stessa persona."""
    lo, hi = (90, 190) if ruolo == "cecchino" and modo == "g" else BANDA[modo]; uguale = difflib.SequenceMatcher(None, lettere(testo), lettere(d["sente"])).ratio(); somiglia = float(np.dot(d["chi"], rif["chi"]))
    v = d["naturale"] - min(2.5, .12 * max(0, d["manca"] - 12.5)) - 3 * (1 - uguale) - .012 * (max(0, d["altezza"] - hi) + .6 * max(0, lo - d["altezza"])) + 1.2 * (somiglia - .8) - 1.2 * max(0, d["dura"] / (.35 + len(testo) / 15) - 1.45)
    if d["coda"] < .015: v -= 1.5
    if modo != "r": v += float(np.clip(.08 * (d["sforzo"] + 4), -.6, .35))   # chi grida deve metterci fiato
    return v
def scegli(mod, prove):
    M = misure(prove); C = copione(); righe = []; brutte = []; f = os.path.join(prove, "scarta.json")   # prese bocciate a orecchio: ["it_genio_cura_1_s4", ...]
    if os.path.exists(f): no = set(json.load(open(f))); M = {n: d for n, d in M.items() if n not in no}
    for k, (ruolo, evento, modo, testo) in C.items():
        P = sorted([(voto(d, ruolo, modo, testo, M["%s_%s" % (ruolo, modo)]), n) for n, d in M.items() if n.rsplit("_s", 1)[0] == k], reverse=True)
        if not P: sys.exit("manca " + k)
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", os.path.join(prove, "prese", P[0][1] + ".wav"), "-ac", "1", "-c:a", "libvorbis", "-q:a", "6", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", os.path.join(IT, k + ".ogg")], check=True)
        righe.append("it %s %s | voci_it/%s.ogg | 0 0 | %s | %s\n" % (ruolo, evento, k, voci()["%s_%s" % (ruolo, modo)].get("corpo", 1), testo))
        if P[0][0] < 2.4: brutte.append(k); print("%.2f %s  %s" % (P[0][0], P[0][1], testo))
    # le grida di dolore sono di una persona vera: restano come sono
    T = open(TABELLA, encoding="utf8").read().splitlines(True); grida = [r for r in T if r.startswith("it ") and r.rstrip().endswith("(grida)")]; testa = [r for r in T if r[0] == "#"]; altre = [r for r in T if r[0] != "#" and not r.startswith("it ")]
    open(TABELLA, "w", encoding="utf8").writelines(testa + righe + grida + altre); json.dump(brutte, open(os.path.join(prove, "da_rifare.json"), "w")); print("frasi", len(righe), "da rifare", len(brutte))

if __name__ == "__main__":
    cosa, mod, prove = sys.argv[1:4]; semi = [int(s) for s in sys.argv[4].split(",")] if cosa in ("disegna", "recita") else []; os.makedirs(prove, exist_ok=True)
    if cosa == "disegna": disegna(mod, prove, semi)
    elif cosa == "recita": recita(mod, prove, semi, set(json.load(open(sys.argv[5]))) if len(sys.argv) > 5 else None)
    elif cosa == "misura": misura(mod, prove, *sys.argv[4:5])
    elif cosa == "scegli": scegli(mod, prove)
