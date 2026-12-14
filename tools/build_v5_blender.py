#!/usr/bin/env python3
"""Millbrook hero v4: sculpted 3D masses in Blender, painted v2 textures on top.
Design space = Godot coords (x right, y up, z toward camera).
Blender vertex = (x, -z, y); glTF export converts back to Godot Y-up."""
import bpy, math, random, os
from mathutils import Vector

rng = random.Random(20261214)
TEX = os.path.expanduser("~/workspace/millbrook-hero/textures_v5")
OUT = os.path.expanduser("~/workspace/millbrook-hero/models/hero5.glb")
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
                ("cliff", "cliff.png"), ("gorge", "gorge.png"),
                ("canopy", "canopy.png"), ("canopy1", "canopy1.png"),
                ("pine", "pine.png"), ("autumn", "autumn.png"), ("bush", "bush.png"),
                ("trunk", "trunk.png"), ("rock", "rock_tex.png"),
                ("water", "water.png"), ("dirt", "dirt_tile.png")]:
    MATS[name] = make_mat(name, f, rough=0.35 if name == "water" else 1.0)
MATS["waterfall"] = make_mat("waterfall", "waterfall.png", rough=0.4, alpha=True)

# ---------------- mesh builder ----------------
class Builder:
    def __init__(self):
        self.verts = []; self.faces = []; self.uvs = []
        self.mats = []; self.colors = []  # per-vertex rgb
    def v(self, p, color=(1, 1, 1)):
        self.verts.append((p[0], -p[2], p[1]))  # godot -> blender
        self.colors.append(color)
        return len(self.verts) - 1
    def face(self, idx, uvs, mat):
        self.faces.append(tuple(idx)); self.uvs.append(uvs); self.mats.append(mat)
    def quad(self, a, b, c, d, uvs, mat):  # a-b-c-d around
        self.face([a, b, c], [uvs[0], uvs[1], uvs[2]], mat)
        self.face([a, c, d], [uvs[0], uvs[2], uvs[3]], mat)
    def build(self, name):
        me = bpy.data.meshes.new(name)
        me.from_pydata(self.verts, [], self.faces)
        me.update()
        uv = me.uv_layers.new(name="UVMap")
        for poly, fuv in zip(me.polygons, self.uvs):
            poly.use_smooth = True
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
    x0, x1, z0, z1, step = -23.0, 23.0, -22.0, 18.0, 0.30
    nx = int((x1 - x0) / step) + 1
    nz = int((z1 - z0) / step) + 1
    grid = []
    for j in range(nz):
        row = []
        for i in range(nx):
            x = x0 + i * step; z = z0 + j * step
            h, cl = terrain_h(x, z)
            # vertex color: AO-ish darkening in gorge / cliff foot, warm on top
            shade = 0.82 - 0.38 * cl
            if 7.0 < x < 15.0 and h < 5.0:
                shade *= 0.88
            row.append(b.v((x, h, z), (shade, shade * 0.96, shade * 0.87)))
        grid.append(row)
    def uv_for(mat, x, z, h):
        if mat in ("cliff", "gorge"):
            return ((x + z) / 9.0, h / 6.5)
        return (x / 4.2, z / 4.2)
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
def add_lobe(b, center, radii, mat, tint, seed, squash_bottom=0.0, amp=1.0, squash_top=0.0):
    """Displaced icosphere-ish lobe (lat/long sphere, smooth)."""
    rings, segs = 8, 13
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
            disp = 1 + amp * 0.34 * math.sin(th * 3 + ph[0]) * math.sin(phi * 2.5 + ph[1]) \
                   + amp * 0.10 * math.sin(th * 5 + ph[2]) * math.sin(phi * 4)
            p = Vector(center) + Vector((d.x * radii[0], d.y * radii[1], d.z * radii[2])) * disp
            if squash_bottom and p.y < center[1]:
                p.y = center[1] + (p.y - center[1]) * (1 - squash_bottom)
            if squash_top and p.y > center[1]:
                p.y = center[1] + (p.y - center[1]) * (1 - squash_top)
            light = 0.42 + 0.42 * max(0.0, d.y) + 0.08 * max(0.0, -d.x)
            col = tuple(min(1.15, c * light) for c in tint)
            idx[(i, j)] = b.v(tuple(p), col)
    for j in range(rings):
        for i in range(segs):
            a = idx[(i, j)]; bb = idx[((i + 1) % segs, j)]
            c = idx[((i + 1) % segs, j + 1)]; d = idx[(i, j + 1)]
            urep = 3.0 if mat in ("rock", "cliff", "gorge") else 6.0
            vrep = 2.6 if mat in ("rock", "cliff", "gorge") else 1.0
            u0, u1 = i / segs * urep, (i + 1) / segs * urep
            v0, v1 = (1 - j / rings) * vrep, (1 - (j + 1) / rings) * vrep
            b.quad(a, d, c, bb, [(u0, v0), (u0, v1), (u1, v1), (u1, v0)], mat)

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
    top = (x + lean * s + rng.uniform(-.2, .2) * s, y + 2.1 * s, z + rng.uniform(-.15, .15) * s)
    mid = (x + lean * s * 0.4, y + 1.05 * s, z)
    add_tube(b, [(x, y - 0.3, z), mid, top], 0.17 * s, 0.07 * s, "trunk")
    c = (top[0], top[1] + 1.05 * s, top[2])
    # branches into canopy
    for i in range(4):
        ang = rng.uniform(0, math.tau)
        end = (c[0] + math.cos(ang) * 1.3 * s, c[1] - 0.25 * s + rng.uniform(0, .5) * s,
               c[2] + math.sin(ang) * 0.9 * s)
        add_tube(b, [top, ((top[0] + end[0]) / 2, (top[1] + end[1]) / 2 + 0.2 * s,
                           (top[2] + end[2]) / 2), end], 0.07 * s, 0.025 * s, "trunk")
    tint = (rng.uniform(.58, .72), rng.uniform(.78, .9), rng.uniform(.52, .66))
    # main mass + satellite lobes = irregular multi-lobe canopy
    add_lobe(b, c, (2.05 * s, 1.45 * s, 1.55 * s), mat, tint, rng.randrange(9999), 0.25)
    for i in range(13):
        ang = rng.uniform(0, math.tau); rr = rng.uniform(0.45, 1.05)
        lc = (c[0] + math.cos(ang) * 1.75 * s * rr,
              c[1] + rng.uniform(-0.55, 0.95) * s,
              c[2] + math.sin(ang) * 1.25 * s * rr)
        lr = rng.uniform(0.42, 0.85) * s
        add_lobe(b, lc, (lr, lr * 0.78, lr * 0.85), mat, tint, rng.randrange(9999), 0.2)

