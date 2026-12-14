#!/usr/bin/env python3
"""v10 textures: soft hand-painted foliage/grass/dirt (new AI tiles),
seamless + variants, cliff/water softened from v9, compressed sizes
(512px color / 160px normal) for a lighter GLB."""
import os, glob
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance

BASE = os.path.expanduser("~/workspace/millbrook-hero")
SRC = os.path.join(BASE, "textures_v9")
DST = os.path.join(BASE, "textures_v10")
os.makedirs(DST, exist_ok=True)
rng = np.random.RandomState(20261214)

def grade(im, sat=1.0, bright=1.0, mul=(1, 1, 1), contrast=1.0):
    im = ImageEnhance.Color(im).enhance(sat)
    im = ImageEnhance.Brightness(im).enhance(bright)
    im = ImageEnhance.Contrast(im).enhance(contrast)
    a = np.asarray(im).astype(np.float32)
    for i in range(3):
        a[..., i] *= mul[i]
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))

def seamless(im, size=512):
    im = im.convert("RGB").resize((size, size), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32)
    for axis in (0, 1):
        rolled = np.roll(a, size // 2, axis=axis)
        coord = np.arange(size)
        dist = np.minimum(np.abs(coord - size // 2), size - np.abs(coord - size // 2))
        w = np.clip(dist / (size * 0.22), 0, 1)
        w = w * w * (3 - 2 * w)
        shape = [1, 1, 1]; shape[axis] = size
        w = w.reshape(shape)
        a = rolled * (1 - w) + a * w
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))

def normal_map(im, strength=1.6, size=160):
    g = np.asarray(im.convert("L").resize((size, size), Image.LANCZOS)).astype(np.float32) / 255.0
    gx = (np.roll(g, -1, axis=1) - np.roll(g, 1, axis=1)) * strength
    gy = (np.roll(g, -1, axis=0) - np.roll(g, 1, axis=0)) * strength
    n = np.dstack([-gx, gy, np.ones_like(g)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return Image.fromarray(((n * 0.5 + 0.5) * 255).astype("uint8"))

def blotch(im, amp=0.10, cells=6, warm=0.05):
    """Low-frequency sun/shade mottling, tileable via wrap-blurred noise."""
    s = im.size[0]
    small = rng.normal(0, 1, (cells, cells)).astype(np.float32)
    noise = np.asarray(Image.fromarray(
        ((small - small.min()) / (small.ptp() + 1e-6) * 255).astype("uint8")
    ).resize((s, s), Image.BICUBIC)).astype(np.float32) / 255.0 - 0.5
    # make tileable: blend with rolled copies
    noise = (noise + np.roll(noise, s // 2, axis=0) + np.roll(noise, s // 2, axis=1)) / 3.0
    a = np.asarray(im).astype(np.float32)
    a[..., 0] *= 1 + noise * amp + noise * warm
    a[..., 1] *= 1 + noise * amp
    a[..., 2] *= 1 + noise * amp - noise * warm
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))

def crop_variant(path, fx, fy, frac=0.78, size=512):
    im = Image.open(path).convert("RGB"); w, h = im.size
    cw, ch = int(w * frac), int(h * frac)
    x0 = int((w - cw) * fx); y0 = int((h - ch) * fy)
    return seamless(im.crop((x0, y0, x0 + cw, y0 + ch)), size)

fol_src = sorted(glob.glob(os.path.join(BASE, "assets_ai_v10/*foliage*.webp")))[0]
grass_src = sorted(glob.glob(os.path.join(BASE, "assets_ai_v10/*grass*.webp")))[0]
dirt_src = sorted(glob.glob(os.path.join(BASE, "assets_ai_v10/*dirt*.webp")))[0]

# --- foliage: soft, deep, no lime/dither ---
fol = crop_variant(fol_src, 0.0, 0.0)
fol = Image.blend(fol, fol.filter(ImageFilter.GaussianBlur(2.2)), 0.50)
fol = grade(fol, sat=0.80, bright=0.94, mul=(0.84, 1.0, 0.92), contrast=0.98)
fol1 = crop_variant(fol_src, 1.0, 0.7).transpose(Image.FLIP_LEFT_RIGHT)
fol1 = Image.blend(fol1, fol1.filter(ImageFilter.GaussianBlur(2.2)), 0.50)
fol1 = grade(fol1, sat=0.78, bright=1.0, mul=(0.90, 1.02, 0.88), contrast=0.98)

# --- grass: yellow-green meadow, sun/shade mottling, tier variants ---
grass = crop_variant(grass_src, 0.1, 0.1)
grass = Image.blend(grass, grass.filter(ImageFilter.GaussianBlur(1.6)), 0.35)
grass = grade(grass, sat=0.86, bright=0.90, mul=(1.04, 1.02, 0.84), contrast=0.97)
grass = blotch(grass, amp=0.13, cells=5, warm=0.06)
grass1 = crop_variant(grass_src, 0.9, 0.8).transpose(Image.FLIP_TOP_BOTTOM)
grass1 = Image.blend(grass1, grass1.filter(ImageFilter.GaussianBlur(1.6)), 0.35)
grass1 = grade(grass1, sat=0.84, bright=0.96, mul=(1.06, 1.03, 0.82), contrast=0.97)
grass1 = blotch(grass1, amp=0.13, cells=6, warm=0.06)

# --- dirt: warm pale but not a bright slab ---
dirt = crop_variant(dirt_src, 0.2, 0.2)
dirt = Image.blend(dirt, dirt.filter(ImageFilter.GaussianBlur(1.8)), 0.40)
dirt = grade(dirt, sat=0.82, bright=0.90, mul=(1.03, 0.97, 0.86), contrast=0.96)
dirt = blotch(dirt, amp=0.07, cells=7, warm=0.03)

variants = {
    "canopy.png": fol,
    "canopy1.png": fol1,
    "bush.png": grade(fol, sat=0.95, bright=0.86, mul=(0.94, 1.0, 0.96)),
    "pine.png": grade(fol, sat=0.90, bright=0.70, mul=(0.80, 0.98, 0.92), contrast=1.06),
    "autumn.png": grade(fol, sat=1.02, bright=0.98, mul=(1.26, 0.90, 0.54)),
    "grass_tile.png": grass,
    "ground_mid.png": grass,
    "ground_bottom.png": grade(grass1, bright=0.94, mul=(1.0, 1.0, 0.96)),
    "ground_top.png": grade(grass1, bright=1.03, mul=(1.02, 1.01, 0.94)),
    "dirt_tile.png": dirt,
}
for name, im in variants.items():
    im.save(os.path.join(DST, name), optimize=True)
    normal_map(im, 1.1).save(os.path.join(DST, name.replace(".png", "_n.png")), optimize=True)

# --- cliff/gorge/rock/trunk/water from v9: soften streaks & blotches, resize ---
for f in sorted(os.listdir(SRC)):
    if f in variants or f.replace("_n.png", ".png") in variants:
        continue
    im = Image.open(os.path.join(SRC, f))
    if f.endswith("_n.png"):
        im.convert("RGB").resize((160, 160), Image.LANCZOS).save(
            os.path.join(DST, f), optimize=True)
        continue
    im = im.convert("RGB")
    if f.startswith(("cliff", "gorge", "rock")):
        im = seamless(im, 512)
        im = Image.blend(im, im.filter(ImageFilter.GaussianBlur(2.4)), 0.38)
        im = grade(im, sat=0.88, bright=1.0, mul=(1.02, 0.99, 0.94), contrast=0.96)
        im = blotch(im, amp=0.05, cells=4, warm=0.02)
    elif f == "water.png":
        im = seamless(im, 512)
        im = Image.blend(im, im.filter(ImageFilter.GaussianBlur(2)), 0.4)
        im = grade(im, sat=0.55, bright=1.08, mul=(0.94, 1.0, 1.03), contrast=0.94)
        im = blotch(im, amp=0.06, cells=5, warm=-0.02)
    elif f == "waterfall.png":
        # irregular multi-scale streaks + foam churn at foot, alpha edge fade
        w, h = 384, 768
        base = np.zeros((h, w, 3), np.float32)
        base[:] = (172, 200, 216)
        rs = np.random.RandomState(7)
        for scale, amp in [(3, 38), (9, 30), (27, 20), (70, 11)]:
            n = rs.normal(0, 1, w // max(1, w // scale) + 2)
            streak = np.asarray(Image.fromarray(
                ((n - n.min()) / (n.ptp() + 1e-6) * 255).astype("uint8")[None, :]
            ).resize((w, 1), Image.BICUBIC)).astype(np.float32)[0] / 255.0 - 0.5
            # wobble streaks as they fall
            yy = np.arange(h)[:, None]
            shift = (np.sin(yy / h * 6 + scale) * (10 - scale * 0.08)).astype(int)
            cols = (np.arange(w)[None, :] + shift) % w
            base += (streak[cols] * amp)[..., None] * np.array([0.85, 0.95, 1.05])
        yy = np.linspace(0, 1, h)[:, None, None]
        base = base * (1 - 0.38 * yy ** 2) + 248 * (0.38 * yy ** 2)
        # foam churn: blotchy white noise increasing toward foot
        foam_n = np.asarray(Image.fromarray(
            (rs.rand(48, 24) * 255).astype("uint8")).resize((w, h), Image.BICUBIC)
        ).astype(np.float32) / 255.0
        foam = np.clip((foam_n - 0.45) * 2.2, 0, 1) * (yy[..., 0] ** 3) * 0.85
        base = base * (1 - foam[..., None]) + 252 * foam[..., None]
        alpha = np.ones((h, w), np.float32)
        edge = np.minimum(np.arange(w), np.arange(w)[::-1]) / (w * 0.10)
        alpha *= np.clip(edge, 0, 1)[None, :] ** 0.7
        alpha *= 0.92 + 0.08 * yy[..., 0]
        rgba = np.dstack([np.clip(base, 0, 255), alpha * 255]).astype("uint8")
        Image.fromarray(rgba, "RGBA").save(os.path.join(DST, f), optimize=True)
        print(f, rgba.shape)
        continue
    else:
        im = im.resize((384, 384), Image.LANCZOS)
    im.save(os.path.join(DST, f), optimize=True)
    print(f, im.size)
print("total MB", round(sum(os.path.getsize(os.path.join(DST, f))
                            for f in os.listdir(DST)) / 1e6, 2))
