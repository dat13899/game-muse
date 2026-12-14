#!/usr/bin/env python3
"""Millbrook hero v12: hand-painted cliff detail + deep layered canopy. sculpted 3D masses in Blender, painted v2 textures on top.
Design space = Godot coords (x right, y up, z toward camera).
Blender vertex = (x, -z, y); glTF export converts back to Godot Y-up."""
import bpy, math, random, os
from mathutils import Vector

rng = random.Random(20261214)
TEX = os.path.expanduser("~/workspace/millbrook-hero/textures_v12")
OUT = os.path.expanduser("~/workspace/millbrook-hero/models/hero12.glb")
os.makedirs(os.path.dirname(OUT), exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)

# ---------------- materials ----------------
def make_mat(name, texfile, rough=1.0, alpha=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = rough
    img = bpy.data.images.load(os.path.join(TEX, texfile))
    node = m.node_tree.nodes.new("ShaderNodeTexImage")
    node.image = img
    vc = m.node_tree.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    mix = m.node_tree.nodes.new("ShaderNodeMixRGB")
    mix.blend_type = 'MULTIPLY'
    mix.inputs["Fac"].default_value = 1.0
    m.node_tree.links.new(node.outputs["Color"], mix.inputs["Color1"])
    m.node_tree.links.new(vc.outputs["Color"], mix.inputs["Color2"])
    m.node_tree.links.new(mix.outputs["Color"], bsdf.inputs["Base Color"])
    nfile = texfile.replace(".png", "_n.png")
    if os.path.exists(os.path.join(TEX, nfile)):
        nimg = bpy.data.images.load(os.path.join(TEX, nfile))
        nimg.colorspace_settings.name = 'Non-Color'
        nnode = m.node_tree.nodes.new("ShaderNodeTexImage"); nnode.image = nimg
        nm = m.node_tree.nodes.new("ShaderNodeNormalMap"); nm.inputs["Strength"].default_value = 0.85
        m.node_tree.links.new(nnode.outputs["Color"], nm.inputs["Color"])
        m.node_tree.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if alpha:
        m.node_tree.links.new(node.outputs["Alpha"], bsdf.inputs["Alpha"])
        m.surface_render_method = 'BLENDED'
    return m

MATS = {}
for name, f in [("ground_mid", "ground_mid.png"), ("ground_bottom", "ground_bottom.png"),
                ("ground_top", "ground_top.png"), ("grass", "grass_tile.png"),
                ("cliff", "cliff.png"), ("cliff1", "cliff1.png"), ("gorge", "gorge.png"),
                ("canopy", "canopy.png"), ("canopy1", "canopy1.png"),
                ("pine", "pine.png"), ("autumn", "autumn.png"), ("bush", "bush.png"),
                ("trunk", "trunk.png"), ("rock", "rock_tex.png"),
                ("water", "water.png"), ("dirt", "dirt_tile.png")]:
    MATS[name] = make_mat(name, f, rough=0.35 if name == "water" else 1.0)
MATS["waterfall"] = make_mat("waterfall", "waterfall.png", rough=0.25, alpha=True)
_wb = MATS["waterfall"].node_tree.nodes["Principled BSDF"]
_wb.inputs["Emission Color"].default_value = (0.72, 0.82, 0.90, 1.0)
_wb.inputs["Emission Strength"].default_value = 0.18

# ---------------- mesh builder ----------------
class Builder:
    def __init__(self):
        self.verts = []; self.faces = []; self.uvs = []
        self.mats = []; self.colors = []; self.smooth = []
    def v(self, p, color=(1, 1, 1)):
        self.verts.append((p[0], -p[2], p[1]))  # godot -> blender
        self.colors.append(color)
        return len(self.verts) - 1
    def face(self, idx, uvs, mat, smooth=True):
        self.faces.append(tuple(idx)); self.uvs.append(uvs); self.mats.append(mat)
        self.smooth.append(smooth)
    def quad(self, a, b, c, d, uvs, mat, smooth=True):  # a-b-c-d around
        self.face([a, b, c], [uvs[0], uvs[1], uvs[2]], mat, smooth)
        self.face([a, c, d], [uvs[0], uvs[2], uvs[3]], mat, smooth)
    def build(self, name):
        me = bpy.data.meshes.new(name)
        me.from_pydata(self.verts, [], self.faces)
        me.update()
        uv = me.uv_layers.new(name="UVMap")
        for poly, fuv, sm in zip(me.polygons, self.uvs, self.smooth):
            poly.use_smooth = sm
            for li, loop_i in enumerate(poly.loop_indices):
                uv.data[loop_i].uv = fuv[li]
        mat_names = []
        for mn in self.mats:
            if mn not in mat_names:
                mat_names.append(mn)
        for mn in mat_names:
            me.materials.append(MATS[mn])
        for poly, mn in zip(me.polygons, self.mats):
            poly.material_index = mat_names.index(mn)
        ca = me.color_attributes.new(name="Col", type='FLOAT_COLOR', domain='POINT')
        for i, c in enumerate(self.colors):
            ca.data[i].color = (c[0], c[1], c[2], 1.0)
        ob = bpy.data.objects.new(name, me)
        bpy.context.collection.objects.link(ob)
        return ob

def noise2(x, z):
    return (math.sin(x * 0.55 + z * 0.8) * 0.6 + math.sin(x * 1.7 - z * 1.1) * 0.4
            + math.sin(x * 3.9 + z * 2.7) * 0.22)

def sstep(a, b, x):
    t = max(0.0, min(1.0, (x - a) / (b - a)))
    return t * t * (3 - 2 * t)

# ---------------- terrain heightfield ----------------
def terrain_h(x, z):
    # tiers with meandering lips
    b_low = 3.0 + 0.55 * math.sin(x * 0.35) + 0.3 * math.sin(x * 0.9 + 1.0)
    b_back = -11.0 + 0.5 * math.sin(x * 0.3 + 2.0) + 0.25 * math.sin(x * 1.1)
    if x < 7.6:
        h = 5.2 * (1 - sstep(b_low - 0.45, b_low + 0.45, z))          # mid -> bottom
        h += 5.2 * (1 - sstep(b_back - 0.45, b_back + 0.45, z))        # top -> mid
    else:
        # right bank: upper grass, drops to foreground right of pool
        h = 5.2 * (1 - sstep(2.2, 3.4, z))
        h += 5.2 * (1 - sstep(b_back - 0.45, b_back + 0.45, z))
    # gorge channel carve
    cx = 10.8 + 0.45 * math.sin(z * 0.32)
    hw = 3.35 + 0.35 * math.sin(z * 0.55 + 1.3)
    d = abs(x - cx) - hw
    bed = 4.85 * (1 - sstep(-1.45, -0.55, z)) + (-0.25) * sstep(-1.45, -0.55, z)
    if z < -10.4:  # channel continues through back cliff (upper fall notch)
        bed = 4.85
    t = sstep(-0.55, 0.75, d)  # 0 inside channel, 1 outside
    h = bed * (1 - t) + h * t
    # sculpt noise: gentle on flats, chunky on cliff bands
    cliffiness = 0.0
    for b in (b_low, b_back):
        cliffiness = max(cliffiness, 1 - min(1.0, abs(z - b) / 1.1))
    cliffiness = max(cliffiness, (1 - min(1.0, abs(d) / 1.2)) * (1 if -12 < z < 13 else 0))
    h += noise2(x, z) * (0.07 + 0.55 * cliffiness)
    h += math.sin(x * 6.3 + z * 4.1) * 0.16 * cliffiness + math.sin(x*2.2)*0.22*cliffiness
    return h, cliffiness

def build_terrain(b):
    x0, x1, z0, z1, step = -23.0, 23.0, -22.0, 18.0, 0.44
    nx = int((x1 - x0) / step) + 1
    nz = int((z1 - z0) / step) + 1
    grid = []
    for j in range(nz):
        row = []
        for i in range(nx):
            x = x0 + i * step; z = z0 + j * step
            h, cl = terrain_h(x, z)
            # vertex color: AO-ish darkening in gorge / cliff foot, warm on top
            shade = 0.80 - 0.46 * cl + 0.10*math.sin(x*0.32+z*0.21+1.3) + 0.06*math.sin(x*0.83-z*0.47)
            if 7.0 < x < 15.0 and h < 5.0:
                shade *= 0.88
            row.append(b.v((x, h, z), (shade, shade * 0.96, shade * 0.87)))
        grid.append(row)
    def uv_for(mat, x, z, h):
        if mat in ("cliff", "gorge"):
            return ((x + z) / 9.0, h / 6.5)
        return (x / 5.4, z / 5.4)
    for j in range(nz - 1):
        for i in range(nx - 1):
            x = x0 + (i + 0.5) * step; z = z0 + (j + 0.5) * step
            h, cl = terrain_h(x, z)
            # slope estimate
            hx, _ = terrain_h(x + step, z); hz, _ = terrain_h(x, z + step)
            slope = max(abs(hx - h), abs(hz - h)) / step
            if slope > 1.15:
                mat = "gorge" if x > 6.8 else "cliff"
            elif z < -11.2:
                mat = "ground_top" if x < 15 else "grass"
            elif x < 7.6 and z < 3.2:
                mat = "ground_mid"
            elif x < 7.6:
                mat = "ground_bottom"
            else:
                mat = "grass"
            corners = [(i, j), (i + 1, j), (i + 1, j + 1), (i, j + 1)]
            idx = [grid[c[1]][c[0]] for c in corners]
            uvs = []
            for ci, cj in corners:
                cx_ = x0 + ci * step; cz_ = z0 + cj * step
                ch, _ = terrain_h(cx_, cz_)
                uvs.append(uv_for(mat, cx_, cz_, ch))
            # winding: viewed from above (+y godot)
            b.quad(idx[0], idx[3], idx[2], idx[1],
                   [uvs[0], uvs[3], uvs[2], uvs[1]], mat)

# ---------------- primitives ----------------
def add_lobe(b, center, radii, mat, tint, seed, squash_bottom=0.0, amp=1.0, squash_top=0.0, rings=7, segs=11):
    """Displaced lobe (lat/long sphere, smooth)."""
    r = random.Random(seed)
    ph = [r.uniform(0, 6.28) for _ in range(3)]
    idx = {}
    for j in range(rings + 1):
        v = j / rings
        phi = v * math.pi
        for i in range(segs):
            u = i / segs
            th = u * math.tau
            d = Vector((math.sin(phi) * math.cos(th), math.cos(phi),
                        math.sin(phi) * math.sin(th)))
            disp = 1 + amp * 0.20 * math.sin(th * 3 + ph[0]) * math.sin(phi * 2.5 + ph[1]) \
                   + amp * 0.06 * math.sin(th * 5 + ph[2]) * math.sin(phi * 4)
            p = Vector(center) + Vector((d.x * radii[0], d.y * radii[1], d.z * radii[2])) * disp
            if squash_bottom and p.y < center[1]:
                p.y = center[1] + (p.y - center[1]) * (1 - squash_bottom)
            if squash_top and p.y > center[1]:
                p.y = center[1] + (p.y - center[1]) * (1 - squash_top)
            light = 0.30 + 0.62 * max(0.0, d.y) ** 1.4 + 0.10 * max(0.0, -d.x)
            warm = max(0.0, d.y) ** 2
            col = (min(1.2, tint[0]*light*(1+0.22*warm)), min(1.15, tint[1]*light*(1+0.08*warm)), min(1.05, tint[2]*light*(1-0.10*warm)))
            idx[(i, j)] = b.v(tuple(p), col)
    for j in range(rings):
        for i in range(segs):
            a = idx[(i, j)]; bb = idx[((i + 1) % segs, j)]
            c = idx[((i + 1) % segs, j + 1)]; d = idx[(i, j + 1)]
            urep = 2.2 if mat in ("rock", "cliff", "gorge") else 3.4
            vrep = 2.0 if mat in ("rock", "cliff", "gorge") else 1.8
            u0, u1 = i / segs * urep, (i + 1) / segs * urep
            v0, v1 = (1 - j / rings) * vrep, (1 - (j + 1) / rings) * vrep
            b.quad(a, d, c, bb, [(u0, v0), (u0, v1), (u1, v1), (u1, v0)], mat)


def add_flat_rock(b, center, radii, mat="rock", tint=(1,1,1), seed=None, yaw=None):
    """Fractured rock: irregular rings -> LARGE flat facets, flat shading,
    per-face tint by orientation (pale top, mid front, deep shadow hollows).
    Not smooth lobes, not small low-poly facets."""
    r = random.Random(seed if seed is not None else rng.randrange(999999))
    cx, cy, cz = center; rx, ry, rz = radii
    yaw = r.uniform(0, math.tau) if yaw is None else yaw
    tilt_x = r.uniform(-0.16, 0.16); tilt_z = r.uniform(-0.20, 0.20)
    # ring levels: (y_frac, radius_frac, n_points)
    levels = [(0.78, 0.48, r.randint(5, 6)), (0.38, 0.95, r.randint(6, 8)),
              (-0.30, 1.0, r.randint(6, 8)), (-0.88, 0.55, r.randint(5, 6))]
    rings = []
    base_ang = r.uniform(0, math.tau)
    for li, (yf, rf, n) in enumerate(levels):
        ring = []
        angs = sorted(base_ang + i / n * math.tau + r.uniform(-0.22, 0.22)
                      for i in range(n))
        for ang in angs:
            # angular radius variation = broken silhouette, a few deep notches
            notch = 0.72 if r.random() < 0.14 else 1.0
            rr = rf * notch * r.uniform(0.78, 1.12)
            lx = math.cos(ang) * rx * rr
            lz = math.sin(ang) * rz * rr
            ly = yf * ry * r.uniform(0.88, 1.08)
            # tilt then yaw
            ly, lz = ly - tilt_x * lz, lz + tilt_x * ly
            lx, ly = lx, ly - tilt_z * lx
            wx = cx + lx * math.cos(yaw) - lz * math.sin(yaw)
            wz = cz + lx * math.sin(yaw) + lz * math.cos(yaw)
            ring.append((wx, cy + ly, wz))
        rings.append(ring)
    apex = (cx + r.uniform(-0.3, 0.3) * rx, cy + ry * r.uniform(0.88, 1.0),
            cz + r.uniform(-0.3, 0.3) * rz)
    base = (cx, cy - ry * 1.05, cz)

    def emit(pts):
        # face normal (godot coords) for tint
        u = Vector(pts[1]) - Vector(pts[0]); v = Vector(pts[2]) - Vector(pts[0])
        n = u.cross(v)
        if n.length < 1e-9:
            return
        n.normalize()
        # ensure outward-ish: compare with direction from center
        fc = sum((Vector(q) for q in pts), Vector()) / len(pts)
        if n.dot(fc - Vector(center)) < 0:
            pts = pts[::-1]; n = -n
        # tint: top pale warm, front(+z) mid, sides darker, down/hollow deep
        light = 0.42 + 0.52 * max(0.0, n.y) + 0.22 * max(0.0, n.z) \
                + 0.10 * max(0.0, -n.x) - 0.30 * max(0.0, -n.y)
        light *= r.uniform(0.88, 1.06)
        col = (min(1.1, tint[0] * light * 1.04), min(1.05, tint[1] * light * 0.98),
               min(1.0, tint[2] * light * 0.90))
        idx = [b.v(q, col) for q in pts]
        uvs = [((q[0] + q[2] * 0.6) / 5.2, q[1] / 5.2) for q in pts]
        if len(pts) == 3:
            b.face(idx, uvs, mat, smooth=False)
        else:
            b.quad(idx[0], idx[1], idx[2], idx[3], uvs, mat, smooth=False)

    # bands between rings (resample by angle-ish index walk)
    for li in range(len(rings) - 1):
        A, B = rings[li], rings[li + 1]
        # walk both rings proportionally
        ia = ib = 0
        # build merged sequence of quads/tris
        steps = max(len(A), len(B)) * 2
        prev_a, prev_b = A[0], B[0]
        for k in range(1, steps + 1):
            na = A[int(k / steps * len(A)) % len(A)]
            nb = B[int(k / steps * len(B)) % len(B)]
            if na is not prev_a and nb is not prev_b:
                emit([prev_a, prev_b, nb, na])
            elif na is not prev_a:
                emit([prev_a, prev_b, na])
            elif nb is not prev_b:
                emit([prev_a, prev_b, nb])
            prev_a, prev_b = na, nb
    for i in range(len(rings[0])):  # top cap
        emit([apex, rings[0][i], rings[0][(i + 1) % len(rings[0])]])
    for i in range(len(rings[-1])):  # bottom cap
        emit([base, rings[-1][(i + 1) % len(rings[-1])], rings[-1][i]])

def add_tube(b, points, r0, r1, mat, tint=(1, 1, 1), segs=9):
    rings = []
    for k, p in enumerate(points):
        t = k / max(1, len(points) - 1)
        rad = r0 * (1 - t) + r1 * t
        # frame: tangent approx
        if k < len(points) - 1:
            tan = Vector(points[k + 1]) - Vector(p)
        else:
            tan = Vector(p) - Vector(points[k - 1])
        tan.normalize()
        side = tan.cross(Vector((0, 0, 1)))
        if side.length < 0.1:
            side = tan.cross(Vector((1, 0, 0)))
        side.normalize()
        up = side.cross(tan)
        ring = []
        for i in range(segs):
            th = i / segs * math.tau
            d = side * math.cos(th) + up * math.sin(th)
            wob = 1 + 0.12 * math.sin(th * 3 + k * 1.7)
            pp = Vector(p) + d * rad * wob
            ring.append(b.v(tuple(pp), tint))
        rings.append(ring)
    for k in range(len(rings) - 1):
        for i in range(segs):
            a = rings[k][i]; bb = rings[k][(i + 1) % segs]
            c = rings[k + 1][(i + 1) % segs]; d = rings[k + 1][i]
            u0, u1 = i / segs * 2, (i + 1) / segs * 2
            b.quad(a, bb, c, d, [(u0, k * 0.7), (u1, k * 0.7),
                                 (u1, (k + 1) * 0.7), (u0, (k + 1) * 0.7)], mat)

def add_broadleaf(b, pos, s, mat="canopy", lean=0.0):
    x, y, z = pos
    bend = rng.uniform(-0.35, 0.35) * s
    top = (x + lean * s + bend, y + 1.5 * s, z + rng.uniform(-.2, .2) * s)
    mid = (x + lean * s * 0.4 + bend * 0.3, y + 0.85 * s, z)
    add_tube(b, [(x, y - 0.35, z), (x + bend * 0.15, y + 0.4 * s, z), mid, top],
             0.21 * s, 0.08 * s, "trunk")
    c = (top[0], top[1] + 0.78 * s, top[2])
    for i in range(5):  # low spreading branches, mostly hidden by skirt
        ang = rng.uniform(0, math.tau)
        end = (c[0] + math.cos(ang) * 1.55 * s, c[1] - 0.55 * s + rng.uniform(0, .6) * s,
               c[2] + math.sin(ang) * 1.1 * s)
        add_tube(b, [top, ((top[0] + end[0]) / 2, (top[1] + end[1]) / 2 + 0.15 * s,
                           (top[2] + end[2]) / 2), end], 0.08 * s, 0.03 * s, "trunk")
    tint = (rng.uniform(.60, .74), rng.uniform(.84, .97), rng.uniform(.58, .72))
    # continuous painted canopy: 4 large soft overlapping lobes = one mass
    add_lobe(b, (c[0]+rng.uniform(-.35,.35)*s, c[1]+rng.uniform(-.15,.3)*s, c[2]), (rng.uniform(1.75,2.25) * s, rng.uniform(1.2,1.55) * s, rng.uniform(1.3,1.7) * s), mat, tint,
             rng.randrange(9999), 0.22, rings=7, segs=11)
    for i in range(9):
        ang = i / 9 * math.tau + rng.uniform(-0.5, 0.5)
        lc = (c[0] + math.cos(ang) * rng.uniform(0.85, 1.65) * s,
              c[1] + rng.uniform(-0.55, 0.35) * s,
              c[2] + math.sin(ang) * rng.uniform(0.7, 1.0) * s)
        lt = tuple(t * rng.uniform(0.88, 1.06) for t in tint)
        add_lobe(b, lc, (rng.uniform(0.95, 1.25) * s, rng.uniform(0.72, 0.95) * s,
                         rng.uniform(0.8, 1.05) * s), mat, lt,
                 rng.randrange(9999), 0.25, rings=6, segs=10)
    # sunk accent clusters: deep inside silhouette, tint close to mass
    for i in range(18):
        ang = rng.uniform(0, math.tau)
        rr = rng.uniform(0.45, 0.88)
        lc = (c[0] + math.cos(ang) * 1.8 * s * rr,
              c[1] + rng.uniform(-0.85, 0.85) * s,
              c[2] + math.sin(ang) * 1.35 * s * rr)
        lr = rng.uniform(0.34, 0.58)
        lt = tuple(t * rng.uniform(0.92, 1.10) for t in tint)
        add_lobe(b, lc, (lr * s, lr * 0.78 * s, lr * 0.85 * s), mat, lt,
                 rng.randrange(9999), 0.18, rings=4, segs=8)

def add_pine(b, pos, s):
    x, y, z = pos
    add_tube(b, [(x, y - 0.3, z), (x + 0.08 * s, y + 1.6 * s, z)], 0.18 * s, 0.09 * s, "trunk")
    tiers = 9
    tint = (0.50, 0.74, 0.56)
    for t in range(tiers):
        f = t / (tiers - 1)
        cy = y + (1.25 + f * 4.65) * s + rng.uniform(-0.08,0.08)*s
        rad = (2.05 - 1.45 * (f ** 0.9)) * s * rng.uniform(0.86, 1.14)
        # scalloped cone tier: lathe with wavy rim, drooping edge
        segs, rings = 14, 4
        idx = {}
        for j in range(rings + 1):
            v = j / rings  # 0 top center-ish -> 1 rim
            for i in range(segs):
                th = i / segs * math.tau
                scallop = 1 + 0.17 * math.sin(th * 5 + t * 2.3) + 0.10 * math.sin(th * 9 + t * 1.7) + 0.05 * math.sin(th*13+t)
                rr = rad * (v ** 0.8) * scallop
                px = x + math.cos(th) * rr + 0.34 * s * math.sin(t * 1.15) + 0.12*s*t
                pz = z + math.sin(th) * rr * 0.88 + 0.18*s*math.cos(t*0.9)
                py = cy + (1 - v) * 0.72 * s - v * v * 0.78 * s \
                     + 0.06 * s * math.sin(th * 6 + t * 2.1)
                light = 0.58 + 0.36 * (1 - v) + 0.12 * max(0, -math.cos(th))
                idx[(i, j)] = b.v((px, py, pz), tuple(c * light for c in tint))
        for j in range(rings):
            for i in range(segs):
                a = idx[(i, j)]; bb = idx[((i + 1) % segs, j)]
                c = idx[((i + 1) % segs, j + 1)]; d = idx[(i, j + 1)]
                u0, u1 = i / segs * 7, (i + 1) / segs * 7
                b.quad(a, d, c, bb, [(u0, 1 - j / rings), (u0, 1 - (j + 1) / rings),
                                     (u1, 1 - (j + 1) / rings), (u1, 1 - j / rings)], "pine")

def add_bush(b, pos, s, mat="bush"):
    tint = (rng.uniform(.66, .78), rng.uniform(.8, .9), rng.uniform(.6, .72))
    for i in range(4):
        lc = (pos[0] + rng.uniform(-.7, .7) * s, pos[1] + rng.uniform(.22, .8) * s,
              pos[2] + rng.uniform(-.5, .5) * s)
        lr = rng.uniform(.48, .78) * s
        add_lobe(b, lc, (lr, lr * .72, lr * .8), mat, tint, rng.randrange(9999), 0.3,
                 rings=4, segs=7)

def add_rock(b, pos, radii, tint=(0.92, 0.88, 0.82)):
    add_flat_rock(b, pos, radii, "rock", tint)

# ---------------- water ----------------
def add_ribbon(b, center_fn, z_from, z_to, y, hw_fn, mat, uv_scale=0.22):
    steps = 26; cols = 8
    grid = []
    for j in range(steps + 1):
        z = z_from + (z_to - z_from) * j / steps
        cx = center_fn(z); hw = hw_fn(z)
        row = []
        for i in range(cols + 1):
            t = i / cols * 2 - 1
            x = cx + t * hw
            yy = y + 0.03 * math.sin(z * 2.1 + t * 3)
            row.append(b.v((x, yy, z), (0.52, 0.64, 0.70)))
        grid.append(row)
    for j in range(steps):
        for i in range(cols):
            a, bb, c, d = grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]
            z = z_from + (z_to - z_from) * j / steps
            u0, u1 = i / cols * 1.6, (i + 1) / cols * 1.6
            b.quad(a, d, c, bb, [(u0, z * uv_scale), (u0, (z + .6) * uv_scale),
                                 (u1, (z + .6) * uv_scale), (u1, z * uv_scale)], mat)