def add_pine(b, pos, s):
    x, y, z = pos
    add_tube(b, [(x, y - 0.3, z), (x + 0.08 * s, y + 1.6 * s, z)], 0.18 * s, 0.09 * s, "trunk")
    tiers = 7
    tint = (0.55, 0.78, 0.6)
    for t in range(tiers):
        f = t / (tiers - 1)
        cy = y + (1.7 + f * 4.1) * s
        rad = (1.85 - 1.25 * (f ** 0.85)) * s
        # scalloped cone tier: lathe with wavy rim, drooping edge
        segs, rings = 14, 3
        idx = {}
        for j in range(rings + 1):
            v = j / rings  # 0 top center-ish -> 1 rim
            for i in range(segs):
                th = i / segs * math.tau
                scallop = 1 + 0.13 * math.sin(th * 6 + t * 2.1) + 0.07 * math.sin(th * 11 + t)
                rr = rad * (v ** 0.8) * scallop
                px = x + math.cos(th) * rr + 0.05 * s * math.sin(t * 1.3)
                pz = z + math.sin(th) * rr * 0.88
                py = cy + (1 - v) * 0.85 * s - v * v * 0.38 * s \
                     + 0.06 * s * math.sin(th * 6 + t * 2.1)
                light = 0.58 + 0.36 * (1 - v) + 0.12 * max(0, -math.cos(th))
                idx[(i, j)] = b.v((px, py, pz), tuple(c * light for c in tint))
        for j in range(rings):
            for i in range(segs):
                a = idx[(i, j)]; bb = idx[((i + 1) % segs, j)]
                c = idx[((i + 1) % segs, j + 1)]; d = idx[(i, j + 1)]
                u0, u1 = i / segs * 8, (i + 1) / segs * 8
                b.quad(a, d, c, bb, [(u0, 1 - j / rings), (u0, 1 - (j + 1) / rings),
                                     (u1, 1 - (j + 1) / rings), (u1, 1 - j / rings)], "pine")

def add_bush(b, pos, s, mat="bush"):
    tint = (rng.uniform(.66, .78), rng.uniform(.8, .9), rng.uniform(.6, .72))
    for i in range(5):
        lc = (pos[0] + rng.uniform(-.55, .55) * s, pos[1] + rng.uniform(.3, .75) * s,
              pos[2] + rng.uniform(-.4, .4) * s)
        lr = rng.uniform(.5, .85) * s
        add_lobe(b, lc, (lr, lr * .75, lr * .8), mat, tint, rng.randrange(9999), 0.3)

