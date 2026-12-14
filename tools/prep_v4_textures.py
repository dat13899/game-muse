#!/usr/bin/env python3
"""v4: seamless tileable wrap textures from AI v4 sheets + normal maps.
Not cut from v2 cards: foliage/cliff/grass/water generated as full-frame tiles."""
import os, glob
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance

SRC = os.path.expanduser("~/workspace/millbrook-hero/assets_ai_v4")
OUT = os.path.expanduser("~/workspace/millbrook-hero/textures_v4")
os.makedirs(OUT, exist_ok=True)
S = 1024

def find(key):
    return sorted(glob.glob(os.path.join(SRC, f"*{key}*.png")))[0]

def load(key, size=(S, S)):
    return Image.open(find(key)).convert("RGB").resize(size, Image.LANCZOS)

def seamless(img):
    """Offset-blend edges so texture tiles."""
    a = np.asarray(img).astype(np.float32)
    h, w, _ = a.shape
    # blend horizontal seam
    for axis in (1, 0):
        a = np.roll(a, a.shape[axis] // 2, axis=axis)
        n = a.shape[axis]
        ramp = np.linspace(0, 1, n // 4, dtype=np.float32)
        # crossfade first quarter with last quarter mirrored region
        idx = [slice(None)] * 3
        # simpler: feather near center seam created by roll
        c = n // 2
        for k in range(n // 4):
            t = k / (n // 4)
            wgt = 0.5 * (1 - np.cos(np.pi * t))  # 0..1
            i1 = c - n // 8 + k // 2
            # blend symmetric pixels around seam
            j = 2 * c - 1 - i1
            if axis == 1:
                tmp = a[:, i1] * (1 - wgt * 0.5) + a[:, j] * (wgt * 0.5)
                a[:, j] = a[:, j] * (1 - wgt * 0.5) + a[:, i1] * (wgt * 0.5)
                a[:, i1] = tmp
            else:
                tmp = a[i1, :] * (1 - wgt * 0.5) + a[j, :] * (wgt * 0.5)
                a[j, :] = a[j, :] * (1 - wgt * 0.5) + a[i1, :] * (wgt * 0.5)
                a[i1, :] = tmp
        a = np.roll(a, -a.shape[axis] // 2, axis=axis)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))

def grade(img, bright=1.0, color=1.0, contrast=1.0, warm=0.0, tint=None):
    img = ImageEnhance.Brightness(img).enhance(bright)
    img = ImageEnhance.Color(img).enhance(color)
    img = ImageEnhance.Contrast(img).enhance(contrast)
    a = np.asarray(img).astype(np.float32)
    a[..., 0] *= 1 + warm; a[..., 2] *= 1 - warm
    if tint:
        a *= np.array(tint, dtype=np.float32)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))

def normal_map(img, strength=2.2):
    g = np.asarray(img.convert("L").filter(ImageFilter.GaussianBlur(1.2))).astype(np.float32) / 255
    gx = np.gradient(g, axis=1) * strength
    gy = np.gradient(g, axis=0) * strength
    nz = np.ones_like(g)
    ln = np.sqrt(gx**2 + gy**2 + nz**2)
    n = np.stack([-gx / ln, gy / ln, nz / ln], -1)
    return Image.fromarray(((n * 0.5 + 0.5) * 255).astype(np.uint8))

def save(name, img, normal=True):
    img.save(os.path.join(OUT, name + ".png"))
    if normal:
        normal_map(img).save(os.path.join(OUT, name + "_n.png"))
    print(name, img.size)

foliage = seamless(load("foliage"))
cliff = seamless(load("cliff"))
grass = seamless(load("grass"))
water_sheet = Image.open(find("water")).convert("RGB")
w, h = water_sheet.size
wc = water_sheet.crop((int(w*0.08), int(h*0.15), int(w*0.42), int(h*0.85)))
water = seamless(wc.resize((S, S), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.5)))
fall = water_sheet.crop((w // 2, 0, w, h)).resize((512, 1024), Image.LANCZOS)

# canopy: deep, small-leaf, warm tips; variants
save("canopy", grade(foliage, 0.88, 1.08, 1.12, 0.03))
save("canopy1", grade(foliage.rotate(90), 0.94, 1.02, 1.1, 0.05, (1.02, 1.0, 0.9)))
save("bush", grade(foliage.rotate(180), 0.72, 1.05, 1.15, 0.0, (0.9, 1.0, 0.92)))
# pine: darker teal, vertical needle streaks
pine = grade(foliage, 0.62, 1.05, 1.18, -0.04, (0.72, 1.0, 0.85))
pa = np.asarray(pine).astype(np.float32)
rng = np.random.default_rng(7)
streak = rng.normal(0, 14, (S, S // 4)).repeat(4, axis=1)
pa += streak[..., None] * np.array([0.4, 1.0, 0.6])
save("pine", seamless(Image.fromarray(np.clip(pa, 0, 255).astype(np.uint8))))
save("autumn", grade(foliage, 0.9, 1.1, 1.1, 0.16, (1.45, 0.95, 0.45)))
# cliff warm beige-brown, gorge darker/cooler
save("cliff", grade(cliff, 0.84, 1.0, 1.08, 0.12))
save("gorge", grade(cliff.rotate(180), 0.68, 0.9, 1.12, 0.02, (0.95, 0.92, 1.05)))
save("rock_tex", grade(cliff, 0.9, 0.72, 1.08, 0.06))
# grass olive yellow-green, less lime
g = grade(grass, 0.76, 0.92, 1.06, 0.09, (1.08, 1.0, 0.78))
save("grass_tile", g)
save("ground_mid", g); save("ground_bottom", g.rotate(90)); save("ground_top", g.rotate(180))
# dirt path: pale warm from cliff blurred
dirt = grade(cliff.filter(ImageFilter.GaussianBlur(14)), 1.42, 0.45, 0.82, 0.08, (1.1, 1.02, 0.88))
save("dirt_tile", seamless(dirt))
# trunk dark warm bark
save("trunk", grade(cliff, 0.52, 1.0, 1.15, 0.12, (1.1, 0.85, 0.65)))
# water blue-grey deep, fall white
save("water", grade(water, 0.78, 0.95, 1.05, -0.03, (0.85, 0.95, 1.1)), normal=False)
fall = grade(fall, 1.12, 0.75, 1.05, -0.02)
# alpha: fade side edges
fa = np.asarray(fall).astype(np.uint8)
alpha = np.ones((1024, 512), np.uint8) * 235
for i in range(512):
    t = min(i, 511 - i) / 60
    alpha[:, i] = int(235 * min(1, t))
Image.fromarray(np.dstack([fa, alpha])).save(os.path.join(OUT, "waterfall.png"))
print("waterfall", fall.size)