def add_fall(b, cx, width, y_top, y_bot, z_face, z_off=0.0, tint=(1,1,1)):
    cols, rows = 22, 18
    grid = []
    for j in range(rows + 1):
        v = j / rows  # 0 top, 1 bottom
        y = y_top + (y_bot - y_top) * v
        # curl: top tucked back, belly forward, foot forward
        z = z_face - 0.62 * (1 - v) ** 2 + 0.48 * math.sin(v * math.pi) + 0.22 * v ** 3
        row = []
        for i in range(cols + 1):
            t = i / cols * 2 - 1
            x = cx + t * width / 2 * (1 - 0.05*math.sin(v*7+t*2)) + 0.10*math.sin(v*5.3)
            zz = z + 0.42 * (1 - t * t) + 0.04 * math.sin(t * 7 + v * 5)
            row.append(b.v((x, y, zz + z_off), tint))
        grid.append(row)
    for j in range(rows):
        for i in range(cols):
            a, bb, c, d = grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]
            u0, u1 = i / cols, (i + 1) / cols
            v0, v1 = 1 - j / rows, 1 - (j + 1) / rows
            b.quad(a, bb, c, d, [(u0, v0), (u1, v0), (u1, v1), (u0, v1)], "waterfall")

# ---------------- assemble ----------------
b = Builder()
build_terrain(b)

