#!/usr/bin/env python3
"""WAR OR DEATH — genera un reel Instagram da manifest + clip/screenshot.

Uso:
  python3 make_reel.py --manifest ../queue/R1-cover-is-temporary.json \
      --input ../../inbox/R1.mp4 --outdir ../../outputs/R1

Nessuna pubblicazione: produce solo reel, cover, caption e report locali.
Richiede ffmpeg/ffprobe e Pillow. La scena occupa 1120/1920 px (58,3%):
banner sottile sopra, inglese grande e italiano piccolo sotto, fuori scena.
Ogni crop e dichiarato nel report; nessuno zoom/pan nascosto.
"""
import argparse, json, math, shutil, subprocess, sys, textwrap
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

W, H, SCENE_Y, SCENE_H = 1080, 1920, 235, 1120
THEMES = {
    "warehouse": ((35, 42, 31), (214, 164, 65)),
    "zombie": ((24, 34, 28), (151, 196, 91)),
    "pov": ((25, 34, 45), (111, 190, 224)),
    "cards": ((43, 34, 52), (205, 164, 255)),
    "medic": ((38, 43, 43), (235, 235, 220)),
    "coop": ((40, 36, 28), (232, 126, 76)),
    "default": ((32, 36, 32), (214, 164, 65)),
}
FONT_CANDIDATES = [
    "/usr/share/fonts/truetype/noto/NotoSansCondensed-Bold.ttf",
    "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
]

def font(size):
    for p in FONT_CANDIDATES:
        if Path(p).exists():
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()

def run(cmd):
    print("+", " ".join(map(str, cmd)))
    subprocess.run(cmd, check=True)

def probe(path):
    out = subprocess.check_output([
        "ffprobe", "-v", "error", "-show_entries",
        "stream=codec_type,width,height,r_frame_rate:format=duration",
        "-of", "json", str(path)], text=True)
    d = json.loads(out)
    streams = d.get("streams", [])
    video = next((s for s in streams if s.get("codec_type") == "video"), {})
    return {
        "duration": float(d.get("format", {}).get("duration") or 0),
        "width": int(video.get("width") or 0),
        "height": int(video.get("height") or 0),
        "has_audio": any(s.get("codec_type") == "audio" for s in streams),
    }

def fit_font(draw, text, max_w, start, min_size=34):
    size = start
    while size > min_size:
        f = font(size)
        if draw.textbbox((0, 0), text, font=f)[2] <= max_w:
            return f
        size -= 4
    return font(min_size)

