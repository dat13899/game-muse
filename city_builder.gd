extends RefCounted
## Generalized F4Map-style OpenStreetMap 3D City Builder:
## - Clean non-overlapping ground/park/courtyard/sidewalk/asphalt layers (zero Z-fighting)
## - Mitered continuous roads, dashed lanes, zebra crosswalks, streetlamps, and stylized cars
## - True 3D volumetric multi-lobe tree crowns (zero flat slivers)
## - Rooftop parapets, penthouses, stainless rooftop tanks, and ornamental roof ridges
## - Data-driven spawn, bounds, pond rims, and optional landmark steles

var grid_buildings: Dictionary = {}
var grid_walls: Dictionary = {}
var grid_waters: Dictionary = {}
var landmarks: Array = []
var rooftop_spots: Array[Vector3] = []
var street_spots: Array[Vector2] = []
var traffic_mm: MultiMesh
var traffic_cars: Array = []
var ramen_pos := Vector3.ZERO
var ramen_label: Label3D
var minimap_tex: ImageTexture
var minimap_half_extent := 600.0
var map_size_m := 1450.0
var area_km2 := 2.10
var location_name := "OSM 3D City"
var spawn_xz := Vector2.ZERO
const CELL_SIZE := 20.0

func _cell_key(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CELL_SIZE), floori(z / CELL_SIZE))

func _add_to_grid(dict: Dictionary, min_x: float, max_x: float, min_z: float, max_z: float, item: Variant) -> void:
	var x0 := floori(min_x / CELL_SIZE)
	var x1 := floori(max_x / CELL_SIZE)
	var z0 := floori(min_z / CELL_SIZE)
	var z1 := floori(max_z / CELL_SIZE)
	for gx in range(x0, x1 + 1):
		for gz in range(z0, z1 + 1):
			var k := Vector2i(gx, gz)
			if not dict.has(k):
				dict[k] = []
			dict[k].append(item)

static func point_in_poly(px: float, pz: float, ring: Array) -> bool:
	var inside := false
	var n := ring.size()
	var j := n - 1
	for i in n:
		var xi: float = ring[i][0]; var zi: float = ring[i][1]
		var xj: float = ring[j][0]; var zj: float = ring[j][1]
		if ((zi > pz) != (zj > pz)) and (px < (xj - xi) * (pz - zi) / ((zj - zi) + 1e-12) + xi):
			inside = not inside
		j = i
	return inside

static func dist_point_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 1e-6:
		return p.distance_to(a)
	var t := clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)

func get_map_half_bound() -> float:
	return map_size_m * 0.49

func is_blocked(x: float, z: float, margin: float = 0.38, y_pos: float = 0.25) -> bool:
	var half_bound := get_map_half_bound()
	if absf(x) > half_bound or absf(z) > half_bound:
		return true
	var k := _cell_key(x, z)
	var p := Vector2(x, z)
	if grid_buildings.has(k):
		for b in grid_buildings[k]:
			if b["min_h"] > 1.8 or y_pos >= b["h"] - 0.35:
				continue
			if x < b["min_x"] - margin or x > b["max_x"] + margin or z < b["min_z"] - margin or z > b["max_z"] + margin:
				continue
			var ring: Array = b["ring"]
			if point_in_poly(x, z, ring):
				return true
			for i in ring.size():
				var a := Vector2(ring[i][0], ring[i][1])
				var c := Vector2(ring[(i + 1) % ring.size()][0], ring[(i + 1) % ring.size()][1])
				if dist_point_seg(p, a, c) < margin:
					return true
	if grid_walls.has(k):
		for seg in grid_walls[k]:
			if y_pos >= seg[2] - 0.25:
				continue
			if dist_point_seg(p, seg[0], seg[1]) < margin + 0.22:
				return true
	return false

func get_step_up_height(x: float, z: float, y_pos: float, margin: float = 0.38) -> float:
	var k := _cell_key(x, z)
	var p := Vector2(x, z)
	var max_step := y_pos + 1.35
	var top := -1.0
	if grid_buildings.has(k):
		for b in grid_buildings[k]:
			if b["min_h"] > 1.8 or y_pos >= b["h"] - 0.35 or b["h"] > max_step:
				continue
			if x < b["min_x"] - margin or x > b["max_x"] + margin or z < b["min_z"] - margin or z > b["max_z"] + margin:
				continue
			var ring: Array = b["ring"]
			var hit := point_in_poly(x, z, ring)
			if not hit:
				for i in ring.size():
					if dist_point_seg(p, Vector2(ring[i][0], ring[i][1]), Vector2(ring[(i + 1) % ring.size()][0], ring[(i + 1) % ring.size()][1])) < margin:
						hit = true; break
			if hit and b["h"] > top:
				top = b["h"]
	if top > 0.0 and not is_blocked(x, z, margin, top + 0.05):
		return top
	return -1.0

func is_in_water(x: float, z: float) -> bool:
	var k := _cell_key(x, z)
	if not grid_waters.has(k):
		return false
	for wr in grid_waters[k]:
		if x < wr["min_x"] or x > wr["max_x"] or z < wr["min_z"] or z > wr["max_z"]:
			continue
		if point_in_poly(x, z, wr["ring"]):
			return true
	return false

func get_floor_height(x: float, z: float, current_y: float) -> float:
	var best_y := 0.26 if is_in_water(x, z) else 0.25
	var k := _cell_key(x, z)
	if grid_buildings.has(k):
		for b in grid_buildings[k]:
			if current_y >= b["h"] - 0.45 and b["h"] > best_y:
				if x >= b["min_x"] - 0.2 and x <= b["max_x"] + 0.2 and z >= b["min_z"] - 0.2 and z <= b["max_z"] + 0.2:
					if point_in_poly(x, z, b["ring"]):
						best_y = b["h"]
	return best_y

func nearest_landmark(x: float, z: float) -> String:
	var best_name := location_name
	var best_d := 160.0 * 160.0
	for lm in landmarks:
		var dx: float = x - lm["pos"].x
		var dz: float = z - lm["pos"].y
		var d2 := dx * dx + dz * dz
		if d2 < best_d:
			best_d = d2
			best_name = lm["name"]
	return best_name

func build_all(parent: Node3D) -> void:
	var txt := FileAccess.get_file_as_string("res://data/hanoi_map.json")
	if txt == "":
		push_error("Failed to read res://data/hanoi_map.json")
		return
	var data: Dictionary = JSON.parse_string(txt)
	map_size_m = float(data.get("size_m", 1450.0))
	area_km2 = float(data.get("area_km2", (map_size_m / 1000.0) * (map_size_m / 1000.0)))
	location_name = str(data.get("location_name", "OSM 3D City"))
	var sp: Array = data.get("spawn", [0.0, 0.0])
	if sp.size() >= 2:
		spawn_xz = Vector2(float(sp[0]), float(sp[1]))

	_build_ground(parent)
	_build_ground_polys(parent, data.get("parks", []), 0.020, 0.00028, 1.0)
	_build_ground_polys(parent, data.get("tracks", []), 0.065, 0.0005, 4.0)
	_build_ground_polys(parent, data.get("pitches", []), 0.080, 0.0005, 3.0)
	_build_ground_polys(parent, data.get("courtyards", []), 0.095, 0.0009, 2.0)
	_build_water(parent, data.get("waters", []), data.get("water_rings", []))
	_build_roads(parent, data.get("roads", []))
	_build_walls(parent, data.get("walls", []))
	_build_buildings(parent, data.get("buildings", []))
	_build_trees(parent, data.get("trees", []), data.get("roads", []))
	_build_street_props(parent, data.get("roads", []))
	_build_street_detail(parent, data.get("roads", []))
	_build_street_labels(parent, data.get("roads", []))
	_build_steles(parent, data.get("steles", []))
	_build_ichiraku_ramen(parent)
	_build_leaf_village(parent)
	_build_minimap_texture(data)

func _build_ground(parent: Node3D) -> void:
	var q := PlaneMesh.new()
	var gsz := maxf(2200.0, map_size_m * 1.65)
	q.size = Vector2(gsz, gsz)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://city_ground.gdshader")
	mat.set_shader_parameter("mode_val", 0.0)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