# water: curved stream + pool with wavy banks
add_ribbon(b, lambda z: 10.8 + 0.45 * math.sin(z * 0.32), -11.4, -1.0, 5.30,
           lambda z: 3.05 + 0.3 * math.sin(z * 0.55 + 1.3), "water")
add_ribbon(b, lambda z: 10.9 + 0.5 * math.sin(z * 0.22), -0.9, 16.5, 0.20,
           lambda z: 3.5 + 0.5 * math.sin(z * 0.4) + max(0, z - 6) * 0.06, "water")
add_fall(b, 10.65, 7.7, 5.45, 0.10, -0.85)    # big fall, wider/whiter v12
add_fall(b, 10.65, 6.3, 5.45, 0.12, -0.85, z_off=0.34, tint=(1.06, 1.06, 1.05))
add_fall(b, 10.55, 4.4, 10.5, 5.22, -10.75)   # upper fall
add_fall(b, 10.55, 3.5, 10.5, 5.24, -10.75, z_off=0.30, tint=(1.06, 1.06, 1.05))

# trees (same layout as v2)
for pos, s, mat, lean in [
        ((-15.0, 5.2, -6.5), 1.65, "canopy", 0), ((-11.8, 5.2, -8.6), 1.75, "autumn", 0),
        ((-16.0, 5.2, -2.2), 1.55, "canopy1", 0), ((-12.6, 5.2, -4.6), 1.55, "canopy", 0),
        ((-9.6, 5.2, -8.2), 1.6, "canopy1", 0), ((-16.2, 10.4, -13.5), 1.7, "canopy", 0),
        ((-12.0, 10.4, -14.5), 1.55, "autumn", 0), ((-9.3, 5.2, -1.4), 1.28, "canopy1", 0.22),
        ((-3.9, 5.2, -7.6), 1.18, "canopy", 0), ((-13.6, 0.0, 6.4), 1.45, "canopy", 0),
        ((15.8, 5.2, -6.5), 1.25, "canopy1", 0), ((18.6, 5.2, -3.6), 1.5, "canopy", 0),
        ((16.4, 0.0, 5.5), 1.45, "canopy1", 0), ((17.6, 0.0, 0.5), 1.3, "canopy", 0),
        ((2.5, 10.4, -15.2), 1.35, "canopy1", 0), ((15.5, 10.4, -14.2), 1.5, "canopy", 0),
        ((-19.5, 5.2, -9.5), 1.8, "canopy", 0), ((20.5, 10.4, -14.0), 1.6, "canopy1", 0),
        ((-6.0, 10.4, -15.5), 1.45, "canopy", 0)]:
    add_broadleaf(b, pos, s, mat, lean)
