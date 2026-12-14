#!/usr/bin/env python3
"""Generalized F4Map-style OpenStreetMap 3D City Exporter for Godot 4.

Supports any F4Map / Google Maps / OSM URL or lat/lon + area (km^2) or size (m):
- Auto-tiles downloads (`grid = max(2, ceil(size_m / 500))`) via OSM /api/0.6/map with retries
- Triangulates concave footprints + multipolygon holes via ear-clipping + hole bridging
- Deduplicates parent `building` hulls containing `building:part` meshes (zero Z-fighting)
- Keeps trees off buildings, water bodies, and sports pitches/tracks
- Auto-computes an obstacle-free spawn point and optional landmark props."""
import os
import re
import sys
import time
import json
import math
import argparse
import urllib.request
import xml.etree.ElementTree as ET

BASE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_PATH = os.path.join(BASE, "data", "hanoi_map.json")


def parse_location(raw: str):
    """Parse lat, lon from F4Map URL, Google Maps URL, OSM URL, or 'lat,lon' text."""
    s = raw.strip()
    m_f4 = re.search(r"lat=([-+]?\d+(?:\.\d+)?)[^\d+-]+lon=([-+]?\d+(?:\.\d+)?)", s)
    if m_f4:
        return float(m_f4.group(1)), float(m_f4.group(2))
    m_gm = re.search(r"@([-+]?\d+(?:\.\d+)?),([-+]?\d+(?:\.\d+)?)", s)
    if m_gm:
        return float(m_gm.group(1)), float(m_gm.group(2))
    m_osm = re.search(r"#map=\d+/([-+]?\d+(?:\.\d+)?)/([-+]?\d+(?:\.\d+)?)", s)
    if m_osm:
        return float(m_osm.group(1)), float(m_osm.group(2))
    m_pair = re.findall(r"[-+]?\d+\.\d+", s)
    if len(m_pair) >= 2:
        return float(m_pair[0]), float(m_pair[1])
    raise ValueError(f"Could not extract lat/lon from: {raw!r}")


def fetch_osm_grid(center_lat, center_lon, size_m=1000.0, grid=None):
    if grid is None:
        grid = max(2, math.ceil(size_m / 500.0))
    dlat = (size_m / 110574.0)
    dlon = (size_m / (111320.0 * math.cos(math.radians(center_lat))))
    s0 = center_lat - dlat * 0.5
    w0 = center_lon - dlon * 0.5

    nodes = {}
    ways = {}
    relations = {}

    for gy in range(grid):
        for gx in range(grid):
            s = s0 + dlat * gy / grid
            n = s0 + dlat * (gy + 1) / grid
            w = w0 + dlon * gx / grid
            e = w0 + dlon * (gx + 1) / grid
            url = f"https://api.openstreetmap.org/api/0.6/map?bbox={w:.6f},{s:.6f},{e:.6f},{n:.6f}"
            print(f"Fetching tile ({gx},{gy})/{grid}x{grid}: {url}")
            raw = None
            for attempt in range(3):
                try:
                    req = urllib.request.Request(url, headers={"User-Agent": "GameMuseCity3D/2.0"})
                    raw = urllib.request.urlopen(req, timeout=45).read()
                    break
                except Exception as exc:
                    if attempt == 2:
                        raise
                    print(f"  Retry {attempt + 1}/2 after error: {exc}")
                    time.sleep(1.5 * (attempt + 1))
            root = ET.fromstring(raw)
            for nd in root.findall("node"):
                nid = nd.attrib["id"]
                tags = {t.attrib["k"]: t.attrib["v"] for t in nd.findall("tag")}
                nodes[nid] = (float(nd.attrib["lat"]), float(nd.attrib["lon"]), tags)
            for wy in root.findall("way"):
                wid = wy.attrib["id"]
                nds = [nd.attrib["ref"] for nd in wy.findall("nd")]
                tags = {t.attrib["k"]: t.attrib["v"] for t in wy.findall("tag")}
                ways[wid] = (nds, tags)
            for rel in root.findall("relation"):
                rid = rel.attrib["id"]
                members = [(m.attrib.get("type"), m.attrib.get("ref"), m.attrib.get("role", "")) for m in rel.findall("member")]
                tags = {t.attrib["k"]: t.attrib["v"] for t in rel.findall("tag")}
                relations[rid] = (members, tags)
    return nodes, ways, relations


