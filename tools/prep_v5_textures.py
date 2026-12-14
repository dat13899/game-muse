#!/usr/bin/env python3
"""v5 textures: downscale for web weight + de-strata cliff/gorge/rock
(kill horizontal wood-grain bands -> warm beige-brown broken rock)."""
import os, random
from PIL import Image, ImageFilter, ImageEnhance

SRC = os.path.expanduser("~/workspace/millbrook-hero/textures_v4")
DST = os.path.expanduser("~/workspace/millbrook-hero/textures_v5")
os.makedirs(DST, exist_ok=True)
rng = random.Random(7)

def destrata(im, warm=(1.06, 0.97, 0.82)):
    """Blur heavily vertically-stretched copy over original to break bands,
    add blotchy noise patches, warm tint."""
    w, h = im.size
    # stretch a thin horizontal slice vertically -> kills horizontal strata
    slice_im = im.crop((0, h // 3, w, h // 3 + 24)).resize((w, h))
    slice_im = slice_im.filter(ImageFilter.GaussianBlur(18))
    base = Image.blend(im.filter(ImageFilter.GaussianBlur(6)), slice_im, 0.55)
    # blotches: random soft ellipses darker/lighter
    overlay = Image.new("RGB", (w, h), (128, 128, 128))
    from PIL import ImageDraw
    d = ImageDraw.Draw(overlay)
    for _ in range(260):
        x, y = rng.uniform(-60, w), rng.uniform(-60, h)
        r = rng.uniform(18, 95)
        v = rng.choice([rng.randint(78, 112), rng.randint(140, 175)])
        d.ellipse([x - r, y - r * rng.uniform(0.5, 1.4),
                   x + r, y + r * rng.uniform(0.5, 1.4)], fill=(v, v, v))
    overlay = overlay.filter(ImageFilter.GaussianBlur(14))
    # multiply-ish blend
    import numpy as np
    a = np.asarray(base).astype(np.float32)
    o = np.asarray(overlay).astype(np.float32) / 128.0
    a = np.clip(a * o, 0, 255)
    a[..., 0] *= warm[0]; a[..., 1] *= warm[1]; a[..., 2] *= warm[2]
    return Image.fromarray(np.clip(a, 0, 255).astype("uint8"))

for f in sorted(os.listdir(SRC)):
    im = Image.open(os.path.join(SRC, f))
    if f.endswith("_n.png"):
        im = im.resize((256, 256), Image.LANCZOS)
    elif f == "waterfall.png":
        im = im.resize((384, 768), Image.LANCZOS)
    else:
        im = im.convert("RGB").resize((512, 512), Image.LANCZOS)
        if f in ("cliff.png", "gorge.png", "rock_tex.png"):
            im = destrata(im)
        if f in ("canopy.png", "canopy1.png", "pine.png", "bush.png"):
            im = ImageEnhance.Color(im).enhance(0.94)
    im.save(os.path.join(DST, f), optimize=True)
    print(f, im.size, os.path.getsize(os.path.join(DST, f)) // 1024, "KB")
print("total MB", sum(os.path.getsize(os.path.join(DST, f))
      for f in os.listdir(DST)) / 1e6)