for pos, s in [((1.7, 5.2, -6.4), 1.22), ((-9.2, 0.0, 9.6), 0.78),
               ((6.9, 0.0, 5.1), 1.32), ((17.8, 5.2, -9.8), 1.05),
               ((-6.5, 10.4, -14.8), 1.0), ((5.9, 5.2, -9.8), 0.85)]:
    add_pine(b, pos, s)
for spec in [[-7.2, 5.2, -9.6, 1.1], [4.6, 5.2, -8.8, 1.2], [5.8, 5.2, -5.1, 0.95],
             [-13.8, 5.2, 1.4, 1.25], [15.2, 5.2, -3.2, 1.0],
             [-6.8, 0.0, 6.2, 1.15], [2.8, 0.0, 8.6, 1.3], [5.6, 0.0, 11.2, 1.1],
             [-14.6, 0.0, 11.6, 1.3], [13.8, 0.0, 9.8, 1.0], [16.8, 0.0, 10.5, 1.5],
             [18.2, 5.2, 1.8, 1.3]]:
    add_bush(b, (spec[0], spec[1], spec[2]), spec[3])

# rim rocks/bushes, cliff-foot boulders, stream rocks
for i in range(40):
    x = rng.uniform(-19, 7.2)
    if abs(x + 4.05) < 2.4:
        continue
    z = 3.0 + 0.55 * math.sin(x * 0.35) + 0.3 * math.sin(x * 0.9 + 1)
    if i % 3 == 0:
        add_bush(b, (x, 5.15, z - 0.55), rng.uniform(0.5, 0.9))
    else:
        r = rng.uniform(0.28, 0.6)
        add_rock(b, (x, 5.25, z - 0.35), (r * 1.3, r * 0.7, r))