func _build_ground_polys(parent: Node3D, poly_list: Array, base_y: float, step_y: float, mode_val: float) -> void:
	if poly_list.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p_idx in poly_list.size():
		# Strictly monotonic y per polygon -> zero coplanar Z-fighting
		var y := base_y + float(p_idx) * step_y
		for tri in poly_list[p_idx]:
			var a := Vector3(tri[0][0], y, tri[0][1])
			var b := Vector3(tri[1][0], y, tri[1][1])
			var c := Vector3(tri[2][0], y, tri[2][1])
			st.set_normal(Vector3.UP); st.add_vertex(a)
			st.set_normal(Vector3.UP); st.add_vertex(c)
			st.set_normal(Vector3.UP); st.add_vertex(b)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://city_ground.gdshader")
	mat.set_shader_parameter("mode_val", mode_val)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

func _build_water(parent: Node3D, waters: Array, water_rings: Array) -> void:
	if waters.is_empty():
		return
	# Pond bed above courtyards (0.115), below water surface (0.26)
	var st_bed := SurfaceTool.new(); st_bed.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tris in waters:
		for tri in tris:
			var a := Vector3(tri[0][0], 0.125, tri[0][1])
			var b := Vector3(tri[1][0], 0.125, tri[1][1])
			var c := Vector3(tri[2][0], 0.125, tri[2][1])
			st_bed.set_normal(Vector3.UP); st_bed.add_vertex(a)
			st_bed.set_normal(Vector3.UP); st_bed.add_vertex(c)
			st_bed.set_normal(Vector3.UP); st_bed.add_vertex(b)
	var mat_bed := StandardMaterial3D.new()
	mat_bed.albedo_color = Color(0.38, 0.72, 0.80)
	mat_bed.roughness = 0.85
	mat_bed.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi_bed := MeshInstance3D.new(); mi_bed.mesh = st_bed.commit(); mi_bed.material_override = mat_bed
	mi_bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi_bed)

	# Crisp grey stone pond curb around Gieng Thien Quang, courtyard ponds & Ho Van
	if not water_rings.is_empty():
		var st_rim := SurfaceTool.new(); st_rim.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rim_col := Color(0.68, 0.66, 0.62, 1.0)
		for ring in water_rings:
			var wmin_x := 1e9; var wmax_x := -1e9; var wmin_z := 1e9; var wmax_z := -1e9
			for pt in ring:
				wmin_x = minf(wmin_x, pt[0]); wmax_x = maxf(wmax_x, pt[0])
				wmin_z = minf(wmin_z, pt[1]); wmax_z = maxf(wmax_z, pt[1])
			_add_to_grid(grid_waters, wmin_x, wmax_x, wmin_z, wmax_z, {
				"ring": ring, "min_x": wmin_x, "max_x": wmax_x, "min_z": wmin_z, "max_z": wmax_z
			})
			for i in ring.size():
				var a := Vector2(ring[i][0], ring[i][1])
				var b := Vector2(ring[(i + 1) % ring.size()][0], ring[(i + 1) % ring.size()][1])
				var dir := b - a
				var ln := dir.length()
				if ln < 0.2:
					continue
				var n := Vector2(-dir.y, dir.x) / ln * 0.28
				var b0 := Vector3(a.x - n.x, 0.10, a.y - n.y)
				var b1 := Vector3(a.x + n.x, 0.10, a.y + n.y)
				var b2 := Vector3(b.x + n.x, 0.10, b.y + n.y)
				var b3 := Vector3(b.x - n.x, 0.10, b.y - n.y)
				var t0 := b0 + Vector3(0, 0.28, 0); var t1 := b1 + Vector3(0, 0.28, 0)
				var t2 := b2 + Vector3(0, 0.28, 0); var t3 := b3 + Vector3(0, 0.28, 0)
				_emit_quad(st_rim, b1, b2, t2, t1, rim_col)
				_emit_quad(st_rim, b3, b0, t0, t3, rim_col)
				_emit_quad(st_rim, t0, t1, t2, t3, rim_col)
		var mat_rim := StandardMaterial3D.new()
		mat_rim.albedo_color = Color(0.68, 0.66, 0.62)
		mat_rim.roughness = 0.88
		var mi_rim := MeshInstance3D.new(); mi_rim.mesh = st_rim.commit(); mi_rim.material_override = mat_rim
		parent.add_child(mi_rim)

	# Water surface
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tris in waters:
		for tri in tris:
			var a := Vector3(tri[0][0], 0.26, tri[0][1])
			var b := Vector3(tri[1][0], 0.26, tri[1][1])
			var c := Vector3(tri[2][0], 0.26, tri[2][1])
			st.set_normal(Vector3.UP); st.set_uv(Vector2(a.x * 0.1, a.z * 0.1)); st.add_vertex(a)
			st.set_normal(Vector3.UP); st.set_uv(Vector2(c.x * 0.1, c.z * 0.1)); st.add_vertex(c)
			st.set_normal(Vector3.UP); st.set_uv(Vector2(b.x * 0.1, b.z * 0.1)); st.add_vertex(b)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://water_diorama.gdshader")
	mat.set_shader_parameter("shallow_col", Color(0.46, 0.82, 0.90))
	mat.set_shader_parameter("deep_col", Color(0.28, 0.68, 0.82))
	mat.set_shader_parameter("depth_range", 0.24)
	mat.set_shader_parameter("foam_depth", 0.03)
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)

func _add_ribbon_strip(st: SurfaceTool, pts: Array, half_w: float, y: float, col: Color) -> void:
	# Continuous mitered polyline strip (zero overlapping joint octagons, zero Z-fighting!)
	var clean: Array = []
	for p_raw in pts:
		var p := Vector2(p_raw[0], p_raw[1])
		if clean.is_empty() or clean[-1].distance_to(p) > 0.08:
			clean.append(p)
	var n_pts := clean.size()
	if n_pts < 2:
		return

	var left_pts: Array = []
	var right_pts: Array = []
	var cum_lens: Array = [0.0]
	for i in n_pts:
		if i > 0:
			cum_lens.append(cum_lens[-1] + clean[i].distance_to(clean[i - 1]))
		var n_miter := Vector2.ZERO
		if i == 0:
			var d: Vector2 = (clean[1] - clean[0]).normalized()
			n_miter = Vector2(-d.y, d.x) * half_w
		elif i == n_pts - 1:
			var d: Vector2 = (clean[n_pts - 1] - clean[n_pts - 2]).normalized()
			n_miter = Vector2(-d.y, d.x) * half_w
		else:
			var d0: Vector2 = (clean[i] - clean[i - 1]).normalized()
			var d1: Vector2 = (clean[i + 1] - clean[i]).normalized()
			var n0 := Vector2(-d0.y, d0.x)
			var n1 := Vector2(-d1.y, d1.x)
			var avg := n0 + n1
			if avg.length_squared() < 0.01:
				n_miter = n0 * half_w
			else:
				avg = avg.normalized()
				var denom := maxf(0.45, avg.dot(n0))
				n_miter = avg * minf(half_w / denom, half_w * 1.8)
		left_pts.append(Vector3(clean[i].x - n_miter.x, y, clean[i].y - n_miter.y))
		right_pts.append(Vector3(clean[i].x + n_miter.x, y, clean[i].y + n_miter.y))

	for i in n_pts - 1:
		var p0: Vector3 = left_pts[i]
		var p1: Vector3 = right_pts[i]
		var p2: Vector3 = right_pts[i + 1]
		var p3: Vector3 = left_pts[i + 1]
		var u0: float = cum_lens[i]
		var u1: float = cum_lens[i + 1]
		st.set_color(col); st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, u0)); st.add_vertex(p0)
		st.set_color(col); st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, u1)); st.add_vertex(p2)
		st.set_color(col); st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, u0)); st.add_vertex(p1)
		st.set_color(col); st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, u0)); st.add_vertex(p0)
		st.set_color(col); st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0, u1)); st.add_vertex(p3)
		st.set_color(col); st.set_normal(Vector3.UP); st.set_uv(Vector2(1.0, u1)); st.add_vertex(p2)

