#!/usr/bin/env python3
"""
Editor esterno reel/screenshot WAR OR DEATH (@warordeath_).
Strumento per le IA della squadra: massima qualita' e precisione, regole di Nicholas.
Niente pubblicazione automatica: carica sempre Nicholas.

Regole incorporate (skill gameplay_clip_production):
- scena protagonista, banner sottile premium militare (oliva/carbone/ambra)
- inglese grande, italiano piccolo sotto, testo fuori dalla scena
- scena intera di default; crop solo esplicito e dichiarato nel report
- schiarita leggera con parametri dichiarati, mai luce inventata
- audio originale mantenuto, solo livello con limiter, dichiarato
- verifica automatica: ffprobe + frame 360x640 con guide UI Instagram + contact sheet
"""
import argparse, json, math, os, subprocess, sys, tempfile
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance

# ---------- costanti di stile ----------
OLIVA      = (74, 82, 52)
OLIVA_DARK = (43, 48, 32)
CARBONE    = (22, 24, 22)
AMBRA      = (232, 163, 61)
AMBRA_SOFT = (240, 190, 110)
CREMA      = (242, 238, 228)
GRIGIO     = (178, 182, 170)

FONT_DIR = "/usr/share/fonts/truetype/noto"
FONTS = {
    "black":   f"{FONT_DIR}/NotoSans-CondensedBlack.ttf",
    "xbold":   f"{FONT_DIR}/NotoSans-CondensedExtraBold.ttf",
    "bold":    f"{FONT_DIR}/NotoSans-CondensedBold.ttf",
    "semi":    f"{FONT_DIR}/NotoSans-CondensedSemiBold.ttf",
    "italic":  f"{FONT_DIR}/NotoSans-CondensedBoldItalic.ttf",
    "regular": f"{FONT_DIR}/NotoSans-Regular.ttf",
    "medium":  f"{FONT_DIR}/NotoSans-Medium.ttf",
}

PRESETS = {
    # Reel con scena grande (51% altezza), crop centrale ragionato: il minimo
    # che tiene intera l'azione e le scritte di gioco. Approvato da Nicholas 27/12.
    "reel-colpo": dict(kind="reel", scene_h=972, crop="auto-scene",
                       hook_en="ONE SHOT. ONE TURN.", hook_it="Un colpo. Un turno.",
                       tag="WAR OR DEATH // MAGAZZINO"),
    # Post quadrato da screenshot menu: scena intera, banner sottile.
    "post-menu": dict(kind="post", scene_h=608, crop="none",
                      hook_en="THE FIELD RADIO", hook_it="La radio da campo",
                      tag="WAR OR DEATH // MENU"),
    # Carosello: stessa composizione del post-menu, piu' immagini numerate.
    "carosello": dict(kind="carosello", scene_h=608, crop="none",
                      tag="WAR OR DEATH // MENU"),
}

def font(name, size):
    return ImageFont.truetype(FONTS[name], size)

def run(cmd):
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        sys.stderr.write(r.stderr[-3000:])
        raise SystemExit(f"Comando fallito: {' '.join(map(str, cmd[:4]))} ...")
    return r.stdout

def probe(path):
    out = run(["ffprobe", "-v", "error", "-show_entries",
               "stream=codec_type,codec_name,width,height,r_frame_rate",
               "-show_entries", "format=duration,size", "-of", "json", str(path)])
    return json.loads(out)

def src_size(path):
    p = probe(path)
    v = next(s for s in p["streams"] if s["codec_type"] == "video")
    return v["width"], v["height"], p