for i in range(26):
    x = rng.uniform(-19, 19)
    if 7.8 < x < 13.2:
        continue
    z = -11.0 + 0.5 * math.sin(x * 0.3 + 2)
    if i % 3 == 0:
        add_bush(b, (x, 10.35, z - 0.5), rng.uniform(0.55, 0.95))
    else:
        r = rng.uniform(0.3, 0.65)
        add_rock(b, (x, 10.45, z - 0.3), (r * 1.3, r * 0.7, r))
for i in range(16):
    x = rng.uniform(-18, 7)
    if abs(x + 3.6) < 1.0:
        continue
    r = rng.uniform(0.5, 1.0)
    add_rock(b, (x, r * 0.45, 3.9 + rng.uniform(0, 0.5)), (r, r * 0.85, r * 0.8))
for i in range(16):
    side = -1 if i % 2 == 0 else 1
    r = rng.uniform(0.25, 0.55)
    add_rock(b, (10.8 + side * rng.uniform(2.3, 3.1), 5.35, rng.uniform(-9.6, -2.4)),
             (r, r * 0.75, r))
add_rock(b, (11.6, 0.45, 2.6), (0.6, 0.95, 0.6), (0.62, 0.68, 0.8))
add_rock(b, (1.6, 5.95, -1.2), (0.55, 1.25, 0.55))   # standing stone
add_rock(b, (3.4, 5.6, -2.2), (0.38, 0.75, 0.38))
add_rock(b, (-7.6, 5.4, 0.6), (0.6, 0.38, 0.5))
add_rock(b, (-12.5, 5.45, -1.6), (0.9, 0.48, 0.65))