def latlon_to_xz(lat, lon, clat, clon):
    cos_lat = math.cos(math.radians(clat))
    x = (lon - clon) * 111320.0 * cos_lat
    z = -(lat - clat) * 110574.0
    return (round(x, 2), round(z, 2))


def poly_area_2d(pts):
    a = 0.0
    n = len(pts)
    for i in range(n):
        x1, z1 = pts[i]
        x2, z2 = pts[(i + 1) % n]
        a += x1 * z2 - x2 * z1
    return 0.5 * a


def clean_ring(pts):
    if len(pts) >= 2 and pts[0] == pts[-1]:
        pts = pts[:-1]
    out = []
    for p in pts:
        if not out or (abs(p[0] - out[-1][0]) > 1e-3 or abs(p[1] - out[-1][1]) > 1e-3):
            out.append(p)
    if len(out) >= 2 and abs(out[0][0] - out[-1][0]) < 1e-3 and abs(out[0][1] - out[-1][1]) < 1e-3:
        out.pop()
    return out


def point_in_tri(p, a, b, c):
    px, pz = p
    ax, az = a; bx, bz = b; cx, cz = c
    v0x, v0z = cx - ax, cz - az
    v1x, v1z = bx - ax, bz - az
    v2x, v2z = px - ax, pz - az
    dot00 = v0x * v0x + v0z * v0z
    dot01 = v0x * v1x + v0z * v1z
    dot02 = v0x * v2x + v0z * v2z
    dot11 = v1x * v1x + v1z * v1z
    dot12 = v1x * v2x + v1z * v2z
    denom = dot00 * dot11 - dot01 * dot01
    if abs(denom) < 1e-10:
        return False
    inv = 1.0 / denom
    u = (dot11 * dot02 - dot01 * dot12) * inv
    v = (dot00 * dot12 - dot01 * dot02) * inv
    return u >= -1e-6 and v >= -1e-6 and (u + v) <= 1.0 + 1e-6


def ear_clip(poly_pts):
    """Triangulate simple polygon in (x, z) space. Returns list of triangles [(p0, p1, p2), ...]."""
    pts = clean_ring(poly_pts)
    if len(pts) < 3:
        return []
    # Ensure CCW in (x, z) so cross > 0 is convex
    if poly_area_2d(pts) < 0:
        pts = pts[::-1]
    idx = list(range(len(pts)))
    tris = []
    guard = 0
    while len(idx) > 3 and guard < len(pts) * 4:
        guard += 1
        ear_found = False
        n = len(idx)
        for i in range(n):
            ia = idx[(i - 1) % n]
            ib = idx[i]
            ic = idx[(i + 1) % n]
            a, b, c = pts[ia], pts[ib], pts[ic]
            cross = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            if cross <= 1e-7:
                continue
            inside = False
            for j in idx:
                if j in (ia, ib, ic):
                    continue
                pj = pts[j]
                if ((abs(pj[0] - a[0]) < 1e-5 and abs(pj[1] - a[1]) < 1e-5) or
                    (abs(pj[0] - b[0]) < 1e-5 and abs(pj[1] - b[1]) < 1e-5) or
                    (abs(pj[0] - c[0]) < 1e-5 and abs(pj[1] - c[1]) < 1e-5)):
                    continue
                if point_in_tri(pj, a, b, c):
                    inside = True
                    break
            if not inside:
                tris.append([a, b, c])
                idx.pop(i)
                ear_found = True
                break
        if not ear_found:
            break
    if len(idx) == 3:
        tris.append([pts[idx[0]], pts[idx[1]], pts[idx[2]]])
    return tris


