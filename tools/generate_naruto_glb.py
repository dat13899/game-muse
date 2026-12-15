#!/usr/bin/env python3
"""Generate Adult Hokage Naruto (Seventh Hokage) as a smooth-skinned, fully rigged
glTF 2.0 (.glb) character with embedded anime face (blue eyes + cheek whiskers),
Konoha headband plate, red-flame Hokage cloak, orange-zipper black jacket,
and baked ninja skeletal animations (Idle, Walk, Run, Jump, Dash)."""
import os
import json
import math
import zlib
import struct
import numpy as np

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_GLB = os.path.join(BASE, "models", "hero.glb")


def encode_png_rgba(img: np.ndarray) -> bytes:
    h, w, _ = img.shape
    raw = b"".join(b"\x00" + img[y].tobytes() for y in range(h))

    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    ihdr = struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0)
    return (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", ihdr)
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )


def make_naruto_face_texture(size: int = 1024) -> bytes:
    """Paint high-detail Adult Hokage Naruto face: warm anime peach skin, sharp layered
    sapphire-blue eyes with limbal ring & iris fibers, crisp tapered cheek whiskers,
    subtle cheek/chin/brow shading, and confident Hokage smile."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    u = xx / size
    v = yy / size

    tex = np.zeros((size, size, 4), dtype=np.float32)
    # Warm anime peach skin base (balanced so bright daylight won't wash it out)
    tex[..., 0] = 0.94
    tex[..., 1] = 0.75
    tex[..., 2] = 0.61
    tex[..., 3] = 1.0

    def blend(mask, r, g, b, a=1.0):
        m = np.clip(mask * a, 0.0, 1.0)[..., None]
        col = np.array([r, g, b], dtype=np.float32)
        tex[..., :3] = tex[..., :3] * (1.0 - m) + col * m

    # Subtle side-face contour, chin shadow, and under-headband forehead shadow
    side_sh = np.clip((np.abs(u - 0.50) - 0.28) / 0.18, 0.0, 1.0) * np.clip((v - 0.44) * 5.0, 0.0, 1.0)
    blend(side_sh, 0.84, 0.62, 0.50, 0.24)
    chin_sh = np.clip((v - 0.77) / 0.23, 0.0, 1.0)
    blend(chin_sh, 0.82, 0.58, 0.48, 0.34)
    fore_sh = np.clip((0.465 - v) / 0.075, 0.0, 1.0) * np.clip((0.28 - np.abs(u - 0.50)) * 9.0, 0.0, 1.0)
    blend(fore_sh, 0.82, 0.59, 0.48, 0.32)

    # Soft warm cheekbone blush accents
    for side in (-1.0, 1.0):
        bx = (u - (0.50 + side * 0.125)) / 0.055
        by = (v - 0.625) / 0.030
        blush = np.clip(1.0 - (bx * bx + by * by), 0.0, 1.0)
        blend(blush * blush, 0.95, 0.60, 0.52, 0.18)

    # Sharp blue anime eyes (Adult Naruto: wider, confident, sharp shonen gaze)
    for side, cx in ((-1.0, 0.396), (1.0, 0.604)):
        cy = 0.542
        ex = (u - cx) / 0.058
        ey = (v - cy) / 0.036

        # Almond sclera shape with crisp inner/outer taper
        sclera_r = np.sqrt(ex ** 2 + (ey * (1.0 + 0.16 * side * ex)) ** 2)
        sclera_m = np.clip((1.0 - sclera_r) * 20.0, 0.0, 1.0)
        blend(sclera_m, 0.98, 0.98, 1.00, 1.0)
        # Cool upper-lid cast shadow on sclera
        sclera_top = sclera_m * np.clip((-ey - 0.06) * 2.5, 0.0, 1.0)
        blend(sclera_top, 0.68, 0.74, 0.86, 0.60)

        # Layered cobalt-to-sky-blue iris with dark limbal ring & subtle radial fibers
        ix = (u - (cx - side * 0.002)) / 0.030
        iy = (v - (cy + 0.002)) / 0.031
        iris_r = np.sqrt(ix ** 2 + iy ** 2)
        iris_ang = np.arctan2(iy, ix)
        iris_m = np.clip((1.0 - iris_r) * 22.0, 0.0, 1.0) * sclera_m
        grad_y = np.clip((iy + 0.85) / 1.70, 0.0, 1.0)
        fibers = 0.90 + 0.10 * np.sin(iris_ang * 18.0 + iris_r * 6.0)
        ir_r = (0.05 + 0.25 * grad_y) * fibers
        ir_g = (0.28 + 0.50 * grad_y) * fibers
        ir_b = (0.74 + 0.25 * grad_y) * fibers
        tex[..., 0] = tex[..., 0] * (1.0 - iris_m) + ir_r * iris_m
        tex[..., 1] = tex[..., 1] * (1.0 - iris_m) + ir_g * iris_m
        tex[..., 2] = tex[..., 2] * (1.0 - iris_m) + ir_b * iris_m

        # Crisp dark limbal outer ring on iris
        limb_m = np.clip(1.0 - np.abs(iris_r - 0.91) / 0.13, 0.0, 1.0) * sclera_m
        blend(limb_m, 0.04, 0.10, 0.28, 0.94)

        # Deep navy-black pupil + upper iris shadow crescent
        pup_r = np.sqrt((ix / 0.37) ** 2 + (iy / 0.39) ** 2)
        blend(np.clip((1.0 - pup_r) * 18.0, 0.0, 1.0) * iris_m, 0.04, 0.07, 0.15, 0.98)
        iris_top_sh = iris_m * np.clip((-iy - 0.16) * 2.5, 0.0, 1.0)
        blend(iris_top_sh, 0.04, 0.10, 0.28, 0.48)

        # Bright luminous crescent along lower iris
        cres = iris_m * np.clip((iy - 0.20) * 2.5, 0.0, 1.0) * np.clip((0.82 - iris_r) * 4.0, 0.0, 1.0)
        blend(cres, 0.56, 0.90, 1.00, 0.60)

        # Crisp slanted upper eyelash + wing taper + subtle lower lash & eyelid crease
        arch_y = cy - 0.031 + 0.013 * (ex ** 2) + side * 0.005 * ex
        lash_w = 0.0086 * (1.0 - 0.22 * np.clip(np.abs(ex) - 0.5, 0.0, 1.0))
        lash_m = np.clip(1.0 - np.abs(v - arch_y) / lash_w, 0.0, 1.0) * np.clip((1.16 - np.abs(ex)) * 10.0, 0.0, 1.0)
        blend(lash_m, 0.07, 0.06, 0.09, 1.0)

        low_y = cy + 0.030 - 0.006 * (ex ** 2)
        low_m = np.clip(1.0 - np.abs(v - low_y) / 0.0030, 0.0, 1.0) * np.clip((0.76 - np.abs(ex)) * 10.0, 0.0, 1.0)
        blend(low_m, 0.22, 0.15, 0.15, 0.70)

        crease_y = arch_y - 0.013
        crease_m = np.clip(1.0 - np.abs(v - crease_y) / 0.0024, 0.0, 1.0) * np.clip((0.90 - np.abs(ex)) * 10.0, 0.0, 1.0)
        blend(crease_m, 0.58, 0.38, 0.30, 0.65)

        # Dual specular catchlights
        c1 = np.sqrt(((u - (cx - 0.011)) / 0.0085) ** 2 + ((v - (cy - 0.009)) / 0.0085) ** 2)
        c2 = np.sqrt(((u - (cx + 0.011)) / 0.0045) ** 2 + ((v - (cy + 0.011)) / 0.0048) ** 2)
        blend(np.clip((1.0 - c1) * 14.0, 0.0, 1.0), 1.0, 1.0, 1.0, 0.98)
        blend(np.clip((1.0 - c2) * 14.0, 0.0, 1.0), 1.0, 1.0, 1.0, 0.92)

        # Bold golden-amber eyebrows angled resolutely inward
        brow_y = cy - 0.056 + side * 0.012 * ex + 0.006 * (ex ** 2)
        brow_taper = np.clip((1.02 - np.abs(ex)) * 1.4, 0.20, 1.0)
        brow_m = np.clip(1.0 - np.abs(v - brow_y) / (0.0078 * brow_taper), 0.0, 1.0) * np.clip((1.02 - np.abs(ex)) * 10.0, 0.0, 1.0)
        blend(brow_m, 0.62, 0.44, 0.12, 0.98)
        brow_edge = np.clip(1.0 - np.abs(v - (brow_y + 0.0035)) / 0.0026, 0.0, 1.0) * np.clip((0.96 - np.abs(ex)) * 10.0, 0.0, 1.0)
        blend(brow_edge, 0.30, 0.20, 0.08, 0.62)

    # Signature 3 tapered brush-stroke whisker marks on each cheek
    for side in (-1.0, 1.0):
        for idx, (vy, ang, w_len) in enumerate(((0.614, 0.11, 0.044), (0.646, 0.03, 0.050), (0.678, -0.06, 0.042))):
            cx0 = 0.50 + side * 0.142
            dx = (u - cx0) * side
            dy = (v - vy) - side * (u - cx0) * ang
            taper = np.clip(1.0 - (np.abs(dx) / w_len) ** 1.8, 0.0, 1.0)
            thick = 0.0038 * (0.20 + 0.80 * taper)
            line_m = np.clip(1.0 - np.abs(dy) / np.maximum(0.0009, thick), 0.0, 1.0) * np.clip((w_len - np.abs(dx)) * 90.0, 0.0, 1.0)
            blend(line_m, 0.22, 0.13, 0.10, 0.96)

    # Sculpted anime nose shadow + tiny nostril accents + bridge highlight
    nose_sh = np.clip(1.0 - np.sqrt(((u - 0.505) / 0.010) ** 2 + ((v - 0.624) / 0.019) ** 2), 0.0, 1.0)
    blend(nose_sh, 0.68, 0.45, 0.34, 0.66)
    nose_hi = np.clip(1.0 - np.sqrt(((u - 0.497) / 0.005) ** 2 + ((v - 0.610) / 0.015) ** 2), 0.0, 1.0)
    blend(nose_hi, 1.00, 0.88, 0.78, 0.38)
    for ns in (-1.0, 1.0):
        nd = np.sqrt(((u - (0.50 + ns * 0.009)) / 0.0036) ** 2 + ((v - 0.643) / 0.0024) ** 2)
        blend(np.clip((1.0 - nd) * 14.0, 0.0, 1.0), 0.42, 0.24, 0.18, 0.68)

    # Confident anime smile + subtle lower lip shadow
    mouth_y = 0.710 - 0.010 * ((u - 0.50) / 0.052) ** 2
    mouth_taper = np.clip(1.0 - (np.abs(u - 0.50) / 0.054) ** 2, 0.22, 1.0)
    mouth_m = np.clip(1.0 - np.abs(v - mouth_y) / (0.0042 * mouth_taper), 0.0, 1.0) * np.clip((0.054 - np.abs(u - 0.50)) * 90.0, 0.0, 1.0)
    blend(mouth_m, 0.26, 0.13, 0.12, 0.96)
    lip_sh = np.clip(1.0 - np.sqrt(((u - 0.50) / 0.020) ** 2 + ((v - 0.731) / 0.007) ** 2), 0.0, 1.0)
    blend(lip_sh, 0.72, 0.50, 0.42, 0.54)

    # Clean shaded-skin swatch in top-right UV corner (for ear hollows / inter-toe crease)
    swatch_m = np.clip((u - 0.84) * 30.0, 0.0, 1.0) * np.clip((0.18 - v) * 30.0, 0.0, 1.0)
    blend(swatch_m, 0.80, 0.58, 0.47, 0.85)

    return encode_png_rgba(np.clip(tex * 255.0, 0, 255).astype(np.uint8))


def make_hair_texture(size: int = 512) -> bytes:
    """Golden-blonde anime hair texture with warm amber root-to-tip gradient & strand lines."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    u = xx / size
    v = yy / size
    tex = np.zeros((size, size, 4), dtype=np.float32)

    # Root (v=0) warm honey-amber -> mid vibrant Naruto gold -> tip bright sunlit blonde
    t_mid = np.clip(v / 0.65, 0.0, 1.0)
    t_tip = np.clip((v - 0.55) / 0.45, 0.0, 1.0)
    r = 0.80 + 0.16 * t_mid + 0.03 * t_tip
    g = 0.59 + 0.24 * t_mid + 0.07 * t_tip
    b = 0.18 + 0.14 * t_mid + 0.15 * t_tip

    # Fine anime hair strand streaks + subtle specular halo band near v ~ 0.38
    strands = (
        0.50 * np.sin(u * math.tau * 14.0 + v * 1.4)
        + 0.30 * np.sin(u * math.tau * 29.0 - v * 2.2)
        + 0.20 * np.cos(u * math.tau * 47.0)
    )
    halo = np.exp(-((v - 0.36) / 0.11) ** 2) * (0.55 + 0.45 * np.clip(strands + 0.3, 0.0, 1.0))

    tex[..., 0] = np.clip(r + strands * 0.045 + halo * 0.08, 0.0, 1.0)
    tex[..., 1] = np.clip(g + strands * 0.040 + halo * 0.08, 0.0, 1.0)
    tex[..., 2] = np.clip(b + strands * 0.025 + halo * 0.06, 0.0, 1.0)
    tex[..., 3] = 1.0
    return encode_png_rgba(np.clip(tex * 255.0, 0, 255).astype(np.uint8))