func _build_roads(parent: Node3D, roads: Array) -> void:
	if roads.is_empty():
		return
	var st_curb := SurfaceTool.new(); st_curb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_foot := SurfaceTool.new(); st_foot.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_road := SurfaceTool.new(); st_road.begin(Mesh.PRIMITIVE_TRIANGLES)

	var foot_i := 0
	var minor_i := 0
	var major_i := 0
	for r_idx in roads.size():
		var r: Dictionary = roads[r_idx]
		var pts: Array = r["pts"]
		var w: float = r["w"]
		var is_foot: int = r["foot"]
		var is_major: int = r.get("major", 0)
		if r.get("name", "") != "" and pts.size() > 0:
			var mp: Array = pts[pts.size() / 2]
			landmarks.append({"name": r["name"], "pos": Vector2(mp[0], mp[1])})

		if is_foot == 1:
			var fy := 0.145 + float(foot_i) * 0.00004
			foot_i += 1
			_add_ribbon_strip(st_foot, pts, w * 0.5, fy, Color(0.84, 0.81, 0.75, 0.2))
		elif is_major == 1:
			var cy := 0.120 + float(major_i) * 0.00004
			var ry := 0.215 + float(major_i) * 0.00004
			major_i += 1
			_add_ribbon_strip(st_curb, pts, w * 0.5 + 0.9, cy, Color(0.76, 0.75, 0.72, 1.0))
			_add_ribbon_strip(st_road, pts, w * 0.5, ry, Color(0.55, 0.57, 0.60, 1.0))
		else:
			var cy := 0.118 + float(minor_i) * 0.00003
			var ry := 0.180 + float(minor_i) * 0.00003
			minor_i += 1
			_add_ribbon_strip(st_curb, pts, w * 0.5 + 0.7, cy, Color(0.76, 0.75, 0.72, 1.0))
			_add_ribbon_strip(st_road, pts, w * 0.5, ry, Color(0.15, 0.57, 0.60, 1.0))

	var mat_curb := StandardMaterial3D.new()
	mat_curb.vertex_color_use_as_albedo = true; mat_curb.roughness = 0.94; mat_curb.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi_c := MeshInstance3D.new(); mi_c.mesh = st_curb.commit(); mi_c.material_override = mat_curb
	mi_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(mi_c)

	var mat_road := ShaderMaterial.new()
	mat_road.shader = load("res://road_diorama.gdshader")
	for st_item in [st_foot, st_road]:
		var mi := MeshInstance3D.new(); mi.mesh = st_item.commit(); mi.material_override = mat_road
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(mi)

func _build_walls(parent: Node3D, walls: Array) -> void:
	if walls.is_empty():
		return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall_col := Color(0.74, 0.34, 0.26, 0.2)
	var cap_col := Color(0.56, 0.24, 0.18, 0.2)
	var hw := 0.24
	for wobj in walls:
		var pts: Array = wobj["pts"]
		var h: float = wobj["h"]
		for i in pts.size() - 1:
			var a := Vector2(pts[i][0], pts[i][1])
			var b := Vector2(pts[i + 1][0], pts[i + 1][1])
			_add_to_grid(grid_walls, minf(a.x, b.x) - 0.5, maxf(a.x, b.x) + 0.5, minf(a.y, b.y) - 0.5, maxf(a.y, b.y) + 0.5, [a, b, h])
			var dir := b - a; var ln := dir.length()
			if ln < 0.05:
				continue
			var n := Vector2(-dir.y, dir.x) / ln * hw
			var b0 := Vector3(a.x - n.x, 0.0, a.y - n.y); var b1 := Vector3(a.x + n.x, 0.0, a.y + n.y)
			var b2 := Vector3(b.x + n.x, 0.0, b.y + n.y); var b3 := Vector3(b.x - n.x, 0.0, b.y - n.y)
			var t0 := b0 + Vector3(0, h, 0); var t1 := b1 + Vector3(0, h, 0)
			var t2 := b2 + Vector3(0, h, 0); var t3 := b3 + Vector3(0, h, 0)
			_emit_quad(st, b1, b2, t2, t1, wall_col)
			_emit_quad(st, b3, b0, t0, t3, wall_col)
			_emit_quad(st, t0, t1, t2, t3, cap_col)

	var mat := ShaderMaterial.new()
	mat.shader = load("res://city_building.gdshader")
	var mi := MeshInstance3D.new(); mi.mesh = st.commit(); mi.material_override = mat
	parent.add_child(mi)

func _emit_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	# Godot front-face winding is CW: (a, b, c) + (a, c, d); outward normal = (c - a) x (b - a)
	var n := (c - a).cross(b - a).normalized()
	if n.length_squared() < 0.001:
		n = Vector3.UP
	st.set_color(col); st.set_normal(n); st.add_vertex(a)
	st.set_color(col); st.set_normal(n); st.add_vertex(b)
	st.set_color(col); st.set_normal(n); st.add_vertex(c)
	st.set_color(col); st.set_normal(n); st.add_vertex(a)
	st.set_color(col); st.set_normal(n); st.add_vertex(c)
	st.set_color(col); st.set_normal(n); st.add_vertex(d)

func _add_box(st: SurfaceTool, center: Vector3, size: Vector3, col: Color) -> void:
	var hx := size.x * 0.5; var hy := size.y * 0.5; var hz := size.z * 0.5
	var p000 := center + Vector3(-hx, -hy, -hz); var p100 := center + Vector3(hx, -hy, -hz)
	var p101 := center + Vector3(hx, -hy, hz);  var p001 := center + Vector3(-hx, -hy, hz)
	var p010 := center + Vector3(-hx, hy, -hz);  var p110 := center + Vector3(hx, hy, -hz)
	var p111 := center + Vector3(hx, hy, hz);   var p011 := center + Vector3(-hx, hy, hz)
	_emit_quad(st, p101, p001, p011, p111, col)
	_emit_quad(st, p000, p100, p110, p010, col)
	_emit_quad(st, p001, p000, p010, p011, col)
	_emit_quad(st, p100, p101, p111, p110, col)
	_emit_quad(st, p111, p011, p010, p110, col)

