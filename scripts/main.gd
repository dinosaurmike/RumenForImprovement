## The main scene: builds fields, troughs and carts, spawns your goat and the
## helpers, handles mouse, touch and keys, runs the camera, flies barfed cud
## into troughs, moves the herd between fields, and saves and loads.
extends Node2D

const SAVE_PATH: String = "user://goatscaping_save.dat"
## Bump this when the save format changes, so old saves are ignored safely.
const SAVE_VERSION: int = 3
const AUTOSAVE_SECONDS: float = 15.0
const MAX_HERD_SIZE: int = 6
## The part of the screen below the top bar, where the world is shown.
const VIEW_SCREEN_RECT := Rect2(0.0, 72.0, 1280.0, 648.0)
const MAX_ZOOM: float = 1.6
const BOLD_FONT: Font = preload("res://assets/fonts/Quicksand-Bold.ttf")
const World3DViewScript := preload("res://scripts/world_3d_view.gd")
const Zelda2DScript := preload("res://scripts/zelda_2d_controller.gd")
const BarnFactory2DScript := preload("res://scripts/barn_factory_2d.gd")

@export var goat_scene: PackedScene

var field: Field
## The farm around the field, the barn where upgrades live, and the Cud Mill.
var farm: Farm
var barn: Barn
var mill: CudMill
## Your goat, and every helper.
var player: Goat
var helpers: Array = []
## All goats (yours first). Shared with goats for the spatial grid.
var herd: Array = []
## Troughs on the current field. The same list is shared with all goats.
var troughs: Array = []
var carts: Array = []
var grid := HerdGrid.new()
var weather: Weather
var world_3d: CanvasLayer
var zelda_2d_mode: bool = true
var zelda_2d = null
var barn_factory = null

## Saved state of every field visited (field index as text -> Dictionary),
## and where each field's troughs are (index as text -> Array of positions).
var field_states: Dictionary = {}
var field_troughs: Dictionary = {}

enum PlacementMode { NONE, PLACE_NEW, MOVE_EXISTING }

var _flag: HerdFlag
var _ghost: Trough  # The trough being placed or moved, if any.
var _placement_mode: PlacementMode = PlacementMode.NONE
var _moving_from: float = -1.0  # Where a moved trough came from.
var _user_zoom: float = 1.0
var _shake: float = 0.0
var _mouse_walking: bool = false
var _click_target: Vector2 = Vector2.INF
var _autosave_timer: float = 0.0
var _rescued: bool = false
var _barn_armed: bool = true  # Step off the doormat before it opens again.

@onready var trough_layer: Node2D = $Troughs
@onready var actors: Node2D = $Actors
@onready var camera: Camera2D = $Camera
@onready var background_layer: CanvasLayer = $BackgroundLayer
@onready var ui: GameUI = $UI


func _ready() -> void:
	get_tree().set_auto_accept_quit(true)
	weather = Weather.new()
	add_child(weather)
	weather.setup(self, background_layer)
	farm = Farm.new()
	add_child(farm)
	move_child(farm, background_layer.get_index() + 1)
	barn = Barn.new()
	add_child(barn)
	move_child(barn, trough_layer.get_index() + 1)
	mill = CudMill.new()
	add_child(mill)
	move_child(mill, trough_layer.get_index())
	mill.sale_completed.connect(_on_mill_sale_completed)
	mill.equipment_upgraded.connect(_on_mill_equipment_upgraded)
	actors.z_index = 2

	var save: Dictionary = _read_save()
	var had_coat_seed: bool = false
	if not save.is_empty():
		var g_save: Dictionary = save.get("game", {})
		had_coat_seed = int(g_save.get("run_coat_seed", 0)) != 0
		Game.apply_save(g_save)
		field_states = save.get("fields", {})
		field_troughs = save.get("troughs", {})
	ui.main = self
	_build_field()
	var herd_records: Array = save.get("herd", [])
	if not had_coat_seed:
		for r_i in herd_records.size():
			if typeof(herd_records[r_i]) == TYPE_DICTIONARY and r_i < Game.run_coat_order.size():
				(herd_records[r_i] as Dictionary)["coat"] = str(Game.run_coat_order[r_i])
	_spawn_herd(herd_records)
	_sync_troughs()
	_sync_carts()
	_frame_camera(true)

	world_3d = World3DViewScript.new()
	add_child(world_3d)
	world_3d.setup(self)
	if zelda_2d_mode:
		if player != null:
			player.free_roam_2d = false
			player.is_player = false
		if mill != null:
			mill.visible = false
			mill.process_mode = Node.PROCESS_MODE_DISABLED
		for tr: Trough in troughs:
			if is_instance_valid(tr):
				tr.visible = false
		barn_factory = BarnFactory2DScript.new()
		add_child(barn_factory)
		barn_factory.setup(self)
		actors.z_index = 35
		if not troughs.is_empty() and is_instance_valid(troughs[0]):
			(troughs[0] as Trough).place(field, barn_factory.trough_perimeter_pos())
		zelda_2d = Zelda2DScript.new()
		add_child(zelda_2d)
		zelda_2d.setup(self)
		world_3d.active_3d = false
		world_3d.visible = false
		if world_3d._vp_container != null:
			world_3d._vp_container.visible = false
		world_3d._intro_active = false
		if world_3d._intro_layer != null:
			world_3d._intro_layer.visible = false
		if world_3d._intro_root != null and is_instance_valid(world_3d._intro_root):
			world_3d._intro_root.queue_free()
			world_3d._intro_root = null
		world_3d.set_process(false)
		world_3d.set_process_input(false)
		world_3d.set_process_unhandled_input(false)
		_frame_camera(true)

	ui.next_field_requested.connect(_go_to_next_field)
	ui.travel_requested.connect(_travel_to)
	ui.replant_requested.connect(_replant)
	ui.remix_requested.connect(_remix_field)
	ui.reset_requested.connect(_reset_progress)
	ui.touch_action.connect(_on_touch_action)
	Game.upgrades_changed.connect(_on_upgrades_changed)
	Game.show_note("start")
	if not Game.offline_report.is_empty() and not OS.has_feature("movie"):
		ui.show_offline_report(Game.offline_report)
	if field.is_finished():
		ui.show_field_cleared(Game.best_stars(Game.field_index), false)