# pale dirt path ribbons over grass (sample: wide light path)
def add_path(pts, y, width=2.6):
    # densify centerline with smooth curve
    dense=[]
    for k in range(len(pts)-1):
        for t_i in range(6):
            t=t_i/6
            dense.append((pts[k][0]*(1-t)+pts[k+1][0]*t + 0.18*math.sin(t*3.14+k), pts[k][1]*(1-t)+pts[k+1][1]*t))
    dense.append(pts[-1]); pts=dense
    cols=10; grid=[]
    for k,(px,pz) in enumerate(pts):
        if k<len(pts)-1: dx,dz=pts[k+1][0]-px,pts[k+1][1]-pz
        else: dx,dz=px-pts[k-1][0],pz-pts[k-1][1]
        ln=(dx*dx+dz*dz)**.5; nx,nz=-dz/ln,dx/ln
        row=[]
        for i in range(cols+1):
            t=i/cols*2-1; w=width/2*(1-0.10*abs(t)**2)*(1+0.16*math.sin(k*0.9+i*0.7)+0.08*math.sin(k*2.3))
            e=abs(t)
            # center warm pale dirt -> edge olive grass tint (fade, no bright slab)
            f=e**2.2
            col=(0.78-0.34*f, 0.74-0.10*f, 0.64-0.30*f)
            row.append(b.v((px+nx*t*w, y+0.035-0.03*e, pz+nz*t*w),col))
        grid.append(row)
    for k in range(len(pts)-1):
        for i in range(cols):
            a,bb,c,d=grid[k][i],grid[k][i+1],grid[k+1][i+1],grid[k+1][i]
            b.quad(a,d,c,bb,[(i/cols*0.9,k*0.11),(i/cols*0.9,(k+1)*0.11),((i+1)/cols*0.9,(k+1)*0.11),((i+1)/cols*0.9,k*0.11)],"dirt")
add_path([(-6.8,-12.5),(-6.4,-8),(-5.6,-4.5),(-4.6,-1),(-3.7,2.1)],5.2,3.4)
add_path([(-3.6,4.2),(-3.5,7),(-4.1,10.5),(-3.8,15)],0.0,3.1)
# ---- v5: cliff as overlapping irregular rock BLOCKS (no strata face) ----
def rock_block(cx, cy, cz, rx, ry, rz, mat="rock"):
    # beige-brown-gray, varied per block; face tint does the shading
    t = rng.uniform(0.92, 1.14)
    tint = (t * rng.uniform(1.0, 1.1), t * rng.uniform(0.92, 1.0),
            t * rng.uniform(0.80, 0.92))
    add_flat_rock(b, (cx, cy, cz), (rx, ry, rz), mat, tint)