def overlay_png(manifest, path):
    bg, accent = THEMES.get(manifest.get("theme", "default"), THEMES["default"])
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W, SCENE_Y], fill=bg + (255,))
    d.rectangle([0, SCENE_Y + SCENE_H, W, H], fill=(18, 20, 18, 255))
    d.rectangle([0, SCENE_Y - 8, W, SCENE_Y], fill=accent + (255,))
    d.rectangle([0, SCENE_Y + SCENE_H, W, SCENE_Y + SCENE_H + 8], fill=accent + (255,))
    # rivetti + tag serie
    for x in (28, W - 28):
        d.ellipse([x - 7, 24, x + 7, 38], fill=accent + (255,))
    tag = (manifest.get("series") or "WAR OR DEATH").upper()
    d.text((54, 24), tag, font=font(34), fill=accent + (255,))
    d.text((W - 54, 24), "WAR OR DEATH", font=font(34), fill=(240, 240, 230, 255), anchor="ra")
    hook_en = manifest["hook_en"].upper()
    hook_it = manifest.get("hook_it", "")
    d.text((W // 2, 78), hook_en, font=fit_font(d, hook_en, 980, 76), fill=(255, 255, 255, 255), anchor="ma")
    if hook_it:
        d.text((W // 2, 168), hook_it, font=fit_font(d, hook_it, 900, 40, 28), fill=(220, 220, 205, 255), anchor="ma")
    y = SCENE_Y + SCENE_H + 42
    for line in textwrap.wrap(manifest.get("body_en", ""), 34)[:3]:
        d.text((W // 2, y), line, font=fit_font(d, line, 940, 54), fill=(255, 255, 255, 255), anchor="ma")
        y += 64
    y += 8
    for line in textwrap.wrap(manifest.get("body_it", ""), 48)[:3]:
        d.text((W // 2, y), line, font=fit_font(d, line, 900, 38, 28), fill=(205, 208, 195, 255), anchor="ma")
        y += 46
    d.text((W // 2, H - 92), "5V5 TURN-BASED TACTICS · PC", font=font(36), fill=accent + (255,), anchor="ma")
    img.save(path)

def caption_text(m):
    tags = " ".join(m.get("hashtags", []))
    parts = [m["hook_en"].upper() + ".", m.get("hook_it", ""), "",
             m.get("caption_en", m.get("body_en", "")),
             m.get("caption_it", m.get("body_it", "")), "",
             m.get("question_en", ""), m.get("question_it", ""), "",
             "WAR OR DEATH — 5v5 turn-based tactics, indie PC game in development.",
             tags]
    return "\n".join(p for p in parts if p is not None).strip() + "\n"

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--manifest", required=True)
    ap.add_argument("--input", help="clip/screenshot singolo; sovrascrive segments[0].file")
    ap.add_argument("--outdir", required=True)
    ap.add_argument("--dry-run", action="store_true", help="valida e scrive solo report/caption")
    a = ap.parse_args()
    for exe in ("ffmpeg", "ffprobe"):
        if not shutil.which(exe):
            sys.exit(f"Manca {exe}")
    mpath = Path(a.manifest).resolve()
    m = json.loads(mpath.read_text(encoding="utf-8"))
    required = ["id", "hook_en", "body_en", "build", "source_type"]
    missing = [k for k in required if not m.get(k)]
    if missing:
        sys.exit("Manifest incompleto: " + ", ".join(missing))
    segments = m.get("segments") or [{}]
    seg = dict(segments[0])
    src = Path(a.input).resolve() if a.input else (mpath.parent / seg.get("file", "")).resolve()
    if not src.exists():
        sys.exit(f"Materiale non trovato: {src}\nMetti la clip in social/instagram/inbox/ e passa --input.")
    info = probe(src)
    if not info["width"] or not info["height"]:
        sys.exit("Sorgente senza video/immagine leggibile")
    start = float(seg.get("start", 0))
    duration = float(m.get("duration") or seg.get("duration") or min(info["duration"] or 10, 12))
    duration = max(3.0, min(duration, 30.0))
    # crop centrale dichiarato per riempire la scena 1080x1180 senza deformare
    target_ratio = W / SCENE_H
    src_ratio = info["width"] / info["height"]
    if src_ratio > target_ratio:
        crop_w = int(info["height"] * target_ratio); crop_h = info["height"]
    else:
        crop_w = info["width"]; crop_h = int(info["width"] / target_ratio)
    crop_x = (info["width"] - crop_w) // 2
    crop_y = (info["height"] - crop_h) // 2
    outdir = Path(a.outdir).resolve(); outdir.mkdir(parents=True, exist_ok=True)
    overlay = outdir / "overlay.png"
    overlay_png(m, overlay)
    caption = caption_text(m)
    (outdir / "caption.txt").write_text(caption, encoding="utf-8")
    report = {
        "id": m["id"], "build": m["build"], "source_type": m["source_type"],
        "source": str(src), "source_size": [info["width"], info["height"]],
        "source_duration": info["duration"], "start": start, "duration": duration,
        "output_size": [W, H], "scene_y": SCENE_Y, "scene_height": SCENE_H,
        "scene_percent": round(SCENE_H / H * 100, 1),
        "crop": {"x": crop_x, "y": crop_y, "w": crop_w, "h": crop_h},
        "brightening": "none", "audio": "original + limiter" if info["has_audio"] else "silent AAC",
        "caption_chars": len(caption), "hashtags": m.get("hashtags", []),
        "safe_zones": {"top_banner_px": SCENE_Y, "bottom_text_from_px": SCENE_Y + SCENE_H,
                       "note": "testo fuori scena; controllare comunque a misura telefono"},
        "publication": "NOT PUBLISHED - serve ok esplicito Nicholas sul singolo reel",
        "quality_note": m.get("quality_note", "Qualita pari alla capture sorgente; nessun claim oltre la sorgente."),
    }
    if a.dry_run:
        (outdir / "report.json").write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
        print(json.dumps(report, indent=2, ensure_ascii=False)); return
    reel = outdir / f"{m['id']}.mp4"
    vf = (f"crop={crop_w}:{crop_h}:{crop_x}:{crop_y},scale={W}:{SCENE_H}:flags=lanczos,"
          f"pad={W}:{H}:0:{SCENE_Y}:color=0x121412,fps=30,format=yuv420p[base];"
          f"[base][1:v]overlay=0:0[v]")
    is_image = src.suffix.lower() in {".png", ".jpg", ".jpeg", ".webp"}
    cmd = ["ffmpeg", "-y"]
    if is_image:
        cmd += ["-loop", "1", "-framerate", "30"]
    cmd += ["-ss", str(start), "-t", str(duration), "-i", str(src),
            "-loop", "1", "-i", str(overlay)]
    if not info["has_audio"]:
        cmd += ["-f", "lavfi", "-t", str(duration), "-i",
                "anullsrc=channel_layout=stereo:sample_rate=48000"]
    cmd += ["-filter_complex", vf, "-map", "[v]"]
    if info["has_audio"]:
        cmd += ["-map", "0:a", "-af", "volume=3dB,alimiter=limit=0.95", "-c:a", "aac", "-b:a", "160k"]
    else:
        cmd += ["-map", "2:a", "-c:a", "aac", "-b:a", "96k"]
    cmd += ["-t", str(duration), "-c:v", "libx264", "-crf", "18", "-preset", "medium",
            "-movflags", "+faststart", str(reel)]
    run(cmd)
    cover_at = min(float(m.get("cover_at", 1.0)), max(0.1, duration - 0.2))
    frame = outdir / "cover-frame.png"
    run(["ffmpeg", "-y", "-ss", str(cover_at), "-i", str(reel), "-frames:v", "1", str(frame)])
    cover = Image.open(frame).convert("RGB")
    d = ImageDraw.Draw(cover)
    cover_text = (m.get("cover_text") or m["hook_en"]).upper()
    d.text((W // 2, H - 215), cover_text, font=fit_font(d, cover_text, 960, 84), fill=(255, 255, 255), anchor="ma")
    cover.save(outdir / "cover.jpg", quality=92)
    out_info = probe(reel)
    report["output"] = str(reel); report["output_probe"] = out_info
    report["cover"] = str(outdir / "cover.jpg")
    (outdir / "report.json").write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    print(f"OK reel={reel} cover={outdir/'cover.jpg'} caption={outdir/'caption.txt'} report={outdir/'report.json'}")

if __name__ == "__main__":
    main()
