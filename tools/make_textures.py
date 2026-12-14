#!/usr/bin/env python3
"""Painterly textures for Millbrook hero frame. No low-poly flat colors:
everything is dense dab/stroke painting over fbm fields."""
import math, os, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

OUT = os.path.join(os.path.dirname(__file__), "..", "textures")
os.makedirs(OUT, exist_ok=True)
rng = random.Random(20261214)
np_rng = np.random.default_rng(20261214)

def fbm(w, h, octaves=(4, 8, 16, 32, 64), weights=None):
    weights = weights or [1.0 / (i + 1) for i in range(len(octaves))]
    acc = np.zeros((h, w), dtype=np.float64)
    for o, wt in zip(octaves, weights):
        small = np_rng.random((o, o))
        img = Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        acc += np.asarray(img, dtype=np.float64) / 255.0 * wt
    acc /= sum(weights)
    return acc

def ramp(t, stops):
    """t: float array 0..1, stops: list of (pos, (r,g,b)) -> rgb array"""
    out = np.zeros(t.shape + (3,), dtype=np.float64)
    for i in range(len(stops) - 1):
        p0, c0 = stops[i]; p1, c1 = stops[i + 1]
        m = (t >= p0) & (t <= p1)
        f = np.clip((t - p0) / max(p1 - p0, 1e-6), 0, 1)[..., None]
        out[m] = (np.array(c0) * (1 - f) + np.array(c1) * f)[m]
    out[t < stops[0][0]] = stops[0][1]
    out[t > stops[-1][0]] = stops[-1][1]
    return out

def save(img, name):
    img.save(os.path.join(OUT, name))
    print(name, img.size)

def leaf_shape(d, cx, cy, length, width, angle, color):
    ca, sa = math.cos(angle), math.sin(angle)
    pts = []
    for lx, ly in [(0, -length/2), (width/2, -length*0.1), (width*0.32, length*0.32),
                   (0, length/2), (-width*0.32, length*0.32), (-width/2, -length*0.1)]:
        pts.append((cx + lx*ca - ly*sa, cy + lx*sa + ly*ca))
    d.polygon(pts, fill=color)

def make_leaf_cluster(name, palette, n=3400, size=1024, needle=False):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    lobes = [(rng.uniform(0.3, 0.7), rng.uniform(0.32, 0.66), rng.uniform(0.15, 0.26))
             for _ in range(12)]
    # dark under-mass first
    for i in range(n):
        lx, ly, lr = rng.choice(lobes)
        x = rng.gauss(lx, lr * 0.52) * size
        y = rng.gauss(ly, lr * 0.48) * size
        if not (0 <= x < size and 0 <= y < size):
            continue
        depth = i / n  # later = nearer/brighter
        top_light = 1.0 - (y / size)
        t = np.clip(depth * 0.65 + top_light * 0.45 + rng.uniform(-0.12, 0.12), 0, 1)
        col = ramp(np.array([t]), palette)[0]
        a = int(rng.uniform(200, 255))
        ang = rng.uniform(0, math.tau)
        if needle:
            L = rng.uniform(10, 24)
            d.line([x, y, x + math.cos(ang)*L, y + math.sin(ang)*L],
                   fill=tuple(col.astype(int)) + (a,), width=rng.randint(3, 6))
        else:
            leaf_shape(d, x, y, rng.uniform(22, 52), rng.uniform(13, 27), ang,
                       tuple(col.astype(int)) + (a,))
    # sunlit tips
    for i in range(700):
        lx, ly, lr = rng.choice(lobes)
        x = rng.gauss(lx, lr * 0.48) * size
        y = rng.gauss(ly - 0.05, lr * 0.44) * size
        if 0 <= x < size and 0 <= y < size:
            col = ramp(np.array([rng.uniform(0.82, 1.0)]), palette)[0]
            leaf_shape(d, x, y, rng.uniform(10, 22), rng.uniform(6, 12),
                       rng.uniform(0, math.tau), tuple(col.astype(int)) + (235,))
    img = img.filter(ImageFilter.GaussianBlur(1.5))
    rgb = ImageEnhance.Color(img.convert("RGB")).enhance(0.62)
    rgb.putalpha(img.split()[3])
    save(rgb, name)