func _process(delta: float) -> void:
	grid.rebuild(herd)
	var low_detail: bool = helpers.size() > 80
	for helper: Goat in helpers:
		helper.low_detail = low_detail
	_handle_keys()
	_update_farm()
	_update_ghost()
	_update_mouse_walk()
	_update_camera(delta)

	# Developer shortcut: hold F9 for free Cud. Only when run from the editor.
	if OS.is_debug_build() and Input.is_physical_key_pressed(KEY_F9):
		Game.cud += 2000.0 * delta * (1.0 + Game.highest_field * 50.0)

	_autosave_timer += delta
	if _autosave_timer >= AUTOSAVE_SECONDS:
		_autosave_timer = 0.0
		_write_save()
	for trough: Trough in troughs:
		if trough.is_full():
			Game.show_note("trough_full")
	_check_cmdline_capture()


var _capture_frame_count: int = 0
func _check_cmdline_capture() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for a: String in args:
		if a.begins_with("--capture="):
			_capture_frame_count += 1
			if _capture_frame_count == 5:
				if world_3d != null and world_3d.has_method("_dismiss_intro_screen"):
					world_3d._dismiss_intro_screen()
			if _capture_frame_count == 45:
				var out_path: String = a.trim_prefix("--capture=")
				var img: Image = get_viewport().get_texture().get_image()
				if img != null:
					img.save_png(out_path)
					print("CAPTURED_SCREENSHOT:", out_path)
				get_tree().quit()
			return


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_CRASH:
		quit_game()


func quit_game() -> void:
	process_mode = Node.PROCESS_MODE_DISABLED
	for b_i in AudioServer.bus_count:
		AudioServer.set_bus_mute(b_i, true)
	if Sfx != null and Sfx.has_method("_cleanup"):
		Sfx._cleanup()
	_write_save()
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().quit(0)


func _unhandled_input(event: InputEvent) -> void:
	if world_3d != null and world_3d.active_3d:
		return
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if button.button_index == MOUSE_BUTTON_WHEEL_UP and button.pressed:
			_zoom_by(1.12)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN and button.pressed:
			_zoom_by(1.0 / 1.12)
		elif button.button_index == MOUSE_BUTTON_MIDDLE and button.pressed:
			if not ui.is_window_open() and field != null:
				_place_flag_at(field.clamp_point(get_global_mouse_position()))
		elif button.button_index == MOUSE_BUTTON_LEFT:
			if button.pressed:
				if button.alt_pressed and not ui.is_window_open() and field != null and _ghost == null:
					_place_flag_at(field.clamp_point(get_global_mouse_position()))
				else:
					_on_left_click()
			else:
				_mouse_walking = false
				if world_3d != null and not world_3d.active_3d and not ui.is_window_open() and world_3d.has_method("handle_tablet_map_mouse_release"):
					world_3d.handle_tablet_map_mouse_release(get_global_mouse_position())
		elif button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
			if not zelda_2d_mode:
				_start_moving_trough()


func _handle_keys() -> void:
	if ui.is_rebinding():
		return
	if ui.is_window_open():
		return
	if Input.is_action_just_pressed("whistle"):
		_whistle()
	if Input.is_action_just_pressed("flag"):
		_toggle_flag()
	if Input.is_action_just_pressed("follow_camera"):
		Settings.follow_camera = not Settings.follow_camera
		Settings.apply()
	if Input.is_action_just_pressed("fast_forward") and Game.stat("fast_forward") >= 1.0:
		Game.fast_forward_on = not Game.fast_forward_on
		Engine.time_scale = 2.0 if Game.fast_forward_on else 1.0


func _on_upgrades_changed() -> void:
	_sync_troughs(false)
	_sync_carts()
	_sync_helpers([])
	if field != null:
		field.refresh_bonuses()
		if Game.stat("bridge") >= 1.0:
			field.build_bridge()
	if player != null and Game.hat_equipped != "" and not Game.hats_owned.has(Game.hat_equipped):
		Game.hat_equipped = ""
		player.set_hat("")


# --- Mouse, touch and actions ---------------------------------------------------------

func _on_left_click() -> void:
	if world_3d != null and world_3d.active_3d:
		return
	if _ghost != null:
		_finish_placement(false)
		return
	var at: Vector2 = get_global_mouse_position()
	if world_3d != null and not world_3d.active_3d and world_3d.has_method("handle_tablet_map_click"):
		if world_3d.handle_tablet_map_click(at):
			return
	# Click the barn to shop, the mill machinery to crank/dispatch, or the open gate to move on.
	if barn.hit(at):
		ui.open_barn()
		return
	if mill != null and mill.hit_and_boost(at):
		return
	if farm.gate_open and at.distance_to(farm.gate_point()) < 60.0:
		_through_gate()
		return
	# Click a goat to pet it.
	for goat: Goat in grid.near(at):
		if goat.global_position.distance_to(at + Vector2(0.0, 14.0)) < 26.0:
			goat.pet()
			Sfx.play("pet", -10.0, 0.1)
			return
	# Click once anywhere to walk your goat to that spot (or click a trough to walk right to its feeding lip).
	var goal: Vector2 = field.clamp_point(at) if field != null else at
	for trough: Trough in troughs:
		if is_instance_valid(trough) and not trough.ghost and trough.distance_to_lip(at) < 42.0:
			goal = trough.drop_point
			break
	_click_target = goal
	_mouse_walking = true
	_spawn_ripple(goal, Color(1.0, 0.96, 0.68, 0.90), 26.0)


