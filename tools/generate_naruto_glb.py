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


def make_naruto_face_texture(size: int = 512) -> bytes:
    """Paint Adult Naruto face: tanned peach skin, sharp blue anime eyes, 3 whiskers per cheek."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    u = xx / size
    v = yy / size

    tex = np.zeros((size, size, 4), dtype=np.float32)
    # Shinobi warm peach skin
    tex[..., 0] = 0.96
    tex[..., 1] = 0.78
    tex[..., 2] = 0.65
    tex[..., 3] = 1.0

    def blend(mask, r, g, b, a=1.0):
        m = np.clip(mask * a, 0.0, 1.0)[..., None]
        col = np.array([r, g, b], dtype=np.float32)
        tex[..., :3] = tex[..., :3] * (1.0 - m) + col * m

    # Subtle chin & under-headband forehead shadow
    chin_sh = np.clip((v - 0.75) / 0.25, 0.0, 1.0)
    blend(chin_sh, 0.85, 0.62, 0.52, 0.28)
    fore_sh = np.clip((0.46 - v) / 0.08, 0.0, 1.0) * np.clip((0.26 - np.abs(u - 0.50)) * 8.0, 0.0, 1.0)
    blend(fore_sh, 0.84, 0.62, 0.52, 0.25)

    # Sharp blue anime eyes (Adult Naruto look: slightly narrower, confident gaze)
    for side, cx in ((-1.0, 0.405), (1.0, 0.595)):
        cy = 0.545
        ex = (u - cx) / 0.048
        ey = (v - cy) / 0.040

        # Slightly angular almond sclera
        sclera_r = np.sqrt(ex ** 2 + (ey * (1.0 + 0.15 * side * ex)) ** 2)
        sclera_m = np.clip((1.0 - sclera_r) * 14.0, 0.0, 1.0)
        blend(sclera_m, 0.99, 0.99, 1.00, 1.0)
        sclera_top = sclera_m * np.clip(-ey * 2.2, 0.0, 1.0)
        blend(sclera_top, 0.78, 0.82, 0.90, 0.50)

        # Bright sky/cobalt blue iris
        ix = (u - (cx - side * 0.002)) / 0.029
        iy = (v - (cy + 0.002)) / 0.033
        iris_r = np.sqrt(ix ** 2 + iy ** 2)
        iris_m = np.clip((1.0 - iris_r) * 14.0, 0.0, 1.0) * sclera_m
        grad_y = np.clip((iy + 0.8) / 1.6, 0.0, 1.0)
        ir_r = 0.08 + 0.20 * grad_y
        ir_g = 0.34 + 0.38 * grad_y
        ir_b = 0.74 + 0.24 * grad_y
        tex[..., 0] = tex[..., 0] * (1.0 - iris_m) + ir_r * iris_m
        tex[..., 1] = tex[..., 1] * (1.0 - iris_m) + ir_g * iris_m
        tex[..., 2] = tex[..., 2] * (1.0 - iris_m) + ir_b * iris_m

        # Dark pupil
        pup_r = np.sqrt((ix / 0.42) ** 2 + (iy / 0.42) ** 2)
        blend(np.clip((1.0 - pup_r) * 12.0, 0.0, 1.0) * iris_m, 0.07, 0.10, 0.18, 0.96)

        # Crisp slanted upper eyelash
        arch_y = cy - 0.036 + 0.014 * (ex ** 2) + side * 0.006 * ex
        lash_m = np.clip(1.0 - np.abs(v - arch_y) / 0.0085, 0.0, 1.0) * np.clip((1.15 - np.abs(ex)) * 8.0, 0.0, 1.0)
        blend(lash_m, 0.10, 0.09, 0.12, 1.0)

        # Eye catchlights
        c1 = np.sqrt(((u - (cx - 0.011)) / 0.009) ** 2 + ((v - (cy - 0.012)) / 0.010) ** 2)
        c2 = np.sqrt(((u - (cx + 0.010)) / 0.005) ** 2 + ((v - (cy + 0.014)) / 0.006) ** 2)
        blend(np.clip((1.0 - c1) * 10.0, 0.0, 1.0), 1.0, 1.0, 1.0, 0.98)
        blend(np.clip((1.0 - c2) * 10.0, 0.0, 1.0), 1.0, 1.0, 1.0, 0.90)

        # Blonde-gold determined eyebrows tilted slightly inward
        brow_y = cy - 0.068 + side * 0.012 * ex + 0.008 * (ex ** 2)
        brow_m = np.clip(1.0 - np.abs(v - brow_y) / 0.006, 0.0, 1.0) * np.clip((0.95 - np.abs(ex)) * 7.0, 0.0, 1.0)
        blend(brow_m, 0.62, 0.48, 0.18, 0.95)

    # Signature 3 whisker marks on each cheek!
    for side in (-1.0, 1.0):
        for idx, (vy, ang) in enumerate(((0.618, 0.10), (0.650, 0.02), (0.682, -0.08))):
            cx0 = 0.50 + side * 0.135
            dx = (u - cx0) * side
            dy = (v - vy) - side * (u - cx0) * ang
            w_len = 0.044 if idx == 1 else 0.038
            line_m = np.clip(1.0 - np.abs(dy) / 0.0042, 0.0, 1.0) * np.clip((w_len - np.abs(dx)) * 65.0, 0.0, 1.0)
            blend(line_m, 0.28, 0.18, 0.14, 0.95)

    # Nose shadow + calm confident grin
    nose_m = np.clip(1.0 - np.sqrt(((u - 0.50) / 0.008) ** 2 + ((v - 0.630) / 0.012) ** 2), 0.0, 1.0)
    blend(nose_m, 0.72, 0.50, 0.40, 0.55)
    mouth_y = 0.715 - 0.007 * ((u - 0.50) / 0.042) ** 2
    mouth_m = np.clip(1.0 - np.abs(v - mouth_y) / 0.0038, 0.0, 1.0) * np.clip((0.042 - np.abs(u - 0.50)) * 70.0, 0.0, 1.0)
    blend(mouth_m, 0.36, 0.20, 0.18, 0.90)

    return encode_png_rgba(np.clip(tex * 255.0, 0, 255).astype(np.uint8))


def make_plate_texture(size: int = 256) -> bytes:
    """Metallic silver Konoha forehead protector plate with engraved Leaf spiral & rivets."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    u = xx / size
    v = yy / size
    tex = np.zeros((size, size, 4), dtype=np.float32)

    # Brushed steel gradient
    sheen = 0.76 + 0.10 * np.sin((u + v * 0.4) * math.pi)
    tex[..., 0] = sheen * 0.95
    tex[..., 1] = sheen * 0.98
    tex[..., 2] = sheen * 1.04
    tex[..., 3] = 1.0

    def blend(mask, r, g, b, a=1.0):
        m = np.clip(mask * a, 0.0, 1.0)[..., None]
        tex[..., :3] = tex[..., :3] * (1.0 - m) + np.array([r, g, b], dtype=np.float32) * m

    # Dark engraved border frame
    edge = np.maximum(np.clip((0.08 - v) * 40.0, 0.0, 1.0), np.clip((v - 0.92) * 40.0, 0.0, 1.0))
    blend(edge, 0.28, 0.30, 0.35, 0.75)

    # Konoha Spiral + Leaf tail
    dx = (u - 0.50) * 1.5
    dy = v - 0.52
    rr = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx)
    # Archimedean spiral in center
    spiral_m = np.zeros_like(rr)
    for k in range(3):
        target_r = 0.045 + ((ang + math.pi) / (2.0 * math.pi) + k) * 0.085
        d_sp = np.abs(rr - target_r)
        spiral_m = np.maximum(spiral_m, np.clip(1.0 - d_sp / 0.018, 0.0, 1.0))
    spiral_m *= np.clip((0.26 - rr) * 20.0, 0.0, 1.0)
    # Leaf outer triangle tip pointing right & tail curving bottom-left
    tip_m = np.clip(1.0 - np.abs(dy + (dx - 0.22) * 0.55) / 0.022, 0.0, 1.0) * np.clip((dx - 0.16) * 15.0, 0.0, 1.0) * np.clip((0.36 - dx) * 15.0, 0.0, 1.0)
    tail_m = np.clip(1.0 - np.abs((dx + 0.18) * 0.9 + (dy - 0.16)) / 0.022, 0.0, 1.0) * np.clip((0.28 - rr) * 12.0, 0.0, 1.0) * np.clip((dy - 0.10) * 15.0, 0.0, 1.0)
    blend(np.maximum(spiral_m, np.maximum(tip_m, tail_m)), 0.12, 0.14, 0.18, 0.96)

    # 3 metallic rivets on left & right ends
    for rx in (0.14, 0.86):
        for ry in (0.24, 0.50, 0.76):
            rd = np.sqrt(((u - rx) * 1.6) ** 2 + (v - ry) ** 2)
            blend(np.clip((0.045 - rd) * 35.0, 0.0, 1.0), 0.35, 0.38, 0.44, 0.95)
            blend(np.clip((0.028 - rd) * 35.0, 0.0, 1.0), 0.90, 0.93, 0.98, 0.95)

    return encode_png_rgba(np.clip(tex * 255.0, 0, 255).astype(np.uint8))