func _build_buildings(parent: Node3D, buildings: Array) -> void:
	if buildings.is_empty():
		return
	# 4x4 spatial chunking so Vulkan Mobile frustum-culls off-screen geometry & shadows
	const CHUNKS := 4
	var st_chunks: Dictionary = {}
	var st_tanks := SurfaceTool.new(); st_tanks.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_sz := maxf(400.0, map_size_m * 0.52)

	for b_idx in buildings.size():
		var b: Dictionary = buildings[b_idx]
		var ring: Array = b["ring"]
		var tris: Array = b["tris"]
		var h: float = b["h"]
		var min_h: float = b["min_h"]
		var wc: Array = b["wall_col"]
		var rc: Array = b["roof_col"]
		var hist: int = b["historic"]
		var rshape: String = b["roof_shape"]
		var rh: float = b["roof_h"]
		var center: Array = b["center"]
		var area: float = b.get("area", 100.0)

		var gx := clampi(int((center[0] + half_sz) / (half_sz * 2.0) * CHUNKS), 0, CHUNKS - 1)
		var gz := clampi(int((center[1] + half_sz) / (half_sz * 2.0) * CHUNKS), 0, CHUNKS - 1)
		var ck := Vector2i(gx, gz)
		if not st_chunks.has(ck):
			var nst := SurfaceTool.new(); nst.begin(Mesh.PRIMITIVE_TRIANGLES)
			st_chunks[ck] = nst
		var st: SurfaceTool = st_chunks[ck]

		var w_col := Color(wc[0], wc[1], wc[2], 0.2 if hist == 1 else 1.0)
		var r_col := Color(rc[0], rc[1], rc[2], 1.0)
		if hist == 0:
			var wall_pal := [Color(0.96, 0.84, 0.62), Color(0.94, 0.72, 0.55), Color(0.72, 0.82, 0.90), Color(0.98, 0.90, 0.74), Color(0.80, 0.88, 0.72), Color(0.92, 0.76, 0.80), Color(0.98, 0.80, 0.48), Color(0.78, 0.80, 0.92)]
			var roof_pal := [Color(0.62, 0.24, 0.16), Color(0.30, 0.38, 0.52), Color(0.18, 0.48, 0.46), Color(0.55, 0.32, 0.20), Color(0.42, 0.26, 0.38)]
			w_col = wall_pal[b_idx % wall_pal.size()]
			r_col = roof_pal[b_idx % roof_pal.size()]

		if b.get("name", "") != "":
			landmarks.append({"name": b["name"], "pos": Vector2(center[0], center[1])})
		if min_h < 0.2 and h >= 4.2 and h <= 11.5 and area >= 55.0 and rshape == "flat":
			if point_in_poly(center[0], center[1], ring):
				rooftop_spots.append(Vector3(center[0], h, center[1]))

		var min_x := 1e9; var max_x := -1e9; var min_z := 1e9; var max_z := -1e9
		for pt in ring:
			min_x = minf(min_x, pt[0]); max_x = maxf(max_x, pt[0])
			min_z = minf(min_z, pt[1]); max_z = maxf(max_z, pt[1])
		_add_to_grid(grid_buildings, min_x, max_x, min_z, max_z, {
			"ring": ring, "min_x": min_x, "max_x": max_x, "min_z": min_z, "max_z": max_z, "min_h": min_h, "h": h
		})

		# Vertical walls
		var rn := ring.size()
		for i in rn:
			var p0: Array = ring[i]; var p1: Array = ring[(i + 1) % rn]
			_emit_quad(st, Vector3(p0[0], min_h, p0[1]), Vector3(p1[0], min_h, p1[1]),
				Vector3(p1[0], h, p1[1]), Vector3(p0[0], h, p0[1]), w_col)

		# Roof geometry + parapets + rooftop details
		if rh > 0.2 and rshape in ["hipped", "pyramidal", "gabled"]:
			var apex := Vector3(center[0], h + rh, center[1])
			var eave_scale := 1.06 if hist == 1 else 1.02
			for i in rn:
				var p0: Array = ring[i]; var p1: Array = ring[(i + 1) % rn]
				var va := Vector3(center[0] + (p0[0] - center[0]) * eave_scale, h, center[1] + (p0[1] - center[1]) * eave_scale)
				var vb := Vector3(center[0] + (p1[0] - center[0]) * eave_scale, h, center[1] + (p1[1] - center[1]) * eave_scale)
				var n := (apex - va).cross(vb - va).normalized()
				if n.y < 0.0: n = -n
				st.set_color(r_col); st.set_normal(n); st.add_vertex(va)
				st.set_color(r_col); st.set_normal(n); st.add_vertex(vb)
				st.set_color(r_col); st.set_normal(n); st.add_vertex(apex)
			if hist == 1:
				_add_box(st, apex + Vector3(0.0, 0.06, 0.0), Vector3(0.45, 0.24, 0.45), Color(0.88, 0.74, 0.42, 0.2))
		else:
			for tri in tris:
				var a := Vector3(tri[0][0], h, tri[0][1])
				var b_pt := Vector3(tri[1][0], h, tri[1][1])
				var c := Vector3(tri[2][0], h, tri[2][1])
				st.set_color(r_col); st.set_normal(Vector3.UP); st.add_vertex(a)
				st.set_color(r_col); st.set_normal(Vector3.UP); st.add_vertex(b_pt)
				st.set_color(r_col); st.set_normal(Vector3.UP); st.add_vertex(c)

			if area > 48.0 and hist == 0:
				var par_col := Color(wc[0] * 0.92, wc[1] * 0.92, wc[2] * 0.92, 1.0)
				for i in rn:
					var p0: Array = ring[i]; var p1: Array = ring[(i + 1) % rn]
					var pa := Vector2(p0[0], p0[1]); var pb := Vector2(p1[0], p1[1])
					if pa.distance_to(pb) < 1.5:
						continue
					var dir := (pb - pa).normalized()
					var inn := Vector2(dir.y, -dir.x) * 0.24
					var a0 := Vector3(pa.x, h, pa.y); var a1 := Vector3(pb.x, h, pb.y)
					var a2 := Vector3(pb.x, h + 0.42, pb.y); var a3 := Vector3(pa.x, h + 0.42, pa.y)
					_emit_quad(st, a0, a1, a2, a3, par_col)
					var t0 := a3; var t1 := a2; var t2 := a2 + Vector3(inn.x, 0, inn.y); var t3 := a3 + Vector3(inn.x, 0, inn.y)
					_emit_quad(st, t1, t0, t3, t2, par_col)
				if b_idx % 2 == 0 and area > 70.0:
					_add_box(st, Vector3(center[0], h + 0.75, center[1]), Vector3(2.2, 1.5, 2.2), par_col)
				if b_idx % 3 == 1:
					_add_box(st_tanks, Vector3(center[0] + 1.0, h + 0.65, center[1] - 0.6), Vector3(1.1, 0.95, 1.8), Color(0.84, 0.87, 0.90))

	var mat := ShaderMaterial.new(); mat.shader = load("res://city_building.gdshader")
	for ck in st_chunks:
		var mi := MeshInstance3D.new(); mi.mesh = st_chunks[ck].commit(); mi.material_override = mat
		mi.visibility_range_end = 650.0
		parent.add_child(mi)

	var mat_tank := StandardMaterial3D.new()
	mat_tank.albedo_color = Color(0.82, 0.86, 0.90); mat_tank.metallic = 0.65; mat_tank.roughness = 0.28
	var mi_t := MeshInstance3D.new(); mi_t.mesh = st_tanks.commit(); mi_t.material_override = mat_tank
	mi_t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi_t.visibility_range_end = 260.0
	parent.add_child(mi_t)

