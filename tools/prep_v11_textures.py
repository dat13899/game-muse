#!/usr/bin/env python3
"""v11 textures: copy v10, rework grass (deep olive meadow, blade speckle,
strong sun/shade mottling) and waterfall (bright white multi-layer streaks,
heavy foam churn at foot). No external assets."""
import os, shutil
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance, ImageDraw

BASE = os.path.expanduser("~/workspace/millbrook-hero")
SRC = os.path.join(BASE, "textures_v10")
DST = os.path.join(BASE, "textures_v11")
os.makedirs(DST, exist_ok=True)
for f in os.listdir(SRC):
    shutil.copy(os.path.join(SRC, f), os.path.join(DST, f))
rng = np.random.RandomState(20261215)

def blotch(a, amp, cells):
    s = a.shape[0]
    small = rng.normal(0, 1, (cells, cells)).astype(np.float32)
    noise = np.asarray(Image.fromarray(
        ((small - small.min()) / (small.ptp() + 1e-6) * 255).astype("uint8")
    ).resize((s, s), Image.BICUBIC)).astype(np.float32) / 255.0 - 0.5
    noise = (noise + np.roll(noise, s // 2, axis=0) + np.roll(noise, s // 2, axis=1)) / 3.0
    a[..., 0] *= 1 + noise * amp * 1.15
    a[..., 1] *= 1 + noise * amp
    a[..., 2] *= 1 + noise * amp * 0.55
    return a

def grass_rework(name, bright, seed):
    im = Image.open(os.path.join(SRC, name)).convert("RGB")
    im = ImageEnhance.Color(im).enhance(0.92)
    a = np.asarray(im).astype(np.float32)
    # pull bright yellow flat toward olive: darken, shift green up, blue down
    a *= np.array([1.04, 1.04, 0.76], np.float32) * bright
    a = blotch(a, 0.34, 5)          # big sun/shade pools
    a = blotch(a, 0.16, 11)         # finer mottling
    im = Image.fromarray(np.clip(a, 0, 255).astype("uint8"))
    # thousands of tiny blade strokes, wrap-drawn for tiling
    d = ImageDraw.Draw(im, "RGBA")
    r = np.random.RandomState(seed)
    s = im.size[0]
    for _ in range(9000):
        x, y = r.rand() * s, r.rand() * s
        ln = r.uniform(3, 9); dx = r.uniform(-2.5, 2.5)
        t = r.rand()
        col = (int(70 + 90 * t), int(105 + 85 * t), int(38 + 34 * t), int(70 + 110 * r.rand()))
        for ox in (-s, 0, s):
            for oy in (-s, 0, s):
                d.line([x + ox, y + oy, x + dx + ox, y - ln + oy], fill=col, width=1)
    im = im.filter(ImageFilter.GaussianBlur(0.6))
    im.save(os.path.join(DST, name), optimize=True)
    print(name, "grass reworked")

grass_rework("grass_tile.png", 1.00, 11)
grass_rework("ground_mid.png", 1.00, 12)
grass_rework("ground_bottom.png", 0.94, 13)
grass_rework("ground_top.png", 1.04, 14)

# ---- waterfall: bright white, dense vertical streaks, churn foot ----
w, h = 512, 1024
rs = np.random.RandomState(21)
base = np.zeros((h, w, 3), np.float32)
base[:] = (202, 226, 240)
yy = np.linspace(0, 1, h)[:, None, None]
for scale, amp in [(4, 34), (11, 30), (30, 22), (80, 13), (180, 8)]:
    n = rs.normal(0, 1, scale + 2)
    streak = np.asarray(Image.fromarray(
        ((n - n.min()) / (n.ptp() + 1e-6) * 255).astype("uint8")[None, :]
    ).resize((w, 1), Image.BICUBIC)).astype(np.float32)[0] / 255.0 - 0.5
    shift = (np.sin(np.arange(h)[:, None] / h * 7 + scale) * (14 - scale * 0.05)).astype(int)
    cols = (np.arange(w)[None, :] + shift) % w
    base += (streak[cols] * amp)[..., None] * np.array([0.80, 0.92, 1.05])
# dark thin water threads between white sheets
threads = np.asarray(Image.fromarray(
    (rs.rand(1, 220) * 255).astype("uint8")).resize((w, 1), Image.BILINEAR)
).astype(np.float32)[0] / 255.0
base -= (np.clip(threads - 0.68, 0, 1) * 175)[None, :, None] * np.array([1.0, 0.9, 0.75])
# whiter toward foot
base = base * (1 - 0.55 * yy ** 1.6) + 252 * (0.55 * yy ** 1.6)
# heavy foam churn: blotchy noise, strong in lower 45%
for cells, amp in [((64, 32), 0.95), ((160, 80), 0.6)]:
    foam_n = np.asarray(Image.fromarray(
        (rs.rand(*cells) * 255).astype("uint8")).resize((w, h), Image.BICUBIC)
    ).astype(np.float32) / 255.0
    foam = np.clip((foam_n - 0.34) * 2.4, 0, 1) * np.clip((yy[..., 0] - 0.45) / 0.55, 0, 1) ** 1.4 * amp
    base = base * (1 - foam[..., None]) + 255 * foam[..., None]
alpha = np.ones((h, w), np.float32) * 0.99
edge = np.minimum(np.arange(w), np.arange(w)[::-1]) / (w * 0.045)
alpha *= np.clip(edge, 0, 1)[None, :] ** 0.6
rgba = np.dstack([np.clip(base, 0, 255), alpha * 255]).astype("uint8")
Image.fromarray(rgba, "RGBA").save(os.path.join(DST, "waterfall.png"), optimize=True)
print("waterfall.png", rgba.shape)
print("total MB", round(sum(os.path.getsize(os.path.join(DST, f))
                            for f in os.listdir(DST)) / 1e6, 2))

# ---- blade tuft sprite for MultiMesh grass (drawn, alpha) ----
im = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
d = ImageDraw.Draw(im)
r = np.random.RandomState(31)
for _ in range(220):
    x0 = 128 + r.normal(0, 52)
    lean = r.uniform(-46, 46)
    hgt = r.uniform(120, 238)
    t = r.rand()
    col = (int(88 + 105 * t), int(125 + 90 * t), int(45 + 40 * t), 255)
    pts = [(x0 + lean * (k / 8) ** 2, 256 - hgt * k / 8) for k in range(9)]
    d.line(pts, fill=col, width=int(r.uniform(3, 6)))
im = im.filter(ImageFilter.GaussianBlur(0.7))
im.save(os.path.join(DST, "tuft_blades.png"), optimize=True)
print("tuft_blades.png")