def make_cloak_texture(size: int = 512) -> bytes:
    """White Hokage cloak with sharp jagged crimson flame hem + back vertical kanji motif."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    u = xx / size  # 0..1 wraps right-front -> back -> left-front (center u=0.5 is back!)
    v = yy / size  # 0 (collar) -> 1 (bottom hem)

    tex = np.zeros((size, size, 4), dtype=np.float32)
    # Crisp Hokage off-white cloth
    tex[..., 0] = 0.94
    tex[..., 1] = 0.93
    tex[..., 2] = 0.90
    tex[..., 3] = 1.0

    # Jagged crimson flame silhouette along the bottom hem (v ~ 0.68..1.0)
    ang = u * math.tau * 7.0
    flame_h = (
        0.78
        - 0.075 * np.abs(np.sin(ang))
        - 0.055 * np.sin(ang * 2.0 + 0.9)
        - 0.030 * np.cos(ang * 3.0 - 0.4)
    )
    # Sway flame tongues slightly without detaching isolated flecks above the hem
    sway = 0.014 * np.sin((v - 0.75) * 18.0 + u * 12.0)
    flame_mask = np.clip((v - (flame_h + sway)) * 60.0, 0.0, 1.0) * np.clip((v - 0.61) * 40.0, 0.0, 1.0)
    # Rich crimson-red Hokage flames
    red_r = 0.72 - 0.10 * np.clip((v - 0.80) / 0.20, 0.0, 1.0)
    red_g = 0.11
    red_b = 0.19
    tex[..., 0] = tex[..., 0] * (1.0 - flame_mask) + red_r * flame_mask
    tex[..., 1] = tex[..., 1] * (1.0 - flame_mask) + red_g * flame_mask
    tex[..., 2] = tex[..., 2] * (1.0 - flame_mask) + red_b * flame_mask

    # Bold red vertical calligraphy motif down center back (u ~ 0.47..0.53, v ~ 0.18..0.62)
    kanji_col = np.clip((0.020 - np.abs(u - 0.50)) * 90.0, 0.0, 1.0)
    strokes = np.zeros_like(u)
    for kv in (0.21, 0.28, 0.36, 0.44, 0.52, 0.59):
        bar = np.clip(1.0 - np.abs(v - kv) / 0.012, 0.0, 1.0) * np.clip((0.032 - np.abs(u - 0.50)) * 75.0, 0.0, 1.0)
        strokes = np.maximum(strokes, bar)
    spine_bar = kanji_col * np.clip((v - 0.19) * 40.0, 0.0, 1.0) * np.clip((0.61 - v) * 40.0, 0.0, 1.0)
    kanji_m = np.maximum(strokes, spine_bar)
    tex[..., 0] = tex[..., 0] * (1.0 - kanji_m) + 0.74 * kanji_m
    tex[..., 1] = tex[..., 1] * (1.0 - kanji_m) + 0.12 * kanji_m
    tex[..., 2] = tex[..., 2] * (1.0 - kanji_m) + 0.18 * kanji_m

    return encode_png_rgba(np.clip(tex * 255.0, 0, 255).astype(np.uint8))


def make_jacket_texture(size: int = 256) -> bytes:
    """Black high-collar shinobi jacket with bright orange vertical center zipper."""
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32)
    u = xx / size
    v = yy / size
    tex = np.zeros((size, size, 4), dtype=np.float32)
    tex[..., 0] = 0.14
    tex[..., 1] = 0.14
    tex[..., 2] = 0.17
    tex[..., 3] = 1.0

    # Front center is u = 0.50 -> bright orange zipper + fine tooth notches
    zip_m = np.clip((0.022 - np.abs(u - 0.50)) * 90.0, 0.0, 1.0)
    teeth = 0.78 + 0.22 * np.sin(v * 240.0)
    tex[..., 0] = tex[..., 0] * (1.0 - zip_m) + (0.94 * teeth) * zip_m
    tex[..., 1] = tex[..., 1] * (1.0 - zip_m) + (0.44 * teeth) * zip_m
    tex[..., 2] = tex[..., 2] * (1.0 - zip_m) + (0.14 * teeth) * zip_m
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

    def add_spike(self, base_c, tip_c, r_base, bone_name, sides=5):
        """Sculpted pointed anime hair spike attached rigidly to a bone."""
        bi = BONE_IDX[bone_name]
        axis = np.array(tip_c, dtype=np.float32) - np.array(base_c, dtype=np.float32)
        ln = np.linalg.norm(axis) + 1e-6
        d = axis / ln
        ref = np.array([0.0, 0.0, 1.0]) if abs(d[2]) < 0.85 else np.array([1.0, 0.0, 0.0])
        b1 = np.cross(d, ref); b1 /= (np.linalg.norm(b1) + 1e-6)
        b2 = np.cross(d, b1)
        bc = np.array(base_c, dtype=np.float32)
        tc = np.array(tip_c, dtype=np.float32)
        mid_c = bc * 0.45 + tc * 0.55

        def spike_pt(ut, vt):
            th = ut * math.tau
            if vt < 0.55:
                s = vt / 0.55
                c = bc * (1.0 - s) + mid_c * s
                r = r_base * (1.0 - 0.35 * s)
            else:
                s = (vt - 0.55) / 0.45
                c = mid_c * (1.0 - s) + tc * s
                r = r_base * 0.65 * max(0.02, 1.0 - s)
            rad = b1 * math.cos(th) + b2 * math.sin(th)
            p = c + rad * r
            n = rad + d * 0.35
            return p, n, (ut, vt)
        self.add_grid(5, sides + 1, spike_pt, lambda p, u, v: ((bi, 0, 0, 0), (1, 0, 0, 0)))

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

    # 1. Adult Anime Head (sharper jaw/chin than chibi, centered y=1.56)
    def head_pt(ut, vt):
        phi = vt * math.pi
        theta = (ut - 0.5) * math.tau
        rx, ry, rz = 0.118, 0.132, 0.120
        jaw_taper = 1.0 - 0.24 * smoothstep(0.62, 0.98, vt)
        chin_fwd = 0.015 * smoothstep(0.60, 0.90, vt) * max(0.0, math.cos(theta))
        sx = math.sin(phi) * math.sin(theta) * rx * jaw_taper
        sy = math.cos(phi) * ry
        sz = math.sin(phi) * math.cos(theta) * rz * jaw_taper + chin_fwd
        p = (sx, 1.565 + sy, sz + 0.008)
        n = (sx / (rx*rx), sy / (ry*ry), sz / (rz*rz))
        u_tex = max(0.02, min(0.98, (ut - 0.25) * 2.0)) if 0.25 <= ut <= 0.75 else 0.04
        return p, n, (u_tex, vt)
    p_face.add_grid(20, 28, head_pt, lambda p, u, v: ((BONE_IDX["head"], 0, 0, 0), (1, 0, 0, 0)))

    # Neck
    def neck_pt(ut, vt):
        th = (ut - 0.5) * math.tau
        r = 0.046 + 0.008 * vt
        return (math.sin(th)*r, 1.46 - vt * 0.14, math.cos(th)*r), (math.sin(th), 0.0, math.cos(th)), (0.05, 0.1)
    p_face.add_grid(5, 12, neck_pt, lambda p, u, v: ((BONE_IDX["head"], BONE_IDX["neck"], 0, 0), (1.0-v, v, 0, 0)))

    # Ears
    for s in (-1.0, 1.0):
        def ear_pt(ut, vt, side=s):
            phi = vt * math.pi
            th = (ut - 0.5) * math.tau
            px = side * (0.112 + 0.014 * math.sin(phi) * math.sin(th))
            py = 1.545 + 0.024 * math.cos(phi)
            pz = 0.00 + 0.016 * math.sin(phi) * math.cos(th)
            return (px, py, pz), (side*math.sin(phi)*math.sin(th), math.cos(phi), math.sin(phi)*math.cos(th)), (0.05, 0.1)
        p_face.add_grid(6, 8, ear_pt, lambda p, u, v: ((BONE_IDX["head"], 0, 0, 0), (1, 0, 0, 0)))

    # 2. Konoha Headband (black cloth wrap + curved metallic Leaf plate + trailing ribbons)
    def hband_pt(ut, vt):
        th = (ut - 0.5) * math.tau
        rx, rz = 0.123, 0.126
        y = 1.635 - vt * 0.046
        return (math.sin(th)*rx, y, math.cos(th)*rz + 0.008), (math.sin(th), 0.0, math.cos(th)), (ut, vt)
    p_pants.add_grid(4, 24, hband_pt, lambda p, u, v: ((BONE_IDX["head"], 0, 0, 0), (1, 0, 0, 0)))

    # Silver Leaf Plate curved cleanly across front of headband (th in -0.58 .. +0.58)
    def plate_pt(ut, vt):
        th = (ut - 0.5) * 1.12
        r_x, r_z = 0.127, 0.130
        y = 1.632 - vt * 0.040
        return (math.sin(th)*r_x, y, math.cos(th)*r_z + 0.009), (math.sin(th), 0.0, math.cos(th)), (ut, vt)
    p_plate.add_grid(4, 10, plate_pt, lambda p, u, v: ((BONE_IDX["head"], 0, 0, 0), (1, 0, 0, 0)))

    # Trailing black headband ribbons behind head
    for s, bname in ((1.0, "band_tail_l"), (-1.0, "band_tail_r")):
        def ribbon_pt(ut, vt, side=s):
            x = side * (0.015 + vt * 0.045) + (ut - 0.5) * 0.026
            y = 1.61 - vt * 0.14
            z = -0.118 - vt * 0.09
            return (x, y, z), (0.0, 0.3, -1.0), (ut, vt)
        p_pants.add_grid(5, 3, ribbon_pt, lambda p, u, v, bn=bname: ((BONE_IDX["head"], BONE_IDX[bn], 0, 0), (1.0-v, v, 0, 0)))

    # 3. Short Spiky Golden-Blonde Hair (cap + 20 sculpted spiky tufts)
    def hair_base_pt(ut, vt):
        th = (ut - 0.5) * math.tau
        # Covers crown & back of head above headband, dipping cleanly at back nape
        back_dip = max(0.0, -math.cos(th)) * 0.075
        phi = vt * (0.52 * math.pi + back_dip * 2.2)
        rx, ry, rz = 0.124, 0.132, 0.126
        p = (math.sin(phi)*math.sin(th)*rx, 1.585 + math.cos(phi)*ry, math.sin(phi)*math.cos(th)*rz + 0.004)
        n = (math.sin(phi)*math.sin(th), math.cos(phi), math.sin(phi)*math.cos(th))
        return p, n, (ut, vt)
    p_hair.add_grid(9, 24, hair_base_pt, lambda p, u, v: ((BONE_IDX["head"], 0, 0, 0), (1, 0, 0, 0)))

    # Crown & halo spikes (matching Adult Naruto's iconic short spiky sunburst hair!)
    crown_spikes = [
        # Top sunburst ring
        ((0.00, 1.68, 0.02),  (0.00, 1.79, 0.01),  0.046),
        ((0.05, 1.66, 0.03),  (0.11, 1.76, 0.05),  0.042),
        ((-0.05, 1.66, 0.03), (-0.11, 1.76, 0.05), 0.042),
        ((0.08, 1.64, -0.02), (0.16, 1.73, -0.04), 0.042),
        ((-0.08, 1.64, -0.02),(-0.16, 1.73, -0.04),0.042),
        ((0.00, 1.65, -0.05), (0.00, 1.75, -0.11), 0.045),
        ((0.06, 1.62, -0.07), (0.12, 1.68, -0.15), 0.040),
        ((-0.06, 1.62, -0.07),(-0.12, 1.68, -0.15),0.040),
        # Lower side & back spikes
        ((0.10, 1.60, 0.02),  (0.165, 1.63, 0.03), 0.036),
        ((-0.10, 1.60, 0.02), (-0.165, 1.63, 0.03),0.036),
        ((0.09, 1.56, -0.06), (0.145, 1.55, -0.12),0.036),
        ((-0.09, 1.56, -0.06),(-0.145, 1.55, -0.12),0.036),
        ((0.00, 1.56, -0.09), (0.00, 1.54, -0.165),0.040),
        ((0.05, 1.51, -0.09), (0.08, 1.47, -0.15), 0.032),
        ((-0.05, 1.51, -0.09),(-0.08, 1.47, -0.15),0.032),
        # Forehead front spiky fringe overlapping top & bottom of headband!
        ((0.00, 1.65, 0.09),  (0.00, 1.585, 0.138), 0.030),
        ((0.045, 1.64, 0.08), (0.075, 1.580, 0.126),0.028),
        ((-0.045, 1.64, 0.08),(-0.075, 1.580, 0.126),0.028),
        ((0.09, 1.61, 0.05),  (0.122, 1.545, 0.090),0.026),
        ((-0.09, 1.61, 0.05), (-0.122, 1.545, 0.090),0.026),
    ]
    for bc, tc, rb in crown_spikes:
        p_hair.add_spike(bc, tc, rb, "head", sides=5)

    # 4. Black High-Collar Jacket + Orange Zipper (y = 1.43 down to 0.78)
    def jacket_pt(ut, vt):
        th = (ut - 0.5) * math.tau
        y = 1.42 - vt * 0.65
        if vt < 0.18:
            # High stand-up black jacket collar around neck
            rx, rz = 0.072, 0.070
        elif vt < 0.65:
            s = (vt - 0.18) / 0.47
            rx = 0.155 - 0.025 * s
            rz = 0.098 - 0.014 * s
        else:
            s = (vt - 0.65) / 0.35
            rx = 0.130 + 0.024 * s
            rz = 0.084 + 0.018 * s
        # Keep UV u=0.50 centered on +Z front zipper!
        return (math.sin(th)*rx, y, math.cos(th)*rz), (math.sin(th)*rz, 0.0, math.cos(th)*rx), (ut, vt)

    def jacket_skin(p, u, vt):
        if vt < 0.35:
            return (BONE_IDX["chest"], BONE_IDX["spine"], 0, 0), (0.85, 0.15, 0, 0)
        elif vt < 0.75:
            t = (vt - 0.35) / 0.40
            return (BONE_IDX["spine"], BONE_IDX["hips"], 0, 0), (1.0 - t, t, 0, 0)
        return (BONE_IDX["hips"], 0, 0, 0), (1, 0, 0, 0)

    p_jacket.add_grid(16, 26, jacket_pt, jacket_skin)

    # 5. Seamless 1-Piece Continuous Flexible Hokage Cloak (No side slits; smooth multi-bone cloth weights!)
    def cloak_pt(ut, vt, radial_off=0.0):
        # Smooth continuous V-opening transition from collar (-0.34..+0.34) to lapel (-0.20..+0.20)
        t_open = min(1.0, max(0.0, (vt - 0.12) / 0.14))
        t_open = t_open * t_open * (3.0 - 2.0 * t_open)
        edge_a = 0.34 - 0.14 * t_open
        th = -edge_a - ut * (math.tau - 2.0 * edge_a)
        if vt < 0.16:
            s = vt / 0.16
            y = 1.50 - s * 0.11
            rx = 0.150 - 0.005 * s + radial_off
            rz = 0.126 - 0.004 * s + radial_off
        elif vt < 0.30:
            s = (vt - 0.16) / 0.14
            sm = math.sin(s * math.pi * 0.5)
            # High curved shoulder yoke that drapes cleanly above deltoid & arms
            y = 1.39 - 0.11 * (s ** 1.8)
            rx = 0.145 + 0.165 * sm + radial_off
            rz = 0.122 + 0.083 * sm + radial_off
        else:
            s = (vt - 0.30) / 0.70
            y = 1.28 - s * 0.72
            rx = 0.310 + 0.090 * s + radial_off
            rz = 0.205 + 0.065 * s + radial_off
        x = math.sin(th) * rx
        z = math.cos(th) * rz - 0.020
        n = (math.sin(th) * rz, 0.18 if vt >= 0.16 else 0.0, math.cos(th) * rx)
        return (x, y, z), n, (ut, vt)

    def cloak_skin(p, ut, vt):
        # Smooth continuous cosine weights across Back, Left, and Right cloak chains (zero hard seams!)
        th = -0.20 - ut * (math.tau - 0.40)
        # sin(th) is +1 on Left (+X), -1 on Right (-X); cos(th) is -1 at Back (-Z)
        sx = math.sin(th)
        cz = math.cos(th)
        w_l = max(0.0, sx) * (0.5 + 0.5 * cz)
        w_r = max(0.0, -sx) * (0.5 + 0.5 * cz)
        w_b = max(0.05, 1.0 - w_l - w_r)
        ws = w_l + w_r + w_b
        w_l /= ws; w_r /= ws; w_b /= ws

        if vt < 0.18:
            return (BONE_IDX["chest"], 0, 0, 0), (1, 0, 0, 0)
        elif vt < 0.58:
            t = (vt - 0.18) / 0.40
            t = t * t * (3.0 - 2.0 * t)
            return (BONE_IDX["chest"], BONE_IDX["cloak_back"], BONE_IDX["cloak_l"], BONE_IDX["cloak_r"]), (1.0 - t, t * w_b, t * w_l, t * w_r)
        else:
            t = (vt - 0.58) / 0.42
            t = t * t * (3.0 - 2.0 * t)
            # Blend smoothly between mid-tier back/sides and lower-hem back/sides
            return (BONE_IDX["cloak_back"], BONE_IDX["cloak_back_low"], BONE_IDX["cloak_l_low"], BONE_IDX["cloak_r_low"]), ((1.0 - t), t * w_b, t * w_l, t * w_r)

    p_cloak.add_grid(34, 44, lambda u, v: cloak_pt(u, v, 0.0), cloak_skin, invert=False)
    p_lining.add_grid(34, 44, lambda u, v: cloak_pt(u, v, -0.028), cloak_skin, invert=True)

    # Crimson cord U-loop clasp & silver rectangular buckles on upper chest
    def cord_pt(ut, vt):
        # U-shape across x in -0.042..+0.042 at y ~ 1.25, z ~ +0.128
        ang = (vt - 0.5) * math.pi  # -pi/2 .. +pi/2
        cx = math.sin(ang) * 0.036
        cy = 1.28 - math.cos(ang) * 0.042
        th = ut * math.tau
        r = 0.009
        return (cx, cy + math.sin(th)*r, 0.125 + math.cos(th)*r), (0.0, math.sin(th), math.cos(th)), (ut, vt)
    p_crimson.add_grid(10, 8, cord_pt, lambda p, u, v: ((BONE_IDX["chest"], 0, 0, 0), (1, 0, 0, 0)))
    p_plate.add_box((0.044, 1.285, 0.116), (0.022, 0.030, 0.016), "chest")
    p_plate.add_box((-0.044, 1.285, 0.116), (0.022, 0.030, 0.016), "chest")

    # 6. Black Shinobi Sleeves & Tan Skin Hands (tucked naturally beneath cloak shoulders)
    for side, b_sh, b_el in ((1.0, "arm_l", "forearm_l"), (-1.0, "arm_r", "forearm_r")):
        sp = BONE_WORLD[BONE_IDX[b_sh]]
        ep = BONE_WORLD[BONE_IDX[b_el]]
        wp = ep + np.array([side * 0.02, -0.23, 0.03], dtype=np.float32)

        def arm_pt(ut, vt, s0=sp, s1=ep, s2=wp):
            th = (ut - 0.5) * math.tau
            if vt < 0.5:
                t = vt / 0.5; c = s0*(1-t) + s1*t; d = s1 - s0; r = 0.041 - 0.004*t
            else:
                t = (vt - 0.5) / 0.5; c = s1*(1-t) + s2*t; d = s2 - s1; r = 0.037 - 0.005*t
            d = d / (np.linalg.norm(d) + 1e-6)
            ref = np.array([0.0, 0.0, 1.0])
            b1 = np.cross(d, ref); b1 /= (np.linalg.norm(b1) + 1e-6)
            b2 = np.cross(b1, d)
            n = b1 * math.cos(th) + b2 * math.sin(th)
            return c + n * r, n, (ut, vt)

        def arm_skin(p, u, vt, k1=b_sh, k2=b_el):
            if vt < 0.4:
                return (BONE_IDX[k1], 0, 0, 0), (1, 0, 0, 0)
            elif vt < 0.6:
                t = (vt - 0.4) / 0.2
                return (BONE_IDX[k1], BONE_IDX[k2], 0, 0), (1-t, t, 0, 0)
            return (BONE_IDX[k2], 0, 0, 0), (1, 0, 0, 0)

        p_pants.add_grid(12, 12, arm_pt, arm_skin)

        def hand_pt(ut, vt, w_pos=wp):
            phi = vt * math.pi
            th = (ut - 0.5) * math.tau
            r = 0.038
            n = (math.sin(phi)*math.sin(th), math.cos(phi), math.sin(phi)*math.cos(th))
            return (w_pos[0]+n[0]*r, w_pos[1]+n[1]*r, w_pos[2]+n[2]*r), n, (0.05, 0.1)
        p_face.add_grid(8, 10, hand_pt, lambda p, u, v, k2=b_el: ((BONE_IDX[k2], 0, 0, 0), (1, 0, 0, 0)))

    # 7. Dark Shinobi Pants + Calf-high Open-toe Sandals + Articulated Ankle/Toes
    for side, b_th, b_sh, b_ft in ((1.0, "thigh_l", "shin_l", "foot_l"), (-1.0, "thigh_r", "shin_r", "foot_r")):
        hx = side * 0.10
        def leg_pt(ut, vt, ox=hx):
            th = (ut - 0.5) * math.tau
            y = 0.84 * (1.0 - vt)
            if vt < 0.54:
                rx, rz, zoff = 0.072 - 0.008*vt, 0.074 - 0.008*vt, 0.0
            elif vt < 0.90:
                rx, rz, zoff = 0.056, 0.058, 0.0
            else:
                rx, rz, zoff = 0.060, 0.088, 0.038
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

        p_pants.add_grid(26, 16, leg_pt, leg_skin)

        # Exposed skin toes weighted cleanly to foot ankle bone!
        def toes_pt(ut, vt, ox=hx):
            phi = vt * math.pi
            th = (ut - 0.5) * math.tau
            n = (math.sin(phi)*math.sin(th), math.cos(phi), math.sin(phi)*math.cos(th))
            return (ox + n[0]*0.044, 0.034 + n[1]*0.022, 0.098 + n[2]*0.034), n, (0.05, 0.1)
        p_face.add_grid(6, 10, toes_pt, lambda p, u, v, t3=b_ft: ((BONE_IDX[t3], 0, 0, 0), (1, 0, 0, 0)))

    # White thigh bandage + kunai pouch on right leg (thigh_r)
    def bandage_pt(ut, vt):
        th = (ut - 0.5) * math.tau
        return (-0.10 + math.sin(th)*0.072, 0.64 - vt*0.10, math.cos(th)*0.074), (math.sin(th), 0, math.cos(th)), (ut, vt)
    p_white.add_grid(4, 14, bandage_pt, lambda p, u, v: ((BONE_IDX["thigh_r"], 0, 0, 0), (1, 0, 0, 0)))
    p_pants.add_box((-0.175, 0.59, -0.01), (0.040, 0.095, 0.055), "thigh_r")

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
            BONE_IDX["arm_r"]:          (-0.14, 0.00, 0.04),
            BONE_IDX["forearm_r"]:      (-0.16, 0.00, 0.04),
            BONE_IDX["cloak_back"]:     ( 0.18, 0.00, 0.04),
            BONE_IDX["cloak_back_low"]: ( 0.06, 0.00, 0.04),
            BONE_IDX["band_tail_l"]:    ( 0.28, 0.00, 0.08),
            BONE_IDX["band_tail_r"]:    ( 0.26, 0.00, -0.08),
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
            BONE_IDX["arm_r"]:          (-0.10, 0.00, 0.04),
            BONE_IDX["forearm_r"]:      (-0.12, 0.00, 0.04),
            BONE_IDX["cloak_back"]:     ( 0.14, 0.00, 0.02),
            BONE_IDX["cloak_back_low"]: ( 0.14, 0.00, 0.05),
            BONE_IDX["band_tail_l"]:    ( 0.24, 0.00, 0.06),
            BONE_IDX["band_tail_r"]:    ( 0.28, 0.00, -0.06),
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
            BONE_IDX["arm_r"]:          ( 0.00, 0.00, -0.04),
            BONE_IDX["forearm_r"]:      (-0.22, 0.00, 0.03),
            BONE_IDX["cloak_back"]:     ( 0.22, 0.00, -0.02),
            BONE_IDX["cloak_back_low"]: ( 0.04, 0.00, -0.04),
            BONE_IDX["band_tail_l"]:    ( 0.30, 0.00, 0.09),
            BONE_IDX["band_tail_r"]:    ( 0.26, 0.00, -0.09),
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
            BONE_IDX["arm_r"]:          ( 0.12, 0.00, 0.04),
            BONE_IDX["forearm_r"]:      (-0.10, 0.00, 0.04),
            BONE_IDX["cloak_back"]:     ( 0.24, 0.00, -0.04),
            BONE_IDX["cloak_back_low"]: ( 0.16, 0.00, -0.02),
            BONE_IDX["band_tail_l"]:    ( 0.34, 0.00, 0.08),
            BONE_IDX["band_tail_r"]:    ( 0.30, 0.00, -0.08),
        }, 0.030),
    ]
    walk_8 = walk_half + [mirror_pose(p) for p in walk_half]
    walk_pose = lambda u: eval_cycle(u, walk_8)

    # 3. Naruto Run Cycle — Richard Williams 4-Pose Run (Contact -> Down -> Push-off -> Airborne Flight)
    run_half = [
        # 0: Contact (Left foot strikes ahead with bent knee absorb; Right foot folded back behind)
        ({
            BONE_IDX["hips"]:           (0.18, -0.14, 0.02),
            BONE_IDX["spine"]:          (0.22,  0.10, 0.00),
            BONE_IDX["chest"]:          (0.18,  0.10, 0.00),
            BONE_IDX["head"]:           (-0.52, -0.07, 0.00),
            BONE_IDX["thigh_l"]:        (-0.68, 0.00, 0.03),
            BONE_IDX["shin_l"]:         ( 0.30, 0.00, 0.00),
            BONE_IDX["foot_l"]:         (-0.08, 0.00, 0.00),
            BONE_IDX["thigh_r"]:        ( 0.56, 0.00, -0.03),
            BONE_IDX["shin_r"]:         ( 0.92, 0.00, 0.00),
            BONE_IDX["foot_r"]:         ( 0.26, 0.00, 0.00),
            BONE_IDX["arm_l"]:          ( 0.86, 0.00, 0.22),
            BONE_IDX["forearm_l"]:      (-0.10, 0.00, 0.04),
            BONE_IDX["arm_r"]:          ( 0.78, 0.00, -0.22),
            BONE_IDX["forearm_r"]:      (-0.10, 0.00, -0.04),
            BONE_IDX["cloak_back"]:     ( 0.22, 0.00, 0.06),
            BONE_IDX["cloak_back_low"]: (-0.08, 0.00, 0.08),
            BONE_IDX["band_tail_l"]:    ( 0.62, 0.00, 0.14),
            BONE_IDX["band_tail_r"]:    ( 0.58, 0.00, -0.14),
        }, -0.038),
        # 1: Down / Squash (Lowest COM: Left absorbs spring compression; Right knee folded tight passing)
        ({
            BONE_IDX["hips"]:           (0.18, -0.06, 0.04),
            BONE_IDX["spine"]:          (0.23,  0.04, 0.00),
            BONE_IDX["chest"]:          (0.19,  0.04, 0.00),
            BONE_IDX["head"]:           (-0.54, -0.03, 0.00),
            BONE_IDX["thigh_l"]:        (-0.22, 0.00, 0.03),
            BONE_IDX["shin_l"]:         ( 0.50, 0.00, 0.00),
            BONE_IDX["foot_l"]:         (-0.22, 0.00, 0.00),
            BONE_IDX["thigh_r"]:        ( 0.08, 0.00, -0.03),
            BONE_IDX["shin_r"]:         ( 1.08, 0.00, 0.00),
            BONE_IDX["foot_r"]:         ( 0.14, 0.00, 0.00),
            BONE_IDX["arm_l"]:          ( 0.82, 0.00, 0.22),
            BONE_IDX["forearm_l"]:      (-0.10, 0.00, 0.04),
            BONE_IDX["arm_r"]:          ( 0.82, 0.00, -0.22),
            BONE_IDX["forearm_r"]:      (-0.10, 0.00, -0.04),
            BONE_IDX["cloak_back"]:     ( 0.16, 0.00, 0.02),
            BONE_IDX["cloak_back_low"]: ( 0.10, 0.00, 0.04),
            BONE_IDX["band_tail_l"]:    ( 0.56, 0.00, 0.12),
            BONE_IDX["band_tail_r"]:    ( 0.64, 0.00, -0.12),
        }, -0.078),
        # 2: Push-Off (Left leg drives body up/forward off toes; Right knee punches forward!)
        ({
            BONE_IDX["hips"]:           (0.18,  0.06, 0.02),
            BONE_IDX["spine"]:          (0.21, -0.05, 0.00),
            BONE_IDX["chest"]:          (0.17, -0.05, 0.00),
            BONE_IDX["head"]:           (-0.50,  0.03, 0.00),
            BONE_IDX["thigh_l"]:        ( 0.50, 0.00, 0.03),
            BONE_IDX["shin_l"]:         ( 0.18, 0.00, 0.00),
            BONE_IDX["foot_l"]:         ( 0.38, 0.00, 0.00),
            BONE_IDX["thigh_r"]:        (-0.62, 0.00, -0.03),
            BONE_IDX["shin_r"]:         ( 0.86, 0.00, 0.00),
            BONE_IDX["foot_r"]:         ( 0.04, 0.00, 0.00),
            BONE_IDX["arm_l"]:          ( 0.78, 0.00, 0.22),
            BONE_IDX["forearm_l"]:      (-0.10, 0.00, 0.04),
            BONE_IDX["arm_r"]:          ( 0.86, 0.00, -0.22),
            BONE_IDX["forearm_r"]:      (-0.10, 0.00, -0.04),
            BONE_IDX["cloak_back"]:     ( 0.30, 0.00, -0.04),
            BONE_IDX["cloak_back_low"]: (-0.04, 0.00, -0.08),
            BONE_IDX["band_tail_l"]:    ( 0.72, 0.00, 0.15),
            BONE_IDX["band_tail_r"]:    ( 0.68, 0.00, -0.15),
        }, 0.012),
        # 3: Airborne Flight (Both feet off ground: Left folding behind, Right reaching forward)
        ({
            BONE_IDX["hips"]:           (0.18,  0.14, 0.00),
            BONE_IDX["spine"]:          (0.22, -0.10, 0.00),
            BONE_IDX["chest"]:          (0.18, -0.10, 0.00),
            BONE_IDX["head"]:           (-0.52,  0.07, 0.00),
            BONE_IDX["thigh_l"]:        ( 0.70, 0.00, 0.03),
            BONE_IDX["shin_l"]:         ( 0.68, 0.00, 0.00),
            BONE_IDX["foot_l"]:         ( 0.34, 0.00, 0.00),
            BONE_IDX["thigh_r"]:        (-0.80, 0.00, -0.03),
            BONE_IDX["shin_r"]:         ( 0.44, 0.00, 0.00),
            BONE_IDX["foot_r"]:         (-0.12, 0.00, 0.00),
            BONE_IDX["arm_l"]:          ( 0.80, 0.00, 0.22),
            BONE_IDX["forearm_l"]:      (-0.10, 0.00, 0.04),
            BONE_IDX["arm_r"]:          ( 0.84, 0.00, -0.22),
            BONE_IDX["forearm_r"]:      (-0.10, 0.00, -0.04),
            BONE_IDX["cloak_back"]:     ( 0.28, 0.00, -0.06),
            BONE_IDX["cloak_back_low"]: ( 0.14, 0.00, -0.05),
            BONE_IDX["band_tail_l"]:    ( 0.68, 0.00, 0.13),
            BONE_IDX["band_tail_r"]:    ( 0.64, 0.00, -0.13),
        }, 0.052),
    ]
    run_8 = run_half + [mirror_pose(p) for p in run_half]
    run_pose = lambda u: eval_cycle(u, run_8)

    # 4. Jump (upward leap: right knee tucked up, left extending back)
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
            BONE_IDX["arm_l"]:          (-0.45 * a, 0.0, 0.35 * a),
            BONE_IDX["forearm_l"]:      (-0.45 * a, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (-0.35 * a, 0.0, -0.35 * a),
            BONE_IDX["forearm_r"]:      (-0.35 * a, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.36 * a, 0.0, 0.0),
            BONE_IDX["cloak_back_low"]: (-0.06 * a, 0.0, 0.0),
            BONE_IDX["band_tail_l"]:    (0.65 * a, 0.0, 0.12),
            BONE_IDX["band_tail_r"]:    (0.65 * a, 0.0, -0.12),
        }, 0.03 * a

    # 5. Dash (Shunshin explosive forward burst)
    def dash_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (0.34 * a, 0.12 * a, 0.0),
            BONE_IDX["spine"]:          (0.28 * a, -0.08 * a, 0.0),
            BONE_IDX["head"]:           (-0.56 * a, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (-0.78 * a, 0.0, 0.0),
            BONE_IDX["shin_l"]:         (0.82 * a, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (0.76 * a, 0.0, 0.0),
            BONE_IDX["shin_r"]:         (0.35 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (1.02 * a, 0.0, 0.24 * a),
            BONE_IDX["arm_r"]:          (1.02 * a, 0.0, -0.24 * a),
            BONE_IDX["cloak_back"]:     (0.45 * a, 0.0, 0.0),
            BONE_IDX["cloak_back_low"]: (-0.12 * a, 0.0, 0.0),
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
            BONE_IDX["arm_r"]:          (-0.25, 0.0, -0.65 - 0.08 * c),
            BONE_IDX["forearm_r"]:      (-0.35, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.52 + 0.10 * s, 0.0, 0.06 * c),
            BONE_IDX["cloak_back_low"]: (0.18 + 0.14 * c, 0.0, 0.06 * s),
            BONE_IDX["band_tail_l"]:    (0.85 + 0.15 * s, 0.0, 0.18),
            BONE_IDX["band_tail_r"]:    (0.85 + 0.15 * c, 0.0, -0.18),
        }, 0.02

    # 7. Land (heroic crouch shock-absorption, left fist bracing near ground)
    def land_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (0.22 * a, -0.18 * a, 0.0),
            BONE_IDX["spine"]:          (0.32 * a,  0.14 * a, 0.0),
            BONE_IDX["chest"]:          (0.22 * a,  0.10 * a, 0.0),
            BONE_IDX["head"]:           (-0.48 * a, -0.06 * a, 0.0),
            BONE_IDX["thigh_l"]:        (-0.98 * a, 0.0, 0.14 * a),
            BONE_IDX["shin_l"]:         (1.22 * a, 0.0, 0.0),
            BONE_IDX["foot_l"]:         (-0.24 * a, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (0.32 * a, 0.0, -0.14 * a),
            BONE_IDX["shin_r"]:         (0.88 * a, 0.0, 0.0),
            BONE_IDX["foot_r"]:         (0.30 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.78 * a, 0.0, 0.18 * a),
            BONE_IDX["forearm_l"]:      (-0.22 * a, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (0.68 * a, 0.0, -0.32 * a),
            BONE_IDX["cloak_back"]:     (0.32 * a, 0.0, 0.0),
            BONE_IDX["cloak_back_low"]: (-0.18 * a, 0.0, 0.0),
        }, -0.26 * a

    # 8. DoubleJump (full 360-deg forward ninja tuck somersault!)
    def double_jump_pose(u):
        tuck = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (u * math.tau, 0.0, 0.0),
            BONE_IDX["spine"]:          (0.28 * tuck, 0.0, 0.0),
            BONE_IDX["chest"]:          (0.22 * tuck, 0.0, 0.0),
            BONE_IDX["head"]:           (0.24 * tuck, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (-1.05 * tuck, 0.0, 0.06),
            BONE_IDX["shin_l"]:         (1.55 * tuck, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (-1.05 * tuck, 0.0, -0.06),
            BONE_IDX["shin_r"]:         (1.55 * tuck, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.65 * tuck, -0.35 * tuck, -0.20 * tuck),
            BONE_IDX["forearm_l"]:      (-0.95 * tuck, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (-0.65 * tuck,  0.35 * tuck,  0.20 * tuck),
            BONE_IDX["forearm_r"]:      (-0.95 * tuck, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.25 * tuck, 0.0, 0.0),
        }, 0.14 * tuck

    # 9. Climb (ninja chakra-foot wall run/climb: alternating arms/legs reaching up wall)
    def climb_pose(u):
        a = u * math.tau
        s, c = math.sin(a), math.cos(a)
        return {
            BONE_IDX["hips"]:           (-0.08, 0.08 * s, 0.0),
            BONE_IDX["spine"]:          (0.10, -0.06 * s, 0.0),
            BONE_IDX["head"]:           (-0.35, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (-0.55 - 0.35 * s, 0.0, 0.08),
            BONE_IDX["shin_l"]:         (0.65 + 0.35 * max(0.0, s), 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (-0.55 + 0.35 * s, 0.0, -0.08),
            BONE_IDX["shin_r"]:         (0.65 + 0.35 * max(0.0, -s), 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-1.15 + 0.45 * s, 0.0, 0.18),
            BONE_IDX["forearm_l"]:      (-0.65 - 0.25 * c, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (-1.15 - 0.45 * s, 0.0, -0.18),
            BONE_IDX["forearm_r"]:      (-0.65 + 0.25 * c, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.26 + 0.08 * math.sin(a * 2.0), 0.0, 0.0),
            BONE_IDX["cloak_back_low"]: (0.12 + 0.08 * math.cos(a * 2.0), 0.0, 0.0),
        }, 0.02 * abs(s)

    # 10. Slide (low shinobi power slide: leaned back, right leg extended ahead, left tucked)
    def slide_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (-0.58 * a, -0.35 * a, 0.08 * a),
            BONE_IDX["spine"]:          (-0.18 * a,  0.22 * a, 0.0),
            BONE_IDX["head"]:           (0.45 * a,  0.12 * a, 0.0),
            BONE_IDX["thigh_r"]:        (-0.98 * a, 0.0, -0.04),
            BONE_IDX["shin_r"]:         (0.14 * a, 0.0, 0.0),
            BONE_IDX["foot_r"]:         (0.30 * a, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (-0.52 * a, 0.0, 0.24 * a),
            BONE_IDX["shin_l"]:         (1.28 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (0.65 * a, 0.0, 0.45 * a),
            BONE_IDX["arm_r"]:          (-0.48 * a, 0.0, -0.45 * a),
            BONE_IDX["forearm_r"]:      (-0.35 * a, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.32 * a, 0.0, 0.0),
        }, -0.38 * a

    # 11. WaterRun (fast agile chakra-foot water skim — lower crouch, fast pumping cadence)
    def water_run_pose(u):
        pose, ty = run_pose(u)
        pose[BONE_IDX["hips"]]  = (0.24, pose[BONE_IDX["hips"]][1] * 1.1, 0.03 * math.sin(u * math.tau))
        pose[BONE_IDX["spine"]] = (0.24, pose[BONE_IDX["spine"]][1], 0.0)
        pose[BONE_IDX["head"]]  = (-0.58, 0.0, 0.0)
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
            BONE_IDX["arm_l"]:          (-0.42 * a, 0.0, 0.42 * a),
            BONE_IDX["forearm_l"]:      (-0.35 * a, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (0.35 * a, 0.0, -0.38 * a),
            BONE_IDX["cloak_back"]:     (-0.12 * a, 0.0, 0.14 * a),
            BONE_IDX["cloak_back_low"]: (-0.18 * a, 0.0, 0.18 * a),
        }, -0.09 * a

    # 13. Turn180 (snappy pivot spin)
    def turn180_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (0.08 * a, u * math.pi, 0.0),
            BONE_IDX["spine"]:          (0.10 * a, 0.25 * a, 0.0),
            BONE_IDX["thigh_l"]:        (-0.32 * a, 0.0, 0.08),
            BONE_IDX["shin_l"]:         (0.45 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.25 * a, 0.0, 0.35 * a),
            BONE_IDX["arm_r"]:          (-0.25 * a, 0.0, -0.35 * a),
            BONE_IDX["cloak_back"]:     (0.28 * a, 0.0, 0.35 * a),
            BONE_IDX["cloak_back_low"]: (0.12 * a, 0.0, 0.45 * a),
        }, -0.04 * a

    # 14. Attack_1 (fast straight right jab punch)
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
            BONE_IDX["arm_r"]:          (-1.45 * a, 0.10 * a, -0.05),
            BONE_IDX["forearm_r"]:      (-0.08, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.45 * a, -0.30 * a, 0.15 * a),
            BONE_IDX["forearm_l"]:      (-1.10 * a, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.32 * a, 0.0, -0.22 * a),
            BONE_IDX["cloak_back_low"]: (-0.08 * a, 0.0, -0.28 * a),
        }, -0.06 * a

    # 15. Attack_2 (spinning left backfist / hook strike)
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
            BONE_IDX["arm_l"]:          (-1.42 * a, -0.15 * a, 0.35 * a),
            BONE_IDX["forearm_l"]:      (-0.15, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (0.32 * a, 0.0, -0.22 * a),
            BONE_IDX["forearm_r"]:      (-0.85 * a, 0.0, 0.0),
            BONE_IDX["cloak_back"]:     (0.36 * a, 0.0, 0.28 * a),
            BONE_IDX["cloak_back_low"]: (0.05 * a, 0.0, 0.34 * a),
        }, -0.07 * a

    # 16. Attack_3 (jumping crescent high kick finisher!)
    def attack3_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:           (-0.26 * a, 0.55 * a, -0.18 * a),
            BONE_IDX["spine"]:          (-0.12 * a, 0.15 * a, 0.0),
            BONE_IDX["head"]:           (0.24 * a, -0.58 * a, 0.0),
            BONE_IDX["thigh_r"]:        (-1.42 * a, 0.0, -0.18 * a),
            BONE_IDX["shin_r"]:         (0.12 * a, 0.0, 0.0),
            BONE_IDX["foot_r"]:         (0.25 * a, 0.0, 0.0),
            BONE_IDX["thigh_l"]:        (0.35 * a, 0.0, 0.10),
            BONE_IDX["shin_l"]:         (0.88 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (-0.55 * a, 0.0, 0.65 * a),
            BONE_IDX["arm_r"]:          (0.52 * a, 0.0, -0.45 * a),
            BONE_IDX["cloak_back"]:     (0.45 * a, 0.0, -0.25 * a),
            BONE_IDX["cloak_back_low"]: (0.18 * a, 0.0, -0.35 * a),
        }, 0.18 * a

    # 17. Rasengan_Charge (two-handed chakra orb focus at right hip)
    def rasengan_charge_pose(u):
        s = math.sin(u * math.tau * 2.0) * 0.04
        return {
            BONE_IDX["hips"]:           (0.14, 0.26, 0.0),
            BONE_IDX["spine"]:          (0.18, -0.12, 0.0),
            BONE_IDX["chest"]:          (0.14, -0.10, 0.0),
            BONE_IDX["head"]:           (-0.34, 0.02, 0.0),
            BONE_IDX["thigh_l"]:        (-0.48, 0.0, 0.14),
            BONE_IDX["shin_l"]:         (0.66, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (0.32, 0.0, -0.14),
            BONE_IDX["shin_r"]:         (0.44, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (-0.78 + s, 0.18, -0.10),
            BONE_IDX["forearm_r"]:      (-1.05, 0.0, 0.15),
            BONE_IDX["arm_l"]:          (-0.88 - s, -0.65, -0.25),
            BONE_IDX["forearm_l"]:      (-0.92, 0.0, -0.12),
            BONE_IDX["cloak_back"]:     (0.28 + s, 0.0, 0.0),
            BONE_IDX["cloak_back_low"]: (0.12 - s, 0.0, 0.0),
        }, -0.11

    # 18. Rasengan_Dash (explosive right-hand thrust straight ahead!)
    def rasengan_dash_pose(u):
        a = min(1.0, math.sin(u * math.pi) * 1.35)
        return {
            BONE_IDX["hips"]:           (0.28 * a,  0.42 * a, 0.0),
            BONE_IDX["spine"]:          (0.22 * a,  0.18 * a, 0.0),
            BONE_IDX["chest"]:          (0.16 * a,  0.18 * a, 0.0),
            BONE_IDX["head"]:           (-0.46 * a, -0.68 * a, 0.0),
            BONE_IDX["thigh_l"]:        (-0.82 * a, 0.0, 0.08),
            BONE_IDX["shin_l"]:         (0.74 * a, 0.0, 0.0),
            BONE_IDX["thigh_r"]:        (0.76 * a, 0.0, -0.08),
            BONE_IDX["shin_r"]:         (0.28 * a, 0.0, 0.0),
            BONE_IDX["arm_r"]:          (-1.48 * a, 0.0, -0.04),
            BONE_IDX["forearm_r"]:      (-0.06, 0.0, 0.0),
            BONE_IDX["arm_l"]:          (0.88 * a, 0.0, 0.34 * a),
            BONE_IDX["cloak_back"]:     (0.46 * a, 0.0, -0.16 * a),
            BONE_IDX["cloak_back_low"]: (-0.08 * a, 0.0, -0.20 * a),
        }, -0.09 * a

    # 19. Throw (quick right-hand kunai whip throw)
    def throw_pose(u):
        # Wind-up first 35%, snap forward at 60%, follow-through 100%
        if u < 0.35:
            t = u / 0.35
            ry = 0.42 * t
            arm_rx = 0.55 * t
            elb = -1.20 * t
        else:
            t = min(1.0, (u - 0.35) / 0.30)
            ry = 0.42 - 0.85 * t
            arm_rx = 0.55 - 2.05 * t
            elb = -1.20 + 1.05 * t
        fade = 1.0 - max(0.0, (u - 0.72) / 0.28)
        return {
            BONE_IDX["hips"]:       (0.08 * fade, -ry * 0.4 * fade, 0.0),
            BONE_IDX["spine"]:      (0.10 * fade,  ry * 0.5 * fade, 0.0),
            BONE_IDX["chest"]:      (0.08 * fade,  ry * 0.5 * fade, 0.0),
            BONE_IDX["head"]:       (-0.14 * fade, -ry * 0.5 * fade, 0.0),
            BONE_IDX["arm_r"]:      (arm_rx * fade, 0.0, -0.18 * fade),
            BONE_IDX["forearm_r"]:  (elb * fade, 0.0, 0.0),
            BONE_IDX["arm_l"]:      (-0.35 * fade, 0.0, 0.28 * fade),
            BONE_IDX["cloak_back"]: (0.24 * fade, 0.0, -0.16 * fade),
        }, -0.03 * fade

    # 20. KageBunshin (Shadow Clone cross hand-seal '+' in front of chest!)
    def bunshin_pose(u):
        a = min(1.0, math.sin(u * math.pi) * 1.45)
        return {
            BONE_IDX["hips"]:       (0.06 * a, 0.0, 0.0),
            BONE_IDX["spine"]:      (0.08 * a, 0.0, 0.0),
            BONE_IDX["head"]:       (-0.12 * a, 0.0, 0.0),
            BONE_IDX["thigh_l"]:    (-0.22 * a, 0.0, 0.08),
            BONE_IDX["shin_l"]:     (0.32 * a, 0.0, 0.0),
            BONE_IDX["thigh_r"]:    (0.18 * a, 0.0, -0.08),
            BONE_IDX["shin_r"]:     (0.24 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:      (-0.92 * a, -0.58 * a, -0.22 * a),
            BONE_IDX["forearm_l"]:  (-1.18 * a, 0.0, 0.0),
            BONE_IDX["arm_r"]:      (-0.92 * a,  0.58 * a,  0.22 * a),
            BONE_IDX["forearm_r"]:  (-1.18 * a, 0.0, 0.0),
            BONE_IDX["cloak_back"]: (0.18 * a, 0.0, 0.0),
        }, -0.05 * a

    # 21. Block (looping X-guard arms crossed in front of face/chest)
    def block_pose(u):
        s = math.sin(u * math.tau) * 0.02
        return {
            BONE_IDX["hips"]:       (0.10, -0.22, 0.0),
            BONE_IDX["spine"]:      (0.14,  0.14, 0.0),
            BONE_IDX["head"]:       (-0.20, 0.06, 0.0),
            BONE_IDX["thigh_l"]:    (-0.38, 0.0, 0.12),
            BONE_IDX["shin_l"]:     (0.52, 0.0, 0.0),
            BONE_IDX["thigh_r"]:    (0.28, 0.0, -0.12),
            BONE_IDX["shin_r"]:     (0.38, 0.0, 0.0),
            BONE_IDX["arm_l"]:      (-1.18 + s, -0.58, -0.24),
            BONE_IDX["forearm_l"]:  (-1.32, 0.0, -0.15),
            BONE_IDX["arm_r"]:      (-1.14 - s,  0.58,  0.24),
            BONE_IDX["forearm_r"]:  (-1.32, 0.0,  0.15),
            BONE_IDX["cloak_back"]: (0.18, 0.0, 0.0),
        }, -0.08

    # 22. Idle_CrossArms (looping Hokage confident crossed-arms stance)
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
            BONE_IDX["arm_l"]:          (-0.82, -0.62, -0.18),
            BONE_IDX["forearm_l"]:      (-1.38, 0.0, -0.10),
            BONE_IDX["arm_r"]:          (-0.78,  0.62,  0.18),
            BONE_IDX["forearm_r"]:      (-1.38, 0.0,  0.10),
            BONE_IDX["cloak_back"]:     (0.10 + 0.04 * s, 0.0, 0.0),
            BONE_IDX["cloak_back_low"]: (0.04 + 0.06 * math.cos(u * math.tau), 0.0, 0.0),
        }, 0.008 * s

    # 23. Idle_LookAround (looping street-scouting glance left & right)
    def idle_look_pose(u):
        a = u * math.tau
        s, c = math.sin(a), math.cos(a)
        pose, ty = idle_pose(u)
        pose[BONE_IDX["head"]]  = (-0.04, 0.42 * s, 0.04 * c)
        pose[BONE_IDX["chest"]] = (0.02, 0.12 * s, 0.0)
        return pose, ty

    # 24. Pose_Hokage (proud thumbs-up / chest-out salute!)
    def hokage_pose(u):
        a = min(1.0, math.sin(u * math.pi) * 1.4)
        return {
            BONE_IDX["hips"]:       (-0.04 * a, -0.14 * a, 0.0),
            BONE_IDX["spine"]:      (-0.06 * a,  0.10 * a, 0.0),
            BONE_IDX["head"]:       (-0.05 * a,  0.06 * a, -0.06 * a),
            BONE_IDX["arm_r"]:      (-1.25 * a,  0.15 * a, -0.18 * a),
            BONE_IDX["forearm_r"]:  (-0.85 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:      (-0.35 * a, -0.35 * a, -0.18 * a),
            BONE_IDX["forearm_l"]:  (-1.05 * a, 0.0, 0.0),
            BONE_IDX["cloak_back"]: (0.20 * a, 0.0, 0.0),
        }, 0.01 * a

    # 25. Wave (friendly raised left hand wave)
    def wave_pose(u):
        a = min(1.0, math.sin(u * math.pi) * 1.5)
        w = math.sin(u * math.tau * 3.0) * 0.28 * a
        return {
            BONE_IDX["head"]:       (-0.04 * a, 0.0, -0.08 * a),
            BONE_IDX["arm_l"]:      (-0.35 * a, 0.0, 2.35 * a),
            BONE_IDX["forearm_l"]:  (-0.35 * a, 0.0, w),
            BONE_IDX["arm_r"]:      (0.05 * a, 0.0, 0.05 * a),
        }, 0.01 * a

    # 26. Hit_Stagger (knockback recoil)
    def hit_pose(u):
        a = math.sin(u * math.pi)
        return {
            BONE_IDX["hips"]:       (-0.22 * a, 0.14 * a, 0.0),
            BONE_IDX["spine"]:      (-0.30 * a, -0.12 * a, 0.0),
            BONE_IDX["head"]:       (-0.38 * a, 0.0, 0.0),
            BONE_IDX["thigh_l"]:    (-0.28 * a, 0.0, 0.08),
            BONE_IDX["shin_l"]:     (0.42 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:      (-0.45 * a, 0.0, 0.55 * a),
            BONE_IDX["arm_r"]:      (-0.45 * a, 0.0, -0.55 * a),
            BONE_IDX["cloak_back"]: (0.40 * a, 0.0, 0.0),
        }, -0.06 * a

    # 27. Knockdown + GetUp (fall to back & kip-up!)
    def knockdown_pose(u):
        a = min(1.0, u * 1.6)
        return {
            BONE_IDX["hips"]:       (-1.45 * a, 0.0, 0.0),
            BONE_IDX["spine"]:      (-0.12 * a, 0.0, 0.0),
            BONE_IDX["head"]:       (0.28 * a, 0.0, 0.0),
            BONE_IDX["thigh_l"]:    (-0.28 * a, 0.0, 0.14),
            BONE_IDX["shin_l"]:     (0.45 * a, 0.0, 0.0),
            BONE_IDX["arm_l"]:      (-0.25 * a, 0.0, 0.85 * a),
            BONE_IDX["arm_r"]:      (-0.25 * a, 0.0, -0.85 * a),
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
    png_face = make_naruto_face_texture(512)
    png_plate = make_plate_texture(256)
    png_cloak = make_cloak_texture(512)
    png_jacket = make_jacket_texture(256)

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
        {"name": "NarutoHair",         "pbrMetallicRoughness": {"baseColorFactor": [0.95, 0.82, 0.34, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.68}},
        {"name": "NarutoPlateMetal",   "pbrMetallicRoughness": {"baseColorTexture": {"index": 1}, "metallicFactor": 0.7, "roughnessFactor": 0.32}},
        {"name": "NarutoWhiteCloak",   "pbrMetallicRoughness": {"baseColorTexture": {"index": 2}, "metallicFactor": 0.0, "roughnessFactor": 0.88}},
        {"name": "NarutoCloakLining",  "pbrMetallicRoughness": {"baseColorFactor": [0.24, 0.25, 0.28, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.90}},
        {"name": "NarutoBlackJacket",  "pbrMetallicRoughness": {"baseColorTexture": {"index": 3}, "metallicFactor": 0.0, "roughnessFactor": 0.86}},
        {"name": "NarutoBlackPants",   "pbrMetallicRoughness": {"baseColorFactor": [0.15, 0.15, 0.18, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.88}},
        {"name": "NarutoCrimsonCord",  "pbrMetallicRoughness": {"baseColorFactor": [0.76, 0.14, 0.20, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.78}},
        {"name": "NarutoBandageWhite", "pbrMetallicRoughness": {"baseColorFactor": [0.92, 0.90, 0.86, 1.0], "metallicFactor": 0.0, "roughnessFactor": 0.90}},
    ]

    while len(bin_buf) % 4 != 0:
        bin_buf.append(0)

    gltf = {
        "asset": {"version": "2.0", "generator": "GameMuseNarutoGLB/1.0"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": nodes,
        "meshes": [{"name": "HokageNaruto", "primitives": gltf_prims}],
        "skins": [{"name": "NarutoRig", "inverseBindMatrices": ibm_acc, "skeleton": 1, "joints": [i + 1 for i in range(len(BONES))]}],
        "animations": gltf_anims,
        "materials": materials,
        "textures": [{"sampler": 0, "source": 0}, {"sampler": 0, "source": 1}, {"sampler": 0, "source": 2}, {"sampler": 0, "source": 3}],
        "samplers": [{"magFilter": 9729, "minFilter": 9987, "wrapS": 33071, "wrapT": 33071}],
        "images": [
            {"bufferView": bv_face,   "mimeType": "image/png", "name": "NarutoFaceTex"},
            {"bufferView": bv_plate,  "mimeType": "image/png", "name": "NarutoPlateTex"},
            {"bufferView": bv_cloak,  "mimeType": "image/png", "name": "NarutoCloakTex"},
            {"bufferView": bv_jacket, "mimeType": "image/png", "name": "NarutoJacketTex"},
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