func _update_mouse_walk() -> void:
	if player == null:
		return
	if ui.is_window_open():
		_click_target = Vector2.INF
		_mouse_walking = false
		player.touch_direction = Vector2.ZERO
		return
	var kb: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if kb.length() > 0.1:
		_click_target = Vector2.INF
		_mouse_walking = false
		player.touch_direction = Vector2.ZERO
		return
	if _mouse_walking and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var at: Vector2 = get_global_mouse_position()
		_click_target = field.clamp_point(at) if field != null else at
	else:
		_mouse_walking = false
	if _click_target == Vector2.INF:
		player.touch_direction = Vector2.ZERO
		return
	if player.state == Goat.State.BARF:
		if _click_target.distance_to(player.global_position) < 42.0 and field != null:
			var inward: Vector2 = (field.center() - player.global_position).normalized()
			_click_target = field.clamp_point(player.global_position + inward * 64.0)
		player.touch_direction = Vector2.ZERO
		return
	var to_target: Vector2 = _click_target - player.global_position
	if to_target.length() < 10.0:
		_click_target = Vector2.INF
		player.touch_direction = Vector2.ZERO
	else:
		player.touch_direction = to_target.normalized() * clampf(to_target.length() / 46.0, 0.45, 1.0)


## Buttons from the on-screen touch controls.
func _on_touch_action(action: String, pressed: bool) -> void:
	match action:
		"chomp":
			if zelda_2d_mode and zelda_2d != null:
				if pressed:
					zelda_2d._trigger_slash()
			else:
				player.touch_chomp = pressed
		"sprint":
			if pressed:
				player.touch_sprint = true
		"interact":
			if zelda_2d_mode and zelda_2d != null:
				if pressed and zelda_2d._active_target_kind != "":
					zelda_2d._activate_target()
			elif pressed:
				player.touch_interact = true
		"whistle":
			if pressed:
				_whistle()
		"flag":
			if pressed:
				_toggle_flag()


func _whistle() -> void:
	Sfx.play("whistle", -6.0, 0.05)
	var origin: Vector2 = world_3d.to_2d(world_3d.farmer_pos) if (world_3d != null and world_3d.active_3d) else (player.global_position if player != null else Vector2.ZERO)
	_spawn_ripple(origin, Color(1.0, 0.95, 0.62, 0.85), 180.0)
	for goat: Goat in herd:
		goat.whistle()


## Plants the herd flag where the farmer (or lead goat) stands, or picks it up again.
func _toggle_flag() -> void:
	if is_instance_valid(_flag):
		_flag.queue_free()
		_flag = null
		field.has_flag = false
		return
	if zelda_2d_mode and zelda_2d != null and field != null:
		_place_flag_at(field.clamp_point(zelda_2d.farmer_pos))
	elif world_3d != null and world_3d.active_3d and field != null:
		_place_flag_at(field.clamp_point(world_3d.to_2d(world_3d.farmer_pos)))
	elif player != null:
		_place_flag_at(player.global_position)


func _place_flag_at(pos: Vector2) -> void:
	if not is_instance_valid(_flag):
		_flag = HerdFlag.new()
		actors.add_child(_flag)
	_flag.position = pos
	field.flag_position = pos
	field.has_flag = true
	_spawn_ripple(pos, Color(0.95, 0.45, 0.35, 0.85), 120.0)
	Sfx.play("place", -8.0, 0.05)
	for g: Goat in herd:
		if is_instance_valid(g) and g.state != Goat.State.BARF and not g.is_belly_full():
			g._inspired_timer = maxf(g._inspired_timer, 3.5)
			g._hop(85.0)
			g._say("!", 0.8)
			g._pick_new_target()


