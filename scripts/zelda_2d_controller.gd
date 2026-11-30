class_name Zelda2DController
extends Node2D

const FARMER_TEX: Texture2D = preload("res://assets/world/farmer_clean.svg")

var main: Node2D = null
var farmer_pos := Vector2(120.0, -64.0)
var farmer_vel := Vector2.ZERO
var farmer_walk_anim: float = 0.0
var facing_dir := Vector2(0.0, 1.0)
var slash_timer: float = 0.0
var slash_cooldown: float = 0.0
var slash_dir := Vector2(0.0, 1.0)
var _prompt_text: String = ""
var _prompt_pos: Vector2 = Vector2.ZERO
var _active_target_kind: String = ""
var _slash_particles: Array = []
var _slash_popups: Array = []
var _grade_layer: CanvasLayer = null
var _cursor_layer: CanvasLayer = null
var _glove_cursor: Control = null
var _touch_mode: bool = DisplayServer.is_touchscreen_available()
var _touch_hud: Control = null
var _stick_touch_idx: int = -1
var _stick_origin := Vector2(110.0, 595.0)
var _stick_curr := Vector2(110.0, 595.0)
var touch_move_vec := Vector2.ZERO


class TouchOverlay extends Control:
	var owner_ctrl: Zelda2DController = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		if owner_ctrl == null or not owner_ctrl._touch_mode:
			return
		# Bottom-left virtual thumbstick
		var base: Vector2 = owner_ctrl._stick_origin
		var knob: Vector2 = owner_ctrl._stick_curr if owner_ctrl._stick_touch_idx >= 0 else base
		draw_circle(base, 50.0, Color(0.14, 0.12, 0.10, 0.28))
		draw_arc(base, 50.0, 0.0, TAU, 32, Color(0.98, 0.94, 0.82, 0.55), 2.5, true)
		draw_circle(knob, 22.0, Color(0.98, 0.94, 0.82, 0.72))

		# Bottom-right MOW button
		var mow_rect := Rect2(Vector2(1136.0, 558.0), Vector2(106.0, 56.0))
		draw_rect(mow_rect, Color(0.32, 0.58, 0.28, 0.86), true)
		draw_rect(mow_rect, Color(0.98, 0.94, 0.82, 0.85), false, 2.5)
		draw_string(UiStyle.BOLD_FONT, mow_rect.position + Vector2(28.0, 35.0), "MOW", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.99, 0.97, 0.90))

		# Optional ACT button when near Barn or Open Gate
		if owner_ctrl._active_target_kind != "":
			var act_rect := Rect2(Vector2(1014.0, 558.0), Vector2(106.0, 56.0))
			draw_rect(act_rect, Color(0.78, 0.54, 0.18, 0.88), true)
			draw_rect(act_rect, Color(0.98, 0.94, 0.82, 0.85), false, 2.5)
			var lbl: String = "NEXT" if owner_ctrl._active_target_kind == "gate" else "BARN"
			draw_string(UiStyle.BOLD_FONT, act_rect.position + Vector2(24.0, 35.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.99, 0.97, 0.90))
var _field_butterflies: Array = []


class FarmerGloveCursor extends Control:
	var pressing: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(36, 36)

	func _draw() -> void:
		var ink := Color(0.16, 0.12, 0.10, 0.96)
		var glove_col := Color(0.98, 0.82, 0.28)
		var glove_hi := Color(1.0, 0.92, 0.56)
		var cuff_col := Color(0.58, 0.36, 0.20)
		var sc: float = 0.90 if pressing else 1.0
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(sc, sc))
		# Fine tapered pointing index finger with exact hotspot at (0, 0)
		var finger := PackedVector2Array([
			Vector2(0.0, 0.0),
			Vector2(14.0, 7.0),
			Vector2(18.0, 13.0),
			Vector2(13.0, 21.0),
			Vector2(7.0, 17.0),
		])
		var shadow_pts := PackedVector2Array()
		for pt in finger:
			shadow_pts.append(pt + Vector2(1.5, 2.0))
		draw_colored_polygon(shadow_pts, Color(0.10, 0.08, 0.06, 0.32))
		draw_colored_polygon(finger, glove_col)
		var closed := finger.duplicate()
		closed.append(finger[0])
		draw_polyline(closed, ink, 2.0, true)
		# Highlight & leather wrist cuff
		draw_line(Vector2(3.5, 3.0), Vector2(11.0, 9.0), glove_hi, 2.0, true)
		var cuff := PackedVector2Array([Vector2(11.0, 19.0), Vector2(17.5, 13.5), Vector2(22.0, 18.0), Vector2(15.5, 23.5)])
		draw_colored_polygon(cuff, cuff_col)
		var cuff_c := cuff.duplicate()
		cuff_c.append(cuff[0])
		draw_polyline(cuff_c, ink, 1.8, true)


