#!/usr/bin/env python3
"""Derive opaque, tileable surface textures from the v2 painted sheets.
Leaf/pine/trunk cards have alpha; for wrapping over sculpted 3D lobes we
fill transparent areas with a blurred/darkened version of the painting so
no black/magenta holes appear, and mirror-tile to hide seams.
Cliff: strong vertical blur turns the wavy horizontal strata (wood grain
look in v2) into vertical rock streaks, then contrast is restored."""
from PIL import Image, ImageFilter, ImageEnhance
import os

SRC = os.path.expanduser("~/workspace/millbrook-hero/textures_v2")
DST = os.path.expanduser("~/workspace/millbrook-hero/textures_v3")
os.makedirs(DST, exist_ok=True)

def load(n):
    return Image.open(os.path.join(SRC, n + ".png")).convert("RGBA")

def fill_alpha(img, dark=0.55):
    rgb = img.convert("RGB")
    blur = rgb.filter(ImageFilter.GaussianBlur(18))
    blur = ImageEnhance.Brightness(blur).enhance(dark)
    out = Image.composite(rgb, blur, img.getchannel("A"))
    return out

def mirror_tile(img, size=512):
    img = img.resize((size // 2, size // 2), Image.LANCZOS)
    out = Image.new("RGB", (size, size))
    out.paste(img, (0, 0))
    out.paste(img.transpose(Image.FLIP_LEFT_RIGHT), (size // 2, 0))
    out.paste(img.transpose(Image.FLIP_TOP_BOTTOM), (0, size // 2))
    out.paste(img.transpose(Image.ROTATE_180), (size // 2, size // 2))
    return out

def save(img, name):
    img.convert("RGB").save(os.path.join(DST, name + ".png"))
    print(name, img.size)

# canopy / pine / autumn surface textures (center crop = densest leaves)
for src, dst, dark in [("leaf0", "canopy", 0.5), ("leaf1", "canopy1", 0.52),
                       ("pine0", "pine", 0.55), ("autumn", "autumn", 0.55),
                       ("bush0", "bush", 0.5)]:
    im = fill_alpha(load(src), dark)
    w, h = im.size
    im = im.crop((int(w * .18), int(h * .12), int(w * .82), int(h * .88)))
    im = ImageEnhance.Brightness(im).enhance(0.74 if dst != "autumn" else 0.85)
    im = ImageEnhance.Color(im).enhance(0.88)
    save(mirror_tile(im), dst)

# trunk: vertical streaks
im = fill_alpha(load("trunk0"), 0.7)
save(mirror_tile(im), "trunk")

# cliff: kill horizontal wood-grain waves -> vertical streaks + strata hint
cliff = load("cliff").convert("RGB")
# anisotropic blur: blur vertically much more than horizontally
small = cliff.resize((cliff.width, 64), Image.LANCZOS).resize(cliff.size, Image.BICUBIC)
cliff2 = Image.blend(cliff, small, 0.88)
cliff2 = ImageEnhance.Contrast(cliff2).enhance(0.94)
cliff2 = ImageEnhance.Brightness(cliff2).enhance(0.84)
cliff2 = ImageEnhance.Color(cliff2).enhance(0.92)
save(mirror_tile(cliff2.resize((512, 512), Image.LANCZOS)), "cliff")

gorge = load("gorge").convert("RGB")
small = gorge.resize((gorge.width, 64), Image.LANCZOS).resize(gorge.size, Image.BICUBIC)
gorge2 = ImageEnhance.Brightness(ImageEnhance.Contrast(Image.blend(gorge, small, 0.72)).enhance(0.95)).enhance(0.72)
save(mirror_tile(gorge2.resize((512, 512), Image.LANCZOS)), "gorge")

for n in ["grass_tile", "ground_mid", "ground_bottom", "ground_top",
          "water", "rock_tex", "dirt_tile"]:
    im = load(n).convert("RGB")
    im.thumbnail((1024, 1024), Image.LANCZOS)
    save(im, n)

# waterfall keeps alpha, soften edges
wf = load("waterfall")
wf.save(os.path.join(DST, "waterfall.png"))
print("waterfall", wf.size)