def _segs_intersect(p1, p2, p3, p4):
    """Strict proper segment intersection test (ignoring shared endpoints)."""
    def ccw(a, b, c):
        return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    d1 = ccw(p3, p4, p1)
    d2 = ccw(p3, p4, p2)
    d3 = ccw(p1, p2, p3)
    d4 = ccw(p1, p2, p4)
    return ((d1 > 1e-8 and d2 < -1e-8) or (d1 < -1e-8 and d2 > 1e-8)) and \
           ((d3 > 1e-8 and d4 < -1e-8) or (d3 < -1e-8 and d4 > 1e-8))


def bridge_holes(outer, holes):
    """Connect inner hole polygons to outer polygon via non-intersecting visibility bridges."""
    outer = clean_ring(outer)
    if len(outer) < 3:
        return []
    if poly_area_2d(outer) < 0:
        outer = outer[::-1]

    cleaned_holes = []
    for hole in holes:
        h = clean_ring(hole)
        if len(h) >= 3:
            if poly_area_2d(h) > 0:
                h = h[::-1]
            hi = max(range(len(h)), key=lambda k: h[k][0])
            cleaned_holes.append((h[hi][0], hi, h))
    # Bridge rightmost holes first (Eberly method) so +X bridges stay clear
    cleaned_holes.sort(key=lambda item: -item[0])

    for _, hi, h in cleaned_holes:
        hm = h[hi]
        no = len(outer)
        nh = len(h)
        # Sort candidate outer vertices by distance from hm, preferring non-crossing bridges
        cands = sorted(range(no), key=lambda k: (outer[k][0] - hm[0]) ** 2 + (outer[k][1] - hm[1]) ** 2)
        best_oi = cands[0]
        for k in cands[:48]:
            ov = outer[k]
            blocked = False
            for i in range(no):
                j = (i + 1) % no
                if outer[i] == ov or outer[j] == ov:
                    continue
                if _segs_intersect(hm, ov, outer[i], outer[j]):
                    blocked = True
                    break
            if blocked:
                continue
            for i in range(nh):
                j = (i + 1) % nh
                if h[i] == hm or h[j] == hm:
                    continue
                if _segs_intersect(hm, ov, h[i], h[j]):
                    blocked = True
                    break
            if not blocked:
                best_oi = k
                break
        outer = outer[:best_oi + 1] + h[hi:] + h[:hi + 1] + [outer[best_oi]] + outer[best_oi + 1:]
    return outer


def parse_color(val, default):
    if not val:
        return default
    v = val.strip().lower()
    named = {
        "white": "#f0eee8", "beige": "#e4d6bc", "cream": "#efe4c8",
        "yellow": "#ebd282", "orange": "#d88a4a", "red": "#b44335",
        "brown": "#8c6248", "grey": "#b8b6b0", "gray": "#b8b6b0",
        "lightgrey": "#d4d2cc", "darkgrey": "#7a7874", "blue": "#5a82a6",
        "green": "#5d8560", "black": "#3c3b40", "terracotta": "#b8523d",
    }
    if v in named:
        v = named[v]
    if v.startswith("#") and len(v) in (4, 7):
        if len(v) == 4:
            v = "#" + "".join(ch * 2 for ch in v[1:])
        try:
            return [int(v[1:3], 16) / 255.0, int(v[3:5], 16) / 255.0, int(v[5:7], 16) / 255.0]
        except ValueError:
            return default
    return default


def parse_num(val, default):
    if not val:
        return default
    s = "".join(ch for ch in str(val) if ch.isdigit() or ch in ".-")
    try:
        return float(s)
    except ValueError:
        return default


def point_in_poly_2d(px, pz, poly):
    inside = False
    n = len(poly)
    j = n - 1
    for i in range(n):
        xi, zi = poly[i]
        xj, zj = poly[j]
        if ((zi > pz) != (zj > pz)) and (px < (xj - xi) * (pz - zi) / ((zj - zi) + 1e-12) + xi):
            inside = not inside
        j = i
    return inside