func _spawn_ripple(at: Vector2, color: Color, max_radius: float) -> void:
	var ring := Polygon2D.new()
	var pts := PackedVector2Array()
	var steps: int = 28
	for i in steps:
		var a: float = float(i) / float(steps) * TAU
		pts.append(Vector2.from_angle(a) * max_radius)
	ring.polygon = pts
	ring.color = Color(color.r, color.g, color.b, 0.24)
	ring.position = at
	ring.scale = Vector2(0.08, 0.04)
	ring.z_index = 5
	add_child(ring)
	var tween := ring.create_tween().set_parallel(true)
	tween.tween_property(ring, "scale", Vector2(1.0, 0.55), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(ring, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(ring.queue_free)


## Pans the camera toward a goat and pets it (called from the Herd window).
func focus_on_goat(goat: Goat) -> void:
	if goat == null or not is_instance_valid(goat):
		return
	camera.position = goat.global_position
	goat.pet()
	Sfx.play("pet", -8.0, 0.1)


## Merges two goats of the same Evolution Tier into the next Evolution Tier (A Billion Ducks style!).
## If one of them is the Lead Goat (`is_player`), the Lead Goat is kept and evolves!
func merge_goats(a: Goat, b: Goat) -> Goat:
	if a == null or b == null or a == b or not is_instance_valid(a) or not is_instance_valid(b):
		return null
	if a.evo_tier != b.evo_tier or a.evo_tier >= Goat.EVO_TIERS.size() - 1:
		return null
	var keep: Goat = a if a.is_player else b
	var consume: Goat = b if keep == a else a
	keep.evo_tier += 1
	keep.belly = minf(keep.my_belly_size(), keep.belly + consume.belly)
	keep.belly_value += consume.belly_value
	keep.barf_count += consume.barf_count
	if keep.hat_id == "" and consume.hat_id != "":
		keep.set_hat(consume.hat_id)
	keep.pet()
	helpers.erase(consume)
	herd.erase(consume)
	consume._release_chunk()
	consume.queue_free()
	Sfx.play("fanfare", -5.0, 0.08)
	_spawn_ripple(keep.global_position, Color(1.0, 0.88, 0.35, 0.95), 160.0)
	_popup("EVOLVED: %s!" % keep.evo_title(), keep.global_position, 22)
	return keep


func evolve_goat_cost(g: Goat) -> int:
	if g == null or not is_instance_valid(g):
		return 150
	return int(roundf(150.0 * pow(3.2, float(g.evo_tier))))


func evolve_goat_by_cash(g: Goat) -> bool:
	if g == null or not is_instance_valid(g) or g.evo_tier >= Goat.EVO_TIERS.size() - 1:
		return false
	var cost: int = evolve_goat_cost(g)
	if Game.cud < cost:
		return false
	Game.cud -= cost
	Game.upgrades_changed.emit()
	g.evo_tier += 1
	g.pet()
	Sfx.play("fanfare", -5.0, 0.08)
	_spawn_ripple(g.global_position, Color(1.0, 0.88, 0.35, 0.95), 150.0)
	_popup("EVOLVED: %s!" % g.evo_title(), g.global_position, 22)
	return true


# --- Fields -------------------------------------------------------------------------

## Builds the field for Game.field_index, restoring its saved state if any.
func _build_field() -> void:
	_click_target = Vector2.INF
	if _ghost != null:
		_finish_placement(true)
	if field != null:
		field.queue_free()
	if is_instance_valid(_flag):
		_flag.queue_free()
		_flag = null
	field = Field.new()
	var seed_override: int = int(Game.field_seeds.get(str(Game.field_index), 0))
	field.setup(Game.current_field_data(), seed_override)
	field.actors = actors
	add_child(field)
	move_child(field, trough_layer.get_index())
	var state: Dictionary = field_states.get(str(Game.field_index), {})
	if not state.is_empty():
		field.apply_save(state)
	Game.field_active = not field.is_finished()
	if Game.field_active and Game.total_stars() >= 3:
		Game.trigger_frenzy(15.0)
	field.field_cleared.connect(_on_field_cleared)
	ui.field = field
	for goat: Goat in herd:
		goat.field = field
		goat.global_position = field.center() + Vector2(randf_range(-70.0, 70.0), randf_range(-45.0, 45.0))
		if not field.is_walkable(goat.global_position):
			goat.global_position = field.center()
		goat.reset_for_field()
	for trough: Trough in troughs:
		trough.queue_free()
	troughs.clear()
	for cart: CudCart in carts:
		cart.queue_free()
	carts.clear()
	farm.setup(field, Game.field_index)
	barn.position = farm.barn_door() + Vector2(0.0, 12.0 if zelda_2d_mode else -48.0)
	if mill != null:
		mill.setup_for_field(field, troughs)
	_barn_armed = true
	_update_fence_gaps()
	Sfx.play_music(Game.current_field_data().music_track)
	Game.show_note(Game.current_field_data().arrival_note)


## Saves the current field's state, then switches to another field.
func _travel_to(index: int) -> void:
	if index == Game.field_index or index > Game.highest_field:
		return
	if zelda_2d_mode and barn_factory != null:
		barn_factory.flush_pending()
	field_states[str(Game.field_index)] = field.to_save()
	Game.field_index = index
	_build_field()
	_sync_troughs()
	_sync_carts()
	_frame_camera(false)
	ui.hide_field_cleared()
	ui.on_field_changed()
	if field.is_finished():
		ui.show_field_cleared(Game.best_stars(index), false)
	_write_save()


func _go_to_next_field() -> void:
	if not Game.has_next_field():
		return
	if zelda_2d_mode and barn_factory != null:
		barn_factory.flush_pending()
	field_states[str(Game.field_index)] = field.to_save()
	Game.field_index += 1
	Game.highest_field = maxi(Game.highest_field, Game.field_index)
	Game.reset_field_time(Game.field_index)
	_build_field()
	_sync_troughs()
	_sync_carts()
	_frame_camera(false)
	ui.hide_field_cleared()
	ui.on_field_changed()
	_write_save()


## Starts a field over (for a better star time).
func _replant(index: int) -> void:
	if index != Game.field_index:
		field_states.erase(str(index))
		Game.reset_field_time(index)
		_travel_to(index)
		return
	field.replant()
	for goat: Goat in herd:
		if not field.is_walkable(goat.global_position):
			goat.global_position = field.center()
		goat.reset_for_field()
	Game.reset_field_time(index)
	Game.field_active = true
	if Game.total_stars() >= 3:
		Game.trigger_frenzy(15.0)
	ui.hide_field_cleared()
	_write_save()


## Generates a brand-new procedural layout for a field and starts it fresh.
func _remix_field(index: int) -> void:
	if zelda_2d_mode and barn_factory != null:
		barn_factory.flush_pending()
	Game.field_seeds[str(index)] = (int(Time.get_unix_time_from_system()) % 100000) + randi_range(100, 99999)
	field_states.erase(str(index))
	field_troughs.erase(str(index))
	Game.reset_field_time(index)
	if index != Game.field_index:
		_travel_to(index)
		return
	_build_field()
	_sync_troughs()
	_sync_carts()
	_frame_camera(false)
	ui.hide_field_cleared()
	ui.on_field_changed()
	_write_save()


func _on_field_cleared() -> void:
	Game.field_active = false
	var earned: int = Game.record_field_cleared(Game.field_index)
	Sfx.play("fanfare", -6.0, 0.0)
	ui.show_field_cleared(earned, true)
	if not Game.has_next_field():
		Game.show_note("all_done")
	_write_save()


# --- The farm: barn and gate ---------------------------------------------------------

## Opens the barn when your goat steps onto its doormat, swings the gate open
## once the field is cleared, and takes the herd through it.
func _update_farm() -> void:
	if player == null:
		return
	if field != null:
		var f_pct: int = int(field.cleared_fraction() * 100.0)
		for step_pct: int in [25, 50, 75]:
			if f_pct >= step_pct:
				Game.discover_flora("field_%d_p%d" % [Game.field_index, step_pct], 1.0)
	player.input_locked = ui.is_window_open()
	farm.gate_open = Game.has_next_field() and (field.is_finished() or Game.highest_field > Game.field_index)
	barn.ready_count = ui.affordable_count()
	var actor_pos: Vector2 = zelda_2d.farmer_pos if (zelda_2d_mode and zelda_2d != null) else (world_3d.to_2d(world_3d.farmer_pos) if (world_3d != null and world_3d.active_3d) else player.global_position)
	var to_mat: float = actor_pos.distance_to(barn.mat_point())
	barn.near = to_mat < 120.0 or ui.is_barn_open()
	if to_mat > 70.0:
		_barn_armed = true
	elif to_mat < 34.0 and _barn_armed and not zelda_2d_mode and not ui.is_window_open() and (world_3d == null or not world_3d.active_3d):
		_barn_armed = false
		ui.open_barn()
	if farm.gate_open and not ui.is_window_open() and actor_pos.distance_to(farm.gate_point()) < 40.0:
		_through_gate()


func _through_gate() -> void:
	if Game.field_index < Game.highest_field:
		_travel_to(Game.field_index + 1)
	else:
		_go_to_next_field()


# --- Camera -------------------------------------------------------------------------

const TABLET_SCREEN_RECT := Rect2(138.0, 128.0, 1004.0, 516.0)


func _active_view_rect() -> Rect2:
	if zelda_2d_mode:
		return Rect2(0.0, 0.0, 1280.0, 720.0)
	if world_3d != null and not world_3d.active_3d:
		return TABLET_SCREEN_RECT
	return VIEW_SCREEN_RECT


func _fit_zoom() -> float:
	var rect: Rect2 = farm.view_rect()
	var v_rect: Rect2 = _active_view_rect()
	return minf(v_rect.size.x / rect.size.x, v_rect.size.y / rect.size.y)


## Starts a field framed sensibly: small fields fit on screen, big ones zoom in
## on your goat (if Follow camera is on).
func _frame_camera(snap: bool) -> void:
	var fit: float = _fit_zoom()
	if zelda_2d_mode:
		_user_zoom = maxf(fit, 0.94)
	elif world_3d != null and not world_3d.active_3d:
		_user_zoom = fit
	else:
		_user_zoom = fit if fit > 0.5 or not Settings.follow_camera else 0.85
	if snap:
		camera.zoom = Vector2(_user_zoom, _user_zoom)
		camera.position = _camera_goal()


func _zoom_by(factor: float) -> void:
	var min_z: float = _fit_zoom()
	var max_z: float = MAX_ZOOM
	if zelda_2d_mode or (world_3d != null and not world_3d.active_3d):
		min_z = minf(_fit_zoom() * 0.38, 0.25)
		max_z = 2.2
	_user_zoom = clampf(_user_zoom * factor, min_z, max_z)


func _camera_goal() -> Vector2:
	var v_rect: Rect2 = _active_view_rect()
	var screen_center: Vector2 = get_viewport().get_visible_rect().size / 2.0
	var offset_on_screen: Vector2 = v_rect.get_center() - screen_center
	var zoom_level: float = camera.zoom.x
	var following: bool = (Settings.follow_camera and _user_zoom > _fit_zoom() + 0.02 and player != null)
	var focus: Vector2 = farm.view_rect().get_center().lerp(zelda_2d.farmer_pos, 0.35) if (zelda_2d_mode and zelda_2d != null) else (player.global_position if following else farm.view_rect().get_center())
	var goal: Vector2 = focus - offset_on_screen / zoom_level
	if following and not zelda_2d_mode:
		# Keep the view on the farm rather than wandering off into nothing.
		var half_view: Vector2 = v_rect.size / 2.0 / zoom_level
		var rect: Rect2 = farm.world_rect()
		var lo: Vector2 = rect.position + half_view - offset_on_screen / zoom_level
		var hi: Vector2 = rect.end - half_view - offset_on_screen / zoom_level
		goal = Vector2(clampf(goal.x, minf(lo.x, hi.x), maxf(lo.x, hi.x)), clampf(goal.y, minf(lo.y, hi.y), maxf(lo.y, hi.y)))
	return goal


func _update_camera(delta: float) -> void:
	var smooth: float = 1.0 - exp(-12.0 * delta)
	var zoom_level: float = lerpf(camera.zoom.x, _user_zoom, smooth)
	camera.zoom = Vector2(zoom_level, zoom_level)
	camera.position = camera.position.lerp(_camera_goal(), smooth)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - 28.0 * delta)
		camera.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake))
	else:
		camera.offset = Vector2.ZERO


