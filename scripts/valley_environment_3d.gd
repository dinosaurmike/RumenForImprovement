class_name ValleyEnvironment3D
extends RefCounted

var _noise: FastNoiseLite = null


func _ensure_noise() -> void:
	if _noise != null:
		return
	_noise = FastNoiseLite.new()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.seed = 4207
	_noise.frequency = 0.016
	_noise.fractal_octaves = 3
	_noise.fractal_lacunarity = 2.0
	_noise.fractal_gain = 0.45


func river_z_at(x: float, fsize_m: Vector2) -> float:
	return fsize_m.y + 28.0 + clampf((x + 80.0) / (fsize_m.x + 130.0), 0.0, 1.0) * 14.0


func terrain_height_at(x: float, z: float, fsize_m: Vector2) -> float:
	_ensure_noise()
	var h: float = 0.0

	var cx: float = clampf(x, -16.0, fsize_m.x + 24.0)
	var cz: float = clampf(z, -16.0, fsize_m.y + 18.0)
	var dist_core: float = Vector2(x - cx, z - cz).length()
	var hill_blend: float = smoothstep(8.0, 28.0, dist_core)

	# Flatten East Truck Highway
	if x > fsize_m.x + 12.0 and absf(z - fsize_m.y * 0.5) < 13.0:
		hill_blend *= smoothstep(5.5, 13.0, absf(z - fsize_m.y * 0.5))

	# Flatten New Field plateau across the South River
	var nf_dx: float = maxf(0.0, absf(x + 8.0) - 14.0)
	var nf_dz: float = maxf(0.0, absf(z - (fsize_m.y + 57.0)) - 11.0)
	hill_blend *= smoothstep(2.0, 14.0, Vector2(nf_dx, nf_dz).length())

	# Flatten West Canyon Pass, SE Dirt Pile Pass, and Waterfall Plunge Pool basins
	var pass_w_d: float = Vector2((x + 32.0) * 0.55, z + 8.0).length()
	hill_blend *= smoothstep(6.0, 16.0, pass_w_d)
	var pass_se_d: float = Vector2(x - (fsize_m.x + 34.0), z - (fsize_m.y + 22.0)).length()
	hill_blend *= smoothstep(6.0, 15.0, pass_se_d)
	var bw_basin_d: float = Vector2(x + 68.0, maxf(0.0, absf(z + 28.0) - 12.0)).length()
	hill_blend *= smoothstep(7.0, 18.0, bw_basin_d)
	var mw_basin_d: float = Vector2(x - (fsize_m.x * 0.35 + 10.0), maxf(0.0, absf(z + 24.0) - 9.0)).length()
	hill_blend *= smoothstep(4.5, 12.5, mw_basin_d)

	# Flatten the entire Wide River corridor so outer hills never bury the river
	if x > -88.0 and x < fsize_m.x + 58.0:
		var riv_d_flat: float = absf(z - river_z_at(x, fsize_m))
		hill_blend *= smoothstep(5.0, 12.0, riv_d_flat)

	var n_val: float = _noise.get_noise_2d(x, z) * 0.5 + 0.5
	var ridge_rim: float = smoothstep(58.0, 102.0, dist_core) * 10.5
	h += hill_blend * (n_val * 10.5 + ridge_rim)

	# NE Mini Waterfall Hillside Alcove & Gorge
	var mini_x: float = fsize_m.x * 0.35 + 10.0
	var mw_dx: float = absf(x - mini_x)
	if mw_dx < 16.0 and z < -12.0 and z > -54.0:
		var cliff_rise: float = smoothstep(-32.0, -40.0, z) * 7.2 * (1.0 - smoothstep(8.0, 16.0, mw_dx))
		var notch_carve: float = (1.0 - smoothstep(1.8, 4.6, mw_dx)) * smoothstep(-30.0, -37.0, z) * 3.8
		var pool_carve: float = (1.0 - smoothstep(2.4, 5.4, Vector2(x - mini_x, z + 31.0).length())) * 0.95
		var stream_carve: float = (1.0 - smoothstep(1.6, 3.6, mw_dx)) * smoothstep(-12.0, -16.0, z) * (1.0 - smoothstep(-30.0, -33.0, z)) * 0.65
		h += cliff_rise - notch_carve - pool_carve - stream_carve

	# West Big Waterfall Cliff Amphitheater & Gorge
	var bw_dx: float = absf(x + 68.0)
	if bw_dx < 26.0 and z < -12.0 and z > -74.0:
		var b_cliff: float = smoothstep(-40.0, -52.0, z) * 16.5 * (1.0 - smoothstep(14.0, 26.0, bw_dx))
		var b_notch: float = (1.0 - smoothstep(3.2, 7.4, bw_dx)) * smoothstep(-39.0, -49.0, z) * 5.2
		var b_pool: float = (1.0 - smoothstep(4.5, 9.0, Vector2(x + 68.0, z + 38.0).length())) * 1.35
		var b_stream: float = (1.0 - smoothstep(2.6, 5.4, bw_dx)) * smoothstep(-13.0, -18.0, z) * (1.0 - smoothstep(-38.0, -42.0, z)) * 0.78
		h += b_cliff - b_notch - b_pool - b_stream

	# Wide River Channel South/SW of Barn & Pasture
	if x > -88.0 and x < fsize_m.x + 58.0:
		var riv_d: float = absf(z - river_z_at(x, fsize_m))
		var end_fade: float = smoothstep(-88.0, -76.0, x) * (1.0 - smoothstep(fsize_m.x + 44.0, fsize_m.x + 58.0, x))
		h -= (1.0 - smoothstep(3.2, 6.8, riv_d)) * 1.45 * end_fade

	return h