func _build_trees(parent: Node3D, trees: Array, roads: Array = []) -> void:
	if trees.is_empty():
		return
	# Sprint 105: plant extra street trees along major roads (double density)
	var extra: Array = []
	var rng105 := RandomNumberGenerator.new(); rng105.seed = 105105
	for r in roads:
		if extra.size() >= 1650:
			break
		if r.get("major", 0) != 1 and rng105.randf() > 0.9:
			continue
		var pts: Array = r["pts"]; var w: float = r["w"]
		for i in pts.size() - 1:
			if extra.size() >= 1650:
				break
			var a := Vector2(pts[i][0], pts[i][1]); var b := Vector2(pts[i + 1][0], pts[i + 1][1])
			var seg := b - a; var seg_len := seg.length()
			if seg_len < 18.0:
				continue
			var dir := seg / seg_len
			var perp := Vector2(-dir.y, dir.x)
			var steps := int(seg_len / 17.0)
			for k in steps:
				var side := 1.0 if (k + i) % 2 == 0 else -1.0
				var p := a + dir * (float(k) * 17.0 + 6.0) + perp * side * (w * 0.5 + 2.6)
				if is_blocked(p.x, p.y, 1.2) or is_in_water(p.x, p.y):
					continue
				extra.append([p.x, p.y, rng105.randf_range(6.5, 10.5)])
	trees = trees + extra
	print("TREES total=", trees.size(), " extra=", extra.size())
	var bark_tex := load("res://textures/bark_clean.png") as Texture2D
	var mat_bark := StandardMaterial3D.new()
	if bark_tex:
		mat_bark.albedo_texture = bark_tex
	mat_bark.roughness = 0.94

	var cy := CylinderMesh.new()
	cy.top_radius = 0.10; cy.bottom_radius = 0.30; cy.height = 1.0; cy.radial_segments = 8
	cy.material = mat_bark

	# Low-poly 3D multi-lobe volumetric crown (144 tris vs 480: 3.3x faster with smooth wrap shading)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lobe_specs: Array = []
	var lrng := RandomNumberGenerator.new(); lrng.seed = 4242
	lobe_specs.append([Vector3(0.0, 0.78, 0.0), Vector3(1.15, 0.95, 1.15)])
	for li in 12:
		var lang := TAU * float(li) / 12.0 + lrng.randf_range(-0.2, 0.2)
		var lrad := lrng.randf_range(0.45, 0.78)
		lobe_specs.append([Vector3(cos(lang) * lrad, lrng.randf_range(0.30, 0.85), sin(lang) * lrad), Vector3.ONE * lrng.randf_range(0.55, 0.85)])
	for ls in lobe_specs:
		var off: Vector3 = ls[0]; var sc: Vector3 = ls[1]
		var rings := 3; var segs := 7
		for r_i in rings:
			var p0 := float(r_i) / rings * PI
			var p1 := float(r_i + 1) / rings * PI
			for s_i in segs:
				var t0 := float(s_i) / segs * TAU
				var t1 := float(s_i + 1) / segs * TAU
				var v00 := Vector3(sin(p0)*cos(t0)*0.5*sc.x, cos(p0)*0.5*sc.y, sin(p0)*sin(t0)*0.5*sc.z) + off
				var v10 := Vector3(sin(p1)*cos(t0)*0.5*sc.x, cos(p1)*0.5*sc.y, sin(p1)*sin(t0)*0.5*sc.z) + off
				var v11 := Vector3(sin(p1)*cos(t1)*0.5*sc.x, cos(p1)*0.5*sc.y, sin(p1)*sin(t1)*0.5*sc.z) + off
				var v01 := Vector3(sin(p0)*cos(t1)*0.5*sc.x, cos(p0)*0.5*sc.y, sin(p0)*sin(t1)*0.5*sc.z) + off
				st.add_vertex(v00); st.add_vertex(v01); st.add_vertex(v11)
				st.add_vertex(v00); st.add_vertex(v11); st.add_vertex(v10)

	var far_st := SurfaceTool.new(); far_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for plane_i in 2:
		var ang := float(plane_i) * PI * 0.5
		var dx := Vector3(cos(ang), 0.0, sin(ang))
		var corners := [Vector3(-dx.x, 0.0, -dx.z), Vector3(dx.x, 0.0, dx.z), Vector3(dx.x, 1.0, dx.z), Vector3(-dx.x, 1.0, -dx.z)]
		var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for vi in [0, 1, 2, 0, 2, 3]:
			far_st.set_uv(uvs[vi]); far_st.add_vertex(corners[vi])
	var far_meshes: Array = []
	for tex_path in ["res://textures/tree_far_anime.png", "res://textures/tree_far_leaf.png", "res://textures/tree_far_pine.png"]:
		var mat_far := ShaderMaterial.new()
		mat_far.shader = load("res://tree_far.gdshader")
		mat_far.set_shader_parameter("albedo_tex", load(tex_path))
		var fm := far_st.commit()
		fm.surface_set_material(0, mat_far)
		far_meshes.append(fm)
	var mat_crown := ShaderMaterial.new()
	mat_crown.shader = load("res://tree_crown.gdshader")
	mat_crown.set_shader_parameter("leaf_tex", load("res://textures/tree_far_leaf.png"))
	var crown_mesh := st.commit()
	crown_mesh.surface_set_material(0, mat_crown)

	# 4x4 spatial chunking for trees so off-screen & distant tree shadows are frustum-culled
	const TCHUNKS := 12
	var half_sz := maxf(400.0, map_size_m * 0.52)
	var chunk_buckets: Dictionary = {}
	for i in trees.size():
		var tr: Array = trees[i]
		var gx := clampi(int((tr[0] + half_sz) / (half_sz * 2.0) * TCHUNKS), 0, TCHUNKS - 1)
		var gz := clampi(int((tr[1] + half_sz) / (half_sz * 2.0) * TCHUNKS), 0, TCHUNKS - 1)
		var ck := Vector2i(gx, gz)
		if not chunk_buckets.has(ck):
			chunk_buckets[ck] = []
		chunk_buckets[ck].append([i, tr])

	for ck in chunk_buckets:
		var items: Array = chunk_buckets[ck]
		var mm_t := MultiMesh.new(); mm_t.transform_format = MultiMesh.TRANSFORM_3D; mm_t.mesh = cy; mm_t.instance_count = items.size()
		var mm_c := MultiMesh.new(); mm_c.transform_format = MultiMesh.TRANSFORM_3D; mm_c.use_colors = true; mm_c.mesh = crown_mesh; mm_c.instance_count = items.size()
		var far_buckets: Array = [[], [], []]
		for j in items.size():
			var fidx: int = items[j][0]
			far_buckets[1].append(j)
		for j in items.size():
			var idx: int = items[j][0]
			var tr: Array = items[j][1]
			var tx: float = tr[0]; var tz: float = tr[1]; var th: float = tr[2]
			var trunk_h := th * 0.45
			mm_t.set_instance_transform(j, Transform3D(Basis().scaled(Vector3(1.0, trunk_h, 1.0)), Vector3(tx, trunk_h * 0.5, tz)))
			var cs := th * 0.52
			var rng := RandomNumberGenerator.new(); rng.seed = idx * 7919 + 13
			var tilt := Basis(Vector3.RIGHT, rng.randf_range(-0.06, 0.06)) * Basis(Vector3.FORWARD, rng.randf_range(-0.06, 0.06))
			mm_c.set_instance_transform(j, Transform3D((Basis(Vector3.UP, float(idx) * 1.37) * tilt).scaled(Vector3(cs * rng.randf_range(0.9, 1.18), cs * rng.randf_range(0.92, 1.22), cs * rng.randf_range(0.9, 1.18))), Vector3(tx, trunk_h, tz)))
			var col105 := Color(1.0, 0.62, 0.72) if idx % 9 == 4 else Color(rng.randf_range(0.82, 1.12), rng.randf_range(0.95, 1.18), rng.randf_range(0.78, 1.0))
			mm_c.set_instance_color(j, col105)
			items[j].append(col105)
			items[j].append(Transform3D(Basis(Vector3.UP, float(idx) * 1.37).scaled(Vector3(cs * 1.55, th, cs * 1.55)), Vector3(tx, 0.0, tz)))
		var mmi_t := MultiMeshInstance3D.new(); mmi_t.multimesh = mm_t
		mmi_t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi_t.visibility_range_end = 160.0
		parent.add_child(mmi_t)
		var mmi_c := MultiMeshInstance3D.new(); mmi_c.multimesh = mm_c
		mmi_c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi_c.visibility_range_end = 150.0
		parent.add_child(mmi_c)
		for fb in 3:
			var bucket: Array = far_buckets[fb]
			if bucket.is_empty():
				continue
			var mm_f := MultiMesh.new(); mm_f.transform_format = MultiMesh.TRANSFORM_3D; mm_f.use_colors = true; mm_f.mesh = far_meshes[fb]; mm_f.instance_count = bucket.size()
			for bj in bucket.size():
				var item: Array = items[bucket[bj]]
				mm_f.set_instance_color(bj, item[2])
				mm_f.set_instance_transform(bj, item[3])
			var mmi_f := MultiMeshInstance3D.new(); mmi_f.multimesh = mm_f
			mmi_f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi_f.visibility_range_begin = 140.0
			mmi_f.visibility_range_end = 520.0
			parent.add_child(mmi_f)

