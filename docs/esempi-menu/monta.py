
import sys, os
from PIL import Image, ImageFilter, ImageDraw
import numpy as np
D, n = sys.argv[1:3]; p = Image.open(f"{D}/p_{n}.png").convert("RGBA").resize((1920, 1080), 3); b = Image.open(f"{D}/base.png").convert("RGB")
fo = b.filter(ImageFilter.GaussianBlur(5)).point(lambda v: v * .38); a = Image.new("L", b.size); ImageDraw.Draw(a).rectangle((0, 0, 660, 1080), fill=255); a = a.filter(ImageFilter.GaussianBlur(18))
base = np.asarray(b, float); m = np.asarray(a, float)[..., None] / 255; r = base * m + np.asarray(fo, float) * (1 - m); r[1028:] = base[1028:]
o = np.asarray(p.split()[3].filter(ImageFilter.GaussianBlur(24)), float); o = np.roll(np.roll(o, 14, 0), 6, 1)[..., None] / 255 * np.clip((np.arange(1920) - 640) / 60, 0, 1)[None, :, None]; o[1028:] = 0; r *= 1 - .75 * o
q = np.asarray(p, float); al = q[..., 3:] / 255; r = r * (1 - al) + q[..., :3] * al
l = np.clip(q[..., :3] - 205, 0, 50) * al; g = np.stack([np.asarray(Image.fromarray(l[..., k].astype("u1")).filter(ImageFilter.GaussianBlur(14)), float) for k in range(3)], -1); r = 255 - (255 - np.clip(r, 0, 255)) * (1 - np.clip(g * 1.1, 0, 200) / 255)
Image.fromarray(np.clip(r, 0, 255).astype("u1")).save(f"{D}/e_{n}.png")