func build_terrain_mesh(fsize_m: Vector2) -> MeshInstance3D:
	var half_span: float = 120.0
	var step: float = 2.5
	var cx: float = fsize_m.x * 0.5
	var cz: float = fsize_m.y * 0.5
	var cols: int = int(roundf((half_span * 2.0) / step))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize((cols + 1) * (cols + 1))
	for gz in cols + 1:
		for gx in cols + 1:
			var wx: float = cx - half_span + float(gx) * step
			var wz: float = cz - half_span + float(gz) * step
			heights[gz * (cols + 1) + gx] = terrain_height_at(wx, wz, fsize_m)

	var eps: float = 1.25
	for gz in cols:
		for gx in cols:
			var idx00: int = gz * (cols + 1) + gx
			var idx10: int = idx00 + 1
			var idx01: int = idx00 + (cols + 1)
			var idx11: int = idx01 + 1
			var p00 := Vector3(cx - half_span + float(gx) * step, heights[idx00], cz - half_span + float(gz) * step)
			var p10 := Vector3(p00.x + step, heights[idx10], p00.z)
			var p01 := Vector3(p00.x, heights[idx01], p00.z + step)
			var p11 := Vector3(p00.x + step, heights[idx11], p00.z + step)
			for pt: Vector3 in [p00, p10, p11, p00, p11, p01]:
				var hx0: float = terrain_height_at(pt.x - eps, pt.z, fsize_m)
				var hx1: float = terrain_height_at(pt.x + eps, pt.z, fsize_m)
				var hz0: float = terrain_height_at(pt.x, pt.z - eps, fsize_m)
				var hz1: float = terrain_height_at(pt.x, pt.z + eps, fsize_m)
				var nrm := Vector3(hx0 - hx1, 2.0 * eps, hz0 - hz1).normalized()
				st.set_normal(nrm)
				st.set_uv(Vector2(pt.x * 0.05, pt.z * 0.05))
				st.add_vertex(pt)

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
varying vec3 v_world_pos;
varying vec3 v_world_nrm;
void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	float slope = clamp(v_world_nrm.y, 0.0, 1.0);
	float wave = sin(v_world_pos.x * 0.11 + v_world_pos.z * 0.07) * cos(v_world_pos.z * 0.13) * 0.5 + 0.5;
	vec3 grass_a = vec3(0.24, 0.42, 0.20);
	vec3 grass_b = vec3(0.19, 0.35, 0.17);
	vec3 grass_col = mix(grass_a, grass_b, wave);
	vec3 rock_col = vec3(0.36, 0.33, 0.30);
	vec3 wet_col = vec3(0.22, 0.19, 0.14);
	float rock_mix = 1.0 - smoothstep(0.72, 0.88, slope);
	float wet_mix = 1.0 - smoothstep(-0.65, -0.10, v_world_pos.y);
	vec3 col = mix(grass_col, rock_col, rock_mix);
	col = mix(col, wet_col, wet_mix * 0.88);
	ALBEDO = col;
	ROUGHNESS = 0.94;
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	mi.material_override = sm
	return mi