def cliff_wall(zfn, y_top, x_from, x_to, mat="cliff"):
    """ONE continuous displaced rock face: wide sparse buttresses, horizontal
    ledges, deep shadow hollows, meandering lip. No shard rhythm."""
    height = 5.2
    # buttress centers: wide, sparse, irregular spacing
    buts = []
    bx = x_from + rng.uniform(1.0, 3.0)
    while bx < x_to:
        buts.append((bx, rng.uniform(1.1, 2.0), rng.uniform(0.55, 0.95)))
        bx += rng.uniform(3.8, 7.0)
    hollows = []
    hx = x_from + rng.uniform(2.0, 5.0)
    while hx < x_to:
        hollows.append((hx, rng.uniform(0.9, 1.7), rng.uniform(0.25, 0.5)))
        hx += rng.uniform(5.0, 9.0)
    # vertical profile: (y_frac_from_top, z_offset) lip->ledge->recess->foot
    prof = [(0.0, -0.85), (0.05, 0.02), (0.13, 0.34), (0.20, 0.16),
            (0.34, 0.62), (0.40, 0.24), (0.55, 0.48), (0.62, 0.28),
            (0.76, 0.70), (0.83, 0.40), (0.94, 0.72), (1.06, 1.25)]
    step = 0.40
    nx = int((x_to - x_from) / step) + 1
    grid = []
    for (yf, zo) in prof:
        row = []
        for i in range(nx):
            x = x_from + i * step
            y = y_top + 0.18 - yf * height
            z = zfn(x) + zo
            # low-frequency undulation only (large faces)
            z += 0.42 * math.sin(x * 0.42 + yf * 2.2) + 0.26 * math.sin(x * 1.05 - yf * 3.4) + 0.18*math.sin(x*0.23+1.7)*(1-yf)
            z += 0.10 * math.sin(x * 2.4 + yf * 6.0) + 0.05 * math.sin(x * 5.1 - yf * 9.0)
            # vertical rock columns/ribs, irregular phase, fade at lip/foot
            rib = math.sin(x * 2.9 + 1.6 * math.sin(x * 0.55) + yf * 0.7)
            z += 0.16 * (rib ** 3) * math.sin(min(1.0, yf * 1.6) * math.pi * 0.62)
            for (cxb, wb, ab) in buts:
                z += ab * math.exp(-((x - cxb) / wb) ** 2) * (1 - yf * 0.35)
            for (cxh, wh, ah) in hollows:
                z -= ah * math.exp(-((x - cxh) / wh) ** 2) * math.sin(min(1, yf * 1.4) * math.pi * 0.5)
            # vertex color: warm pale lip, mid face, deep foot/hollow AO
            shade = 1.26 - 0.62 * (yf ** 1.25) + 0.10 * math.sin(x * 2.9 + 1.6 * math.sin(x * 0.55))
            col = (shade * 1.05, shade * 0.98, shade * 0.88)
            row.append(b.v((x, y, z), col))
        grid.append(row)
    for j in range(len(prof) - 1):
        for i in range(nx - 1):
            x = x_from + i * step
            y0 = y_top - prof[j][0] * height; y1 = y_top - prof[j+1][0] * height
            a, bb, c, d = grid[j][i], grid[j][i+1], grid[j+1][i+1], grid[j+1][i]
            seg = int((x - x_from) / 4.7)
            uoff = (seg * 0.37) % 1.0; voff = (seg * 0.19) % 0.5
            m2 = mat if seg % 3 else ("cliff1" if mat == "cliff" else mat)
            uvs = [(x / 13.0 + uoff, y0 / 9.0 + voff), ((x+step)/13.0 + uoff, y0 / 9.0 + voff),
                   ((x+step)/13.0 + uoff, y1 / 9.0 + voff), (x / 13.0 + uoff, y1 / 9.0 + voff)]
            b.quad(a, bb, c, d, uvs, m2, smooth=True)
    # sparse talus + a few ledge boulders fused to foot (irregular, not rhythm)
    x = x_from + rng.uniform(0.5, 2.0)
    while x < x_to:
        if rng.random() < 0.8:
            r = rng.uniform(0.5, 1.15)
            rock_block(x, y_top - height + r * 0.42,
                       zfn(x) + rng.uniform(0.9, 1.6), r * 1.25, r * 0.8, r * 0.9, mat)
        x += rng.uniform(1.6, 3.6)

# lower cliff (mid -> bottom), back cliff in two segments around the gorge
cliff_wall(lambda x: 3.0 + 0.55*math.sin(x*0.35) + 0.3*math.sin(x*0.9+1),
           5.2, -21.0, 7.6)
cliff_wall(lambda x: -11.0 + 0.5*math.sin(x*0.3+2) + 0.25*math.sin(x*1.1),
           10.4, -21.0, 7.3)
cliff_wall(lambda x: -11.0 + 0.5*math.sin(x*0.3+2) + 0.25*math.sin(x*1.1),
           10.4, 14.1, 21.0)
# gorge side walls: continuous displaced faces along the channel
def gorge_wall(side):
    prof = [(0.0, 0.0), (0.25, -0.35), (0.5, -0.15), (0.75, -0.45), (1.05, -0.2)]
    zs = [(-11.5 + i * 0.5) for i in range(50)]  # z -11.5 .. 13
    grid = []
    for (yf, xo) in prof:
        row = []
        for z in zs:
            ytop = 10.4 if z < -10.2 else 5.2
            y = ytop + 0.15 - yf * 5.2
            cx = 10.8 + 0.45 * math.sin(z * 0.32)
            x = cx + side * (3.55 + xo + 0.22 * math.sin(z * 0.5 + yf * 2.4)
                             + 0.10 * math.sin(z * 1.3))
            shade = 1.10 - 0.52 * (yf ** 1.3)
            row.append(b.v((x, y, z), (shade * 1.03, shade * 0.97, shade * 0.88)))
        grid.append(row)
    for j in range(len(prof) - 1):
        for i in range(len(zs) - 1):
            a, bb, c, d = grid[j][i], grid[j][i+1], grid[j+1][i+1], grid[j+1][i]
            if side < 0:
                a, bb, c, d = bb, a, d, c
            uvs = [(zs[i]/11.0, prof[j][0]*0.8), (zs[i+1]/11.0, prof[j][0]*0.8),
                   (zs[i+1]/11.0, prof[j+1][0]*0.8), (zs[i]/11.0, prof[j+1][0]*0.8)]
            b.quad(a, bb, c, d, uvs, "gorge", smooth=True)
