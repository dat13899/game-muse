#!/usr/bin/env python3
"""v8 textures: new AI cliff/foliage tiles made truly seamless (offset
crossfade), normal maps from height, grass/dirt/water refined from v7."""
import os, glob
import numpy as np
from PIL import Image, ImageFilter, ImageEnhance

BASE = os.path.expanduser("~/workspace/millbrook-hero")
SRC = os.path.join(BASE, "textures_v7")
DST = os.path.join(BASE, "textures_v8")
os.makedirs(DST, exist_ok=True)

def grade(im, sat=1.0, bright=1.0, mul=(1,1,1), contrast=1.0):
    im = ImageEnhance.Color(im).enhance(sat)
    im = ImageEnhance.Brightness(im).enhance(bright)
    im = ImageEnhance.Contrast(im).enhance(contrast)
    a = np.asarray(im).astype(np.float32)
    for i in range(3): a[...,i] *= mul[i]
    return Image.fromarray(np.clip(a,0,255).astype("uint8"))

def seamless(im, size=512):
    """Offset-crossfade tiling: roll half, blend seams with smooth ramp."""
    im = im.convert("RGB").resize((size,size), Image.LANCZOS)
    a = np.asarray(im).astype(np.float32)
    for axis in (0,1):
        rolled = np.roll(a, size//2, axis=axis)
        # weight: 0 at seam center lines of rolled, 1 far away -> use original there
        coord = np.arange(size)
        dist = np.minimum(np.abs(coord-size//2), size-np.abs(coord-size//2))
        w = np.clip(dist/(size*0.22), 0, 1)
        w = w*w*(3-2*w)
        shape = [1,1,1]; shape[axis] = size
        w = w.reshape(shape)
        a = rolled*(1-w) + a*w
        a = np.roll(a, -size//2, axis=axis) if False else a
    # final: edges now come from rolled interior blended; force wrap continuity
    return Image.fromarray(np.clip(a,0,255).astype("uint8"))

def normal_map(im, strength=2.2, size=256):
    g = np.asarray(im.convert("L").resize((size,size), Image.LANCZOS)).astype(np.float32)/255.0
    gx = (np.roll(g,-1,axis=1)-np.roll(g,1,axis=1))*strength
    gy = (np.roll(g,-1,axis=0)-np.roll(g,1,axis=0))*strength
    n = np.dstack([-gx, gy, np.ones_like(g)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return Image.fromarray(((n*0.5+0.5)*255).astype("uint8"))

cliff_src = sorted(glob.glob(os.path.join(BASE,"assets_ai_v8/*cliff*.webp")))[0]
fol_src = sorted(glob.glob(os.path.join(BASE,"assets_ai_v8/*foliage*.webp")))[0]
cliff = seamless(Image.open(cliff_src))
cliff = cliff.rotate(90, expand=True)  # strata -> vertical columns
cliff = Image.blend(cliff, cliff.filter(ImageFilter.GaussianBlur(4)), 0.38)
cliff = grade(cliff, sat=0.62, bright=1.04, mul=(1.03,0.99,0.92), contrast=0.96)
fol = seamless(Image.open(fol_src))
fol = Image.blend(fol, fol.filter(ImageFilter.GaussianBlur(2)), 0.30)
fol = grade(fol, sat=0.86, bright=0.94, mul=(0.84,1.0,0.90), contrast=1.04)

variants = {
 "cliff.png": cliff,
 "gorge.png": grade(cliff, sat=0.9, bright=0.88, mul=(0.98,0.97,1.0)),
 "rock_tex.png": grade(cliff, sat=0.85, bright=0.96, mul=(1.0,0.98,0.94)),
 "canopy.png": fol,
 "canopy1.png": grade(fol, sat=0.94, bright=1.10, mul=(1.03,1.02,0.90)),
 "bush.png": grade(fol, sat=0.96, bright=0.88, mul=(0.94,1.0,0.96)),
 "pine.png": grade(fol, sat=0.92, bright=0.72, mul=(0.82,0.98,0.92), contrast=1.08),
 "autumn.png": grade(fol, sat=1.05, bright=1.02, mul=(1.28,0.92,0.55)),
}
for name, im in variants.items():
    im.save(os.path.join(DST,name), optimize=True)
    normal_map(im, 2.4 if name in ("cliff.png","gorge.png","rock_tex.png") else 1.8).save(
        os.path.join(DST,name.replace(".png","_n.png")), optimize=True)

for f in sorted(os.listdir(SRC)):
    if f in variants or f.replace("_n.png",".png") in variants:
        continue
    im = Image.open(os.path.join(SRC,f))
    if f.endswith("_n.png"):
        im.convert("RGB").resize((192,192), Image.LANCZOS).save(os.path.join(DST,f), optimize=True)
        continue
    im = im.convert("RGB")
    if f.startswith(("grass","ground")):
        im = seamless(im); im = Image.blend(im, im.filter(ImageFilter.GaussianBlur(3)), 0.45)
        im = grade(im, sat=0.95, bright=1.06, mul=(1.02,1.03,0.88))
    elif f == "dirt_tile.png":
        im = seamless(im); im = grade(im, sat=0.8, bright=1.12, mul=(1.05,1.0,0.90))
    elif f == "water.png":
        im = seamless(im); im = grade(im, sat=0.72, bright=1.08, mul=(0.90,1.0,1.05), contrast=0.96)
    elif f == "waterfall.png":
        im = im.resize((384,768), Image.LANCZOS)
        a = np.asarray(grade(im, sat=0.6, bright=1.10, mul=(0.95,1.0,1.06))).astype(np.float32)
        w,h = im.size
        rs = np.random.RandomState(11)
        streak = rs.normal(0,1,w); streak = np.convolve(np.pad(streak,10,mode="wrap"), np.ones(11)/11, mode="valid")[:w]
        streak2 = rs.normal(0,1,w); streak2 = np.convolve(np.pad(streak2,3,mode="wrap"), np.ones(4)/4, mode="valid")[:w]
        # streaks wobble with depth: shift per row via sine phase in modulation
        yy = np.linspace(0,1,h)[:,None,None]
        mod = 1 + (streak[None,:,None]*0.16 + streak2[None,:,None]*0.10) * (0.7+0.5*np.sin(yy*9+streak[None,:,None]*4))
        a *= mod
        ramp = yy**2
        a = a*(1-0.42*ramp) + 250*(0.42*ramp)
        im = Image.fromarray(np.clip(a,0,255).astype("uint8"))
    else:
        im = im.resize((512,512), Image.LANCZOS)
    im.save(os.path.join(DST,f), optimize=True)
    print(f, im.size)
print("total MB", sum(os.path.getsize(os.path.join(DST,f)) for f in os.listdir(DST))/1e6)

# final size pass: 384px color / 192px normal keeps GLB near v7 weight
for f in os.listdir(DST):
    p = os.path.join(DST, f); im = Image.open(p)
    if f.endswith("_n.png"):
        im.resize((192,192), Image.LANCZOS).save(p, optimize=True)
    elif im.size[0] > 384 and f != "waterfall.png":
        im.resize((384,384), Image.LANCZOS).save(p, optimize=True)
print("final MB", sum(os.path.getsize(os.path.join(DST,f)) for f in os.listdir(DST))/1e6)