GREEN = [(0, (34, 68, 38)), (0.35, (54, 106, 56)), (0.62, (82, 140, 70)),
         (0.85, (120, 176, 92)), (1, (172, 210, 128))]
PINE = [(0, (30, 74, 44)), (0.4, (46, 114, 62)), (0.7, (70, 148, 80)), (1, (132, 196, 116))]
AUTUMN = [(0, (74, 44, 14)), (0.4, (140, 84, 20)), (0.7, (196, 128, 30)), (1, (238, 186, 74))]
make_leaf_cluster("leaf_cluster.png", GREEN, n=9500)
make_leaf_cluster("pine_cluster.png", PINE, n=15000, needle=True)
make_leaf_cluster("autumn_cluster.png", AUTUMN)

def grass_base(w, h, dark=False):
    n = fbm(w, h) * 0.62 + fbm(w, h, (3, 6, 12)) * 0.38
    stops = [(0, (74, 100, 48)), (0.35, (108, 134, 60)), (0.62, (148, 166, 80)),
             (0.85, (190, 196, 108)), (1, (218, 216, 142))]
    if dark:
        stops = [(p, tuple(int(c * 0.82) for c in col)) for p, col in stops]
    arr = ramp(np.clip(n, 0, 1), stops)
    img = Image.fromarray(arr.astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(42000):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        t = rng.random()
        col = ramp(np.array([t]), stops)[0]
        L = rng.uniform(5, 13)
        lean = rng.uniform(-3, 3)
        d.line([x, y, x + lean, y - L], fill=tuple(col.astype(int)) + (170,), width=2)
    for _ in range(2600):  # dry pale flecks
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        d.line([x, y, x + rng.uniform(-2, 2), y - rng.uniform(4, 9)],
               fill=(226, 220, 150, 130), width=2)
    return ImageEnhance.Color(img.filter(ImageFilter.GaussianBlur(0.5)).convert('RGB')).enhance(0.8).convert('RGBA')

def paint_path(img, rect, points, width_world):
    """rect=(x0,z0,x1,z1) world; points world (x,z). Soft painted dirt ribbon."""
    w, h = img.size
    x0, z0, x1, z1 = rect
    def uv(x, z):
        return ((x - x0) / (x1 - x0) * w, (z - z0) / (z1 - z0) * h)
    px_per_world = w / (x1 - x0)
    mask = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(mask)
    # catmull-rom-ish sampling
    pts = [points[0]] + points + [points[-1]]
    samples = []
    for i in range(len(pts) - 3):
        p0, p1, p2, p3 = pts[i:i+4]
        for s in range(40):
            t = s / 40
            x = 0.5*((2*p1[0]) + (-p0[0]+p2[0])*t + (2*p0[0]-5*p1[0]+4*p2[0]-p3[0])*t*t
                     + (-p0[0]+3*p1[0]-3*p2[0]+p3[0])*t**3)
            z = 0.5*((2*p1[1]) + (-p0[1]+p2[1])*t + (2*p0[1]-5*p1[1]+4*p2[1]-p3[1])*t*t
                     + (-p0[1]+3*p1[1]-3*p2[1]+p3[1])*t**3)
            samples.append((x, z))
    for (x, z) in samples:
        cx, cy = uv(x, z)
        r = width_world * 0.5 * px_per_world * rng.uniform(0.92, 1.08)
        md.ellipse([cx-r, cy-r*0.82, cx+r, cy+r*0.82], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(14))
    # dirt layer
    n = fbm(w, h, (6, 14, 30, 70))
    dirt = ramp(np.clip(n, 0, 1), [(0, (176, 152, 112)), (0.5, (205, 182, 140)),
                                   (1, (228, 208, 168))])
    dirt_img = Image.fromarray(dirt.astype(np.uint8)).convert("RGBA")
    dd = ImageDraw.Draw(dirt_img, "RGBA")
    for _ in range(9000):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        dd.ellipse([x, y, x+rng.uniform(2, 7), y+rng.uniform(1, 4)],
                   fill=rng.choice([(150, 128, 92, 90), (238, 224, 186, 90),
                                    (188, 164, 120, 90)]))
    img.paste(dirt_img, (0, 0), mask)
    # grass fringe strokes over path edge
    d = ImageDraw.Draw(img, "RGBA")
    ma = np.asarray(mask)
    for _ in range(5000):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        if 40 < ma[int(y), int(x)] < 215:
            d.line([x, y, x+rng.uniform(-3, 3), y-rng.uniform(5, 12)],
                   fill=rng.choice([(110, 140, 58, 200), (160, 176, 84, 200)]), width=2)
    return img

MID_RECT = (-17, -11, 7.5, 3)
BOT_RECT = (-17, 3, 7.5, 14)
mid = paint_path(grass_base(2048, 1170), MID_RECT,
                 [(-6.6, -11), (-6.2, -7.5), (-5.4, -4), (-4.4, -0.5), (-3.6, 3)], 2.7)
save(mid, "ground_mid.png")
bot = paint_path(grass_base(2048, 920), BOT_RECT,
                 [(-3.6, 3), (-3.4, 6), (-4.0, 9.5), (-3.7, 14)], 2.7)
save(bot, "ground_bottom.png")
save(grass_base(1024, 512, dark=True), "ground_top.png")
save(grass_base(1024, 1024), "grass_tile.png")

def make_cliff():
    w, h = 2048, 1024
    n = fbm(w, h, (4, 9, 20, 44, 90))
    cols = fbm(w, 8, (16, 34))  # vertical column variation
    col_field = np.repeat(cols[:1, :], h, axis=0)
    strata = 0.5 + 0.5 * np.sin(np.linspace(0, 26, h)[:, None] + n * 5.0)
    t = np.clip(n * 0.38 + col_field * 0.52 + strata * 0.14, 0, 1)
    arr = ramp(t, [(0, (102, 94, 84)), (0.32, (140, 130, 114)), (0.58, (172, 160, 140)),
                   (0.82, (200, 188, 166)), (1, (224, 212, 190))])
    # vertical gradient: light rim top, AO bottom
    grad = np.linspace(1.1, 0.74, h)[:, None, None]
    arr = np.clip(arr * grad, 0, 255)
    img = Image.fromarray(arr.astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(0):  # dark vertical grooves / cracks
        x = rng.uniform(0, w); y = rng.uniform(0, h * 0.5)
        length = rng.uniform(120, 620)
        pts = [(x + rng.uniform(-9, 9) * (i / 8), y + length * i / 8) for i in range(9)]
        d.line(pts, fill=(66, 56, 44, rng.randint(36, 84)), width=rng.randint(5, 13))
    for _ in range(10):  # horizontal ledge highlights
        y = rng.uniform(30, h - 30); x = rng.uniform(0, w - 300)
        d.line([x, y, x + rng.uniform(90, 320), y + rng.uniform(-6, 6)],
               fill=(232, 218, 192, rng.randint(22, 52)), width=rng.randint(2, 5))
    for _ in range(5000):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        d.point((x, y), fill=rng.choice([(70, 60, 48, 120), (222, 204, 172, 120)]))
    save(img.filter(ImageFilter.GaussianBlur(0.8)), "cliff.png")

make_cliff()

def make_waterfall():
    w, h = 1024, 1024
    n = fbm(w, h, (30, 70, 140))
    arr = ramp(np.clip(n, 0, 1), [(0, (148, 186, 200)), (0.4, (196, 226, 232)),
                                  (0.75, (236, 248, 250)), (1, (255, 255, 255))])
    img = Image.fromarray(arr.astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(2400):  # vertical streaks
        x = rng.uniform(0, w); y = rng.uniform(-80, h)
        length = rng.uniform(120, 700)
        col = rng.choice([(255, 255, 255), (214, 238, 244), (150, 196, 212),
                          (110, 164, 188)])
        d.line([x, y, x + rng.uniform(-7, 7), y + length],
               fill=col + (rng.randint(60, 190),), width=rng.randint(1, 5))
    for _ in range(900):  # foam blotches, denser at bottom
        y = h - abs(rng.gauss(0, h * 0.16))
        x = rng.uniform(0, w); r = rng.uniform(6, 34)
        d.ellipse([x-r, y-r*0.45, x+r, y+r*0.45], fill=(255, 255, 255, rng.randint(70, 200)))
    # feather side alpha
    a = np.asarray(img)[:, :, 3].astype(np.float64)
    edge = np.clip(np.minimum(np.arange(w), np.arange(w)[::-1]) / 46.0, 0, 1)
    a *= edge[None, :]
    out = np.asarray(img).copy(); out[:, :, 3] = a.astype(np.uint8)
    save(Image.fromarray(out).filter(ImageFilter.GaussianBlur(0.6)), "waterfall.png")

make_waterfall()

def make_water():
    w = h = 1024
    n = fbm(w, h, (5, 12, 28, 60))
    arr = ramp(np.clip(n, 0, 1), [(0, (56, 90, 106)), (0.45, (84, 120, 136)),
                                  (0.8, (124, 156, 164)), (1, (168, 194, 190))])
    img = Image.fromarray(arr.astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(2600):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        ln = rng.uniform(14, 70)
        d.arc([x-ln, y-ln*0.22, x+ln, y+ln*0.22], rng.uniform(0, 60), rng.uniform(120, 220),
              fill=(226, 242, 240, rng.randint(30, 110)), width=2)
    save(img.filter(ImageFilter.GaussianBlur(0.7)), "water.png")

make_water()

def make_rock():
    w = h = 512
    n = fbm(w, h, (4, 10, 24, 52))
    arr = ramp(np.clip(n, 0, 1), [(0, (92, 82, 70)), (0.5, (146, 132, 112)),
                                  (1, (196, 180, 154))])
    img = Image.fromarray(arr.astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(5000):
        x, y = rng.uniform(0, w), rng.uniform(0, h)
        d.point((x, y), fill=rng.choice([(66, 58, 48, 130), (216, 200, 172, 130)]))
    save(img.filter(ImageFilter.GaussianBlur(0.6)), "rock.png")

make_rock()

def make_trunk():
    w, h = 256, 512
    n = fbm(w, h, (40, 90))
    arr = ramp(np.clip(n, 0, 1), [(0, (74, 46, 26)), (0.5, (122, 78, 42)),
                                  (1, (168, 112, 62))])
    img = Image.fromarray(arr.astype(np.uint8)).convert("RGBA")
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(240):
        x = rng.uniform(0, w)
        d.line([x, 0, x + rng.uniform(-14, 14), h],
               fill=rng.choice([(56, 34, 18, 130), (186, 132, 76, 110)]),
               width=rng.randint(1, 4))
    save(img, "trunk.png")

make_trunk()

def make_tuft():
    w = h = 256
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    for _ in range(210):
        bx = w/2 + rng.gauss(0, 34)
        tip_x = bx + rng.gauss(0, 52)
        tip_y = h - rng.uniform(90, 240)
        t = rng.random()
        col = ramp(np.array([t]), [(0, (70, 104, 40)), (0.6, (128, 158, 62)),
                                   (1, (198, 204, 110))])[0]
        mid = ((bx + tip_x)/2 + rng.uniform(-8, 8), (h + tip_y)/2)
        d.line([bx, h, mid[0], mid[1], tip_x, tip_y],
               fill=tuple(col.astype(int)) + (235,), width=rng.randint(3, 6))
    save(img.filter(ImageFilter.GaussianBlur(0.5)), "grass_tuft.png")

make_tuft()

def make_character():
    """Small chibi girl, long white hair, red/black dress — painted sprite."""
    w, h = 320, 420
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img, "RGBA")
    cx = w // 2
    # hair back mass
    hair = [(cx-58, 66), (cx-72, 150), (cx-64, 258), (cx-38, 322), (cx-8, 288),
            (cx+16, 330), (cx+44, 292), (cx+66, 320), (cx+62, 210), (cx+70, 130),
            (cx+50, 58), (cx+12, 30), (cx-34, 36)]
    d.polygon(hair, fill=(238, 236, 230, 255))
    strand = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(strand, "RGBA")
    for _ in range(170):
        x = cx + rng.gauss(0, 34)
        y0 = rng.uniform(44, 110); y1 = y0 + rng.uniform(120, 230)
        col = rng.choice([(198, 200, 206, 130), (255, 255, 252, 150),
                          (172, 176, 192, 100)])
        sd.line([x, y0, x + rng.gauss(0, 10), min(y1, 330)], fill=col, width=3)
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).polygon(hair, fill=255)
    img.paste(strand, (0, 0), Image.composite(strand.split()[3], Image.new("L", (w, h), 0), mask))
    d = ImageDraw.Draw(img, "RGBA")
    # dress
    d.polygon([(cx-34, 196), (cx+34, 196), (cx+52, 318), (cx+18, 338),
               (cx-20, 338), (cx-54, 316)], fill=(44, 38, 48, 255))
    d.polygon([(cx-34, 196), (cx+34, 196), (cx+40, 248), (cx-40, 248)],
              fill=(178, 40, 44, 255))
    d.polygon([(cx-40, 248), (cx+40, 248), (cx+46, 292), (cx-46, 292)],
              fill=(236, 228, 214, 255))
    # scarf tails red to the right
    d.polygon([(cx+26, 206), (cx+96, 238), (cx+104, 262), (cx+34, 244)],
              fill=(204, 52, 48, 255))
    # arms
    d.line([cx-34, 214, cx-58, 278], fill=(52, 44, 54, 255), width=17)
    d.line([cx+34, 214, cx+56, 272], fill=(52, 44, 54, 255), width=17)
    d.ellipse([cx-66, 270, cx-48, 290], fill=(246, 214, 190, 255))
    d.ellipse([cx+48, 264, cx+66, 284], fill=(246, 214, 190, 255))
    # legs + boots
    d.line([cx-18, 330, cx-20, 382], fill=(70, 50, 44, 255), width=16)
    d.line([cx+18, 330, cx+20, 382], fill=(70, 50, 44, 255), width=16)
    d.polygon([(cx-32, 378), (cx-6, 378), (cx-4, 404), (cx-36, 404)], fill=(120, 62, 40, 255))
    d.polygon([(cx+8, 378), (cx+34, 378), (cx+38, 404), (cx+6, 404)], fill=(120, 62, 40, 255))
    # face (front, hair framing)
    d.ellipse([cx-40, 62, cx+40, 158], fill=(250, 222, 198, 255))
    d.pieslice([cx-52, 34, cx+52, 132], 180, 360, fill=(242, 240, 234, 255))
    d.polygon([(cx-52, 92), (cx-30, 70), (cx-26, 168), (cx-48, 196)], fill=(238, 236, 230, 255))
    d.polygon([(cx+52, 92), (cx+30, 70), (cx+26, 168), (cx+48, 196)], fill=(238, 236, 230, 255))
    for ex in (-17, 17):  # eyes
        d.ellipse([cx+ex-6, 112, cx+ex+6, 132], fill=(70, 34, 40, 255))
        d.ellipse([cx+ex-2, 114, cx+ex+3, 121], fill=(255, 255, 255, 255))
    d.arc([cx-8, 132, cx+8, 146], 15, 165, fill=(170, 90, 90, 255), width=3)
    d.ellipse([cx-34, 128, cx-16, 142], fill=(244, 168, 158, 130))
    d.ellipse([cx+16, 128, cx+34, 142], fill=(244, 168, 158, 130))
    img = img.filter(ImageFilter.GaussianBlur(0.8))
    save(img, "character.png")

make_character()
print("DONE")