# ---------- disegno banner premium ----------
def hazard_strip(d, x0, x1, y, h=14):
    """Striscia hazard ambra/carbone sottile."""
    step = 34
    for x in range(x0 - h, x1 + step, step):
        d.polygon([(x, y + h), (x + h, y), (x + h + step // 2, y),
                   (x + step // 2, y + h)], fill=AMBRA)
    d.rectangle([x0, y, x1, y + 2], fill=CARBONE)
    d.rectangle([x0, y + h - 2, x1, y + h], fill=CARBONE)

def rivet(d, cx, cy, r=7):
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(58, 62, 52),
              outline=(120, 124, 104), width=2)
    d.line([cx - r + 3, cy, cx + r - 3, cy], fill=(30, 32, 26), width=3)

def ecg_line(d, cx, y, w=460):
    """Linea ECG ambra, firma WAR OR DEATH."""
    pts = []
    x = cx - w // 2
    seg = [(0.00, 0), (0.30, 0), (0.36, -14), (0.42, 0), (0.47, 0),
           (0.51, 26), (0.55, -34), (0.59, 0), (0.66, 0), (0.72, -10),
           (0.78, 0), (1.00, 0)]
    for fx, dy in seg:
        pts.append((x + fx * w, y + dy))
    d.line(pts, fill=AMBRA, width=5, joint="curve")

def corner_brackets(d, x0, y0, x1, y1, arm=46, wdt=6, col=AMBRA):
    for (cx, cy, sx, sy) in [(x0, y0, 1, 1), (x1, y0, -1, 1),
                             (x0, y1, 1, -1), (x1, y1, -1, -1)]:
        d.line([cx, cy, cx + sx * arm, cy], fill=col, width=wdt)
        d.line([cx, cy, cx, cy + sy * arm], fill=col, width=wdt)

def centered(d, cx, y, text, fnt, fill, tracking=0):
    if tracking:
        widths = [d.textlength(c, font=fnt) for c in text]
        total = sum(widths) + tracking * (len(text) - 1)
        x = cx - total / 2
        for c, w in zip(text, widths):
            d.text((x, y), c, font=fnt, fill=fill)
            x += w + tracking
        return total
    w = d.textlength(text, font=fnt)
    d.text((cx - w / 2, y), text, font=fnt, fill=fill)
    return w

def fit_font(d, text, name, size, max_w):
    while size > 20 and d.textlength(text, font=font(name, size)) > max_w:
        size -= 4
    return font(name, size), size

def plate_gradient(W, H, scene_y, scene_h):
    """Velo scuro sulle bande (sopra/sotto la scena) per leggibilita' testo."""
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    px = img.load()
    top_end, bot_start = scene_y, scene_y + scene_h
    for y in range(H):
        if y < top_end:
            a = int(150 + 70 * (1 - y / max(top_end, 1)))   # piu' scuro in alto
        elif y > bot_start:
            a = int(150 + 80 * ((y - bot_start) / max(H - bot_start, 1)))
        else:
            continue
        for x in range(0, W, 4):
            for dx in range(4):
                if x + dx < W:
                    px[x + dx, y] = (14, 16, 13, min(a, 235))
    return img

def make_overlay(W, H, scene_y, scene_h, hook_en, hook_it, tag,
                 close_en="WAR OR DEATH",
                 close_sub="5v5 TURN-BASED TACTICS · Tattico a turni 5v5",
                 close_line="INDIE PC — IN DEVELOPMENT", index_label=None):
    img = plate_gradient(W, H, scene_y, scene_h)
    d = ImageDraw.Draw(img)
    cx = W // 2
    reel = H > W
    # --- banda alta: tag + hook EN grande + IT piccolo ---
    y = 118 if reel else 44
    if tag:
        centered(d, cx, y, tag, font("semi", 34 if reel else 30), AMBRA_SOFT, tracking=6)
        y += 58 if reel else 50
    if hook_en:
        f, _ = fit_font(d, hook_en, "black", 104 if reel else 78, 880)
        centered(d, cx, y, hook_en, f, CREMA, tracking=2)
        y += (f.size + 16)
    if hook_it:
        centered(d, cx, y, hook_it, font("italic", 46 if reel else 36), GRIGIO)
    # --- bordo scena: hazard sopra, filetto ambra sotto, mirini, rivetti ---
    hazard_strip(d, 0, W, scene_y - 14)
    d.rectangle([0, scene_y + scene_h, W, scene_y + scene_h + 5], fill=AMBRA)
    corner_brackets(d, 26, scene_y + 22, W - 26, scene_y + scene_h - 22)
    for rx in (44, W - 44):
        rivet(d, rx, 52)
        rivet(d, rx, H - 52)
    if index_label:
        f = font("bold", 36)
        w = d.textlength(index_label, font=f)
        d.rounded_rectangle([W - w - 76, 36, W - 40, 92], 12,
                            fill=(22, 24, 22, 220), outline=AMBRA, width=3)
        d.text((W - w - 58, 44), index_label, font=f, fill=CREMA)
    # --- banda bassa: chiusura compatta ---
    by = scene_y + scene_h + (34 if reel else 22)
    f, _ = fit_font(d, close_en, "black", 92 if reel else 66, 820)
    centered(d, cx, by, close_en, f, CREMA, tracking=4)
    by += f.size + 22
    ecg_line(d, cx, by, 440 if reel else 380)
    by += 30
    f2, _ = fit_font(d, close_sub, "bold", 40 if reel else 36, 860)
    centered(d, cx, by, close_sub, f2, AMBRA_SOFT)
    by += f2.size + 18
    if close_line:
        centered(d, cx, by, close_line, font("semi", 32 if reel else 28),
                 GRIGIO, tracking=5)
    return img

# ---------- filtri ffmpeg ----------
def lift_filter(gamma, brightness, saturation):
    # eq: brightness -1..1 (0.05 = +5%), gamma 1.0 neutro, saturation 1.0 neutro
    return (f"eq=gamma={gamma}:brightness={brightness}:saturation={saturation}")

def scene_geometry(src_w, src_h, W, scene_h, crop_mode, crop_rect, crop_x_frac):
    """Ritorna (crop_filter_o_None, descrizione, scena_w, scena_h_effettiva)."""
    if crop_rect:
        x, y, w, h = crop_rect
        desc = f"crop esplicito x={x} y={y} w={w} h={h} (da {src_w}x{src_h})"
        return f"crop={w}:{h}:{x}:{y}", desc, w, h
    if crop_mode == "auto-scene":
        # crop centrale minimo per riempire W x scene_h senza deformare
        target_ratio = W / scene_h
        cw = int(src_h * target_ratio)
        if cw >= src_w:
            return None, "nessun crop (sorgente gia' abbastanza stretta)", src_w, src_h
        cw -= cw % 2
        x = int((src_w - cw) * crop_x_frac)
        desc = (f"crop centrale ragionato x={x} w={cw} h={src_h} "
                f"(tagliati {x}px sinistra, {src_w - cw - x}px destra da {src_w}x{src_h})")
        return f"crop={cw}:{src_h}:{x}:0", desc, cw, src_h
    return None, "nessun crop, scena intera", src_w, src_h

def compose_filter(W, H, scene_y, scene_h, crop_f, lift, blur_sigma=42):
    fg = []
    if crop_f:
        fg.append(crop_f)
    fg.append(f"scale={W}:{scene_h}:flags=lanczos")
    if lift:
        fg.append(lift)
    fg_chain = ",".join(fg)
    return (
        f"[0:v]split=2[bg][fg];"
        f"[bg]scale={W}:{H}:force_original_aspect_ratio=increase,"
        f"crop={W}:{H},gblur=sigma={blur_sigma},"
        f"eq=brightness=-0.28:saturation=0.65[bgv];"
        f"[fg]{fg_chain}[fgv];"
        f"[bgv][fgv]overlay=0:{scene_y}[base];"
        f"[base][1:v]overlay=0:0,format=yuv420p[outv]"
    )

# ---------- caption ----------
HASHTAGS = ("#WarOrDeath #indiegame #indiedev #turnbased #tactics "
            "#tactical #pcgaming #gamedev #strategy")

def make_caption(hook_en, hook_it, body_en, body_it, build_note, hashtags):
    lines = []
    if hook_en: lines.append(hook_en + " 🎯")
    if hook_it: lines.append(hook_it)
    lines.append("")
    if body_en: lines.append(body_en)
    if body_it: lines.append(body_it)
    lines.append("")
    lines.append("5v5 turn-based tactics — indie PC game in development."
                 + (f" {build_note}" if build_note else ""))
    lines.append("Tattico a turni 5v5 — gioco indie PC in sviluppo.")
    lines.append("")
    lines.append(hashtags or HASHTAGS)
    return "\n".join(lines) + "\n"

# ---------- verifica ----------
def verify(out_path, kind, report):
    p = probe(out_path)
    v = next(s for s in p["streams"] if s["codec_type"] == "video")
    report["output"] = {
        "file": str(out_path), "width": v["width"], "height": v["height"],
        "codec": v["codec_name"],
        "duration_s": round(float(p["format"].get("duration", 0)), 2),
        "size_mb": round(int(p["format"]["size"]) / 1e6, 2),
        "audio": any(s["codec_type"] == "audio" for s in p["streams"]),
    }
    # frame di controllo a misura telefono con guide UI Instagram
    tmp = Path(tempfile.mkdtemp(prefix="wod-check-"))
    dur = report["output"]["duration_s"]
    times = [0] if kind != "reel" else [0.5] if dur < 3 else \
        [round(dur * f, 2) for f in (0.08, 0.35, 0.55, 0.75, 0.95)]
    frames = []
    for i, t in enumerate(times):
        if kind != "reel":
            im = Image.open(out_path).convert("RGB")
        else:
            fp = tmp / f"f{i}.png"
            run(["ffmpeg", "-y", "-v", "error", "-ss", str(t), "-i", str(out_path),
                 "-frames:v", "1", str(fp)])
            im = Image.open(fp).convert("RGB")
        tw = 360
        th = int(im.height * tw / im.width)
        im = im.resize((tw, th), Image.LANCZOS)
        frames.append((t, draw_guides(im, kind)))
    sheet = contact_sheet(frames)
    sheet_path = Path(out_path).with_name(Path(out_path).stem + "-controllo-telefono.jpg")
    sheet.save(sheet_path, quality=90)
    report["controllo_telefono"] = {"file": str(sheet_path),
                                    "frame_a_secondi": times,
                                    "guide": "zone UI Instagram in rosso semitrasparente"}
    return report

def draw_guides(im, kind):
    """Zone UI Instagram: alto, caption basso, colonna pulsanti destra (reel)."""
    d = ImageDraw.Draw(im, "RGBA")
    w, h = im.size
    red = (255, 60, 60, 90)
    if kind == "reel":
        d.rectangle([0, 0, w, int(h * 0.075)], fill=red)            # alto
        d.rectangle([0, int(h * 0.80), w, h], fill=red)             # caption
        d.rectangle([int(w * 0.86), int(h * 0.55), w, int(h * 0.82)], fill=red)
    else:
        d.rectangle([0, int(h * 0.92), w, h], fill=red)
    return im

def contact_sheet(frames):
    w = max(f.width for _, f in frames)
    h = max(f.height for _, f in frames)
    sheet = Image.new("RGB", (w * len(frames) + 8 * (len(frames) + 1), h + 40),
                      (18, 20, 17))
    d = ImageDraw.Draw(sheet)
    for i, (t, f) in enumerate(frames):
        x = 8 + i * (w + 8)
        sheet.paste(f, (x, 32))
        d.text((x + 4, 6), f"t={t}s 360px", font=font("medium", 16), fill=CREMA)
    return sheet

# ---------- comandi ----------
def add_common(ap):
    ap.add_argument("--preset", choices=list(PRESETS), help="preset salvato")
    ap.add_argument("--hook-en"); ap.add_argument("--hook-it")
    ap.add_argument("--tag")
    ap.add_argument("--scene-h", type=int, help="altezza scena in px nel frame")
    ap.add_argument("--scene-y", type=int, help="y della scena (default: centrata, reel leggermente alta)")
    ap.add_argument("--crop", choices=["none", "auto-scene"],
                    help="none=scena intera (default), auto-scene=crop centrale minimo per la scena")
    ap.add_argument("--crop-rect", help="crop esplicito x,y,w,h in px sorgente")
    ap.add_argument("--crop-x-frac", type=float, default=0.5,
                    help="posizione orizzontale del crop auto (0=sinistra, 0.5=centro, 1=destra)")
    ap.add_argument("--gamma", type=float, default=1.0, help="schiarita gamma (1.0 neutro, 1.18 menu v0.159)")
    ap.add_argument("--brightness", type=float, default=0.0, help="luminosita' eq (-1..1, 0.05=+5%%)")
    ap.add_argument("--saturation", type=float, default=1.0, help="colore (1.0 neutro, 1.03=+3%%)")
    ap.add_argument("--body-en", default=""); ap.add_argument("--body-it", default="")
    ap.add_argument("--build-note", default="", help="es. 'Menus from build v0.159.'")
    ap.add_argument("--hashtags", default="")
    ap.add_argument("--no-caption", action="store_true")

def resolve(args, kind):
    preset = PRESETS.get(args.preset, {}) if args.preset else {}
    if preset and preset.get("kind") not in (kind,):
        # carosello usa la composizione post; reel/post devono combaciare col preset
        if not (kind == "post" and preset.get("kind") == "carosello"):
            raise SystemExit(f"Preset {args.preset} e' per '{preset.get('kind')}', non per '{kind}'")
    cfg = dict(preset)
    for k in ("hook_en", "hook_it", "tag", "scene_h", "crop"):
        v = getattr(args, k, None)
        if v is not None:
            cfg[k] = v
    cfg.setdefault("crop", "none")
    cfg.setdefault("scene_h", 972 if kind == "reel" else 608)
    cfg.setdefault("hook_en", "WAR OR DEATH")
    cfg.setdefault("hook_it", "")
    cfg.setdefault("tag", "WAR OR DEATH")
    return cfg

def build_one(kind, inp, out, cfg, args, index_label=None):
    W, H = (1080, 1920) if kind == "reel" else (1080, 1080)
    scene_h = cfg["scene_h"]
    scene_y = args.scene_y if args.scene_y is not None else \
        (368 if kind == "reel" else 238)
    src_w, src_h, _ = src_size(inp)
    crop_rect = None
    if args.crop_rect:
        crop_rect = tuple(int(v) for v in args.crop_rect.split(","))
    crop_f, crop_desc, cw, ch = scene_geometry(
        src_w, src_h, W, scene_h, cfg["crop"], crop_rect, args.crop_x_frac)
    # se niente crop, la scena mantiene il suo rapporto: ricalcola altezza reale
    if not crop_f:
        scene_h = int(W * src_h / src_w) // 2 * 2
        scene_y = args.scene_y if args.scene_y is not None else \
            (368 if kind == "reel" else 238)
    lift = None
    if (args.gamma, args.brightness, args.saturation) != (1.0, 0.0, 1.0):
        lift = lift_filter(args.gamma, args.brightness, args.saturation)
    overlay = make_overlay(W, H, scene_y, scene_h, cfg["hook_en"], cfg["hook_it"],
                           cfg["tag"], index_label=index_label)
    out = Path(out); out.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(prefix="wod-") as td:
        ov = Path(td) / "overlay.png"
        overlay.save(ov)
        fc = compose_filter(W, H, scene_y, scene_h, crop_f, lift)
        cmd = ["ffmpeg", "-y", "-v", "error"]
        if kind != "reel":
            cmd += ["-loop", "1", "-t", "0.1"]
        cmd += ["-i", str(inp), "-i", str(ov), "-filter_complex", fc,
                "-map", "[outv]"]
        audio_desc = "nessun audio (immagine)"
        if kind == "reel":
            p = probe(inp)
            has_audio = any(s["codec_type"] == "audio" for s in p["streams"])
            if has_audio and not args.no_audio:
                gain = args.audio_gain_db
                cmd += ["-map", "0:a", "-af",
                        f"volume={gain}dB,alimiter=limit=0.89",
                        "-c:a", "aac", "-b:a", "160k", "-ar", "48000"]
                audio_desc = f"audio originale, volume {gain:+}dB con limiter"
            elif has_audio:
                cmd += ["-an"]; audio_desc = "audio rimosso su richiesta"
            else:
                audio_desc = "sorgente senza audio"
            cmd += ["-c:v", "libx264", "-preset", "slow", "-crf", "17",
                    "-pix_fmt", "yuv420p", "-r", "30",
                    "-movflags", "+faststart", str(out)]
        else:
            cmd += ["-frames:v", "1", "-q:v", "2", str(out)]
        run(cmd)
    report = {
        "tipo": kind, "input": str(inp), "sorgente": f"{src_w}x{src_h}",
        "frame": f"{W}x{H}", "scena_px": f"{W}x{scene_h}",
        "scena_quota_altezza_pct": round(100 * scene_h / H, 1),
        "crop": crop_desc,
        "schiarita": (f"gamma={args.gamma} brightness={args.brightness} "
                      f"saturation={args.saturation}" if lift else "nessuna"),
        "audio": audio_desc,
        "hook": f"{cfg['hook_en']} / {cfg['hook_it']}",
        "pubblicazione": "nessuna: carica Nicholas",
    }
    return report

def finish(report, out, kind, cfg, args):
    report = verify(out, kind, report)
    out = Path(out)
    if not args.no_caption:
        cap = make_caption(cfg["hook_en"], cfg["hook_it"], args.body_en,
                           args.body_it, args.build_note, args.hashtags)
        cap_path = out.with_name(out.stem + "-caption.txt")
        cap_path.write_text(cap, encoding="utf-8")
        report["caption"] = {"file": str(cap_path), "caratteri": len(cap)}
    rep_path = out.with_name(out.stem + "-report.json")
    rep_path.write_text(json.dumps(report, indent=2, ensure_ascii=False),
                        encoding="utf-8")
    print(json.dumps(report, indent=2, ensure_ascii=False))
    return report

def cmd_reel(args):
    cfg = resolve(args, "reel")
    report = build_one("reel", args.input, args.out, cfg, args)
    if args.cover_at is not None:
        cover = Path(args.out).with_name(Path(args.out).stem + "-copertina.jpg")
        run(["ffmpeg", "-y", "-v", "error", "-ss", str(args.cover_at),
             "-i", str(args.out), "-frames:v", "1", "-q:v", "2", str(cover)])
        report["copertina"] = {"file": str(cover), "a_secondi": args.cover_at}
    finish(report, args.out, "reel", cfg, args)

def cmd_post(args):
    cfg = resolve(args, "post")
    report = build_one("post", args.input, args.out, cfg, args)
    finish(report, args.out, "post", cfg, args)

def cmd_carosello(args):
    cfg = resolve(args, "post")
    outdir = Path(args.outdir); outdir.mkdir(parents=True, exist_ok=True)
    items = []
    for raw in args.item:
        parts = raw.split("|")
        items.append((parts[0], parts[1] if len(parts) > 1 else cfg["hook_en"],
                      parts[2] if len(parts) > 2 else cfg["hook_it"]))
    reports, thumbs = [], []
    for i, (inp, hen, hit) in enumerate(items, 1):
        c = dict(cfg, hook_en=hen, hook_it=hit)
        out = outdir / f"{i:02d}-post-1080.jpg"
        rep = build_one("post", inp, out, c, args,
                        index_label=f"{i}/{len(items)}")
        rep = verify(out, "post", rep)
        reports.append(rep)
        thumbs.append((f"{i}/{len(items)}",
                       Image.open(out).convert("RGB").resize((270, 270))))
    sheet = contact_sheet([(t, im) for t, im in thumbs])
    sheet_path = outdir / "carosello-contatto.jpg"
    sheet.save(sheet_path, quality=90)
    cap = make_caption(cfg["hook_en"], cfg["hook_it"], args.body_en,
                       args.body_it, args.build_note, args.hashtags)
    (outdir / "caption.txt").write_text(cap, encoding="utf-8")
    summary = {"tipo": "carosello", "slide": len(items),
               "contact_sheet": str(sheet_path),
               "caption": str(outdir / "caption.txt"),
               "dettagli": reports, "pubblicazione": "nessuna: carica Nicholas"}
    (outdir / "report.json").write_text(
        json.dumps(summary, indent=2, ensure_ascii=False), encoding="utf-8")
    print(json.dumps({k: v for k, v in summary.items() if k != "dettagli"},
                     indent=2, ensure_ascii=False))

def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    r = sub.add_parser("reel", help="video -> reel 1080x1920")
    r.add_argument("--input", required=True); r.add_argument("--out", required=True)
    r.add_argument("--cover-at", type=float, help="secondo per la copertina")
    r.add_argument("--audio-gain-db", type=float, default=3.0)
    r.add_argument("--no-audio", action="store_true")
    add_common(r); r.set_defaults(fn=cmd_reel)
    p = sub.add_parser("post", help="screenshot -> post 1080x1080")
    p.add_argument("--input", required=True); p.add_argument("--out", required=True)
    add_common(p); p.set_defaults(fn=cmd_post)
    c = sub.add_parser("carosello", help="piu' screenshot -> slide numerate")
    c.add_argument("--item", action="append", required=True,
                   help="'img.png|HOOK EN|Hook IT' ripetibile, in ordine")
    c.add_argument("--outdir", required=True)
    add_common(c); c.set_defaults(fn=cmd_carosello)
    args = ap.parse_args()
    args.fn(args)

if __name__ == "__main__":
    main()
