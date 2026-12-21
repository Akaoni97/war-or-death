"""Genera le texture del diorama. Tutto procedurale: nessuna immagine esterna.

    python3 tools/diorama/make_textures.py      (servono numpy e pillow)

Pavimenti: 4 strati (cemento, parquet, asfalto, terra), 4x4 celle per texture.
Le fughe cadono sul bordo delle celle: la griglia di gioco fa parte del materiale.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

OUT = Path(__file__).resolve().parents[2] / "assets/diorama/textures"
N = 1024
CELL = N // 4
rng = np.random.default_rng(7)
YY, XX = np.mgrid[0:N, 0:N]


def noise(low, high, power=1.0, stretch=(1, 1)):
    """Rumore ripetibile senza giunte, 0..1, con frequenze tra low e high cicli."""
    fy = np.fft.fftfreq(N) * N * stretch[0]
    fx = np.fft.rfftfreq(N) * N * stretch[1]
    f = np.hypot(fy[:, None], fx[None, :])
    gain = np.where((f >= low) & (f <= high), 1.0 / np.maximum(f, 1) ** power, 0)
    out = np.fft.irfft2(np.fft.rfft2(rng.standard_normal((N, N))) * gain, s=(N, N))
    return np.clip(0.5 + out / (out.std() * 5), 0, 1)


def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, t):
    a, b = np.asarray(a, float), np.asarray(b, float)
    return a + (b - a) * t[..., None]


def voronoi_edges(count):
    """Distanza dal confine tra le due celle di Voronoi piu vicine, ripetibile."""
    pts = rng.random((count, 2)) * N
    first = np.full((N, N), 1e9)
    second = first.copy()
    for py, px in pts:
        dy = np.abs(YY - py)
        dx = np.abs(XX - px)
        d = np.hypot(np.minimum(dy, N - dy), np.minimum(dx, N - dx))
        second = np.where(d < first, first, np.minimum(second, d))
        first = np.minimum(first, d)
    return second - first


def per_cell(low, high):
    return np.kron(rng.uniform(low, high, (4, 4)), np.ones((CELL, CELL)))


def cell_edge():
    """Distanza in pixel dal bordo di cella piu vicino."""
    return np.minimum(np.minimum(XX % CELL, CELL - 1 - XX % CELL), np.minimum(YY % CELL, CELL - 1 - YY % CELL))


def normal_map(height, strength):
    dx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * strength
    dy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(height)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return n * 0.5 + 0.5


def to_image(array):
    return Image.fromarray((np.clip(array, 0, 1) * 255 + 0.5).astype(np.uint8))


def concrete():
    wobble = (noise(4, 40) - 0.5) * 5
    edge = cell_edge() + wobble
    groove = 1 - step(3, 8, edge)
    big, mid, fine = noise(1, 6), noise(6, 60, 0.8), noise(80, 500, 0.3)
    crack = (1 - step(0.4, 2.2, voronoi_edges(26) + (noise(10, 90) - 0.5) * 10)) * step(0.50, 0.62, noise(1, 5))
    pits = step(0.72, 0.80, noise(60, 220, 0.2))
    tone = 0.44 + per_cell(-0.045, 0.045) + (big - 0.5) * 0.20 + (mid - 0.5) * 0.14 + (fine - 0.5) * 0.10
    color = mix((0.90, 0.90, 0.86), (1.0, 0.95, 0.84), big) * tone[..., None]
    stain = step(0.62, 0.80, noise(2, 9))
    color = color * (1 - 0.28 * stain[..., None] * np.array([0.8, 1.0, 1.2]))
    # Spigoli delle lastre schiariti dall'usura, fughe scure.
    worn = step(8, 12, edge) * (1 - step(12, 22, edge)) * step(0.45, 0.6, mid)
    color += worn[..., None] * 0.09
    color *= (1 - 0.68 * groove - 0.55 * crack * (1 - groove) - 0.22 * pits)[..., None]
    height = 0.6 * (1 - groove) - 0.35 * crack - 0.15 * pits + 0.10 * mid + 0.05 * fine
    return color, 0.86 - 0.25 * stain + 0.1 * groove, height, 5


def parquet():
    planks = 6
    width = CELL / planks
    turned = ((XX // CELL) + (YY // CELL)) % 2 == 1
    across = np.where(turned, XX, YY) % CELL
    index = np.minimum((across // width).astype(int), planks - 1)
    tone_table = rng.uniform(0.78, 1.14, (4, 4, planks))
    hue_table = rng.uniform(0, 1, (4, 4, planks))
    where = (YY // CELL, XX // CELL, index)
    grain_x, grain_y = noise(3, 260, 0.7, (0.06, 1)), noise(3, 260, 0.7, (1, 0.06))
    # Venature parallele alla doga: poche frequenze lungo, molte di traverso.
    grain = np.where(turned, grain_y, grain_x)
    gap = np.minimum(across % width, width - across % width)
    seam = 1 - step(0.8, 2.6, gap)
    groove = 1 - step(2, 5, cell_edge())
    scratch = step(0.70, 0.76, noise(20, 200, 0.4, (1, 0.12))) * step(0.5, 0.7, noise(2, 8))
    dirt = noise(1, 10)
    color = mix((0.45, 0.30, 0.18), (0.60, 0.44, 0.29), hue_table[where])
    color = color * (tone_table[where] * (0.70 + 0.55 * grain))[..., None]
    color = mix(color, np.ones(3) * np.array([0.72, 0.60, 0.46]), 0.25 * scratch)
    color *= (1 - 0.30 * step(0.55, 0.8, dirt))[..., None]
    color *= (1 - 0.60 * seam)[..., None] * (1 - 0.65 * groove)[..., None]
    height = 0.45 * (1 - np.maximum(seam, groove)) + 0.14 * grain - 0.05 * scratch
    return color, 0.42 + 0.28 * grain + 0.2 * step(0.5, 0.8, dirt), height, 4


def asphalt():
    gravel = noise(120, 480, 0.1)
    big, mid = noise(1, 6), noise(6, 50, 0.8)
    stones = step(0.60, 0.72, gravel)
    crack = (1 - step(0.5, 2.6, voronoi_edges(18) + (noise(8, 80) - 0.5) * 14)) * step(0.46, 0.60, noise(1, 5))
    patch = step(0.60, 0.63, noise(1, 4))
    tone = 0.27 + (big - 0.5) * 0.12 + (mid - 0.5) * 0.09 + (gravel - 0.5) * 0.20
    color = np.ones(3) * np.array([0.97, 0.99, 1.04]) * tone[..., None]
    color += stones[..., None] * np.array([0.10, 0.095, 0.085])
    color *= (1 - 0.25 * patch)[..., None]
    # Segni di gesso consumati sul bordo cella: la griglia resta leggibile all'aperto.
    line = (1 - step(2.2, 4.2, cell_edge())) * step(0.30, 0.50, noise(12, 160, 0.4))
    color = mix(color, np.array([0.70, 0.70, 0.66]), 0.60 * line)
    color *= (1 - 0.6 * crack)[..., None]
    height = 0.30 * gravel + 0.1 * mid - 0.4 * crack
    return color, 0.92 - 0.12 * patch - 0.1 * line, height, 4


def dirt():
    big, mid, fine = noise(1, 6), noise(6, 60, 0.7), noise(60, 480, 0.2)
    grass = step(0.44, 0.60, 0.6 * big + 0.4 * mid)
    blades = noise(60, 420, 0.1, (0.35, 1))
    pebble = step(0.70, 0.78, noise(40, 160, 0.1)) * (1 - grass)
    ground = mix((0.27, 0.20, 0.13), (0.46, 0.36, 0.24), mid) * (0.75 + 0.5 * fine)[..., None]
    ground = mix(ground, np.array([0.56, 0.52, 0.45]), pebble * 0.8)
    green = mix((0.19, 0.21, 0.10), (0.43, 0.43, 0.24), blades) * (0.75 + 0.5 * mid)[..., None]
    color = ground * (1 - grass)[..., None] + green * grass[..., None]
    height = 0.3 * mid + 0.25 * fine + 0.45 * grass * blades + 0.25 * pebble
    return color, 0.95 + 0 * big, height, 6


def save_floors():
    colors, normals = [], []
    for make in (concrete, parquet, asphalt, dirt):
        color, rough, height, strength = make()
        # Rugosita nel canale alfa.
        colors.append(np.dstack([color, np.clip(rough, 0.05, 1)]))
        normals.append(normal_map(height, strength))
    to_image(np.vstack(colors)).save(OUT / "floors_albedo.webp", quality=90, method=6)
    to_image(np.vstack(normals)).save(OUT / "floors_normal.webp", quality=90, method=6)


def save_table():
    """Legno scuro lucidato: cornice del plastico e tavolo sotto."""
    warp = (noise(1, 5) - 0.5) * 90
    rings = 0.5 + 0.5 * np.sin((YY + warp) * 2 * np.pi / N * 14)
    grain = noise(4, 400, 0.6, (0.05, 1))
    color = mix((0.16, 0.085, 0.045), (0.37, 0.215, 0.115), np.clip(0.16 * rings + 1.0 * (grain - 0.15), 0, 1))
    pores = step(0.66, 0.74, noise(80, 480, 0.1, (0.06, 1)))
    color *= (1 - 0.4 * pores)[..., None]
    rough = 0.42 + 0.25 * grain + 0.2 * pores
    to_image(np.dstack([color, rough])).resize((512, 512), Image.LANCZOS).save(OUT / "wood_albedo.webp", quality=90, method=6)


def save_grain():
    """Dettaglio neutro, moltiplicato sui colori dipinti dei modelli."""
    g = 0.5 + (noise(4, 30, 0.6) - 0.5) * 0.7 + (noise(40, 300, 0.2) - 0.5) * 0.6
    to_image(np.clip(g, 0, 1)).resize((256, 256), Image.LANCZOS).save(OUT / "grain.webp", quality=90, method=6)


def save_decals():
    """Atlante 4x4 di segni a terra, piatti: non sembrano mai coperture."""
    size = 256
    atlas = Image.new("RGBA", (size * 4, size * 4), (0, 0, 0, 0))
    wear = noise(6, 200, 0.5)[:size, :size]
    font_path = "/usr/share/fonts/truetype/dejavu/DejaVuSansCondensed-Bold.ttf"
    if not Path(font_path).exists():
        font_path = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"

    def put(slot, color, alpha):
        layer = np.dstack([np.broadcast_to(color, (size, size, 3)), alpha])
        atlas.paste(to_image(layer), ((slot % 4) * size, (slot // 4) * size))

    def drawn(draw_it):
        mask = Image.new("L", (size, size), 0)
        draw_it(ImageDraw.Draw(mask))
        return np.asarray(mask.filter(ImageFilter.GaussianBlur(0.8)), float) / 255

    worn = step(0.22, 0.34, wear)
    y, x = np.mgrid[0:size, 0:size]
    r = np.hypot(x - size / 2, y - size / 2) / (size / 2)
    blob = noise(2, 30, 1.0)[:size, :size]
    # 0-1 macchie d'olio, 2 strisce di pericolo, 3 linea, 4 freccia, 5-8 scritte, 9 fogli, 10 gomme, 11 tombino, 12 detriti
    put(0, (0.03, 0.03, 0.035), 0.75 * (1 - step(0.35, 0.62, r + (blob - 0.5) * 0.8)))
    put(1, (0.16, 0.09, 0.05), 0.55 * (1 - step(0.35, 0.68, r + (blob[::-1] - 0.5) * 0.8)))
    stripes = ((x + y) // 32) % 2
    band = step(92, 95, y) * (1 - step(161, 164, y))
    put(2, np.where(stripes[..., None] == 1, (0.93, 0.70, 0.10), (0.07, 0.07, 0.07)), band * worn * 0.92)
    put(3, (0.90, 0.87, 0.78), step(118, 121, y) * (1 - step(135, 138, y)) * worn * 0.85)
    put(4, (0.93, 0.75, 0.15), worn * 0.9 * drawn(lambda d: (
        d.rectangle((108, 110, 148, 236), 255), d.polygon([(128, 20), (206, 116), (50, 116)], 255))))
    for slot, text, height in ((5, "A1", 170), (6, "B2", 170), (7, "MAG", 104), (8, "STOP", 88)):
        font = ImageFont.truetype(font_path, height)
        put(slot, (0.90, 0.86, 0.74), worn * 0.85 * drawn(
            lambda d, t=text, f=font: d.text((size / 2, size / 2), t, 255, font=f, anchor="mm")))
    papers = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    for i in range(7):
        sheet = Image.new("RGBA", (50, 68), (232, 228, 214, 255))
        pen = ImageDraw.Draw(sheet)
        for line in range(6 + i % 4):
            pen.line((7, 9 + line * 6, 43 - (line * 7 + i * 5) % 18, 9 + line * 6), (110, 112, 120, 255), 2)
        sheet = sheet.rotate(float(rng.uniform(0, 360)), expand=True, resample=Image.BICUBIC)
        spot = rng.uniform(10, 160, 2).astype(int)
        shade = Image.new("RGBA", sheet.size, (0, 0, 0, 0))
        shade.putalpha(sheet.getchannel("A").point(lambda v: v // 3))
        papers.alpha_composite(shade, (int(spot[0]) + 4, int(spot[1]) + 4))
        papers.alpha_composite(sheet, (int(spot[0]), int(spot[1])))
    atlas.paste(papers, (size, size * 2))
    tread = ((y + (np.abs(x % 128 - 64) // 3) * 2) // 9) % 2
    lanes = step(34, 38, x % 128) * (1 - step(90, 94, x % 128))
    put(10, (0.05, 0.05, 0.05), 0.50 * lanes * (0.35 + 0.65 * tread) * worn)
    rim = 1 - step(0.74, 0.76, r)
    slots = ((x // 14) % 2) * (1 - step(0.58, 0.60, r))
    metal = 0.30 + 0.16 * step(0.62, 0.66, r) - 0.24 * slots + (wear - 0.5) * 0.12
    put(11, np.repeat(metal[..., None], 3, 2) * (1.0, 0.95, 0.88), rim)
    bits = drawn(lambda d: [d.polygon([(cx + rng.uniform(-s, s), cy + rng.uniform(-s, s)) for _ in range(5)], 255)
                            for cx, cy, s in zip(rng.normal(128, 50, 60), rng.normal(128, 50, 60), rng.uniform(2, 9, 60))])
    put(12, np.repeat((0.42 + 0.35 * wear)[..., None], 3, 2) * (1.0, 0.93, 0.84), bits)
    atlas.save(OUT / "decals.webp", quality=90, method=6)


if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    save_floors()
    save_table()
    save_grain()
    save_decals()
    for path in sorted(OUT.glob("*.webp")):
        print(path.name, Image.open(path).size, path.stat().st_size // 1024, "KB")