gorge_wall(-1); gorge_wall(1)

# ---- v5: denser overlapping forest (canopies merge like sample) ----
for pos, s_, mat in [
        ((-18.5, 5.2, -5.0), 1.5, "canopy"), ((-14.2, 5.2, -10.2), 1.45, "canopy1"),
        ((-17.8, 5.2, 0.8), 1.35, "canopy1"), ((-10.8, 5.2, -2.6), 1.3, "canopy"),
        ((-13.2, 10.4, -16.8), 1.6, "canopy1"), ((-18.8, 10.4, -14.8), 1.7, "autumn"),
        ((-4.5, 10.4, -16.5), 1.5, "canopy"), ((6.5, 10.4, -15.8), 1.4, "canopy1"),
        ((-16.5, 0.0, 9.0), 1.5, "canopy1"), ((-11.5, 0.0, 12.5), 1.35, "canopy"),
        ((19.5, 5.2, -8.5), 1.55, "canopy"), ((15.2, 5.2, -10.0), 1.2, "canopy1"),
        ((19.8, 0.0, 3.2), 1.45, "canopy1"), ((14.8, 0.0, 12.8), 1.3, "canopy"),
        ((-8.2, 5.2, -10.4), 1.25, "canopy"), ((0.5, 5.2, -10.2), 1.1, "canopy1")]:
    add_broadleaf(b, pos, s_, mat, rng.uniform(-0.12, 0.12))
for pos, s_ in [((-15.5, 5.2, -11.5), 1.0), ((-19.8, 0.0, 5.5), 0.95),
                ((13.8, 10.4, -16.5), 1.05), ((19.2, 5.2, -1.2), 0.9),
                ((-12.8, 0.0, 4.6), 0.72)]:
    add_pine(b, pos, s_)
for i in range(26):  # filler bushes in forest gaps, off path/water
    x = rng.uniform(-19, 19); z = rng.uniform(-16, 13)
    if 6.8 < x < 15.2 or abs(x + 5.2 + z * 0.14) < 2.0 or ((x+4.05)**2 + (z-0.9)**2) < 6.5:
        continue
    y = 10.4 if z < -11 else (5.2 if z < 3 else 0.0)
    if x > 7.4 and z > 3:
        y = 0.0
    add_bush(b, (x, y, z), rng.uniform(0.7, 1.25))

# ---- v5: foam / churn at fall feet and lip edges ----
def foam(cx, cy, cz, rx, rz):
    # cluster of small churn discs, white-blue varied, irregular edge
    for _ in range(9):
        px = cx + rng.uniform(-0.7, 0.7) * rx
        pz = cz + rng.uniform(-0.7, 0.7) * rz
        pr = rng.uniform(0.08, 0.22) * max(rx, rz)
        n = rng.randint(7, 9)
        tintv = rng.uniform(0.88, 1.12)
        col = (tintv * 0.88, tintv * 0.97, tintv * 1.08)
        cen = b.v((px, cy + rng.uniform(0, 0.09), pz), col)
        ring = []
        for i in range(n):
            ang = i / n * math.tau
            rr = pr * rng.uniform(0.65, 1.15)
            ring.append(b.v((px + math.cos(ang) * rr,
                             cy + rng.uniform(-0.03, 0.05),
                             pz + math.sin(ang) * rr * 0.72), col))
        for i in range(n):
            a, bb = ring[i], ring[(i + 1) % n]
            b.face([cen, bb, a], [(0.5, 0.5), (0.9, 0.2), (0.1, 0.2)],
                   "waterfall", smooth=False)
for i in range(70):  # big fall foot churn v12 fine grain
    foam(10.65 + rng.uniform(-3.5, 3.5), 0.44, rng.uniform(-0.7, 2.6),
         rng.uniform(0.7, 1.5), rng.uniform(0.5, 1.0))
for i in range(44):  # upper fall foot
    foam(10.55 + rng.uniform(-1.9, 1.9), 5.55, rng.uniform(-10.4, -8.9),
         rng.uniform(0.6, 1.2), rng.uniform(0.45, 0.85))
for i in range(18):  # lip foam strip where stream tips over
    foam(10.8 + rng.uniform(-3.0, 3.0), 5.42, rng.uniform(-1.7, -1.1),
         rng.uniform(0.6, 1.1), rng.uniform(0.35, 0.6))
for i in range(36):  # foam flecks along pool edges
    side = rng.choice([-1, 1])
    foam(10.9 + side * rng.uniform(2.6, 3.4), 0.30, rng.uniform(1.5, 10),
         rng.uniform(0.4, 0.9), rng.uniform(0.35, 0.7))

# ladder + fallen logs
for dx in (-0.5, 0.5):
    add_tube(b, [(-3.6 + dx, -0.1, 4.05), (-3.6 + dx, 2.8, 3.85),
                 (-3.6 + dx, 5.75, 3.55)], 0.08, 0.08, "trunk", (1.05, 0.95, 0.85))
for i in range(11):
    f = i / 10
    y = 0.25 + f * 5.2; z = 4.0 - f * 0.42
    add_tube(b, [(-4.12, y, z), (-3.08, y, z)], 0.06, 0.06, "trunk", (1.05, 0.95, 0.85))
add_tube(b, [(-8.2, 5.5, 0.4), (-7.1, 5.42, 1.2), (-6.1, 5.4, 2.0)], 0.26, 0.18, "trunk")
add_tube(b, [(-13.5, 0.4, 10.8), (-11.4, 0.32, 12.2)], 0.22, 0.16, "trunk")

ob = b.build("Hero12")
print("verts", len(b.verts), "faces", len(b.faces))

bpy.ops.wm.save_as_mainfile(filepath=os.path.expanduser(
    "~/workspace/millbrook-hero/models/hero12.blend"))
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB',
                          export_apply=True, export_yup=True, export_image_format='AUTO', export_image_quality=70)
print("EXPORTED", OUT, os.path.getsize(OUT))