def make_plate_texture(size: int = 512) -> bytes:
    """High-res brushed metallic Konoha forehead protector plate with crisp engraved Leaf spiral & 6 rivets."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    u = xx / size
    v = yy / size
    tex = np.zeros((size, size, 4), dtype=np.float32)

    # Brushed titanium steel with diagonal anime metallic sheen bands
    brush = 0.022 * np.sin(v * 220.0)
    diag = np.exp(-(((u * 1.15 + v * 0.45) - 0.56) / 0.12) ** 2) * 0.14
    diag2 = np.exp(-(((u * 1.15 + v * 0.45) - 0.82) / 0.07) ** 2) * 0.09
    sheen = 0.72 + 0.08 * np.sin((u + v * 0.35) * math.pi) + brush + diag + diag2
    tex[..., 0] = np.clip(sheen * 0.94, 0.0, 1.0)
    tex[..., 1] = np.clip(sheen * 0.98, 0.0, 1.0)
    tex[..., 2] = np.clip(sheen * 1.05, 0.0, 1.0)
    tex[..., 3] = 1.0

    def blend(mask, r, g, b, a=1.0):
        m = np.clip(mask * a, 0.0, 1.0)[..., None]
        tex[..., :3] = tex[..., :3] * (1.0 - m) + np.array([r, g, b], dtype=np.float32) * m

    # Beveled dark frame along top/bottom/sides
    edge_v = np.maximum(np.clip((0.085 - v) * 55.0, 0.0, 1.0), np.clip((v - 0.915) * 55.0, 0.0, 1.0))
    edge_u = np.maximum(np.clip((0.035 - u) * 55.0, 0.0, 1.0), np.clip((u - 0.965) * 55.0, 0.0, 1.0))
    blend(np.maximum(edge_v, edge_u), 0.22, 0.25, 0.31, 0.85)
    # Bright inner bevel highlight along top edge
    top_hi = np.clip(1.0 - np.abs(v - 0.11) / 0.025, 0.0, 1.0) * np.clip((0.46 - np.abs(u - 0.50)) * 20.0, 0.0, 1.0)
    blend(top_hi, 0.96, 0.98, 1.00, 0.45)

    # Crisp Konoha Spiral + Leaf outer tip & stem tail
    dx = (u - 0.50) * 1.55
    dy = v - 0.52
    rr = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx)
    spiral_m = np.zeros_like(rr)
    for k in range(3):
        target_r = 0.042 + ((ang + math.pi) / (2.0 * math.pi) + k) * 0.082
        d_sp = np.abs(rr - target_r)
        spiral_m = np.maximum(spiral_m, np.clip(1.0 - d_sp / 0.0155, 0.0, 1.0))
    spiral_m *= np.clip((0.255 - rr) * 28.0, 0.0, 1.0)
    # Leaf outer triangle point on right + stem curving bottom-left
    tip_u = np.clip(1.0 - np.abs(dy + (dx - 0.23) * 0.52) / 0.018, 0.0, 1.0) * np.clip((dx - 0.15) * 22.0, 0.0, 1.0) * np.clip((0.36 - dx) * 22.0, 0.0, 1.0)
    tip_l = np.clip(1.0 - np.abs(dy - (0.10 - (dx - 0.16) * 0.55)) / 0.018, 0.0, 1.0) * np.clip((dx - 0.16) * 22.0, 0.0, 1.0) * np.clip((0.36 - dx) * 22.0, 0.0, 1.0)
    tail_m = np.clip(1.0 - np.abs((dx + 0.19) * 0.92 + (dy - 0.16)) / 0.018, 0.0, 1.0) * np.clip((0.30 - rr) * 16.0, 0.0, 1.0) * np.clip((dy - 0.09) * 22.0, 0.0, 1.0)
    emblem = np.maximum(spiral_m, np.maximum(np.maximum(tip_u, tip_l), tail_m))
    blend(emblem, 0.10, 0.12, 0.16, 0.98)

    # 3 metallic rivets on left & right ends with dark recess + specular dome
    for rx in (0.125, 0.875):
        for ry in (0.24, 0.50, 0.76):
            rd = np.sqrt(((u - rx) * 1.65) ** 2 + (v - ry) ** 2)
            rd_hi = np.sqrt(((u - (rx - 0.005)) * 1.65) ** 2 + (v - (ry - 0.012)) ** 2)
            blend(np.clip((0.048 - rd) * 45.0, 0.0, 1.0), 0.24, 0.27, 0.33, 0.96)
            blend(np.clip((0.034 - rd) * 45.0, 0.0, 1.0), 0.78, 0.82, 0.88, 0.96)
            blend(np.clip((0.016 - rd_hi) * 65.0, 0.0, 1.0), 0.99, 1.00, 1.00, 0.95)

    return encode_png_rgba(np.clip(tex * 255.0, 0, 255).astype(np.uint8))


def make_cloak_texture(size: int = 1024) -> bytes:
    """High-res White Hokage cloak with soft anime cloth fold shading, lapel seam trim,
    sweeping S-curved crimson anime flames with crisp dark ink contour, and authentic
    5-glyph red Seventh Hokage vertical brush calligraphy down the back."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    u = xx / size  # 0..1 wraps right-front -> back -> left-front (u=0.5 is center back)
    v = yy / size  # 0 (collar top) -> 1 (bottom hem)

    tex = np.zeros((size, size, 4), dtype=np.float32)
    # Crisp Hokage off-white fabric (slightly restrained so cel shading stays readable)
    tex[..., 0] = 0.92
    tex[..., 1] = 0.91
    tex[..., 2] = 0.89
    tex[..., 3] = 1.0

    def blend(mask, r, g, b, a=1.0):
        m = np.clip(mask * a, 0.0, 1.0)[..., None]
        tex[..., :3] = tex[..., :3] * (1.0 - m) + np.array([r, g, b], dtype=np.float32) * m

    # Soft anime vertical cloth drape shading synced to the 3D cloak folds (v > 0.25)
    drape_v = np.clip((v - 0.24) / 0.55, 0.0, 1.0)
    fold_wave = 0.5 + 0.5 * np.sin(u * math.tau * 7.0 + 0.35)
    fold_sh = np.clip((0.46 - fold_wave) * 2.2, 0.0, 1.0) * drape_v
    blend(fold_sh, 0.78, 0.80, 0.85, 0.42)
    # Fine crease ink hint inside deep fold valleys
    valley_line = np.clip(1.0 - np.abs(fold_wave - 0.08) / 0.06, 0.0, 1.0) * np.clip((v - 0.35) / 0.35, 0.0, 1.0) * np.clip((0.76 - v) * 14.0, 0.0, 1.0)
    blend(valley_line, 0.56, 0.59, 0.66, 0.35)

    # Under-collar & shoulder seam AO line (v ~ 0.155..0.195)
    collar_sh = np.exp(-((v - 0.168) / 0.022) ** 2)
    blend(collar_sh, 0.68, 0.70, 0.76, 0.42)
    collar_rim = np.clip((0.012 - v) * 120.0, 0.0, 1.0)
    blend(collar_rim, 0.48, 0.50, 0.56, 0.55)

    # Crisp stitched lapel trim lines along open front edges (u ~ 0.018 and u ~ 0.982)
    lapel_edge = np.maximum(np.clip((0.016 - u) * 120.0, 0.0, 1.0), np.clip((u - 0.984) * 120.0, 0.0, 1.0))
    blend(lapel_edge, 0.44, 0.46, 0.52, 0.65)
    lapel_stitch = np.maximum(
        np.clip(1.0 - np.abs(u - 0.026) / 0.0035, 0.0, 1.0),
        np.clip(1.0 - np.abs(u - 0.974) / 0.0035, 0.0, 1.0),
    ) * (0.45 + 0.55 * np.clip(np.sin(v * 260.0), 0.0, 1.0))
    blend(lapel_stitch, 0.58, 0.60, 0.66, 0.55)

    # Sweeping anime Hokage flames along lower hem (curved S-shaped tongues like reference!)
    # Shift phase by subtle S-curl dependent on height v so flame tips curl dramatically!
    v_rel = np.clip((0.92 - v) / 0.28, 0.0, 1.0)
    u_curl = u + 0.014 * np.sin(v_rel * math.pi * 1.45) * v_rel
    # Multi-tongue pattern: 8 primary curling tongues + secondary accent flicks
    p1 = (u_curl * 8.0) % 1.0
    p2 = (u_curl * 8.0 + 0.48) % 1.0
    # Sharp pointed tongue profile: tall curved spire + shorter secondary lick
    tongue1 = np.power(np.clip(1.0 - np.abs(p1 - 0.50) * 2.15, 0.0, 1.0), 1.45)
    tongue2 = np.power(np.clip(1.0 - np.abs(p2 - 0.50) * 2.50, 0.0, 1.0), 1.60)
    flame_h = 0.855 - 0.145 * tongue1 - 0.075 * tongue2
    # Keep bottom hem solidly crimson even in valleys
    signed_d = v - flame_h
    flame_mask = np.clip(signed_d * 110.0, 0.0, 1.0) * np.clip((v - 0.64) * 50.0, 0.0, 1.0)
    # Crisp dark-crimson ink contour along the flame boundary
    flame_edge = np.clip(1.0 - np.abs(signed_d) / 0.0065, 0.0, 1.0) * np.clip((v - 0.64) * 50.0, 0.0, 1.0)

    # Rich Hokage crimson gradient (brighter scarlet at tips -> deep crimson toward bottom hem)
    hem_grad = np.clip((v - 0.72) / 0.28, 0.0, 1.0)
    red_r = 0.76 - 0.16 * hem_grad
    red_g = 0.13 - 0.04 * hem_grad
    red_b = 0.21 - 0.04 * hem_grad
    tex[..., 0] = tex[..., 0] * (1.0 - flame_mask) + red_r * flame_mask
    tex[..., 1] = tex[..., 1] * (1.0 - flame_mask) + red_g * flame_mask
    tex[..., 2] = tex[..., 2] * (1.0 - flame_mask) + red_b * flame_mask
    blend(flame_edge, 0.36, 0.06, 0.11, 0.85)

    # Authentic 5-glyph vertical red brush calligraphy down center back ("七代目火影")
    # Note: u wraps clockwise around back (right-to-left when viewed from behind), so mirror u via (1.0 - u)
    u_bk = 1.0 - u

    def stroke_seg(u0, v0, u1, v1, w):
        du, dv = u1 - u0, v1 - v0
        l2 = du * du + dv * dv + 1e-8
        t = np.clip(((u_bk - u0) * du + (v - v0) * dv) / l2, 0.0, 1.0)
        dist = np.sqrt((u_bk - (u0 + du * t)) ** 2 + (v - (v0 + dv * t)) ** 2)
        return np.clip(1.0 - dist / w, 0.0, 1.0)

    kanji_m = np.zeros_like(u)
    w_k = 0.0056
    dv_k = 0.048  # Shift cleanly below shoulder curve onto the back drape
    glyph_segs = [
        # 七 (Seven)
        (0.476, 0.215 + dv_k, 0.524, 0.207 + dv_k, w_k),
        (0.496, 0.194 + dv_k, 0.496, 0.236 + dv_k, w_k),
        (0.496, 0.236 + dv_k, 0.524, 0.236 + dv_k, w_k),
        # 代 (Generation)
        (0.480, 0.264 + dv_k, 0.472, 0.296 + dv_k, w_k),
        (0.478, 0.280 + dv_k, 0.478, 0.312 + dv_k, w_k),
        (0.488, 0.284 + dv_k, 0.524, 0.276 + dv_k, w_k),
        (0.502, 0.262 + dv_k, 0.522, 0.312 + dv_k, w_k),
        # 目 (Ordinal)
        (0.482, 0.336 + dv_k, 0.482, 0.386 + dv_k, w_k),
        (0.518, 0.336 + dv_k, 0.518, 0.386 + dv_k, w_k),
        (0.482, 0.338 + dv_k, 0.518, 0.338 + dv_k, w_k),
        (0.482, 0.354 + dv_k, 0.518, 0.354 + dv_k, w_k),
        (0.482, 0.370 + dv_k, 0.518, 0.370 + dv_k, w_k),
        (0.482, 0.386 + dv_k, 0.518, 0.386 + dv_k, w_k),
        # 火 (Fire)
        (0.500, 0.412 + dv_k, 0.494, 0.456 + dv_k, w_k),
        (0.494, 0.456 + dv_k, 0.474, 0.474 + dv_k, w_k),
        (0.498, 0.448 + dv_k, 0.526, 0.474 + dv_k, w_k),
        (0.476, 0.428 + dv_k, 0.484, 0.442 + dv_k, w_k * 0.9),
        (0.522, 0.426 + dv_k, 0.512, 0.442 + dv_k, w_k * 0.9),
        # 影 (Shadow)
        (0.476, 0.500 + dv_k, 0.504, 0.500 + dv_k, w_k * 0.9),
        (0.476, 0.516 + dv_k, 0.504, 0.516 + dv_k, w_k * 0.9),
        (0.476, 0.500 + dv_k, 0.476, 0.520 + dv_k, w_k * 0.85),
        (0.504, 0.500 + dv_k, 0.504, 0.520 + dv_k, w_k * 0.85),
        (0.474, 0.534 + dv_k, 0.506, 0.534 + dv_k, w_k * 0.9),
        (0.490, 0.534 + dv_k, 0.490, 0.562 + dv_k, w_k * 0.9),
        (0.524, 0.502 + dv_k, 0.512, 0.518 + dv_k, w_k * 0.85),
        (0.526, 0.524 + dv_k, 0.512, 0.542 + dv_k, w_k * 0.85),
        (0.528, 0.546 + dv_k, 0.510, 0.566 + dv_k, w_k * 0.85),
    ]
    for s_args in glyph_segs:
        kanji_m = np.maximum(kanji_m, stroke_seg(*s_args))
    blend(kanji_m, 0.74, 0.11, 0.18, 0.96)

    return encode_png_rgba(np.clip(tex * 255.0, 0, 255).astype(np.uint8))


def make_jacket_texture(size: int = 512) -> bytes:
    """High-detail black high-collar shinobi jacket with structured seam panels,
    metallic collar snap rivets, and bright orange-copper interlocking center zipper."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    u = xx / size
    v = yy / size
    tex = np.zeros((size, size, 4), dtype=np.float32)
    # Matte charcoal-black shinobi fabric (lifted slightly so seams & snaps stay readable in cel shading)
    chest_hl = np.exp(-((v - 0.34) / 0.14) ** 2) * np.exp(-((np.abs(u - 0.50) - 0.08) / 0.06) ** 2)
    tex[..., 0] = 0.195 + 0.055 * chest_hl
    tex[..., 1] = 0.200 + 0.055 * chest_hl
    tex[..., 2] = 0.235 + 0.060 * chest_hl
    tex[..., 3] = 1.0

    def blend(mask, r, g, b, a=1.0):
        m = np.clip(mask * a, 0.0, 1.0)[..., None]
        tex[..., :3] = tex[..., :3] * (1.0 - m) + np.array([r, g, b], dtype=np.float32) * m

    # Dark cloth panel seams down chest & waist band hem
    for su in (0.39, 0.61):
        seam = np.clip(1.0 - np.abs(u - su) / 0.0055, 0.0, 1.0) * np.clip((v - 0.17) * 30.0, 0.0, 1.0)
        blend(seam, 0.08, 0.08, 0.10, 0.90)
        pipe = np.clip(1.0 - np.abs(u - (su + 0.006)) / 0.004, 0.0, 1.0) * np.clip((v - 0.17) * 30.0, 0.0, 1.0)
        blend(pipe, 0.34, 0.36, 0.42, 0.65)

    # Collar base seam & bottom jacket waist trim
    col_seam = np.clip(1.0 - np.abs(v - 0.175) / 0.008, 0.0, 1.0)
    blend(col_seam, 0.07, 0.07, 0.09, 0.85)
    hem_band = np.clip((v - 0.90) * 40.0, 0.0, 1.0)
    blend(hem_band, 0.10, 0.10, 0.13, 0.85)

    # Metallic collar eyelet snaps (matching the reference image's black high collar!)
    for su in (0.455, 0.545):
        for sv in (0.065, 0.135):
            rd = np.sqrt(((u - su) * 1.4) ** 2 + (v - sv) ** 2)
            blend(np.clip((0.014 - rd) * 90.0, 0.0, 1.0), 0.30, 0.32, 0.38, 0.95)
            blend(np.clip((0.008 - rd) * 110.0, 0.0, 1.0), 0.82, 0.85, 0.90, 0.95)

    # Dark zipper tape backing + bright orange-copper center zipper with fine teeth & slider pull
    tape_m = np.clip((0.030 - np.abs(u - 0.50)) * 90.0, 0.0, 1.0) * np.clip((v - 0.04) * 30.0, 0.0, 1.0)
    blend(tape_m, 0.08, 0.08, 0.10, 0.92)
    zip_m = np.clip((0.017 - np.abs(u - 0.50)) * 120.0, 0.0, 1.0) * np.clip((v - 0.05) * 30.0, 0.0, 1.0)
    teeth = 0.74 + 0.26 * np.sin(v * 340.0 + np.sign(u - 0.50) * 1.2)
    tex[..., 0] = tex[..., 0] * (1.0 - zip_m) + (0.96 * teeth) * zip_m
    tex[..., 1] = tex[..., 1] * (1.0 - zip_m) + (0.46 * teeth) * zip_m
    tex[..., 2] = tex[..., 2] * (1.0 - zip_m) + (0.14 * teeth) * zip_m
    # Metallic orange-gold zipper slider at top of chest
    slider = np.clip((0.016 - np.abs(u - 0.50)) * 120.0, 0.0, 1.0) * np.clip((0.022 - np.abs(v - 0.16)) * 120.0, 0.0, 1.0)
    blend(slider, 0.94, 0.58, 0.22, 0.98)

    return encode_png_rgba(np.clip(tex * 255.0, 0, 255).astype(np.uint8))


def make_pants_texture(size: int = 512) -> bytes:
    """Tailored dark shinobi pants with readable knee cloth folds, boot cuff seam,
    ankle wraps, instep sandal straps, and slate-grey rubber sole rim."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    u = xx / size
    v = yy / size
    tex = np.zeros((size, size, 4), dtype=np.float32)
    tex[..., 0] = 0.205
    tex[..., 1] = 0.210
    tex[..., 2] = 0.248
    tex[..., 3] = 1.0

    def blend(mask, r, g, b, a=1.0):
        m = np.clip(mask * a, 0.0, 1.0)[..., None]
        tex[..., :3] = tex[..., :3] * (1.0 - m) + np.array([r, g, b], dtype=np.float32) * m

    # Fabric knee/thigh diagonal crease folds + highlight ridges (v = 0.12..0.56)
    pants_m = np.clip((0.57 - v) * 35.0, 0.0, 1.0)
    fold1 = np.exp(-(((v - 0.43) + 0.04 * np.sin(u * math.tau * 2.0)) / 0.018) ** 2) * pants_m
    fold2 = np.exp(-(((v - 0.50) - 0.03 * np.cos(u * math.tau * 3.0)) / 0.016) ** 2) * pants_m
    blend(np.maximum(fold1, fold2), 0.09, 0.09, 0.12, 0.80)
    hi_fold = np.exp(-(((v - 0.46) + 0.03 * np.sin(u * math.tau * 2.0)) / 0.014) ** 2) * pants_m
    blend(hi_fold, 0.30, 0.31, 0.36, 0.55)
    # Crisp side seam highlight on outer thigh/knee
    seam_hi = np.clip(1.0 - np.abs(np.abs(u - 0.50) - 0.25) / 0.014, 0.0, 1.0) * pants_m
    blend(seam_hi, 0.32, 0.34, 0.40, 0.65)

    # Shinobi calf-high boot shaft (v = 0.57..0.93): deeper matte-leather tone with strap highlights
    boot_m = np.clip((v - 0.57) * 45.0, 0.0, 1.0) * np.clip((0.94 - v) * 45.0, 0.0, 1.0)
    blend(boot_m, 0.145, 0.150, 0.185, 0.88)
    for sv, col in ((0.575, (0.36, 0.38, 0.44)), (0.60, (0.07, 0.07, 0.09)), (0.78, (0.32, 0.34, 0.40)), (0.83, (0.07, 0.07, 0.09))):
        band = np.clip(1.0 - np.abs(v - sv) / 0.012, 0.0, 1.0)
        blend(band, col[0], col[1], col[2], 0.90)

    # Slate-grey rubber sandal sole along bottom (v > 0.93)
    sole_m = np.clip((v - 0.93) * 60.0, 0.0, 1.0)
    blend(sole_m, 0.34, 0.36, 0.40, 0.96)
    sole_line = np.clip(1.0 - np.abs(v - 0.93) / 0.008, 0.0, 1.0)
    blend(sole_line, 0.06, 0.06, 0.08, 0.95)

    return encode_png_rgba(np.clip(tex * 255.0, 0, 255).astype(np.uint8))