func _build_street_props(parent: Node3D, roads: Array) -> void:
	# Streetlamps & stylized parked cars along major Hanoi streets (MultiMesh)
	var lamp_xforms: Array = []
	var car_xforms: Array = []
	var car_cols: Array = []
	var palette := [
		Color(0.86, 0.88, 0.90), Color(0.82, 0.24, 0.22), Color(0.24, 0.46, 0.72),
		Color(0.24, 0.56, 0.38), Color(0.90, 0.72, 0.24), Color(0.26, 0.28, 0.32)
	]
	var seed_i := 0
	for r in roads:
		if r.get("major", 0) != 1:
			continue
		var pts: Array = r["pts"]
		var w: float = r["w"]
		for i in pts.size() - 1:
			var a := Vector2(pts[i][0], pts[i][1])
			var b := Vector2(pts[i + 1][0], pts[i + 1][1])
			var d := b - a; var ln := d.length()
			if ln < 10.0:
				continue
			var dir := d / ln
			var n := Vector2(-dir.y, dir.x)
			var yaw := atan2(-dir.x, -dir.y)
			if ln >= 26.0 and traffic_cars.size() < 32:
				var lane_off := n * (w * 0.25)
				var mid_p := a + d * 0.5 + lane_off
				if not is_blocked(mid_p.x, mid_p.y, 1.2):
					traffic_cars.append({
						"a": a + lane_off, "b": b + lane_off, "len": ln, "yaw": yaw,
						"t": fmod(float(traffic_cars.size()) * 0.37, 1.0),
						"spd": 6.5 + float(traffic_cars.size() % 4) * 1.4,
						"col": palette[traffic_cars.size() % palette.size()],
					})
			var count := maxi(1, int(ln / 18.0))
			for k in count:
				seed_i += 1
				var t := (float(k) + 0.5) / float(count)
				var side := 1.0 if seed_i % 2 == 0 else -1.0
				var lp := a + d * t + n * side * (w * 0.5 + 0.65)
				lamp_xforms.append(Transform3D(Basis(Vector3.UP, yaw + (PI * 0.5 if side > 0 else -PI * 0.5)), Vector3(lp.x, 0.14, lp.y)))
				if seed_i % 2 == 0:
					var cp := a + d * t + n * (-side) * (w * 0.26)
					if not is_blocked(cp.x, cp.y, 1.0):
						car_xforms.append(Transform3D(Basis(Vector3.UP, yaw), Vector3(cp.x, 0.24, cp.y)))
						car_cols.append(palette[seed_i % palette.size()])
				if k == 0 and ln > 16.0:
					var sp_pt := a + d * 0.5
					if not is_blocked(sp_pt.x, sp_pt.y, 1.6) and not is_in_water(sp_pt.x, sp_pt.y):
						street_spots.append(sp_pt)

	if not lamp_xforms.is_empty():
		var st_p := SurfaceTool.new(); st_p.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_box(st_p, Vector3(0.0, 2.3, 0.0), Vector3(0.14, 4.6, 0.14), Color(0.24, 0.28, 0.32))
		_add_box(st_p, Vector3(0.0, 4.6, 0.45), Vector3(0.12, 0.12, 1.0), Color(0.24, 0.28, 0.32))
		var mp := StandardMaterial3D.new(); mp.albedo_color = Color(0.24, 0.28, 0.32); mp.roughness = 0.7
		var pm := st_p.commit(); pm.surface_set_material(0, mp)
		var mm_p := MultiMesh.new(); mm_p.transform_format = MultiMesh.TRANSFORM_3D; mm_p.mesh = pm; mm_p.instance_count = lamp_xforms.size()

		var b_mesh := BoxMesh.new(); b_mesh.size = Vector3(0.32, 0.16, 0.48)
		var mb := StandardMaterial3D.new(); mb.albedo_color = Color(1.0, 0.92, 0.70); mb.emission_enabled = true; mb.emission = Color(1.0, 0.88, 0.55); mb.emission_energy_multiplier = 1.4
		b_mesh.material = mb
		var mm_b := MultiMesh.new(); mm_b.transform_format = MultiMesh.TRANSFORM_3D; mm_b.mesh = b_mesh; mm_b.instance_count = lamp_xforms.size()

		for i in lamp_xforms.size():
			mm_p.set_instance_transform(i, lamp_xforms[i])
			mm_b.set_instance_transform(i, lamp_xforms[i] * Transform3D(Basis(), Vector3(0.0, 4.5, 0.88)))
		var mmi_p := MultiMeshInstance3D.new(); mmi_p.multimesh = mm_p
		mmi_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi_p.visibility_range_end = 220.0
		parent.add_child(mmi_p)
		var mmi_b := MultiMeshInstance3D.new(); mmi_b.multimesh = mm_b
		mmi_b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi_b.visibility_range_end = 200.0
		parent.add_child(mmi_b)

	if not car_xforms.is_empty():
		var st_c := SurfaceTool.new(); st_c.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_box(st_c, Vector3(0.0, 0.48, 0.0), Vector3(1.75, 0.65, 3.8), Color(1, 1, 1))
		_add_box(st_c, Vector3(0.0, 1.02, 0.15), Vector3(1.50, 0.52, 2.0), Color(0.88, 0.92, 0.96))
		var mc := StandardMaterial3D.new(); mc.vertex_color_use_as_albedo = true; mc.roughness = 0.35; mc.metallic = 0.25
		var cm := st_c.commit(); cm.surface_set_material(0, mc)
		var mm_car := MultiMesh.new(); mm_car.transform_format = MultiMesh.TRANSFORM_3D; mm_car.use_colors = true; mm_car.mesh = cm
		mm_car.instance_count = car_xforms.size()
		for i in car_xforms.size():
			mm_car.set_instance_transform(i, car_xforms[i])
			mm_car.set_instance_color(i, car_cols[i])
		var mmi_car := MultiMeshInstance3D.new(); mmi_car.multimesh = mm_car
		mmi_car.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi_car.visibility_range_end = 300.0
		parent.add_child(mmi_car)

		if not traffic_cars.is_empty():
			traffic_mm = MultiMesh.new()
			traffic_mm.transform_format = MultiMesh.TRANSFORM_3D
			traffic_mm.use_colors = true
			traffic_mm.mesh = cm
			traffic_mm.instance_count = traffic_cars.size()
			for ti in traffic_cars.size():
				var tc: Dictionary = traffic_cars[ti]
				var p2: Vector2 = tc["a"].lerp(tc["b"], tc["t"])
				traffic_mm.set_instance_transform(ti, Transform3D(Basis(Vector3.UP, tc["yaw"]), Vector3(p2.x, 0.25, p2.y)))
				traffic_mm.set_instance_color(ti, tc["col"])
			var mmi_tr := MultiMeshInstance3D.new(); mmi_tr.multimesh = traffic_mm
			mmi_tr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mmi_tr.visibility_range_end = 360.0
			parent.add_child(mmi_tr)

func update_traffic(dt: float) -> void:
	if traffic_mm == null or traffic_cars.is_empty():
		return
	for i in traffic_cars.size():
		var tc: Dictionary = traffic_cars[i]
		tc["t"] = fmod(tc["t"] + (tc["spd"] / maxf(1.0, tc["len"])) * dt, 1.0)
		var p2: Vector2 = tc["a"].lerp(tc["b"], tc["t"])
		traffic_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, tc["yaw"]), Vector3(p2.x, 0.25, p2.y)))

func _build_ichiraku_ramen(parent: Node3D) -> void:
	var xz := find_clear_ground(spawn_xz + Vector2(7.0, -5.5), 2.5, 24.0)
	var fy := get_floor_height(xz.x, xz.y, 0.3)
	ramen_pos = Vector3(xz.x, fy, xz.y)

	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_box(st, Vector3(0.0, 0.50, 0.0), Vector3(3.2, 1.0, 2.0), Color(0.58, 0.36, 0.20))   # wood counter
	_add_box(st, Vector3(0.0, 2.45, 0.0), Vector3(3.5, 0.45, 2.4), Color(0.82, 0.20, 0.18))  # red roof awning
	_add_box(st, Vector3(-1.45, 1.45, -0.85), Vector3(0.18, 2.0, 0.18), Color(0.36, 0.22, 0.14))
	_add_box(st, Vector3(1.45, 1.45, -0.85), Vector3(0.18, 2.0, 0.18), Color(0.36, 0.22, 0.14))
	_add_box(st, Vector3(-1.45, 1.45, 0.85), Vector3(0.18, 2.0, 0.18), Color(0.36, 0.22, 0.14))
	_add_box(st, Vector3(1.45, 1.45, 0.85), Vector3(0.18, 2.0, 0.18), Color(0.36, 0.22, 0.14))
	_add_box(st, Vector3(0.0, 1.95, 0.92), Vector3(2.6, 0.55, 0.08), Color(0.95, 0.90, 0.80))   # noren curtain
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true; mat.roughness = 0.82
	var mesh := st.commit(); mesh.surface_set_material(0, mat)

	var stall := MeshInstance3D.new(); stall.mesh = mesh; stall.position = ramen_pos
	stall.visibility_range_end = 240.0
	parent.add_child(stall)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new(); tm.inner_radius = 2.05; tm.outer_radius = 2.25; tm.rings = 24; tm.ring_segments = 8
	var rmat := StandardMaterial3D.new(); rmat.albedo_color = Color(0.35, 0.95, 0.55)
	rmat.emission_enabled = true; rmat.emission = Color(0.30, 0.92, 0.48); rmat.emission_energy_multiplier = 1.3
	tm.material = rmat; ring.mesh = tm; ring.position = Vector3(0.0, 0.08, 0.0)
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.visibility_range_end = 150.0
	stall.add_child(ring)

	ramen_label = Label3D.new()
	ramen_label.text = "Ichiraku Ramen (Hồi HP/CK)"
	ramen_label.font_size = 30; ramen_label.pixel_size = 0.015
	ramen_label.modulate = Color(0.98, 0.94, 0.65); ramen_label.outline_size = 8
	ramen_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ramen_label.position = Vector3(0.0, 3.3, 0.0); ramen_label.visibility_range_end = 55.0
	stall.add_child(ramen_label)

func set_language(code: String) -> void:
	if ramen_label:
		ramen_label.text = "Ichiraku Ramen (Heal HP/CK)" if code == "en" else "Ichiraku Ramen (Hồi HP/CK)"