def building_style(tags, wid_hash, area_m2, inside_historic):
    btype = tags.get("building", tags.get("building:part", "yes")).lower()
    name = tags.get("name", "")
    is_historic = (
        (inside_historic and btype not in ("kindergarten", "school", "office", "apartments", "commercial"))
        or btype in ("temple", "shrine", "pagoda", "historic", "pavilion", "gate")
        or "historic" in tags
        or any(k in name.lower() for k in ("văn miếu", "khuê văn", "đại thành", "quốc tử", "nhà bia", "chùa", "đình", "miếu", "cổng", "lầu", "đền", "tả vu", "hữu vu", "đông vu", "tây vu", "đại trung", "thái học", "súc văn"))
    )
    if "mầm non" in name.lower():
        is_historic = False

    # Height estimation
    h = parse_num(tags.get("height"), -1.0)
    if h <= 0:
        levels = parse_num(tags.get("building:levels"), -1.0)
        if levels > 0:
            h = levels * 3.2
        elif is_historic:
            h = 4.8 + (wid_hash % 3) * 1.1
        elif btype in ("apartments", "office", "hospital", "hotel") and area_m2 > 320.0:
            h = 15.0 + (wid_hash % 5) * 3.2
        elif btype in ("commercial", "retail") and area_m2 < 260.0:
            h = 7.5 + (wid_hash % 3) * 2.5
        elif btype in ("school", "university", "public", "civic", "museum"):
            h = 10.5 + (wid_hash % 3) * 2.4
        elif btype in ("house", "residential", "terrace", "semidetached_house"):
            h = 8.8 + (wid_hash % 4) * 2.6
        elif btype in ("hut", "shed", "kiosk", "garage", "roof"):
            h = 3.5
        else:
            h = 7.8 + (wid_hash % 4) * 2.4 if area_m2 < 300.0 else 12.0 + (wid_hash % 4) * 2.8

    min_h = max(0.0, parse_num(tags.get("min_height"), -1.0))
    if min_h <= 0 and "building:min_level" in tags:
        min_h = max(0.0, parse_num(tags.get("building:min_level"), 0.0) * 3.2)
    if min_h >= h - 0.5:
        min_h = 0.0

    # F4Map architectural palette:
    # Ordinary buildings stay clean crisp ivory-white unless OSM specifies building:colour
    # or the building is a historic landmark / palace / museum.
    is_palace = any(k in name.lower() for k in ("phủ chủ tịch", "bảo tàng mỹ thuật", "hậu lâu"))
    is_mausoleum = "lăng chủ tịch" in name.lower() or "lăng hồ chí minh" in name.lower()
    is_flagtower = "cột cờ" in name.lower()

    if is_mausoleum:
        default_wall = [0.68, 0.67, 0.65]
    elif is_palace:
        default_wall = [0.92, 0.78, 0.42]
    elif is_flagtower:
        default_wall = [0.76, 0.36, 0.28]
    elif is_historic:
        default_wall = [0.93, 0.89, 0.80]
    else:
        default_wall = [0.95, 0.94, 0.90]
    wall_col = parse_color(tags.get("building:colour"), default_wall)

    if is_historic:
        default_roof = [0.76, 0.28, 0.20]
    elif is_mausoleum:
        default_roof = [0.54, 0.54, 0.53]
    else:
        default_roof = [0.91, 0.90, 0.87]
    roof_col = parse_color(tags.get("roof:colour"), default_roof)

    roof_shape = tags.get("roof:shape", "hipped" if is_historic else "flat").lower()
    roof_h = parse_num(tags.get("roof:height"), -1.0)
    if roof_h <= 0:
        if roof_shape in ("gabled", "hipped", "pyramidal"):
            roof_h = 2.6 if is_historic else 1.8
        else:
            roof_h = 0.0

    return {
        "h": round(h, 2),
        "min_h": round(min_h, 2),
        "wall_col": [round(c, 3) for c in wall_col],
        "roof_col": [round(c, 3) for c in roof_col],
        "roof_shape": roof_shape,
        "roof_h": round(roof_h, 2),
        "historic": 1 if is_historic else 0,
        "area": round(area_m2, 1),
        "is_part": 1 if "building:part" in tags else 0,
        "name": name,
    }