def make_bandage_texture(size: int = 256) -> bytes:
    """Overlapping white shinobi thigh bandage wraps with soft shadow grooves."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    u = xx / size
    v = yy / size
    tex = np.zeros((size, size, 4), dtype=np.float32)
    # Diagonal wrap strips
    phase = (v * 5.0 + u * 0.45) % 1.0
    groove = np.exp(-((phase - 0.06) / 0.065) ** 2)
    weave = 0.018 * np.sin(u * 140.0) * np.cos(v * 140.0)
    shade = 0.93 - 0.22 * groove + weave
    tex[..., 0] = np.clip(shade * 1.00, 0.0, 1.0)
    tex[..., 1] = np.clip(shade * 0.98, 0.0, 1.0)
    tex[..., 2] = np.clip(shade * 0.94, 0.0, 1.0)
    tex[..., 3] = 1.0
    return encode_png_rgba(np.clip(tex * 255.0, 0, 255).astype(np.uint8))


def _q_mul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return [
        aw*bx + ax*bw + ay*bz - az*by,
        aw*by - ax*bz + ay*bw + az*bx,
        aw*bz + ax*by - ay*bx + az*bw,
        aw*bw - ax*bx - ay*by - az*bz,
    ]


def q_from_euler(rx: float, ry: float, rz: float):
    """Yaw(Y) -> Pitch(X) -> Roll(Z) -> unit quaternion (x, y, z, w) for glTF."""
    qx = [math.sin(rx * 0.5), 0.0, 0.0, math.cos(rx * 0.5)]
    qy = [0.0, math.sin(ry * 0.5), 0.0, math.cos(ry * 0.5)]
    qz = [0.0, 0.0, math.sin(rz * 0.5), math.cos(rz * 0.5)]
    q = _q_mul(qy, _q_mul(qx, qz))
    n = math.sqrt(q[0]*q[0] + q[1]*q[1] + q[2]*q[2] + q[3]*q[3]) + 1e-8
    return [q[0]/n, q[1]/n, q[2]/n, q[3]/n]


# Adult Hokage Naruto Skeleton (25 bones including hands + ankles, height ~1.68m)
BONES = [
    ("hips",           -1, (0.00,  0.84,  0.00)),  # 0
    ("spine",           0, (0.00,  0.14,  0.00)),  # 1
    ("chest",           1, (0.00,  0.22,  0.00)),  # 2
    ("neck",            2, (0.00,  0.18,  0.00)),  # 3
    ("head",            3, (0.00,  0.07,  0.00)),  # 4
    ("arm_l",           2, (0.165,  0.11,  0.00)), # 5
    ("forearm_l",       5, (0.04,  -0.23,  0.00)), # 6
    ("hand_l",          6, (0.02,  -0.23,  0.03)), # 7
    ("arm_r",           2, (-0.165, 0.11,  0.00)), # 8
    ("forearm_r",       8, (-0.04, -0.23,  0.00)), # 9
    ("hand_r",          9, (-0.02, -0.23,  0.03)), # 10
    ("thigh_l",         0, (0.10, -0.02,  0.00)),  # 11
    ("shin_l",         11, (0.00, -0.39,  0.00)),  # 12
    ("foot_l",         12, (0.00, -0.36,  0.00)),  # 13
    ("thigh_r",         0, (-0.10, -0.02, 0.00)),  # 14
    ("shin_r",         14, (0.00, -0.39,  0.00)),  # 15
    ("foot_r",         15, (0.00, -0.36,  0.00)),  # 16
    ("cloak_back",      2, (0.00,  0.14, -0.11)),  # 17
    ("cloak_back_low", 17, (0.00, -0.34, -0.06)),  # 18
    ("cloak_l",         2, (0.16,  0.14,  0.00)),  # 19
    ("cloak_l_low",    19, (0.06, -0.34,  0.00)),  # 20
    ("cloak_r",         2, (-0.16, 0.14,  0.00)),  # 21
    ("cloak_r_low",    21, (-0.06, -0.34, 0.00)),  # 22
    ("band_tail_l",     4, (0.02,  0.14, -0.14)),  # 23
    ("band_tail_r",     4, (-0.02, 0.14, -0.14)),  # 24
]
BONE_IDX = {b[0]: i for i, b in enumerate(BONES)}

BONE_WORLD = []
for i, (_, p, loc) in enumerate(BONES):
    BONE_WORLD.append(np.array(loc, dtype=np.float32) if p < 0 else BONE_WORLD[p] + np.array(loc, dtype=np.float32))


class SkinnedPrim:
    def __init__(self, mat_idx: int):
        self.mat_idx = mat_idx
        self.pos, self.norm, self.uv, self.joints, self.weights, self.indices = [], [], [], [], [], []

    def add_vtx(self, p, n, uv, j4, w4):
        idx = len(self.pos)
        self.pos.append([float(p[0]), float(p[1]), float(p[2])])
        ln = math.sqrt(n[0]*n[0] + n[1]*n[1] + n[2]*n[2]) + 1e-8
        self.norm.append([float(n[0]/ln), float(n[1]/ln), float(n[2]/ln)])
        self.uv.append([float(uv[0]), float(uv[1])])
        s = sum(w4) + 1e-8
        self.joints.append([int(j4[0]), int(j4[1]), int(j4[2]), int(j4[3])])
        self.weights.append([float(w4[0]/s), float(w4[1]/s), float(w4[2]/s), float(w4[3]/s)])
        return idx

    def add_grid(self, rows, cols, fn_point, fn_skin, invert=False):
        base = len(self.pos)
        for r in range(rows):
            vt = r / max(1, rows - 1)
            for c in range(cols):
                ut = c / max(1, cols - 1)
                p, n, uv = fn_point(ut, vt)
                if invert:
                    n = (-n[0], -n[1], -n[2])
                j4, w4 = fn_skin(p, ut, vt)
                self.add_vtx(p, n, uv, j4, w4)

        def emit_ccw(ia, ib, ic):
            pa = np.array(self.pos[ia])
            pb = np.array(self.pos[ib])
            pc = np.array(self.pos[ic])
            navg = np.array(self.norm[ia]) + np.array(self.norm[ib]) + np.array(self.norm[ic])
            face_n = np.cross(pb - pa, pc - pa)
            if np.dot(face_n, navg) < 0.0:
                self.indices.extend([ia, ic, ib])
            else:
                self.indices.extend([ia, ib, ic])

        for r in range(rows - 1):
            for c in range(cols - 1):
                a = base + r * cols + c
                b = base + r * cols + (c + 1)
                d = base + (r + 1) * cols + c
                e = base + (r + 1) * cols + (c + 1)
                emit_ccw(a, d, b)
                emit_ccw(b, d, e)

    def add_spike(self, base_c, tip_c, r_base, bone_name, sides=8, bend=None, flat=0.72):
        """Sculpted curved, blade-tapered anime hair lock attached rigidly to a bone."""
        bi = BONE_IDX[bone_name]
        bc = np.array(base_c, dtype=np.float32)
        tc = np.array(tip_c, dtype=np.float32)
        axis = tc - bc
        ln = np.linalg.norm(axis) + 1e-6
        d0 = axis / ln
        ref = np.array([0.0, 0.0, 1.0], dtype=np.float32) if abs(d0[2]) < 0.85 else np.array([1.0, 0.0, 0.0], dtype=np.float32)
        b1 = np.cross(d0, ref); b1 /= (np.linalg.norm(b1) + 1e-6)
        b2 = np.cross(d0, b1)
        if bend is None:
            # Gentle natural gravity/outward arc along mid-spine
            mid_c = (bc + tc) * 0.5 + b2 * (ln * 0.08)
        else:
            mid_c = (bc + tc) * 0.5 + np.array(bend, dtype=np.float32)

        def spike_pt(ut, vt):
            th = ut * math.tau
            # Quadratic Bezier spine
            omt = 1.0 - vt
            c = (omt * omt) * bc + (2.0 * omt * vt) * mid_c + (vt * vt) * tc
            tang = 2.0 * omt * (mid_c - bc) + 2.0 * vt * (tc - mid_c)
            tang /= (np.linalg.norm(tang) + 1e-6)
            sb1 = np.cross(tang, ref); sb1 /= (np.linalg.norm(sb1) + 1e-6)
            sb2 = np.cross(tang, sb1)
            # Full base -> gentle swell -> crisp anime razor tip
            if vt < 0.35:
                r = r_base * (0.94 + 0.10 * math.sin((vt / 0.35) * math.pi * 0.5))
            else:
                s = (vt - 0.35) / 0.65
                r = r_base * 1.04 * max(0.015, (1.0 - s) ** 1.18)
            # Slightly flattened diamond-ellipse lock cross-section for crisp anime ridges
            rx = r
            ry = r * flat
            rad = sb1 * (math.cos(th) * rx) + sb2 * (math.sin(th) * ry)
            p = c + rad
            n = sb1 * (math.cos(th) / max(1e-4, rx)) + sb2 * (math.sin(th) / max(1e-4, ry)) + tang * 0.32
            return p, n, (ut, vt)
        self.add_grid(7, sides + 1, spike_pt, lambda p, u, v: ((bi, 0, 0, 0), (1, 0, 0, 0)))

    def add_box(self, center, size, bone_name, rot_x=0.0, rot_y=0.0, rot_z=0.0):
        bi = BONE_IDX[bone_name]
        hx, hy, hz = size[0]*0.5, size[1]*0.5, size[2]*0.5
        cx, sx = math.cos(rot_x), math.sin(rot_x)
        cy, sy = math.cos(rot_y), math.sin(rot_y)
        cz, sz = math.cos(rot_z), math.sin(rot_z)
        def xform_dir(x, y, z):
            # Z -> X -> Y
            x1, y1, z1 = x*cz - y*sz, x*sz + y*cz, z
            y2, z2 = y1*cx - z1*sx, y1*sx + z1*cx
            x3, z3 = x1*cy + z2*sy, -x1*sy + z2*cy
            return (x3, y2, z3)
        faces = [
            ((0,0,1),  (-hx,-hy,hz), (hx,-hy,hz), (hx,hy,hz), (-hx,hy,hz)),
            ((0,0,-1), (hx,-hy,-hz), (-hx,-hy,-hz), (-hx,hy,-hz), (hx,hy,-hz)),
            ((1,0,0),  (hx,-hy,hz), (hx,-hy,-hz), (hx,hy,-hz), (hx,hy,hz)),
            ((-1,0,0), (-hx,-hy,-hz), (-hx,-hy,hz), (-hx,hy,hz), (-hx,hy,-hz)),
            ((0,1,0),  (-hx,hy,hz), (hx,hy,hz), (hx,hy,-hz), (-hx,hy,-hz)),
            ((0,-1,0), (-hx,-hy,-hz), (hx,-hy,-hz), (hx,-hy,hz), (-hx,-hy,hz)),
        ]
        for n, p0, p1, p2, p3 in faces:
            rn = xform_dir(*n)
            inds = []
            for p in (p0, p1, p2, p3):
                rp = xform_dir(*p)
                inds.append(self.add_vtx((center[0]+rp[0], center[1]+rp[1], center[2]+rp[2]), rn, (0.5, 0.5), (bi,0,0,0), (1,0,0,0)))
            self.indices.extend([inds[0], inds[1], inds[2], inds[0], inds[2], inds[3]])


def smoothstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / max(1e-6, b - a)))
    return t * t * (3.0 - 2.0 * t)


def build_naruto_meshes():
    # Materials:
    # 0 = Face & Skin (NarutoFaceTex)
    # 1 = Spiky Golden Blonde Hair
    # 2 = Konoha Headband Silver Plate (NarutoPlateTex)
    # 3 = White Hokage Cloak + Red Flames + Back Kanji (NarutoCloakTex)
    # 4 = Cloak Inner Lining + Dark Collar Inside (Slate Grey)
    # 5 = Black Jacket + Orange Zipper (NarutoJacketTex)
    # 6 = Dark Pants & Shinobi Sandals (Black-Charcoal)
    # 7 = Crimson Clasp Cord
    # 8 = White Bandages
    p_face = SkinnedPrim(0)
    p_hair = SkinnedPrim(1)
    p_plate = SkinnedPrim(2)
    p_cloak = SkinnedPrim(3)
    p_lining = SkinnedPrim(4)
    p_jacket = SkinnedPrim(5)
    p_pants = SkinnedPrim(6)
    p_crimson = SkinnedPrim(7)
    p_white = SkinnedPrim(8)

    # 1. Sculpted Adult Anime Head (sharper jaw/chin, subtle 3D nose bridge & brow ridge, centered y=1.565)
    def head_pt(ut, vt):
        phi = (0.006 + vt * 0.988) * math.pi
        theta = (ut - 0.5) * math.tau
        rx, ry, rz = 0.116, 0.133, 0.120
        jaw_taper = 1.0 - 0.28 * smoothstep(0.58, 0.98, vt)
        chin_fwd = 0.017 * smoothstep(0.58, 0.90, vt) * max(0.0, math.cos(theta))
        # Subtle 3D anime nose protrusion centered at front (theta ~ 0, vt ~ 0.60)
        nose_v = math.exp(-((vt - 0.61) / 0.055) ** 2)
        nose_h = math.exp(-(theta / 0.13) ** 2)
        nose_bump = 0.014 * nose_v * nose_h
        # Slight cheek fullness + brow contour
        brow_bump = 0.004 * math.exp(-((vt - 0.47) / 0.05) ** 2) * max(0.0, math.cos(theta))
        sx = math.sin(phi) * math.sin(theta) * rx * jaw_taper
        sy = math.cos(phi) * ry
        sz = math.sin(phi) * math.cos(theta) * rz * jaw_taper + chin_fwd + nose_bump + brow_bump
        p = (sx, 1.565 + sy, sz + 0.008)
        n = (sx / (rx*rx), sy / (ry*ry), (sz + nose_bump * 2.5) / (rz*rz))
        u_tex = max(0.02, min(0.98, (ut - 0.25) * 2.0)) if 0.25 <= ut <= 0.75 else 0.04
        return p, n, (u_tex, vt)
    p_face.add_grid(28, 36, head_pt, lambda p, u, v: ((BONE_IDX["head"], 0, 0, 0), (1, 0, 0, 0)))

    # Neck with sternocleidomastoid taper
    def neck_pt(ut, vt):
        th = (ut - 0.5) * math.tau
        r = 0.044 + 0.010 * vt
        return (math.sin(th)*r, 1.462 - vt * 0.145, math.cos(th)*r - 0.004*vt), (math.sin(th), 0.0, math.cos(th)), (0.05, 0.08)
    p_face.add_grid(6, 16, neck_pt, lambda p, u, v: ((BONE_IDX["head"], BONE_IDX["neck"], 0, 0), (1.0-v, v, 0, 0)))

    # Sculpted anime ears with subtle outer helix & shaded inner hollow
    for s in (-1.0, 1.0):
        def ear_pt(ut, vt, side=s):
            phi = (0.015 + vt * 0.97) * math.pi
            th = (ut - 0.5) * math.tau
            tilt = (1.0 - vt) * 0.006
            px = side * (0.111 + tilt + 0.016 * math.sin(phi) * math.sin(th))
            py = 1.545 + 0.026 * math.cos(phi)
            pz = -0.002 + 0.017 * math.sin(phi) * math.cos(th)
            # Map front inner ear slightly to shaded skin swatch for depth
            uv_ear = (0.91, 0.08) if (math.cos(th) > 0.35 and 0.30 < vt < 0.72) else (0.05, 0.08)
            return (px, py, pz), (side*math.sin(phi)*math.sin(th), math.cos(phi), math.sin(phi)*math.cos(th)), uv_ear
        p_face.add_grid(8, 12, ear_pt, lambda p, u, v: ((BONE_IDX["head"], 0, 0, 0), (1, 0, 0, 0)))

    # 2. Konoha Headband (cloth wrap + beveled metallic Leaf plate + back tie knot + trailing ribbons)
    def hband_pt(ut, vt):
        th = (ut - 0.5) * math.tau
        bulge = 0.0035 * math.sin(vt * math.pi)
        rx, rz = 0.122 + bulge, 0.126 + bulge
        y = 1.637 - vt * 0.048
        return (math.sin(th)*rx, y, math.cos(th)*rz + 0.008), (math.sin(th), 0.0, math.cos(th)), (ut, 0.25 + vt * 0.15)
    p_pants.add_grid(6, 32, hband_pt, lambda p, u, v: ((BONE_IDX["head"], 0, 0, 0), (1, 0, 0, 0)))

    # Curved metallic Leaf Plate with subtle raised bevel thickness across forehead
    def plate_pt(ut, vt):
        th = (ut - 0.5) * 1.14
        bevel = 0.003 * math.sin(vt * math.pi) * math.sin(ut * math.pi)
        r_x, r_z = 0.127 + bevel, 0.131 + bevel
        y = 1.634 - vt * 0.042
        return (math.sin(th)*r_x, y, math.cos(th)*r_z + 0.009), (math.sin(th), 0.0, math.cos(th)), (ut, vt)
    p_plate.add_grid(6, 16, plate_pt, lambda p, u, v: ((BONE_IDX["head"], 0, 0, 0), (1, 0, 0, 0)))

    # Back headband cloth knot
    def knot_pt(ut, vt):
        phi = (0.02 + vt * 0.96) * math.pi
        th = (ut - 0.5) * math.tau
        n = (math.sin(phi)*math.sin(th), math.cos(phi), math.sin(phi)*math.cos(th))
        return (n[0]*0.024, 1.612 + n[1]*0.018, -0.120 + n[2]*0.018), n, (0.2, 0.25)
    p_pants.add_grid(6, 10, knot_pt, lambda p, u, v: ((BONE_IDX["head"], 0, 0, 0), (1, 0, 0, 0)))

    # Trailing tapered black headband ribbons arcing cleanly OUTSIDE the flared Hokage collar!
    for s, bname in ((1.0, "band_tail_l"), (-1.0, "band_tail_r")):
        def ribbon_pt(ut, vt, side=s):
            w_r = 0.024 + 0.010 * vt
            x = side * (0.016 + vt * 0.062) + (ut - 0.5) * w_r
            y = 1.612 - vt * 0.160 + 0.018 * math.sin(vt * math.pi)
            # Arch cleanly backward beyond the flared collar rim (z ~ -0.175) before trailing down
            z = -0.122 - 0.095 * math.sin(min(1.0, vt * 1.45) * math.pi * 0.5) - vt * 0.055
            return (x, y, z), (0.0, 0.3, -1.0), (ut, 0.20 + vt * 0.20)
        p_pants.add_grid(8, 4, ribbon_pt, lambda p, u, v, bn=bname: ((BONE_IDX["head"], BONE_IDX[bn], 0, 0), (1.0-v, v, 0, 0)))

    # 3. Layered Spiky Golden-Blonde Hair (higher-res cap + 34 curved anime hair locks!)
    def hair_base_pt(ut, vt):
        th = (ut - 0.5) * math.tau
        back_dip = max(0.0, -math.cos(th)) * 0.082
        phi = (0.015 + vt * 0.985) * (0.53 * math.pi + back_dip * 2.25)
        rx, ry, rz = 0.124, 0.133, 0.126
        p = (math.sin(phi)*math.sin(th)*rx, 1.586 + math.cos(phi)*ry, math.sin(phi)*math.cos(th)*rz + 0.004)
        n = (math.sin(phi)*math.sin(th), math.cos(phi), math.sin(phi)*math.cos(th))
        return p, n, (ut, vt * 0.55)
    p_hair.add_grid(12, 32, hair_base_pt, lambda p, u, v: ((BONE_IDX["head"], 0, 0, 0), (1, 0, 0, 0)))

    # Layered Adult Naruto hair locks: (base, tip, r_base, bend_offset)
    crown_spikes = [
        # Top sunburst halo (primary tall curved spikes)
        ((0.00, 1.685, 0.02),   (0.00, 1.805, 0.015),  0.044, (0.00, 0.01, 0.012)),
        ((0.042, 1.670, 0.03),  (0.095, 1.785, 0.048), 0.040, (0.015, 0.01, 0.010)),
        ((-0.042, 1.670, 0.03), (-0.095, 1.785, 0.048),0.040, (-0.015, 0.01, 0.010)),
        ((0.075, 1.652, 0.00),  (0.155, 1.752, -0.010),0.039, (0.015, 0.012, 0.00)),
        ((-0.075, 1.652, 0.00), (-0.155, 1.752, -0.010),0.039,(-0.015, 0.012, 0.00)),
        ((0.088, 1.632, -0.03), (0.172, 1.705, -0.055),0.037, (0.015, 0.008, -0.008)),
        ((-0.088, 1.632, -0.03),(-0.172, 1.705, -0.055),0.037,(-0.015, 0.008, -0.008)),
        ((0.00, 1.662, -0.045), (0.00, 1.775, -0.105), 0.043, (0.00, 0.014, -0.012)),
        ((0.055, 1.635, -0.065),(0.115, 1.710, -0.145),0.039, (0.010, 0.010, -0.012)),
        ((-0.055, 1.635, -0.065),(-0.115, 1.710, -0.145),0.039,(-0.010, 0.010, -0.012)),
        # Secondary upper fill spikes for denser silhouette
        ((0.025, 1.675, -0.015),(0.055, 1.770, -0.055),0.034, (0.008, 0.012, -0.005)),
        ((-0.025, 1.675, -0.015),(-0.055, 1.770, -0.055),0.034,(-0.008, 0.012, -0.005)),
        ((0.068, 1.662, 0.045), (0.132, 1.735, 0.072), 0.032, (0.012, 0.008, 0.010)),
        ((-0.068, 1.662, 0.045),(-0.132, 1.735, 0.072),0.032, (-0.012, 0.008, 0.010)),
        # Lower side & back crown flares
        ((0.102, 1.608, 0.022), (0.172, 1.645, 0.032), 0.034, (0.012, 0.006, 0.006)),
        ((-0.102, 1.608, 0.022),(-0.172, 1.645, 0.032),0.034, (-0.012, 0.006, 0.006)),
        ((0.104, 1.580, -0.025),(0.168, 1.592, -0.060),0.033, (0.010, 0.004, -0.008)),
        ((-0.104, 1.580, -0.025),(-0.168, 1.592, -0.060),0.033,(-0.010, 0.004, -0.008)),
        ((0.090, 1.568, -0.068),(0.146, 1.565, -0.125),0.034, (0.008, 0.004, -0.008)),
        ((-0.090, 1.568, -0.068),(-0.146, 1.565, -0.125),0.034,(-0.008, 0.004, -0.008)),
        ((0.00, 1.576, -0.090), (0.00, 1.572, -0.162), 0.039, (0.00, 0.006, -0.008)),
        ((0.048, 1.552, -0.086),(0.080, 1.540, -0.132),0.030, (0.005, 0.002, -0.005)),
        ((-0.048, 1.552, -0.086),(-0.080, 1.540, -0.132),0.030,(-0.005, 0.002, -0.005)),
        ((0.00, 1.546, -0.088), (0.00, 1.536, -0.134), 0.028, (0.00, 0.002, -0.004)),
        # Layered forehead bangs overlapping top edge of headband (framing Konoha emblem cleanly!)
        ((0.00, 1.655, 0.095),  (0.006, 1.608, 0.142), 0.024, (0.003, 0.008, 0.010)),
        ((0.038, 1.652, 0.088), (0.062, 1.590, 0.136), 0.025, (0.008, 0.006, 0.012)),
        ((-0.038, 1.652, 0.088),(-0.062, 1.590, 0.136),0.025, (-0.008, 0.006, 0.012)),
        ((0.072, 1.640, 0.072), (0.108, 1.572, 0.114), 0.024, (0.010, 0.004, 0.010)),
        ((-0.072, 1.640, 0.072),(-0.108, 1.572, 0.114),0.024, (-0.010, 0.004, 0.010)),
        # Iconic temple sideburn locks framing the cheeks & ears (matching reference!)
        ((0.096, 1.605, 0.046), (0.114, 1.515, 0.078), 0.022, (0.010, 0.002, 0.008)),
        ((-0.096, 1.605, 0.046),(-0.114, 1.515, 0.078),0.022, (-0.010, 0.002, 0.008)),
        ((0.108, 1.588, 0.025), (0.125, 1.505, 0.048), 0.019, (0.008, 0.000, 0.004)),
        ((-0.108, 1.588, 0.025),(-0.125, 1.505, 0.048),0.019, (-0.008, 0.000, 0.004)),
    ]
    for bc, tc, rb, bend in crown_spikes:
        p_hair.add_spike(bc, tc, rb, "head", sides=7, bend=bend, flat=0.70)

    # 4. Black High-Collar Jacket + Orange Zipper (y = 1.43 down to 0.77, sculpted chest/waist)
    def jacket_pt(ut, vt):
        th = (ut - 0.5) * math.tau
        y = 1.43 - vt * 0.66
        if vt < 0.18:
            # Crisp high stand-up black jacket collar with slight top flare
            s = vt / 0.18
            rx = 0.076 - 0.004 * s
            rz = 0.074 - 0.004 * s
        elif vt < 0.64:
            s = (vt - 0.18) / 0.46
            # Broad shinobi shoulders tapering to athletic waist
            pec = 0.010 * math.sin(s * math.pi) * max(0.0, math.cos(th))
            rx = 0.158 - 0.030 * s
            rz = 0.102 - 0.016 * s + pec
        else:
            s = (vt - 0.64) / 0.36
            rx = 0.128 + 0.026 * s
            rz = 0.086 + 0.018 * s
        return (math.sin(th)*rx, y, math.cos(th)*rz), (math.sin(th)*rz, 0.0, math.cos(th)*rx), (ut, vt)

    def jacket_skin(p, u, vt):
        if vt < 0.35:
            return (BONE_IDX["chest"], BONE_IDX["spine"], 0, 0), (0.85, 0.15, 0, 0)
        elif vt < 0.75:
            t = (vt - 0.35) / 0.40
            return (BONE_IDX["spine"], BONE_IDX["hips"], 0, 0), (1.0 - t, t, 0, 0)
        return (BONE_IDX["hips"], 0, 0, 0), (1, 0, 0, 0)

    p_jacket.add_grid(20, 32, jacket_pt, jacket_skin)

    # 5. Seamless 1-Piece Flexible Hokage Cloak with Flared Anime High Collar & Sculpted Cloth Folds!
    def cloak_pt(ut, vt, radial_off=0.0):
        # Smooth V-opening: wider open at flared collar (-0.42..+0.42) narrowing cleanly into lapels (-0.21..+0.21)
        t_open = min(1.0, max(0.0, (vt - 0.10) / 0.16))
        t_open = t_open * t_open * (3.0 - 2.0 * t_open)
        edge_a = 0.42 - 0.21 * t_open
        th = -edge_a - ut * (math.tau - 2.0 * edge_a)

        # Gentle vertical anime drapery pleats near the hem (synced to NarutoCloakTex folds)
        drape_t = smoothstep(0.32, 0.96, vt)
        # Keep lapels crisp while letting back & sides drape in soft folds
        lapel_damp = smoothstep(0.0, 0.08, ut) * smoothstep(1.0, 0.92, ut)
        fold = (0.013 * math.sin(ut * math.tau * 7.0 + 0.35) + 0.005 * math.cos(ut * math.tau * 14.0)) * drape_t * lapel_damp

        if vt < 0.16:
            # Iconic flared stand-up Hokage collar framing Naruto's jawline!
            s = vt / 0.16
            flare = (1.0 - s) ** 1.35
            y = 1.525 - s * 0.135
            rx = 0.146 + 0.036 * flare + radial_off
            rz = 0.124 + 0.030 * flare + radial_off
        elif vt < 0.30:
            s = (vt - 0.16) / 0.14
            sm = math.sin(s * math.pi * 0.5)
            y = 1.390 - 0.110 * (s ** 1.75)
            rx = 0.146 + 0.168 * sm + radial_off
            rz = 0.124 + 0.084 * sm + radial_off
        else:
            s = (vt - 0.30) / 0.70
            y = 1.280 - s * 0.730
            rx = 0.314 + 0.094 * s + fold + radial_off
            rz = 0.208 + 0.068 * s + fold * 0.85 + radial_off

        x = math.sin(th) * rx
        z = math.cos(th) * rz - 0.020
        # Include subtle tangential fold tilt in normals so cel lighting catches the drapery!
        df = 0.16 * math.cos(ut * math.tau * 7.0 + 0.35) * drape_t * lapel_damp
        nx = math.sin(th) * rz + math.cos(th) * df * rz
        ny = 0.20 if vt >= 0.16 else -0.18 * (1.0 - vt / 0.16)
        nz = math.cos(th) * rx - math.sin(th) * df * rx
        return (x, y, z), (nx, ny, nz), (ut, vt)

    def cloak_skin(p, ut, vt):
        th = -0.21 - ut * (math.tau - 0.42)
        sx = math.sin(th)
        cz = math.cos(th)
        # Smooth left vs right side weights (strictly mutually exclusive: w_l=0 when sx<=0, w_r=0 when sx>=0)
        # so the mid-to-hem blend uses at most 4 bones with 100% C1 continuity across vt=0.58 AND sx=0!
        w_l = max(0.0, sx) * (0.5 + 0.5 * cz)
        w_r = max(0.0, -sx) * (0.5 + 0.5 * cz)
        w_b = max(0.05, 1.0 - w_l - w_r)
        ws = w_l + w_r + w_b
        w_l /= ws; w_r /= ws; w_b /= ws

        if vt < 0.18:
            return (BONE_IDX["chest"], 0, 0, 0), (1.0, 0.0, 0.0, 0.0)
        elif vt < 0.58:
            t = (vt - 0.18) / 0.40
            t = t * t * (3.0 - 2.0 * t)
            if sx >= 0.0:
                return (BONE_IDX["chest"], BONE_IDX["cloak_back"], BONE_IDX["cloak_l"], 0), (1.0 - t, t * w_b, t * w_l, 0.0)
            return (BONE_IDX["chest"], BONE_IDX["cloak_back"], BONE_IDX["cloak_r"], 0), (1.0 - t, t * w_b, t * w_r, 0.0)
        else:
            t = (vt - 0.58) / 0.42
            t = t * t * (3.0 - 2.0 * t)
            if sx >= 0.0:
                return (BONE_IDX["cloak_back"], BONE_IDX["cloak_l"], BONE_IDX["cloak_back_low"], BONE_IDX["cloak_l_low"]), ((1.0 - t) * w_b, (1.0 - t) * w_l, t * w_b, t * w_l)
            return (BONE_IDX["cloak_back"], BONE_IDX["cloak_r"], BONE_IDX["cloak_back_low"], BONE_IDX["cloak_r_low"]), ((1.0 - t) * w_b, (1.0 - t) * w_r, t * w_b, t * w_r)

    p_cloak.add_grid(40, 56, lambda u, v: cloak_pt(u, v, 0.0), cloak_skin, invert=False)
    p_lining.add_grid(40, 56, lambda u, v: cloak_pt(u, v, -0.018), cloak_skin, invert=True)

    # Top collar rim & front lapel thickness bridges so the cloak looks tailored, not paper-thin!
    def collar_rim_pt(ut, vt):
        # Connects outer (vt=0) to inner lining (vt=1) along top edge of flared collar
        p0, n0, _ = cloak_pt(ut, 0.0, 0.0)
        p1, _, _ = cloak_pt(ut, 0.0, -0.018)
        p = (p0[0]*(1-vt) + p1[0]*vt, p0[1] + 0.004 * math.sin(vt * math.pi), p0[2]*(1-vt) + p1[2]*vt)
        return p, (n0[0]*0.25, 1.0, n0[2]*0.25), (ut, 0.01)
    p_cloak.add_grid(3, 40, collar_rim_pt, lambda p, u, v: ((BONE_IDX["chest"], 0, 0, 0), (1, 0, 0, 0)))

    # Detailed crimson cord U-loop clasp + beveled metallic square buckles with rivets on upper chest
    def cord_pt(ut, vt):
        ang = (vt - 0.5) * math.pi
        cx = math.sin(ang) * 0.038
        cy = 1.292 - math.cos(ang) * 0.048
        th = ut * math.tau
        r = 0.0085 * (1.0 + 0.08 * math.sin(vt * 28.0))
        return (cx, cy + math.sin(th)*r, 0.128 + math.cos(th)*r), (0.0, math.sin(th), math.cos(th)), (ut, vt)
    p_crimson.add_grid(14, 10, cord_pt, lambda p, u, v: ((BONE_IDX["chest"], 0, 0, 0), (1, 0, 0, 0)))
    for side in (-1.0, 1.0):
        bx = side * 0.046
        p_plate.add_box((bx, 1.294, 0.118), (0.024, 0.032, 0.015), "chest")
        # Raised twin rivets on each clasp buckle
        p_pants.add_box((bx, 1.302, 0.126), (0.007, 0.007, 0.005), "chest")
        p_pants.add_box((bx, 1.286, 0.126), (0.007, 0.007, 0.005), "chest")

    # 6. Black Shinobi Sleeves with Wrist Cuffs & Sculpted Anime Hands (palm + thumb + curled fingers)
    for side, b_sh, b_el, b_hd in ((1.0, "arm_l", "forearm_l", "hand_l"), (-1.0, "arm_r", "forearm_r", "hand_r")):
        sp = BONE_WORLD[BONE_IDX[b_sh]]
        ep = BONE_WORLD[BONE_IDX[b_el]]
        wp = ep + np.array([side * 0.02, -0.23, 0.03], dtype=np.float32)

        def arm_pt(ut, vt, s0=sp, s1=ep, s2=wp):
            th = (ut - 0.5) * math.tau
            if vt < 0.5:
                t = vt / 0.5; c = s0*(1-t) + s1*t; d = s1 - s0; r = 0.043 - 0.006*t
            else:
                t = (vt - 0.5) / 0.5; c = s1*(1-t) + s2*t; d = s2 - s1
                # Forearm taper + subtle sleeve cuff ridge near wrist
                cuff = 0.004 * math.exp(-((t - 0.90) / 0.06) ** 2)
                r = 0.037 - 0.008*t + cuff
            d = d / (np.linalg.norm(d) + 1e-6)
            ref = np.array([0.0, 0.0, 1.0])
            b1 = np.cross(d, ref); b1 /= (np.linalg.norm(b1) + 1e-6)
            b2 = np.cross(b1, d)
            n = b1 * math.cos(th) + b2 * math.sin(th)
            return c + n * r, n, (ut, vt * 0.52)

        def arm_skin(p, u, vt, k1=b_sh, k2=b_el):
            if vt < 0.4:
                return (BONE_IDX[k1], 0, 0, 0), (1, 0, 0, 0)
            elif vt < 0.6:
                t = (vt - 0.4) / 0.2
                return (BONE_IDX[k1], BONE_IDX[k2], 0, 0), (1-t, t, 0, 0)
            return (BONE_IDX[k2], 0, 0, 0), (1, 0, 0, 0)

        p_pants.add_grid(14, 14, arm_pt, arm_skin)

        # Sculpted anime hand: flattened palm + curled fingers block + angled thumb
        def palm_pt(ut, vt, w_pos=wp, s=side):
            phi = (0.02 + vt * 0.96) * math.pi
            th = (ut - 0.5) * math.tau
            nx, ny, nz = math.sin(phi)*math.sin(th), math.cos(phi), math.sin(phi)*math.cos(th)
            # Flattened palm elongating downward into fingers
            px = w_pos[0] + nx * 0.022
            py = w_pos[1] - 0.028 + ny * 0.044
            pz = w_pos[2] + 0.008 + nz * 0.032
            return (px, py, pz), (nx, ny, nz), (0.05, 0.08)
        p_face.add_grid(8, 12, palm_pt, lambda p, u, v, k2=b_el, k3=b_hd: ((BONE_IDX[k2], BONE_IDX[k3], 0, 0), (0.25, 0.75, 0, 0)))

        # Angled thumb on inner-front side of palm
        def thumb_pt(ut, vt, w_pos=wp, s=side):
            phi = (0.02 + vt * 0.96) * math.pi
            th = (ut - 0.5) * math.tau
            nx, ny, nz = math.sin(phi)*math.sin(th), math.cos(phi), math.sin(phi)*math.cos(th)
            px = w_pos[0] - s * 0.016 + nx * 0.011
            py = w_pos[1] - 0.024 + ny * 0.024
            pz = w_pos[2] + 0.026 + nz * 0.014
            return (px, py, pz), (nx, ny, nz), (0.05, 0.08)
        p_face.add_grid(6, 8, thumb_pt, lambda p, u, v, k3=b_hd: ((BONE_IDX[k3], 0, 0, 0), (1, 0, 0, 0)))

    # 7. Sculpted Shinobi Pants + Calf-High Open-Toe Sandals + Thick Sole + 5 Individual Toes
    for side, b_th, b_sh, b_ft in ((1.0, "thigh_l", "shin_l", "foot_l"), (-1.0, "thigh_r", "shin_r", "foot_r")):
        hx = side * 0.10
        def leg_pt(ut, vt, ox=hx):
            th = (ut - 0.5) * math.tau
            y = 0.84 * (1.0 - vt)
            if vt < 0.55:
                # Fuller baggy shinobi thigh tapering slightly toward knee + pant-tuck puff right above boot!
                s = vt / 0.55
                tuck_puff = 0.010 * math.exp(-((vt - 0.52) / 0.045) ** 2)
                rx = 0.074 - 0.012 * s + tuck_puff
                rz = 0.076 - 0.011 * s + tuck_puff
                zoff = 0.0
            elif vt < 0.89:
                # Sleek calf-high black shinobi boot shaft with crisp top cuff rim
                s = (vt - 0.55) / 0.34
                cuff_lip = 0.007 * math.exp(-((vt - 0.575) / 0.018) ** 2)
                calf = 0.005 * math.sin(s * math.pi)
                rx = 0.054 + cuff_lip + calf - 0.006 * s
                rz = 0.056 + cuff_lip + calf - 0.004 * s
                zoff = -0.004 * math.sin(s * math.pi)
            else:
                # Foot instep + flat sandal sole widening cleanly
                s = (vt - 0.89) / 0.11
                sole_flare = 0.005 * smoothstep(0.55, 0.95, s)
                rx = 0.054 + 0.006 * s + sole_flare
                rz = 0.062 + 0.032 * s + sole_flare
                zoff = 0.038 * s
            return (ox + math.sin(th)*rx, y, zoff + math.cos(th)*rz), (math.sin(th), 0.0, math.cos(th)), (ut, vt)

        def leg_skin(p, u, vt, t1=b_th, t2=b_sh, t3=b_ft):
            if vt < 0.34:
                return (BONE_IDX[t1], 0, 0, 0), (1, 0, 0, 0)
            elif vt < 0.66:
                t = (vt - 0.34) / 0.32
                t = t * t * (3.0 - 2.0 * t)
                return (BONE_IDX[t1], BONE_IDX[t2], 0, 0), (1.0 - t, t, 0, 0)
            elif vt < 0.86:
                return (BONE_IDX[t2], 0, 0, 0), (1, 0, 0, 0)
            elif vt < 0.94:
                t = (vt - 0.86) / 0.08
                return (BONE_IDX[t2], BONE_IDX[t3], 0, 0), (1.0 - t, t, 0, 0)
            return (BONE_IDX[t3], 0, 0, 0), (1, 0, 0, 0)

        p_pants.add_grid(34, 20, leg_pt, leg_skin)

        # Flat sandal footbed extending under the exposed toes (y = 0.0..0.018)
        p_pants.add_box((hx, 0.010, 0.072), (0.098, 0.020, 0.140), b_ft)

        # Exposed forefoot + 5 sculpted individual toes weighted cleanly to ankle bone!
        def forefoot_pt(ut, vt, ox=hx):
            phi = (0.02 + vt * 0.96) * math.pi
            th = (ut - 0.5) * math.tau
            n = (math.sin(phi)*math.sin(th), math.cos(phi), math.sin(phi)*math.cos(th))
            return (ox + n[0]*0.044, 0.032 + n[1]*0.018, 0.088 + n[2]*0.024), n, (0.05, 0.08)
        p_face.add_grid(6, 10, forefoot_pt, lambda p, u, v, t3=b_ft: ((BONE_IDX[t3], 0, 0, 0), (1, 0, 0, 0)))

        # 5 individual toes (inner big toe -> outer pinky toe)
        toe_specs = [
            # (inner_to_outer offset, radius_x, radius_y, len_z, z_base)
            (-0.028, 0.0115, 0.011, 0.022, 0.114),
            (-0.011, 0.0085, 0.0095, 0.021, 0.116),
            ( 0.004, 0.0080, 0.0090, 0.019, 0.115),
            ( 0.018, 0.0075, 0.0085, 0.017, 0.112),
            ( 0.031, 0.0068, 0.0080, 0.015, 0.107),
        ]
        for toff, trx, try_, tlz, tzb in toe_specs:
            tx_c = hx + side * toff
            def toe_pt(ut, vt, cx=tx_c, rx_=trx, ry_=try_, lz_=tlz, zb_=tzb):
                phi = (0.02 + vt * 0.96) * math.pi
                th = (ut - 0.5) * math.tau
                n = (math.sin(phi)*math.sin(th), math.cos(phi), math.sin(phi)*math.cos(th))
                return (cx + n[0]*rx_, 0.027 + n[1]*ry_, zb_ + n[2]*lz_), n, (0.05, 0.08)
            p_face.add_grid(5, 8, toe_pt, lambda p, u, v, t3=b_ft: ((BONE_IDX[t3], 0, 0, 0), (1, 0, 0, 0)))

    # Detailed white thigh bandage + twin holster straps + flap kunai pouch on right leg (thigh_r)
    def bandage_pt(ut, vt):
        th = (ut - 0.5) * math.tau
        wrap = 0.0025 * math.sin(vt * math.pi * 5.0)
        rx, rz = 0.075 + wrap, 0.077 + wrap
        return (-0.10 + math.sin(th)*rx, 0.655 - vt*0.115, math.cos(th)*rz), (math.sin(th), 0, math.cos(th)), (ut, vt)
    p_white.add_grid(10, 20, bandage_pt, lambda p, u, v: ((BONE_IDX["thigh_r"], 0, 0, 0), (1, 0, 0, 0)))
    # Twin black holster straps over the white bandage
    for sy in (0.625, 0.575):
        def strap_pt(ut, vt, y0=sy):
            th = (ut - 0.5) * math.tau
            return (-0.10 + math.sin(th)*0.079, y0 - vt*0.016, math.cos(th)*0.081), (math.sin(th), 0, math.cos(th)), (ut, 0.60)
        p_pants.add_grid(3, 18, strap_pt, lambda p, u, v: ((BONE_IDX["thigh_r"], 0, 0, 0), (1, 0, 0, 0)))
    # Shaped kunai pouch body + angled top flap + silver snap clasp
    p_pants.add_box((-0.180, 0.592, -0.008), (0.042, 0.098, 0.058), "thigh_r")
    p_pants.add_box((-0.184, 0.630, -0.008), (0.046, 0.028, 0.062), "thigh_r", rot_z=0.14)
    p_plate.add_box((-0.205, 0.618, -0.008), (0.008, 0.012, 0.014), "thigh_r")

    return [p_face, p_hair, p_plate, p_cloak, p_lining, p_jacket, p_pants, p_crimson, p_white]


def build_naruto_animations():
    anims = []

    def sample_clip(name, duration, n_samples, pose_fn):
        times = [round(duration * i / (n_samples - 1), 4) for i in range(n_samples)]
        channels = {}
        for t in times:
            u = t / duration
            bone_rot, hips_ty = pose_fn(u)
            for bi in range(len(BONES)):
                rx, ry, rz = bone_rot.get(bi, (0.0, 0.0, 0.0))
                channels.setdefault((bi, "rotation"), []).append(q_from_euler(rx, ry, rz))
            bx, by, bz = BONES[0][2]
            channels.setdefault((0, "translation"), []).append([bx, by + hips_ty, bz])
        anims.append((name, times, channels))

    # Note on right-hand +X/+Y/+Z bone axes:
    # - Upward bones (spine, chest, head): +rx tilts forward (+Z), -rx tilts back (-Z)
    # - Downward bones (thigh, shin, arm, forearm, cloak): -rx swings forward (+Z), +rx swings backward (-Z)
    # - Knees bend naturally backward: shin.rx >= 0! Elbows bend naturally forward: forearm.rx <= 0!
    # - Downward left (+X) / right (-X): cloak_l/arm_l +rz flares outward; cloak_r/arm_r -rz flares outward!

    # 1. Idle (heroic asymmetric shinobi stance + soft cloak breeze)
    def idle_pose(u):
        a = u * math.tau
        s, c = math.sin(a), math.cos(a)
        return {
            BONE_IDX["hips"]:           (0.02, 0.10 + 0.04 * s, 0.02 * c),
            BONE_IDX["spine"]:          (0.03 + 0.015 * s, -0.06 - 0.03 * s, 0.0),
            BONE_IDX["chest"]:          (0.02 * s, -0.04, 0.0),
            BONE_IDX["head"]:           (-0.03 - 0.015 * s, 0.06 * math.sin(a * 0.5), 0.02 * c),
            BONE_IDX["arm_l"]:          (0.03 * s, 0.0, -0.08 + 0.015 * c),
            BONE_IDX["forearm_l"]:      (-0.04 - 0.02 * s, 0.0, -0.05),
            BONE_IDX["arm_r"]:          (-0.03 * s, 0.0, 0.08 - 0.015 * c),
            BONE_IDX["forearm_r"]:      (-0.04 + 0.02 * s, 0.0, 0.05),
            BONE_IDX["thigh_l"]:        (-0.08, 0.0, 0.03),
            BONE_IDX["shin_l"]:         (0.10, 0.0, 0.0),
            BONE_IDX["foot_l"]:         (-0.02, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (0.08, 0.0, -0.03),
            BONE_IDX["shin_r"]:         (0.06, 0.0, 0.0),
            BONE_IDX["foot_r"]:         (-0.10, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.10 + 0.05 * s, 0.0, 0.02 * c),
            BONE_IDX["cloak_back_low"]: (0.06 + 0.07 * c, 0.0, 0.03 * s),
            BONE_IDX["cloak_l"]:        (0.05 + 0.03 * s, 0.0, 0.05 + 0.03 * c),
            BONE_IDX["cloak_l_low"]:    (0.03 + 0.05 * c, 0.0, 0.03 * s),
            BONE_IDX["cloak_r"]:        (0.05 - 0.03 * s, 0.0, -0.05 - 0.03 * c),
            BONE_IDX["cloak_r_low"]:    (0.03 - 0.05 * c, 0.0, -0.03 * s),
            BONE_IDX["band_tail_l"]:    (0.18 + 0.08 * s, 0.0, 0.07),
            BONE_IDX["band_tail_r"]:    (0.20 + 0.08 * c, 0.0, -0.07),
        }, 0.009 * s

    def eval_cycle(u: float, poses_8: list):
        """Periodic smooth Catmull-Rom interpolation across 8 half-step-mirrored keyframes."""
        x = (u % 1.0) * 8.0
        i1 = int(math.floor(x)) % 8
        t = x - math.floor(x)
        i0 = (i1 - 1) % 8
        i2 = (i1 + 1) % 8
        i3 = (i1 + 2) % 8
        p0, p1, p2, p3 = poses_8[i0], poses_8[i1], poses_8[i2], poses_8[i3]
        t2, t3 = t * t, t * t * t
        def cr(v0, v1, v2, v3):
            return 0.5 * ((2.0*v1) + (-v0 + v2)*t + (2.0*v0 - 5.0*v1 + 4.0*v2 - v3)*t2 + (-v0 + 3.0*v1 - 3.0*v2 + v3)*t3)
        rot_out = {}
        for k in p1[0]:
            r0 = p0[0].get(k, (0.0, 0.0, 0.0))
            r1 = p1[0].get(k, (0.0, 0.0, 0.0))
            r2 = p2[0].get(k, (0.0, 0.0, 0.0))
            r3 = p3[0].get(k, (0.0, 0.0, 0.0))
            rot_out[k] = (cr(r0[0], r1[0], r2[0], r3[0]), cr(r0[1], r1[1], r2[1], r3[1]), cr(r0[2], r1[2], r2[2], r3[2]))
        ty = cr(p0[1], p1[1], p2[1], p3[1])
        return rot_out, ty

    def mirror_pose(pose_tuple):
        d, ty = pose_tuple
        swap = {
            "thigh_l": "thigh_r", "thigh_r": "thigh_l",
            "shin_l": "shin_r", "shin_r": "shin_l",
            "foot_l": "foot_r", "foot_r": "foot_l",
            "arm_l": "arm_r", "arm_r": "arm_l",
            "forearm_l": "forearm_r", "forearm_r": "forearm_l",
            "hand_l": "hand_r", "hand_r": "hand_l",
            "cloak_l": "cloak_r", "cloak_r": "cloak_l",
            "cloak_l_low": "cloak_r_low", "cloak_r_low": "cloak_l_low",
            "band_tail_l": "band_tail_r", "band_tail_r": "band_tail_l",
        }
        out = {}
        for bi, (rx, ry, rz) in d.items():
            bname = BONES[bi][0]
            if bname in swap:
                out[BONE_IDX[swap[bname]]] = (rx, -ry, -rz)
            else:
                out[bi] = (rx, -ry, -rz)
        return (out, ty)

    # 2. Walk Cycle — Richard Williams 4-Pose Keyframes (Contact -> Down -> Passing -> Up)
    walk_half = [
        # 0: Contact (Left heel strike forward, Right toe push-off behind)
        ({
            BONE_IDX["hips"]:           (0.03, -0.09, 0.01),
            BONE_IDX["spine"]:          (0.05,  0.07, 0.00),
            BONE_IDX["chest"]:          (0.04,  0.07, -0.01),
            BONE_IDX["head"]:           (-0.07, -0.04, 0.00),
            BONE_IDX["thigh_l"]:        (-0.46, 0.00, 0.02),
            BONE_IDX["shin_l"]:         ( 0.08, 0.00, 0.00),
            BONE_IDX["foot_l"]:         (-0.20, 0.00, 0.00),
            BONE_IDX["thigh_r"]:        ( 0.38, 0.00, -0.02),
            BONE_IDX["shin_r"]:         ( 0.24, 0.00, 0.00),
            BONE_IDX["foot_r"]:         ( 0.28, 0.00, 0.00),
            BONE_IDX["arm_l"]:          ( 0.14, 0.00, -0.04),
            BONE_IDX["forearm_l"]:      (-0.10, 0.00, -0.04),
            BONE_IDX["hand_l"]:         ( 0.06, 0.00, 0.00),
            BONE_IDX["arm_r"]:          (-0.14, 0.00, 0.04),
            BONE_IDX["forearm_r"]:      (-0.16, 0.00, 0.04),
            BONE_IDX["hand_r"]:         (-0.04, 0.00, 0.00),
            BONE_IDX["cloak_back"]:     ( 0.20, 0.00, 0.04),
            BONE_IDX["cloak_back_low"]: ( 0.08, 0.00, 0.05),
            BONE_IDX["cloak_l"]:        ( 0.12, 0.00, 0.10),
            BONE_IDX["cloak_l_low"]:    ( 0.06, 0.00, 0.06),
            BONE_IDX["cloak_r"]:        ( 0.10, 0.00, -0.10),
            BONE_IDX["cloak_r_low"]:    ( 0.04, 0.00, -0.06),
            BONE_IDX["band_tail_l"]:    ( 0.26, 0.00, 0.08),
            BONE_IDX["band_tail_r"]:    ( 0.24, 0.00, -0.08),
        }, -0.024),
        # 1: Down / Recoil (Lowest COM: Left absorbs load flat on ground, Right knee lifts to swing)
        ({
            BONE_IDX["hips"]:           (0.04, -0.05, 0.03),
            BONE_IDX["spine"]:          (0.07,  0.04, 0.00),
            BONE_IDX["chest"]:          (0.05,  0.04, -0.02),
            BONE_IDX["head"]:           (-0.08, -0.02, 0.00),
            BONE_IDX["thigh_l"]:        (-0.26, 0.00, 0.02),
            BONE_IDX["shin_l"]:         ( 0.28, 0.00, 0.00),
            BONE_IDX["foot_l"]:         ( 0.00, 0.00, 0.00),
            BONE_IDX["thigh_r"]:        ( 0.34, 0.00, -0.02),
            BONE_IDX["shin_r"]:         ( 0.64, 0.00, 0.00),
            BONE_IDX["foot_r"]:         ( 0.32, 0.00, 0.00),
            BONE_IDX["arm_l"]:          ( 0.10, 0.00, -0.04),
            BONE_IDX["forearm_l"]:      (-0.08, 0.00, -0.04),
            BONE_IDX["hand_l"]:         ( 0.04, 0.00, 0.00),
            BONE_IDX["arm_r"]:          (-0.10, 0.00, 0.04),
            BONE_IDX["forearm_r"]:      (-0.12, 0.00, 0.04),
            BONE_IDX["hand_r"]:         (-0.02, 0.00, 0.00),
            BONE_IDX["cloak_back"]:     ( 0.16, 0.00, 0.02),
            BONE_IDX["cloak_back_low"]: ( 0.14, 0.00, 0.06),
            BONE_IDX["cloak_l"]:        ( 0.10, 0.00, 0.09),
            BONE_IDX["cloak_l_low"]:    ( 0.08, 0.00, 0.05),
            BONE_IDX["cloak_r"]:        ( 0.08, 0.00, -0.09),
            BONE_IDX["cloak_r_low"]:    ( 0.06, 0.00, -0.05),
            BONE_IDX["band_tail_l"]:    ( 0.22, 0.00, 0.06),
            BONE_IDX["band_tail_r"]:    ( 0.26, 0.00, -0.06),
        }, -0.052),
        # 2: Passing (Left pillar supports upright, Right knee passes forward high above ground)
        ({
            BONE_IDX["hips"]:           (0.03,  0.00, 0.04),
            BONE_IDX["spine"]:          (0.05,  0.00, 0.00),
            BONE_IDX["chest"]:          (0.04,  0.00, -0.02),
            BONE_IDX["head"]:           (-0.06, 0.00, 0.00),
            BONE_IDX["thigh_l"]:        ( 0.04, 0.00, 0.02),
            BONE_IDX["shin_l"]:         ( 0.06, 0.00, 0.00),
            BONE_IDX["foot_l"]:         (-0.08, 0.00, 0.00),
            BONE_IDX["thigh_r"]:        (-0.12, 0.00, -0.02),
            BONE_IDX["shin_r"]:         ( 0.86, 0.00, 0.00),
            BONE_IDX["foot_r"]:         ( 0.06, 0.00, 0.00),
            BONE_IDX["arm_l"]:          ( 0.00, 0.00, 0.04),
            BONE_IDX["forearm_l"]:      (-0.22, 0.00, -0.03),
            BONE_IDX["hand_l"]:         ( 0.00, 0.00, 0.00),
            BONE_IDX["arm_r"]:          ( 0.00, 0.00, -0.04),
            BONE_IDX["forearm_r"]:      (-0.22, 0.00, 0.03),
            BONE_IDX["hand_r"]:         ( 0.00, 0.00, 0.00),
            BONE_IDX["cloak_back"]:     ( 0.24, 0.00, -0.02),
            BONE_IDX["cloak_back_low"]: ( 0.06, 0.00, -0.04),
            BONE_IDX["cloak_l"]:        ( 0.14, 0.00, 0.11),
            BONE_IDX["cloak_l_low"]:    ( 0.05, 0.00, 0.06),
            BONE_IDX["cloak_r"]:        ( 0.12, 0.00, -0.11),
            BONE_IDX["cloak_r_low"]:    ( 0.05, 0.00, -0.06),
            BONE_IDX["band_tail_l"]:    ( 0.28, 0.00, 0.09),
            BONE_IDX["band_tail_r"]:    ( 0.24, 0.00, -0.09),
        }, 0.012),
        # 3: High Point / Up (Left pushes off ankle behind, Right swings leg out to catch)
        ({
            BONE_IDX["hips"]:           (0.03,  0.06, 0.02),
            BONE_IDX["spine"]:          (0.05, -0.05, 0.00),
            BONE_IDX["chest"]:          (0.04, -0.05, -0.01),
            BONE_IDX["head"]:           (-0.07, 0.03, 0.00),
            BONE_IDX["thigh_l"]:        ( 0.26, 0.00, 0.02),
            BONE_IDX["shin_l"]:         ( 0.12, 0.00, 0.00),
            BONE_IDX["foot_l"]:         ( 0.28, 0.00, 0.00),
            BONE_IDX["thigh_r"]:        (-0.42, 0.00, -0.02),
            BONE_IDX["shin_r"]:         ( 0.24, 0.00, 0.00),
            BONE_IDX["foot_r"]:         (-0.18, 0.00, 0.00),
            BONE_IDX["arm_l"]:          (-0.12, 0.00, -0.04),
            BONE_IDX["forearm_l"]:      (-0.14, 0.00, -0.04),
            BONE_IDX["hand_l"]:         (-0.04, 0.00, 0.00),
            BONE_IDX["arm_r"]:          ( 0.12, 0.00, 0.04),
            BONE_IDX["forearm_r"]:      (-0.10, 0.00, 0.04),
            BONE_IDX["hand_r"]:         ( 0.06, 0.00, 0.00),
            BONE_IDX["cloak_back"]:     ( 0.26, 0.00, -0.04),
            BONE_IDX["cloak_back_low"]: ( 0.16, 0.00, -0.02),
            BONE_IDX["cloak_l"]:        ( 0.12, 0.00, 0.10),
            BONE_IDX["cloak_l_low"]:    ( 0.08, 0.00, 0.06),
            BONE_IDX["cloak_r"]:        ( 0.14, 0.00, -0.10),
            BONE_IDX["cloak_r_low"]:    ( 0.08, 0.00, -0.06),
            BONE_IDX["band_tail_l"]:    ( 0.32, 0.00, 0.08),
            BONE_IDX["band_tail_r"]:    ( 0.28, 0.00, -0.08),
        }, 0.030),
    ]
    walk_8 = walk_half + [mirror_pose(p) for p in walk_half]
    walk_pose = lambda u: eval_cycle(u, walk_8)

    # 3. Naruto Run Cycle — Richard Williams 4-Pose Run (cloak billows cleanly OVER swept-back arms!)
    run_half = [
        # 0: Contact (Left foot strikes ahead with bent knee absorb; Right foot folded back behind)
        ({
            BONE_IDX["hips"]:           (0.18, -0.14, 0.02),
            BONE_IDX["spine"]:          (0.18,  0.10, 0.00),
            BONE_IDX["chest"]:          (0.14,  0.10, 0.00),
            BONE_IDX["head"]:           (-0.44, -0.07, 0.00),
            BONE_IDX["thigh_l"]:        (-0.68, 0.00, 0.03),
            BONE_IDX["shin_l"]:         ( 0.30, 0.00, 0.00),
            BONE_IDX["foot_l"]:         (-0.08, 0.00, 0.00),
            BONE_IDX["thigh_r"]:        ( 0.56, 0.00, -0.03),
            BONE_IDX["shin_r"]:         ( 0.92, 0.00, 0.00),
            BONE_IDX["foot_r"]:         ( 0.26, 0.00, 0.00),
            BONE_IDX["arm_l"]:          ( 0.80, 0.00, 0.30),
            BONE_IDX["forearm_l"]:      (-0.10, 0.00, 0.04),
            BONE_IDX["hand_l"]:         ( 0.26, 0.00, 0.00),
            BONE_IDX["arm_r"]:          ( 0.72, 0.00, -0.30),
            BONE_IDX["forearm_r"]:      (-0.10, 0.00, -0.04),
            BONE_IDX["hand_r"]:         ( 0.26, 0.00, 0.00),
            BONE_IDX["cloak_back"]:     ( 0.46, 0.00, 0.06),
            BONE_IDX["cloak_back_low"]: ( 0.06, 0.00, 0.08),
            BONE_IDX["cloak_l"]:        ( 0.38, 0.00, 0.28),
            BONE_IDX["cloak_l_low"]:    ( 0.10, 0.00, 0.14),
            BONE_IDX["cloak_r"]:        ( 0.34, 0.00, -0.28),
            BONE_IDX["cloak_r_low"]:    ( 0.10, 0.00, -0.14),
            BONE_IDX["band_tail_l"]:    ( 0.52, 0.00, 0.14),
            BONE_IDX["band_tail_r"]:    ( 0.48, 0.00, -0.14),
        }, -0.038),
        # 1: Down / Squash (Lowest COM: Left absorbs spring compression; Right knee folded tight passing)
        ({
            BONE_IDX["hips"]:           (0.18, -0.06, 0.04),
            BONE_IDX["spine"]:          (0.19,  0.04, 0.00),
            BONE_IDX["chest"]:          (0.15,  0.04, 0.00),
            BONE_IDX["head"]:           (-0.46, -0.03, 0.00),
            BONE_IDX["thigh_l"]:        (-0.22, 0.00, 0.03),
            BONE_IDX["shin_l"]:         ( 0.50, 0.00, 0.00),
            BONE_IDX["foot_l"]:         (-0.22, 0.00, 0.00),
            BONE_IDX["thigh_r"]:        ( 0.08, 0.00, -0.03),
            BONE_IDX["shin_r"]:         ( 1.08, 0.00, 0.00),
            BONE_IDX["foot_r"]:         ( 0.14, 0.00, 0.00),
            BONE_IDX["arm_l"]:          ( 0.76, 0.00, 0.30),
            BONE_IDX["forearm_l"]:      (-0.10, 0.00, 0.04),
            BONE_IDX["hand_l"]:         ( 0.26, 0.00, 0.00),
            BONE_IDX["arm_r"]:          ( 0.76, 0.00, -0.30),
            BONE_IDX["forearm_r"]:      (-0.10, 0.00, -0.04),
            BONE_IDX["hand_r"]:         ( 0.26, 0.00, 0.00),
            BONE_IDX["cloak_back"]:     ( 0.42, 0.00, 0.02),
            BONE_IDX["cloak_back_low"]: ( 0.16, 0.00, 0.04),
            BONE_IDX["cloak_l"]:        ( 0.34, 0.00, 0.26),
            BONE_IDX["cloak_l_low"]:    ( 0.14, 0.00, 0.12),
            BONE_IDX["cloak_r"]:        ( 0.34, 0.00, -0.26),
            BONE_IDX["cloak_r_low"]:    ( 0.14, 0.00, -0.12),
            BONE_IDX["band_tail_l"]:    ( 0.48, 0.00, 0.12),
            BONE_IDX["band_tail_r"]:    ( 0.54, 0.00, -0.12),
        }, -0.078),
        # 2: Push-Off (Left leg drives body up/forward off toes; Right knee punches forward!)
        ({
            BONE_IDX["hips"]:           (0.18,  0.06, 0.02),
            BONE_IDX["spine"]:          (0.17, -0.05, 0.00),
            BONE_IDX["chest"]:          (0.13, -0.05, 0.00),
            BONE_IDX["head"]:           (-0.42,  0.03, 0.00),
            BONE_IDX["thigh_l"]:        ( 0.50, 0.00, 0.03),
            BONE_IDX["shin_l"]:         ( 0.18, 0.00, 0.00),
            BONE_IDX["foot_l"]:         ( 0.38, 0.00, 0.00),
            BONE_IDX["thigh_r"]:        (-0.62, 0.00, -0.03),
            BONE_IDX["shin_r"]:         ( 0.86, 0.00, 0.00),
            BONE_IDX["foot_r"]:         ( 0.04, 0.00, 0.00),
            BONE_IDX["arm_l"]:          ( 0.72, 0.00, 0.30),
            BONE_IDX["forearm_l"]:      (-0.10, 0.00, 0.04),
            BONE_IDX["hand_l"]:         ( 0.26, 0.00, 0.00),
            BONE_IDX["arm_r"]:          ( 0.80, 0.00, -0.30),
            BONE_IDX["forearm_r"]:      (-0.10, 0.00, -0.04),
            BONE_IDX["hand_r"]:         ( 0.26, 0.00, 0.00),
            BONE_IDX["cloak_back"]:     ( 0.54, 0.00, -0.04),
            BONE_IDX["cloak_back_low"]: ( 0.06, 0.00, -0.08),
            BONE_IDX["cloak_l"]:        ( 0.42, 0.00, 0.30),
            BONE_IDX["cloak_l_low"]:    ( 0.08, 0.00, 0.14),
            BONE_IDX["cloak_r"]:        ( 0.44, 0.00, -0.30),
            BONE_IDX["cloak_r_low"]:    ( 0.08, 0.00, -0.14),
            BONE_IDX["band_tail_l"]:    ( 0.60, 0.00, 0.15),
            BONE_IDX["band_tail_r"]:    ( 0.56, 0.00, -0.15),
        }, 0.012),
        # 3: Airborne Flight (Both feet off ground: Left folding behind, Right reaching forward)
        ({
            BONE_IDX["hips"]:           (0.18,  0.14, 0.00),
            BONE_IDX["spine"]:          (0.18, -0.10, 0.00),
            BONE_IDX["chest"]:          (0.14, -0.10, 0.00),
            BONE_IDX["head"]:           (-0.44,  0.07, 0.00),
            BONE_IDX["thigh_l"]:        ( 0.70, 0.00, 0.03),
            BONE_IDX["shin_l"]:         ( 0.68, 0.00, 0.00),
            BONE_IDX["foot_l"]:         ( 0.34, 0.00, 0.00),
            BONE_IDX["thigh_r"]:        (-0.80, 0.00, -0.03),
            BONE_IDX["shin_r"]:         ( 0.44, 0.00, 0.00),
            BONE_IDX["foot_r"]:         (-0.12, 0.00, 0.00),
            BONE_IDX["arm_l"]:          ( 0.74, 0.00, 0.30),
            BONE_IDX["forearm_l"]:      (-0.10, 0.00, 0.04),
            BONE_IDX["hand_l"]:         ( 0.26, 0.00, 0.00),
            BONE_IDX["arm_r"]:          ( 0.78, 0.00, -0.30),
            BONE_IDX["forearm_r"]:      (-0.10, 0.00, -0.04),
            BONE_IDX["hand_r"]:         ( 0.26, 0.00, 0.00),
            BONE_IDX["cloak_back"]:     ( 0.50, 0.00, -0.06),
            BONE_IDX["cloak_back_low"]: ( 0.18, 0.00, -0.05),
            BONE_IDX["cloak_l"]:        ( 0.40, 0.00, 0.28),
            BONE_IDX["cloak_l_low"]:    ( 0.16, 0.00, 0.14),
            BONE_IDX["cloak_r"]:        ( 0.42, 0.00, -0.28),
            BONE_IDX["cloak_r_low"]:    ( 0.16, 0.00, -0.14),
            BONE_IDX["band_tail_l"]:    ( 0.56, 0.00, 0.13),
            BONE_IDX["band_tail_r"]:    ( 0.52, 0.00, -0.13),
        }, 0.052),
    ]
    run_8 = run_half + [mirror_pose(p) for p in run_half]
    run_pose = lambda u: eval_cycle(u, run_8)

    # 4. Jump (upward leap: right knee tucked up, left extending back, cloak flares clear of arms)
    def jump_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (0.10 * a, 0.0, 0.0),
            BONE_IDX["spine"]:          (-0.06 * a, 0.0, 0.0),
            BONE_IDX["head"]:           (-0.08 * a, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (0.28 * a, 0.0, 0.04),
            BONE_IDX["shin_l"]:         (0.32 * a, 0.0, 0.0),
            BONE_IDX["foot_l"]:         (0.30 * a, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (-0.82 * a, 0.0, -0.04),
            BONE_IDX["shin_r"]:         (1.12 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.52 * a, 0.0, 0.42 * a),
            BONE_IDX["forearm_l"]:      (-0.45 * a, 0.0, 0.0),
            BONE_IDX["hand_l"]:         (-0.15 * a, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (-0.42 * a, 0.0, -0.42 * a),
            BONE_IDX["forearm_r"]:      (-0.35 * a, 0.0, 0.0),
            BONE_IDX["hand_r"]:         (-0.15 * a, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.42 * a, 0.0, 0.0),
            BONE_IDX["cloak_back_low"]: (-0.04 * a, 0.0, 0.0),
            BONE_IDX["cloak_l"]:        (0.32 * a, 0.0, 0.36 * a),
            BONE_IDX["cloak_l_low"]:    (0.08 * a, 0.0, 0.16 * a),
            BONE_IDX["cloak_r"]:        (0.30 * a, 0.0, -0.36 * a),
            BONE_IDX["cloak_r_low"]:    (0.08 * a, 0.0, -0.16 * a),
            BONE_IDX["band_tail_l"]:    (0.55 * a, 0.0, 0.14),
            BONE_IDX["band_tail_r"]:    (0.55 * a, 0.0, -0.14),
        }, 0.03 * a

    # 5. Dash (Shunshin explosive forward burst — cloak streams over swept-back arms)
    def dash_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (0.30 * a, 0.12 * a, 0.0),
            BONE_IDX["spine"]:          (0.24 * a, -0.08 * a, 0.0),
            BONE_IDX["head"]:           (-0.46 * a, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (-0.78 * a, 0.0, 0.0),
            BONE_IDX["shin_l"]:         (0.82 * a, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (0.76 * a, 0.0, 0.0),
            BONE_IDX["shin_r"]:         (0.35 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (0.92 * a, 0.0, 0.32 * a),
            BONE_IDX["hand_l"]:         (0.30 * a, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (0.92 * a, 0.0, -0.32 * a),
            BONE_IDX["hand_r"]:         (0.30 * a, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.60 * a, 0.0, 0.0),
            BONE_IDX["cloak_back_low"]: (-0.06 * a, 0.0, 0.0),
            BONE_IDX["cloak_l"]:        (0.48 * a, 0.0, 0.34 * a),
            BONE_IDX["cloak_l_low"]:    (0.08 * a, 0.0, 0.14 * a),
            BONE_IDX["cloak_r"]:        (0.48 * a, 0.0, -0.34 * a),
            BONE_IDX["cloak_r_low"]:    (0.08 * a, 0.0, -0.14 * a),
            BONE_IDX["band_tail_l"]:    (0.68 * a, 0.0, 0.16),
            BONE_IDX["band_tail_r"]:    (0.68 * a, 0.0, -0.16),
        }, -0.05 * a

    # 6. Fall (looping mid-air descent: knees braced, arms out for balance, cloak flared UPWARD)
    def fall_pose(u):
        a = u * math.tau
        s, c = math.sin(a), math.cos(a)
        return {
            BONE_IDX["hips"]:           (0.08, 0.0, 0.0),
            BONE_IDX["spine"]:          (0.10, 0.0, 0.0),
            BONE_IDX["head"]:           (-0.14, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (-0.42 + 0.06 * s, 0.0, 0.10),
            BONE_IDX["shin_l"]:         (0.68 + 0.06 * c, 0.0, 0.0),
            BONE_IDX["foot_l"]:         (0.18, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (-0.24 - 0.06 * s, 0.0, -0.10),
            BONE_IDX["shin_r"]:         (0.52 - 0.06 * c, 0.0, 0.0),
            BONE_IDX["foot_r"]:         (0.22, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.25, 0.0, 0.65 + 0.08 * s),
            BONE_IDX["forearm_l"]:      (-0.35, 0.0, 0.0),
            BONE_IDX["hand_l"]:         (-0.15, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (-0.25, 0.0, -0.65 - 0.08 * c),
            BONE_IDX["forearm_r"]:      (-0.35, 0.0, 0.0),
            BONE_IDX["hand_r"]:         (-0.15, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.56 + 0.10 * s, 0.0, 0.06 * c),
            BONE_IDX["cloak_back_low"]: (0.18 + 0.14 * c, 0.0, 0.06 * s),
            BONE_IDX["cloak_l"]:        (0.32 + 0.06 * s, 0.0, 0.48 + 0.08 * c),
            BONE_IDX["cloak_l_low"]:    (0.14 + 0.08 * c, 0.0, 0.24 + 0.06 * s),
            BONE_IDX["cloak_r"]:        (0.32 - 0.06 * s, 0.0, -0.48 - 0.08 * c),
            BONE_IDX["cloak_r_low"]:    (0.14 - 0.08 * c, 0.0, -0.24 - 0.06 * s),
            BONE_IDX["band_tail_l"]:    (0.75 + 0.14 * s, 0.0, 0.18),
            BONE_IDX["band_tail_r"]:    (0.75 + 0.14 * c, 0.0, -0.18),
        }, 0.02

    # 7. Land (heroic crouch shock-absorption, left fist bracing near ground)
    def land_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (0.22 * a, -0.18 * a, 0.0),
            BONE_IDX["spine"]:          (0.28 * a,  0.14 * a, 0.0),
            BONE_IDX["chest"]:          (0.18 * a,  0.10 * a, 0.0),
            BONE_IDX["head"]:           (-0.40 * a, -0.06 * a, 0.0),
            BONE_IDX["thigh_l"]:        (-0.98 * a, 0.0, 0.14 * a),
            BONE_IDX["shin_l"]:         (1.22 * a, 0.0, 0.0),
            BONE_IDX["foot_l"]:         (-0.24 * a, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (0.32 * a, 0.0, -0.14 * a),
            BONE_IDX["shin_r"]:         (0.88 * a, 0.0, 0.0),
            BONE_IDX["foot_r"]:         (0.30 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.78 * a, 0.0, 0.22 * a),
            BONE_IDX["forearm_l"]:      (-0.22 * a, 0.0, 0.0),
            BONE_IDX["hand_l"]:         (-0.35 * a, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (0.68 * a, 0.0, -0.36 * a),
            BONE_IDX["cloak_back"]:     (0.42 * a, 0.0, 0.0),
            BONE_IDX["cloak_back_low"]: (-0.12 * a, 0.0, 0.0),
            BONE_IDX["cloak_l"]:        (0.34 * a, 0.0, 0.36 * a),
            BONE_IDX["cloak_r"]:        (0.44 * a, 0.0, -0.38 * a),
            BONE_IDX["band_tail_l"]:    (0.45 * a, 0.0, 0.12),
            BONE_IDX["band_tail_r"]:    (0.45 * a, 0.0, -0.12),
        }, -0.26 * a

    # 8. DoubleJump (full 360-deg forward ninja tuck somersault!)
    def double_jump_pose(u):
        tuck = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (u * math.tau, 0.0, 0.0),
            BONE_IDX["spine"]:          (0.28 * tuck, 0.0, 0.0),
            BONE_IDX["chest"]:          (0.22 * tuck, 0.0, 0.0),
            BONE_IDX["head"]:           (0.18 * tuck, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (-1.05 * tuck, 0.0, 0.06),
            BONE_IDX["shin_l"]:         (1.55 * tuck, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (-1.05 * tuck, 0.0, -0.06),
            BONE_IDX["shin_r"]:         (1.55 * tuck, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.65 * tuck, -0.35 * tuck, -0.20 * tuck),
            BONE_IDX["forearm_l"]:      (-0.95 * tuck, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (-0.65 * tuck,  0.35 * tuck,  0.20 * tuck),
            BONE_IDX["forearm_r"]:      (-0.95 * tuck, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.35 * tuck, 0.0, 0.0),
            BONE_IDX["cloak_l"]:        (0.24 * tuck, 0.0, 0.28 * tuck),
            BONE_IDX["cloak_r"]:        (0.24 * tuck, 0.0, -0.28 * tuck),
            BONE_IDX["band_tail_l"]:    (0.55 * tuck, 0.0, 0.14),
            BONE_IDX["band_tail_r"]:    (0.55 * tuck, 0.0, -0.14),
        }, 0.14 * tuck

    # 9. Climb (ninja chakra-foot wall run/climb: alternating arms/legs reaching up wall)
    def climb_pose(u):
        a = u * math.tau
        s, c = math.sin(a), math.cos(a)
        return {
            BONE_IDX["hips"]:           (-0.08, 0.08 * s, 0.0),
            BONE_IDX["spine"]:          (0.10, -0.06 * s, 0.0),
            BONE_IDX["head"]:           (-0.30, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (-0.55 - 0.35 * s, 0.0, 0.08),
            BONE_IDX["shin_l"]:         (0.65 + 0.35 * max(0.0, s), 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (-0.55 + 0.35 * s, 0.0, -0.08),
            BONE_IDX["shin_r"]:         (0.65 + 0.35 * max(0.0, -s), 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-1.15 + 0.45 * s, 0.0, 0.22),
            BONE_IDX["forearm_l"]:      (-0.65 - 0.25 * c, 0.0, 0.0),
            BONE_IDX["hand_l"]:         (-0.35, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (-1.15 - 0.45 * s, 0.0, -0.22),
            BONE_IDX["forearm_r"]:      (-0.65 + 0.25 * c, 0.0, 0.0),
            BONE_IDX["hand_r"]:         (-0.35, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.32 + 0.08 * math.sin(a * 2.0), 0.0, 0.0),
            BONE_IDX["cloak_back_low"]: (0.14 + 0.08 * math.cos(a * 2.0), 0.0, 0.0),
            BONE_IDX["cloak_l"]:        (0.36 + 0.06 * s, 0.0, 0.36),
            BONE_IDX["cloak_r"]:        (0.36 - 0.06 * s, 0.0, -0.36),
            BONE_IDX["band_tail_l"]:    (0.38 + 0.10 * s, 0.0, 0.12),
            BONE_IDX["band_tail_r"]:    (0.38 - 0.10 * s, 0.0, -0.12),
        }, 0.02 * abs(s)

    # 10. Slide (low shinobi power slide: leaned back, right leg extended ahead, left tucked)
    def slide_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (-0.58 * a, -0.35 * a, 0.08 * a),
            BONE_IDX["spine"]:          (-0.18 * a,  0.22 * a, 0.0),
            BONE_IDX["head"]:           (0.36 * a,  0.12 * a, 0.0),
            BONE_IDX["thigh_r"]:        (-0.98 * a, 0.0, -0.04),
            BONE_IDX["shin_r"]:         (0.14 * a, 0.0, 0.0),
            BONE_IDX["foot_r"]:         (0.30 * a, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (-0.52 * a, 0.0, 0.24 * a),
            BONE_IDX["shin_l"]:         (1.28 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (0.65 * a, 0.0, 0.48 * a),
            BONE_IDX["arm_r"]:          (-0.48 * a, 0.0, -0.48 * a),
            BONE_IDX["forearm_r"]:      (-0.35 * a, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.40 * a, 0.0, 0.0),
            BONE_IDX["cloak_l"]:        (0.36 * a, 0.0, 0.42 * a),
            BONE_IDX["cloak_r"]:        (0.32 * a, 0.0, -0.42 * a),
            BONE_IDX["band_tail_l"]:    (0.45 * a, 0.0, 0.16),
            BONE_IDX["band_tail_r"]:    (0.45 * a, 0.0, -0.16),
        }, -0.38 * a

    # 11. WaterRun (fast agile chakra-foot water skim — lower crouch, fast pumping cadence)
    def water_run_pose(u):
        pose, ty = run_pose(u)
        pose[BONE_IDX["hips"]]  = (0.24, pose[BONE_IDX["hips"]][1] * 1.1, 0.03 * math.sin(u * math.tau))
        pose[BONE_IDX["spine"]] = (0.20, pose[BONE_IDX["spine"]][1], 0.0)
        pose[BONE_IDX["head"]]  = (-0.48, 0.0, 0.0)
        return pose, ty - 0.035

    # 12. Stop (heel skid brake from sprint: leaning slightly back, cloak whips forward slightly)
    def stop_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (-0.16 * a, -0.26 * a, 0.0),
            BONE_IDX["spine"]:          (-0.10 * a,  0.16 * a, 0.0),
            BONE_IDX["head"]:           (0.18 * a,  0.08 * a, 0.0),
            BONE_IDX["thigh_l"]:        (-0.58 * a, 0.0, 0.10 * a),
            BONE_IDX["shin_l"]:         (0.32 * a, 0.0, 0.0),
            BONE_IDX["foot_l"]:         (-0.24 * a, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (0.36 * a, 0.0, -0.10 * a),
            BONE_IDX["shin_r"]:         (0.56 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.42 * a, 0.0, 0.45 * a),
            BONE_IDX["forearm_l"]:      (-0.35 * a, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (0.35 * a, 0.0, -0.40 * a),
            BONE_IDX["cloak_back"]:     (-0.10 * a, 0.0, 0.14 * a),
            BONE_IDX["cloak_back_low"]: (-0.16 * a, 0.0, 0.18 * a),
            BONE_IDX["cloak_l"]:        (0.24 * a, 0.0, 0.36 * a),
            BONE_IDX["cloak_r"]:        (0.28 * a, 0.0, -0.34 * a),
            BONE_IDX["band_tail_l"]:    (0.18 * a, 0.0, 0.20 * a),
            BONE_IDX["band_tail_r"]:    (0.18 * a, 0.0, -0.20 * a),
        }, -0.09 * a

    # 13. Turn180 (snappy pivot spin)
    def turn180_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (0.08 * a, u * math.pi, 0.0),
            BONE_IDX["spine"]:          (0.10 * a, 0.25 * a, 0.0),
            BONE_IDX["thigh_l"]:        (-0.32 * a, 0.0, 0.08),
            BONE_IDX["shin_l"]:         (0.45 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.25 * a, 0.0, 0.40 * a),
            BONE_IDX["arm_r"]:          (-0.25 * a, 0.0, -0.40 * a),
            BONE_IDX["cloak_back"]:     (0.32 * a, 0.0, 0.35 * a),
            BONE_IDX["cloak_back_low"]: (0.14 * a, 0.0, 0.45 * a),
            BONE_IDX["cloak_l"]:        (0.28 * a, 0.0, 0.38 * a),
            BONE_IDX["cloak_r"]:        (0.28 * a, 0.0, -0.38 * a),
            BONE_IDX["band_tail_l"]:    (0.42 * a, 0.0, 0.35 * a),
            BONE_IDX["band_tail_r"]:    (0.42 * a, 0.0, 0.25 * a),
        }, -0.04 * a

    # 14. Attack_1 (fast straight right jab punch — right cloak side parts cleanly around punch!)
    def attack1_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (0.12 * a,  0.48 * a, 0.0),
            BONE_IDX["spine"]:          (0.14 * a,  0.22 * a, 0.0),
            BONE_IDX["chest"]:          (0.10 * a,  0.22 * a, 0.0),
            BONE_IDX["head"]:           (-0.18 * a, -0.78 * a, 0.0),
            BONE_IDX["thigh_l"]:        (-0.56 * a, 0.0, 0.08),
            BONE_IDX["shin_l"]:         (0.54 * a, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (0.48 * a, 0.0, -0.08),
            BONE_IDX["shin_r"]:         (0.26 * a, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (-1.48 * a, 0.06 * a, -0.08 * a),
            BONE_IDX["forearm_r"]:      (-0.08, 0.0, 0.0),
            BONE_IDX["hand_r"]:         (0.16 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.48 * a, -0.25 * a, 0.20 * a),
            BONE_IDX["forearm_l"]:      (-1.05 * a, 0.0, 0.0),
            BONE_IDX["hand_l"]:         (0.12 * a, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.38 * a, 0.0, -0.24 * a),
            BONE_IDX["cloak_back_low"]: (-0.06 * a, 0.0, -0.30 * a),
            BONE_IDX["cloak_r"]:        (0.44 * a, 0.0, -0.46 * a),
            BONE_IDX["cloak_r_low"]:    (0.16 * a, 0.0, -0.24 * a),
            BONE_IDX["cloak_l"]:        (0.26 * a, 0.0, 0.28 * a),
            BONE_IDX["cloak_l_low"]:    (0.10 * a, 0.0, 0.14 * a),
            BONE_IDX["band_tail_l"]:    (0.42 * a, 0.0, -0.24 * a),
            BONE_IDX["band_tail_r"]:    (0.42 * a, 0.0, -0.34 * a),
        }, -0.06 * a

    # 15. Attack_2 (spinning left backfist / hook strike — left cloak sweeps aside!)
    def attack2_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (0.14 * a, -0.56 * a, 0.0),
            BONE_IDX["spine"]:          (0.12 * a, -0.26 * a, 0.0),
            BONE_IDX["chest"]:          (0.10 * a, -0.28 * a, 0.0),
            BONE_IDX["head"]:           (-0.16 * a,  0.92 * a, 0.0),
            BONE_IDX["thigh_l"]:        (0.44 * a, 0.0, 0.08),
            BONE_IDX["shin_l"]:         (0.32 * a, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (-0.62 * a, 0.0, -0.08),
            BONE_IDX["shin_r"]:         (0.58 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-1.40 * a, -0.10 * a, 0.40 * a),
            BONE_IDX["forearm_l"]:      (-0.15, 0.0, 0.0),
            BONE_IDX["hand_l"]:         (0.15 * a, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (0.36 * a, 0.0, -0.28 * a),
            BONE_IDX["forearm_r"]:      (-0.85 * a, 0.0, 0.0),
            BONE_IDX["hand_r"]:         (0.12 * a, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.42 * a, 0.0, 0.30 * a),
            BONE_IDX["cloak_back_low"]: (0.08 * a, 0.0, 0.36 * a),
            BONE_IDX["cloak_l"]:        (0.44 * a, 0.0, 0.50 * a),
            BONE_IDX["cloak_l_low"]:    (0.18 * a, 0.0, 0.26 * a),
            BONE_IDX["cloak_r"]:        (0.32 * a, 0.0, -0.32 * a),
            BONE_IDX["cloak_r_low"]:    (0.12 * a, 0.0, -0.18 * a),
            BONE_IDX["band_tail_l"]:    (0.46 * a, 0.0, 0.34 * a),
            BONE_IDX["band_tail_r"]:    (0.46 * a, 0.0, 0.24 * a),
        }, -0.07 * a

    # 16. Attack_3 (jumping crescent high kick finisher!)
    def attack3_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (-0.26 * a, 0.55 * a, -0.18 * a),
            BONE_IDX["spine"]:          (-0.12 * a, 0.15 * a, 0.0),
            BONE_IDX["head"]:           (0.22 * a, -0.58 * a, 0.0),
            BONE_IDX["thigh_r"]:        (-1.42 * a, 0.0, -0.18 * a),
            BONE_IDX["shin_r"]:         (0.12 * a, 0.0, 0.0),
            BONE_IDX["foot_r"]:         (0.25 * a, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (0.35 * a, 0.0, 0.10),
            BONE_IDX["shin_l"]:         (0.88 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.55 * a, 0.0, 0.65 * a),
            BONE_IDX["arm_r"]:          (0.52 * a, 0.0, -0.45 * a),
            BONE_IDX["cloak_back"]:     (0.52 * a, 0.0, -0.25 * a),
            BONE_IDX["cloak_back_low"]: (0.20 * a, 0.0, -0.35 * a),
            BONE_IDX["cloak_l"]:        (0.40 * a, 0.0, 0.52 * a),
            BONE_IDX["cloak_l_low"]:    (0.18 * a, 0.0, 0.26 * a),
            BONE_IDX["cloak_r"]:        (0.44 * a, 0.0, -0.48 * a),
            BONE_IDX["cloak_r_low"]:    (0.18 * a, 0.0, -0.24 * a),
            BONE_IDX["band_tail_l"]:    (0.58 * a, 0.0, -0.22 * a),
            BONE_IDX["band_tail_r"]:    (0.58 * a, 0.0, -0.34 * a),
        }, 0.18 * a

    # 17. Rasengan_Charge (two-handed chakra orb clearly framed outside parted Hokage cloak!)
    def rasengan_charge_pose(u):
        s = math.sin(u * math.tau * 2.0) * 0.04
        return {
            BONE_IDX["hips"]:           (0.14, 0.24, 0.0),
            BONE_IDX["spine"]:          (0.16, -0.12, 0.0),
            BONE_IDX["chest"]:          (0.12, -0.10, 0.0),
            BONE_IDX["head"]:           (-0.30, 0.02, 0.0),
            BONE_IDX["thigh_l"]:        (-0.48, 0.0, 0.14),
            BONE_IDX["shin_l"]:         (0.66, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (0.32, 0.0, -0.14),
            BONE_IDX["shin_r"]:         (0.44, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (-0.92 + s, 0.10, -0.20),
            BONE_IDX["forearm_r"]:      (-0.88, 0.0, 0.12),
            BONE_IDX["hand_r"]:         (-0.42, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-1.02 - s, -0.52, -0.06),
            BONE_IDX["forearm_l"]:      (-0.74, 0.0, -0.08),
            BONE_IDX["hand_l"]:         (0.28, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.36 + s, 0.0, 0.0),
            BONE_IDX["cloak_back_low"]: (0.14 - s, 0.0, 0.0),
            BONE_IDX["cloak_r"]:        (0.46 + s, 0.0, -0.48),
            BONE_IDX["cloak_r_low"]:    (0.18 - s, 0.0, -0.24),
            BONE_IDX["cloak_l"]:        (0.36 - s, 0.0, 0.40),
            BONE_IDX["cloak_l_low"]:    (0.14 + s, 0.0, 0.20),
            BONE_IDX["band_tail_l"]:    (0.42 + s * 2.0, 0.0, 0.14),
            BONE_IDX["band_tail_r"]:    (0.42 - s * 2.0, 0.0, -0.14),
        }, -0.11

    # 18. Rasengan_Dash (explosive right-hand thrust straight ahead, cloak billowing dramatically!)
    def rasengan_dash_pose(u):
        a = min(1.0, math.sin(u * math.pi) * 1.35)
        return {
            BONE_IDX["hips"]:           (0.26 * a,  0.42 * a, 0.0),
            BONE_IDX["spine"]:          (0.20 * a,  0.18 * a, 0.0),
            BONE_IDX["chest"]:          (0.14 * a,  0.18 * a, 0.0),
            BONE_IDX["head"]:           (-0.40 * a, -0.68 * a, 0.0),
            BONE_IDX["thigh_l"]:        (-0.82 * a, 0.0, 0.08),
            BONE_IDX["shin_l"]:         (0.74 * a, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (0.76 * a, 0.0, -0.08),
            BONE_IDX["shin_r"]:         (0.28 * a, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (-1.52 * a, 0.0, -0.06 * a),
            BONE_IDX["forearm_r"]:      (-0.06, 0.0, 0.0),
            BONE_IDX["hand_r"]:         (-0.32 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (0.84 * a, 0.0, 0.36 * a),
            BONE_IDX["hand_l"]:         (0.28 * a, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.58 * a, 0.0, -0.18 * a),
            BONE_IDX["cloak_back_low"]: (-0.04 * a, 0.0, -0.22 * a),
            BONE_IDX["cloak_r"]:        (0.48 * a, 0.0, -0.52 * a),
            BONE_IDX["cloak_r_low"]:    (0.18 * a, 0.0, -0.26 * a),
            BONE_IDX["cloak_l"]:        (0.48 * a, 0.0, 0.38 * a),
            BONE_IDX["cloak_l_low"]:    (0.14 * a, 0.0, 0.18 * a),
            BONE_IDX["band_tail_l"]:    (0.64 * a, 0.0, -0.14 * a),
            BONE_IDX["band_tail_r"]:    (0.64 * a, 0.0, -0.26 * a),
        }, -0.09 * a

    # 19. Throw (quick right-hand kunai whip throw with wrist flick & cloak sweep)
    def throw_pose(u):
        if u < 0.35:
            t = u / 0.35
            ry = 0.42 * t
            arm_rx = 0.55 * t
            elb = -1.20 * t
            wrist = -0.35 * t
        else:
            t = min(1.0, (u - 0.35) / 0.30)
            ry = 0.42 - 0.85 * t
            arm_rx = 0.55 - 2.05 * t
            elb = -1.20 + 1.05 * t
            wrist = -0.35 + 0.80 * t
        fade = 1.0 - max(0.0, (u - 0.72) / 0.28)
        return {
            BONE_IDX["hips"]:           (0.08 * fade, -ry * 0.4 * fade, 0.0),
            BONE_IDX["spine"]:          (0.10 * fade,  ry * 0.5 * fade, 0.0),
            BONE_IDX["chest"]:          (0.08 * fade,  ry * 0.5 * fade, 0.0),
            BONE_IDX["head"]:           (-0.14 * fade, -ry * 0.5 * fade, 0.0),
            BONE_IDX["arm_r"]:          (arm_rx * fade, 0.0, -0.24 * fade),
            BONE_IDX["forearm_r"]:      (elb * fade, 0.0, 0.0),
            BONE_IDX["hand_r"]:         (wrist * fade, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.35 * fade, 0.0, 0.30 * fade),
            BONE_IDX["cloak_back"]:     (0.32 * fade, 0.0, -0.18 * fade),
            BONE_IDX["cloak_r"]:        (0.44 * fade, 0.0, -0.46 * fade),
            BONE_IDX["cloak_r_low"]:    (0.16 * fade, 0.0, -0.24 * fade),
            BONE_IDX["cloak_l"]:        (0.24 * fade, 0.0, 0.28 * fade),
            BONE_IDX["band_tail_l"]:    (0.38 * fade, 0.0, -0.16 * fade),
            BONE_IDX["band_tail_r"]:    (0.38 * fade, 0.0, -0.24 * fade),
        }, -0.03 * fade

    # 20. KageBunshin (Shadow Clone cross hand-seal '+' clearly visible in front of lapel!)
    def bunshin_pose(u):
        a = min(1.0, math.sin(u * math.pi) * 1.45)
        return {
            BONE_IDX["hips"]:           (0.06 * a, 0.0, 0.0),
            BONE_IDX["spine"]:          (0.08 * a, 0.0, 0.0),
            BONE_IDX["head"]:           (-0.10 * a, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (-0.22 * a, 0.0, 0.08),
            BONE_IDX["shin_l"]:         (0.32 * a, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (0.18 * a, 0.0, -0.08),
            BONE_IDX["shin_r"]:         (0.24 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-1.05 * a, -0.45 * a, -0.10 * a),
            BONE_IDX["forearm_l"]:      (-1.05 * a, 0.0, 0.0),
            BONE_IDX["hand_l"]:         (-0.18 * a, 0.0, -0.22 * a),
            BONE_IDX["arm_r"]:          (-1.05 * a,  0.45 * a,  0.10 * a),
            BONE_IDX["forearm_r"]:      (-1.05 * a, 0.0, 0.0),
            BONE_IDX["hand_r"]:         (-0.18 * a, 0.0,  0.22 * a),
            BONE_IDX["cloak_back"]:     (0.26 * a, 0.0, 0.0),
            BONE_IDX["cloak_l"]:        (0.38 * a, 0.0, 0.42 * a),
            BONE_IDX["cloak_l_low"]:    (0.14 * a, 0.0, 0.22 * a),
            BONE_IDX["cloak_r"]:        (0.38 * a, 0.0, -0.42 * a),
            BONE_IDX["cloak_r_low"]:    (0.14 * a, 0.0, -0.22 * a),
            BONE_IDX["band_tail_l"]:    (0.32 * a, 0.0, 0.12),
            BONE_IDX["band_tail_r"]:    (0.32 * a, 0.0, -0.12),
        }, -0.05 * a

    # 21. Block (looping X-guard arms crossed clearly outside cloak lapels)
    def block_pose(u):
        s = math.sin(u * math.tau) * 0.02
        return {
            BONE_IDX["hips"]:           (0.10, -0.22, 0.0),
            BONE_IDX["spine"]:          (0.14,  0.14, 0.0),
            BONE_IDX["head"]:           (-0.18, 0.06, 0.0),
            BONE_IDX["thigh_l"]:        (-0.38, 0.0, 0.12),
            BONE_IDX["shin_l"]:         (0.52, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (0.28, 0.0, -0.12),
            BONE_IDX["shin_r"]:         (0.38, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-1.26 + s, -0.48, -0.12),
            BONE_IDX["forearm_l"]:      (-1.18, 0.0, -0.15),
            BONE_IDX["hand_l"]:         (0.18, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (-1.22 - s,  0.48,  0.12),
            BONE_IDX["forearm_r"]:      (-1.18, 0.0,  0.15),
            BONE_IDX["hand_r"]:         (0.18, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.26, 0.0, 0.0),
            BONE_IDX["cloak_l"]:        (0.42, 0.0, 0.44),
            BONE_IDX["cloak_l_low"]:    (0.16, 0.0, 0.22),
            BONE_IDX["cloak_r"]:        (0.42, 0.0, -0.44),
            BONE_IDX["cloak_r_low"]:    (0.16, 0.0, -0.22),
            BONE_IDX["band_tail_l"]:    (0.34, 0.0, 0.12),
            BONE_IDX["band_tail_r"]:    (0.34, 0.0, -0.12),
        }, -0.08

    # 22. Idle_CrossArms (looping Hokage confident crossed-arms stance with parted cloak sides)
    def idle_cross_pose(u):
        s = math.sin(u * math.tau)
        return {
            BONE_IDX["hips"]:           (0.02, 0.12, 0.0),
            BONE_IDX["spine"]:          (-0.02 + 0.015 * s, -0.08, 0.0),
            BONE_IDX["head"]:           (-0.02 - 0.01 * s, -0.04, 0.0),
            BONE_IDX["thigh_l"]:        (-0.06, 0.0, 0.05),
            BONE_IDX["shin_l"]:         (0.08, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (0.06, 0.0, -0.05),
            BONE_IDX["shin_r"]:         (0.06, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.92, -0.52, -0.08),
            BONE_IDX["forearm_l"]:      (-1.26, 0.0, -0.10),
            BONE_IDX["arm_r"]:          (-0.88,  0.52,  0.08),
            BONE_IDX["forearm_r"]:      (-1.26, 0.0,  0.10),
            BONE_IDX["cloak_back"]:     (0.14 + 0.04 * s, 0.0, 0.0),
            BONE_IDX["cloak_back_low"]: (0.06 + 0.06 * math.cos(u * math.tau), 0.0, 0.0),
            BONE_IDX["cloak_l"]:        (0.28 + 0.02 * s, 0.0, 0.34),
            BONE_IDX["cloak_l_low"]:    (0.10 + 0.04 * s, 0.0, 0.16),
            BONE_IDX["cloak_r"]:        (0.28 - 0.02 * s, 0.0, -0.34),
            BONE_IDX["cloak_r_low"]:    (0.10 - 0.04 * s, 0.0, -0.16),
            BONE_IDX["band_tail_l"]:    (0.20 + 0.06 * s, 0.0, 0.08),
            BONE_IDX["band_tail_r"]:    (0.20 + 0.06 * math.cos(u * math.tau), 0.0, -0.08),
        }, 0.008 * s

    # 23. Idle_LookAround (looping street-scouting glance left & right)
    def idle_look_pose(u):
        a = u * math.tau
        s, c = math.sin(a), math.cos(a)
        pose, ty = idle_pose(u)
        pose[BONE_IDX["head"]]  = (-0.04, 0.42 * s, 0.04 * c)
        pose[BONE_IDX["chest"]] = (0.02, 0.12 * s, 0.0)
        return pose, ty

    # 24. Pose_Hokage (proud fist/thumbs-up salute clear outside cloak!)
    def hokage_pose(u):
        a = min(1.0, math.sin(u * math.pi) * 1.4)
        return {
            BONE_IDX["hips"]:           (-0.04 * a, -0.14 * a, 0.0),
            BONE_IDX["spine"]:          (-0.06 * a,  0.10 * a, 0.0),
            BONE_IDX["head"]:           (-0.04 * a,  0.06 * a, -0.06 * a),
            BONE_IDX["arm_r"]:          (-1.32 * a,  0.10 * a, -0.24 * a),
            BONE_IDX["forearm_r"]:      (-0.78 * a, 0.0, 0.0),
            BONE_IDX["hand_r"]:         (-0.20 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.35 * a, -0.35 * a, -0.12 * a),
            BONE_IDX["forearm_l"]:      (-1.05 * a, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.28 * a, 0.0, 0.0),
            BONE_IDX["cloak_r"]:        (0.46 * a, 0.0, -0.48 * a),
            BONE_IDX["cloak_r_low"]:    (0.18 * a, 0.0, -0.24 * a),
            BONE_IDX["cloak_l"]:        (0.20 * a, 0.0, 0.24 * a),
            BONE_IDX["band_tail_l"]:    (0.32 * a, 0.0, 0.10),
            BONE_IDX["band_tail_r"]:    (0.32 * a, 0.0, -0.10),
        }, 0.01 * a

    # 25. Wave (friendly raised left hand wave emerging cleanly forward & out from Hokage cloak!)
    def wave_pose(u):
        a = min(1.0, math.sin(u * math.pi) * 1.5)
        w = math.sin(u * math.tau * 3.0) * 0.24 * a
        return {
            BONE_IDX["hips"]:           (0.02 * a, -0.10 * a, 0.0),
            BONE_IDX["spine"]:          (-0.02 * a, 0.08 * a, 0.0),
            BONE_IDX["head"]:           (-0.04 * a, 0.04 * a, -0.08 * a),
            BONE_IDX["arm_l"]:          (-1.12 * a, 0.18 * a, 0.42 * a),
            BONE_IDX["forearm_l"]:      (-1.02 * a, 0.0, 0.16 * a + w),
            BONE_IDX["hand_l"]:         (-0.18 * a, 0.0, w * 0.65),
            BONE_IDX["arm_r"]:          (0.05 * a, 0.0, -0.06 * a),
            BONE_IDX["cloak_back"]:     (0.22 * a, 0.0, -0.06 * a),
            BONE_IDX["cloak_l"]:        (0.42 * a, 0.0, 0.44 * a),
            BONE_IDX["cloak_l_low"]:    (0.16 * a, 0.0, 0.18 * a),
            BONE_IDX["cloak_r"]:        (0.10 * a, 0.0, -0.12 * a),
            BONE_IDX["band_tail_l"]:    (0.26 * a, 0.0, 0.10),
            BONE_IDX["band_tail_r"]:    (0.26 * a, 0.0, -0.10),
        }, 0.01 * a

    # 26. Hit_Stagger (knockback recoil — head pitch capped cleanly above flared collar)
    def hit_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (-0.22 * a, 0.14 * a, 0.0),
            BONE_IDX["spine"]:          (-0.26 * a, -0.12 * a, 0.0),
            BONE_IDX["head"]:           (-0.28 * a, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (-0.28 * a, 0.0, 0.08),
            BONE_IDX["shin_l"]:         (0.42 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.45 * a, 0.0, 0.55 * a),
            BONE_IDX["arm_r"]:          (-0.45 * a, 0.0, -0.55 * a),
            BONE_IDX["cloak_back"]:     (0.44 * a, 0.0, 0.0),
            BONE_IDX["cloak_l"]:        (0.36 * a, 0.0, 0.46 * a),
            BONE_IDX["cloak_r"]:        (0.36 * a, 0.0, -0.46 * a),
            BONE_IDX["band_tail_l"]:    (0.55 * a, 0.0, 0.18),
            BONE_IDX["band_tail_r"]:    (0.55 * a, 0.0, -0.18),
        }, -0.06 * a

    # 27. Knockdown + GetUp (fall to back & kip-up!)
    def knockdown_pose(u):
        a = min(1.0, u * 1.6)
        return {
            BONE_IDX["hips"]:           (-1.45 * a, 0.0, 0.0),
            BONE_IDX["spine"]:          (-0.12 * a, 0.0, 0.0),
            BONE_IDX["head"]:           (0.22 * a, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (-0.28 * a, 0.0, 0.14),
            BONE_IDX["shin_l"]:         (0.45 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.25 * a, 0.0, 0.85 * a),
            BONE_IDX["arm_r"]:          (-0.25 * a, 0.0, -0.85 * a),
            BONE_IDX["cloak_back"]:     (0.28 * a, 0.0, 0.0),
            BONE_IDX["cloak_l"]:        (0.22 * a, 0.0, 0.52 * a),
            BONE_IDX["cloak_r"]:        (0.22 * a, 0.0, -0.52 * a),
            BONE_IDX["band_tail_l"]:    (0.42 * a, 0.0, 0.16),
            BONE_IDX["band_tail_r"]:    (0.42 * a, 0.0, -0.16),
        }, -0.66 * a

    def getup_pose(u):
        a = 1.0 - min(1.0, max(0.0, (u - 0.15) / 0.85))
        return knockdown_pose(a / 1.6)

    sample_clip("Idle",            2.20, 21, idle_pose)
    sample_clip("Walk",            0.72, 25, walk_pose)
    sample_clip("Run",             0.48, 25, run_pose)
    sample_clip("Jump",            0.60, 15, jump_pose)
    sample_clip("Dash",            0.30, 13, dash_pose)
    sample_clip("Fall",            0.80, 17, fall_pose)
    sample_clip("Land",            0.34, 13, land_pose)
    sample_clip("DoubleJump",      0.56, 25, double_jump_pose)
    sample_clip("Climb",           0.55, 19, climb_pose)
    sample_clip("Slide",           0.46, 15, slide_pose)
    sample_clip("WaterRun",        0.42, 25, water_run_pose)
    sample_clip("Stop",            0.36, 13, stop_pose)
    sample_clip("Turn180",         0.34, 15, turn180_pose)
    sample_clip("Attack_1",        0.30, 13, attack1_pose)
    sample_clip("Attack_2",        0.34, 15, attack2_pose)
    sample_clip("Attack_3",        0.44, 17, attack3_pose)
    sample_clip("Rasengan_Charge", 0.70, 19, rasengan_charge_pose)
    sample_clip("Rasengan_Dash",   0.42, 15, rasengan_dash_pose)
    sample_clip("Throw",           0.34, 15, throw_pose)
    sample_clip("KageBunshin",     0.55, 17, bunshin_pose)
    sample_clip("Block",           0.80, 15, block_pose)
    sample_clip("Idle_CrossArms",  2.20, 17, idle_cross_pose)
    sample_clip("Idle_LookAround", 2.60, 21, idle_look_pose)
    sample_clip("Pose_Hokage",     1.20, 19, hokage_pose)
    sample_clip("Wave",            1.10, 21, wave_pose)
    sample_clip("Hit_Stagger",     0.36, 13, hit_pose)
    sample_clip("Knockdown",       0.55, 15, knockdown_pose)
    sample_clip("GetUp",           0.65, 17, getup_pose)
    return anims


def export_glb(out_path: str):
    prims = build_naruto_meshes()
    anims = build_naruto_animations()
    png_face = make_naruto_face_texture(1024)
    png_plate = make_plate_texture(512)
    png_cloak = make_cloak_texture(1024)
    png_jacket = make_jacket_texture(512)
    png_hair = make_hair_texture(512)
    png_pants = make_pants_texture(512)
    png_bandage = make_bandage_texture(256)

    bin_buf = bytearray()
    buffer_views = []
    accessors = []

    def add_bv(raw_bytes: bytes, target=None):
        while len(bin_buf) % 4 != 0:
            bin_buf.append(0)
        offset = len(bin_buf)
        bin_buf.extend(raw_bytes)
        bv = {"buffer": 0, "byteOffset": offset, "byteLength": len(raw_bytes)}
        if target is not None:
            bv["target"] = target
        idx = len(buffer_views)
        buffer_views.append(bv)
        return idx

    def add_acc(arr: np.ndarray, comp_type: int, acc_type: str, target=None, with_minmax=False):
        bv_idx = add_bv(arr.tobytes(), target=target)
        acc = {"bufferView": bv_idx, "componentType": comp_type, "count": len(arr), "type": acc_type}
        if with_minmax:
            if arr.ndim == 1:
                acc["min"], acc["max"] = [float(arr.min())], [float(arr.max())]
            else:
                acc["min"] = [float(v) for v in arr.min(axis=0)]
                acc["max"] = [float(v) for v in arr.max(axis=0)]
        idx = len(accessors)
        accessors.append(acc)
        return idx

    bv_face = add_bv(png_face)
    bv_plate = add_bv(png_plate)
    bv_cloak = add_bv(png_cloak)
    bv_jacket = add_bv(png_jacket)
    bv_hair = add_bv(png_hair)
    bv_pants = add_bv(png_pants)
    bv_bandage = add_bv(png_bandage)

    ibms = []
    for bw in BONE_WORLD:
        m = np.eye(4, dtype=np.float32)
        m[3, 0], m[3, 1], m[3, 2] = -bw[0], -bw[1], -bw[2]
        ibms.append(m.reshape(-1))
    ibm_acc = add_acc(np.vstack(ibms).astype("<f4"), 5126, "MAT4")

    gltf_prims = []
    total_verts, total_tris = 0, 0
    for pr in prims:
        pos_a = np.array(pr.pos, dtype="<f4")
        norm_a = np.array(pr.norm, dtype="<f4")
        uv_a = np.array(pr.uv, dtype="<f4")
        jnt_a = np.array(pr.joints, dtype="<u2")
        wgt_a = np.array(pr.weights, dtype="<f4")
        idx_a = np.array(pr.indices, dtype="<u4")
        total_verts += len(pos_a)
        total_tris += len(idx_a) // 3
        gltf_prims.append({
            "attributes": {
                "POSITION":   add_acc(pos_a, 5126, "VEC3", target=34962, with_minmax=True),
                "NORMAL":     add_acc(norm_a, 5126, "VEC3", target=34962),
                "TEXCOORD_0": add_acc(uv_a, 5126, "VEC2", target=34962),
                "JOINTS_0":   add_acc(jnt_a, 5123, "VEC4", target=34962),
                "WEIGHTS_0":  add_acc(wgt_a, 5126, "VEC4", target=34962),
            },
            "indices": add_acc(idx_a, 5125, "SCALAR", target=34963),
            "material": pr.mat_idx,
        })

    nodes = [{"name": "NarutoMesh", "mesh": 0, "skin": 0, "children": [1]}]
    for bi, (bname, _, loc) in enumerate(BONES):
        children = [ci + 1 for ci, (_, p, _) in enumerate(BONES) if p == bi]
        nd = {"name": bname, "translation": [float(loc[0]), float(loc[1]), float(loc[2])]}
        if children:
            nd["children"] = children
        nodes.append(nd)

    gltf_anims = []
    for aname, times, channels in anims:
        t_acc = add_acc(np.array(times, dtype="<f4"), 5126, "SCALAR", with_minmax=True)
        samplers, g_chans = [], []
        for (bi, prop), vals in channels.items():
            v_acc = add_acc(np.array(vals, dtype="<f4"), 5126, "VEC4" if prop == "rotation" else "VEC3")
            s_idx = len(samplers)
            samplers.append({"input": t_acc, "interpolation": "LINEAR", "output": v_acc})
            g_chans.append({"sampler": s_idx, "target": {"node": bi + 1, "path": prop}})
        gltf_anims.append({"name": aname, "samplers": samplers, "channels": g_chans})

    materials = [
        {"name": "NarutoFaceSkin",     "pbrMetallicRoughness": {"baseColorTexture": {"index": 0}, "metallicFactor": 0.0, "roughnessFactor": 0.85}},
        {"name": "NarutoHair",         "pbrMetallicRoughness": {"baseColorTexture": {"index": 4}, "metallicFactor": 0.0, "roughnessFactor": 0.62}},
        {"name": "NarutoPlateMetal",   "pbrMetallicRoughness": {"baseColorTexture": {"index": 1}, "metallicFactor": 0.75, "roughnessFactor": 0.28}},
        {"name": "NarutoWhiteCloak",   "pbrMetallicRoughness": {"baseColorTexture": {"index": 2}, "metallicFactor": 0.0, "roughnessFactor": 0.86}},
        {"name": "NarutoCloakLining",  "pbrMetallicRoughness": {"baseColorFactor": [0.22, 0.23, 0.27, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.92}},
        {"name": "NarutoBlackJacket",  "pbrMetallicRoughness": {"baseColorTexture": {"index": 3}, "metallicFactor": 0.0, "roughnessFactor": 0.84}},
        {"name": "NarutoBlackPants",   "pbrMetallicRoughness": {"baseColorTexture": {"index": 5}, "metallicFactor": 0.0, "roughnessFactor": 0.86}},
        {"name": "NarutoCrimsonCord",  "pbrMetallicRoughness": {"baseColorFactor": [0.76, 0.14, 0.20, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.78}},
        {"name": "NarutoBandageWhite", "pbrMetallicRoughness": {"baseColorTexture": {"index": 6}, "metallicFactor": 0.0, "roughnessFactor": 0.88}},
    ]

    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)

    gltf = {
        "asset": {"version": "2.0", "generator": "GameMuseNarutoGLB/2.0"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": nodes,
        "meshes": [{"name": "HokageNaruto", "primitives": gltf_prims}],
        "skins": [{"name": "NarutoRig", "inverseBindMatrices": ibm_acc, "skeleton": 1, "joints": [i + 1 for i in range(len(BONES))]}],
        "animations": gltf_anims,
        "materials": materials,
        "textures": [{"sampler": 0, "source": i} for i in range(7)],
        "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}],
        "images": [
            {"bufferView": bv_face,    "mimeType": "image/png", "name": "NarutoFaceTex"},
            {"bufferView": bv_plate,   "mimeType": "image/png", "name": "NarutoPlateTex"},
            {"bufferView": bv_cloak,   "mimeType": "image/png", "name": "NarutoCloakTex"},
            {"bufferView": bv_jacket,  "mimeType": "image/png", "name": "NarutoJacketTex"},
            {"bufferView": bv_hair,    "mimeType": "image/png", "name": "NarutoHairTex"},
            {"bufferView": bv_pants,   "mimeType": "image/png", "name": "NarutoPantsTex"},
            {"bufferView": bv_bandage, "mimeType": "image/png", "name": "NarutoBandageTex"},
        ],
        "accessors": accessors,
        "bufferViews": buffer_views,
        "buffers": [{"byteLength": len(bin_buf)}],
    }

    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    while len(json_bytes) % 4 != 0:
        json_bytes += b" "

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_buf)
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    with open(out_path, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, total_len))
        f.write(struct.pack("<I4s", len(json_bytes), b"JSON"))
        f.write(json_bytes)
        f.write(struct.pack("<I4s", len(bin_buf), b"BIN\x00"))
        f.write(bin_buf)

    print(f"Generated {out_path}: {os.path.getsize(out_path)/1024:.1f} KB, "
          f"verts={total_verts}, tris={total_tris}, bones={len(BONES)}, anims={[a[0] for a in anims]}")


if __name__ == "__main__":
    export_glb(OUT_GLB)