# --- Troughs and carts -----------------------------------------------------------------

## Builds this field's troughs from where they were placed, adding any new
## ones the "troughs" stat allows. Right after buying a trough
## (`interactive`), you choose where it goes; otherwise it places itself.
func _sync_troughs(interactive: bool = false) -> void:
	if zelda_2d_mode:
		while troughs.size() > 1:
			var extra_t: Trough = troughs.pop_back()
			if is_instance_valid(extra_t):
				extra_t.queue_free()
		if troughs.is_empty():
			var p_2d: float = barn_factory.trough_perimeter_pos() if barn_factory != null else _free_trough_spot()
			_add_trough(p_2d)
		elif barn_factory != null and is_instance_valid(troughs[0]):
			(troughs[0] as Trough).place(field, barn_factory.trough_perimeter_pos())
		for tr: Trough in troughs:
			if is_instance_valid(tr):
				tr.visible = false
		return
	var key: String = str(Game.field_index)
	var spots: Array = field_troughs.get(key, [])
	var wanted: int = clampi(int(Game.stat("troughs")), 1, 4)
	while troughs.size() < mini(wanted, spots.size()):
		var saved_spot: float = float(spots[troughs.size()])
		_add_trough(saved_spot if _spot_is_valid(saved_spot) else _free_trough_spot())
	while troughs.size() < wanted and _ghost == null:
		if interactive and not troughs.is_empty():
			_start_placement()
			break
		_add_trough(_free_trough_spot())
	for t_i in troughs.size():
		if is_instance_valid(troughs[t_i]) and troughs[t_i] != _ghost:
			troughs[t_i].ghost = Game.is_trough_dismantled(t_i)
			var custom_key: String = "%d:trough_%d" % [Game.field_index, t_i]
			if Game.machine_positions.has(custom_key):
				var c_pos: Vector2 = Game.get_machine_pos("trough_%d" % t_i, troughs[t_i].global_position)
				troughs[t_i].global_position = c_pos
				troughs[t_i].drop_point = field.clamp_point(c_pos - troughs[t_i].normal * 28.0)
	_remember_troughs()


