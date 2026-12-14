#!/usr/bin/env python3
"""v7 textures: from v6, smoother painted surfaces for continuous masses.
- rock/cliff/gorge: beige-brown-GRAY (less tan/orange), dark fissures, grain
- foliage: deeper shadow, less lime
- grass/ground: olive yellow-green, less saturated/glaring
- water: blue-gray deeper; waterfall: whiter vertical streaks, foam at foot
Sizes kept 512 (normal 192) so GLB stays near v5 weight."""
import os, random
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance, ImageDraw

SRC = os.path.expanduser("~/workspace/millbrook-hero/textures_v6")
DST = os.path.expanduser("~/workspace/millbrook-hero/textures_v7")
os.makedirs(DST, exist_ok=True)
rng = random.Random(20261214)

def grade(im, sat=1.0, bright=1.0, mul=(1, 1, 1), contrast=1.0):
    im = ImageEnhance.Color(im).enhance(sat)
    im = ImageEnhance.Brightness(im).enhance(bright)
    im = ImageEnhance.Contrast(im).enhance(contrast)
    a = np.asarray(im).astype(np.float32)
    a[..., 0] *= mul[0]; a[..., 1] *= mul[1]; a[..., 2] *= mul[2]
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))

def rock_grade(im):
    # pull tan/orange toward beige-brown-gray, deepen darks
    im = grade(im, sat=0.52, bright=1.38, mul=(1.03, 0.99, 0.95), contrast=1.06)
    w, h = im.size
    a = np.asarray(im).astype(np.float32)
    # shadow crush: darken lower half of tonal range (deep hollows)
    lum = a.mean(axis=2, keepdims=True) / 255.0
    a *= (0.62 + 0.48 * lum)
    im = Image.fromarray(np.clip(a, 0, 255).astype("uint8"))
    # dark fissures: irregular near-vertical cracks + a few cross breaks
    d = ImageDraw.Draw(im, "RGBA")
    for _ in range(18):
        x = rng.uniform(0, w); y = rng.uniform(-40, h * 0.5)
        pts = [(x, y)]
        for _ in range(rng.randint(4, 9)):
            x += rng.uniform(-16, 16); y += rng.uniform(28, 80)
            pts.append((x, y))
        d.line(pts, fill=(52, 46, 38, rng.randint(45, 90)),
               width=rng.randint(1, 3))
    for _ in range(20):  # pale worn edges
        x = rng.uniform(0, w); y = rng.uniform(0, h)
        d.line([(x, y), (x + rng.uniform(-70, 70), y + rng.uniform(-24, 24))],
               fill=(215, 205, 185, rng.randint(35, 80)), width=rng.randint(2, 6))
    im = Image.blend(im, im.filter(ImageFilter.GaussianBlur(7)), 0.55)
    # soft horizontal strata bands (subtle, not wood grain)
    a2 = np.asarray(im).astype(np.float32)
    yy = np.linspace(0, 6.28*3.2, a2.shape[0])[:,None,None]
    a2 *= (1 + 0.045*np.sin(yy + 0.8*np.sin(np.linspace(0,3,a2.shape[1])[None,:,None])))
    im = Image.fromarray(np.clip(a2,0,255).astype("uint8"))
    im = im.filter(ImageFilter.GaussianBlur(1.6))
    # fine grain
    a = np.asarray(im).astype(np.float32)
    a += np.random.RandomState(3).normal(0, 3.5, a.shape[:2])[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))

def foliage_grade(im):
    # smooth hand-painted canopy: strong blur blend, gentle detail on top
    im = Image.blend(im, im.filter(ImageFilter.GaussianBlur(5)), 0.62)
    im = Image.blend(im, im.filter(ImageFilter.GaussianBlur(1.6)), 0.35)
    a = np.asarray(grade(im, sat=0.96, bright=1.22, mul=(0.95, 1.02, 0.96))).astype(np.float32)
    lum = a.mean(axis=2, keepdims=True) / 255.0
    a *= (0.66 + 0.44 * lum)          # deepen darks
    a[..., 0] *= 0.94                  # cut yellow-lime
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))

def grass_grade(im):
    a = np.asarray(grade(im, sat=0.82, bright=0.96,
                         mul=(0.96, 1.0, 0.88))).astype(np.float32)
    # olive shift: pull pure yellow toward olive-green
    a[..., 0] *= 0.93; a[..., 2] *= 0.90
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))

def water_grade(im):
    return grade(im, sat=0.78, bright=0.94, mul=(0.88, 0.97, 1.06),
                 contrast=1.05)

def waterfall_grade(im):
    im = grade(im.convert("RGB"), sat=0.72, bright=1.06,
               mul=(0.96, 1.0, 1.05), contrast=1.08)
    w, h = im.size
    a = np.asarray(im).astype(np.float32)
    # vertical streak modulation
    streak = np.random.RandomState(5).normal(0, 1, w)
    streak = np.convolve(np.pad(streak, 6, mode="wrap"),
                         np.ones(7) / 7, mode="valid")[:w]
    low = np.convolve(np.pad(np.random.RandomState(9).normal(0,1,w),24,mode="wrap"), np.ones(25)/25, mode="valid")[:w]
    a *= (1 + streak[None, :, None] * 0.13 + low[None,:,None]*0.20)
    # foam churn brightening toward foot (bottom of texture)
    ramp = np.linspace(0, 1, h)[:, None, None]
    a = a * (1 - 0.35 * ramp ** 2) + 248 * (0.35 * ramp ** 2)
    # dark blue-gray threads between streaks in upper part
    a *= (1 - 0.10 * (1 - ramp) * np.clip(-streak, 0, None)[None, :, None])
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))

for f in sorted(os.listdir(SRC)):
    im = Image.open(os.path.join(SRC, f))
    if f.endswith("_n.png"):
        im = im.convert("RGB").resize((192, 192), Image.LANCZOS)
    elif f == "waterfall.png":
        im = waterfall_grade(im.resize((384, 768), Image.LANCZOS))
    else:
        im = im.convert("RGB").resize((512, 512), Image.LANCZOS)
        if f in ("cliff.png", "gorge.png", "rock_tex.png"):
            im = rock_grade(im)
        elif f in ("canopy.png", "canopy1.png", "pine.png", "bush.png",
                   "autumn.png"):
            im = foliage_grade(im)
        elif f.startswith(("grass", "ground")):
            im = grass_grade(im)
        elif f == "water.png":
            im = water_grade(im)
        elif f == "dirt_tile.png":
            im = grade(im, sat=0.85, bright=1.0, mul=(1.0, 0.98, 0.94))
        elif f == "trunk.png":
            im = grade(im, sat=0.8, bright=0.92, mul=(0.96, 0.94, 0.92))
    im.save(os.path.join(DST, f), optimize=True)
    print(f, im.size, os.path.getsize(os.path.join(DST, f)) // 1024, "KB")
print("total MB", sum(os.path.getsize(os.path.join(DST, f))
      for f in os.listdir(DST)) / 1e6)