def add_rock(b, pos, radii, tint=(1, 1, 1)):
    add_lobe(b, pos, radii, "rock", tint, rng.randrange(9999), 0.15)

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
            row.append(b.v((x, yy, z), (0.34, 0.52, 0.72)))
        grid.append(row)
    for j in range(steps):
        for i in range(cols):
            a, bb, c, d = grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]
            z = z_from + (z_to - z_from) * j / steps
            u0, u1 = i / cols * 1.6, (i + 1) / cols * 1.6
            b.quad(a, d, c, bb, [(u0, z * uv_scale), (u0, (z + .6) * uv_scale),
                                 (u1, (z + .6) * uv_scale), (u1, z * uv_scale)], mat)

def add_fall(b, cx, width, y_top, y_bot, z_face):
    cols, rows = 14, 12
    grid = []
    for j in range(rows + 1):
        v = j / rows  # 0 top, 1 bottom
        y = y_top + (y_bot - y_top) * v
        # curl: top tucked back, belly forward, foot forward
        z = z_face - 0.55 * (1 - v) ** 2 + 0.35 * math.sin(v * math.pi)
        row = []
        for i in range(cols + 1):
            t = i / cols * 2 - 1
            x = cx + t * width / 2
            zz = z + 0.28 * (1 - t * t) + 0.05 * math.sin(t * 9 + v * 4)
            row.append(b.v((x, y, zz)))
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
add_fall(b, 10.8, 6.9, 5.45, 0.15, -0.85)     # big fall
add_fall(b, 10.55, 3.9, 10.5, 5.25, -10.75)   # upper fall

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
             [-13.8, 5.2, 1.4, 1.25], [-1.2, 5.2, 1.9, 0.8], [15.2, 5.2, -3.2, 1.0],
             [-6.8, 0.0, 6.2, 1.15], [2.8, 0.0, 8.6, 1.3], [5.6, 0.0, 11.2, 1.1],
             [-14.6, 0.0, 11.6, 1.3], [13.8, 0.0, 9.8, 1.0], [16.8, 0.0, 10.5, 1.5],
             [18.2, 5.2, 1.8, 1.3]]:
    add_bush(b, (spec[0], spec[1], spec[2]), spec[3])

# rim rocks/bushes, cliff-foot boulders, stream rocks
for i in range(40):
    x = rng.uniform(-19, 7.2)
    if abs(x + 3.6) < 1.1:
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
    cols=6; grid=[]
    for k,(px,pz) in enumerate(pts):
        if k<len(pts)-1: dx,dz=pts[k+1][0]-px,pts[k+1][1]-pz
        else: dx,dz=px-pts[k-1][0],pz-pts[k-1][1]
        ln=(dx*dx+dz*dz)**.5; nx,nz=-dz/ln,dx/ln
        row=[]
        for i in range(cols+1):
            t=i/cols*2-1; w=width/2*(1-0.18*abs(t)**2)
            row.append(b.v((px+nx*t*w, y+0.05-0.03*abs(t), pz+nz*t*w),(0.96,0.92,0.84)))
        grid.append(row)
    for k in range(len(pts)-1):
        for i in range(cols):
            a,bb,c,d=grid[k][i],grid[k][i+1],grid[k+1][i+1],grid[k+1][i]
            b.quad(a,d,c,bb,[(i/cols*0.7,k*0.28),(i/cols*0.7,(k+1)*0.28),((i+1)/cols*0.7,(k+1)*0.28),((i+1)/cols*0.7,k*0.28)],"dirt")
add_path([(-6.8,-12.5),(-6.4,-8),(-5.6,-4.5),(-4.6,-1),(-3.7,2.6)],5.2,2.9)
add_path([(-3.6,4.2),(-3.5,7),(-4.1,10.5),(-3.8,15)],0.0,2.7)
# ---- v5: cliff as overlapping irregular rock BLOCKS (no strata face) ----
def rock_block(cx, cy, cz, rx, ry, rz, mat="rock"):
    t = rng.uniform(0.48, 0.76)
    tint = (t * rng.uniform(0.95, 1.12), t * rng.uniform(0.85, 0.98),
            t * rng.uniform(0.68, 0.85))
    add_lobe(b, (cx, cy, cz), (rx, ry, rz), mat, tint, rng.randrange(99999), 0.0, 1.15, 0.45)