func _build_steles(parent: Node3D, steles: Array) -> void:
	if steles.is_empty():
		return
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_box(st, Vector3(0.0, 0.22, 0.0), Vector3(0.85, 0.44, 1.15), Color(0.48, 0.46, 0.42))
	_add_box(st, Vector3(0.0, 0.95, 0.0), Vector3(0.68, 1.15, 0.22), Color(0.62, 0.60, 0.56))
	var mat := StandardMaterial3D.new(); mat.vertex_color_use_as_albedo = true; mat.roughness = 0.88
	var smesh := st.commit(); smesh.surface_set_material(0, mat)

	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = smesh; mm.instance_count = steles.size()
	for i in steles.size():
		var item: Array = steles[i]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(item[2])), Vector3(float(item[0]), 0.05, float(item[1]))))
	var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = 180.0
	parent.add_child(mmi)

func _build_street_detail(parent: Node3D, roads: Array) -> void:
	# Sprint 115: shop signs + bushes along major roads (MultiMesh, cheap)
	var sign_xf: Array = []
	var sign_col: Array = []
	var bush_xf: Array = []
	var bush_col: Array = []
	var rng := RandomNumberGenerator.new(); rng.seed = 115115
	var palette := [Color(0.92, 0.30, 0.25), Color(0.15, 0.55, 0.85), Color(0.98, 0.75, 0.20), Color(0.25, 0.75, 0.45), Color(0.95, 0.55, 0.15)]
	for r in roads:
		if r.get("major", 0) != 1:
			continue
		var pts: Array = r["pts"]; var w: float = r["w"]
		for i in pts.size() - 1:
			var a := Vector2(pts[i][0], pts[i][1]); var b := Vector2(pts[i + 1][0], pts[i + 1][1])
			var seg := b - a; var seg_len := seg.length()
			if seg_len < 24.0:
				continue
			var dir := seg / seg_len
			var perp := Vector2(-dir.y, dir.x)
			var steps := int(seg_len / 34.0)
			for k in steps:
				var side := 1.0 if (k + i) % 2 == 0 else -1.0
				var p := a + dir * (float(k) * 34.0 + 12.0) + perp * side * (w * 0.5 + 1.6)
				if is_blocked(p.x, p.y, 0.4) or is_in_water(p.x, p.y):
					continue
				var yaw := atan2(dir.x, dir.y)
				sign_xf.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(2.6, 1.1, 0.18)), Vector3(p.x, 3.4, p.y)))
				sign_col.append(palette[rng.randi_range(0, palette.size() - 1)])
				var bp := p + perp * side * 1.8 + dir * 3.0
				if not is_blocked(bp.x, bp.y, 0.4) and not is_in_water(bp.x, bp.y):
					var bs := rng.randf_range(0.8, 1.4)
					bush_xf.append(Transform3D(Basis().scaled(Vector3(bs, bs * 0.7, bs)), Vector3(bp.x, 0.45, bp.y)))
					bush_col.append(Color(rng.randf_range(0.75, 1.1), rng.randf_range(0.95, 1.2), rng.randf_range(0.7, 1.0)))
	if not sign_xf.is_empty():
		var box := BoxMesh.new(); box.size = Vector3.ONE
		var smat := StandardMaterial3D.new(); smat.vertex_color_use_as_albedo = true; smat.roughness = 0.6
		smat.emission_enabled = true; smat.emission = Color(0.35, 0.30, 0.25)
		box.material = smat
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = box; mm.instance_count = sign_xf.size()
		for j in sign_xf.size():
			mm.set_instance_transform(j, sign_xf[j]); mm.set_instance_color(j, sign_col[j])
		var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 320.0
		parent.add_child(mmi)
	if not bush_xf.is_empty():
		var sph := SphereMesh.new(); sph.radius = 0.65; sph.height = 1.1; sph.radial_segments = 8; sph.rings = 5
		var bmat := ShaderMaterial.new(); bmat.shader = load("res://tree_crown.gdshader")
		bmat.set_shader_parameter("leaf_tex", load("res://textures/tree_far_leaf.png"))
		sph.material = bmat
		var mm2 := MultiMesh.new(); mm2.transform_format = MultiMesh.TRANSFORM_3D; mm2.use_colors = true; mm2.mesh = sph; mm2.instance_count = bush_xf.size()
		for j in bush_xf.size():
			mm2.set_instance_transform(j, bush_xf[j]); mm2.set_instance_color(j, bush_col[j])
		var mmi2 := MultiMeshInstance3D.new(); mmi2.multimesh = mm2
		mmi2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi2.visibility_range_end = 220.0
		parent.add_child(mmi2)
	print("DETAIL signs=", sign_xf.size(), " bushes=", bush_xf.size())

func _build_street_labels(parent: Node3D, roads: Array) -> void:
	# Clean flat F4Map-style street name labels along major streets (one label per unique road name)
	var seen: Dictionary = {}
	for r in roads:
		var rname: String = r.get("name", "")
		if rname == "" or seen.has(rname) or r.get("major", 0) != 1:
			continue
		var pts: Array = r["pts"]
		if pts.size() < 2:
			continue
		var mid := pts.size() / 2
		var a := Vector2(pts[maxi(0, mid - 1)][0], pts[maxi(0, mid - 1)][1])
		var b := Vector2(pts[mini(pts.size() - 1, mid)][0], pts[mini(pts.size() - 1, mid)][1])
		if a.distance_to(b) < 18.0:
			continue
		seen[rname] = true
		var center := (a + b) * 0.5
		var dir := (b - a).normalized()
		var yaw := atan2(-dir.y, dir.x)
		if cos(yaw) < 0.0:
			yaw += PI  # keep text readable left-to-right

		var lbl := Label3D.new()
		lbl.text = rname
		lbl.font_size = 44
		lbl.pixel_size = 0.22
		lbl.modulate = Color(0.16, 0.18, 0.22)
		lbl.outline_modulate = Color(0.98, 0.98, 0.96)
		lbl.outline_size = 12
		lbl.position = Vector3(center.x, 0.30, center.y)
		lbl.rotation = Vector3(-PI * 0.5, yaw, 0.0)
		lbl.visibility_range_end = 900.0
		parent.add_child(lbl)

func find_clear_ground(target: Vector2, min_r: float = 0.0, max_r: float = 40.0) -> Vector2:
	if not is_blocked(target.x, target.y, 0.9) and not is_in_water(target.x, target.y) and min_r <= 0.1:
		return target
	var r := maxf(2.0, min_r)
	while r <= max_r:
		for a_i in 12:
			var ang := float(a_i) / 12.0 * TAU
			var p := target + Vector2(cos(ang), sin(ang)) * r
			if not is_blocked(p.x, p.y, 0.95) and not is_in_water(p.x, p.y):
				return p
		r += 3.5
	return spawn_xz

func _mat(col: Color, rough: float = 0.85) -> StandardMaterial3D:
	var mm := StandardMaterial3D.new()
	mm.albedo_color = col
	mm.roughness = rough
	return mm