func setup(p_main: Node2D) -> void:
	main = p_main
	z_index = 45
	if main.barn != null:
		farmer_pos = main.barn.global_position + Vector2(68.0, 72.0)
	_setup_cozy_grade_pass()
	_setup_glove_cursor()
	_init_field_butterflies()


func _init_field_butterflies() -> void:
	_field_butterflies.clear()
	var cols := [Color(1.0, 0.78, 0.88), Color(1.0, 0.94, 0.54), Color(0.76, 0.90, 1.0)]
	var fsize: Vector2 = main.field.field_size() if main != null and main.field != null else Vector2(800.0, 560.0)
	for i in 2:
		var bp := Vector2(randf_range(80.0, fsize.x - 80.0), randf_range(60.0, fsize.y - 60.0))
		_field_butterflies.append({
			"pos": bp,
			"target": bp + Vector2(randf_range(-140.0, 140.0), randf_range(-100.0, 100.0)),
			"phase": randf() * TAU,
			"speed": randf_range(20.0, 34.0),
			"rest_timer": randf_range(2.0, 8.0),
			"color": cols[i % cols.size()]
		})


func _setup_cozy_grade_pass() -> void:
	if main == null:
		return
	if main.ui != null:
		main.ui.layer = 10
	_grade_layer = CanvasLayer.new()
	_grade_layer.layer = 1
	main.add_child(_grade_layer)
	var rect := ColorRect.new()
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;

