#!/usr/bin/env python3
"""Process AI-generated hand-painted texture sheets into game textures (v2).

Source sheets in assets_ai/ were generated with Muse's image generation tool
(hand-painted style, no external assets / no license constraints beyond that).
This script only slices, chroma-keys the magenta background, colour-grades
toward the reference palette, makes tiles wrap, and composites the dirt path
(from the AI dirt texture) into the AI grass ground textures.
"""
import os, glob
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
AI = os.path.join(ROOT, "assets_ai")
OUT = os.path.join(ROOT, "textures_v2")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(20261214)

def sheet(prefix):
    hits = sorted(glob.glob(os.path.join(AI, f"media-generation-{prefix}-*.png")))
    assert hits, prefix
    return Image.open(hits[-1]).convert("RGB")

def save(img, name):
    img.save(os.path.join(OUT, name))
    print(name, img.size)

def grade(img, sat=1.0, bright=1.0, contrast=1.0, rgb=(1, 1, 1)):
    img = img.convert("RGBA")
    a = img.split()[3]
    rgb_img = img.convert("RGB")
    rgb_img = ImageEnhance.Color(rgb_img).enhance(sat)
    rgb_img = ImageEnhance.Brightness(rgb_img).enhance(bright)
    rgb_img = ImageEnhance.Contrast(rgb_img).enhance(contrast)
    arr = np.asarray(rgb_img).astype(np.float32)
    arr *= np.array(rgb, dtype=np.float32)
    out = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).convert("RGBA")
    out.putalpha(a)
    return out

def key_magenta(img):
    arr = np.asarray(img.convert("RGB")).astype(np.int16)
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
    score = np.minimum(r, b) - g  # magenta-ness
    alpha = 255 - np.clip((score - 25) / 75.0, 0, 1) * 255
    # despill: pull r/b down toward g where magenta tint remains
    spill = np.clip((score - 10) / 120.0, 0, 1)
    arr2 = arr.astype(np.float32)
    target = g[..., None] + 18
    arr2[..., 0] = arr2[..., 0] * (1 - spill) + np.minimum(arr2[..., 0], target[..., 0]) * spill
    arr2[..., 2] = arr2[..., 2] * (1 - spill) + np.minimum(arr2[..., 2], target[..., 0]) * spill
    out = np.dstack([np.clip(arr2, 0, 255), alpha]).astype(np.uint8)
    img2 = Image.fromarray(out, "RGBA")
    bbox = img2.split()[3].point(lambda v: 255 if v > 24 else 0).getbbox()
    if bbox:
        pad = 6
        bbox = (max(0, bbox[0]-pad), max(0, bbox[1]-pad),
                min(img2.width, bbox[2]+pad), min(img2.height, bbox[3]+pad))
        img2 = img2.crop(bbox)
    return img2

def tileable(img, size=1024):
    """Make wrap-friendly by cross-fading a half-offset copy at the edges."""
    img = img.convert("RGB").resize((size, size), Image.LANCZOS)
    arr = np.asarray(img).astype(np.float32)
    rolled = np.roll(np.roll(arr, size // 2, axis=0), size // 2, axis=1)
    yy, xx = np.mgrid[0:size, 0:size]
    d = np.minimum(np.minimum(xx, size - xx), np.minimum(yy, size - yy)) / (size * 0.22)
    w = np.clip(d, 0, 1)[..., None]
    out = arr * w + rolled * (1 - w)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8)).convert("RGBA")