func make_fluid_water_mat(is_waterfall: bool) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform float speed_y = 0.42;
uniform float is_fall = 0.0;
void fragment() {
	float t = TIME;
	float flow = UV.y - t * speed_y;
	float s1 = sin(UV.x * 16.0 + sin(flow * 4.5 + UV.x * 3.0) * 1.1) * 0.5 + 0.5;
	float s2 = sin(UV.x * 34.0 - flow * 3.2) * 0.5 + 0.5;
	float streak = smoothstep(0.62, 0.95, s1 * 0.65 + s2 * 0.35);
	float foam = streak * mix(0.38, 0.65, step(0.5, is_fall));
	if (is_fall > 0.5) {
		float crest = 1.0 - smoothstep(0.0, 0.18, UV.y);
		float splash = smoothstep(0.74, 1.0, UV.y);
		foam = clamp(foam + (crest + splash) * 0.72, 0.0, 1.0);
	} else {
		float bank_foam = smoothstep(0.36, 0.50, abs(UV.x - 0.5));
		foam = clamp(foam + bank_foam * 0.35, 0.0, 1.0);
	}
	vec3 deep_c = vec3(0.11, 0.45, 0.68);
	vec3 bright_c = vec3(0.24, 0.66, 0.84);
	vec3 foam_c = vec3(0.88, 0.96, 1.0);
	vec3 base_c = mix(deep_c, bright_c, s1 * 0.6);
	ALBEDO = mix(base_c, foam_c, foam);
	ROUGHNESS = mix(0.12, 0.38, foam);
	ALPHA = mix(0.82, 0.96, foam);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	sm.set_shader_parameter("speed_y", 1.25 if is_waterfall else 0.35)
	sm.set_shader_parameter("is_fall", 1.0 if is_waterfall else 0.0)
	return sm


func _build_waterfall_sheet(width: float, height: float, depth_curve: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: int = 12
	var cols: int = 6
	for r in rows:
		var v0: float = float(r) / float(rows)
		var v1: float = float(r + 1) / float(rows)
		var y0: float = height * (1.0 - v0)
		var y1: float = height * (1.0 - v1)
		var z0: float = sin(v0 * PI * 0.5) * depth_curve
		var z1: float = sin(v1 * PI * 0.5) * depth_curve
		for c in cols:
			var u0: float = float(c) / float(cols)
			var u1: float = float(c + 1) / float(cols)
			var x0: float = (u0 - 0.5) * width
			var x1: float = (u1 - 0.5) * width
			var p00 := Vector3(x0, y0, z0)
			var p10 := Vector3(x1, y0, z0)
			var p01 := Vector3(x0, y1, z1)
			var p11 := Vector3(x1, y1, z1)
			var uvs: Array = [Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v0), Vector2(u1, v1), Vector2(u0, v1)]
			var pts: Array = [p00, p10, p11, p00, p11, p01]
			for i in 6:
				st.set_uv(uvs[i] as Vector2)
				st.add_vertex(pts[i] as Vector3)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = make_fluid_water_mat(true)
	return mi


func _build_fluid_ribbon(p0: Vector3, p1: Vector3, width: float) -> MeshInstance3D:
	var dir: Vector3 = (p1 - p0).normalized()
	var side: Vector3 = dir.cross(Vector3.UP).normalized() * (width * 0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs: int = 18
	for s in segs:
		var t0: float = float(s) / float(segs)
		var t1: float = float(s + 1) / float(segs)
		var c0: Vector3 = p0.lerp(p1, t0)
		var c1: Vector3 = p0.lerp(p1, t1)
		var a0: Vector3 = c0 - side
		var b0: Vector3 = c0 + side
		var a1: Vector3 = c1 - side
		var b1: Vector3 = c1 + side
		var pts: Array = [a0, b0, b1, a0, b1, a1]
		var uvs: Array = [Vector2(0.0, t0 * 5.0), Vector2(1.0, t0 * 5.0), Vector2(1.0, t1 * 5.0), Vector2(0.0, t0 * 5.0), Vector2(1.0, t1 * 5.0), Vector2(0.0, t1 * 5.0)]
		for i in 6:
			st.set_normal(Vector3.UP)
			st.set_uv(uvs[i] as Vector2)
			st.add_vertex(pts[i] as Vector3)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = make_fluid_water_mat(false)
	return mi


func _make_mist_particles(radius: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 24
	p.lifetime = 1.6
	p.preprocess = 0.8
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = radius
	pm.direction = Vector3(0.0, 1.0, 0.35)
	pm.spread = 35.0
	pm.initial_velocity_min = 0.8
	pm.initial_velocity_max = 1.9
	pm.gravity = Vector3(0.0, -0.4, 0.0)
	pm.scale_min = 0.55
	pm.scale_max = 1.35
	pm.color = Color(0.90, 0.97, 1.0, 0.42)
	p.process_material = pm
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.92, 0.98, 1.0, 0.34)
	sm.material = mat
	p.draw_pass_1 = sm
	return p


func _is_clear_for_foliage(x: float, z: float, fsize_m: Vector2) -> bool:
	# Keep river corridor, bridge crossing, waterfall gorges, and dirt passes open for clean sightlines
	if x > -88.0 and x < fsize_m.x + 58.0 and absf(z - river_z_at(x, fsize_m)) < 8.5:
		return false
	var mini_x: float = fsize_m.x * 0.35 + 10.0
	if absf(x - mini_x) < 6.5 and z > -40.0 and z < -10.0:
		return false
	if absf(x + 68.0) < 11.0 and z > -50.0 and z < -10.0:
		return false
	if Vector2(x + 32.0, z + 8.0).length() < 9.5:
		return false
	if Vector2(x - (fsize_m.x + 34.0), z - (fsize_m.y + 22.0)).length() < 9.5:
		return false
	if absf(x - 2.0) < 7.0 and absf(z - river_z_at(2.0, fsize_m)) < 14.0:
		return false
	return true


func build_outer_landmarks(w3d, env_root: Node3D, explore_landmarks: Array, fsize_m: Vector2) -> void:
	explore_landmarks.clear()
	var rock_m: ShaderMaterial = w3d._mat(Color(0.42, 0.40, 0.37), 0.92)
	var basalt_m: ShaderMaterial = w3d._mat(Color(0.22, 0.21, 0.23), 0.90)
	var water_fluid_m: ShaderMaterial = make_fluid_water_mat(false)
	var lava_m: ShaderMaterial = w3d._mat(Color(0.98, 0.36, 0.08), 0.14, 0.85)
	var brass_m: ShaderMaterial = w3d._mat(Color(0.86, 0.68, 0.28), 0.30)
	var honey_m: ShaderMaterial = w3d._mat(Color(0.94, 0.72, 0.18), 0.38)
	var rust_m: ShaderMaterial = w3d._mat(Color(0.54, 0.30, 0.20), 0.86)

	# 0. Mini Waterfall & Stream NE of Barn (recessed inside hillside gorge, Waterwheel slot)
	var mini_x: float = fsize_m.x * 0.35 + 10.0
	var mini_wf_root := Node3D.new()
	mini_wf_root.position = Vector3(mini_x, 0.0, -33.5)
	env_root.add_child(mini_wf_root)
	var mini_sheet := _build_waterfall_sheet(3.2, 6.2, 2.2)
	mini_sheet.position = Vector3(0.0, -0.45, 0.0)
	mini_wf_root.add_child(mini_sheet)
	var mini_pool: MeshInstance3D = w3d._make_cyl(3.2, 3.6, 0.28, water_fluid_m)
	mini_pool.position = Vector3(0.0, -0.35, 2.6)
	mini_wf_root.add_child(mini_pool)
	var mini_mist := _make_mist_particles(1.8)
	mini_mist.position = Vector3(0.0, 0.2, 2.4)
	mini_wf_root.add_child(mini_mist)
	var mini_stream := _build_fluid_ribbon(Vector3(0.0, -0.22, 4.2), Vector3(0.0, -0.18, 20.5), 2.8)
	mini_wf_root.add_child(mini_stream)
	for mr_off: Array in [
		[Vector3(-2.6, 0.0, 0.6), "kenney_nature/cliff_waterfall_rock.glb", 4.4, 0.0],
		[Vector3(2.8, 0.0, 0.8), "kenney_nature/cliff_block_rock.glb", 4.2, 90.0],
		[Vector3(-2.4, -0.1, 3.2), "kept_poly_pixel/Cliff_Rock_1.glb", 2.8, 70.0],
		[Vector3(2.5, -0.1, 3.5), "kenney_nature/lily_large.glb", 1.4, 15.0],
		[Vector3(-2.0, 0.0, 8.5), "kenney_nature/mushroom_redGroup.glb", 1.1, 40.0],
		[Vector3(1.9, 0.0, 12.0), "kenney_nature/flower_yellowA.glb", 1.1, 80.0],
	]:
		var p_m: Vector3 = mr_off[0] as Vector3
		var wy_m: float = terrain_height_at(mini_x + p_m.x, -33.5 + p_m.z, fsize_m)
		w3d._place_nature_prop(mini_wf_root, "res://assets/models/" + str(mr_off[1]), Vector3(p_m.x, wy_m - 0.15, p_m.z), float(mr_off[2]), float(mr_off[3]))

	# 1. Very Big Waterfall & Stream West of Barn (behind West Dirt Pile, recessed into 15m cliff)
	var cas_root := Node3D.new()
	cas_root.position = Vector3(-68.0, 0.0, -42.0)
	env_root.add_child(cas_root)
	var cas_sheet := _build_waterfall_sheet(6.8, 12.2, 4.2)
	cas_sheet.position = Vector3(0.0, -1.2, -1.2)
	cas_root.add_child(cas_sheet)
	var cas_pool: MeshInstance3D = w3d._make_cyl(6.2, 6.8, 0.35, water_fluid_m)
	cas_pool.position = Vector3(0.0, -0.55, 4.4)
	cas_root.add_child(cas_pool)
	var cas_mist := _make_mist_particles(3.4)
	cas_mist.position = Vector3(0.0, 0.4, 4.2)
	cas_root.add_child(cas_mist)
	var cas_stream := _build_fluid_ribbon(Vector3(0.0, -0.35, 7.5), Vector3(1.5, -0.22, 28.0), 4.8)
	cas_root.add_child(cas_stream)
	for br_off: Array in [
		[Vector3(-5.2, 0.0, 1.2), "kenney_nature/cliff_waterfall_rock.glb", 7.2, 0.0],
		[Vector3(5.4, 0.0, 1.5), "kenney_nature/cliff_block_rock.glb", 6.8, -90.0],
		[Vector3(-4.8, 0.0, 5.8), "kept_poly_pixel/Cliff_Rock_4.glb", 4.0, 95.0],
		[Vector3(4.6, 0.0, 6.2), "kenney_nature/lily_large.glb", 1.8, 160.0],
		[Vector3(-6.4, 0.0, -1.5), "kept_nature/glTF/Pine_1.gltf", 8.5, 20.0],
		[Vector3(6.8, 0.0, -1.0), "kept_nature/glTF/Pine_3.gltf", 9.0, 110.0],
	]:
		var bp_m: Vector3 = br_off[0] as Vector3
		var bwy: float = terrain_height_at(-68.0 + bp_m.x, -42.0 + bp_m.z, fsize_m)
		w3d._place_nature_prop(cas_root, "res://assets/models/" + str(br_off[1]), Vector3(bp_m.x, bwy - 0.2, bp_m.z), float(br_off[2]), float(br_off[3]))
	var cas_gen_y: float = terrain_height_at(-62.5, -36.5, fsize_m)
	var cas_gen: Node3D = w3d._load_normalized_asset("res://assets/models/kept_poly_pixel/Generator.glb", 2.8, Vector3(0.0, -35.0, 0.0), 0.0)
	if cas_gen != null:
		cas_gen.position = Vector3(5.5, cas_gen_y, 5.5)
		cas_root.add_child(cas_gen)
	explore_landmarks.append({"id": "cascade", "kind": "power_cascade", "title": "West Big Waterfall", "root": cas_root})

	# 2. Geothermal Vent & Lava Fissure (NE Ridge)
	var geo_pos := Vector3(fsize_m.x + 72.0, 0.0, -62.0)
	geo_pos.y = terrain_height_at(geo_pos.x, geo_pos.z, fsize_m)
	var geo_root := Node3D.new()
	geo_root.position = geo_pos
	env_root.add_child(geo_root)
	var geo_mound := ArtKit3D.make_skewed_box(Vector3(9.0, 2.8, 8.0), Vector2(0.14, 0.08), 0.84, basalt_m)
	geo_mound.position = Vector3(0.0, 1.4, 0.0)
	geo_root.add_child(geo_mound)
	var lava_pool: MeshInstance3D = w3d._make_cyl(2.8, 3.2, 0.25, lava_m)
	lava_pool.position = Vector3(0.0, 2.85, 0.0)
	geo_root.add_child(lava_pool)
	var geo_tower: MeshInstance3D = w3d._make_cyl(0.65, 1.05, 7.6, brass_m)
	geo_tower.position = Vector3(-3.2, 3.8, 1.8)
	geo_root.add_child(geo_tower)
	var geo_beacon: MeshInstance3D = w3d._make_sphere(1.15, lava_m)
	geo_beacon.position = Vector3(0.0, 5.4, 0.0)
	geo_root.add_child(geo_beacon)
	var geo_gen: Node3D = w3d._load_normalized_asset("res://assets/models/kept_poly_pixel/Generator.glb", 3.0, Vector3(0.0, 45.0, 0.0), 0.0)
	if geo_gen != null:
		geo_gen.position = Vector3(-4.4, 0.0, 3.0)
		geo_root.add_child(geo_gen)
	explore_landmarks.append({"id": "geothermal", "kind": "power_geo", "title": "Geothermal & Lava Vent", "root": geo_root})

	# 3. Wild Beehive & Apiary Tree (SE Meadow behind SE Dirt Pile)
	var bee_pos := Vector3(fsize_m.x + 62.0, 0.0, fsize_m.y + 48.0)
	bee_pos.y = terrain_height_at(bee_pos.x, bee_pos.z, fsize_m)
	var bee_root := Node3D.new()
	bee_root.position = bee_pos
	env_root.add_child(bee_root)
	var bee_tree: Node3D = w3d._build_ghibli_tree_3d(2.4, true)
	bee_root.add_child(bee_tree)
	for h_off: Vector3 in [Vector3(-1.4, 2.9, 1.2), Vector3(1.2, 3.2, 1.1)]:
		var hive: MeshInstance3D = w3d._make_sphere(0.52, honey_m)
		hive.scale = Vector3(0.85, 1.35, 0.85)
		hive.position = h_off
		bee_root.add_child(hive)
	explore_landmarks.append({"id": "beehive", "kind": "beehive", "title": "Wild Beehive", "root": bee_root})

	# 3.5. Wild Mint, Pine Resin & Mineral Salt Lick
	var mint_pos := Vector3(-62.0, 0.0, -14.0)
	mint_pos.y = terrain_height_at(mint_pos.x, mint_pos.z, fsize_m)
	var mint_root := Node3D.new()
	mint_root.position = mint_pos
	env_root.add_child(mint_root)
	var mint_m: ShaderMaterial = w3d._mat(Color(0.24, 0.86, 0.56), 0.72)
	for m_off: Vector3 in [Vector3(0.0, 0.35, 0.0), Vector3(-0.7, 0.30, 0.5), Vector3(0.7, 0.32, -0.4)]:
		var tuft: MeshInstance3D = w3d._make_sphere(0.45, mint_m)
		tuft.scale = Vector3(1.1, 0.75, 1.1)
		tuft.position = m_off
		mint_root.add_child(tuft)
	explore_landmarks.append({"id": "mint_patch", "kind": "mint", "title": "Wild Mint Patch", "root": mint_root})

	var resin_pos := Vector3(-48.0, 0.0, fsize_m.y + 52.0)
	resin_pos.y = terrain_height_at(resin_pos.x, resin_pos.z, fsize_m)
	var resin_root := Node3D.new()
	resin_root.position = resin_pos
	env_root.add_child(resin_root)
	w3d._place_nature_prop(resin_root, "res://assets/models/kept_nature/glTF/Pine_2.gltf", Vector3.ZERO, 8.5, 25.0)
	var tap_bucket: MeshInstance3D = w3d._make_cyl(0.28, 0.22, 0.48, brass_m)
	tap_bucket.position = Vector3(0.55, 1.05, 0.35)
	resin_root.add_child(tap_bucket)
	explore_landmarks.append({"id": "pine_resin", "kind": "resin", "title": "Pine Resin Tap", "root": resin_root})

	var salt_pos := Vector3(fsize_m.x + 64.0, 0.0, -12.0)
	salt_pos.y = terrain_height_at(salt_pos.x, salt_pos.z, fsize_m)
	var salt_root := Node3D.new()
	salt_root.position = salt_pos
	env_root.add_child(salt_root)
	var salt_m: ShaderMaterial = w3d._mat(Color(0.94, 0.90, 0.88), 0.55, 0.25)
	var salt_rock := ArtKit3D.make_skewed_box(Vector3(1.8, 1.4, 1.5), Vector2(0.12, -0.06), 0.88, salt_m)
	salt_rock.position = Vector3(0.0, 0.7, 0.0)
	salt_root.add_child(salt_rock)
	var salt_miner: Node3D = w3d._load_normalized_asset("res://assets/models/kept_poly_pixel/Electric_Miner.glb", 2.8, Vector3(0.0, -30.0, 0.0), 0.0)
	if salt_miner != null:
		salt_miner.position = Vector3(-2.4, 0.0, 1.2)
		salt_root.add_child(salt_miner)
	explore_landmarks.append({"id": "salt_lick", "kind": "salt", "title": "Mineral Salt Lick", "root": salt_root})

	# 4. Three Abandoned Farm Relics
	var relic_defs: Array = [
		["relic_tractor", "Rusted Tractor", Vector3(-68.0, 0.0, 14.0)],
		["relic_windmill", "Old Windmill Gear", Vector3(fsize_m.x + 70.0, 0.0, 18.0)],
		["relic_alembic", "Ancient Copper Alembic", Vector3(12.0, 0.0, -64.0)],
	]
	for rd: Array in relic_defs:
		var rp: Vector3 = rd[2] as Vector3
		rp.y = terrain_height_at(rp.x, rp.z, fsize_m)
		var r_root := Node3D.new()
		r_root.position = rp
		env_root.add_child(r_root)
		var body := ArtKit3D.make_skewed_box(Vector3(2.2, 1.2, 1.6), Vector2(0.08, 0.05), 0.92, rust_m)
		body.position = Vector3(0.0, 0.85, 0.0)
		r_root.add_child(body)
		var gear: MeshInstance3D = w3d._make_cyl(0.65, 0.65, 0.25, brass_m)
		gear.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		gear.position = Vector3(0.9, 1.1, 0.85)
		r_root.add_child(gear)
		explore_landmarks.append({"id": rd[0], "kind": "relic", "title": rd[1], "root": r_root})

	# 5. Valley Trees, Cliff Rocks & Nature Foliage (sightline-aware placement)
	for tr_i in 18:
		var ang_g: float = float(tr_i) * TAU / 18.0 + 0.2
		var rad_g: float = 36.0 + float((tr_i * 19) % 44)
		var gx: float = fsize_m.x * 0.5 + cos(ang_g) * rad_g
		var gz: float = fsize_m.y * 0.5 + sin(ang_g) * rad_g
		if not _is_clear_for_foliage(gx, gz, fsize_m):
			continue
		var gy: float = terrain_height_at(gx, gz, fsize_m)
		if gy < -0.15:
			continue
		var kenney_pines: Array = [
			"res://assets/models/kenney_nature/tree_pineRoundA.glb",
			"res://assets/models/kenney_nature/tree_pineRoundB.glb",
			"res://assets/models/kenney_nature/tree_pineDefaultA.glb",
			"res://assets/models/kenney_nature/tree_pineTallA.glb",
		]
		var kenney_oaks: Array = [
			"res://assets/models/kenney_nature/tree_oak.glb",
			"res://assets/models/kenney_nature/tree_detailed.glb",
			"res://assets/models/kenney_nature/tree_fat.glb",
			"res://assets/models/kenney_nature/tree_oak_fall.glb",
			"res://assets/models/kenney_nature/tree_detailed_fall.glb",
		]
		var tree_glb: String = str(kenney_pines[tr_i % kenney_pines.size()]) if gy > 2.0 else str(kenney_oaks[tr_i % kenney_oaks.size()])
		w3d._place_nature_prop(env_root, tree_glb, Vector3(gx, gy - 0.1, gz), 7.4 + float(tr_i % 3) * 1.1, float(tr_i * 47))

	for rk_i in 16:
		var r_ang: float = float(rk_i) * TAU / 16.0 + 0.45
		var r_rad: float = 32.0 + float((rk_i * 17) % 48)
		var rx: float = fsize_m.x * 0.5 + cos(r_ang) * r_rad
		var rz: float = fsize_m.y * 0.5 + sin(r_ang) * r_rad
		if not _is_clear_for_foliage(rx, rz, fsize_m):
			continue
		var ry: float = terrain_height_at(rx, rz, fsize_m)
		var rk_path: String = ("res://assets/models/kept_poly_pixel/Cliff_Rock_%d.glb" % ((rk_i % 5) + 1)) if rk_i % 2 == 0 else ("res://assets/models/kept_nature/glTF/Rock_Medium_%d.gltf" % ((rk_i % 3) + 1))
		w3d._place_nature_prop(env_root, rk_path, Vector3(rx, ry - 0.15, rz), 2.6 + float(rk_i % 4) * 0.7, float(rk_i * 63))

	# 6. Barn Yard Props & Outer Meadow Foliage
	var barn_base_p: Vector3 = w3d.to_3d(w3d.main.barn.global_position, 0.0) if (w3d.main != null and w3d.main.barn != null) else Vector3(-6.0, 0.0, -6.0)
	var farm_props: Array = [
		["res://assets/models/kept_poly_pixel/Wheelbarrow.glb", barn_base_p + Vector3(-5.8, 0.0, 4.4), Vector3(0.0, 35.0, 0.0), 1.65],
		["res://assets/models/kept_poly_pixel/Lawn_Mower.glb", barn_base_p + Vector3(5.6, 0.0, 4.6), Vector3(0.0, -40.0, 0.0), 1.45],
		["res://assets/models/kept_poly_pixel/Cultivator.glb", barn_base_p + Vector3(-7.4, 0.0, -3.5), Vector3(0.0, 18.0, 0.0), 2.45],
		["res://assets/models/kept_poly_pixel/Hoe.glb", barn_base_p + Vector3(-4.2, 0.0, 5.2), Vector3(18.0, 20.0, 0.0), 1.45],
		["res://assets/models/kept_poly_pixel/Pitchfork.glb", barn_base_p + Vector3(-3.6, 0.0, 5.4), Vector3(-16.0, -25.0, 0.0), 1.55],
		["res://assets/models/kept_poly_pixel/Shovel.glb", barn_base_p + Vector3(4.5, 0.0, 4.8), Vector3(14.0, 60.0, 0.0), 1.45],
		["res://assets/models/kept_poly_pixel/Ladder.glb", barn_base_p + Vector3(-5.4, 0.0, 1.5), Vector3(12.0, 0.0, 0.0), 3.2],
		["res://assets/models/kept_poly_pixel/Pickaxe.glb", Vector3(fsize_m.x + 38.5, 0.0, -8.5), Vector3(20.0, 40.0, 0.0), 1.4],
	]
	for fp: Array in farm_props:
		var fp_n: Node3D = w3d._load_normalized_asset(str(fp[0]), float(fp[3]), fp[2] as Vector3, 0.0)
		if fp_n != null:
			fp_n.position = fp[1] as Vector3
			env_root.add_child(fp_n)

	var nature_foliage: Array = [
		"res://assets/models/kept_nature/glTF/Bush_Common.gltf",
		"res://assets/models/kept_nature/glTF/Bush_Common_Flowers.gltf",
		"res://assets/models/kept_nature/glTF/Fern_1.gltf",
		"res://assets/models/kept_nature/glTF/Clover_1.gltf",
		"res://assets/models/kept_nature/glTF/Clover_2.gltf",
		"res://assets/models/kept_nature/glTF/Flower_3_Group.gltf",
		"res://assets/models/kept_nature/glTF/Flower_3_Single.gltf",
		"res://assets/models/kept_nature/glTF/Flower_4_Group.gltf",
		"res://assets/models/kept_nature/glTF/Flower_4_Single.gltf",
		"res://assets/models/kept_nature/glTF/Grass_Common_Short.gltf",
		"res://assets/models/kept_nature/glTF/Grass_Common_Tall.gltf",
		"res://assets/models/kept_nature/glTF/Grass_Wispy_Short.gltf",
		"res://assets/models/kept_nature/glTF/Grass_Wispy_Tall.gltf",
		"res://assets/models/kept_nature/glTF/Mushroom_Common.gltf",
		"res://assets/models/kept_nature/glTF/Mushroom_Laetiporus.gltf",
		"res://assets/models/kept_nature/glTF/Plant_1.gltf",
		"res://assets/models/kept_nature/glTF/Plant_7.gltf",
		"res://assets/models/kenney_nature/flower_yellowA.glb",
		"res://assets/models/kenney_nature/flower_purpleA.glb",
		"res://assets/models/kenney_nature/flower_redA.glb",
		"res://assets/models/kenney_nature/mushroom_redGroup.glb",
	]
	for ex_i in 110:
		var ang_t: float = float(ex_i) * TAU / 110.0 + float(ex_i % 7) * 0.09
		var rad_t: float = 34.0 + float((ex_i * 13) % 54)
		var tx_p: float = fsize_m.x * 0.5 + cos(ang_t) * rad_t
		var tz_p: float = fsize_m.y * 0.5 + sin(ang_t) * rad_t
		if not _is_clear_for_foliage(tx_p, tz_p, fsize_m):
			continue
		var ty_p: float = terrain_height_at(tx_p, tz_p, fsize_m)
		if ty_p < -0.15:
			continue
		var kenney_pines2: Array = [
			"res://assets/models/kenney_nature/tree_pineRoundA.glb",
			"res://assets/models/kenney_nature/tree_pineRoundC.glb",
			"res://assets/models/kenney_nature/tree_pineDefaultB.glb",
			"res://assets/models/kenney_nature/tree_pineTallB.glb",
		]
		var kenney_oaks2: Array = [
			"res://assets/models/kenney_nature/tree_oak.glb",
			"res://assets/models/kenney_nature/tree_detailed.glb",
			"res://assets/models/kenney_nature/tree_fat.glb",
			"res://assets/models/kenney_nature/tree_oak_fall.glb",
			"res://assets/models/kenney_nature/tree_plateau.glb",
		]
		var ex_glb: String = str(kenney_pines2[ex_i % kenney_pines2.size()]) if ty_p > 2.2 else str(kenney_oaks2[ex_i % kenney_oaks2.size()])
		var ex_h: float = 4.2 + float((ex_i * 13) % 74) * 0.10
		w3d._place_nature_prop(env_root, ex_glb, Vector3(tx_p, ty_p - 0.1, tz_p), ex_h, float((ex_i * 73) % 360))

	for nf_i in 220:
		var ang_f: float = float(nf_i) * TAU / 220.0 + float(nf_i % 9) * 0.07
		var rad_f: float = 24.0 + float((nf_i * 17) % 62)
		var fx: float = fsize_m.x * 0.5 + cos(ang_f) * rad_f
		var fz: float = fsize_m.y * 0.5 + sin(ang_f) * rad_f
		if not _is_clear_for_foliage(fx, fz, fsize_m):
			continue
		var fy: float = terrain_height_at(fx, fz, fsize_m)
		if fy < -0.15:
			continue
		var nf_path: String = str(nature_foliage[nf_i % nature_foliage.size()])
		var nf_size: float = 1.65 if nf_i % 13 < 2 else (1.05 if nf_i % 13 < 6 else 0.72)
		w3d._place_nature_prop(env_root, nf_path, Vector3(fx, fy - 0.04, fz), nf_size, float((nf_i * 53) % 360))

	# 7. Tech-Gated Outer Obstacles: West Dirt Pile + Bulldozer, SE Dirt Pile + Bulldozer, Wide River + Rope Bridge + Crane
	var dirt_m: ShaderMaterial = w3d._mat(Color(0.44, 0.27, 0.16), 0.94)
	var rockslide_root := Node3D.new()
	rockslide_root.position = Vector3(-32.0, terrain_height_at(-32.0, -8.0, fsize_m), -8.0)
	env_root.add_child(rockslide_root)
	var rs_boulders := Node3D.new()
	rs_boulders.visible = not Game.rockslide_cleared
	for rb_off: Vector3 in [Vector3(0.0, 0.8, 0.0), Vector3(-2.0, 0.6, 3.0), Vector3(1.8, 0.7, -3.2), Vector3(-0.8, 0.5, 6.2), Vector3(1.0, 0.5, -6.0)]:
		var dm: MeshInstance3D = w3d._make_sphere(2.6, dirt_m)
		dm.scale = Vector3(1.35, 0.82, 1.25)
		dm.position = rb_off
		rs_boulders.add_child(dm)
	rockslide_root.add_child(rs_boulders)
	var rs_dozer: Node3D = w3d._load_normalized_asset("res://assets/models/kept_poly_pixel/Bulldozer/Bulldozer.obj", 3.8, Vector3(0.0, -65.0, 0.0), 0.0)
	if rs_dozer != null:
		rs_dozer.position = Vector3(5.2, 0.0, 2.4)
		rockslide_root.add_child(rs_dozer)
	explore_landmarks.append({"id": "gate_rockslide", "kind": "gate_rockslide", "title": "West Dirt Pile", "root": rockslide_root, "gate_node": rs_boulders})

	var se_dp_pos := Vector3(fsize_m.x + 34.0, 0.0, fsize_m.y + 22.0)
	se_dp_pos.y = terrain_height_at(se_dp_pos.x, se_dp_pos.z, fsize_m)
	var dirt_se_root := Node3D.new()
	dirt_se_root.position = se_dp_pos
	env_root.add_child(dirt_se_root)
	var se_mounds := Node3D.new()
	se_mounds.visible = not Game.dirt_se_cleared
	for se_off: Vector3 in [Vector3(0.0, 0.8, 0.0), Vector3(-2.2, 0.6, 2.0), Vector3(2.4, 0.7, -1.8)]:
		var dm_se: MeshInstance3D = w3d._make_sphere(2.5, dirt_m)
		dm_se.scale = Vector3(1.3, 0.8, 1.2)
		dm_se.position = se_off
		se_mounds.add_child(dm_se)
	dirt_se_root.add_child(se_mounds)
	var se_dozer: Node3D = w3d._load_normalized_asset("res://assets/models/kept_poly_pixel/Bulldozer/Bulldozer.obj", 3.6, Vector3(0.0, 125.0, 0.0), 0.0)
	if se_dozer != null:
		se_dozer.position = Vector3(-4.4, 0.0, -2.4)
		dirt_se_root.add_child(se_dozer)
	explore_landmarks.append({"id": "gate_dirt_se", "kind": "gate_dirt_se", "title": "SE Dirt Pile", "root": dirt_se_root, "gate_node": se_mounds})

	# Wide River South/SW of Barn & Pasture
	var river_p0 := Vector3(-80.0, -0.35, fsize_m.y + 28.0)
	var river_p1 := Vector3(fsize_m.x + 50.0, -0.35, fsize_m.y + 42.0)
	env_root.add_child(_build_fluid_ribbon(river_p0, river_p1, 8.2))
	for rb_i in 22:
		var t_r: float = float(rb_i) / 21.0
		var rx_b: float = lerpf(-76.0, fsize_m.x + 44.0, t_r)
		var rz_b: float = lerpf(fsize_m.y + 28.0, fsize_m.y + 42.0, t_r) + (5.4 if rb_i % 2 == 0 else -5.4)
		if absf(rx_b - 2.0) < 5.5:
			continue
		var r_prop: String = "res://assets/models/kept_poly_pixel/Cliff_Rock_%d.glb" % ((rb_i % 5) + 1) if rb_i % 3 == 0 else "res://assets/models/kept_nature/glTF/Pebble_Round_%d.gltf" % ((rb_i % 5) + 1)
		w3d._place_nature_prop(env_root, r_prop, Vector3(rx_b, terrain_height_at(rx_b, rz_b, fsize_m) - 0.1, rz_b), 2.5 if rb_i % 3 == 0 else 1.2, float(rb_i * 51))

	var br_z: float = river_z_at(2.0, fsize_m)
	var bridge_root := Node3D.new()
	bridge_root.position = Vector3(2.0, 0.0, br_z)
	env_root.add_child(bridge_root)
	var wood_br_m: ShaderMaterial = w3d._mat(Color(0.56, 0.38, 0.22), 0.85)
	var abut_n: MeshInstance3D = w3d._make_box(Vector3(4.8, 1.1, 2.0), rock_m)
	abut_n.position = Vector3(0.0, -0.1, -4.4)
	bridge_root.add_child(abut_n)
	var abut_s: MeshInstance3D = w3d._make_box(Vector3(4.8, 1.1, 2.0), rock_m)
	abut_s.position = Vector3(0.0, -0.1, 4.4)
	bridge_root.add_child(abut_s)
	var broken_grp := Node3D.new()
	broken_grp.visible = not Game.bridge_built
	var stub_n: MeshInstance3D = w3d._make_box(Vector3(4.4, 0.26, 2.4), wood_br_m)
	stub_n.position = Vector3(0.0, 0.28, -2.8)
	stub_n.rotation_degrees = Vector3(14.0, 0.0, 4.0)
	broken_grp.add_child(stub_n)
	var stub_s: MeshInstance3D = w3d._make_box(Vector3(4.4, 0.26, 2.2), wood_br_m)
	stub_s.position = Vector3(0.0, 0.24, 2.9)
	stub_s.rotation_degrees = Vector3(-16.0, 0.0, -5.0)
	broken_grp.add_child(stub_s)
	bridge_root.add_child(broken_grp)
	var bridge_deck: Node3D = w3d._load_normalized_asset("res://assets/models/kenney_nature/bridge_wood.glb", 10.2, Vector3(0.0, 90.0, 0.0), 0.1)
	if bridge_deck == null:
		bridge_deck = w3d._load_normalized_asset("res://assets/models/kept_poly_pixel/Rope_Bridge.glb", 10.2, Vector3(0.0, 90.0, 0.0), 0.1)
	if bridge_deck == null:
		bridge_deck = w3d._make_box(Vector3(4.6, 0.30, 9.6), wood_br_m)
		bridge_deck.position = Vector3(0.0, 0.38, 0.0)
	bridge_deck.visible = Game.bridge_built
	bridge_root.add_child(bridge_deck)
	var br_crane: Node3D = w3d._load_normalized_asset("res://assets/models/kept_poly_pixel/Crane_1.glb", 4.6, Vector3(0.0, -40.0, 0.0), 0.0)
	if br_crane != null:
		br_crane.position = Vector3(4.6, terrain_height_at(6.6, br_z - 5.4, fsize_m), -5.4)
		bridge_root.add_child(br_crane)
	explore_landmarks.append({"id": "gate_bridge", "kind": "gate_bridge", "title": "Broken River Bridge", "root": bridge_root, "bridge_node": bridge_deck, "broken_node": broken_grp})

	for sg_d: Array in [
		[Vector3(-18.0, 0.0, -10.0), "W: DIRT PILE -> BIG WATERFALL & MINT"],
		[Vector3(fsize_m.x + 20.0, 0.0, -14.0), "NE: GEOTHERMAL & SALT"],
		[Vector3(fsize_m.x + 22.0, 0.0, fsize_m.y + 14.0), "SE: DIRT PILE -> APIARY GROVE"],
	]:
		var sgp: Vector3 = sg_d[0] as Vector3
		sgp.y = terrain_height_at(sgp.x, sgp.z, fsize_m)
		var sp_n := Node3D.new()
		sp_n.position = sgp
		env_root.add_child(sp_n)
		var post: MeshInstance3D = w3d._make_cyl(0.12, 0.14, 2.2, w3d._mat(Color(0.46, 0.30, 0.18), 0.88))
		post.position = Vector3(0.0, 1.1, 0.0)
		sp_n.add_child(post)
		var slbl: Label3D = w3d._make_label_3d(str(sg_d[1]))
		slbl.position = Vector3(0.0, 2.45, 0.0)
		slbl.pixel_size = 0.005
		sp_n.add_child(slbl)

	# 8. Unlockable New Field across the South/SW River Bridge
	var annex_root := Node3D.new()
	annex_root.position = Vector3(-8.0, 0.0, fsize_m.y + 48.0)
	env_root.add_child(annex_root)
	var annex_post: MeshInstance3D = w3d._make_cyl(0.16, 0.18, 2.4, w3d._mat(Color(0.46, 0.30, 0.18), 0.88))
	annex_post.position = Vector3(0.0, 1.2, 0.0)
	annex_root.add_child(annex_post)
	var annex_field: MeshInstance3D = w3d._make_box(Vector3(24.0, 0.08, 18.0), w3d._mat(Color(0.24, 0.50, 0.22), 0.90))
	annex_field.position = Vector3(0.0, 0.04, 9.0)
	annex_field.visible = Game.annex_field_unlocked
	annex_root.add_child(annex_field)
	explore_landmarks.append({"id": "annex_pasture", "kind": "annex_pasture", "title": "3rd Clover Pasture", "root": annex_root, "field_node": annex_field})