void fragment() {
	vec3 col = texture(screen_tex, SCREEN_UV).rgb;
	// Crisp native-res golden-hour Ghibli warmth & soft honey-amber storybook vignette
	float vig = smoothstep(0.36, 0.94, length(SCREEN_UV - vec2(0.5, 0.5)));
	col = mix(col * vec3(1.03, 1.01, 0.96), col * vec3(0.95, 0.89, 0.80), vig * 0.36);
	COLOR = vec4(col, 1.0);
}
"""
	var sm := ShaderMaterial.new()
	sm.shader = sh
	rect.material = sm
	_grade_layer.add_child(rect)


func _setup_glove_cursor() -> void:
	if main == null:
		return
	_cursor_layer = CanvasLayer.new()
	_cursor_layer.layer = 30
	main.add_child(_cursor_layer)
	_glove_cursor = FarmerGloveCursor.new()
	_cursor_layer.add_child(_glove_cursor)
	_touch_hud = TouchOverlay.new()
	_touch_hud.owner_ctrl = self
	_cursor_layer.add_child(_touch_hud)


func _unhandled_input(event: InputEvent) -> void:
	if main == null or not main.zelda_2d_mode:
		return
	if main.ui != null and main.ui.is_window_open():
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event
		_touch_mode = true
		var p: Vector2 = st.position
		if st.pressed:
			var mow_rect := Rect2(Vector2(1136.0, 558.0), Vector2(106.0, 56.0))
			var act_rect := Rect2(Vector2(1014.0, 558.0), Vector2(106.0, 56.0))
			if mow_rect.has_point(p):
				_trigger_slash()
				get_viewport().set_input_as_handled()
				return
			if _active_target_kind != "" and act_rect.has_point(p):
				_activate_target()
				get_viewport().set_input_as_handled()
				return
			if p.x < 260.0 and p.y > 460.0 and _stick_touch_idx < 0:
				_stick_touch_idx = st.index
				_stick_curr = _stick_origin + (p - _stick_origin).limit_length(46.0)
				touch_move_vec = ((_stick_curr - _stick_origin) / 46.0).limit_length(1.0)
				get_viewport().set_input_as_handled()
				return
		elif st.index == _stick_touch_idx:
			_stick_touch_idx = -1
			_stick_curr = _stick_origin
			touch_move_vec = Vector2.ZERO
			get_viewport().set_input_as_handled()
			return
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event
		_touch_mode = true
		if sd.index == _stick_touch_idx:
			_stick_curr = _stick_origin + (sd.position - _stick_origin).limit_length(46.0)
			touch_move_vec = ((_stick_curr - _stick_origin) / 46.0).limit_length(1.0)
			get_viewport().set_input_as_handled()
			return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			var mouse_w: Vector2 = main.get_global_mouse_position()
			var to_m: Vector2 = mouse_w - farmer_pos
			if to_m.length() > 8.0:
				facing_dir = to_m.normalized()
			# Click anywhere on Barn (roof, wall, or doorway) to toggle Farm Journal
			if main.barn != null:
				var barn_rect := Rect2(main.barn.global_position - Vector2(105.0, 155.0), Vector2(210.0, 185.0))
				if barn_rect.has_point(mouse_w):
					if main.ui != null:
						main.ui.toggle_barn()
					get_viewport().set_input_as_handled()
					return
			# Click an open Gate to enter the Next Pasture
			if main.farm != null and main.farm.gate_open and mouse_w.distance_to(main.farm.gate_point()) < 68.0:
				if main.has_method("_through_gate"):
					main._through_gate()
				get_viewport().set_input_as_handled()
				return
			# Click a Goat to pet it for hearts and zoomies
			var clicked_goat: Goat = null
			var best_gd: float = 52.0
			for g: Goat in main.herd:
				if is_instance_valid(g) and g.global_position.distance_to(mouse_w) < best_gd:
					best_gd = g.global_position.distance_to(mouse_w)
					clicked_goat = g
			if clicked_goat != null:
				clicked_goat.pet()
				get_viewport().set_input_as_handled()
				return
			# Click on the active Herding Flag to pick it up, or click pasture to place/move it
			if main.field != null and main.field.has_flag and mouse_w.distance_to(main.field.flag_position) < 28.0:
				if main.has_method("_toggle_flag"):
					main._toggle_flag()
				get_viewport().set_input_as_handled()
				return
			if main.field != null and main.has_method("_place_flag_at"):
				main._place_flag_at(main.field.clamp_point(mouse_w))
			get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: InputEventKey = event
		if k.keycode == KEY_SPACE:
			_trigger_slash()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("interact") or k.keycode == KEY_E:
			if _active_target_kind != "":
				_activate_target()
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if main == null or not main.zelda_2d_mode:
		return
	slash_cooldown = maxf(0.0, slash_cooldown - delta)
	slash_timer = maxf(0.0, slash_timer - delta)

	var win_open: bool = main.ui != null and main.ui.is_window_open()
	if _touch_hud != null:
		_touch_hud.visible = _touch_mode and not win_open
		if _touch_hud.visible:
			_touch_hud.queue_redraw()
	if _glove_cursor != null:
		_glove_cursor.visible = not win_open and not _touch_mode
		if _glove_cursor.visible:
			if not OS.has_feature("movie") and Input.mouse_mode != Input.MOUSE_MODE_HIDDEN:
				Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
			_glove_cursor.position = get_viewport().get_mouse_position()
			_glove_cursor.pressing = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			_glove_cursor.queue_redraw()
		elif not OS.has_feature("movie") and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	for i in range(_slash_particles.size() - 1, -1, -1):
		var sp: Dictionary = _slash_particles[i]
		sp["life"] = float(sp["life"]) - delta
		sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * delta
		if float(sp["life"]) <= 0.0:
			_slash_particles.remove_at(i)
	for i in range(_slash_popups.size() - 1, -1, -1):
		var pop: Dictionary = _slash_popups[i]
		pop["life"] = float(pop["life"]) - delta
		pop["pos"] = (pop["pos"] as Vector2) + Vector2(0.0, -36.0 * delta)
		if float(pop["life"]) <= 0.0:
			_slash_popups.remove_at(i)

	var mv := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_down") - Input.get_action_strength("move_up")
	) + touch_move_vec
	if mv.length() > 1.0:
		mv = mv.normalized()
	if not win_open and mv.length() > 0.1:
		facing_dir = mv.normalized()
		var speed: float = 235.0 * (1.38 if Input.is_action_pressed("sprint") else 1.0)
		farmer_vel = mv.normalized() * speed
		farmer_walk_anim += delta * 13.0
	else:
		farmer_vel = Vector2.ZERO

	if farmer_vel.length() > 2.0:
		farmer_pos = _resolve_2d_world_collisions(farmer_pos + farmer_vel * delta)

	var fsize_b: Vector2 = main.field.field_size() if main != null and main.field != null else Vector2(800.0, 560.0)
	for b: Dictionary in _field_butterflies:
		var rest: float = float(b["rest_timer"])
		if rest > 0.0:
			b["rest_timer"] = rest - delta
			b["phase"] = float(b["phase"]) + delta * 2.2
		else:
			var to_tgt: Vector2 = (b["target"] as Vector2) - (b["pos"] as Vector2)
			if to_tgt.length() < 24.0 or randf() < delta * 0.08:
				b["target"] = Vector2(randf_range(60.0, fsize_b.x - 60.0), randf_range(50.0, fsize_b.y - 50.0))
				if randf() < 0.35:
					b["rest_timer"] = randf_range(3.0, 7.0)
			var dir_b: Vector2 = to_tgt.normalized() if to_tgt.length() > 0.1 else Vector2.RIGHT
			var cur_p: Vector2 = b["pos"]
			var wave: Vector2 = Vector2(-dir_b.y, dir_b.x) * sin(float(b["phase"]) * 2.5) * 16.0
			b["pos"] = cur_p + (dir_b * float(b["speed"]) + wave) * delta
			b["phase"] = float(b["phase"]) + delta * 8.5

	_update_context_prompt()
	queue_redraw()


func _resolve_2d_world_collisions(pos: Vector2) -> Vector2:
	if main.farm == null or main.field == null:
		return pos
	var a: Vector2 = main.field.field_size()
	var res := Vector2(clampf(pos.x, -110.0, a.x + 110.0), clampf(pos.y, -48.0, a.y + 42.0))

	# 1. West Dirt Pile
	if not Game.rockslide_cleared:
		var dp_w := Vector2(-512.0, -128.0)
		var dw: Vector2 = res - dp_w
		if dw.length() < 74.0:
			res = dp_w + (dw.normalized() if dw.length() > 0.01 else Vector2(1.0, 0.0)) * 74.0

	# 2. SE Dirt Pile
	if not Game.dirt_se_cleared:
		var dp_se := Vector2(a.x + 544.0, a.y + 352.0)
		var dse: Vector2 = res - dp_se
		if dse.length() < 72.0:
			res = dp_se + (dse.normalized() if dse.length() > 0.01 else Vector2(-1.0, 0.0)) * 72.0

	# 3. Meandering Wide River & Broken Bridge
	if res.x > -1300.0 and res.x < a.x + 820.0:
		var t_r: float = clampf((res.x + 1280.0) / (a.x + 2080.0), 0.0, 1.0)
		var riv_y: float = a.y + 448.0 + t_r * 224.0 + sin(t_r * PI * 3.2) * 34.0
		var on_bridge: bool = Game.bridge_built and absf(res.x - 32.0) < 42.0
		if not on_bridge and absf(res.y - riv_y) < 58.0:
			res.y = riv_y + (-58.0 if res.y < riv_y else 58.0)

	return res


func _trigger_slash() -> void:
	if slash_cooldown > 0.0 or main.field == null:
		return
	slash_cooldown = 0.24
	slash_timer = 0.18
	slash_dir = facing_dir
	Sfx.play("place", -8.0, 0.22)

	var center_cut: Vector2 = farmer_pos + slash_dir * 34.0
	if main.barn != null and main.barn_factory != null and farmer_pos.distance_to(main.barn.global_position) < 135.0:
		main.barn_factory.trigger_overdrive()
	var cut_res: Vector2 = main.field.eat(center_cut, 36.0, 2.0, true, 1.0)
	var eaten: float = cut_res.x + cut_res.y
	if eaten > 0.01:
		var earned: float = maxf(1.0, eaten * 0.45 * Game.stat("cud_value"))
		Game.add_cud(earned, false)
		_slash_popups.append({
			"pos": center_cut + Vector2(0.0, -14.0),
			"text": "+$%d" % maxi(1, roundi(earned)),
			"life": 0.65,
		})
		var pop_cols: Array = [Color(0.42, 0.88, 0.34), Color(0.98, 0.88, 0.32), Color(1.0, 0.96, 0.86)]
		for _i in 9:
			_slash_particles.append({
				"pos": center_cut + Vector2(randf_range(-18.0, 18.0), randf_range(-18.0, 18.0)),
				"vel": Vector2(randf_range(-90.0, 90.0), randf_range(-110.0, -25.0)),
				"life": 0.42,
				"col": pop_cols[_i % pop_cols.size()],
			})


func _update_context_prompt() -> void:
	_prompt_text = ""
	_active_target_kind = ""
	if main.field == null:
		return
	var p_pos: Vector2 = farmer_pos
	var a: Vector2 = main.field.field_size()
	var best_d: float = 88.0

	if main.barn != null:
		var bd: float = p_pos.distance_to(main.barn.global_position)
		if bd < best_d:
			best_d = bd
			_active_target_kind = "barn"
			_prompt_text = "[E] Open Barn Journal"
			_prompt_pos = main.barn.global_position + Vector2(0.0, -56.0)

	if main.farm != null and main.farm.gate_open:
		var gp: Vector2 = main.farm.gate_point()
		if p_pos.distance_to(gp) < 92.0:
			_active_target_kind = "gate"
			_prompt_text = "[E] Enter Next Pasture"
			_prompt_pos = gp + Vector2(-42.0, -48.0)


func _activate_target() -> void:
	match _active_target_kind:
		"barn":
			if main.ui != null:
				main.ui.open_barn()
		"gate":
			if main.has_method("_through_gate"):
				main._through_gate()


func _draw() -> void:
	if main == null or not main.zelda_2d_mode:
		return
	var ink := Color(0.16, 0.12, 0.10, 0.96)
	var bob: float = absf(sin(farmer_walk_anim)) * 3.0 if farmer_vel.length() > 15.0 else sin(Time.get_ticks_msec() * 0.004) * 1.0

	# 0. Farmer Herd-Leader Aura Ring (goats inside get +45% speed!)
	draw_set_transform(farmer_pos + Vector2(0.0, 8.0), 0.0, Vector2(1.0, 0.56))
	draw_arc(Vector2.ZERO, 135.0, 0.0, TAU, 44, Color(1.0, 0.92, 0.54, 0.22), 2.5, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 1. Playful Zelda Pastel Crescent Sickle Slash Arc
	if slash_timer > 0.0:
		var t: float = 1.0 - (slash_timer / 0.18)
		var base_ang: float = slash_dir.angle()
		var a0: float = base_ang - 1.25 + t * 0.50
		var a1: float = base_ang + 1.25 + t * 0.50
		draw_arc(farmer_pos, 46.0, a0, a1, 18, Color(0.18, 0.14, 0.10, (1.0 - t) * 0.55), 12.0, true)
		draw_arc(farmer_pos, 45.0, a0, a1, 18, Color(1.0, 0.86, 0.94, (1.0 - t) * 0.95), 8.0, true)
		draw_arc(farmer_pos, 35.0, a0 + 0.18, a1 - 0.18, 14, Color(0.72, 0.98, 0.82, (1.0 - t) * 0.80), 4.5, true)

	# 2. Cute Front-Facing 3/4 Chibi Farmer SVG with Lively Walk Animation
	var is_walking: bool = farmer_vel.length() > 15.0
	var s_walk: float = sin(farmer_walk_anim) if is_walking else 0.0
	var bounce: float = absf(s_walk) * 4.2 if is_walking else sin(Time.get_ticks_msec() * 0.004) * 1.0
	var waddle: float = s_walk * 0.11 if is_walking else 0.0
	var squash: float = (absf(s_walk) - 0.5) * 0.07 if is_walking else 0.0
	var fp: Vector2 = farmer_pos + Vector2(0.0, -bounce)
	draw_set_transform(farmer_pos + Vector2(1.0, 15.0), 0.0, Vector2(1.15 - squash * 0.4, 0.48))
	draw_circle(Vector2.ZERO, 14.5, Color(0.14, 0.24, 0.10, 0.22))
	draw_set_transform(fp, waddle, Vector2(1.0 + squash, 1.0 - squash))
	# Animated stepping boots
	var l_lift: float = maxf(0.0, s_walk) * 5.2
	var r_lift: float = maxf(0.0, -s_walk) * 5.2
	var l_boot := Vector2(-4.8 + s_walk * 1.6, 12.2 - l_lift)
	var r_boot := Vector2(4.8 - s_walk * 1.6, 12.2 - r_lift)
	draw_circle(l_boot, 3.8, Color(0.32, 0.23, 0.16))
	draw_circle(r_boot, 3.8, Color(0.32, 0.23, 0.16))
	draw_texture_rect(FARMER_TEX, Rect2(Vector2(-24.0, -34.0), Vector2(48.0, 56.0)), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# 3. Bouncy Cut-Grass, Clover & Pink Petal Pop Particles
	for sp: Dictionary in _slash_particles:
		var alpha: float = clampf(float(sp["life"]) / 0.42, 0.0, 1.0)
		var p_col: Color = sp.get("col", Color(0.42, 0.88, 0.34)) as Color
		p_col.a = alpha
		draw_circle(sp["pos"] as Vector2, 5.4, Color(0.16, 0.12, 0.10, alpha * 0.7))
		draw_circle(sp["pos"] as Vector2, 4.0, p_col)
	for pop: Dictionary in _slash_popups:
		var pa: float = clampf(float(pop["life"]) / 0.65, 0.0, 1.0)
		var pt: String = str(pop["text"])
		var pp: Vector2 = pop["pos"] as Vector2
		draw_string_outline(UiStyle.BOLD_FONT, pp, pt, HORIZONTAL_ALIGNMENT_CENTER, -1, 15, 4, Color(0.16, 0.12, 0.08, pa * 0.92))
		draw_string(UiStyle.BOLD_FONT, pp, pt, HORIZONTAL_ALIGNMENT_CENTER, -1, 15, Color(1.0, 0.92, 0.44, pa))

	# 4. Random, elegant, uncommon butterflies wandering gently across the pasture (never following the player)
	for b: Dictionary in _field_butterflies:
		var bp: Vector2 = b["pos"]
		var is_resting: bool = float(b["rest_timer"]) > 0.0
		var flap_amp: float = 1.8 if is_resting else 4.2
		var flap: float = absf(sin(float(b["phase"]))) * flap_amp + 1.2
		var b_col: Color = b["color"]
		# Subtle shadow beneath resting/low-flying butterfly
		draw_set_transform(bp + Vector2(0.0, 5.0), 0.0, Vector2(1.0, 0.4))
		draw_circle(Vector2.ZERO, 3.2, Color(0.12, 0.20, 0.08, 0.18))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		# Delicate pastel wings with fine dark ink outline
		draw_circle(bp + Vector2(-flap, -1.0), 3.2, b_col)
		draw_circle(bp + Vector2(flap, -1.0), 3.2, b_col)
		draw_circle(bp + Vector2(-flap * 0.75, 1.8), 2.2, b_col.darkened(0.08))
		draw_circle(bp + Vector2(flap * 0.75, 1.8), 2.2, b_col.darkened(0.08))
		# Tiny slender body
		draw_line(bp + Vector2(0.0, -2.5), bp + Vector2(0.0, 2.5), Color(0.22, 0.16, 0.12, 0.85), 1.2)
	var bt: float = Time.get_ticks_msec() * 0.0018
	for m_i in 6:
		var mp := Vector2(
			sin(bt * 0.4 + float(m_i) * 1.9) * 320.0 + 400.0,
			cos(bt * 0.3 + float(m_i) * 2.3) * 220.0 + 280.0
		)
		var m_alpha: float = 0.25 + 0.35 * (0.5 + 0.5 * sin(bt * 2.0 + float(m_i)))
		draw_circle(mp, 2.2, Color(1.0, 0.95, 0.68, m_alpha))

	# 5. Bobbing Context Interact Speech-Bubble Pill
	if _prompt_text != "":
		var bob_p: float = sin(Time.get_ticks_msec() * 0.007) * 3.5
		var pp: Vector2 = _prompt_pos + Vector2(0.0, bob_p)
		var font: Font = ThemeDB.fallback_font
		var sz: Vector2 = font.get_string_size(_prompt_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
		var box := Rect2(pp - Vector2(sz.x * 0.5 + 14.0, 15.0), Vector2(sz.x + 28.0, 28.0))
		draw_rect(box.grow(2.0), Color(0.16, 0.12, 0.10, 0.92), true)
		draw_rect(box, Color(0.98, 0.94, 0.82, 0.96), true)
		draw_rect(box, Color(0.86, 0.62, 0.22, 0.95), false, 2.0)
		draw_string(font, pp + Vector2(-sz.x * 0.5, 4.0), _prompt_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.18, 0.14, 0.10))