## The first free default spot on the fence, or any free spot.
func _free_trough_spot() -> float:
	for spot: float in field.default_trough_spots():
		if _spot_is_valid(spot):
			return spot
	var p: float = 0.0
	while p < field.perimeter_length():
		if _spot_is_valid(p):
			return p
		p += 40.0
	return float(field.default_trough_spots()[0])


func _add_trough(p: float) -> Trough:
	var trough := Trough.new()
	trough.mill = mill
	trough_layer.add_child(trough)
	trough.place(field, p)
	troughs.append(trough)
	if mill != null:
		mill.troughs = troughs
	for goat: Goat in herd:
		goat.troughs = troughs
	return trough


func _remember_troughs() -> void:
	var spots: Array = []
	for trough: Trough in troughs:
		spots.append(trough.perimeter_pos)
	field_troughs[str(Game.field_index)] = spots
	_update_fence_gaps()


## Openings in the fence: the barn door, the gate, and a head gate at each
## trough for goats to poke their heads through.
func _update_fence_gaps() -> void:
	var gaps: Array = farm.fence_gaps()
	if not zelda_2d_mode:
		for trough: Trough in troughs:
			if is_instance_valid(trough) and not trough.ghost:
				gaps.append([trough.perimeter_pos, 64.0])
	field.set_fence_gaps(gaps)


func _start_placement() -> void:
	_ghost = Trough.new()
	_ghost.ghost = true
	trough_layer.add_child(_ghost)
	_placement_mode = PlacementMode.PLACE_NEW
	_moving_from = -1.0
	ui.set_placement_hint("Click the fence to place your trough. Press Esc to place it automatically.")


## Right-click a trough to move it.
func _start_moving_trough() -> void:
	if _ghost != null:
		return
	var at: Vector2 = get_global_mouse_position()
	for trough: Trough in troughs:
		if trough.global_position.distance_to(at) < 40.0:
			troughs.erase(trough)
			_update_fence_gaps()
			_placement_mode = PlacementMode.MOVE_EXISTING
			_moving_from = trough.perimeter_pos
			trough.ghost = true
			_ghost = trough
			ui.set_placement_hint("Click the fence to place this trough closer to thick grass or your Herd Flag so goats walk less. Press Esc to put it back.")
			return


func _update_ghost() -> void:
	if _ghost == null:
		return
	_ghost.place(field, field.project_to_perimeter(get_global_mouse_position()))
	_ghost.modulate = Color(1.0, 1.0, 1.0, 0.6) if _spot_is_valid(_ghost.perimeter_pos) else Color(1.0, 0.4, 0.4, 0.6)


func _spot_is_valid(p: float) -> bool:
	# Keep clear of the barn door and the gate.
	var length: float = field.perimeter_length()
	for reserved: Array in farm.reserved_spots():
		var gap: float = absf(fposmod(p - float(reserved[0]) + length / 2.0, length) - length / 2.0)
		if gap < float(reserved[1]):
			return false
	var spot: Dictionary = field.perimeter_point(p)
	if not field.is_walkable(field.clamp_point(spot["drop"])):
		return false
	for trough: Trough in troughs:
		if trough.drop_point.distance_to(spot["drop"]) < 90.0:
			return false
	return true


## Places the ghost trough where it is, or (with `automatic`) at the first
## free default spot, or back where it came from when moving one.
func _finish_placement(automatic: bool) -> void:
	if _ghost == null:
		return
	var p: float = _ghost.perimeter_pos
	if automatic:
		p = _moving_from if _placement_mode == PlacementMode.MOVE_EXISTING else _free_trough_spot()
	elif not _spot_is_valid(p):
		Sfx.play("pet", -14.0, 0.0)
		return
	_ghost.ghost = false
	_ghost.modulate = Color.WHITE
	_ghost.mill = mill
	_ghost.place(field, p)
	troughs.append(_ghost)
	if mill != null:
		mill.troughs = troughs
	_ghost = null
	_placement_mode = PlacementMode.NONE
	_moving_from = -1.0
	for goat: Goat in herd:
		goat.troughs = troughs
	_remember_troughs()
	ui.set_placement_hint("")
	Sfx.play("place", -6.0, 0.05)
	_sync_troughs(false)


func _sync_carts() -> void:
	var wanted: int = int(Game.stat("carts"))
	while carts.size() < wanted:
		var cart := CudCart.new()
		cart.field = field
		cart.troughs = troughs
		cart.track_pos = Farm.track_length(field.field_size()) * carts.size() / maxf(1.0, float(wanted))
		trough_layer.add_child(cart)
		carts.append(cart)


# --- Herd -----------------------------------------------------------------------

## Spawns your goat and the helpers from saved records ({coat, name, quirk,
## hat, barfs}); yours comes first.
func _spawn_herd(records: Array) -> void:
	var mine: Dictionary = records[0] if records.size() > 0 else {}
	player = _spawn_goat(mine, true)
	var player_hat: String = str(mine.get("hat", Game.hat_equipped))
	if player_hat != "" and not Game.hats_owned.has(player_hat):
		player_hat = ""
	player.set_hat(player_hat)
	Game.hat_equipped = player_hat
	ui.player = player
	_sync_helpers(records.slice(1))