func _box(parent: Node3D, pos: Vector3, size: Vector3, col: Color, yaw: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = size; bm.material = _mat(col)
	mi.mesh = bm; mi.position = pos; mi.rotation.y = yaw
	parent.add_child(mi)
	return mi

func _build_leaf_village(parent: Node3D) -> void:
	# Hokage Rock: cliff with 4 carved faces at north edge
	var rock := Node3D.new()
	var half := get_map_half_bound()
	rock.position = Vector3(0.0, 0.0, -half + 55.0)
	parent.add_child(rock)
	var cliff := MeshInstance3D.new()
	var cm := BoxMesh.new(); cm.size = Vector3(340.0, 95.0, 45.0); cm.material = _mat(Color(0.72, 0.58, 0.45), 0.95)
	cliff.mesh = cm; cliff.position = Vector3(0.0, 42.0, 0.0)
	rock.add_child(cliff)
	for fi in 4:
		var fx := -105.0 + float(fi) * 70.0
		var face := MeshInstance3D.new()
		var sph := SphereMesh.new(); sph.radius = 17.0; sph.height = 40.0; sph.radial_segments = 14; sph.rings = 8
		sph.material = _mat(Color(0.80, 0.66, 0.52), 0.95)
		face.mesh = sph
		face.scale = Vector3(1.0, 1.0, 0.45)
		face.position = Vector3(fx, 52.0, 20.0)
		rock.add_child(face)
		_box(rock, Vector3(fx - 6.0, 56.0, 27.5), Vector3(4.5, 1.6, 1.0), Color(0.30, 0.22, 0.16))
		_box(rock, Vector3(fx + 6.0, 56.0, 27.5), Vector3(4.5, 1.6, 1.0), Color(0.30, 0.22, 0.16))
		_box(rock, Vector3(fx, 44.0, 27.5), Vector3(7.0, 1.4, 1.0), Color(0.30, 0.22, 0.16))
		_box(rock, Vector3(fx, 74.0, 24.0), Vector3(30.0, 7.0, 6.0), Color(0.62, 0.48, 0.36))
	# Torii gates + round towers near spawn/ramen
	var torii_spots := [spawn_xz + Vector2(0.0, -18.0), spawn_xz + Vector2(26.0, 10.0), spawn_xz + Vector2(-26.0, 10.0)]
	for ti in torii_spots.size():
		var xz := find_clear_ground(torii_spots[ti], 2.0, 30.0)
		var fy := get_floor_height(xz.x, xz.y, 0.3)
		var gate := Node3D.new()
		gate.position = Vector3(xz.x, fy, xz.y)
		gate.rotation.y = float(ti) * 0.8
		parent.add_child(gate)
		var red := Color(0.82, 0.20, 0.16)
		_box(gate, Vector3(-3.2, 3.4, 0.0), Vector3(0.55, 6.8, 0.55), red)
		_box(gate, Vector3(3.2, 3.4, 0.0), Vector3(0.55, 6.8, 0.55), red)
		_box(gate, Vector3(0.0, 7.1, 0.0), Vector3(9.2, 0.7, 0.9), red)
		_box(gate, Vector3(0.0, 5.6, 0.0), Vector3(7.6, 0.5, 0.7), red)
		_box(gate, Vector3(0.0, 6.35, 0.0), Vector3(0.5, 1.6, 0.5), red)
	for ti in 5:
		var ang := TAU * float(ti) / 5.0 + 0.4
		var xz2 := find_clear_ground(spawn_xz + Vector2(cos(ang) * 85.0, sin(ang) * 85.0), 4.0, 60.0)
		var fy2 := get_floor_height(xz2.x, xz2.y, 0.3)
		var tower := MeshInstance3D.new()
		var cyl := CylinderMesh.new(); cyl.top_radius = 5.2; cyl.bottom_radius = 6.0; cyl.height = 17.0; cyl.radial_segments = 14
		cyl.material = _mat(Color(0.94, 0.82, 0.66))
		tower.mesh = cyl; tower.position = Vector3(xz2.x, fy2 + 8.5, xz2.y)
		parent.add_child(tower)
		var roof := MeshInstance3D.new()
		var cone := CylinderMesh.new(); cone.top_radius = 0.4; cone.bottom_radius = 7.6; cone.height = 4.6; cone.radial_segments = 14
		cone.material = _mat(Color(0.78, 0.26, 0.20))
		roof.mesh = cone; roof.position = Vector3(xz2.x, fy2 + 19.3, xz2.y)
		parent.add_child(roof)
	# Lanterns: warm glowing spheres along spawn streets
	var lxf: Array = []
	var rng := RandomNumberGenerator.new(); rng.seed = 117117
	for i in 90:
		var p := spawn_xz + Vector2(rng.randf_range(-130.0, 130.0), rng.randf_range(-130.0, 130.0))
		if is_blocked(p.x, p.y, 0.4) or is_in_water(p.x, p.y):
			continue
		lxf.append(Transform3D(Basis().scaled(Vector3(1.0, 1.25, 1.0)), Vector3(p.x, 3.6, p.y)))
	if not lxf.is_empty():
		var sph2 := SphereMesh.new(); sph2.radius = 0.42; sph2.height = 0.84; sph2.radial_segments = 10; sph2.rings = 6
		var lmat := StandardMaterial3D.new()
		lmat.albedo_color = Color(1.0, 0.62, 0.25)
		lmat.emission_enabled = true; lmat.emission = Color(1.0, 0.55, 0.18); lmat.emission_energy_multiplier = 1.6
		sph2.material = lmat
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = sph2; mm.instance_count = lxf.size()
		for j in lxf.size():
			mm.set_instance_transform(j, lxf[j])
		var mmi := MultiMeshInstance3D.new(); mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = 300.0
		parent.add_child(mmi)
	print("LEAF lanterns=", lxf.size())

func _build_minimap_texture(data: Dictionary) -> void:
	const SZ := 320
	minimap_half_extent = maxf(400.0, map_size_m * 0.52)
	var img := Image.create(SZ, SZ, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.92, 0.90, 0.85, 1.0))

	var inv_span := float(SZ - 1) / (minimap_half_extent * 2.0)
	var to_px := func(x: float, z: float) -> Vector2:
		return Vector2((x + minimap_half_extent) * inv_span, (z + minimap_half_extent) * inv_span)

	var fill_tris := func(tris: Array, col: Color) -> void:
		for tri in tris:
			var p0: Vector2 = to_px.call(float(tri[0][0]), float(tri[0][1]))
			var p1: Vector2 = to_px.call(float(tri[1][0]), float(tri[1][1]))
			var p2: Vector2 = to_px.call(float(tri[2][0]), float(tri[2][1]))
			var x0 := clampi(int(floorf(minf(p0.x, minf(p1.x, p2.x)))), 0, SZ - 1)
			var x1 := clampi(int(ceilf(maxf(p0.x, maxf(p1.x, p2.x)))), 0, SZ - 1)
			var y0 := clampi(int(floorf(minf(p0.y, minf(p1.y, p2.y)))), 0, SZ - 1)
			var y1 := clampi(int(ceilf(maxf(p0.y, maxf(p1.y, p2.y)))), 0, SZ - 1)
			var denom := (p1.y - p2.y) * (p0.x - p2.x) + (p2.x - p1.x) * (p0.y - p2.y)
			if absf(denom) < 1e-4:
				continue
			for py in range(y0, y1 + 1):
				for px in range(x0, x1 + 1):
					var qx := float(px) + 0.5; var qy := float(py) + 0.5
					var w0 := ((p1.y - p2.y) * (qx - p2.x) + (p2.x - p1.x) * (qy - p2.y)) / denom
					var w1 := ((p2.y - p0.y) * (qx - p2.x) + (p0.x - p2.x) * (qy - p2.y)) / denom
					var w2 := 1.0 - w0 - w1
					if w0 >= -0.02 and w1 >= -0.02 and w2 >= -0.02:
						img.set_pixel(px, py, col)

	for pk in data.get("parks", []):
		fill_tris.call(pk, Color(0.62, 0.78, 0.54, 1.0))
	for ct in data.get("courtyards", []):
		fill_tris.call(ct, Color(0.86, 0.80, 0.68, 1.0))
	for wr in data.get("waters", []):
		fill_tris.call(wr, Color(0.38, 0.70, 0.88, 1.0))

	# Draw road lines
	for r in data.get("roads", []):
		var pts: Array = r.get("pts", [])
		var col := Color(0.45, 0.48, 0.54, 1.0) if r.get("major", 0) == 1 else Color(0.68, 0.69, 0.70, 1.0)
		var rad := 1 if r.get("major", 0) == 1 else 0
		for i in pts.size() - 1:
			var a: Vector2 = to_px.call(float(pts[i][0]), float(pts[i][1]))
			var b: Vector2 = to_px.call(float(pts[i + 1][0]), float(pts[i + 1][1]))
			var steps := maxi(1, int(ceilf(a.distance_to(b))))
			for s_i in steps + 1:
				var p := a.lerp(b, float(s_i) / float(steps))
				var cx := clampi(int(roundf(p.x)), 0, SZ - 1)
				var cy := clampi(int(roundf(p.y)), 0, SZ - 1)
				for oy in range(-rad, rad + 1):
					for ox in range(-rad, rad + 1):
						var xx := clampi(cx + ox, 0, SZ - 1)
						var yy := clampi(cy + oy, 0, SZ - 1)
						img.set_pixel(xx, yy, col)

	for b in data.get("buildings", []):
		var col := Color(0.78, 0.36, 0.28, 1.0) if int(b.get("historic", 0)) == 1 else Color(0.74, 0.74, 0.78, 1.0)
		fill_tris.call(b.get("tris", []), col)

	minimap_tex = ImageTexture.create_from_image(img)