def cliff_face(zfn, y_top, x_from, x_to, skip=None):
    """3 staggered rows of blocks + ledges + talus covering the face."""
    x = x_from
    while x < x_to:
        w = rng.uniform(1.1, 2.3)
        cx = x + w / 2
        if skip and skip(cx):
            x += w; continue
        zc = zfn(cx)
        # main tall block, protrusion varies
        rock_block(cx, y_top - rng.uniform(2.2, 2.9), zc + rng.uniform(-0.1, 0.45),
                   w * rng.uniform(0.55, 0.75), rng.uniform(2.3, 3.0),
                   rng.uniform(0.55, 0.95))
        # upper shoulder / lip block
        rock_block(cx + rng.uniform(-0.4, 0.4), y_top - rng.uniform(0.2, 0.7),
                   zc + rng.uniform(-0.35, 0.15), w * rng.uniform(0.4, 0.6),
                   rng.uniform(0.38, 0.62), rng.uniform(0.5, 0.8))
        # mid ledge block jutting out
        if rng.random() < 0.75:
            rock_block(cx + rng.uniform(-0.5, 0.5), y_top - rng.uniform(2.6, 3.8),
                       zc + rng.uniform(0.35, 0.8), w * rng.uniform(0.35, 0.55),
                       rng.uniform(0.6, 1.1), rng.uniform(0.45, 0.7))
        # talus at foot
        if rng.random() < 0.85:
            r = rng.uniform(0.45, 0.95)
            rock_block(cx + rng.uniform(-0.6, 0.6), y_top - 5.2 + r * 0.5,
                       zc + rng.uniform(0.7, 1.3), r * 1.2, r * 0.8, r * 0.9)
        x += w * rng.uniform(0.72, 0.92)  # overlap

cliff_face(lambda x: 3.0 + 0.55*math.sin(x*0.35) + 0.3*math.sin(x*0.9+1),
           5.2, -20.5, 7.4, skip=lambda cx: abs(cx + 3.6) < 1.05)
cliff_face(lambda x: -11.0 + 0.5*math.sin(x*0.3+2) + 0.25*math.sin(x*1.1),
           10.4, -20.5, 20.5, skip=lambda cx: 7.2 < cx < 14.2)
# gorge walls: blocks stacked along both sides of channel, both falls
for side in (-1, 1):
    for i in range(15):
        z = -10.5 + i * 1.05 + rng.uniform(-0.25, 0.25)
        ytop = 10.4 if z < -10 else (5.2 if z < -1 else 5.2)
        cx = 10.8 + 0.45*math.sin(z*0.32) + side * rng.uniform(3.3, 3.9)
        rock_block(cx, rng.uniform(1.2, 3.4), z, rng.uniform(0.7, 1.2),
                   rng.uniform(1.6, 2.8), rng.uniform(0.7, 1.1), "gorge")
        if rng.random() < 0.6:
            rock_block(cx - side*0.3, rng.uniform(4.2, 5.2), z + 0.3,
                       rng.uniform(0.6, 1.0), rng.uniform(0.6, 1.0),
                       rng.uniform(0.6, 0.9), "gorge")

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
    if 6.8 < x < 15.2 or abs(x + 5.2 + z * 0.14) < 2.0:
        continue
    y = 10.4 if z < -11 else (5.2 if z < 3 else 0.0)
    if x > 7.4 and z > 3:
        y = 0.0
    add_bush(b, (x, y, z), rng.uniform(0.7, 1.25))

# ---- v5: foam / churn at fall feet and lip edges ----
def foam(cx, cy, cz, rx, rz):
    add_lobe(b, (cx, cy, cz), (rx, 0.30, rz), "waterfall",
             (1.25, 1.28, 1.3), rng.randrange(99999), 0.4)
for i in range(16):  # big fall foot churn
    foam(10.8 + rng.uniform(-3.1, 3.1), 0.42, rng.uniform(-0.6, 1.6),
         rng.uniform(0.7, 1.5), rng.uniform(0.5, 1.0))
for i in range(10):  # upper fall foot
    foam(10.55 + rng.uniform(-1.9, 1.9), 5.55, rng.uniform(-10.4, -8.9),
         rng.uniform(0.6, 1.2), rng.uniform(0.45, 0.85))
for i in range(8):  # lip foam strip where stream tips over
    foam(10.8 + rng.uniform(-3.0, 3.0), 5.42, rng.uniform(-1.7, -1.1),
         rng.uniform(0.6, 1.1), rng.uniform(0.35, 0.6))
for i in range(12):  # foam flecks along pool edges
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

ob = b.build("Hero5")
print("verts", len(b.verts), "faces", len(b.faces))

bpy.ops.wm.save_as_mainfile(filepath=os.path.expanduser(
    "~/workspace/millbrook-hero/models/hero5.blend"))
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB',
                          export_apply=True, export_yup=True, export_image_format='AUTO')
print("EXPORTED", OUT, os.path.getsize(OUT))