## Adds helpers up to the 6-goat herd cap (1 starter goat + up to 5 helpers = 6 goats max).
## Any extra goat_count beyond 5 helpers automatically upgrades the evolution tier of your existing 6 goats!
func _sync_helpers(records: Array) -> void:
	var raw_wanted: int = int(Game.stat("goat_count"))
	var max_helpers: int = MAX_HERD_SIZE - 1
	var wanted: int = mini(raw_wanted, max_helpers)
	var added: int = 0
	while helpers.size() < wanted:
		var index: int = helpers.size()
		var record: Dictionary = records[index] if index < records.size() else {}
		var goat: Goat = _spawn_goat(record, false)
		helpers.append(goat)
		added += 1
	# If an older save had more than 6 goats, fold the extras into evolution tiers on the 6 remaining goats
	while herd.size() > MAX_HERD_SIZE and not helpers.is_empty():
		var extra: Goat = helpers.pop_back()
		herd.erase(extra)
		if is_instance_valid(player) and player.evo_tier < Goat.EVO_TIERS.size() - 1:
			player.evo_tier += 1
		extra.queue_free()
	# If the player bought goat upgrades past the 6-goat cap during play, channel that into evolving the lowest-tier goat!
	if raw_wanted > max_helpers and records.is_empty() and added == 0:
		var lowest: Goat = null
		for g: Goat in herd:
			if is_instance_valid(g) and g.evo_tier < Goat.EVO_TIERS.size() - 1:
				if lowest == null or g.evo_tier < lowest.evo_tier:
					lowest = g
		if lowest != null:
			lowest.evo_tier += 1
			lowest.pet()
			Sfx.play("fanfare", -6.0, 0.08)
			_popup("%s Evolved -> %s!" % [lowest.goat_name, lowest.evo_title()], lowest.global_position, 20)
	Game.set_counter("helpers", helpers.size())
	if added > 0 and records.is_empty():
		Game.show_note("first_helper")


func _spawn_goat(record: Dictionary, is_player: bool) -> Goat:
	var goat := goat_scene.instantiate() as Goat
	goat.field = field
	goat.troughs = troughs
	goat.grid = grid
	goat.is_player = is_player
	var taken_coats: Array = []
	var taken: Array = []
	var taken_hats: Array = []
	for existing: Goat in herd:
		if is_instance_valid(existing):
			taken_coats.append(existing.coat)
			taken.append(existing.goat_name)
			if existing.hat_id != "":
				taken_hats.append(existing.hat_id)
	var saved_coat: String = str(record.get("coat", "")).strip_edges()
	if saved_coat != "":
		saved_coat = GoatCoats._normalize_coat_name(saved_coat)
	# Guarantee every goat in the 6-goat herd has a 100% unique coat & marking pattern!
	if saved_coat == "" or taken_coats.has(saved_coat):
		saved_coat = GoatCoats.pick_random(taken_coats)
	goat.coat = saved_coat
	goat.barf_count = int(record.get("barfs", 0))
	goat.evo_tier = int(record.get("evo_tier", 0))
	var saved_name: String = str(record.get("name", "")).strip_edges()
	if saved_name == "" or saved_name == "You" or saved_name == "Lead Goat":
		saved_name = "Barnaby" if (is_player and not taken.has("Barnaby")) else HerdData.random_name(taken)
	goat.goat_name = saved_name
	goat.quirk = str(record.get("quirk", HerdData.random_quirk()))
	if not is_player:
		var hat: String = str(record.get("hat", ""))
		if hat != "" and (not Game.hats_owned.has(hat) or taken_hats.has(hat)):
			hat = ""
		goat.hat_id = hat
	if herd.is_empty():
		goat.position = field.center()
	else:
		var parent_goat: Goat = herd.pick_random()
		var nudge := Vector2(randf_range(-24.0, 24.0), randf_range(-12.0, 12.0))
		goat.position = field.clamp_point(parent_goat.position + nudge)
		if not field.is_walkable(goat.position):
			goat.position = parent_goat.position
	goat.barfed.connect(_on_goat_barfed)
	goat.smashed_rock.connect(_on_rock_smashed)
	actors.add_child(goat)
	herd.append(goat)
	return goat


# --- Barfing --------------------------------------------------------------------

## A goat barfed: fly a lump of cud from its mouth to the trough in an arc.
## Bigger bellies make bigger lumps.
func _on_goat_barfed(goat: Goat, trough: Trough, value: float, fullness: float) -> void:
	if value <= 0.0 or trough == null or not is_instance_valid(trough):
		return
	Sfx.play_barf(goat.is_player, fullness)
	var blob := CudBlob.new()
	var start: Vector2 = goat.barf_mouth_position()
	var end: Vector2 = trough.global_position
	if world_3d != null and world_3d.active_3d:
		var start_3d: Vector3 = world_3d.get_goat_barf_origin_3d(goat) if world_3d.has_method("get_goat_barf_origin_3d") else world_3d.to_3d(start, 0.68)
		world_3d.spawn_barf_arc_3d(start_3d, world_3d.to_3d(end, 0.28), fullness, true, goat)
	if randf() < 0.65:
		var blarf_word: String = ["BLARF!", "blarf!", "HUURK!", "SPLORT!"].pick_random() if fullness > 0.75 else "blarf"
		var blarf_pos_2d: Vector2 = start.lerp(end, 0.35) + Vector2(randf_range(-10.0, 10.0), -10.0)
		if world_3d != null and world_3d.active_3d:
			world_3d.spawn_floating_text_3d(blarf_word, world_3d.to_3d(blarf_pos_2d, 1.08), Color(0.76, 0.98, 0.48))
		_popup(blarf_word, blarf_pos_2d, 16)
	var height: float = 6.0 + start.distance_to(end) * 0.06
	var peak: Vector2 = (start + end) / 2.0 + Vector2(0.0, -height)
	var end_s: float = 0.48 + 0.52 * fullness
	blob.position = start
	blob.scale = Vector2.ONE * (end_s * 0.22)
	# Render blarf stream on a layer BEHIND the goats (actors.z_index = 2, blob.z_index = 1)
	blob.z_index = 1
	add_child(blob)
	var flight: float = clampf(0.2 + start.distance_to(end) / 700.0, 0.2, 0.9)
	var tween := blob.create_tween()
	tween.tween_method(func(t: float) -> void:
		blob.position = start.lerp(peak, t).lerp(peak.lerp(end, t), t)
		blob.scale = Vector2.ONE * (end_s * lerpf(0.22, 0.85, pow(clampf(t, 0.0, 1.0), 0.68)))
	, 0.0, 1.0, flight)
	tween.tween_callback(_land_cud.bind(blob, trough, value, fullness, not goat.is_player))
	# Multi-blob visceral cud stream & splatter droplets for every barf (on layer behind goats)!
	if goat.is_player or helpers.size() <= 40:
		var drop_count: int = 4 if fullness > 0.80 else 3
		for d in drop_count:
			var drop := CudBlob.new()
			var d_end: Vector2 = end + Vector2(randf_range(-10.0, 10.0), randf_range(-4.0, 4.0))
			var d_peak: Vector2 = peak + Vector2(randf_range(-6.0, 6.0), randf_range(-4.0, 4.0))
			var d_end_s: float = 0.24 + 0.22 * fullness * randf_range(0.7, 1.15)
			drop.position = start + Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0))
			drop.scale = Vector2.ONE * (d_end_s * 0.22)
			drop.z_index = 1
			add_child(drop)
			var d_flight: float = flight * randf_range(0.78, 1.18)
			var d_tween := drop.create_tween()
			d_tween.tween_method(func(t: float) -> void:
				drop.position = start.lerp(d_peak, t).lerp(d_peak.lerp(d_end, t), t)
				drop.scale = Vector2.ONE * (d_end_s * lerpf(0.22, 0.85, pow(clampf(t, 0.0, 1.0), 0.68)))
			, 0.0, 1.0, d_flight)
			d_tween.tween_callback(drop.queue_free)