def tiled(tile, w, h, nx, ny):
    canvas = Image.new("RGB", (w, h))
    tw, th = w // nx + 1, h // ny + 1
    t = tile.convert("RGB").resize((tw, th), Image.LANCZOS)
    for j in range(ny):
        for i in range(nx):
            variant = t
            if (i + j) % 2:
                variant = t.transpose(Image.FLIP_LEFT_RIGHT)
            if j % 2:
                variant = variant.transpose(Image.FLIP_TOP_BOTTOM)
            canvas.paste(variant, (i * (w // nx), j * (h // ny)))
    return canvas.convert("RGBA")

# ---------- foliage sheet (3x3) ----------
fol = sheet("foliage-sheet")
W, H = fol.size
names = [["leaf0", "leaf1", "leaf2"],
         ["pine0", "pine1", "pine2"],
         ["autumn", "lime", "deep"]]
for row in range(3):
    for col in range(3):
        cell = fol.crop((col * W // 3, row * H // 3, (col + 1) * W // 3, (row + 1) * H // 3))
        img = key_magenta(cell)
        name = names[row][col]
        if name.startswith("leaf") or name in ("lime", "deep"):
            img = grade(img, sat=0.72, bright=1.04, rgb=(0.84, 1.02, 0.9))
        elif name.startswith("pine"):
            img = grade(img, sat=0.8, bright=1.05, rgb=(0.9, 1.02, 0.96))
        else:
            img = grade(img, sat=0.62, bright=0.98, rgb=(0.96, 0.92, 0.82))
        save(img, name + ".png")

# ---------- props sheet ----------
props = sheet("props-sheet")
W, H = props.size
def prop(name, box, **kw):
    img = key_magenta(props.crop(box))
    save(grade(img, **kw) if kw else img, name + ".png")
for i in range(4):
    prop(f"tuft{i}", (i * W // 4, 0, (i + 1) * W // 4, int(H * 0.40)),
         sat=0.72, bright=0.92, rgb=(0.85, 1.0, 0.85))
for i in range(3):
    prop(f"rock{i}", (i * W // 4, int(H * 0.40), (i + 1) * W // 4, int(H * 0.72)),
         sat=0.8, bright=0.98)
prop("character", (3 * W // 4, int(H * 0.40), W, int(H * 0.72)), sat=0.92)
for i in range(3):
    prop(f"trunk{i}", (int(i * W * 0.17), int(H * 0.72), int((i + 1) * W * 0.17), H),
         sat=0.85, bright=0.95)
prop("bush0", (int(W * 0.50), int(H * 0.72), int(W * 0.75), H), sat=0.8, bright=0.95)
prop("bush1", (int(W * 0.75), int(H * 0.72), W, H), sat=0.8, bright=0.95)

# ---------- ground / cliff sheet (2x2) ----------
gc = sheet("ground-cliff-sheet")
W, H = gc.size
grass_q = gc.crop((0, 0, W // 2, H // 2))
dirt_q = gc.crop((W // 2, 0, W, H // 2))
cliff_q = gc.crop((0, H // 2, W // 2, H))
gorge_q = gc.crop((W // 2, H // 2, W, H))

grass_tile = grade(tileable(grass_q), sat=0.52, bright=1.12, rgb=(0.92, 1.0, 0.82))
save(grass_tile, "grass_tile.png")
dirt_tile = grade(tileable(dirt_q), sat=0.68, bright=0.97)
save(dirt_tile, "dirt_tile.png")
# cliff: mirror horizontally for wrap, grade toward beige-grey reference
cliff = cliff_q.resize((1024, 1024), Image.LANCZOS)
cliff_big = Image.new("RGB", (2048, 1024))
cliff_big.paste(cliff, (0, 0))
cliff_big.paste(cliff.transpose(Image.FLIP_LEFT_RIGHT), (1024, 0))
save(grade(cliff_big, sat=0.34, bright=1.08, contrast=0.92, rgb=(1.02, 0.99, 0.94)), "cliff.png")
gorge = gorge_q.resize((1024, 1024), Image.LANCZOS)
gorge_big = Image.new("RGB", (2048, 1024))
gorge_big.paste(gorge, (0, 0))
gorge_big.paste(gorge.transpose(Image.FLIP_LEFT_RIGHT), (1024, 0))
save(grade(gorge_big, sat=0.6, bright=0.92), "gorge.png")
save(grade(tileable(cliff_q.resize((512, 512))), sat=0.6, bright=0.98), "rock_tex.png")

def ground_with_path(w, h, rect, points, width_world, nx=3, ny=2, tint=(1, 1, 1)):
    base = tiled(grass_tile, w, h, nx + 2, ny + 1)
    # large soft tonal variation so the meadow is not flat
    small = rng.random((9, 13)).astype(np.float32)
    noise = np.asarray(Image.fromarray((small * 255).astype(np.uint8))
                       .resize((w, h), Image.BICUBIC)).astype(np.float32) / 255.0
    arr = np.asarray(base.convert("RGB")).astype(np.float32)
    arr *= (0.88 + noise[..., None] * 0.24)
    base = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).convert("RGBA")
    x0, z0, x1, z1 = rect
    def uv(x, z):
        return ((x - x0) / (x1 - x0) * w, (z - z0) / (z1 - z0) * h)
    mask = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(mask)
    pts = [points[0]] + points + [points[-1]]
    px = w / (x1 - x0)
    for i in range(len(pts) - 3):
        p0, p1, p2, p3 = pts[i:i+4]
        for s in range(48):
            t = s / 48
            x = 0.5*((2*p1[0]) + (-p0[0]+p2[0])*t + (2*p0[0]-5*p1[0]+4*p2[0]-p3[0])*t*t
                     + (-p0[0]+3*p1[0]-3*p2[0]+p3[0])*t**3)
            z = 0.5*((2*p1[1]) + (-p0[1]+p2[1])*t + (2*p0[1]-5*p1[1]+4*p2[1]-p3[1])*t*t
                     + (-p0[1]+3*p1[1]-3*p2[1]+p3[1])*t**3)
            cx, cy = uv(x, z)
            r = width_world * 0.5 * px
            md.ellipse([cx-r, cy-r*0.8, cx+r, cy+r*0.8], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(10))
    dirt = tiled(dirt_tile, w, h, 5, 3)
    base.paste(dirt, (0, 0), mask)
    return grade(base, rgb=tint)

save(ground_with_path(2048, 1170, (-21, -11, 7.5, 3),
     [(-6.6, -11), (-6.2, -7.5), (-5.4, -4), (-4.4, -0.5), (-3.6, 3)], 2.75),
     "ground_mid.png")
save(ground_with_path(2048, 1040, (-21, 3, 7.5, 17.5),
     [(-3.6, 3), (-3.4, 6), (-4.0, 9.5), (-3.7, 14), (-3.7, 17.5)], 2.75),
     "ground_bottom.png")
save(grade(tiled(grass_tile, 1536, 768, 3, 2), bright=0.96), "ground_top.png")

# ---------- water sheet ----------
water = sheet("water-sheet")
W, H = water.size
fall = water.crop((0, 0, W // 2, H)).resize((1024, 1024), Image.LANCZOS)
fall = grade(fall, sat=0.55, bright=1.06, rgb=(0.96, 1.0, 1.02))
# alpha: fade side edges, keep foam bottom
arr = np.asarray(fall).astype(np.float32)
xx = np.linspace(0, 1, 1024)[None, :]
edge = np.clip(np.minimum(xx, 1 - xx) / 0.10, 0, 1)
yy = np.linspace(0, 1, 1024)[:, None]
arr[..., 3] = 235 * (0.25 + 0.75 * edge) * np.clip(yy / 0.06, 0.25, 1)
save(Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA"), "waterfall.png")
pool = water.crop((W // 2, 0, W, H))
save(grade(tileable(pool), sat=0.3, bright=1.1, rgb=(0.9, 0.98, 1.05)), "water.png")
print("done")
