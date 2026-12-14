#!/usr/bin/env python3
"""v12 textures: copy v11, soften grass toward reference painting
(pale warm yellow-green, blue-green shade pools, fine soft strokes),
waterfall soft blue-white blurred streaks + fine foam, softer tuft.
No external assets."""
import os, shutil
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance, ImageDraw

BASE = os.path.expanduser("~/workspace/millbrook-hero")
SRC = os.path.join(BASE, "textures_v11")
DST = os.path.join(BASE, "textures_v12")
os.makedirs(DST, exist_ok=True)
for f in os.listdir(SRC):
    shutil.copy(os.path.join(SRC, f), os.path.join(DST, f))

def tile_noise(s, cells, rs):
    small = rs.normal(0, 1, (cells, cells)).astype(np.float32)
    n = np.asarray(Image.fromarray(
        ((small - small.min()) / (small.ptp() + 1e-6) * 255).astype("uint8")
    ).resize((s, s), Image.BICUBIC)).astype(np.float32) / 255.0 - 0.5
    return (n + np.roll(n, s // 2, axis=0) + np.roll(n, s // 2, axis=1)
            + np.roll(np.roll(n, s // 2, axis=0), s // 2, axis=1)) / 4.0

def grass_soften(name, bright, seed):
    im = Image.open(os.path.join(SRC, name)).convert("RGB")
    im = im.filter(ImageFilter.GaussianBlur(1.1))
    im = ImageEnhance.Color(im).enhance(0.88)
    a = np.asarray(im).astype(np.float32)
    s = a.shape[0]
    rs = np.random.RandomState(seed)
    a *= np.array([1.28, 1.24, 0.88], np.float32) * bright
    a = a * 0.62 + np.array([152, 158, 92], np.float32) * 0.38
    sun = tile_noise(s, 4, rs) + 0.6 * tile_noise(s, 9, rs)
    shade = tile_noise(s, 5, rs) + 0.6 * tile_noise(s, 12, rs)
    a *= 1 + np.clip(sun, 0, None)[..., None] * np.array([0.34, 0.26, -0.10], np.float32)
    a *= 1 + np.clip(shade, 0, None)[..., None] * np.array([-0.30, -0.10, 0.22], np.float32)
    im = Image.fromarray(np.clip(a, 0, 255).astype("uint8"))
    d = ImageDraw.Draw(im, "RGBA")
    r = np.random.RandomState(seed + 100)
    for _ in range(14000):
        x, y = r.rand() * s, r.rand() * s
        ln = r.uniform(2.5, 7); dx = r.uniform(-2.0, 2.0)
        t = r.rand()
        col = (int(130 + 100 * t), int(145 + 80 * t), int(66 + 40 * t),
               int(40 + 80 * r.rand()))
        for ox in (-s, 0, s):
            for oy in (-s, 0, s):
                d.line([x + ox, y + oy, x + dx + ox, y - ln + oy], fill=col, width=1)
    im = im.filter(ImageFilter.GaussianBlur(0.55))
    im.save(os.path.join(DST, name), optimize=True)
    print(name, "grass softened")

grass_soften("grass_tile.png", 1.02, 41)
grass_soften("ground_mid.png", 1.02, 42)
grass_soften("ground_bottom.png", 0.97, 43)
grass_soften("ground_top.png", 1.05, 44)

w, h = 512, 1024
rs = np.random.RandomState(51)
base = np.zeros((h, w, 3), np.float32)
base[:] = (196, 222, 236)
yy = np.linspace(0, 1, h)[:, None, None]
for scale, amp in [(3, 26), (8, 24), (20, 17), (55, 10), (130, 6)]:
    n = rs.normal(0, 1, scale + 2)
    streak = np.asarray(Image.fromarray(
        ((n - n.min()) / (n.ptp() + 1e-6) * 255).astype("uint8")[None, :]
    ).resize((w, 1), Image.BICUBIC)).astype(np.float32)[0] / 255.0 - 0.5
    shift = (np.sin(np.arange(h)[:, None] / h * 5.0 + scale) *
             (10 - scale * 0.04)).astype(int)
    cols = (np.arange(w)[None, :] + shift) % w
    base += (streak[cols] * amp)[..., None] * np.array([0.78, 0.90, 1.06])
im = Image.fromarray(np.clip(base, 0, 255).astype("uint8"))
base = np.asarray(im.filter(ImageFilter.GaussianBlur(1.6))).astype(np.float32)
threads = np.asarray(Image.fromarray(
    (rs.rand(1, 160) * 255).astype("uint8")).resize((w, 1), Image.BILINEAR)
).astype(np.float32)[0] / 255.0
base -= (np.clip(threads - 0.72, 0, 1) * 95)[None, :, None] * np.array([0.9, 0.85, 0.7])
base = base * (1 - 0.42 * yy ** 1.7) + 250 * (0.42 * yy ** 1.7)
for cells, amp in [((110, 55), 0.75), ((260, 130), 0.5), ((520, 260), 0.32)]:
    foam_n = np.asarray(Image.fromarray(
        (rs.rand(*cells) * 255).astype("uint8")).resize((w, h), Image.BICUBIC)
    ).astype(np.float32) / 255.0
    foam = np.clip((foam_n - 0.42) * 2.0, 0, 1) * \
        np.clip((yy[..., 0] - 0.40) / 0.60, 0, 1) ** 1.5 * amp
    base = base * (1 - foam[..., None]) + 253 * foam[..., None]
alpha = np.ones((h, w), np.float32) * 0.985
edge = np.minimum(np.arange(w), np.arange(w)[::-1]) / (w * 0.075)
alpha *= np.clip(edge, 0, 1)[None, :] ** 0.55
top = np.clip(np.arange(h) / (h * 0.05), 0, 1)
alpha *= (0.55 + 0.45 * top)[:, None]
rgba = np.dstack([np.clip(base, 0, 255), alpha * 255]).astype("uint8")
Image.fromarray(rgba, "RGBA").resize((384, 768), Image.LANCZOS).save(os.path.join(DST, "waterfall.png"), optimize=True)
print("waterfall.png", rgba.shape)

im = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
r = np.random.RandomState(61)
for _ in range(340):
    x0 = 128 + r.normal(0, 46)
    lean = r.uniform(-58, 58)
    hgt = r.uniform(105, 240)
    t = r.rand()
    segs = 10
    prev = None
    for k in range(segs + 1):
        f = k / segs
        x = x0 + lean * f ** 1.8
        y = 256 - hgt * f
        col = (int(82 + 118 * t + 40 * f), int(112 + 88 * t + 30 * f),
               int(44 + 36 * t), int(255 * (1 - 0.55 * f ** 2)))
        if prev is not None:
            d.line([prev, (x, y)], fill=col, width=max(1, int(3.2 * (1 - f))))
        prev = (x, y)
im = im.filter(ImageFilter.GaussianBlur(0.85))
im.save(os.path.join(DST, "tuft_blades.png"), optimize=True)
print("tuft_blades.png")
print("total MB", round(sum(os.path.getsize(os.path.join(DST, f))
                            for f in os.listdir(DST)) / 1e6, 2))