## `trough` is untyped on purpose: it may have been freed mid-flight
## (field change), and a freed object can't be passed as a typed argument.
func _land_cud(blob: CudBlob, trough: Variant, value: float, fullness: float, by_helper: bool) -> void:
	var at: Vector2 = blob.position
	blob.queue_free()
	var slop_amt: float = clampf(fullness, 0.34, 1.0) * 1.2
	if is_instance_valid(trough):
		var tr: Trough = trough as Trough
		at = tr.global_position
		if zelda_2d_mode and barn_factory != null:
			barn_factory.on_cud_landed(value, by_helper)
			tr.slop = 0.0
			tr.stored_value = 0.0
		else:
			tr.add_slop(slop_amt, value, by_helper)
		# 2D Trough impact splatter burst: 6 flying droplets outward from the trough basin (behind goats)
		for s_i in 6:
			var sp_drop := CudBlob.new()
			sp_drop.position = at + Vector2(randf_range(-12.0, 12.0), randf_range(-4.0, 4.0))
			sp_drop.scale = Vector2.ONE * randf_range(0.22, 0.42)
			sp_drop.z_index = 1
			add_child(sp_drop)
			var ang: float = -PI * 0.15 - randf() * PI * 0.70
			var spd: float = randf_range(22.0, 52.0)
			var target_p: Vector2 = sp_drop.position + Vector2(cos(ang) * spd, sin(ang) * spd * 0.65)
			var sp_tw := sp_drop.create_tween().set_parallel(true)
			sp_tw.tween_property(sp_drop, "position", target_p, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			sp_tw.tween_property(sp_drop, "scale", Vector2.ZERO, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			sp_tw.chain().tween_callback(sp_drop.queue_free)
	elif mill != null:
		mill.deposit_from_cart(slop_amt, value)
	if not Game.has_delivered:
		Game.has_delivered = true
		Game.show_note("first_barf")
	if not by_helper:
		_shake = maxf(_shake, 2.2 + 3.8 * fullness)


func _on_mill_sale_completed(amount: float, world_pos: Vector2, by_helper: bool) -> void:
	Game.deliver(amount, by_helper)
	_popup("+%s SOLD!" % ui.format_number(amount), world_pos, 22)


func _on_mill_equipment_upgraded(upgrade_name: String, level: int, world_pos: Vector2) -> void:
	_popup("%s Lv.%d!" % [upgrade_name, level + 1], world_pos, 20)


func _on_rock_smashed(at: Vector2) -> void:
	_shake = maxf(_shake, 7.0)
	Sfx.play("smash", -4.0, 0.1)
	_popup("smash.", at, 20)


## Floating text in the field. Kept the same size on screen however far the
## camera has zoomed out.
func _popup(text: String, at: Vector2, font_size: int) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_override("font", BOLD_FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	label.add_theme_color_override("font_outline_color", Color(0.16, 0.24, 0.12))
	label.add_theme_constant_override("outline_size", 6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(140.0, 34.0)
	var inverse_zoom: Vector2 = Vector2.ONE / camera.zoom
	label.scale = inverse_zoom
	label.position = at - Vector2(70.0, 50.0) * inverse_zoom
	label.z_index = 60
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "position:y", label.position.y - 30.0 * inverse_zoom.y, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(label, "modulate:a", 0.0, 1.1).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(label.queue_free)


# --- Saving -------------------------------------------------------------------

func _write_save() -> void:
	if _rescued:
		return
	if field != null:
		field_states[str(Game.field_index)] = field.to_save()
		_remember_troughs()
	if _ghost != null and _moving_from >= 0.0:
		var spots: Array = field_troughs.get(str(Game.field_index), []).duplicate()
		spots.append(_moving_from)
		field_troughs[str(Game.field_index)] = spots
	var records: Array = []
	for goat: Goat in herd:
		if is_instance_valid(goat):
			records.append({"coat": goat.coat, "name": goat.goat_name, "quirk": goat.quirk, "hat": goat.hat_id, "barfs": goat.barf_count, "evo_tier": goat.evo_tier})
	var data: Dictionary = {
		"version": SAVE_VERSION,
		"game": Game.to_save(),
		"fields": field_states,
		"troughs": field_troughs,
		"herd": records,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("Could not save the game: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_var(data)
	file.flush()
	file.close()


func _read_save() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return {}
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return {}
	var data: Variant = file.get_var()
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	var save: Dictionary = data
	if int(save.get("version", 0)) != SAVE_VERSION:
		return {}
	return save


func _reset_progress() -> void:
	_rescued = true  # Stop the autosave writing the old game back.
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_var({})
		file.close()
	Game.reset()
	get_tree().paused = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().reload_current_scene()
