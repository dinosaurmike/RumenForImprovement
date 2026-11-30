class_name ArtKit3D
extends RefCounted

## Shared 50/50 A+D Procedural Geometry Kit & Blender (.glb) Auto-Override Loader
## Direction A: Tactile Brass & Oak (lathed vessels, swept copper hoses, riveted collars, analog gauges)
## Direction D: Skewed Satirical Bio-Lab (tapered/tilted cartoon silhouettes, bubbling glass cud vats)

static func try_load_glb_slot(slot_rel_path: String) -> Node3D:
	var res_path: String = "res://assets/models/%s.glb" % slot_rel_path
	return load_gltf_runtime(res_path)


static func _apply_double_sided_if_pipe(root: Node3D, res_path: String) -> void:
	var low_p: String = res_path.to_lower()
	if not (low_p.contains("pipe") or low_p.contains("rooftile")):
		return
	var st: Array[Node] = [root]
	while not st.is_empty():
		var cur: Node = st.pop_back()
		for ch in cur.get_children():
			st.append(ch)
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				for s_i in mi.mesh.get_surface_count():
					var sm: Material = mi.mesh.surface_get_material(s_i)
					if sm is BaseMaterial3D:
						(sm as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED


static func load_gltf_runtime(res_path: String) -> Node3D:
	if ResourceLoader.exists(res_path):
		var packed: Resource = load(res_path)
		if packed is PackedScene:
			var inst: Node = (packed as PackedScene).instantiate()
			if inst is Node3D:
				_apply_double_sided_if_pipe(inst as Node3D, res_path)
				return inst as Node3D
			if inst != null:
				inst.queue_free()
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err: Error = doc.append_from_file(abs_path, state)
	if err != OK:
		return null
	var scene_node: Node = doc.generate_scene(state)
	if scene_node is Node3D:
		_apply_double_sided_if_pipe(scene_node as Node3D, res_path)
		return scene_node as Node3D
	if scene_node != null:
		scene_node.queue_free()
	return null


static var _model_cache: Dictionary = {}


static func clear_model_cache() -> void:
	for k in _model_cache.keys():
		var cached: Variant = _model_cache[k]
		if cached is Node3D and is_instance_valid(cached):
			(cached as Node3D).queue_free()
	_model_cache.clear()


static func load_model_runtime(res_path: String) -> Node3D:
	if _model_cache.has(res_path):
		var cached: Variant = _model_cache[res_path]
		if cached is Node3D and is_instance_valid(cached):
			return (cached as Node3D).duplicate() as Node3D
	var template: Node3D = null
	if res_path.to_lower().ends_with(".obj"):
		template = load_obj_runtime(res_path)
	else:
		template = load_gltf_runtime(res_path)
	if template != null:
		_model_cache[res_path] = template
		return template.duplicate() as Node3D
	return null


static func _parse_mtl_colors(mtl_abs_path: String) -> Dictionary:
	var mats: Dictionary = {}
	if not FileAccess.file_exists(mtl_abs_path):
		return mats
	var f := FileAccess.open(mtl_abs_path, FileAccess.READ)
	if f == null:
		return mats
	var base_dir: String = mtl_abs_path.get_base_dir()
	var cur_name: String = ""
	while not f.eof_reached():
		var line: String = f.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var parts: PackedStringArray = line.split(" ", false)
		if parts.is_empty():
			continue
		var tag: String = parts[0]
		if tag == "newmtl" and parts.size() >= 2:
			cur_name = parts[1]
			var mat := StandardMaterial3D.new()
			mat.roughness = 0.78
			mats[cur_name] = mat
		elif tag == "Kd" and parts.size() >= 4 and not cur_name.is_empty():
			var mat: StandardMaterial3D = mats[cur_name]
			mat.albedo_color = Color(float(parts[1]), float(parts[2]), float(parts[3]))
		elif tag == "map_Kd" and parts.size() >= 2 and not cur_name.is_empty():
			var tex_path: String = base_dir.path_join(parts[1])
			if FileAccess.file_exists(tex_path):
				var img := Image.load_from_file(tex_path)
				if img != null:
					var mat: StandardMaterial3D = mats[cur_name]
					mat.albedo_texture = ImageTexture.create_from_image(img)
					mat.albedo_color = Color.WHITE
	return mats


static func load_obj_runtime(res_path: String) -> Node3D:
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if not FileAccess.file_exists(abs_path):
		return null
	var f := FileAccess.open(abs_path, FileAccess.READ)
	if f == null:
		return null
	var verts: PackedVector3Array = []
	var uvs: PackedVector2Array = []
	var norms: PackedVector3Array = []
	var mats: Dictionary = {}
	var obj_surfs: Dictionary = {}
	var cur_obj: String = "_root"
	var cur_mat: String = "_default"
	var base_dir: String = abs_path.get_base_dir()

	while not f.eof_reached():
		var line: String = f.get_line().strip_edges()
		if line.is_empty() or line.begins_with("#"):
			continue
		var parts: PackedStringArray = line.split(" ", false)
		if parts.is_empty():
			continue
		match parts[0]:
			"mtllib":
				if parts.size() >= 2:
					var mtl_p: String = base_dir.path_join(line.substr(6).strip_edges())
					mats.merge(_parse_mtl_colors(mtl_p), true)
			"o":
				if parts.size() >= 2:
					cur_obj = parts[1]
			"usemtl":
				if parts.size() >= 2:
					cur_mat = parts[1]
			"v":
				if parts.size() >= 4:
					verts.append(Vector3(float(parts[1]), float(parts[2]), float(parts[3])))
			"vt":
				if parts.size() >= 3:
					uvs.append(Vector2(float(parts[1]), 1.0 - float(parts[2])))
			"vn":
				if parts.size() >= 4:
					norms.append(Vector3(float(parts[1]), float(parts[2]), float(parts[3])))
			"f":
				if parts.size() < 4:
					continue
				if not obj_surfs.has(cur_obj):
					obj_surfs[cur_obj] = {}
				var surf_tools: Dictionary = obj_surfs[cur_obj]
				if not surf_tools.has(cur_mat):
					var st := SurfaceTool.new()
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
					surf_tools[cur_mat] = st
				var st_cur: SurfaceTool = surf_tools[cur_mat]
				var face_pts: Array = []
				for i in range(1, parts.size()):
					var segs: PackedStringArray = parts[i].split("/")
					var vi: int = int(segs[0])
					vi = verts.size() + vi if vi < 0 else vi - 1
					var ti: int = -1
					if segs.size() >= 2 and not segs[1].is_empty():
						ti = int(segs[1])
						ti = uvs.size() + ti if ti < 0 else ti - 1
					var ni: int = -1
					if segs.size() >= 3 and not segs[2].is_empty():
						ni = int(segs[2])
						ni = norms.size() + ni if ni < 0 else ni - 1
					face_pts.append([vi, ti, ni])
				# Fan-triangulate polygon (reverse OBJ CCW winding -> Godot CW front faces)
				for k in range(1, face_pts.size() - 1):
					var tri := [face_pts[0], face_pts[k + 1], face_pts[k]]
					for p in tri:
						var p_vi: int = p[0]
						var p_ti: int = p[1]
						var p_ni: int = p[2]
						if p_ti >= 0 and p_ti < uvs.size():
							st_cur.set_uv(uvs[p_ti])
						if p_ni >= 0 and p_ni < norms.size():
							st_cur.set_normal(norms[p_ni])
						if p_vi >= 0 and p_vi < verts.size():
							st_cur.add_vertex(verts[p_vi])

	if obj_surfs.is_empty():
		return null
	var low_p: String = res_path.to_lower()
	var is_double_sided: bool = low_p.contains("pipe") or low_p.contains("rooftile")
	var root := Node3D.new()
	for obj_name: String in obj_surfs.keys():
		var surf_tools: Dictionary = obj_surfs[obj_name]
		if surf_tools.is_empty():
			continue
		var mesh := ArrayMesh.new()
		for mat_name: String in surf_tools.keys():
			var st_done: SurfaceTool = surf_tools[mat_name]
			if norms.is_empty():
				st_done.generate_normals()
			var use_mat: Material = null
			if mats.has(mat_name):
				use_mat = mats[mat_name]
			else:
				var def_m := StandardMaterial3D.new()
				def_m.albedo_color = Color(0.82, 0.80, 0.76)
				def_m.roughness = 0.82
				use_mat = def_m
			if is_double_sided and use_mat is BaseMaterial3D:
				(use_mat as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
			st_done.set_material(use_mat)
			st_done.commit(mesh)
		var mi := MeshInstance3D.new()
		mi.name = obj_name
		mi.mesh = mesh
		root.add_child(mi)
		# Mirror-back pipe racks & rooftile pipe panels so both faces have full 3D pipe geometry
		if low_p.contains("details_pipes") or (low_p.contains("rooftile") and low_p.contains("pipe")):
			var aabb: AABB = mesh.get_aabb()
			var c: Vector3 = aabb.position + aabb.size * 0.5
			var pivot := Node3D.new()
			pivot.name = obj_name + "_BackPivot"
			pivot.position = c
			if low_p.contains("rooftile"):
				pivot.rotation_degrees = Vector3(180.0, 0.0, 0.0)
			else:
				pivot.rotation_degrees = Vector3(0.0, 180.0, 0.0)
			var mi_back := MeshInstance3D.new()
			mi_back.name = obj_name + "_Back"
			mi_back.mesh = mesh
			mi_back.position = -c
			pivot.add_child(mi_back)
			root.add_child(pivot)
	return root


static func find_slot_node(root: Node, node_name: String) -> Node3D:
	if root == null:
		return null
	var found: Node = root.find_child(node_name, true, false)
	return found as Node3D


static func make_glass_mat(tint: Color = Color(0.68, 0.96, 0.88, 0.36)) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic = 0.05
	m.rim_enabled = true
	m.rim = 0.55
	m.rim_tint = 0.85
	return m


static func make_skewed_box(size: Vector3, skew_xz: Vector2, taper_top: float, mat: Material) -> MeshInstance3D:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var tx: float = hx * taper_top
	var tz: float = hz * taper_top
	var sx: float = skew_xz.x
	var sz: float = skew_xz.y

	var b0 := Vector3(-hx, -hy, -hz)
	var b1 := Vector3(hx, -hy, -hz)
	var b2 := Vector3(hx, -hy, hz)
	var b3 := Vector3(-hx, -hy, hz)

	var t0 := Vector3(-tx + sx, hy, -tz + sz)
	var t1 := Vector3(tx + sx, hy, -tz + sz)
	var t2 := Vector3(tx + sx, hy, tz + sz)
	var t3 := Vector3(-tx + sx, hy, tz + sz)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quads: Array = [
		[t0, t1, t2, t3], # top
		[b3, b2, b1, b0], # bottom
		[b3, b2, t2, t3], # +z front
		[b1, b0, t0, t1], # -z back
		[b0, b3, t3, t0], # -x left
		[b2, b1, t1, t2], # +x right
	]
	for q: Array in quads:
		var v0: Vector3 = q[0]
		var v1: Vector3 = q[1]
		var v2: Vector3 = q[2]
		var v3: Vector3 = q[3]
		var nrm: Vector3 = (v1 - v0).cross(v2 - v0).normalized()
		st.set_normal(nrm)
		st.add_vertex(v0)
		st.add_vertex(v1)
		st.add_vertex(v2)
		st.set_normal(nrm)
		st.add_vertex(v0)
		st.add_vertex(v2)
		st.add_vertex(v3)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


static func make_lathe_mesh(profile_ry: Array, mat: Material, segs: int = 16) -> MeshInstance3D:
	## profile_ry: Array of Vector2(radius, y) from bottom to top
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(profile_ry.size() - 1):
		var p0: Vector2 = profile_ry[i]
		var p1: Vector2 = profile_ry[i + 1]
		for s in segs:
			var a0: float = (float(s) / float(segs)) * TAU
			var a1: float = (float(s + 1) / float(segs)) * TAU
			var v00 := Vector3(cos(a0) * p0.x, p0.y, sin(a0) * p0.x)
			var v10 := Vector3(cos(a1) * p0.x, p0.y, sin(a1) * p0.x)
			var v01 := Vector3(cos(a0) * p1.x, p1.y, sin(a0) * p1.x)
			var v11 := Vector3(cos(a1) * p1.x, p1.y, sin(a1) * p1.x)
			if p0.x > 0.001:
				st.add_vertex(v00)
				st.add_vertex(v01)
				st.add_vertex(v10)
			if p1.x > 0.001:
				st.add_vertex(v10)
				st.add_vertex(v01)
				st.add_vertex(v11)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


static func make_curved_pipe(ctrl_pts: PackedVector3Array, radius: float, mat: Material, steps: int = 18, segs: int = 10) -> MeshInstance3D:
	var curve := Curve3D.new()
	for pt: Vector3 in ctrl_pts:
		curve.add_point(pt)
	var pts: Array[Vector3] = []
	for i in range(steps + 1):
		var u: float = float(i) / float(steps)
		pts.append(curve.sample_baked(u * curve.get_baked_length()))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in pts.size():
		var tangent: Vector3
		if i == 0:
			tangent = (pts[1] - pts[0]).normalized()
		elif i == pts.size() - 1:
			tangent = (pts[i] - pts[i - 1]).normalized()
		else:
			tangent = (pts[i + 1] - pts[i - 1]).normalized()
		if tangent.length_squared() < 0.0001:
			tangent = Vector3.UP
		var ref_up: Vector3 = Vector3.RIGHT if absf(tangent.dot(Vector3.UP)) > 0.92 else Vector3.UP
		var side: Vector3 = tangent.cross(ref_up).normalized()
		var up: Vector3 = side.cross(tangent).normalized()
		var ring: Array[Vector3] = []
		for s in segs:
			var ang: float = (float(s) / float(segs)) * TAU
			ring.append(pts[i] + (side * cos(ang) + up * sin(ang)) * radius)
		rings.append(ring)

	for i in range(rings.size() - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		for s in segs:
			var ns: int = (s + 1) % segs
			st.add_vertex(r0[s])
			st.add_vertex(r1[s])
			st.add_vertex(r0[ns])
			st.add_vertex(r0[ns])
			st.add_vertex(r1[s])
			st.add_vertex(r1[ns])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


static func make_rivet_band(radius: float, count: int, rivet_mat: Material) -> Node3D:
	var band := Node3D.new()
	var sph := SphereMesh.new()
	sph.radius = 0.055
	sph.height = 0.11
	sph.radial_segments = 8
	sph.rings = 4
	for i in count:
		var ang: float = (float(i) / float(count)) * TAU
		var r := MeshInstance3D.new()
		r.mesh = sph
		r.material_override = rivet_mat
		r.position = Vector3(cos(ang) * radius, 0.0, sin(ang) * radius)
		band.add_child(r)
	return band


static func make_gauge_dial(radius: float, brass_mat: Material, face_mat: Material, needle_mat: Material) -> Dictionary:
	var root := Node3D.new()
	var bezel_m := CylinderMesh.new()
	bezel_m.top_radius = radius
	bezel_m.bottom_radius = radius * 1.06
	bezel_m.height = 0.12
	bezel_m.radial_segments = 16
	var bezel := MeshInstance3D.new()
	bezel.mesh = bezel_m
	bezel.material_override = brass_mat
	bezel.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	root.add_child(bezel)

	var face_m := CylinderMesh.new()
	face_m.top_radius = radius * 0.84
	face_m.bottom_radius = radius * 0.84
	face_m.height = 0.04
	face_m.radial_segments = 16
	var face := MeshInstance3D.new()
	face.mesh = face_m
	face.material_override = face_mat
	face.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	face.position = Vector3(0.0, 0.0, 0.055)
	root.add_child(face)

	var needle_piv := Node3D.new()
	needle_piv.name = "Needle"
	needle_piv.position = Vector3(0.0, 0.0, 0.085)
	root.add_child(needle_piv)

	var n_box := BoxMesh.new()
	n_box.size = Vector3(radius * 0.11, radius * 0.72, 0.03)
	var needle := MeshInstance3D.new()
	needle.mesh = n_box
	needle.material_override = needle_mat
	needle.position = Vector3(0.0, radius * 0.28, 0.0)
	needle_piv.add_child(needle)

	return {"root": root, "needle": needle_piv}


## Builds a chamfered/beveled box with smooth normals so ink outlines never split at corners.
static func make_beveled_box(size: Vector3, bevel: float, mat: Material, skew_xz: Vector2 = Vector2.ZERO, taper_top: float = 1.0) -> MeshInstance3D:
	var hx: float = maxf(0.04, size.x * 0.5)
	var hy: float = maxf(0.04, size.y * 0.5)
	var hz: float = maxf(0.04, size.z * 0.5)
	var bv: float = clampf(bevel, 0.01, minf(hx, minf(hy, hz)) * 0.45)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Build a 4-level vertical profile: bottom inset, bottom body, top body, top inset
	var levels: Array = [
		[-hy, (hx - bv), (hz - bv), Vector2.ZERO],
		[-hy + bv, hx, hz, Vector2.ZERO],
		[hy - bv, hx * taper_top, hz * taper_top, skew_xz],
		[hy, (hx - bv) * taper_top, (hz - bv) * taper_top, skew_xz],
	]
	var ring_pts: Array = []
	for lv: Array in levels:
		var yv: float = float(lv[0])
		var rx: float = float(lv[1])
		var rz: float = float(lv[2])
		var sk: Vector2 = lv[3]
		var ix: float = maxf(0.01, rx - bv * 0.45)
		var iz: float = maxf(0.01, rz - bv * 0.45)
		# 8-point chamfered rectangle in XZ
		var pts: Array[Vector3] = [
			Vector3(-ix + sk.x, yv, -rz + sk.y),
			Vector3( ix + sk.x, yv, -rz + sk.y),
			Vector3( rx + sk.x, yv, -iz + sk.y),
			Vector3( rx + sk.x, yv,  iz + sk.y),
			Vector3( ix + sk.x, yv,  rz + sk.y),
			Vector3(-ix + sk.x, yv,  rz + sk.y),
			Vector3(-rx + sk.x, yv,  iz + sk.y),
			Vector3(-rx + sk.x, yv, -iz + sk.y),
		]
		ring_pts.append(pts)

	for r_i in levels.size() - 1:
		var r0: Array = ring_pts[r_i]
		var r1: Array = ring_pts[r_i + 1]
		for k in 8:
			var kn: int = (k + 1) % 8
			st.add_vertex(r0[k])
			st.add_vertex(r0[kn])
			st.add_vertex(r1[kn])
			st.add_vertex(r0[k])
			st.add_vertex(r1[kn])
			st.add_vertex(r1[k])

	# Bottom cap & top cap
	var bot_c := Vector3(0.0, -hy, 0.0)
	var top_c := Vector3(skew_xz.x, hy, skew_xz.y)
	var rb: Array = ring_pts[0]
	var rt: Array = ring_pts[levels.size() - 1]
	for k in 8:
		var kn: int = (k + 1) % 8
		st.add_vertex(bot_c)
		st.add_vertex(rb[kn])
		st.add_vertex(rb[k])
		st.add_vertex(top_c)
		st.add_vertex(rt[k])
		st.add_vertex(rt[kn])

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


## Builds a smooth rounded boiler dome or curved cap.
static func make_dome_cap(radius: float, height: float, mat: Material, segs: int = 18, rings: int = 6) -> MeshInstance3D:
	var prof: Array[Vector2] = []
	for i in rings + 1:
		var t: float = float(i) / float(rings)
		var ang: float = t * PI * 0.5
		prof.append(Vector2(maxf(0.01, cos(ang) * radius), sin(ang) * height))
	return make_lathe_mesh(prof, mat, segs)


## Builds a bulbous lathed vat/barrel with curved staves.
static func make_bulbous_vat(r_bot: float, r_mid: float, r_top: float, height: float, mat: Material, segs: int = 20) -> MeshInstance3D:
	var prof: Array[Vector2] = [
		Vector2(0.01, 0.0),
		Vector2(r_bot, 0.04),
		Vector2(lerpf(r_bot, r_mid, 0.72), height * 0.25),
		Vector2(r_mid, height * 0.52),
		Vector2(lerpf(r_top, r_mid, 0.65), height * 0.80),
		Vector2(r_top, height * 0.96),
		Vector2(r_top * 0.92, height),
		Vector2(0.01, height),
	]
	return make_lathe_mesh(prof, mat, segs)