def assemble_multipolygon_rings(members, ways, nodes, clat, clon):
    outers = []
    inners = []
    for mtype, mref, role in members:
        if mtype != "way" or mref not in ways:
            continue
        nds, _ = ways[mref]
        pts = [latlon_to_xz(nodes[nid][0], nodes[nid][1], clat, clon) for nid in nds if nid in nodes]
        if len(pts) < 3:
            continue
        if role == "inner":
            inners.append(pts)
        else:
            outers.append(pts)
    return outers, inners


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--url", type=str, default="", help="F4Map / Google Maps / OSM URL or 'lat,lon'")
    ap.add_argument("--lat", type=float, default=21.0322)
    ap.add_argument("--lon", type=float, default=105.8350)
    ap.add_argument("--size", type=float, default=1450.0, help="Square map width/height in meters")
    ap.add_argument("--area-km2", type=float, default=0.0, help="Area in km^2 (overrides --size via sqrt(area)*1000)")
    ap.add_argument("--name", type=str, default="", help="Display name for HUD")
    args = ap.parse_args()

    if args.url:
        args.lat, args.lon = parse_location(args.url)
    if args.area_km2 > 0.0:
        args.size = round(math.sqrt(args.area_km2) * 1000.0, 1)

    grid = max(2, math.ceil(args.size / 500.0))
    nodes, ways, relations = fetch_osm_grid(args.lat, args.lon, args.size, grid=grid)
    print(f"Total fetched ({args.size:.0f}m x {args.size:.0f}m, {grid}x{grid}): nodes={len(nodes)}, ways={len(ways)}, relations={len(relations)}")

    # Track ways already used as relation outer/inner so we don't duplicate
    rel_used_ways = set()
    buildings = []
    parks = []
    pitches = []
    tracks = []
    courtyards = []
    waters = []
    roads = []
    walls = []
    trees = []

    courtyard_rings = []
    water_rings = []
    sport_rings = []

    def add_building(ring_pts, holes, tags, uid):
        ring_pts = clean_ring(ring_pts)
        area_m2 = abs(poly_area_2d(ring_pts)) if len(ring_pts) >= 3 else 0.0
        if len(ring_pts) < 3 or area_m2 < 4.0:
            return
        if poly_area_2d(ring_pts) < 0:
            ring_pts = ring_pts[::-1]
        merged = bridge_holes(ring_pts, holes) if holes else ring_pts
        tris = ear_clip(merged)
        if not tris:
            return
        cx = sum(p[0] for p in ring_pts) / len(ring_pts)
        cz = sum(p[1] for p in ring_pts) / len(ring_pts)
        inside_hist = any(point_in_poly_2d(cx, cz, cr) for cr in courtyard_rings)
        st = building_style(tags, abs(hash(uid)), area_m2, inside_hist)
        buildings.append({
            "ring": ring_pts,
            "tris": tris,
            "center": [round(cx, 2), round(cz, 2)],
            **st,
        })

    # Pre-collect historic courtyard/temple grounds so buildings inside get authentic historic style
    for wid, (nds, tags) in ways.items():
        if (tags.get("historic") or tags.get("amenity") == "place_of_worship" or tags.get("tourism") == "attraction" or tags.get("landuse") == "religious" or "heritage" in tags) and "building" not in tags and "building:part" not in tags and len(nds) >= 3:
            pts = clean_ring([latlon_to_xz(nodes[nid][0], nodes[nid][1], args.lat, args.lon) for nid in nds if nid in nodes])
            if len(pts) >= 3:
                courtyard_rings.append(pts)
    for rid, (members, tags) in relations.items():
        if tags.get("type") == "multipolygon" and (tags.get("historic") or tags.get("tourism") == "attraction" or tags.get("amenity") == "place_of_worship" or tags.get("landuse") == "religious" or "heritage" in tags) and "building" not in tags:
            outers, _ = assemble_multipolygon_rings(members, ways, nodes, args.lat, args.lon)
            for o in outers:
                if len(o) >= 3:
                    courtyard_rings.append(clean_ring(o))

    # 1. Multipolygon relations (courtyard temples, parks, lakes with islands)
    for rid, (members, tags) in relations.items():
        if tags.get("type") != "multipolygon":
            continue
        outers, inners = assemble_multipolygon_rings(members, ways, nodes, args.lat, args.lon)
        if not outers:
            continue
        for _, mref, _ in members:
            rel_used_ways.add(mref)

        if "building" in tags or "building:part" in tags:
            for o in outers:
                add_building(o, inners, tags, f"rel_{rid}")
        elif tags.get("natural") == "water" or "water" in tags:
            for o in outers:
                water_rings.append(clean_ring(o))
                tris = ear_clip(bridge_holes(o, inners) if inners else o)
                if tris:
                    waters.append(tris)
        elif tags.get("leisure") in ("park", "garden") or tags.get("landuse") in ("grass", "recreation_ground", "forest"):
            for o in outers:
                tris = ear_clip(bridge_holes(o, inners) if inners else o)
                if tris:
                    parks.append(tris)
        elif tags.get("historic") or tags.get("tourism") == "attraction":
            for o in outers:
                tris = ear_clip(bridge_holes(o, inners) if inners else o)
                if tris:
                    courtyards.append(tris)

    # Identify parent buildings that have building:part children inside/overlapping
    has_parts = set()
    part_ways = [wid for wid, (_, tg) in ways.items() if "building:part" in tg]
    if part_ways:
        # Keep both building:part and non-part buildings; skip parent building if it's tagged building:parts or in Van Mieu relation
        for wid, (_, tg) in ways.items():
            if "building:part" in tg and "building" not in tg:
                pass

    # 2. Ways
    road_widths = {
        "trunk": 14.0, "primary": 13.0, "secondary": 11.0, "tertiary": 8.5,
        "unclassified": 7.5, "residential": 6.0, "living_street": 5.0,
        "service": 3.8, "pedestrian": 4.2, "footway": 2.4, "path": 2.2, "steps": 2.6,
    }
    for wid, (nds, tags) in ways.items():
        pts = [latlon_to_xz(nodes[nid][0], nodes[nid][1], args.lat, args.lon) for nid in nds if nid in nodes]
        if len(pts) < 2:
            continue

        if ("building" in tags or "building:part" in tags) and wid not in rel_used_ways:
            add_building(pts, [], tags, f"way_{wid}")
        elif "highway" in tags:
            hw = tags["highway"]
            w_m = road_widths.get(hw, 0.0)
            if w_m > 0:
                is_foot = hw in ("footway", "path", "pedestrian", "steps")
                is_major = hw in ("trunk", "primary", "secondary", "tertiary")
                roads.append({"pts": pts, "w": w_m, "foot": 1 if is_foot else 0, "major": 1 if is_major else 0, "name": tags.get("name", "")})
        elif tags.get("natural") == "water" or tags.get("waterway") in ("riverbank", "pond") or tags.get("landuse") == "basin":
            if wid not in rel_used_ways and len(pts) >= 3:
                water_rings.append(clean_ring(pts))
                tris = ear_clip(pts)
                if tris:
                    waters.append(tris)
        elif tags.get("leisure") in ("pitch", "stadium") or tags.get("sport"):
            if wid not in rel_used_ways and len(pts) >= 3 and "building" not in tags:
                sport_rings.append(clean_ring(pts))
                tris = ear_clip(pts)
                if tris:
                    if tags.get("sport") in ("athletics", "running") or tags.get("leisure") == "track":
                        tracks.append(tris)
                    else:
                        pitches.append(tris)
        elif tags.get("leisure") == "track":
            if wid not in rel_used_ways and len(pts) >= 3:
                sport_rings.append(clean_ring(pts))
                tris = ear_clip(pts)
                if tris:
                    tracks.append(tris)
        elif tags.get("leisure") in ("park", "garden", "playground") or tags.get("landuse") in ("grass", "meadow", "forest", "recreation_ground", "village_green"):
            if wid not in rel_used_ways and len(pts) >= 3:
                tris = ear_clip(pts)
                if tris:
                    parks.append(tris)
        elif tags.get("historic") in ("monument", "memorial", "temple", "archaeological_site") or tags.get("amenity") == "place_of_worship" or tags.get("landuse") == "religious":
            if wid not in rel_used_ways and len(pts) >= 3 and "building" not in tags and "building:part" not in tags:
                tris = ear_clip(pts)
                if tris:
                    courtyards.append(tris)
        elif tags.get("barrier") in ("wall", "city_wall") and len(pts) >= 2:
            walls.append({"pts": pts, "h": parse_num(tags.get("height"), 2.3)})

    # 3. Mapped OSM Trees
    for nid, (lat, lon, tags) in nodes.items():
        if tags.get("natural") == "tree":
            x, z = latlon_to_xz(lat, lon, args.lat, args.lon)
            if abs(x) <= args.size * 0.52 and abs(z) <= args.size * 0.52:
                trees.append([x, z, round(4.2 + (abs(hash(nid)) % 5) * 0.55, 2)])

    # Add extra procedural street/park trees where OSM didn't map individual nodes
    import random
    rng = random.Random(20261214)
    for r in roads:
        if r["foot"] == 0 and r["w"] >= 8.0:
            rpts = r["pts"]
            for i in range(len(rpts) - 1):
                ax, az = rpts[i]
                bx, bz = rpts[i + 1]
                dx, dz = bx - ax, bz - az
                seg_len = math.hypot(dx, dz)
                if seg_len < 12.0:
                    continue
                nx, nz = -dz / seg_len, dx / seg_len
                steps = int(seg_len / 22.0)
                for k in range(steps):
                    t = (k + 0.5) / max(1, steps)
                    for side in (-1.0, 1.0):
                        tx = round(ax + dx * t + nx * side * (r["w"] * 0.5 + 1.4), 2)
                        tz = round(az + dz * t + nz * side * (r["w"] * 0.5 + 1.4), 2)
                        if abs(tx) <= args.size * 0.49 and abs(tz) <= args.size * 0.49 and rng.random() < 0.55:
                            trees.append([tx, tz, round(rng.uniform(4.2, 6.2), 2)])

    # Drop outer parent buildings that overlap/enclose smaller building:part meshes (prevents Z-fighting)
    part_centers = [b["center"] for b in buildings if b["is_part"] == 1]
    if part_centers:
        filtered_buildings = []
        for b in buildings:
            if b["is_part"] == 0 and b["area"] > 80.0:
                has_inner_part = any(point_in_poly_2d(pc[0], pc[1], b["ring"]) for pc in part_centers)
                if has_inner_part:
                    continue
            filtered_buildings.append(b)
        buildings = filtered_buildings

    # Filter out any street trees that fall inside building footprints, water ponds, or sports pitches
    def tree_clear(tx, tz):
        for b in buildings:
            cx, cz = b["center"]
            if abs(tx - cx) < 60.0 and abs(tz - cz) < 60.0:
                if point_in_poly_2d(tx, tz, b["ring"]):
                    return False
        for wr in water_rings:
            if point_in_poly_2d(tx, tz, wr):
                return False
        for sr in sport_rings:
            if point_in_poly_2d(tx, tz, sr):
                return False
        return True

    trees = [tr for tr in trees if tree_clear(tr[0], tr[1])]

    # Auto-compute an obstacle-free player spawn near map center (on a road/plaza if possible)
    def dist_pt_seg(px, pz, ax, az, bx, bz):
        dx, dz = bx - ax, bz - az
        l2 = dx * dx + dz * dz
        if l2 < 1e-6:
            return math.hypot(px - ax, pz - az)
        t = max(0.0, min(1.0, ((px - ax) * dx + (pz - az) * dz) / l2))
        return math.hypot(px - (ax + t * dx), pz - (az + t * dz))

    def spawn_clear(px, pz):
        if abs(px) > args.size * 0.45 or abs(pz) > args.size * 0.45:
            return False
        for b in buildings:
            if b["min_h"] > 1.8:
                continue
            cx, cz = b["center"]
            if abs(px - cx) < 65.0 and abs(pz - cz) < 65.0:
                if point_in_poly_2d(px, pz, b["ring"]):
                    return False
                ring = b["ring"]
                for i in range(len(ring)):
                    ax, az = ring[i]
                    bx, bz = ring[(i + 1) % len(ring)]
                    if dist_pt_seg(px, pz, ax, az, bx, bz) < 1.2:
                        return False
        for wr in water_rings:
            if point_in_poly_2d(px, pz, wr):
                return False
        for w in walls:
            wpts = w["pts"]
            for i in range(len(wpts) - 1):
                if dist_pt_seg(px, pz, wpts[i][0], wpts[i][1], wpts[i + 1][0], wpts[i + 1][1]) < 1.2:
                    return False
        return True

    candidates = []
    # Prefer Van Mieu main gate courtyard if inside this region
    for b in buildings:
        if "Văn Miếu Môn" in b.get("name", ""):
            candidates.append((0.0, b["center"][0] + 4.0, b["center"][1] + 22.0))
            break
    # Otherwise pick nearest clean pedestrian / residential road point near map center
    for r in roads:
        for px, pz in r["pts"]:
            d2 = px * px + pz * pz
            if d2 < (args.size * 0.30) ** 2:
                prio = d2 * (0.5 if r["foot"] else 1.0)
                candidates.append((prio, px, pz))
    # Fallback radial grid around origin
    for rad in range(0, 140, 10):
        for ang_deg in range(0, 360, 45):
            a = math.radians(ang_deg)
            candidates.append((1e6 + rad, math.cos(a) * rad, math.sin(a) * rad))
    candidates.sort(key=lambda item: item[0])

    spawn = [0.0, 0.0]
    for _, cx, cz in candidates:
        if spawn_clear(cx, cz):
            spawn = [round(cx, 2), round(cz, 2)]
            break

    # Auto-place Van Mieu steles ONLY if Gieng Thien Quang / Van Mieu exists in this map
    steles = []
    for wr_idx, wr in enumerate(water_rings):
        if len(wr) >= 4:
            wcx = sum(p[0] for p in wr) / len(wr)
            wcz = sum(p[1] for p in wr) / len(wr)
            # Detect Van Mieu's Gieng Thien Quang by proximity to Khue Van Cac
            for b in buildings:
                if "Khuê Văn Các" in b.get("name", "") and math.hypot(wcx - b["center"][0], wcz - b["center"][1]) < 65.0:
                    ang = -0.25
                    dx_v, dz_v = math.cos(ang), math.sin(ang)
                    sx_v, sz_v = -math.sin(ang), math.cos(ang)
                    for ox, oz in [(-28.0, -5.0), (24.0, 4.5)]:
                        for row in range(2):
                            for col in range(10):
                                px = wcx + ox + dx_v * (row * 4.2) + sx_v * (col * 2.6 - 12.0)
                                pz = wcz + oz + dz_v * (row * 4.2) + sz_v * (col * 2.6 - 12.0)
                                steles.append([round(px, 2), round(pz, 2), ang])
                    break
            if steles:
                break

    loc_name = args.name.strip() or f"Lat {args.lat:.4f}, Lon {args.lon:.4f}"

    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    data = {
        "center": [args.lat, args.lon],
        "size_m": args.size,
        "area_km2": round((args.size / 1000.0) ** 2, 2),
        "location_name": loc_name,
        "spawn": spawn,
        "steles": steles,
        "buildings": buildings,
        "roads": roads,
        "parks": parks,
        "pitches": pitches,
        "tracks": tracks,
        "courtyards": courtyards,
        "waters": waters,
        "water_rings": water_rings,
        "walls": walls,
        "trees": trees,
    }
    with open(OUT_PATH, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False)
    print(f"Saved {OUT_PATH} [{loc_name} | spawn={spawn} | steles={len(steles)}]: "
          f"buildings={len(buildings)}, roads={len(roads)}, parks={len(parks)}, "
          f"courtyards={len(courtyards)}, waters={len(waters)}, walls={len(walls)}, trees={len(trees)}, "
          f"size={os.path.getsize(OUT_PATH)/1e6:.2f} MB")


if __name__ == "__main__":
    main()
