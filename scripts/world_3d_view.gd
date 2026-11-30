## Full 3D 1st-Person Studio Ghibli Farmer View & Controller:
## - You play as the Farmer in 1st-person at human eye height (1.85m), walking freely
##   around the 3D pasture and Cud Mill compound.
## - You start with a single autonomous 3D chubby goat (A Billion Ducks style) that grazes
##   the 3D swaying meadow grass, inflates into a round orb as its belly fills, waddles
##   to the 3D trough, and projectile-barfs 3D green cud blobs into the basin.
## - As the Farmer, you can:
##   * Left-Click / press E on a Goat to Pet & Boost it (2x speed & munch burst!),
##   * Right-Click / press F on a Goat to Pick It Up in your hands and Yeet/Toss it across
##     the pasture into lush grass or right to a trough,
##   * Hold Left-Click on tall grass to swing your Farmer Sickle and hand-reap grass,
##   * Walk up to any 3D Machine (Trough, Pipe, Silo Hopper, Conveyor Belt, Steam Baler,
##     Loading Dock, Truck) or the 3D Barn and press E / Left-Click to upgrade it in place
##     and watch it physically bolt on new 3D boilers, vats, canopies, and trailers!
class_name World3DView
extends CanvasLayer

const PX_TO_M: float = 1.0 / 16.0
const EYE_HEIGHT: float = 1.85
const MOVE_SPEED: float = 10.5
const SPRINT_MULT: float = 1.65
const GRAVITY: float = 22.0
const JUMP_VEL: float = 8.5

const TOON_SHADER: Shader = preload("res://shaders/ghibli_toon_3d.gdshader")
const GRASS_3D_SHADER: Shader = preload("res://shaders/ghibli_grass_3d.gdshader")
const STOMACH_BADGE_3D_SHADER: Shader = preload("res://shaders/stomach_badge_3d.gdshader")
const ArtKit3D = preload("res://scripts/art_kit_3d.gd")
const MAX_HERD_GOATS: int = 6
const INTERACT_LABEL_DIST: float = 10.5
const GOAT_LABEL_DIST: float = 9.2
const GOAT_3D_SCALE: float = 1.28

var main: Node
var active_3d: bool = true
var zelda_overhead_3d: bool = true
var _overhead_zoom: float = 1.0
var _zoo_time: float = 0.0
var _zoo_anim_actors: Array = []

# Viewport & 3D scene root
var _vp_container: SubViewportContainer
var _vp: SubViewport
var _root_3d: Node3D
var _camera: Camera3D

# Farmer 1st-person controller state
var farmer_pos := Vector3(15.0, 0.0, 9.5)
var farmer_vel := Vector3.ZERO
var farmer_yaw: float = -0.52  # Looking toward the starter goat, Hopper, Conveyor & Baler!
var farmer_pitch: float = -0.14
var _walk_bob: float = 0.0
var _tool_swing: float = 0.0
var _reap_cooldown: float = 0.0
var _mouse_captured: bool = false
var _rmb_looking: bool = false

# Goat carrying & tossing state
var _carried_goat: Goat = null
var _thrown_goats: Array = []  # Array of {"goat": Goat, "from": Vector3, "to": Vector3, "t": float, "dur": float}
var _flying_3d_blobs: Array = []  # Array of {"node": Node3D, "from": Vector3, "to": Vector3, "t": float, "speed": float, "arc_h": float, "primary": bool}
var _barf_splashes_3d: Array = [] # Array of {"node": Node3D, "vel": Vector3, "t": float, "dur": float, "is_ring": bool, "base_s": float}
var _cam_jolt: float = 0.0
var _floating_texts_3d: Array = []  # Array of {"node": Label3D, "vel": Vector3, "t": float, "dur": float, "base_col": Color}
var _cloud_nodes: Array = []      # Array of {"node": Node3D, "ang": float, "radius": float, "y": float, "speed": float}
var _truck_smoke_puffs: Array = [] # Array of {"node": MeshInstance3D, "vel": Vector3, "t": float, "dur": float}
var _truck_smoke_timer: float = 0.0
var _still_smoke_timer: float = 0.0

# 1st-person hand viewmodel (attached to Camera3D)
var _hand_root: Node3D
var _sickle_node: Node3D
var _sickle_blade_mi: MeshInstance3D
var _sickle_slash_trail: MeshInstance3D
var _cut_grass_clippings: Array = []  # Array of {"node": MeshInstance3D, "vel": Vector3, "t": float}
var _vacuum_node: Node3D
var _vacuum_fan: Node3D
var _espresso_node: Node3D
var _journal_book_viewmodel: Node3D
var _tablet_hand_viewmodel: Node3D
var _journal_cover_l: Node3D
var _journal_cover_r: Node3D
var _journal_page_l: Node3D
var _journal_page_r: Node3D
var _journal_open_anim: float = 0.0
var _carried_goat_viewmodel: Node3D
var _carried_blarf_viewmodel: Node3D
var _carried_box_viewmodel: Node3D
var _carried_box: Dictionary = {}  # Non-empty when carrying a packed Blarf Box / Bottle Crate to the Truck
var _spilled_blarf_piles: Array = [] # Array of {"node": Node3D, "pos": Vector3, "slop": float, "value": float, "chunks": Array}
var _dropped_mini_items: Array = [] # Array of {"node": Node3D, "pos": Vector3, "kind": String, "station": String, "trough": Trough}
var _carried_spilled_slop: float = 0.0
var _carried_spilled_value: float = 0.0
var _drop_blarf_cooldown: float = 0.0
var _hayloft_secret_cooldown: float = 0.0

# 3D Pasture Contraptions (Goat Trampolines & Spinning Auto-Petter Scratching Posts)
var _contraptions_root: Node3D
var _trampoline_nodes: Array = []   # Array of {"node": Node3D, "pos": Vector3, "bounce_anim": float, "label": Label3D}
var _scratch_post_nodes: Array = [] # Array of {"node": Node3D, "brush": Node3D, "pos": Vector3, "tick": float, "label": Label3D}
var _goat_bounce_cooldowns: Dictionary = {} # Goat -> float
var _cashmere_timer: float = 0.0

# 3D World groups & dynamic builders
var _env_root: Node3D
var _fence_root: Node3D
var _grass_mmi: MultiMeshInstance3D
var _grass_sync_cursor: int = 0
var _last_field_ref: Field = null
var _obstacle_nodes: Dictionary = {}  # Obstacle -> Node3D
var _trough_nodes: Dictionary = {}    # Trough -> Dictionary of Node3D parts
var _goat_nodes: Dictionary = {}      # Goat -> Dictionary of Node3D parts
var _pipe_root: Node3D
var _pipe_Signature: int = -1
var _pipe_blob_pool: Array = []
var _steam_pool: Array = []

# 3D Cud Mill Station nodes
var _mill_root: Node3D
var _hopper_group: Dictionary = {}
var _belt_group: Dictionary = {}
var _extra_belt_groups: Array = []
var _power_line_groups: Array = []
var _scrubber_group: Dictionary = {}
var _fermenter_group: Dictionary = {}
var _sealer_group: Dictionary = {}
var _bale_hopper_group: Dictionary = {}
var _packing_table_group: Dictionary = {}
var _bottler_group: Dictionary = {}
var _gen_group: Dictionary = {}
var _baler_group: Dictionary = {}
var _dock_group: Dictionary = {}
var _truck_group: Dictionary = {}
var _barn_group: Dictionary = {}
var _waterwheel_group: Dictionary = {}
const ValleyEnvScript = preload("res://scripts/valley_environment_3d.gd")
var _explore_landmarks: Array = []
var _hill_colliders: Array = []
var _valley_env = ValleyEnvScript.new()
var _cached_fsize_m: Vector2 = Vector2(25.0, 18.75)
var _farmer_avatar: Node3D = null
var _farmer_anim: AnimationPlayer = null
var _barn_fade_cache: Array = []
var _barn_faded: bool = false
var _last_fence_sig: String = ""
var _blueprint_sig: int = -1
var _placing_machine_id: String = ""
var _placing_trough: Trough = null
var _placement_target_3d: Vector3 = Vector3.ZERO
var _placement_yaw_offset: float = 0.0
var _conveyor_has_start: bool = false
var _conveyor_start_3d: Vector3 = Vector3.ZERO
var _conveyor_start_station: String = ""
var _conveyor_end_3d: Vector3 = Vector3.ZERO
var _conveyor_end_station: String = ""
var _falling_belt_items: Array = []
var _belt_drop_timers: Dictionary = {}
var _placement_ghost_group: Dictionary = {}
var _hover_outline_group: Dictionary = {}
var _outline_pass_mat: ShaderMaterial = null
var _vm_outline_pass_mat: ShaderMaterial = null
var _boom_gate_arm: Node3D = null
var _truck_beep_timer: float = 0.0
var _dock_bell_ring_timer: float = 0.0
var _conveyor_snap_rings: Array = []
var _weather_cycle_time: float = 0.0
var _sun_light: DirectionalLight3D = null
var _world_env: Environment = null
var _sky_mat: ProceduralSkyMaterial = null
var _rain_root: Node3D = null
var _rain_streaks: Array = []

# Shared Ghibli Toon Materials cache
var _mat_cache: Dictionary = {}
var _vm_mat_cache: Dictionary = {}

# 2D HUD Overlays inside World3DView (Crosshair, Target Prompt, Quick-Action Bar, Held-Up 2D Map Tablet)
var _overlay_root: Control
var _crosshair: Control
var _prompt_panel: PanelContainer
var _prompt_stomach_icon: Control
var _prompt_label: Label
var _carry_panel: PanelContainer
var _carry_label: Label
var _controls_panel: PanelContainer
var _hire_goat_btn: Button
var _view_toggle_btn: Button
var _vp_cutout_mat: ShaderMaterial
var _tablet_frame: FieldTabletFrame
var _tablet_hand_cursor: TabletGlovedHandCursor
var _special_toast_panel: PanelContainer
var _special_toast_lbl: Label
var _special_toast_timer: float = 0.0
var _mail_panel: PanelContainer
var _mail_sender_lbl: Label
var _mail_body_lbl: Label
var _mail_reward_lbl: Label
var _tablet_open_anim: float = 0.0:
	set(v):
		_tablet_open_anim = clampf(v, 0.0, 1.0)
		_sync_tablet_cutout()
var _tablet_swap_offset_x: float = 0.0:
	set(v):
		_tablet_swap_offset_x = v
		_sync_tablet_cutout()


## Rugged Stitched Work-Gloved Pointing Hand Cursor shown over the iPad Map Tablet
## (100% gloved leather, reinforced fingertip pad, brass rivet & ribbed wrist cuff; zero skin tone!)
class TabletGlovedHandCursor extends Control:
	var is_pressing: bool = false
	var is_hovering_item: bool = false
	var place_mode: String = ""
	var press_anim: float = 0.0
	var pulse_time: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 260
		visible = false

	func _draw() -> void:
		if place_mode == "conveyor":
			draw_circle(Vector2(24.0, -12.0), 12.0, Color(0.14, 0.10, 0.06, 0.94))
			draw_circle(Vector2(24.0, -12.0), 10.0, Color(0.92, 0.72, 0.24, 0.95))
			draw_line(Vector2(17.0, -12.0), Vector2(31.0, -12.0), Color(0.14, 0.10, 0.06), 3.0, true)
			draw_line(Vector2(27.0, -16.0), Vector2(31.0, -12.0), Color(0.14, 0.10, 0.06), 2.5, true)
			draw_line(Vector2(27.0, -8.0), Vector2(31.0, -12.0), Color(0.14, 0.10, 0.06), 2.5, true)
		elif place_mode == "power_line":
			draw_circle(Vector2(24.0, -12.0), 12.0, Color(0.08, 0.14, 0.18, 0.96))
			draw_circle(Vector2(24.0, -12.0), 10.0, Color(0.24, 0.88, 0.98, 0.96))
			draw_polyline(PackedVector2Array([Vector2(26.0, -19.0), Vector2(20.0, -12.0), Vector2(25.0, -12.0), Vector2(22.0, -5.0)]), Color(1.0, 0.96, 0.42), 2.8, true)
		var ink := Color(0.14, 0.10, 0.06, 0.98)
		var glove_main := Color(0.75, 0.53, 0.30, 1.0)
		var glove_hi := Color(0.86, 0.66, 0.40, 1.0)
		var glove_shade := Color(0.58, 0.39, 0.21, 1.0)
		var glove_pad := Color(0.46, 0.29, 0.16, 1.0)
		var stitch_col := Color(0.95, 0.84, 0.54, 0.92)
		var cuff_green := Color(0.27, 0.39, 0.25, 1.0)
		var cuff_dark := Color(0.18, 0.27, 0.17, 1.0)
		var sleeve_blue := Color(0.22, 0.33, 0.45, 1.0)
		var brass_col := Color(0.88, 0.72, 0.32, 1.0)

		# Subtle golden target reticle ripple right at the fingertip (Vector2.ZERO) when hovering or tapping
		if is_hovering_item or press_anim > 0.05:
			var r_pulse: float = 9.0 + sin(pulse_time * 7.5) * 2.0 - press_anim * 2.5
			var ring_col := Color(0.98, 0.88, 0.38, 0.85 if is_hovering_item else 0.65)
			draw_arc(Vector2.ZERO, r_pulse + 1.5, 0.0, TAU, 24, Color(0.08, 0.10, 0.06, 0.55), 3.6, true)
			draw_arc(Vector2.ZERO, r_pulse, 0.0, TAU, 24, ring_col, 2.2, true)

		# Tilt the pointing hand ergonomically (-24 deg, tilting slightly forward on tap)
		var tap_rot: float = -0.42 - press_anim * 0.09
		var tap_scale: float = 1.0 - press_anim * 0.06
		var tap_shift := Vector2(0.0, press_anim * 2.5)

		# 1. Soft Cast Shadow on the Tablet Glass beneath the gloved hand
		draw_set_transform(tap_shift + Vector2(6.0, 9.0), tap_rot, Vector2(tap_scale, tap_scale))
		var sh_col := Color(0.02, 0.04, 0.02, 0.38)
		draw_circle(Vector2(0.0, 6.0), 7.5, sh_col)
		draw_rect(Rect2(Vector2(-7.0, 5.0), Vector2(14.0, 28.0)), sh_col)
		draw_circle(Vector2(6.0, 42.0), 21.0, sh_col)
		draw_rect(Rect2(Vector2(-12.0, 54.0), Vector2(36.0, 28.0)), sh_col)

		# 2. Main Gloved Hand Transform (Fingertip hotspot is right at local Vector2(0, 0)!)
		draw_set_transform(tap_shift, tap_rot, Vector2(tap_scale, tap_scale))

		# 2a. Jacket Sleeve & Ribbed Knit Work-Glove Wrist Cuff (completely covering wrist, zero skin!)
		var sleeve_rect := Rect2(Vector2(-14.0, 66.0), Vector2(40.0, 24.0))
		var sleeve_box := UiStyle.flat(sleeve_blue, 7)
		sleeve_box.border_color = ink
		sleeve_box.set_border_width_all(3)
		draw_style_box(sleeve_box, sleeve_rect)
		draw_line(Vector2(-10.0, 72.0), Vector2(22.0, 72.0), Color(0.32, 0.46, 0.60), 2.5)

		var cuff_rect := Rect2(Vector2(-16.0, 50.0), Vector2(44.0, 20.0))
		var cuff_box := UiStyle.flat(cuff_green, 8)
		cuff_box.border_color = ink
		cuff_box.set_border_width_all(3)
		draw_style_box(cuff_box, cuff_rect)
		# Brass piping band & ribbed knit vertical lines on the glove cuff
		draw_rect(Rect2(Vector2(-13.0, 53.0), Vector2(38.0, 4.0)), brass_col)
		for rib_i in 6:
			var rx: float = -10.0 + float(rib_i) * 6.4
			draw_line(Vector2(rx, 58.0), Vector2(rx, 67.0), cuff_dark, 2.2)

		# 2b. Tucked Gloved Thumb on the left side of the palm
		var thumb_pts := PackedVector2Array([
			Vector2(-7.0, 38.0),
			Vector2(-21.0, 25.0),
			Vector2(-23.0, 16.0),
			Vector2(-16.0, 12.0),
			Vector2(-6.0, 20.0),
			Vector2(-5.0, 34.0),
		])
		draw_colored_polygon(thumb_pts, glove_shade)
		var thumb_out := thumb_pts.duplicate()
		thumb_out.append(thumb_pts[0])
		draw_polyline(thumb_out, ink, 3.0, true)
		draw_circle(Vector2(-17.0, 17.0), 4.0, glove_pad)

		# 2c. Three Curled Gloved Fingers (Middle, Ring, Pinky) tucked on the right side
		for f_i in 3:
			var fx: float = 8.0 + float(f_i) * 7.8
			var fy: float = 17.0 + float(f_i) * 4.2
			var fh: float = 19.0 - float(f_i) * 1.5
			var f_rect := Rect2(Vector2(fx - 5.2, fy), Vector2(10.4, fh))
			var f_box := UiStyle.flat(glove_shade if (f_i % 2 == 1) else glove_main, 5)
			f_box.border_color = ink
			f_box.set_border_width_all(2)
			draw_style_box(f_box, f_rect)
			draw_line(Vector2(fx - 2.5, fy + 5.0), Vector2(fx + 2.5, fy + 5.0), glove_pad, 1.8)

		# 2d. Extended Pointing Gloved Index Finger (Tip at Vector2(0, 0)!)
		var idx_rect := Rect2(Vector2(-7.2, -1.0), Vector2(14.4, 34.0))
		var idx_box := UiStyle.flat(glove_main, 7)
		idx_box.border_color = ink
		idx_box.set_border_width_all(3)
		draw_style_box(idx_box, idx_rect)
		# Highlight strip along the left edge of the pointing finger
		draw_rect(Rect2(Vector2(-4.2, 4.0), Vector2(3.5, 24.0)), glove_hi)
		# Reinforced dark-leather grip pad right at the pointing fingertip!
		var tip_pad := Rect2(Vector2(-5.0, 0.8), Vector2(10.0, 8.5))
		var tip_box := UiStyle.flat(glove_pad, 4)
		draw_style_box(tip_box, tip_pad)
		# Knuckle flex seam lines on the index finger
		draw_line(Vector2(-4.2, 13.0), Vector2(4.2, 13.0), glove_shade, 2.0)
		draw_line(Vector2(-4.2, 21.0), Vector2(4.2, 21.0), glove_shade, 2.0)

		# 2e. Main Stitched Leather Work-Glove Palm / Back of Hand
		var palm_rect := Rect2(Vector2(-12.5, 24.0), Vector2(37.0, 30.0))
		var palm_box := UiStyle.flat(glove_main, 11)
		palm_box.border_color = ink
		palm_box.set_border_width_all(3)
		draw_style_box(palm_box, palm_rect)
		draw_rect(Rect2(Vector2(-8.5, 27.0), Vector2(14.0, 22.0)), glove_hi)

		# Reinforced Knuckle Guard Strap, Saddle Stitching & Brass Rivet on the back of the glove
		var strap_rect := Rect2(Vector2(-10.0, 33.0), Vector2(32.0, 9.0))
		var strap_box := UiStyle.flat(glove_pad, 4)
		strap_box.border_color = ink
		strap_box.set_border_width_all(2)
		draw_style_box(strap_box, strap_rect)
		for st_i in 5:
			var sx: float = -6.5 + float(st_i) * 5.8
			draw_line(Vector2(sx, 28.0), Vector2(sx + 2.8, 28.0), stitch_col, 1.8)
			draw_line(Vector2(sx, 45.5), Vector2(sx + 2.8, 45.5), stitch_col, 1.8)
		draw_circle(Vector2(14.5, 37.5), 3.6, ink)
		draw_circle(Vector2(14.5, 37.5), 2.3, brass_col)

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Physical Rugged Field Survey Tablet ("PASTURE-PAD MK.II") held up in the farmer's gloved hands
## to view & interact with the live 2D overhead pasture map while the 3D world remains visible around it.
class FieldTabletFrame extends Control:
	const SCREEN_LOCAL_RECT := Rect2(40.0, 46.0, 1004.0, 516.0)
	var tablet_page: int = 0  # 0 = 2D Survey Map, 1 = Power & Telemetry
	var swipe_anim: float = 0.0
	var swipe_dir: float = 1.0
	var main_ref: Node = null
	var on_close: Callable
	var on_switch_journal: Callable
	var on_place_conveyor: Callable
	var on_cycle_place: Callable
	var on_load_truck: Callable

	func _init(
		p_close: Callable,
		p_switch_journal: Callable = Callable(),
		p_place_conveyor: Callable = Callable(),
		p_cycle_place: Callable = Callable(),
		p_load_truck: Callable = Callable()
	) -> void:
		on_close = p_close
		on_switch_journal = p_switch_journal
		on_place_conveyor = p_place_conveyor
		on_cycle_place = p_cycle_place
		on_load_truck = p_load_truck
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2(1084.0, 608.0)
		custom_minimum_size = size

		# Gloved Farmer Thumbs gripping the bottom-left and bottom-right corners of the Tablet bezel
		for side_x: float in [14.0, size.x - 98.0]:
			var thumb := Panel.new()
			thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var t_style := UiStyle.flat(Color(0.74, 0.52, 0.30), 22)
			t_style.border_color = Color(0.32, 0.20, 0.11)
			t_style.set_border_width_all(3)
			thumb.add_theme_stylebox_override("panel", t_style)
			thumb.size = Vector2(84.0, 46.0)
			thumb.position = Vector2(side_x, size.y - 30.0)
			thumb.rotation = 0.18 if side_x < 500.0 else -0.18
			add_child(thumb)

		# Quick-Manage Action Buttons along the top-right bezel of the iPad Map
		var conv_btn := Button.new()
		conv_btn.text = "+ Conveyor [C]"
		conv_btn.focus_mode = Control.FOCUS_NONE
		conv_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		conv_btn.position = Vector2(size.x - 538.0, 10.0)
		conv_btn.size = Vector2(118.0, 28.0)
		UiStyle.style_button(conv_btn, Color(0.30, 0.54, 0.36), Color(0.96, 0.94, 0.86), 11)
		conv_btn.pressed.connect(func() -> void:
			if on_place_conveyor.is_valid():
				on_place_conveyor.call())
		add_child(conv_btn)

		var move_btn := Button.new()
		move_btn.text = "Move / Place [B]"
		move_btn.focus_mode = Control.FOCUS_NONE
		move_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		move_btn.position = Vector2(size.x - 414.0, 10.0)
		move_btn.size = Vector2(120.0, 28.0)
		UiStyle.style_button(move_btn, Color(0.34, 0.48, 0.56), Color(0.96, 0.94, 0.86), 11)
		move_btn.pressed.connect(func() -> void:
			if on_cycle_place.is_valid():
				on_cycle_place.call())
		add_child(move_btn)

		var trk_btn := Button.new()
		trk_btn.text = "Load Truck [L]"
		trk_btn.focus_mode = Control.FOCUS_NONE
		trk_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		trk_btn.position = Vector2(size.x - 288.0, 10.0)
		trk_btn.size = Vector2(106.0, 28.0)
		UiStyle.style_button(trk_btn, Color(0.76, 0.42, 0.24), Color(0.98, 0.95, 0.88), 11)
		trk_btn.pressed.connect(func() -> void:
			if on_load_truck.is_valid():
				on_load_truck.call())
		add_child(trk_btn)

		# Big Right-Side Hand-Switch Arrow Button ("► FARM BOOK [J]") for seamlessly switching hands back to the Farm Journal!
		var switch_journal_btn := Button.new()
		switch_journal_btn.text = "►\n\nFARM\nBOOK\n[J]"
		switch_journal_btn.tooltip_text = "Switch hands back to the Farm Journal [J / Tab]"
		switch_journal_btn.focus_mode = Control.FOCUS_NONE
		switch_journal_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		switch_journal_btn.position = Vector2(size.x - 6.0, 188.0)
		switch_journal_btn.size = Vector2(82.0, 184.0)
		var sw_style := UiStyle.flat(Color(0.56, 0.36, 0.20, 0.98), 16)
		sw_style.border_color = Color(0.92, 0.76, 0.36, 0.98)
		sw_style.set_border_width_all(3)
		sw_style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		sw_style.shadow_size = 10
		var sw_hover := sw_style.duplicate() as StyleBoxFlat
		sw_hover.bg_color = Color(0.68, 0.44, 0.24, 1.0)
		sw_hover.border_color = Color(1.0, 0.88, 0.46, 1.0)
		switch_journal_btn.add_theme_stylebox_override("normal", sw_style)
		switch_journal_btn.add_theme_stylebox_override("hover", sw_hover)
		switch_journal_btn.add_theme_stylebox_override("pressed", sw_hover)
		switch_journal_btn.add_theme_font_override("font", UiStyle.BOLD_FONT)
		switch_journal_btn.add_theme_font_size_override("font_size", 15)
		switch_journal_btn.add_theme_color_override("font_color", Color(0.98, 0.95, 0.84))
		switch_journal_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.88))
		switch_journal_btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.98, 0.88))
		switch_journal_btn.pressed.connect(func() -> void:
			if on_switch_journal.is_valid():
				on_switch_journal.call())
		add_child(switch_journal_btn)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var scr: Rect2 = SCREEN_LOCAL_RECT

		# 1. Stubby Top-Left Brass & Rubber GPS / Drone Telemetry Antenna sticking up from the tablet frame
		var ant_rect := Rect2(Vector2(54.0, -28.0), Vector2(22.0, 32.0))
		var ant_box := UiStyle.flat(Color(0.18, 0.20, 0.17), 7)
		ant_box.border_color = Color(0.10, 0.11, 0.09)
		ant_box.set_border_width_all(2)
		draw_style_box(ant_box, ant_rect)
		draw_rect(Rect2(Vector2(58.0, -18.0), Vector2(14.0, 5.0)), Color(0.78, 0.62, 0.28))
		draw_circle(Vector2(65.0, -22.0), 3.2, Color(0.38, 0.92, 0.42))

		# 2. Outer Drop Shadow around the Rugged Tablet Chassis
		var sh_col := Color(0.02, 0.03, 0.02, 0.52)
		draw_rect(Rect2(Vector2(-6.0, 8.0), Vector2(w + 12.0, scr.position.y)), sh_col)
		draw_rect(Rect2(Vector2(-6.0, scr.end.y), Vector2(w + 12.0, h - scr.end.y + 10.0)), sh_col)
		draw_rect(Rect2(Vector2(-6.0, scr.position.y), Vector2(scr.position.x + 6.0, scr.size.y)), sh_col)
		draw_rect(Rect2(Vector2(scr.end.x, scr.position.y), Vector2(w - scr.end.x + 6.0, scr.size.y)), sh_col)

		# 3. Rugged Olive-Slate Anodized Tablet Bezel (4 bars framing the central transparent 2D Map screen!)
		var bezel_col := Color(0.21, 0.25, 0.20, 0.98)
		var bezel_hi := Color(0.32, 0.37, 0.30, 0.98)
		var bezel_dark := Color(0.11, 0.13, 0.10, 0.98)
		# Top bezel bar
		draw_rect(Rect2(Vector2(0.0, 0.0), Vector2(w, scr.position.y)), bezel_col)
		# Bottom bezel bar
		draw_rect(Rect2(Vector2(0.0, scr.end.y), Vector2(w, h - scr.end.y)), bezel_col)
		# Left bezel bar
		draw_rect(Rect2(Vector2(0.0, scr.position.y), Vector2(scr.position.x, scr.size.y)), bezel_col)
		# Right bezel bar
		draw_rect(Rect2(Vector2(scr.end.x, scr.position.y), Vector2(w - scr.end.x, scr.size.y)), bezel_col)

		# Chamfered metallic highlight and outer armor border around the tablet
		var outer_border := UiStyle.flat(Color(0.0, 0.0, 0.0, 0.0), 18)
		outer_border.border_color = bezel_dark
		outer_border.set_border_width_all(5)
		draw_style_box(outer_border, Rect2(Vector2.ZERO, size))
		var inner_hi := UiStyle.flat(Color(0.0, 0.0, 0.0, 0.0), 15)
		inner_hi.border_color = bezel_hi
		inner_hi.set_border_width_all(2)
		draw_style_box(inner_hi, Rect2(Vector2(4.0, 4.0), size - Vector2(8.0, 8.0)))

		# 4. Heavy Rubberized Corner Bumpers & Brass Hex Screws
		var bumper_col := Color(0.14, 0.16, 0.13)
		var brass_col := Color(0.76, 0.60, 0.28)
		for corner: Vector2 in [Vector2(0.0, 0.0), Vector2(w - 44.0, 0.0), Vector2(0.0, h - 44.0), Vector2(w - 44.0, h - 44.0)]:
			var b_box := UiStyle.flat(bumper_col, 10)
			b_box.border_color = Color(0.08, 0.09, 0.07)
			b_box.set_border_width_all(2)
			draw_style_box(b_box, Rect2(corner, Vector2(44.0, 44.0)))
		for bolt_p: Vector2 in [
			Vector2(20.0, 22.0), Vector2(w - 20.0, 22.0),
			Vector2(20.0, h - 22.0), Vector2(w - 20.0, h - 22.0),
			Vector2(20.0, h * 0.5), Vector2(w - 20.0, h * 0.5)
		]:
			draw_circle(bolt_p, 4.5, brass_col)
			draw_circle(bolt_p, 2.0, bezel_dark)

		# 5. Recessed Glass Screen Frame, Corner Survey Reticle Ticks & Subtle Glass Glint
		var scr_border := UiStyle.flat(Color(0.0, 0.0, 0.0, 0.0), 10)
		scr_border.border_color = Color(0.09, 0.12, 0.08, 0.98)
		scr_border.set_border_width_all(4)
		draw_style_box(scr_border, scr.grow(2.0))
		var brass_trim := UiStyle.flat(Color(0.0, 0.0, 0.0, 0.0), 10)
		brass_trim.border_color = Color(0.76, 0.60, 0.28, 0.72)
		brass_trim.set_border_width_all(1)
		draw_style_box(brass_trim, scr.grow(4.0))

		# Subtle glass sheen lines in top-left & bottom-right corners of the screen
		var glint_col := Color(1.0, 1.0, 0.96, 0.16)
		draw_line(scr.position + Vector2(14.0, 42.0), scr.position + Vector2(56.0, 10.0), glint_col, 3.0)
		draw_line(scr.position + Vector2(28.0, 52.0), scr.position + Vector2(78.0, 12.0), glint_col, 1.8)

		# 6. Top Bezel Telemetry Header (LED, Title, Signal Bars, Battery Icon)
		draw_circle(Vector2(54.0, 24.0), 5.0, Color(0.32, 0.92, 0.38))
		draw_circle(Vector2(54.0, 24.0), 8.0, Color(0.32, 0.92, 0.38, 0.25))
		var hdr_txt: String = "PASTURE-PAD POWER & FARM TELEMETRY (SCREEN 2/2)" if tablet_page == 1 else "PASTURE-PAD 2D SURVEY TABLET  ·  Click Any Placed Item to Inspect & Manage"
		draw_string(
			UiStyle.BOLD_FONT,
			Vector2(70.0, 29.0),
			hdr_txt,
			HORIZONTAL_ALIGNMENT_LEFT,
			465.0,
			12,
			Color(0.92, 0.95, 0.84)
		)

		if tablet_page == 1:
			draw_style_box(UiStyle.flat(Color(0.10, 0.14, 0.11, 0.98), 8), scr)
			var g_node: Node = Engine.get_main_loop().root.get_node_or_null("Game") if Engine.get_main_loop() is SceneTree else null
			if g_node != null:
				var sup: float = float(g_node.total_power_supply())
				var dem: float = float(g_node.mill_power_demand())
				var eff: float = float(g_node.mill_power_efficiency())
				var pad_x: float = scr.position.x + 28.0
				var cur_y: float = scr.position.y + 38.0
				draw_string(UiStyle.BOLD_FONT, Vector2(pad_x, cur_y), "POWER GRID LOAD VS. MAX CAPACITY", HORIZONTAL_ALIGNMENT_LEFT, 520.0, 18, Color(0.92, 0.96, 0.84))
				cur_y += 14.0
				var bar_rect := Rect2(pad_x, cur_y, scr.size.x - 56.0, 28.0)
				draw_style_box(UiStyle.flat(Color(0.05, 0.07, 0.06), 6), bar_rect)
				var load_frac: float = clampf(dem / maxf(1.0, sup), 0.0, 1.0)
				var bar_col := Color(0.28, 0.88, 0.44) if load_frac <= 0.75 else (Color(0.94, 0.72, 0.22) if dem <= sup else Color(0.92, 0.24, 0.20))
				if dem > 0.01:
					draw_style_box(UiStyle.flat(bar_col, 5), Rect2(pad_x + 3.0, cur_y + 3.0, maxf(12.0, (bar_rect.size.x - 6.0) * load_frac), 22.0))
				draw_string(UiStyle.BOLD_FONT, Vector2(pad_x + 12.0, cur_y + 20.0), "LOAD: %.1f kW   /   SUPPLY: %.1f kW   |   EFFICIENCY: %d%%" % [dem, sup, roundi(eff * 100.0)], HORIZONTAL_ALIGNMENT_LEFT, 760.0, 14, Color(0.98, 0.98, 0.94))
				cur_y += 54.0

				# Left Column: Power Sources
				draw_string(UiStyle.BOLD_FONT, Vector2(pad_x, cur_y), "POWER GENERATION SOURCES", HORIZONTAL_ALIGNMENT_LEFT, 420.0, 15, Color(0.74, 0.92, 0.62))
				var col_r_x: float = scr.position.x + scr.size.x * 0.52
				draw_string(UiStyle.BOLD_FONT, Vector2(col_r_x, cur_y), "EXPLORATION & FARM TELEMETRY", HORIZONTAL_ALIGNMENT_LEFT, 420.0, 15, Color(0.96, 0.82, 0.44))
				cur_y += 26.0
				var ww_kw: float = float(g_node.waterwheel_power_supply())
				var bio_kw: float = float(g_node.biogas_power_supply())
				var src_lines: Array = [
					"Waterwheel (Lv.%d): %.1f kW" % [int(g_node.waterwheel_level), ww_kw],
					"Biogas Gen (Fuel %.0f%%): %.1f kW" % [float(g_node.biogas_fuel), bio_kw],
					"Great Cascade Waterfall: %s" % ("+80.0 kW TAPPED" if bool(g_node.cascade_tapped) else "Untapped (NW Woods)"),
					"Geothermal & Lava Vent: %s" % ("+150.0 kW TAPPED" if bool(g_node.geothermal_tapped) else "Untapped (NE Ridge)"),
				]
				for s_idx in src_lines.size():
					draw_string(UiStyle.BOLD_FONT, Vector2(pad_x, cur_y + float(s_idx) * 26.0), src_lines[s_idx], HORIZONTAL_ALIGNMENT_LEFT, 440.0, 14, Color(0.88, 0.92, 0.84))

				var herd_cnt: int = main_ref.herd.size() if main_ref != null else 1
				var relics_cnt: int = (g_node.relics_found as Dictionary).size()
				var stat_lines: Array = [
					"Herd Size: %d / 6 Goats" % herd_cnt,
					"Cash: $%s   |   Tech Points: %.1f TP" % [UiStyle.format_number(float(g_node.cud)), float(g_node.tech_points)],
					"Wax: %d  |  Mint: %d  |  Resin: %d  |  Salt: %d" % [int(g_node.beeswax_stock), int(g_node.mint_stock), int(g_node.resin_stock), int(g_node.salt_stock)],
					"Abandoned Relics Salvaged: %d / 3" % relics_cnt,
					"Truck Loads Delivered: %d" % int(g_node.total_truck_loads),
				]
				for st_idx in stat_lines.size():
					draw_string(UiStyle.BOLD_FONT, Vector2(col_r_x, cur_y + float(st_idx) * 26.0), stat_lines[st_idx], HORIZONTAL_ALIGNMENT_LEFT, 440.0, 14, Color(0.92, 0.90, 0.80))

				cur_y += 145.0
				draw_string(UiStyle.BOLD_FONT, Vector2(pad_x, cur_y), "MACHINE POWER DRAW", HORIZONTAL_ALIGNMENT_LEFT, 420.0, 15, Color(0.74, 0.92, 0.62))
				cur_y += 24.0
				var m_col := 0
				for md: Dictionary in g_node.YARD_MACHINE_DEFS:
					var m_id: String = str(md["id"])
					var lv: int = int(g_node.yard_machine_level(m_id))
					if lv <= 0 or m_id == "gen":
						continue
					var kw_draw: float = float(md.get("kw_base", 0.0)) + float(md.get("kw_per_level", 0.0)) * float(maxi(0, lv - 1))
					var draw_x: float = pad_x + float(m_col % 3) * 315.0
					var draw_y: float = cur_y + float(m_col / 3) * 24.0
					draw_string(UiStyle.BOLD_FONT, Vector2(draw_x, draw_y), "%s T%d: %.1f kW" % [m_id.capitalize(), lv, kw_draw], HORIZONTAL_ALIGNMENT_LEFT, 300.0, 13, Color(0.84, 0.90, 0.82))
					m_col += 1

		if swipe_anim > 0.01:
			var u_sw: float = 1.0 - swipe_anim
			var sx0: float = lerpf(scr.end.x - 120.0, scr.position.x + 120.0, u_sw) if swipe_dir < 0.0 else lerpf(scr.position.x + 120.0, scr.end.x - 120.0, u_sw)
			var sy: float = scr.end.y - 24.0
			draw_line(Vector2(sx0 - swipe_dir * 70.0, sy), Vector2(sx0, sy), Color(0.95, 0.96, 0.82, 0.55 * swipe_anim), 8.0)
			draw_circle(Vector2(sx0, sy), 14.0, Color(0.92, 0.72, 0.24, 0.95))
			draw_circle(Vector2(sx0, sy), 16.0, Color(0.18, 0.14, 0.10, 0.85), false, 2.5)

		# 7. Bottom Bezel Physical Home Button & Speaker Grille Slots
		var home_center := Vector2(w * 0.5, scr.end.y + (h - scr.end.y) * 0.5)
		var home_box := UiStyle.flat(Color(0.15, 0.18, 0.14), 8)
		home_box.border_color = brass_col
		home_box.set_border_width_all(2)
		draw_style_box(home_box, Rect2(home_center - Vector2(44.0, 10.0), Vector2(88.0, 20.0)))
		draw_circle(home_center, 4.0, Color(0.84, 0.68, 0.32, 0.85))
		for g_i in 5:
			var gx: float = float(g_i) * 10.0
			draw_line(Vector2(180.0 + gx, home_center.y - 4.0), Vector2(180.0 + gx, home_center.y + 4.0), bezel_dark, 2.5)
			draw_line(Vector2(w - 220.0 + gx, home_center.y - 4.0), Vector2(w - 220.0 + gx, home_center.y + 4.0), bezel_dark, 2.5)

# Current 3D target under crosshair
var _aim_kind: String = ""  # "goat", "machine", "trough", "conveyor", "contraption", "truck", "barn", "workbench", "grass", ""
var _aim_goat: Goat = null
var _aim_station: String = ""
var _aim_trough: Trough = null
var _aim_index: int = -1
var _aim_world_pos := Vector3.ZERO

# Inspect Panel & Animated Intro Screen state
var _inspect_panel: PanelContainer = null
var _inspect_title_lbl: Label = null
var _inspect_sub_lbl: Label = null
var _inspect_desc_lbl: Label = null
var _inspect_cnc_box: PanelContainer = null
var _inspect_cnc_dot: Panel = null
var _inspect_cnc_lbl: Label = null
var _inspect_stats_lbl: Label = null
var _farmer_shadow_body: Node3D = null
var _farmer_shadow_legs: Array = []
var _relax_wheat_stalk: Node3D = null
var _relax_mode: bool = false
var _relax_orbit_yaw: float = 0.65
var _relax_btn: Button = null
var _carry_toast_timer: float = 0.0
var _truck_sign_group: Dictionary = {}
var _mailbox_group: Dictionary = {}
var _mailbox_cooldown: float = 0.0
var _inspect_upgrade_btn: Button = null
var _inspect_move_btn: Button = null
var _inspect_dismantle_btn: Button = null
var _inspect_kind: String = ""
var _inspect_station: String = ""
var _inspect_trough: Trough = null
var _inspect_index: int = -1

# iPad Map drag-and-drop & Special Pasture Patches state
var _tablet_drag_mode: String = ""  # "port_conveyor", "move_item", ""
var _tablet_drag_start_2d := Vector2.ZERO
var _tablet_drag_active: bool = false
var _tablet_drag_kind: String = ""
var _tablet_drag_station: String = ""
var _tablet_drag_trough: Trough = null
var _tablet_drag_index: int = -1
var _tablet_drag_world_pos := Vector3.ZERO
var _special_patches: Array = []
var _special_patch_spawn_timer: float = 1.5
var _hayloft_gramophone_timer: float = 0.0

var _intro_layer: CanvasLayer = null
var _intro_root: Control = null
var _intro_canvas: Control = null
var _intro_art_tex: TextureRect = null
var _intro_start_btn: Button = null
var _intro_loading_box: Control = null
var _intro_loading_fill: ColorRect = null
var _intro_loading_lbl: Label = null
var _intro_btn_hb: HBoxContainer = null
var _intro_load_progress: float = 0.0
var _intro_active: bool = false
var _intro_closing: bool = false
var _intro_time: float = 0.0
var _intro_particles: Array = []


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_viewport_and_world()
	_build_2d_overlay()


func setup(main_node: Node) -> void:
	main = main_node
	rebuild_for_field()


func to_3d(p2d: Vector2, y_h: float = 0.0) -> Vector3:
	var origin: Vector2 = main.field.global_position if (main != null and main.field != null) else Vector2.ZERO
	var rel: Vector2 = p2d - origin
	return Vector3(rel.x * PX_TO_M, y_h, rel.y * PX_TO_M)


func to_2d(p3d: Vector3) -> Vector2:
	var origin: Vector2 = main.field.global_position if (main != null and main.field != null) else Vector2.ZERO
	return origin + Vector2(p3d.x / PX_TO_M, p3d.z / PX_TO_M)


func _get_outline_pass_mat() -> ShaderMaterial:
	if _outline_pass_mat != null:
		return _outline_pass_mat
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode cull_front, unshaded;\nvoid vertex() {\n\tVERTEX += NORMAL * 0.013;\n}\nvoid fragment() {\n\tALBEDO = vec3(0.14, 0.10, 0.07);\n}\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	_outline_pass_mat = m
	return m

func _get_viewmodel_outline_pass_mat() -> ShaderMaterial:
	if _vm_outline_pass_mat != null:
		return _vm_outline_pass_mat
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode cull_front, unshaded;\nvoid vertex() {\n\tVERTEX += NORMAL * 0.0014;\n}\nvoid fragment() {\n\tALBEDO = vec3(0.17, 0.12, 0.09);\n}\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	_vm_outline_pass_mat = m
	return m

func _mat(col: Color, rough: float = 0.85, rim: float = 0.28) -> ShaderMaterial:
	var key: String = "%s_%.2f_%.2f" % [col.to_html(), rough, rim]
	if _mat_cache.has(key):
		return _mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = TOON_SHADER
	m.set_shader_parameter("albedo_color", col)
	m.set_shader_parameter("roughness_val", rough)
	m.set_shader_parameter("rim_strength", rim)
	if col.a >= 0.99 and rough >= 0.16 and rough <= 0.96:
		m.next_pass = _get_outline_pass_mat()
	_mat_cache[key] = m
	return m

func _mat_vm(col: Color, rough: float = 0.82, rim: float = 0.26) -> ShaderMaterial:
	var key: String = "vm_%s_%.2f_%.2f" % [col.to_html(), rough, rim]
	if _vm_mat_cache.has(key):
		return _vm_mat_cache[key]
	var m := ShaderMaterial.new()
	m.shader = TOON_SHADER
	m.set_shader_parameter("albedo_color", col)
	m.set_shader_parameter("roughness_val", rough)
	m.set_shader_parameter("rim_strength", rim)
	m.set_shader_parameter("stroke_strength", 0.20)
	if col.a >= 0.99 and rough >= 0.20 and rough <= 0.95:
		m.next_pass = _get_viewmodel_outline_pass_mat()
	_vm_mat_cache[key] = m
	return m


func _build_viewport_and_world() -> void:
	_vp_container = SubViewportContainer.new()
	_vp_container.stretch = true
	_vp_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cutout_sh := Shader.new()
	cutout_sh.code = """
shader_type canvas_item;
uniform vec4 screen_cutout = vec4(0.0, 0.0, 0.0, 0.0);
uniform float tablet_open = 0.0;
void fragment() {
	vec4 col = texture(TEXTURE, UV);
	if (tablet_open > 0.001) {
		col.rgb *= mix(1.0, 0.72, tablet_open);
		vec2 center = (screen_cutout.xy + screen_cutout.zw) * 0.5;
		vec2 half_sz = (screen_cutout.zw - screen_cutout.xy) * 0.5;
		if (half_sz.x > 0.005 && half_sz.y > 0.005) {
			vec2 q = abs(UV - center) - (half_sz - vec2(0.006, 0.010));
			float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - 0.006;
			if (d < 0.0) {
				col.a = 0.0;
			}
		}
	}
	COLOR = col;
}
"""
	_vp_cutout_mat = ShaderMaterial.new()
	_vp_cutout_mat.shader = cutout_sh
	_vp_container.material = _vp_cutout_mat
	add_child(_vp_container)

	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.size = Vector2i(1280, 720)
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.scaling_3d_scale = 1.0
	_vp_container.add_child(_vp)

	_root_3d = Node3D.new()
	_root_3d.name = "GhibliWorld3D"
	_vp.add_child(_root_3d)

	# 1. Studio Ghibli Sky, Golden-Hour Sun & Atmosphere
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.45, 0.67, 0.78)
	sky_mat.sky_horizon_color = Color(0.95, 0.90, 0.78)
	sky_mat.ground_horizon_color = Color(0.76, 0.78, 0.64)
	sky_mat.ground_bottom_color = Color(0.42, 0.54, 0.36)
	sky_mat.sun_angle_max = 28.0
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.80, 0.70)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.84
	env.glow_enabled = true
	env.glow_intensity = 0.16
	env.glow_bloom = 0.03
	env.fog_enabled = true
	env.fog_light_color = Color(0.92, 0.87, 0.76)
	env.fog_density = 0.0028
	env.fog_sky_affect = 0.22
	we.environment = env
	_root_3d.add_child(we)
	_world_env = env
	_sky_mat = sky_mat

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-44.0, -35.0, 0.0)
	sun.light_color = Color(1.0, 0.89, 0.72)
	sun.light_energy = 0.96
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	_root_3d.add_child(sun)
	_sun_light = sun

	_rain_root = Node3D.new()
	_rain_root.name = "MountainRainRoot"
	_rain_root.visible = false
	_root_3d.add_child(_rain_root)
	_rain_streaks.clear()
	var rain_mat := StandardMaterial3D.new()
	rain_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rain_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rain_mat.albedo_color = Color(0.76, 0.88, 0.98, 0.45)
	var rain_mesh := BoxMesh.new()
	rain_mesh.size = Vector3(0.025, 0.68, 0.025)
	rain_mesh.material = rain_mat
	for ri: int in 48:
		var r_drop := MeshInstance3D.new()
		r_drop.mesh = rain_mesh
		var rx: float = sin(float(ri) * 1.73 + 0.4) * 16.0
		var ry: float = fposmod(float(ri) * 1.37, 13.0) + 0.8
		var rz: float = cos(float(ri) * 2.19 + 1.1) * 16.0
		r_drop.position = Vector3(rx, ry, rz)
		r_drop.rotation_degrees = Vector3(4.0, 0.0, -7.0)
		_rain_root.add_child(r_drop)
		_rain_streaks.append([r_drop, rx, ry, rz, 14.5 + fposmod(float(ri) * 0.91, 4.5)])

	# 2. 1st-Person Farmer Camera & Hand Viewmodel
	_camera = Camera3D.new()
	_camera.fov = 68.0
	_camera.near = 0.18
	_camera.far = 420.0
	_root_3d.add_child(_camera)
	_build_hand_viewmodel()
	_build_farmer_shadow_body_3d()

	# 3. World Sub-Containers
	_env_root = Node3D.new()
	_root_3d.add_child(_env_root)
	_fence_root = Node3D.new()
	_root_3d.add_child(_fence_root)
	_pipe_root = Node3D.new()
	_root_3d.add_child(_pipe_root)
	_contraptions_root = Node3D.new()
	_root_3d.add_child(_contraptions_root)
	_mill_root = Node3D.new()
	_root_3d.add_child(_mill_root)

	_build_mill_3d_nodes()


func _build_hand_viewmodel() -> void:
	_hand_root = Node3D.new()
	_hand_root.position = Vector3(0.38, -0.25, -0.56)
	_camera.add_child(_hand_root)

	# 1. Farmer's Gloved Right Hand holding a Curved Crescent Grass Sickle
	_sickle_node = Node3D.new()
	_hand_root.add_child(_sickle_node)

	# Blue denim work-shirt forearm sleeve & cream rolled cuff
	var sleeve := _make_cyl(0.050, 0.060, 0.28, _mat_vm(Color(0.28, 0.40, 0.54)))
	sleeve.position = Vector3(0.08, -0.22, 0.14)
	sleeve.rotation_degrees = Vector3(-42.0, -18.0, 14.0)
	_sickle_node.add_child(sleeve)
	var cuff := _make_cyl(0.054, 0.054, 0.045, _mat_vm(Color(0.88, 0.84, 0.74)))
	cuff.position = Vector3(0.04, -0.12, 0.06)
	cuff.rotation_degrees = Vector3(-42.0, -18.0, 14.0)
	_sickle_node.add_child(cuff)

	# Yellow leather farm work glove (palm, thumb, curled fingers gripping handle)
	var glove_mat: ShaderMaterial = _mat_vm(Color(0.95, 0.78, 0.16))
	var palm := _make_sphere(0.056, glove_mat)
	palm.scale = Vector3(0.95, 0.82, 1.18)
	palm.position = Vector3(0.0, -0.04, -0.01)
	_sickle_node.add_child(palm)
	var thumb := _make_cyl(0.017, 0.021, 0.062, glove_mat)
	thumb.position = Vector3(-0.040, -0.005, -0.030)
	thumb.rotation_degrees = Vector3(22.0, 0.0, 38.0)
	_sickle_node.add_child(thumb)
	for f_i in 3:
		var finger := _make_box(Vector3(0.048, 0.019, 0.022), glove_mat)
		finger.position = Vector3(-0.022, -0.052 + float(f_i) * 0.022, -0.044)
		finger.rotation_degrees = Vector3(14.0, 0.0, 8.0)
		_sickle_node.add_child(finger)

	# Unified coaxial handle + pommel + ferrule + blade axis: handle stands nearly upright (tilted slightly
	# forward toward screen center) and the crescent hooks LEFT and AWAY from the player, cutting edge leading the swipe.
	var sickle_axis := Node3D.new()
	sickle_axis.position = Vector3(-0.01, -0.005, -0.055)
	var sk_handle: Vector3 = Vector3(-0.15, 0.93, -0.33).normalized()
	var sk_hook: Vector3 = Vector3(-0.75, 0.0, -0.62)
	sk_hook = (sk_hook - sk_handle * sk_hook.dot(sk_handle)).normalized()
	var sk_x: Vector3 = -sk_hook
	var sk_z: Vector3 = sk_x.cross(sk_handle).normalized()
	sickle_axis.basis = Basis(sk_x, sk_handle, sk_z)
	_sickle_node.add_child(sickle_axis)

	var brass_vm: ShaderMaterial = _mat_vm(Color(0.84, 0.68, 0.35), 0.36)
	var wood_grip := _make_cyl(0.020, 0.024, 0.22, _mat_vm(Color(0.46, 0.30, 0.18), 0.72))
	wood_grip.position = Vector3(0.0, 0.0, 0.0)
	sickle_axis.add_child(wood_grip)
	for gr_y in [-0.072, -0.024, 0.024, 0.072]:
		var g_ring := _make_cyl(0.0245, 0.0245, 0.010, _mat_vm(Color(0.32, 0.20, 0.12), 0.78))
		g_ring.position = Vector3(0.0, gr_y, 0.0)
		sickle_axis.add_child(g_ring)
	var pommel_collar := _make_cyl(0.026, 0.028, 0.022, brass_vm)
	pommel_collar.position = Vector3(0.0, -0.114, 0.0)
	sickle_axis.add_child(pommel_collar)
	var pommel := _make_sphere(0.030, brass_vm)
	pommel.scale = Vector3(1.0, 0.85, 1.0)
	pommel.position = Vector3(0.0, -0.132, 0.0)
	sickle_axis.add_child(pommel)
	var ferrule := _make_cyl(0.026, 0.024, 0.040, brass_vm)
	ferrule.position = Vector3(0.0, 0.116, 0.0)
	sickle_axis.add_child(ferrule)
	var blade_tang := _make_cyl(0.016, 0.018, 0.042, _mat_vm(Color(0.45, 0.48, 0.52), 0.34))
	blade_tang.position = Vector3(0.0, 0.146, 0.0)
	sickle_axis.add_child(blade_tang)

	# Continuous Smooth Curved Crescent Steel Sickle Blade centered cleanly at the tang neck
	var blade_st := SurfaceTool.new()
	blade_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = 18
	var r_inner: float = 0.145
	var center := Vector3(-0.158, 0.0, 0.0)
	var thick := Vector3(0.0, 0.0, 0.007)
	for i in steps:
		var t0: float = float(i) / float(steps)
		var t1: float = float(i + 1) / float(steps)
		var a0: float = lerpf(0.02, 2.38, t0)
		var a1: float = lerpf(0.02, 2.38, t1)
		var w0: float = sin(t0 * PI) * 0.044 + (1.0 - t0) * 0.026
		var w1: float = sin(t1 * PI) * 0.044 + (1.0 - t1) * 0.026
		var dir0 := Vector3(cos(a0), sin(a0), 0.0)
		var dir1 := Vector3(cos(a1), sin(a1), 0.0)
		var in0: Vector3 = center + dir0 * r_inner
		var out0: Vector3 = center + dir0 * (r_inner + w0)
		var in1: Vector3 = center + dir1 * r_inner
		var out1: Vector3 = center + dir1 * (r_inner + w1)
		# Godot treats CLOCKWISE winding as the front face, so each quad is wound clockwise
		# when viewed from the side its normal points to (otherwise the brown ink-outline pass draws OVER the steel).
		# Front face
		blade_st.set_normal(Vector3(0.0, 0.0, 1.0))
		blade_st.add_vertex(in0 + thick)
		blade_st.add_vertex(out1 + thick)
		blade_st.add_vertex(out0 + thick)
		blade_st.add_vertex(in0 + thick)
		blade_st.add_vertex(in1 + thick)
		blade_st.add_vertex(out1 + thick)
		# Back face
		blade_st.set_normal(Vector3(0.0, 0.0, -1.0))
		blade_st.add_vertex(in0 - thick)
		blade_st.add_vertex(out0 - thick)
		blade_st.add_vertex(out1 - thick)
		blade_st.add_vertex(in0 - thick)
		blade_st.add_vertex(out1 - thick)
		blade_st.add_vertex(in1 - thick)
		# Outer spine rim
		var spine_n: Vector3 = (dir0 + dir1).normalized()
		blade_st.set_normal(spine_n)
		blade_st.add_vertex(out0 + thick)
		blade_st.add_vertex(out1 - thick)
		blade_st.add_vertex(out0 - thick)
		blade_st.add_vertex(out0 + thick)
		blade_st.add_vertex(out1 + thick)
		blade_st.add_vertex(out1 - thick)
		# Inner cutting edge
		blade_st.set_normal(-spine_n)
		blade_st.add_vertex(in0 - thick)
		blade_st.add_vertex(in1 + thick)
		blade_st.add_vertex(in0 + thick)
		blade_st.add_vertex(in0 - thick)
		blade_st.add_vertex(in1 - thick)
		blade_st.add_vertex(in1 + thick)
	var blade_mesh: ArrayMesh = blade_st.commit()
	var blade_mi := MeshInstance3D.new()
	blade_mi.mesh = blade_mesh
	blade_mi.material_override = _mat_vm(Color(0.84, 0.88, 0.92), 0.26)
	blade_mi.position = Vector3(0.0, 0.148, 0.0)
	sickle_axis.add_child(blade_mi)
	_sickle_blade_mi = blade_mi

	# 2. Carried Bored-Eyed Goat Viewmodel (uses the actual bored-eyed goat SVG sprites!)
	_carried_goat_viewmodel = Node3D.new()
	_carried_goat_viewmodel.position = Vector3(-0.24, -0.08, -0.42)
	_carried_goat_viewmodel.visible = false
	_hand_root.add_child(_carried_goat_viewmodel)
	for hand_x: float in [-0.16, 0.16]:
		var hold_glove := _make_sphere(0.052, glove_mat)
		hold_glove.position = Vector3(hand_x, -0.04, 0.04)
		_carried_goat_viewmodel.add_child(hold_glove)
	var carried_parts: Dictionary = GoatCoats.ALL["saanen"]
	var cg_body := _make_goat_sprite_3d(carried_parts["body"], Vector2(-100, -158), 0.0022)
	cg_body.position = Vector3(0.0, 0.0, 0.0)
	_carried_goat_viewmodel.add_child(cg_body)
	var cg_head := _make_goat_sprite_3d(carried_parts["head"], Vector2(-144, -94), 0.0022)
	cg_head.position = Vector3(44.0 * 0.0022, 64.0 * 0.0022, 0.015)
	_carried_goat_viewmodel.add_child(cg_head)
	var cg_jaw := _make_goat_sprite_3d(carried_parts["jaw"], Vector2(-144, -94), 0.0022)
	cg_jaw.position = Vector3(0.0, 0.0, 0.006)
	cg_head.add_child(cg_jaw)

	# 2.5. Carried Spilled Blarf Clump Viewmodel (held in both hands when scooping up spilled conveyor blarf!)
	_carried_blarf_viewmodel = Node3D.new()
	_carried_blarf_viewmodel.position = Vector3(-0.22, -0.06, -0.38)
	_carried_blarf_viewmodel.visible = false
	_hand_root.add_child(_carried_blarf_viewmodel)
	for b_hand_x: float in [-0.14, 0.14]:
		var b_glove := _make_sphere(0.052, glove_mat)
		b_glove.position = Vector3(b_hand_x, -0.05, 0.04)
		_carried_blarf_viewmodel.add_child(b_glove)
	var held_blarf_clump := _make_raw_cud_blob_3d()
	held_blarf_clump.scale = Vector3.ONE * 0.62
	_carried_blarf_viewmodel.add_child(held_blarf_clump)

	# 2.6. Carried Packed Blarf Box Viewmodel (held in both hands when carrying box/bottles to the Pickup Truck!)
	_carried_box_viewmodel = Node3D.new()
	_carried_box_viewmodel.position = Vector3(-0.22, -0.07, -0.40)
	_carried_box_viewmodel.visible = false
	_hand_root.add_child(_carried_box_viewmodel)
	for bx_hand_x: float in [-0.16, 0.16]:
		var bx_glove := _make_sphere(0.052, glove_mat)
		bx_glove.position = Vector3(bx_hand_x, -0.05, 0.04)
		_carried_box_viewmodel.add_child(bx_glove)
	var held_crate := _make_box(Vector3(0.28, 0.20, 0.24), _mat_vm(Color(0.74, 0.56, 0.34), 0.78))
	_carried_box_viewmodel.add_child(held_crate)
	var held_lid := _make_box(Vector3(0.30, 0.035, 0.26), _mat_vm(Color(0.82, 0.65, 0.42), 0.75))
	held_lid.position = Vector3(0.0, 0.11, 0.0)
	_carried_box_viewmodel.add_child(held_lid)
	var held_seal := _make_box(Vector3(0.14, 0.04, 0.14), _mat_vm(Color(0.42, 0.74, 0.22), 0.38))
	held_seal.position = Vector3(0.0, 0.125, 0.0)
	_carried_box_viewmodel.add_child(held_seal)

	# 3. [2] Brass Cud Vacuum & Leaf-Blower Viewmodel
	_vacuum_node = Node3D.new()
	_vacuum_node.visible = false
	_hand_root.add_child(_vacuum_node)
	var vac_body := _make_cyl(0.068, 0.078, 0.36, _mat_vm(Color(0.76, 0.48, 0.30), 0.45))
	vac_body.rotation_degrees = Vector3(82.0, -10.0, 0.0)
	vac_body.position = Vector3(-0.04, 0.04, -0.10)
	_vacuum_node.add_child(vac_body)
	var vac_nozzle := _make_cyl(0.105, 0.062, 0.16, _mat_vm(Color(0.86, 0.70, 0.34), 0.35))
	vac_nozzle.rotation_degrees = Vector3(82.0, -10.0, 0.0)
	vac_nozzle.position = Vector3(-0.07, 0.07, -0.32)
	_vacuum_node.add_child(vac_nozzle)
	_vacuum_fan = _make_box(Vector3(0.14, 0.025, 0.025), _mat_vm(Color(0.92, 0.84, 0.55), 0.3))
	_vacuum_fan.position = Vector3(-0.07, 0.07, -0.34)
	_vacuum_node.add_child(_vacuum_fan)
	var vac_jar := _make_sphere(0.065, _mat_vm(Color(0.52, 0.74, 0.38), 0.4))
	vac_jar.position = Vector3(-0.02, 0.12, -0.08)
	_vacuum_node.add_child(vac_jar)
	var vac_glove := _make_sphere(0.056, glove_mat)
	vac_glove.position = Vector3(0.0, -0.05, -0.02)
	_vacuum_node.add_child(vac_glove)

	# 4. [3] Golden Espresso Sprinkler Can Viewmodel
	_espresso_node = Node3D.new()
	_espresso_node.visible = false
	_hand_root.add_child(_espresso_node)
	var can_pot := _make_cyl(0.075, 0.092, 0.22, _mat_vm(Color(0.88, 0.72, 0.30), 0.32))
	can_pot.position = Vector3(-0.05, 0.02, -0.12)
	_espresso_node.add_child(can_pot)
	var can_spout := _make_cyl(0.020, 0.032, 0.24, _mat_vm(Color(0.84, 0.66, 0.28), 0.35))
	can_spout.rotation_degrees = Vector3(52.0, -12.0, 0.0)
	can_spout.position = Vector3(-0.08, 0.08, -0.26)
	_espresso_node.add_child(can_spout)
	var can_rose := _make_sphere(0.045, _mat_vm(Color(0.96, 0.82, 0.42), 0.28))
	can_rose.scale = Vector3(1.1, 0.7, 1.1)
	can_rose.position = Vector3(-0.10, 0.14, -0.36)
	_espresso_node.add_child(can_rose)
	var can_glove := _make_sphere(0.056, glove_mat)
	can_glove.position = Vector3(0.0, -0.04, -0.02)
	_espresso_node.add_child(can_glove)

	# 5. Physical Open Leather-Bound Farm Journal Book Viewmodel (raised when Tab / J / B opens the Journal!)
	_journal_book_viewmodel = Node3D.new()
	_journal_book_viewmodel.position = Vector3(-0.45, 0.10, -0.05)
	_journal_book_viewmodel.rotation_degrees = Vector3(22.0, 0.0, 0.0)
	_journal_book_viewmodel.visible = false
	_hand_root.add_child(_journal_book_viewmodel)
	_journal_cover_l = _make_box(Vector3(0.24, 0.30, 0.022), _mat_vm(Color(0.42, 0.25, 0.14)))
	_journal_cover_l.position = Vector3(-0.11, 0.0, 0.0)
	_journal_cover_l.rotation_degrees = Vector3(0.0, 14.0, 0.0)
	_journal_book_viewmodel.add_child(_journal_cover_l)
	_journal_cover_r = _make_box(Vector3(0.24, 0.30, 0.022), _mat_vm(Color(0.42, 0.25, 0.14)))
	_journal_cover_r.position = Vector3(0.11, 0.0, 0.0)
	_journal_cover_r.rotation_degrees = Vector3(0.0, -14.0, 0.0)
	_journal_book_viewmodel.add_child(_journal_cover_r)
	_journal_page_l = _make_box(Vector3(0.21, 0.27, 0.018), _mat_vm(Color(0.96, 0.92, 0.82)))
	_journal_page_l.position = Vector3(-0.105, 0.0, 0.014)
	_journal_page_l.rotation_degrees = Vector3(0.0, 14.0, 0.0)
	_journal_book_viewmodel.add_child(_journal_page_l)
	_journal_page_r = _make_box(Vector3(0.21, 0.27, 0.018), _mat_vm(Color(0.96, 0.92, 0.82)))
	_journal_page_r.position = Vector3(0.105, 0.0, 0.014)
	_journal_page_r.rotation_degrees = Vector3(0.0, -14.0, 0.0)
	_journal_book_viewmodel.add_child(_journal_page_r)

	# 5.5. Physical Rugged Field Survey Tablet Viewmodel (held in right hand when selected on scroll wheel)
	_tablet_hand_viewmodel = Node3D.new()
	_tablet_hand_viewmodel.position = Vector3(-0.04, -0.02, -0.04)
	_tablet_hand_viewmodel.rotation_degrees = Vector3(-24.0, -18.0, 8.0)
	_tablet_hand_viewmodel.visible = false
	_hand_root.add_child(_tablet_hand_viewmodel)
	var tab_body := _make_box(Vector3(0.24, 0.30, 0.024), _mat_vm(Color(0.20, 0.23, 0.21)))
	_tablet_hand_viewmodel.add_child(tab_body)
	var tab_bezel := _make_box(Vector3(0.26, 0.32, 0.016), _mat_vm(Color(0.68, 0.52, 0.24)))
	tab_bezel.position = Vector3(0.0, 0.0, -0.004)
	_tablet_hand_viewmodel.add_child(tab_bezel)
	var tab_screen := _make_box(Vector3(0.20, 0.25, 0.006), _mat_vm(Color(0.32, 0.62, 0.36)))
	tab_screen.position = Vector3(0.0, 0.0, 0.013)
	_tablet_hand_viewmodel.add_child(tab_screen)
	var tab_glove := _make_box(Vector3(0.09, 0.10, 0.07), _mat_vm(Color(0.92, 0.72, 0.22)))
	tab_glove.position = Vector3(0.11, -0.10, -0.02)
	_tablet_hand_viewmodel.add_child(tab_glove)

	# 6. Crescent Sickle Swipe Trail Ribbon (flashes across the view when swinging the sickle!)
	var slash_st := SurfaceTool.new()
	slash_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slash_segs: int = 18
	for s_i in slash_segs:
		var u0: float = float(s_i) / float(slash_segs)
		var u1: float = float(s_i + 1) / float(slash_segs)
		var a0: float = lerpf(-0.95, 1.05, u0)
		var a1: float = lerpf(-0.95, 1.05, u1)
		var w0: float = sin(u0 * PI) * 0.085
		var w1: float = sin(u1 * PI) * 0.085
		var r_mid: float = 0.62
		var p_in0 := Vector3(sin(a0) * (r_mid - w0), -0.18 + cos(a0) * 0.08, -cos(a0) * (r_mid - w0))
		var p_out0 := Vector3(sin(a0) * (r_mid + w0), -0.18 + cos(a0) * 0.08, -cos(a0) * (r_mid + w0))
		var p_in1 := Vector3(sin(a1) * (r_mid - w1), -0.18 + cos(a1) * 0.08, -cos(a1) * (r_mid - w1))
		var p_out1 := Vector3(sin(a1) * (r_mid + w1), -0.18 + cos(a1) * 0.08, -cos(a1) * (r_mid + w1))
		slash_st.set_normal(Vector3(0.0, 1.0, 0.0))
		slash_st.add_vertex(p_in0)
		slash_st.add_vertex(p_out0)
		slash_st.add_vertex(p_out1)
		slash_st.add_vertex(p_in0)
		slash_st.add_vertex(p_out1)
		slash_st.add_vertex(p_in1)
	_sickle_slash_trail = MeshInstance3D.new()
	_sickle_slash_trail.mesh = slash_st.commit()
	var slash_mat := StandardMaterial3D.new()
	slash_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	slash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	slash_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	slash_mat.albedo_color = Color(1.0, 0.96, 0.78, 0.0)
	_sickle_slash_trail.material_override = slash_mat
	_sickle_slash_trail.visible = false
	_camera.add_child(_sickle_slash_trail)
	_disable_shadows_recursive(_hand_root)
	_sickle_slash_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _disable_shadows_recursive(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch: Node in n.get_children():
		_disable_shadows_recursive(ch)


func _build_farmer_shadow_body_3d() -> void:
	_farmer_shadow_body = Node3D.new()
	_root_3d.add_child(_farmer_shadow_body)
	var sh_mat: ShaderMaterial = _mat(Color(0.28, 0.40, 0.56))
	var torso := _make_box(Vector3(0.56, 0.72, 0.34), sh_mat)
	torso.position = Vector3(0.0, 1.12, 0.0)
	_farmer_shadow_body.add_child(torso)
	var head := _make_sphere(0.20, sh_mat)
	head.position = Vector3(0.0, 1.66, 0.0)
	_farmer_shadow_body.add_child(head)
	var hat_brim := _make_cyl(0.42, 0.46, 0.05, sh_mat)
	hat_brim.position = Vector3(0.0, 1.82, 0.0)
	_farmer_shadow_body.add_child(hat_brim)
	var hat_crown := _make_cyl(0.20, 0.24, 0.20, _mat(Color(0.86, 0.72, 0.38)))
	hat_crown.position = Vector3(0.0, 1.94, 0.0)
	_farmer_shadow_body.add_child(hat_crown)
	_relax_wheat_stalk = Node3D.new()
	_relax_wheat_stalk.position = Vector3(0.05, 1.60, -0.18)
	_relax_wheat_stalk.rotation_degrees = Vector3(14.0, 18.0, -10.0)
	_relax_wheat_stalk.visible = false
	_farmer_shadow_body.add_child(_relax_wheat_stalk)
	var wheat_stem := _make_cyl(0.012, 0.014, 0.34, _mat(Color(0.92, 0.78, 0.28)))
	wheat_stem.rotation_degrees = Vector3(78.0, 0.0, 0.0)
	wheat_stem.position = Vector3(0.0, -0.02, -0.15)
	_relax_wheat_stalk.add_child(wheat_stem)
	var wheat_head := _make_cyl(0.026, 0.012, 0.11, _mat(Color(0.98, 0.86, 0.34)))
	wheat_head.rotation_degrees = Vector3(78.0, 0.0, 0.0)
	wheat_head.position = Vector3(0.0, -0.05, -0.32)
	_relax_wheat_stalk.add_child(wheat_head)
	for arm_x: float in [-0.36, 0.36]:
		var arm := _make_cyl(0.09, 0.08, 0.64, sh_mat)
		arm.position = Vector3(arm_x, 1.12, -0.06)
		arm.rotation_degrees = Vector3(16.0, 0.0, 0.0)
		_farmer_shadow_body.add_child(arm)
	_farmer_shadow_legs.clear()
	for leg_x: float in [-0.15, 0.15]:
		var leg_piv := Node3D.new()
		leg_piv.position = Vector3(leg_x, 0.78, 0.0)
		_farmer_shadow_body.add_child(leg_piv)
		var leg := _make_cyl(0.11, 0.09, 0.76, sh_mat)
		leg.position = Vector3(0.0, -0.38, 0.0)
		leg_piv.add_child(leg)
		_farmer_shadow_legs.append(leg_piv)
	_set_shadows_only_recursive(_farmer_shadow_body)


func _set_shadows_only_recursive(n: Node, shadow_mode: int = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = shadow_mode
	for ch: Node in n.get_children():
		_set_shadows_only_recursive(ch, shadow_mode)


func _build_2d_overlay() -> void:
	_overlay_root = Control.new()
	_overlay_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_root)

	# Center Crosshair
	_crosshair = Control.new()
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.draw.connect(_draw_crosshair)
	_overlay_root.add_child(_crosshair)

	# Context Target Prompt Pill below crosshair
	_prompt_panel = PanelContainer.new()
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p_box := StyleBoxFlat.new()
	p_box.bg_color = Color(0.14, 0.18, 0.13, 0.86)
	p_box.border_color = Color(0.86, 0.72, 0.38, 0.92)
	p_box.set_border_width_all(1)
	p_box.set_corner_radius_all(6)
	p_box.content_margin_left = 8
	p_box.content_margin_right = 8
	p_box.content_margin_top = 4
	p_box.content_margin_bottom = 4
	_prompt_panel.add_theme_stylebox_override("panel", p_box)
	var prompt_hb := HBoxContainer.new()
	prompt_hb.add_theme_constant_override("separation", 6)
	_prompt_panel.add_child(prompt_hb)
	_prompt_stomach_icon = UiStyle.StomachIcon.new()
	_prompt_stomach_icon.custom_minimum_size = Vector2(20.0, 22.0)
	_prompt_stomach_icon.visible = false
	prompt_hb.add_child(_prompt_stomach_icon)
	_prompt_label = Label.new()
	_prompt_label.add_theme_font_override("font", UiStyle.BOLD_FONT)
	_prompt_label.add_theme_font_size_override("font_size", 12)
	_prompt_label.add_theme_color_override("font_color", Color(0.97, 0.94, 0.84))
	prompt_hb.add_child(_prompt_label)
	_prompt_panel.visible = false
	_overlay_root.add_child(_prompt_panel)

	# Bottom-Center Carrying Status Pill
	_carry_panel = PanelContainer.new()
	_carry_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c_box := StyleBoxFlat.new()
	c_box.bg_color = Color(0.11, 0.14, 0.10, 0.90)
	c_box.border_color = Color(0.45, 0.92, 0.64, 0.94)
	c_box.set_border_width_all(2)
	c_box.set_corner_radius_all(8)
	c_box.content_margin_left = 14
	c_box.content_margin_right = 14
	c_box.content_margin_top = 6
	c_box.content_margin_bottom = 6
	_carry_panel.add_theme_stylebox_override("panel", c_box)
	_carry_label = Label.new()
	_carry_label.add_theme_font_override("font", UiStyle.BOLD_FONT)
	_carry_label.add_theme_font_size_override("font_size", 13)
	_carry_label.add_theme_color_override("font_color", Color(0.94, 0.98, 0.90))
	_carry_panel.add_child(_carry_label)
	_carry_panel.visible = false
	_overlay_root.add_child(_carry_panel)

	# Physical Rugged Field Survey Tablet held up in front of the 3D pasture when viewing the 2D Map!
	_tablet_frame = FieldTabletFrame.new(
		toggle_3d_mode,
		switch_from_tablet_to_journal,
		_on_tablet_place_conveyor,
		_on_tablet_cycle_place,
		_on_tablet_load_truck
	)
	_tablet_frame.main_ref = main
	_tablet_frame.position = Vector2(98.0, 82.0)
	_tablet_frame.visible = false
	_overlay_root.add_child(_tablet_frame)

	# Bottom-Left Quick-Hire Goat & 2D Map Tablet Buttons (kept hidden in FPS mode for a clean HUD)
	_controls_panel = PanelContainer.new()
	_controls_panel.visible = false
	_controls_panel.position = Vector2(14.0, 668.0)
	_controls_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controls_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	_controls_panel.add_child(hbox)

	_hire_goat_btn = Button.new()
	_hire_goat_btn.focus_mode = Control.FOCUS_NONE
	_hire_goat_btn.add_theme_font_override("font", UiStyle.BOLD_FONT)
	_hire_goat_btn.add_theme_font_size_override("font_size", 13)
	var btn_box := StyleBoxFlat.new()
	btn_box.bg_color = Color(0.84, 0.68, 0.32)
	btn_box.border_color = Color(0.21, 0.16, 0.12)
	btn_box.set_border_width_all(2)
	btn_box.set_corner_radius_all(8)
	btn_box.content_margin_left = 10
	btn_box.content_margin_right = 10
	btn_box.content_margin_top = 4
	btn_box.content_margin_bottom = 4
	_hire_goat_btn.add_theme_stylebox_override("normal", btn_box)
	_hire_goat_btn.add_theme_stylebox_override("hover", btn_box)
	_hire_goat_btn.add_theme_stylebox_override("pressed", btn_box)
	_hire_goat_btn.add_theme_color_override("font_color", Color(0.18, 0.14, 0.10))
	_hire_goat_btn.pressed.connect(_try_hire_or_upgrade_goat)
	hbox.add_child(_hire_goat_btn)

	_view_toggle_btn = Button.new()
	_view_toggle_btn.focus_mode = Control.FOCUS_NONE
	_view_toggle_btn.text = "Field Map [M]"
	_view_toggle_btn.add_theme_font_override("font", UiStyle.BOLD_FONT)
	_view_toggle_btn.add_theme_font_size_override("font_size", 12)
	var v_box := StyleBoxFlat.new()
	v_box.bg_color = Color(0.34, 0.48, 0.36)
	v_box.border_color = Color(0.21, 0.16, 0.12)
	v_box.set_border_width_all(2)
	v_box.set_corner_radius_all(8)
	v_box.content_margin_left = 10
	v_box.content_margin_right = 10
	v_box.content_margin_top = 4
	v_box.content_margin_bottom = 4
	_view_toggle_btn.add_theme_stylebox_override("normal", v_box)
	_view_toggle_btn.add_theme_stylebox_override("hover", v_box)
	_view_toggle_btn.add_theme_stylebox_override("pressed", v_box)
	_view_toggle_btn.add_theme_color_override("font_color", Color(0.95, 0.91, 0.81))
	_view_toggle_btn.pressed.connect(toggle_3d_mode)
	hbox.add_child(_view_toggle_btn)

	_relax_btn = Button.new()
	_relax_btn.focus_mode = Control.FOCUS_NONE
	_relax_btn.text = "Relax [V]"
	_relax_btn.add_theme_font_override("font", UiStyle.BOLD_FONT)
	_relax_btn.add_theme_font_size_override("font_size", 12)
	_relax_btn.add_theme_stylebox_override("normal", v_box)
	_relax_btn.add_theme_stylebox_override("hover", v_box)
	_relax_btn.add_theme_stylebox_override("pressed", v_box)
	_relax_btn.add_theme_color_override("font_color", Color(0.95, 0.91, 0.81))
	_relax_btn.pressed.connect(_toggle_relax_mode)
	hbox.add_child(_relax_btn)

	_overlay_root.add_child(_controls_panel)
	_build_inspect_panel()
	_build_mail_panel()
	_build_special_toast()
	_tablet_hand_cursor = TabletGlovedHandCursor.new()
	_overlay_root.add_child(_tablet_hand_cursor)
	_build_intro_screen()


func _build_inspect_panel() -> void:
	_inspect_panel = PanelContainer.new()
	_inspect_panel.visible = false
	_inspect_panel.custom_minimum_size = Vector2(520.0, 0.0)
	var card_box := StyleBoxFlat.new()
	card_box.bg_color = Color(0.15, 0.20, 0.14, 0.96)
	card_box.border_color = Color(0.90, 0.74, 0.36, 0.98)
	card_box.set_border_width_all(3)
	card_box.set_corner_radius_all(14)
	card_box.shadow_color = Color(0.0, 0.0, 0.0, 0.48)
	card_box.shadow_size = 14
	card_box.content_margin_left = 22
	card_box.content_margin_right = 22
	card_box.content_margin_top = 18
	card_box.content_margin_bottom = 18
	_inspect_panel.add_theme_stylebox_override("panel", card_box)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	_inspect_panel.add_child(vbox)

	var header_hb := HBoxContainer.new()
	vbox.add_child(header_hb)
	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", 2)
	header_hb.add_child(title_vb)

	_inspect_title_lbl = Label.new()
	_inspect_title_lbl.add_theme_font_override("font", UiStyle.BOLD_FONT)
	_inspect_title_lbl.add_theme_font_size_override("font_size", 21)
	_inspect_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.50))
	title_vb.add_child(_inspect_title_lbl)

	_inspect_sub_lbl = Label.new()
	_inspect_sub_lbl.add_theme_font_override("font", UiStyle.BOLD_FONT)
	_inspect_sub_lbl.add_theme_font_size_override("font_size", 13)
	_inspect_sub_lbl.add_theme_color_override("font_color", Color(0.68, 0.92, 0.74))
	title_vb.add_child(_inspect_sub_lbl)

	var close_x_btn := _make_inspect_action_btn("Close [Esc]", Color(0.32, 0.26, 0.22), Color(0.96, 0.92, 0.84))
	close_x_btn.pressed.connect(close_inspect_panel)
	header_hb.add_child(close_x_btn)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0.0, 2.0)
	div.color = Color(0.86, 0.72, 0.36, 0.45)
	vbox.add_child(div)

	_inspect_desc_lbl = Label.new()
	_inspect_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_desc_lbl.custom_minimum_size = Vector2(470.0, 0.0)
	_inspect_desc_lbl.add_theme_font_size_override("font_size", 13)
	_inspect_desc_lbl.add_theme_color_override("font_color", Color(0.86, 0.88, 0.80))
	vbox.add_child(_inspect_desc_lbl)

	# Visual Pipeline Flow Strip (Input -> [STATION] -> Output)
	var flow_box := PanelContainer.new()
	flow_box.name = "FlowBox"
	var flow_sb := StyleBoxFlat.new()
	flow_sb.bg_color = Color(0.10, 0.14, 0.12, 0.92)
	flow_sb.border_color = Color(0.36, 0.56, 0.42, 0.75)
	flow_sb.set_border_width_all(1)
	flow_sb.set_corner_radius_all(8)
	flow_sb.content_margin_left = 12
	flow_sb.content_margin_right = 12
	flow_sb.content_margin_top = 6
	flow_sb.content_margin_bottom = 6
	flow_box.add_theme_stylebox_override("panel", flow_sb)
	var flow_lbl := Label.new()
	flow_lbl.name = "FlowLbl"
	flow_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	flow_lbl.add_theme_font_override("font", UiStyle.BOLD_FONT)
	flow_lbl.add_theme_font_size_override("font_size", 13)
	flow_lbl.add_theme_color_override("font_color", Color(0.98, 0.90, 0.48))
	flow_box.add_child(flow_lbl)
	vbox.add_child(flow_box)

	# 3-Light CNC Traffic-Light Mast + Live Status Line
	_inspect_cnc_box = PanelContainer.new()
	_inspect_cnc_box.visible = false
	var cnc_style := StyleBoxFlat.new()
	cnc_style.bg_color = Color(0.09, 0.12, 0.10, 0.96)
	cnc_style.border_color = Color(0.32, 0.92, 0.46, 0.85)
	cnc_style.set_border_width_all(2)
	cnc_style.set_corner_radius_all(8)
	cnc_style.content_margin_left = 12
	cnc_style.content_margin_right = 12
	cnc_style.content_margin_top = 8
	cnc_style.content_margin_bottom = 8
	_inspect_cnc_box.add_theme_stylebox_override("panel", cnc_style)
	var cnc_hb := HBoxContainer.new()
	cnc_hb.add_theme_constant_override("separation", 12)
	_inspect_cnc_box.add_child(cnc_hb)

	var mast_housing := PanelContainer.new()
	var mh_sb := StyleBoxFlat.new()
	mh_sb.bg_color = Color(0.14, 0.15, 0.16)
	mh_sb.border_color = Color(0.36, 0.38, 0.40)
	mh_sb.set_border_width_all(1)
	mh_sb.set_corner_radius_all(6)
	mh_sb.content_margin_left = 4
	mh_sb.content_margin_right = 4
	mh_sb.content_margin_top = 4
	mh_sb.content_margin_bottom = 4
	mast_housing.add_theme_stylebox_override("panel", mh_sb)
	mast_housing.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var mast_vb := VBoxContainer.new()
	mast_vb.name = "MastLights"
	mast_vb.add_theme_constant_override("separation", 3)
	for b_name: String in ["RedBulb", "YelBulb", "GrnBulb"]:
		var bulb := Panel.new()
		bulb.name = b_name
		bulb.custom_minimum_size = Vector2(13.0, 13.0)
		var b_sb := StyleBoxFlat.new()
		b_sb.bg_color = Color(0.2, 0.2, 0.2)
		b_sb.set_corner_radius_all(7)
		bulb.add_theme_stylebox_override("panel", b_sb)
		mast_vb.add_child(bulb)
	mast_housing.add_child(mast_vb)
	cnc_hb.add_child(mast_housing)

	_inspect_cnc_dot = Panel.new()
	_inspect_cnc_dot.visible = false
	var dot_sb := StyleBoxFlat.new()
	dot_sb.bg_color = Color(0.28, 0.96, 0.46)
	dot_sb.set_corner_radius_all(9)
	_inspect_cnc_dot.add_theme_stylebox_override("panel", dot_sb)
	cnc_hb.add_child(_inspect_cnc_dot)

	_inspect_cnc_lbl = Label.new()
	_inspect_cnc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_inspect_cnc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_cnc_lbl.add_theme_font_override("font", UiStyle.BOLD_FONT)
	_inspect_cnc_lbl.add_theme_font_size_override("font_size", 13)
	_inspect_cnc_lbl.add_theme_color_override("font_color", Color(0.96, 0.96, 0.90))
	cnc_hb.add_child(_inspect_cnc_lbl)
	vbox.add_child(_inspect_cnc_box)

	# Visual Fill / Progress Meter + Short Metric Chips
	var meter_vb := VBoxContainer.new()
	meter_vb.name = "MeterBox"
	meter_vb.add_theme_constant_override("separation", 4)
	var meter_bar := ProgressBar.new()
	meter_bar.name = "MeterBar"
	meter_bar.custom_minimum_size = Vector2(0.0, 14.0)
	meter_bar.show_percentage = false
	meter_bar.max_value = 100.0
	var mb_bg := StyleBoxFlat.new()
	mb_bg.bg_color = Color(0.08, 0.11, 0.08, 0.95)
	mb_bg.set_corner_radius_all(6)
	var mb_fill := StyleBoxFlat.new()
	mb_fill.bg_color = Color(0.42, 0.86, 0.34, 0.96)
	mb_fill.set_corner_radius_all(6)
	meter_bar.add_theme_stylebox_override("background", mb_bg)
	meter_bar.add_theme_stylebox_override("fill", mb_fill)
	meter_vb.add_child(meter_bar)

	_inspect_stats_lbl = Label.new()
	_inspect_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_inspect_stats_lbl.add_theme_font_override("font", UiStyle.BOLD_FONT)
	_inspect_stats_lbl.add_theme_font_size_override("font_size", 13)
	_inspect_stats_lbl.add_theme_color_override("font_color", Color(0.84, 0.98, 0.74))
	meter_vb.add_child(_inspect_stats_lbl)
	vbox.add_child(meter_vb)

	var actions_hb := HBoxContainer.new()
	actions_hb.add_theme_constant_override("separation", 8)
	vbox.add_child(actions_hb)

	_inspect_upgrade_btn = _make_inspect_action_btn("Upgrade", Color(0.28, 0.56, 0.34), Color(0.98, 0.96, 0.88))
	_inspect_upgrade_btn.pressed.connect(_on_inspect_upgrade_pressed)
	actions_hb.add_child(_inspect_upgrade_btn)

	_inspect_move_btn = _make_inspect_action_btn("Move [G]", Color(0.82, 0.66, 0.30), Color(0.18, 0.14, 0.08))
	_inspect_move_btn.pressed.connect(_on_inspect_move_pressed)
	actions_hb.add_child(_inspect_move_btn)

	_inspect_dismantle_btn = _make_inspect_action_btn("Dismantle [X]", Color(0.72, 0.28, 0.24), Color(0.98, 0.94, 0.90))
	_inspect_dismantle_btn.pressed.connect(_on_inspect_dismantle_pressed)
	actions_hb.add_child(_inspect_dismantle_btn)

	_overlay_root.add_child(_inspect_panel)


func _build_mail_panel() -> void:
	_mail_panel = PanelContainer.new()
	_mail_panel.visible = false
	_mail_panel.custom_minimum_size = Vector2(540.0, 0.0)
	_mail_panel.set_anchors_preset(Control.PRESET_CENTER)
	var card_box := StyleBoxFlat.new()
	card_box.bg_color = Color(0.96, 0.92, 0.82, 0.98)
	card_box.border_color = Color(0.45, 0.31, 0.18)
	card_box.set_border_width_all(3)
	card_box.set_corner_radius_all(14)
	card_box.content_margin_left = 22
	card_box.content_margin_right = 22
	card_box.content_margin_top = 18
	card_box.content_margin_bottom = 18
	_mail_panel.add_theme_stylebox_override("panel", card_box)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_mail_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)

	var title_lbl := Label.new()
	title_lbl.text = "FARM MAILBOX DELIVERY"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_override("font", UiStyle.BOLD_FONT)
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color(0.32, 0.20, 0.10))
	hdr.add_child(title_lbl)

	var close_btn := _make_inspect_action_btn("Close [Esc]", Color(0.68, 0.30, 0.24), Color(0.99, 0.96, 0.90))
	close_btn.pressed.connect(close_mail_panel)
	hdr.add_child(close_btn)

	_mail_sender_lbl = Label.new()
	_mail_sender_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mail_sender_lbl.add_theme_font_override("font", UiStyle.BOLD_FONT)
	_mail_sender_lbl.add_theme_font_size_override("font_size", 14)
	_mail_sender_lbl.add_theme_color_override("font_color", Color(0.42, 0.28, 0.14))
	vbox.add_child(_mail_sender_lbl)

	var paper_box := PanelContainer.new()
	var pb_style := StyleBoxFlat.new()
	pb_style.bg_color = Color(0.99, 0.97, 0.91)
	pb_style.border_color = Color(0.76, 0.66, 0.50)
	pb_style.set_border_width_all(2)
	pb_style.set_corner_radius_all(8)
	pb_style.content_margin_left = 14
	pb_style.content_margin_right = 14
	pb_style.content_margin_top = 12
	pb_style.content_margin_bottom = 12
	paper_box.add_theme_stylebox_override("panel", pb_style)
	vbox.add_child(paper_box)

	_mail_body_lbl = Label.new()
	_mail_body_lbl.custom_minimum_size = Vector2(460.0, 0.0)
	_mail_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mail_body_lbl.add_theme_font_override("font", UiStyle.BOLD_FONT)
	_mail_body_lbl.add_theme_font_size_override("font_size", 15)
	_mail_body_lbl.add_theme_color_override("font_color", Color(0.20, 0.16, 0.12))
	paper_box.add_child(_mail_body_lbl)

	_mail_reward_lbl = Label.new()
	_mail_reward_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mail_reward_lbl.add_theme_font_override("font", UiStyle.BOLD_FONT)
	_mail_reward_lbl.add_theme_font_size_override("font_size", 14)
	_mail_reward_lbl.add_theme_color_override("font_color", Color(0.18, 0.48, 0.22))
	vbox.add_child(_mail_reward_lbl)

	_overlay_root.add_child(_mail_panel)


func _show_mail_modal(sender: String, body: String, reward_txt: String) -> void:
	if _mail_panel == null:
		return
	_mail_sender_lbl.text = "From: %s" % sender
	_mail_body_lbl.text = body
	_mail_reward_lbl.text = reward_txt
	_mail_panel.visible = true
	_mail_panel.reset_size()
	var vp_sz: Vector2 = _overlay_root.size if _overlay_root != null else get_viewport().get_visible_rect().size
	_mail_panel.position = (vp_sz - _mail_panel.size) * 0.5
	_set_mouse_captured(false)


func close_mail_panel() -> void:
	if _mail_panel != null:
		_mail_panel.visible = false


func _build_special_toast() -> void:
	_special_toast_panel = PanelContainer.new()
	_special_toast_panel.visible = false
	_special_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t_box := StyleBoxFlat.new()
	t_box.bg_color = Color(0.14, 0.20, 0.12, 0.92)
	t_box.border_color = Color(0.95, 0.82, 0.30)
	t_box.set_border_width_all(3)
	t_box.set_corner_radius_all(12)
	t_box.content_margin_left = 18
	t_box.content_margin_right = 18
	t_box.content_margin_top = 8
	t_box.content_margin_bottom = 8
	_special_toast_panel.add_theme_stylebox_override("panel", t_box)

	_special_toast_lbl = Label.new()
	_special_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_special_toast_lbl.add_theme_font_override("font", UiStyle.BOLD_FONT)
	_special_toast_lbl.add_theme_font_size_override("font_size", 16)
	_special_toast_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.48))
	_special_toast_panel.add_child(_special_toast_lbl)
	_overlay_root.add_child(_special_toast_panel)


func _show_special_toast(msg: String, col: Color) -> void:
	if _special_toast_panel == null or _special_toast_lbl == null:
		return
	_special_toast_lbl.text = msg
	_special_toast_lbl.add_theme_color_override("font_color", col)
	_special_toast_timer = 3.2
	_special_toast_panel.visible = true
	_special_toast_panel.modulate.a = 1.0
	_special_toast_panel.reset_size()
	var vp_sz: Vector2 = _overlay_root.size if _overlay_root != null else get_viewport().get_visible_rect().size
	_special_toast_panel.position = Vector2((vp_sz.x - _special_toast_panel.size.x) * 0.5, 84.0)


func _make_inspect_action_btn(txt: String, bg_col: Color, fg_col: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", UiStyle.BOLD_FONT)
	b.add_theme_font_size_override("font_size", 12)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = Color(0.16, 0.12, 0.08, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	b.add_theme_stylebox_override("normal", sb)
	var sb_h: StyleBoxFlat = sb.duplicate()
	sb_h.bg_color = bg_col.lightened(0.14)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_color_override("font_color", fg_col)
	b.add_theme_color_override("font_hover_color", fg_col)
	b.add_theme_color_override("font_pressed_color", fg_col)
	return b


func _load_splash_texture() -> Texture2D:
	var raw_path: String = ProjectSettings.globalize_path("res://assets/goatscaping_splash.png")
	if FileAccess.file_exists(raw_path):
		var img := Image.load_from_file(raw_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	if ResourceLoader.exists("res://assets/goatscaping_splash.png"):
		var tex: Texture2D = load("res://assets/goatscaping_splash.png")
		if tex != null:
			return tex
	return null


func _build_intro_screen() -> void:
	if DisplayServer.get_name() == "headless" or OS.has_feature("movie") or Game.skip_intro_once:
		Game.skip_intro_once = false
		_intro_active = false
		return
	_intro_active = true
	Sfx.intro_silence_sfx = true
	Sfx.stop_all_sfx()
	Sfx.play_music(0)
	_set_mouse_captured(false)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_intro_load_progress = 0.0
	_intro_layer = CanvasLayer.new()
	_intro_layer.layer = 9
	_intro_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_intro_layer)

	_intro_root = Control.new()
	_intro_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_intro_layer.add_child(_intro_root)

	# Crisp 1:1 Splash Artwork matching boot_splash pixel-for-pixel (zero UV distortion or zoom warping!)
	var splash_tex: Texture2D = _load_splash_texture()
	_intro_art_tex = TextureRect.new()
	_intro_art_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_art_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_intro_art_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_intro_art_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_art_tex.texture = splash_tex
	_intro_root.add_child(_intro_art_tex)

	# Rich Animated 2D Blarf, Trough Splash, Conveyor & Smokestack Overlay Canvas (sandwiched BEHIND the foreground goat layer!)
	_intro_canvas = Control.new()
	_intro_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_intro_canvas.draw.connect(_draw_intro_sparkles)
	_intro_root.add_child(_intro_canvas)

	# Foreground Goat Cutout Layer above _intro_canvas so the blarf stream, mouth spray & grass clippings
	# always start on a layer BEHIND the goats and emerge cleanly from behind the goat's open mouth!
	var fg_goats_tex := TextureRect.new()
	fg_goats_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fg_goats_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fg_goats_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fg_goats_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fg_goats_tex.texture = splash_tex
	var fg_sh := Shader.new()
	fg_sh.code = """
shader_type canvas_item;
void fragment() {
	vec4 col = texture(TEXTURE, UV);
	// Mask in the left/center goats (uv.x: 0.05..0.386, uv.y: 0.44..0.91) and right goat (uv.x: 0.77..0.97, uv.y: 0.60..0.95)
	float left_goats = step(0.05, UV.x) * step(UV.x, 0.386) * step(0.44, UV.y) * step(UV.y, 0.91);
	float right_goat = step(0.77, UV.x) * step(UV.x, 0.97) * step(0.60, UV.y) * step(UV.y, 0.95);
	float in_goat_box = max(left_goats, right_goat);
	// Exclude green grass & green blarf pixels (where green channel dominates red and blue)
	float green_excess = col.g - max(col.r, col.b * 0.95);
	float is_goat_pixel = 1.0 - smoothstep(0.035, 0.085, green_excess);
	COLOR = vec4(col.rgb, col.a * in_goat_box * is_goat_pixel);
}
"""
	var fg_mat := ShaderMaterial.new()
	fg_mat.shader = fg_sh
	fg_goats_tex.material = fg_mat
	_intro_root.add_child(fg_goats_tex)

	_intro_particles.clear()
	# Kind 0: 26 chunky green blarf globules & splatter droplets arcing from goat mouth (466, 454) into trough (612, 574)
	for i in 26:
		_intro_particles.append({
			"u": float(i) / 26.0,
			"speed": randf_range(0.62, 1.05),
			"offset": randf_range(-13.0, 13.0),
			"size": randf_range(5.0, 11.5),
			"phase": randf() * TAU,
			"kind": 0,
		})
	# Kind 1: 16 cartoon-outlined billowing smoke clouds rising from smokestack (998, 248)
	for i in 16:
		_intro_particles.append({
			"u": float(i) / 16.0,
			"speed": randf_range(0.26, 0.42),
			"offset": randf_range(-10.0, 10.0),
			"size": randf_range(10.0, 24.0),
			"phase": randf() * TAU,
			"kind": 1,
		})
	# Kind 2: 14 leaping trough splash droplets & foam bubbles along trough surface (548, 586)..(664, 560)
	for i in 14:
		_intro_particles.append({
			"u": float(i) / 14.0,
			"speed": randf_range(0.85, 1.35),
			"offset": float(i) / 13.0,
			"size": randf_range(3.5, 7.5),
			"phase": randf() * TAU,
			"kind": 2,
		})
	# Kind 3: 10 grazing grass blade clippings around left & right munching white goats
	for i in 10:
		_intro_particles.append({
			"u": float(i) / 10.0,
			"speed": randf_range(0.75, 1.20),
			"offset": -1.0 if (i % 2 == 0) else 1.0,
			"size": randf_range(4.0, 7.0),
			"phase": randf() * TAU,
			"kind": 3,
		})

	# Splash artwork itself now carries the carved "RUMEN FOR IMPROVEMENT" wooden sign.

	# Unified Loading & Title Bar at the bottom of the screen:
	# Starts with an animated green Blarf Loading Meter and seamlessly transitions in-place to the Title Menu buttons!
	var menu_bar := PanelContainer.new()
	menu_bar.custom_minimum_size = Vector2(760.0, 64.0)
	menu_bar.position = Vector2(260.0, 638.0)
	var b_style := StyleBoxFlat.new()
	b_style.bg_color = Color(0.14, 0.19, 0.12, 0.90)
	b_style.border_color = Color(0.92, 0.76, 0.34, 0.96)
	b_style.set_border_width_all(3)
	b_style.set_corner_radius_all(14)
	b_style.shadow_color = Color(0.0, 0.0, 0.0, 0.50)
	b_style.shadow_size = 12
	b_style.content_margin_left = 18
	b_style.content_margin_right = 18
	b_style.content_margin_top = 8
	b_style.content_margin_bottom = 8
	menu_bar.add_theme_stylebox_override("panel", b_style)
	_intro_root.add_child(menu_bar)

	var bar_stack := Control.new()
	bar_stack.custom_minimum_size = Vector2(720.0, 44.0)
	menu_bar.add_child(bar_stack)

	# 1. Animated Loading Meter (shown during initial warm-up on the exact same screen)
	_intro_loading_box = Control.new()
	_intro_loading_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar_stack.add_child(_intro_loading_box)

	var track_bg := ColorRect.new()
	track_bg.color = Color(0.08, 0.11, 0.07, 0.95)
	track_bg.position = Vector2(16.0, 6.0)
	track_bg.size = Vector2(688.0, 32.0)
	_intro_loading_box.add_child(track_bg)

	_intro_loading_fill = ColorRect.new()
	_intro_loading_fill.color = Color(0.52, 0.88, 0.24, 0.96)
	_intro_loading_fill.position = Vector2(18.0, 8.0)
	_intro_loading_fill.size = Vector2(0.0, 28.0)
	_intro_loading_box.add_child(_intro_loading_fill)

	_intro_loading_lbl = Label.new()
	_intro_loading_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_loading_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_intro_loading_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_intro_loading_lbl.add_theme_font_override("font", UiStyle.BOLD_FONT)
	_intro_loading_lbl.add_theme_font_size_override("font_size", 15)
	_intro_loading_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.88))
	_intro_loading_lbl.add_theme_color_override("font_outline_color", Color(0.10, 0.14, 0.08, 0.95))
	_intro_loading_lbl.add_theme_constant_override("outline_size", 4)
	_intro_loading_lbl.text = "Priming Cud Mill & Fluffing Goats... 0%"
	_intro_loading_box.add_child(_intro_loading_lbl)

	# 2. Title Menu Buttons (revealed in-place as soon as the loading bar hits 100%)
	_intro_btn_hb = HBoxContainer.new()
	_intro_btn_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_intro_btn_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	_intro_btn_hb.add_theme_constant_override("separation", 14)
	_intro_btn_hb.visible = false
	bar_stack.add_child(_intro_btn_hb)

	var has_save: bool = FileAccess.file_exists("user://goatscaping_save.dat")
	if has_save:
		var load_btn := _make_intro_menu_btn("Load Game", Color(0.92, 0.74, 0.28), Color(0.16, 0.11, 0.06), 175.0)
		load_btn.pressed.connect(_dismiss_intro_screen)
		_intro_btn_hb.add_child(load_btn)
		_intro_start_btn = load_btn

	var new_btn_col: Color = Color(0.36, 0.62, 0.34) if has_save else Color(0.92, 0.74, 0.28)
	var new_fg_col: Color = Color(0.97, 0.95, 0.88) if has_save else Color(0.16, 0.11, 0.06)
	var start_new_btn := _make_intro_menu_btn("Start New", new_btn_col, new_fg_col, 175.0)
	start_new_btn.pressed.connect(_on_intro_start_new_pressed)
	_intro_btn_hb.add_child(start_new_btn)
	if _intro_start_btn == null:
		_intro_start_btn = start_new_btn

	var settings_btn := _make_intro_menu_btn("Settings", Color(0.28, 0.42, 0.48), Color(0.96, 0.94, 0.86), 155.0)
	settings_btn.pressed.connect(_on_intro_settings_pressed)
	_intro_btn_hb.add_child(settings_btn)

	var exit_btn := _make_intro_menu_btn("Exit", Color(0.68, 0.26, 0.22), Color(0.98, 0.94, 0.90), 135.0)
	exit_btn.pressed.connect(_on_intro_exit_pressed)
	_intro_btn_hb.add_child(exit_btn)


func _make_intro_menu_btn(txt: String, bg_col: Color, fg_col: Color, min_w: float) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(min_w, 44.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.text = txt
	btn.add_theme_font_override("font", UiStyle.BOLD_FONT)
	btn.add_theme_font_size_override("font_size", 16)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = Color(0.20, 0.14, 0.08, 0.95)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	var sb_h: StyleBoxFlat = sb.duplicate()
	sb_h.bg_color = bg_col.lightened(0.14)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_color_override("font_color", fg_col)
	btn.add_theme_color_override("font_hover_color", fg_col)
	btn.add_theme_color_override("font_pressed_color", fg_col)
	btn.pivot_offset = Vector2(min_w * 0.5, 22.0)
	return btn


func _on_intro_start_new_pressed() -> void:
	Sfx.play("fanfare", -6.0, 0.06)
	if main != null:
		var has_save: bool = FileAccess.file_exists("user://goatscaping_save.dat")
		if has_save:
			Game.skip_intro_once = true
			main._reset_progress()
		else:
			_dismiss_intro_screen()


func _on_intro_settings_pressed() -> void:
	Sfx.play("click")
	if main != null and main.ui != null and main.ui._windows != null:
		main.ui._windows.open_book("settings")


func _on_intro_exit_pressed() -> void:
	Sfx.play("click")
	if main != null and main.has_method("quit_game"):
		main.quit_game()
	else:
		get_tree().quit(0)


func _draw_intro_sparkles() -> void:
	if _intro_canvas == null or not _intro_active:
		return
	var start_mouth := Vector2(466.0, 454.0)
	var ctrl_arc := Vector2(556.0, 458.0)
	var end_trough := Vector2(612.0, 574.0)
	var ink_col := Color(0.14, 0.20, 0.08, 0.86)

	# 1. Multi-layered Flowing Green Blarf Stream Ribbons (animated waves right along the splash art's blarf arc)
	for strand_i in 3:
		var s_off: float = float(strand_i - 1) * 5.5
		var pts := PackedVector2Array()
		var segs: int = 20
		for k in range(segs + 1):
			var u_s: float = float(k) / float(segs)
			var q0: Vector2 = start_mouth.lerp(ctrl_arc, u_s)
			var q1: Vector2 = ctrl_arc.lerp(end_trough, u_s)
			var base_p: Vector2 = q0.lerp(q1, u_s)
			var wave: float = sin(u_s * 14.0 - _intro_time * 11.0 + float(strand_i) * 1.7) * (3.5 + u_s * 4.5)
			pts.append(base_p + Vector2(s_off * 0.45, s_off + wave))
		var width_s: float = 9.5 if strand_i == 1 else 6.0
		var col_s: Color = Color(0.56, 0.94, 0.24, 0.78) if strand_i == 1 else Color(0.42, 0.80, 0.18, 0.65)
		_intro_canvas.draw_polyline(pts, ink_col, width_s + 3.0, true)
		_intro_canvas.draw_polyline(pts, col_s, width_s, true)
		if strand_i == 1:
			_intro_canvas.draw_polyline(pts, Color(0.92, 1.0, 0.68, 0.72), 3.2, true)

	# 2. Mouth Spray Burst at the Goat's Open Jaws (466, 454)
	for m_i in 6:
		var m_u: float = fposmod(_intro_time * (2.2 + float(m_i) * 0.31) + float(m_i) * 0.19, 1.0)
		var m_ang: float = -0.35 + float(m_i - 2.5) * 0.22 + sin(_intro_time * 8.0 + float(m_i)) * 0.08
		var m_pos: Vector2 = start_mouth + Vector2(cos(m_ang), sin(m_ang)) * (m_u * 34.0)
		var m_r: float = (1.0 - m_u) * 5.2
		var m_a: float = sin(m_u * PI) * 0.90
		_intro_canvas.draw_circle(m_pos, m_r + 1.4, Color(0.14, 0.22, 0.08, m_a * 0.85))
		_intro_canvas.draw_circle(m_pos, m_r, Color(0.72, 1.0, 0.36, m_a))

	# 3. Animated Conveyor Belt & 3D Isometric Pressed-Cud Cubes riding up into the Baler ((714, 492) -> (844, 460))
	var belt_poly := PackedVector2Array([
		Vector2(710.0, 488.0),
		Vector2(844.0, 455.0),
		Vector2(850.0, 471.0),
		Vector2(716.0, 505.0),
	])
	_intro_canvas.draw_colored_polygon(belt_poly, Color(0.18, 0.22, 0.24, 0.96))
	_intro_canvas.draw_polyline(PackedVector2Array([
		Vector2(710.0, 488.0), Vector2(844.0, 455.0), Vector2(850.0, 471.0), Vector2(716.0, 505.0), Vector2(710.0, 488.0)
	]), ink_col, 2.2, true)
	var conv_a := Vector2(720.0, 494.0)
	var conv_b := Vector2(840.0, 463.0)
	# Animated brass/rubber cleats marching up the belt track
	for cl_i in 7:
		var cl_u: float = fposmod(_intro_time * 0.44 + float(cl_i) / 7.0, 1.0)
		var cl_p: Vector2 = conv_a.lerp(conv_b, cl_u)
		_intro_canvas.draw_line(cl_p + Vector2(-4.0, -5.0), cl_p + Vector2(3.0, 6.0), Color(0.32, 0.37, 0.38, 0.90), 2.4, true)
	# 3 Isometric 3D Pressed-Cud Cubes (top face, front-left face, front-right face, bold ink seams & grass fibers)
	for c_i in 3:
		var c_u: float = fposmod(_intro_time * 0.44 + float(c_i) / 3.0, 1.0)
		var c_pos: Vector2 = conv_a.lerp(conv_b, c_u) + Vector2(0.0, -4.0 - absf(sin(c_u * PI * 5.0)) * 1.6)
		var edge_fade: float = clampf(minf(c_u * 6.5, (1.0 - c_u) * 6.5), 0.0, 1.0)
		var sc: float = (0.88 + 0.14 * sin(c_u * PI)) * (0.65 + 0.35 * edge_fade)
		var p_top_b: Vector2 = c_pos + Vector2(0.0, -14.5) * sc
		var p_top_l: Vector2 = c_pos + Vector2(-13.0, -8.0) * sc
		var p_top_r: Vector2 = c_pos + Vector2(13.0, -8.5) * sc
		var p_mid: Vector2 = c_pos + Vector2(0.0, -1.5) * sc
		var p_bot_l: Vector2 = c_pos + Vector2(-12.5, 6.5) * sc
		var p_bot_r: Vector2 = c_pos + Vector2(12.5, 6.0) * sc
		var p_bot_m: Vector2 = c_pos + Vector2(0.0, 13.0) * sc
		# Drop shadow on the belt
		var sh_poly := PackedVector2Array([
			p_bot_l + Vector2(-2.0, 2.0), p_bot_m + Vector2(0.0, 3.5), p_bot_r + Vector2(3.0, 2.0), p_mid
		])
		_intro_canvas.draw_colored_polygon(sh_poly, Color(0.08, 0.10, 0.08, 0.48 * edge_fade))
		# 3 Shaded 3D Cube Faces (Top bright chartreuse, Left medium olive-lime, Right deep moss)
		var f_top := PackedVector2Array([p_top_b, p_top_r, p_mid, p_top_l])
		var f_left := PackedVector2Array([p_top_l, p_mid, p_bot_m, p_bot_l])
		var f_right := PackedVector2Array([p_mid, p_top_r, p_bot_r, p_bot_m])
		_intro_canvas.draw_colored_polygon(f_top, Color(0.74, 0.96, 0.36, edge_fade))
		_intro_canvas.draw_colored_polygon(f_left, Color(0.50, 0.80, 0.22, edge_fade))
		_intro_canvas.draw_colored_polygon(f_right, Color(0.34, 0.60, 0.15, edge_fade))
		# Compressed fiber specks & golden twine band across the 3D cube
		_intro_canvas.draw_line(p_top_b.lerp(p_top_l, 0.5), p_top_r.lerp(p_mid, 0.5), Color(0.92, 0.78, 0.36, 0.88 * edge_fade), 2.0, true)
		_intro_canvas.draw_line(p_top_l.lerp(p_mid, 0.5), p_bot_l.lerp(p_bot_m, 0.5), Color(0.84, 0.68, 0.28, 0.88 * edge_fade), 2.0, true)
		_intro_canvas.draw_circle(c_pos + Vector2(-4.5, 2.5) * sc, 1.8 * sc, Color(0.26, 0.46, 0.12, 0.85 * edge_fade))
		_intro_canvas.draw_circle(c_pos + Vector2(4.0, -6.5) * sc, 1.6 * sc, Color(0.92, 1.0, 0.64, 0.85 * edge_fade))
		# Bold storybook ink outline & inner 3D Y-edges
		var outer_hex := PackedVector2Array([p_top_b, p_top_r, p_bot_r, p_bot_m, p_bot_l, p_top_l, p_top_b])
		_intro_canvas.draw_polyline(outer_hex, Color(0.12, 0.18, 0.08, 0.96 * edge_fade), 2.4, true)
		_intro_canvas.draw_line(p_top_l, p_mid, Color(0.16, 0.24, 0.10, 0.90 * edge_fade), 1.8, true)
		_intro_canvas.draw_line(p_top_r, p_mid, Color(0.16, 0.24, 0.10, 0.90 * edge_fade), 1.8, true)
		_intro_canvas.draw_line(p_mid, p_bot_m, Color(0.16, 0.24, 0.10, 0.90 * edge_fade), 1.8, true)

	# 4. Pulsing Indicator Lights & Gear Glints on the Brass Baler Machine
	var glow_p: float = 0.55 + 0.45 * sin(_intro_time * 7.5)
	for g_pt: Vector2 in [Vector2(840.0, 355.0), Vector2(858.0, 405.0), Vector2(952.0, 520.0)]:
		_intro_canvas.draw_circle(g_pt, 9.0, Color(0.58, 1.0, 0.32, 0.24 * glow_p))
		_intro_canvas.draw_circle(g_pt, 4.2, Color(0.86, 1.0, 0.62, 0.72 * glow_p))

	# 5. Particles: Blarf Globules (Kind 0), Billowing Smokestack Clouds (Kind 1), Trough Splashes (Kind 2), Grass Clippings (Kind 3)
	for p: Dictionary in _intro_particles:
		var u: float = float(p["u"])
		var sz: float = float(p["size"])
		var off: float = float(p["offset"])
		var ph: float = float(p.get("phase", 0.0))
		var kind: int = int(p["kind"])
		if kind == 0:
			# Chunky cartoon-outlined green blarf globules & splatter drops arcing from mouth into trough
			var q0: Vector2 = start_mouth.lerp(ctrl_arc, u)
			var q1: Vector2 = ctrl_arc.lerp(end_trough, u)
			var wobble: float = sin(u * PI * 4.0 + _intro_time * 8.5 + ph) * 6.5
			var arc_pos: Vector2 = q0.lerp(q1, u) + Vector2(off * 0.55, wobble + off * 0.45)
			var alpha: float = sin(u * PI) * 0.94
			_intro_canvas.draw_circle(arc_pos, sz + 1.8, Color(0.14, 0.22, 0.08, alpha * 0.88))
			_intro_canvas.draw_circle(arc_pos, sz, Color(0.58, 0.96, 0.28, alpha))
			_intro_canvas.draw_circle(arc_pos + Vector2(-sz * 0.22, -sz * 0.22), sz * 0.45, Color(0.94, 1.0, 0.78, alpha))
			if u > 0.78:
				var imp_u: float = (u - 0.78) / 0.22
				var splash_c: Vector2 = end_trough + Vector2(off * 2.6, -imp_u * 4.0)
				var splash_r: float = imp_u * 22.0
				var ring_a: float = (1.0 - imp_u) * 0.85
				_intro_canvas.draw_arc(splash_c, splash_r, PI, TAU, 14, Color(0.14, 0.22, 0.08, ring_a * 0.8), 4.0)
				_intro_canvas.draw_arc(splash_c, splash_r, PI, TAU, 14, Color(0.76, 1.0, 0.44, ring_a), 2.4)
		elif kind == 1:
			# Thick cartoon-outlined billowing smoke clouds chugging from smokestack at (998, 248)
			var stack_base := Vector2(998.0, 248.0)
			var drift_x: float = u * 78.0 + sin(_intro_time * 2.4 + u * 5.5 + ph) * 11.0 + off * 0.8
			var rise_y: float = -pow(u, 0.85) * 145.0
			var puff_pos: Vector2 = stack_base + Vector2(drift_x, rise_y)
			var puff_r: float = lerpf(9.0, sz * 1.65, u)
			var puff_a: float = sin(u * PI) * 0.82
			var sub_off := Vector2(cos(ph + _intro_time * 1.4) * puff_r * 0.42, sin(ph + _intro_time * 1.4) * puff_r * 0.28)
			# Dark cartoon ink outline behind both cloud lobes
			_intro_canvas.draw_circle(puff_pos, puff_r + 2.4, Color(0.18, 0.16, 0.14, puff_a * 0.72))
			_intro_canvas.draw_circle(puff_pos + sub_off, puff_r * 0.72 + 2.2, Color(0.18, 0.16, 0.14, puff_a * 0.72))
			# Warm cream-gray cloud body
			_intro_canvas.draw_circle(puff_pos, puff_r, Color(0.92, 0.91, 0.86, puff_a))
			_intro_canvas.draw_circle(puff_pos + sub_off, puff_r * 0.72, Color(0.95, 0.94, 0.90, puff_a))
			# Bright white top highlight
			_intro_canvas.draw_circle(puff_pos + Vector2(-puff_r * 0.22, -puff_r * 0.24), puff_r * 0.52, Color(1.0, 1.0, 0.98, puff_a * 0.9))
		elif kind == 2:
			# Leaping green slop droplets & bubbling foam domes along the trough basin ((548, 586) to (664, 560))
			var tr_a := Vector2(548.0, 586.0)
			var tr_b := Vector2(664.0, 560.0)
			var base_tr: Vector2 = tr_a.lerp(tr_b, off)
			var leap_x: float = sin(ph) * 18.0 * u
			var leap_y: float = -sin(u * PI) * (18.0 + sz * 2.4)
			var d_pos: Vector2 = base_tr + Vector2(leap_x, leap_y)
			var d_a: float = sin(u * PI) * 0.92
			# Bubbling foam dome on trough surface
			var foam_r: float = sz * (0.7 + 0.5 * sin(_intro_time * 6.0 + ph))
			_intro_canvas.draw_circle(base_tr, foam_r + 1.4, Color(0.14, 0.22, 0.08, d_a * 0.75))
			_intro_canvas.draw_circle(base_tr, foam_r, Color(0.62, 0.96, 0.30, d_a * 0.85))
			# Leaping droplet in the air above the trough
			_intro_canvas.draw_circle(d_pos, sz * 0.78 + 1.4, Color(0.14, 0.22, 0.08, d_a * 0.85))
			_intro_canvas.draw_circle(d_pos, sz * 0.78, Color(0.78, 1.0, 0.42, d_a))
		elif kind == 3:
			# Grazing grass clippings flying from the left (204, 488) and right (1055, 622) munching white goats
			var g_mouth: Vector2 = Vector2(204.0, 488.0) if off < 0.0 else Vector2(1055.0, 622.0)
			var dir_x: float = cos(ph) * 26.0 * u
			var dir_y: float = -sin(u * PI) * 22.0 + u * 8.0
			var b_pos: Vector2 = g_mouth + Vector2(dir_x, dir_y)
			var b_ang: float = ph + u * 5.0
			var b_dir := Vector2(cos(b_ang), sin(b_ang)) * sz
			var b_a: float = sin(u * PI) * 0.88
			_intro_canvas.draw_line(b_pos - b_dir, b_pos + b_dir, Color(0.14, 0.22, 0.08, b_a), 4.2)
			_intro_canvas.draw_line(b_pos - b_dir, b_pos + b_dir, Color(0.48, 0.88, 0.26, b_a), 2.4)


func _update_intro_screen(delta: float) -> void:
	if not _intro_active or _intro_root == null or not is_instance_valid(_intro_root):
		return
	_intro_time += delta
	if main != null and main.ui != null:
		if main.ui.hud != null:
			main.ui.hud.visible = false
		if main.ui.has_node("HUDBackdrop"):
			(main.ui.get_node("HUDBackdrop") as CanvasItem).visible = false
	# Advance unified loading bar on the same animated splash screen, then reveal menu buttons in-place
	if _intro_load_progress < 1.0:
		_intro_load_progress = minf(1.0, _intro_load_progress + delta / 0.85)
		if _intro_loading_fill != null:
			_intro_loading_fill.size.x = 684.0 * _intro_load_progress
		if _intro_loading_lbl != null:
			var pct: int = int(roundf(_intro_load_progress * 100.0))
			_intro_loading_lbl.text = "Priming Cud Mill & Fluffing Goats... %d%%" % pct
		if _intro_load_progress >= 1.0:
			if _intro_loading_box != null:
				_intro_loading_box.visible = false
			if _intro_btn_hb != null:
				_intro_btn_hb.visible = true
	if _intro_start_btn != null and _intro_load_progress >= 1.0:
		var b_pulse: float = 1.0 + sin(_intro_time * 4.0) * 0.025
		_intro_start_btn.scale = Vector2(b_pulse, b_pulse)
	for p: Dictionary in _intro_particles:
		p["u"] = fposmod(float(p["u"]) + float(p["speed"]) * delta, 1.0)
	if _intro_canvas != null:
		_intro_canvas.queue_redraw()


func _dismiss_intro_screen() -> void:
	if not _intro_active or _intro_closing:
		return
	_intro_closing = true
	Sfx.intro_silence_sfx = false
	if is_instance_valid(_camera):
		_camera.position = farmer_pos + Vector3(0.0, EYE_HEIGHT, 0.0)
		_camera.rotation = Vector3(farmer_pitch, farmer_yaw, 0.0)
	Sfx.play("fanfare", -6.0, 0.06)
	Sfx.play_bleat(true, 0.8)
	if main != null and main.ui != null:
		if main.ui.hud != null:
			main.ui.hud.visible = true
		if main.ui.has_node("HUDBackdrop"):
			(main.ui.get_node("HUDBackdrop") as CanvasItem).visible = true
	if _intro_root != null and is_instance_valid(_intro_root):
		_intro_root.pivot_offset = Vector2(640.0, 360.0)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(_intro_root, "modulate:a", 0.0, 0.35).set_ease(Tween.EASE_OUT)
		tw.tween_property(_intro_root, "scale", Vector2(1.06, 1.06), 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.chain().tween_callback(func() -> void:
			_intro_active = false
			_intro_closing = false
			if is_instance_valid(_intro_layer):
				_intro_layer.queue_free()
			_intro_layer = null
			_intro_root = null
			if active_3d and (main == null or main.ui == null or not main.ui.is_window_open()):
				_set_mouse_captured(true)
		)
	else:
		_intro_active = false
		_intro_closing = false


func _draw_crosshair() -> void:
	var machine_aim: bool = _aim_kind in ["machine", "trough", "conveyor", "contraption", "truck", "barn", "workbench", "hayloft_secret", "spilled_pile"]
	var goat_aim: bool = _aim_kind == "goat"
	var col: Color = Color(0.98, 0.86, 0.42, 0.96) if machine_aim else (Color(0.96, 0.90, 0.62, 0.92) if goat_aim else Color(0.96, 0.93, 0.84, 0.78))
	var dark := Color(0.14, 0.10, 0.07, 0.82)
	if machine_aim:
		var d: Array[Vector2] = [Vector2(0, -3.8), Vector2(3.8, 0), Vector2(0, 3.8), Vector2(-3.8, 0)]
		_crosshair.draw_colored_polygon(PackedVector2Array([Vector2(0, -5.2), Vector2(5.2, 0), Vector2(0, 5.2), Vector2(-5.2, 0)]), dark)
		_crosshair.draw_colored_polygon(PackedVector2Array(d), col)
		_crosshair.draw_arc(Vector2.ZERO, 9.5, 0.0, TAU, 24, dark, 2.8, true)
		_crosshair.draw_arc(Vector2.ZERO, 9.5, 0.0, TAU, 24, Color(col.r, col.g, col.b, 0.45), 1.4, true)
		var r: float = 12.5
		var leg: float = 4.5
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var corner := Vector2(sx * r, sy * r)
				_crosshair.draw_line(corner + Vector2(-sx * leg, 0.0), corner, dark, 3.6, true)
				_crosshair.draw_line(corner, corner + Vector2(0.0, -sy * leg), dark, 3.6, true)
				_crosshair.draw_line(corner + Vector2(-sx * leg, 0.0), corner, col, 1.9, true)
				_crosshair.draw_line(corner, corner + Vector2(0.0, -sy * leg), col, 1.9, true)
	elif goat_aim:
		_crosshair.draw_circle(Vector2.ZERO, 4.2, dark)
		_crosshair.draw_circle(Vector2.ZERO, 2.8, col)
		_crosshair.draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 20, dark, 2.8, true)
		_crosshair.draw_arc(Vector2.ZERO, 10.0, 0.0, TAU, 20, col, 1.4, true)
	else:
		_crosshair.draw_circle(Vector2.ZERO, 4.2, dark)
		_crosshair.draw_circle(Vector2.ZERO, 2.8, col)


func _sync_tablet_cutout() -> void:
	if _vp_cutout_mat == null or _tablet_frame == null:
		return
	var u: float = _tablet_open_anim
	_vp_cutout_mat.set_shader_parameter("tablet_open", u)
	var target_pos := Vector2(98.0 + _tablet_swap_offset_x, 82.0)
	var start_pos := Vector2(98.0 + _tablet_swap_offset_x * 1.4, 340.0)
	_tablet_frame.pivot_offset = Vector2(_tablet_frame.size.x * 0.5, _tablet_frame.size.y * 0.92)
	_tablet_frame.position = start_pos.lerp(target_pos, u)
	var s: float = lerpf(0.56, 1.0, u)
	_tablet_frame.scale = Vector2(s, s)
	_tablet_frame.rotation = lerpf(0.06, 0.0, u) + _tablet_swap_offset_x * 0.00018
	_tablet_frame.modulate.a = clampf(u * 2.5, 0.0, 1.0)
	_tablet_frame.visible = (u > 0.01)

	if u > 0.01:
		var scr_local: Rect2 = FieldTabletFrame.SCREEN_LOCAL_RECT
		var pivot: Vector2 = _tablet_frame.pivot_offset
		var p0: Vector2 = _tablet_frame.position + pivot + (scr_local.position - pivot) * s
		var p1: Vector2 = _tablet_frame.position + pivot + (scr_local.end - pivot) * s
		_vp_cutout_mat.set_shader_parameter("screen_cutout", Vector4(
			p0.x / 1280.0,
			p0.y / 720.0,
			p1.x / 1280.0,
			p1.y / 720.0
		))
	else:
		_vp_cutout_mat.set_shader_parameter("screen_cutout", Vector4(0.0, 0.0, 0.0, 0.0))


func toggle_3d_mode() -> void:
	active_3d = not active_3d
	_vp_container.visible = true
	_crosshair.visible = active_3d
	_view_toggle_btn.text = "Field Map [M]" if active_3d else "Close Map [M]"
	Sfx.play("place", -7.0, 0.06 if not active_3d else -0.08)
	if not active_3d:
		if _mouse_captured:
			_set_mouse_captured(false)
		if main != null:
			main._frame_camera(true)
		_tablet_swap_offset_x = 0.0
		var tw := create_tween()
		tw.tween_property(self, "_tablet_open_anim", 1.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		if _inspect_panel != null and _inspect_panel.visible:
			close_inspect_panel()
		_tablet_swap_offset_x = 0.0
		var tw := create_tween()
		tw.tween_property(self, "_tablet_open_anim", 0.0, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_update_prompt_banner()


func open_tablet_from_journal_swap() -> void:
	if not active_3d:
		return
	active_3d = false
	_vp_container.visible = true
	_crosshair.visible = false
	_view_toggle_btn.text = "Close Map [M]"
	if _tablet_frame != null:
		_tablet_frame.tablet_page = 0
		_tablet_frame.swipe_anim = 0.0
		_tablet_frame.queue_redraw()
	if _mouse_captured:
		_set_mouse_captured(false)
	if main != null:
		main._frame_camera(true)
	# Deliberate hand-switch animation: slide the Field Map in from the left while the Journal lowers on the right
	_tablet_swap_offset_x = -320.0
	_tablet_open_anim = 0.10
	var tw := create_tween().set_parallel(true)
	tw.tween_property(self, "_tablet_open_anim", 1.0, 0.34).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "_tablet_swap_offset_x", 0.0, 0.34).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_update_prompt_banner()


func switch_from_tablet_to_journal(open_last_tab: bool = false) -> void:
	if _inspect_panel != null and _inspect_panel.visible:
		close_inspect_panel()
	if _placing_machine_id != "" or _placing_trough != null:
		cancel_placing_machine()
	if not active_3d:
		active_3d = true
		_vp_container.visible = true
		_crosshair.visible = true
		_view_toggle_btn.text = "Field Map [M]"
		var tw := create_tween().set_parallel(true)
		tw.tween_property(self, "_tablet_open_anim", 0.0, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_property(self, "_tablet_swap_offset_x", -300.0, 0.30).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	Sfx.play("click")
	if main != null and main.ui != null:
		if open_last_tab and main.ui._windows != null and main.ui._windows.BOOK_SECTIONS.size() > 0:
			var last_sec: String = str(main.ui._windows.BOOK_SECTIONS[main.ui._windows.BOOK_SECTIONS.size() - 1])
			main.ui._windows.open_book(last_sec)
		else:
			main.ui.open_barn()
	_update_prompt_banner()


func _cycle_conveyor_or_power_line() -> void:
	if _inspect_panel != null and _inspect_panel.visible:
		close_inspect_panel()
	if _placing_machine_id == "conveyor":
		cancel_placing_machine()
		start_placing_machine("power_line")
	elif _placing_machine_id == "power_line":
		cancel_placing_machine()
	else:
		start_placing_machine("conveyor")


func _on_tablet_place_conveyor() -> void:
	_cycle_conveyor_or_power_line()


func _on_tablet_cycle_place() -> void:
	if _inspect_panel != null and _inspect_panel.visible:
		close_inspect_panel()
	_cycle_or_start_placing_machine()


func _dispatch_truck_with_bell() -> bool:
	if main == null or main.mill == null:
		return false
	if main.mill.load_and_dispatch_truck_now():
		_dock_bell_ring_timer = 1.8
		Sfx.play("payout", -4.0, 0.08)
		Sfx.play("thud", -3.0, 0.06)
		main._popup("DISPATCH BELL! TRUCK ROLLING!", main.mill.global_position + main.mill._truck_home(), 18)
		spawn_floating_text_3d("CLANG-CLANG! HONK! TRUCK DISPATCHED!", to_3d(main.mill.global_position + main.mill._dock_pos(), 3.2), Color(1.0, 0.90, 0.34))
		return true
	return false


func _on_tablet_load_truck() -> void:
	if _dispatch_truck_with_bell():
		if _inspect_panel != null and _inspect_panel.visible:
			_refresh_inspect_panel()
	else:
		Sfx.play("thud", -10.0, 0.1)


func _set_mouse_captured(cap: bool) -> void:
	if OS.has_feature("movie"):
		return
	_mouse_captured = cap
	if cap:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif not active_3d and not _intro_active and (main == null or main.ui == null or not main.ui.is_window_open()):
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _update_tablet_hand_cursor(delta: float) -> void:
	if _tablet_hand_cursor == null:
		return
	var show_glove: bool = (not active_3d) and (not _intro_active) and (main == null or main.ui == null or not main.ui.is_window_open())
	_tablet_hand_cursor.visible = show_glove
	if show_glove:
		if not OS.has_feature("movie") and Input.mouse_mode != Input.MOUSE_MODE_HIDDEN:
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		_tablet_hand_cursor.position = get_viewport().get_mouse_position()
		_tablet_hand_cursor.pulse_time += delta
		var pressing: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		_tablet_hand_cursor.is_pressing = pressing
		_tablet_hand_cursor.press_anim = move_toward(_tablet_hand_cursor.press_anim, 1.0 if pressing else 0.0, delta * 14.0)
		_tablet_hand_cursor.is_hovering_item = (_aim_kind in ["machine", "trough", "conveyor", "power_line", "contraption", "truck", "barn"]) or (_placing_machine_id != "" or _placing_trough != null)
		_tablet_hand_cursor.place_mode = _placing_machine_id
		_tablet_hand_cursor.queue_redraw()
	else:
		if not OS.has_feature("movie") and not _mouse_captured and Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# --- Building the 3D Field, Swaying Grass, Fence, Trees & Hills -----------------------

func rebuild_for_field() -> void:
	if main == null or main.field == null:
		return
	var field: Field = main.field
	_last_field_ref = field
	for c in _env_root.get_children():
		c.queue_free()
	for c in _fence_root.get_children():
		c.queue_free()
	for c in _contraptions_root.get_children():
		c.queue_free()
	_trampoline_nodes.clear()
	_scratch_post_nodes.clear()
	_cloud_nodes.clear()
	for sp_pile: Dictionary in _spilled_blarf_piles:
		if is_instance_valid(sp_pile.get("node")):
			(sp_pile["node"] as Node3D).queue_free()
	_spilled_blarf_piles.clear()
	for dm: Dictionary in _dropped_mini_items:
		if is_instance_valid(dm.get("node")):
			(dm["node"] as Node3D).queue_free()
	_dropped_mini_items.clear()
	for patch_d: Dictionary in _special_patches:
		if is_instance_valid(patch_d.get("node")):
			(patch_d["node"] as Node3D).queue_free()
	_special_patches.clear()
	_special_patch_spawn_timer = 1.0
	for c in _obstacle_nodes.values():
		if is_instance_valid(c):
			c.queue_free()
	_obstacle_nodes.clear()
	_boom_gate_arm = null

	var fsize_m: Vector2 = field.field_size() * PX_TO_M
	_cached_fsize_m = fsize_m

	# 1. Continuous Sculpted Heightmap Terrain & Slope-Blended Shader
	_env_root.add_child(_build_terrain_mesh_3d(fsize_m))

	# Cropped Chamomile-Clover Pasture Floor inside the fence
	var pasture_floor := _make_box(Vector3(fsize_m.x + 0.6, 0.12, fsize_m.y + 0.6), _mat(Color(0.73, 0.69, 0.48), 0.92, 0.12))
	pasture_floor.position = Vector3(fsize_m.x * 0.5, -0.05, fsize_m.y * 0.5)
	_env_root.add_child(pasture_floor)

	# Perimeter Gravel Cart Track & Country Highway to Town Market
	var track_out_m: float = Farm.TRACK_OUT * PX_TO_M
	var road_mat: ShaderMaterial = _mat(Color(0.79, 0.68, 0.53), 0.92, 0.1)
	var top_road := _make_box(Vector3(fsize_m.x + track_out_m * 2.0, 0.08, 2.4), road_mat)
	top_road.position = Vector3(fsize_m.x * 0.5, -0.02, -track_out_m)
	_env_root.add_child(top_road)
	var bottom_road := _make_box(Vector3(fsize_m.x + track_out_m * 2.0, 0.08, 2.4), road_mat)
	bottom_road.position = Vector3(fsize_m.x * 0.5, -0.02, fsize_m.y + track_out_m)
	_env_root.add_child(bottom_road)
	var left_road := _make_box(Vector3(2.4, 0.08, fsize_m.y + track_out_m * 2.0), road_mat)
	left_road.position = Vector3(-track_out_m, -0.02, fsize_m.y * 0.5)
	_env_root.add_child(left_road)
	var right_road := _make_box(Vector3(2.4, 0.08, fsize_m.y + track_out_m * 2.0), road_mat)
	right_road.position = Vector3(fsize_m.x + track_out_m, -0.02, fsize_m.y * 0.5)
	_env_root.add_child(right_road)

	# Outbound Market Highway from Truck Dock curving AROUND the foreground hill and disappearing into overlapping hills!
	var hwy_z: float = fsize_m.y * 0.56
	var turnaround_pad := _make_cyl(8.8, 9.0, 0.08, road_mat)
	turnaround_pad.position = Vector3(fsize_m.x + 17.5, -0.015, hwy_z + 5.8)
	_env_root.add_child(turnaround_pad)
	var hwy_segs: int = 20
	for seg_i in hwy_segs:
		var u0: float = float(seg_i) / float(hwy_segs)
		var u1: float = float(seg_i + 1) / float(hwy_segs)
		var p_a: Vector3 = _truck_road_pose_3d(fsize_m, u0, -0.01)["pos"]
		var p_b: Vector3 = _truck_road_pose_3d(fsize_m, u1, -0.01)["pos"]
		var seg_len: float = p_a.distance_to(p_b) + 0.65
		var seg_box := _make_box(Vector3(seg_len, 0.09, 3.2), road_mat)
		seg_box.position = (p_a + p_b) * 0.5
		seg_box.rotation.y = -atan2(p_b.z - p_a.z, p_b.x - p_a.x)
		_env_root.add_child(seg_box)
		# Roadside stone mile-markers along the inner highway shoulder (kept completely clear of the south turnaround circle!)
		if seg_i >= 5 and seg_i % 3 == 2 and seg_i < 17:
			var tang_xz := Vector3(p_b.x - p_a.x, 0.0, p_b.z - p_a.z).normalized()
			var side_nrm := Vector3(-tang_xz.z, 0.0, tang_xz.x)
			var marker_pos: Vector3 = (p_a + p_b) * 0.5 - side_nrm * 2.65
			var mile_stone := _make_cyl(0.18, 0.22, 0.62, _mat(Color(0.68, 0.64, 0.56), 0.88))
			mile_stone.position = marker_pos + Vector3(0.0, 0.30, 0.0)
			_env_root.add_child(mile_stone)
			var mile_cap := _make_sphere(0.19, _mat(Color(0.82, 0.78, 0.68), 0.82))
			mile_cap.position = marker_pos + Vector3(0.0, 0.62, 0.0)
			_env_root.add_child(mile_cap)

	# Handcrafted Wooden Roadside Farm Signpost ("GOATSCAPING MILL" / "MARKET PASS ->") & Vintage Tin Mailbox
	var sign_root := Node3D.new()
	sign_root.position = Vector3(fsize_m.x + 15.2, 0.0, hwy_z - 3.6)
	_env_root.add_child(sign_root)
	var sign_post := _make_cyl(0.14, 0.17, 3.4, _mat(Color(0.44, 0.30, 0.19), 0.82))
	sign_post.position = Vector3(0.0, 1.70, 0.0)
	sign_root.add_child(sign_post)
	var sign_cap := _make_sphere(0.20, _mat(Color(0.86, 0.70, 0.34), 0.32))
	sign_cap.position = Vector3(0.0, 3.45, 0.0)
	sign_root.add_child(sign_cap)
	var sign_arm := _make_box(Vector3(1.85, 0.38, 0.10), _mat(Color(0.64, 0.46, 0.30), 0.78))
	sign_arm.position = Vector3(0.55, 2.85, 0.0)
	sign_arm.rotation_degrees = Vector3(0.0, -15.0, 4.0)
	sign_root.add_child(sign_arm)
	var sign_arm2 := _make_box(Vector3(1.65, 0.34, 0.10), _mat(Color(0.58, 0.40, 0.25), 0.80))
	sign_arm2.position = Vector3(-0.45, 2.38, 0.0)
	sign_arm2.rotation_degrees = Vector3(0.0, 22.0, -3.0)
	sign_root.add_child(sign_arm2)
	var sign_lan_hook := _make_box(Vector3(0.65, 0.06, 0.06), _mat(Color(0.24, 0.26, 0.28), 0.45))
	sign_lan_hook.position = Vector3(-0.30, 3.18, 0.0)
	sign_root.add_child(sign_lan_hook)
	var sign_lan_bulb := _make_sphere(0.18, _mat(Color(1.0, 0.88, 0.44), 0.18))
	sign_lan_bulb.position = Vector3(-0.56, 2.98, 0.0)
	sign_root.add_child(sign_lan_bulb)
	var mbox_zoo := _build_zoo_mailbox_prop()
	if mbox_zoo.get_parent() != null:
		mbox_zoo.get_parent().remove_child(mbox_zoo)
	mbox_zoo.position = Vector3(-1.35, 0.0, 0.65)
	mbox_zoo.rotation_degrees = Vector3(0.0, 180.0, 0.0)
	mbox_zoo.scale = Vector3.ONE * 1.15
	sign_root.add_child(mbox_zoo)
	var mbox_flag_piv := Node3D.new()
	mbox_flag_piv.position = Vector3(-1.14, 1.28, 0.86)
	sign_root.add_child(mbox_flag_piv)
	_mailbox_group = {
		"root": mbox_zoo,
		"flag": mbox_flag_piv,
		"pos": sign_root.position + Vector3(-1.35, 1.22, 0.65),
	}

	# Roadside Dispatch Boom Gate beside the market exit highway (lifts smoothly for departing/returning lorry)
	var gate_root := Node3D.new()
	gate_root.position = Vector3(fsize_m.x + 16.6, 0.0, hwy_z - 2.15)
	gate_root.rotation_degrees.y = -90.0
	_env_root.add_child(gate_root)
	var gate_ped := _make_box(Vector3(0.42, 1.18, 0.42), _mat(Color(0.24, 0.26, 0.28), 0.45))
	gate_ped.position = Vector3(0.0, 0.59, 0.0)
	gate_root.add_child(gate_ped)
	var gate_collar := _make_box(Vector3(0.46, 0.20, 0.46), _mat(Color(0.94, 0.74, 0.20), 0.42))
	gate_collar.position = Vector3(0.0, 0.92, 0.0)
	gate_root.add_child(gate_collar)
	var gate_globe := _make_sphere(0.14, _mat(Color(1.0, 0.72, 0.22), 0.18, 0.65))
	gate_globe.position = Vector3(0.0, 1.32, 0.0)
	gate_root.add_child(gate_globe)
	var gate_arm_pivot := Node3D.new()
	gate_arm_pivot.position = Vector3(0.0, 1.08, 0.0)
	gate_root.add_child(gate_arm_pivot)
	var gate_counter := _make_box(Vector3(0.68, 0.22, 0.22), _mat(Color(0.30, 0.32, 0.34), 0.55))
	gate_counter.position = Vector3(-0.55, 0.0, 0.0)
	gate_arm_pivot.add_child(gate_counter)
	for g_seg in 6:
		var seg_col: Color = Color(0.88, 0.22, 0.18) if g_seg % 2 == 0 else Color(0.96, 0.93, 0.84)
		var g_bar := _make_box(Vector3(0.62, 0.11, 0.08), _mat(seg_col, 0.58))
		g_bar.position = Vector3(0.31 + float(g_seg) * 0.616, 0.0, 0.0)
		gate_arm_pivot.add_child(g_bar)
	_boom_gate_arm = gate_arm_pivot

	_build_truck_sign_3d(fsize_m, hwy_z)
	_build_loading_stall_3d(fsize_m, hwy_z)
	for mh_tree_off: Vector3 in [
		Vector3(fsize_m.x + 28.5, 0.0, hwy_z - 2.0),
		Vector3(fsize_m.x + 33.5, 0.0, hwy_z - 4.0),
		Vector3(fsize_m.x + 29.5, 0.0, hwy_z - 14.5),
		Vector3(fsize_m.x + 59.0, 0.0, hwy_z + 2.5),
	]:
		var mh_tree := _build_ghibli_tree_3d(2.2, true)
		mh_tree.position = Vector3(mh_tree_off.x, _terrain_height_at(mh_tree_off.x, mh_tree_off.z, fsize_m), mh_tree_off.z)
		_env_root.add_child(mh_tree)

	for c_i in 10:
		var ang: float = float(c_i) * TAU / 10.0
		var c_pos := Vector3(fsize_m.x * 0.5 + cos(ang) * 95.0, 28.0 + float(c_i % 3) * 5.0, fsize_m.y * 0.5 + sin(ang) * 95.0)
		var cloud := Node3D.new()
		cloud.position = c_pos
		for p_off: Vector3 in [Vector3.ZERO, Vector3(4.2, -0.8, 1.2), Vector3(-4.0, -1.0, -0.8), Vector3(1.8, 2.2, 0.0)]:
			var puff := _make_sphere(4.5, _mat(Color(0.98, 0.96, 0.90), 0.9, 0.4))
			puff.position = p_off
			puff.scale = Vector3(1.4, 0.85, 1.0)
			cloud.add_child(puff)
		_env_root.add_child(cloud)
		_cloud_nodes.append({
			"node": cloud,
			"ang": ang,
			"radius": 95.0,
			"y": c_pos.y,
			"speed": 0.014 + float(c_i % 3) * 0.003,
		})
	_build_outer_landmarks_3d(fsize_m)

	# 2. 3D Trees & Bushes from Farm._trees and Farm._bushes
	if main.farm != null:
		for tr: Array in main.farm._trees:
			var t_pos2d: Vector2 = tr[0]
			var tx_m: float = t_pos2d.x * PX_TO_M
			var tz_m: float = t_pos2d.y * PX_TO_M
			if not _valley_env._is_clear_for_foliage(tx_m, tz_m, fsize_m):
				continue
			var t_rad: float = float(tr[1])
			var tree_3d := _build_ghibli_tree_3d(t_rad * PX_TO_M * 1.35, float(tr[2]) >= 0.0)
			tree_3d.position = Vector3(tx_m, _terrain_height_at(tx_m, tz_m, fsize_m), tz_m)
			_env_root.add_child(tree_3d)
		for bu: Array in main.farm._bushes:
			var b_pos2d: Vector2 = bu[0]
			var bush_3d := _build_ghibli_bush_3d(float(bu[1]) * PX_TO_M * 1.4)
			bush_3d.position = Vector3(b_pos2d.x * PX_TO_M, 0.0, b_pos2d.y * PX_TO_M)
			_env_root.add_child(bush_3d)

	# 3. 3D Split-Rail Timber Fence around the pasture
	_build_fence_3d(field)

	# 4. 3D Swaying MultiMesh Meadow Grass (1 tuft per cell of the 100x70 field)
	_build_grass_multimesh(field)

	# In 3/4 overhead view, spawn in the open yard in front of the Barn so the player isn't trapped inside walls/roof
	if main != null and main.barn != null:
		var barn_3d_p: Vector3 = to_3d(main.barn.global_position, 0.54)
		if zelda_overhead_3d:
			farmer_pos = Vector3(barn_3d_p.x, 0.0, barn_3d_p.z + 7.8)
			farmer_yaw = 0.0
			farmer_pitch = -0.05
		else:
			farmer_pos = barn_3d_p + Vector3(0.0, 0.0, -2.5)
			farmer_yaw = PI
			farmer_pitch = -0.05
	else:
		farmer_pos = Vector3(fsize_m.x * 0.35, 0.0, fsize_m.y * 0.66)
		farmer_yaw = -0.42
		farmer_pitch = -0.09
	if is_instance_valid(_camera):
		_camera.position = farmer_pos + Vector3(0.0, EYE_HEIGHT, 0.0)
		_camera.rotation = Vector3(farmer_pitch, farmer_yaw, 0.0)
	_farmer_avatar = _load_normalized_asset("res://assets/models/kept/Farmer.gltf", 1.85, Vector3.ZERO, 0.0)
	_farmer_anim = null
	if _farmer_avatar != null:
		if _farmer_avatar.get_child_count() > 0 and _farmer_avatar.get_child(0) is Node3D:
			(_farmer_avatar.get_child(0) as Node3D).rotation_degrees.y = 180.0
		_farmer_avatar.position = farmer_pos
		_farmer_avatar.rotation.y = farmer_yaw
		var st_f: Array[Node] = [_farmer_avatar]
		while not st_f.is_empty():
			var c_f: Node = st_f.pop_back()
			for ch_f in c_f.get_children():
				st_f.append(ch_f)
			if c_f is MeshInstance3D:
				(c_f as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			elif c_f is AnimationPlayer and _farmer_anim == null:
				_farmer_anim = c_f as AnimationPlayer
				for anim_n: String in ["Idle", "Walk", "Run"]:
					if _farmer_anim.has_animation(anim_n):
						_farmer_anim.get_animation(anim_n).loop_mode = Animation.LOOP_LINEAR
				if _farmer_anim.has_animation("Idle"):
					_farmer_anim.play("Idle")
		_root_3d.add_child(_farmer_avatar)


func _tint_kenney_tree(tree_n: Node3D, is_fall: bool = false) -> void:
	var leaf_col: Color = Color(0.86, 0.54, 0.22) if is_fall else Color(0.36, 0.58, 0.27)
	var trunk_col: Color = Color(0.46, 0.33, 0.23)
	var stack: Array[Node] = [tree_n]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for ch in cur.get_children():
			stack.append(ch)
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh == null:
				continue
			for s_i in mi.mesh.get_surface_count():
				var sm: Material = mi.get_active_material(s_i)
				if sm is BaseMaterial3D:
					var dup := (sm as BaseMaterial3D).duplicate() as BaseMaterial3D
					var c: Color = dup.albedo_color
					var m_name: String = dup.resource_name.to_lower()
					if m_name.contains("leaf") or m_name.contains("foliage") or m_name.contains("green") or (c.g > c.r * 0.92 and c.b >= c.r * 0.75):
						dup.albedo_color = leaf_col
					else:
						dup.albedo_color = trunk_col
					dup.roughness = 0.88
					dup.next_pass = _get_outline_pass_mat()
					mi.set_surface_override_material(s_i, dup)


func _build_ghibli_tree_3d(radius_m: float, is_oak: bool) -> Node3D:
	var oak_trees: Array = [
		"res://assets/models/kenney_nature/tree_oak.glb",
		"res://assets/models/kenney_nature/tree_detailed.glb",
		"res://assets/models/kenney_nature/tree_fat.glb",
		"res://assets/models/kenney_nature/tree_oak_fall.glb",
	]
	var pine_trees: Array = [
		"res://assets/models/kenney_nature/tree_pineRoundA.glb",
		"res://assets/models/kenney_nature/tree_pineRoundB.glb",
		"res://assets/models/kenney_nature/tree_pineRoundC.glb",
		"res://assets/models/kenney_nature/tree_pineDefaultA.glb",
	]
	var pool: Array = oak_trees if is_oak else pine_trees
	var tree_idx: int = int(roundf(radius_m * 10.0)) % pool.size()
	var tree_path: String = str(pool[tree_idx])
	var tree_n: Node3D = _load_normalized_asset(tree_path, radius_m * 3.1, Vector3(0.0, float(tree_idx * 53), 0.0), 0.0)
	if tree_n != null:
		_tint_kenney_tree(tree_n, tree_path.contains("_fall"))
		return tree_n
	var root := Node3D.new()
	return root


func _build_ghibli_bush_3d(radius_m: float) -> Node3D:
	var root := Node3D.new()
	var puffs: Array = [
		[Vector3.ZERO, 1.0, Color(0.35, 0.51, 0.32)],
		[Vector3(radius_m * 0.52, -0.08, 0.12), 0.78, Color(0.30, 0.46, 0.29)],
		[Vector3(-radius_m * 0.52, -0.08, -0.12), 0.78, Color(0.32, 0.48, 0.30)],
		[Vector3(0.0, radius_m * 0.28, 0.0), 0.72, Color(0.44, 0.61, 0.37)],
	]
	for p: Array in puffs:
		var s := _make_sphere(radius_m * float(p[1]), _mat(p[2], 0.86, 0.20))
		s.position = (p[0] as Vector3) + Vector3(0.0, radius_m * 0.48, 0.0)
		s.scale = Vector3(1.16, 0.82, 1.16)
		root.add_child(s)
	# Dappled wildflower blossoms nestled in the bush foliage
	var flower_cols: Array = [Color(0.98, 0.88, 0.34), Color(0.96, 0.52, 0.68), Color(0.98, 0.96, 0.88)]
	for f_i in 4:
		var f_ang: float = float(f_i) * 1.57 + 0.4
		var blossom := _make_sphere(radius_m * 0.16, _mat(flower_cols[f_i % flower_cols.size()], 0.45, 0.35))
		blossom.position = Vector3(cos(f_ang) * radius_m * 0.68, radius_m * (0.58 + float(f_i % 2) * 0.16), sin(f_ang) * radius_m * 0.62)
		root.add_child(blossom)
	return root


func _build_fence_3d(field: Field) -> void:
	if field == null:
		return
	for c in _fence_root.get_children():
		c.queue_free()
	var fsize_m: Vector2 = field.field_size() * PX_TO_M
	var out_m: float = Farm.FENCE_OUT * PX_TO_M
	var wood_mat: ShaderMaterial = _mat(Color(0.65, 0.48, 0.33), 0.80)
	var dark_mat: ShaderMaterial = _mat(Color(0.44, 0.31, 0.21), 0.85)
	var iron_f_mat: ShaderMaterial = _mat(Color(0.25, 0.27, 0.30), 0.45)
	var glow_f_mat: ShaderMaterial = _mat(Color(1.0, 0.88, 0.44), 0.18)
	var step_m: float = 3.2

	var trough_pts_3d: Array = []
	if main != null:
		for tr_f: Trough in main.troughs:
			if is_instance_valid(tr_f) and not tr_f.ghost:
				trough_pts_3d.append(to_3d(tr_f.global_position, 0.0))

	# Top, Right, Bottom, Left sides
	var sides: Array = [
		[Vector3(-out_m, 0.0, -out_m), Vector3(fsize_m.x + out_m, 0.0, -out_m)],
		[Vector3(fsize_m.x + out_m, 0.0, -out_m), Vector3(fsize_m.x + out_m, 0.0, fsize_m.y + out_m)],
		[Vector3(fsize_m.x + out_m, 0.0, fsize_m.y + out_m), Vector3(-out_m, 0.0, fsize_m.y + out_m)],
		[Vector3(-out_m, 0.0, fsize_m.y + out_m), Vector3(-out_m, 0.0, -out_m)],
	]
	for side: Array in sides:
		var a: Vector3 = side[0]
		var b: Vector3 = side[1]
		var dist: float = a.distance_to(b)
		var dir: Vector3 = (b - a).normalized()
		var count: int = maxi(2, int(roundf(dist / step_m)))
		for k in count:
			var p0: Vector3 = a.lerp(b, float(k) / float(count))
			var p1: Vector3 = a.lerp(b, float(k + 1) / float(count))
			var mid: Vector3 = (p0 + p1) * 0.5
			# Leave gateway gap at Barn corner (top-left)
			if mid.z < 0.0 and mid.x > 1.5 and mid.x < 7.5:
				continue
			# Leave wide open gap in front of every active trough (no fence in front of trough!)
			var near_trough_seg: bool = false
			var near_trough_p0: bool = false
			for tp3: Vector3 in trough_pts_3d:
				if Vector2(mid.x - tp3.x, mid.z - tp3.z).length() < 4.2:
					near_trough_seg = true
				if Vector2(p0.x - tp3.x, p0.z - tp3.z).length() < 3.6:
					near_trough_p0 = true
			if not near_trough_p0:
				var post := _make_box(Vector3(0.22, 1.08, 0.22), dark_mat)
				post.position = p0 + Vector3(0.0, 0.54, 0.0)
				_fence_root.add_child(post)
				var post_cap := _make_box(Vector3(0.28, 0.07, 0.28), wood_mat)
				post_cap.position = p0 + Vector3(0.0, 1.10, 0.0)
				_fence_root.add_child(post_cap)
				var post_base := _make_box(Vector3(0.28, 0.14, 0.28), iron_f_mat)
				post_base.position = p0 + Vector3(0.0, 0.07, 0.0)
				_fence_root.add_child(post_base)
				# Add shepherd-hook brass farm lanterns at corner posts and every 4th post
				if k == 0 or k % 4 == 2:
					var l_pole := _make_cyl(0.03, 0.035, 0.58, iron_f_mat)
					l_pole.position = p0 + Vector3(0.0, 1.38, 0.0)
					_fence_root.add_child(l_pole)
					var l_bulb := _make_sphere(0.11, glow_f_mat)
					l_bulb.position = p0 + Vector3(0.0, 1.68, 0.0)
					_fence_root.add_child(l_bulb)
			if near_trough_seg:
				continue
			var seg_len: float = p0.distance_to(p1)
			for rail_y: float in [0.38, 0.78]:
				var rail := _make_box(Vector3(seg_len, 0.11, 0.09), wood_mat)
				rail.position = mid + Vector3(0.0, rail_y, 0.0)
				if absf(dir.z) > 0.5:
					rail.rotation.y = PI * 0.5
				_fence_root.add_child(rail)


func _build_grass_multimesh(field: Field) -> void:
	if _grass_mmi != null and is_instance_valid(_grass_mmi):
		_grass_mmi.queue_free()

	# Build an 8-blade cluster of tall, thin, 2-segment curved Ghibli meadow grass blades (~1.06m tall)
	# so uncut grass looks lush and tall, and mowed/grazed paths stand out with dramatic contrast!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var blade_offsets: Array = [
		Vector2(0.0, 0.0), Vector2(0.16, 0.08), Vector2(-0.15, 0.11), Vector2(0.09, -0.16),
		Vector2(-0.14, -0.12), Vector2(0.22, -0.06), Vector2(-0.04, 0.21), Vector2(-0.21, 0.02),
	]
	for b_idx in blade_offsets.size():
		var boff: Vector2 = blade_offsets[b_idx]
		var ang: float = float(b_idx) * 0.785 + 0.25
		var half_w0: float = 0.036
		var half_w1: float = 0.022
		var dx0: float = cos(ang) * half_w0
		var dz0: float = sin(ang) * half_w0
		var dx1: float = cos(ang) * half_w1
		var dz1: float = sin(ang) * half_w1
		var lean_x: float = -sin(ang) * (0.09 + float(b_idx % 3) * 0.035)
		var lean_z: float = cos(ang) * (0.09 + float(b_idx % 3) * 0.035)
		var h_top: float = 0.96 + float(b_idx % 3) * 0.06
		var h_mid: float = h_top * 0.50
		var root_c := Vector3(boff.x, 0.0, boff.y)
		var mid_c := Vector3(boff.x + lean_x * 0.38, h_mid, boff.y + lean_z * 0.38)
		var tip_c := Vector3(boff.x + lean_x, h_top, boff.y + lean_z)
		var b_l := root_c + Vector3(-dx0, 0.0, -dz0)
		var b_r := root_c + Vector3(dx0, 0.0, dz0)
		var m_l := mid_c + Vector3(-dx1, 0.0, -dz1)
		var m_r := mid_c + Vector3(dx1, 0.0, dz1)
		st.set_normal(Vector3(0.0, 1.0, 0.0))
		# Lower blade segment (quad = 2 triangles)
		st.add_vertex(b_l)
		st.add_vertex(b_r)
		st.add_vertex(m_r)
		st.add_vertex(b_l)
		st.add_vertex(m_r)
		st.add_vertex(m_l)
		# Upper tapered blade tip
		st.add_vertex(m_l)
		st.add_vertex(m_r)
		st.add_vertex(tip_c)
	var tuft_mesh: ArrayMesh = st.commit()
	var grass_mat := ShaderMaterial.new()
	grass_mat.shader = GRASS_3D_SHADER
	tuft_mesh.surface_set_material(0, grass_mat)

	var count: int = field.cols * field.rows
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = tuft_mesh
	mm.instance_count = count

	var cell_m: float = field.cell_size * PX_TO_M
	var rng := RandomNumberGenerator.new()
	rng.seed = field.active_seed() + 101
	for i in count:
		var cx: int = i % field.cols
		var cy: int = i / field.cols
		var jx: float = rng.randf_range(-0.32, 0.32) * cell_m
		var jz: float = rng.randf_range(-0.32, 0.32) * cell_m
		var pos := Vector3((float(cx) + 0.5) * cell_m + jx, 0.0, (float(cy) + 0.5) * cell_m + jz)
		var yaw: float = rng.randf() * TAU
		var xform := Transform3D(Basis(Vector3.UP, yaw), pos)
		mm.set_instance_transform(i, xform)
		mm.set_instance_custom_data(i, _grass_custom_for_cell(field, i))

	_grass_mmi = MultiMeshInstance3D.new()
	_grass_mmi.multimesh = mm
	_env_root.add_child(_grass_mmi)


func _grass_custom_for_cell(field: Field, i: int) -> Color:
	if field.blocked[i] != Field.OPEN:
		return Color(0.0, 0.0, 0.0, 0.0)
	var h_ratio: float = clampf(field.grass[i] / maxf(0.01, field.grass_height), 0.0, 1.0)
	var kind: float = 1.0 if field.weed[i] == 1 else (0.5 if field.dense[i] > 0 else 0.0)
	var seed_val: float = fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)
	return Color(h_ratio, kind, seed_val, 0.0)


# --- Building the 3D Cud Mill & Barn Stations ----------------------------------------

func _build_mill_3d_nodes() -> void:
	var stone_mat: ShaderMaterial = _mat(Color(0.62, 0.58, 0.50))
	var stone_dark: ShaderMaterial = _mat(Color(0.46, 0.42, 0.36))
	var barn_red: ShaderMaterial = _mat(Color(0.74, 0.33, 0.26))
	var barn_red_dark: ShaderMaterial = _mat(Color(0.56, 0.22, 0.17))
	var cream_trim: ShaderMaterial = _mat(Color(0.96, 0.92, 0.82))
	var slate_roof: ShaderMaterial = _mat(Color(0.30, 0.37, 0.43))
	var slate_dark: ShaderMaterial = _mat(Color(0.22, 0.27, 0.32))
	var oak_mat: ShaderMaterial = _mat(Color(0.64, 0.46, 0.30))
	var oak_dark: ShaderMaterial = _mat(Color(0.44, 0.30, 0.19))
	var iron_mat: ShaderMaterial = _mat(Color(0.24, 0.26, 0.28), 0.45)
	var brass_mat: ShaderMaterial = _mat(Color(0.86, 0.70, 0.34), 0.32)
	var copper_mat: ShaderMaterial = _mat(Color(0.76, 0.46, 0.31), 0.38)
	var sage_iron: ShaderMaterial = _mat(Color(0.35, 0.51, 0.40), 0.52)
	var glow_amber: ShaderMaterial = _mat(Color(0.99, 0.86, 0.46), 0.18)

	# 1. 3D Enlarged Gambrel Timber Barn (Spacious 9.4m x 6.8m walkable interior hall, two-slope gambrel roof,
	#    wide-open cross-buck sliding doors, lantern-lit workshop, Tool Workbench & framed Pipeline Blueprints!)
	var barn_root := Node3D.new()
	_mill_root.add_child(barn_root)

	# Flanking 3-Chamber Stomach Wings (making the barn 3x wider: Reticulum Wing Left + Abomasum Wing Right)
	for wing_sign: float in [-1.0, 1.0]:
		var wx: float = wing_sign * 9.2
		var w_plinth := ArtKit3D.make_beveled_box(Vector3(7.6, 0.52, 6.8), 0.08, stone_mat)
		w_plinth.position = Vector3(wx, 0.26, -3.60)
		barn_root.add_child(w_plinth)
		var w_body := _make_box(Vector3(7.0, 4.4, 6.2), barn_red)
		w_body.position = Vector3(wx, 2.72, -3.60)
		barn_root.add_child(w_body)
		var w_trim := _make_box(Vector3(7.15, 0.22, 6.35), cream_trim)
		w_trim.position = Vector3(wx, 4.88, -3.60)
		barn_root.add_child(w_trim)
		var w_roof := ArtKit3D.make_skewed_box(Vector3(7.8, 2.2, 6.8), Vector2(0.0, 0.0), 0.42, slate_roof)
		w_roof.position = Vector3(wx, 5.95, -3.60)
		barn_root.add_child(w_roof)
		var w_door := _make_box(Vector3(2.8, 3.0, 0.14), oak_dark)
		w_door.position = Vector3(wx, 2.0, -0.46)
		barn_root.add_child(w_door)
		var w_lbl := _make_label_3d("RETICULUM BAY" if wing_sign < 0.0 else "ABOMASUM STILL")
		w_lbl.pixel_size = 0.0042
		w_lbl.position = Vector3(wx, 4.15, -0.40)
		w_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		barn_root.add_child(w_lbl)
		var w_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([Vector3(wing_sign * 5.0, 4.2, -3.2), Vector3(wing_sign * 6.4, 5.4, -3.2), Vector3(wx, 4.8, -3.2)]), 0.18, copper_mat, 10, 8)
		barn_root.add_child(w_pipe)

	# 1a. Masonry Fieldstone Foundation Plinth + Corner Quoins + Front Cobblestone Entry Ramp
	var b_plinth := _make_box(Vector3(10.6, 0.52, 7.8), stone_mat)
	b_plinth.position = Vector3(0.0, 0.26, -3.60)
	barn_root.add_child(b_plinth)
	for qx: float in [-5.10, 5.10]:
		for qz: float in [-7.30, 0.15]:
			var quoin := _make_box(Vector3(0.50, 0.58, 0.50), stone_dark)
			quoin.position = Vector3(qx, 0.29, qz)
			barn_root.add_child(quoin)
	var b_ramp := _make_box(Vector3(4.8, 0.22, 1.5), stone_mat)
	b_ramp.position = Vector3(0.0, 0.11, 0.90)
	barn_root.add_child(b_ramp)

	# 1b. Hollow Walkable Red Clapboard Timber Hall + Spacious Interior Oak Floor + Wide Open Front Doorway
	var b_floor := _make_box(Vector3(9.4, 0.08, 6.8), oak_mat)
	b_floor.position = Vector3(0.0, 0.54, -3.60)
	barn_root.add_child(b_floor)
	for plank_i in 9:
		var seam := _make_box(Vector3(9.34, 0.09, 0.04), oak_dark)
		seam.position = Vector3(0.0, 0.545, -6.56 + float(plank_i) * 0.74)
		barn_root.add_child(seam)

	# Left, Right, and Back hollow walls (tall 5.55m walls so the upper Hayloft has generous cathedral headroom!)
	var b_wall_l := _make_box(Vector3(0.28, 5.55, 7.2), barn_red)
	b_wall_l.position = Vector3(-4.76, 3.28, -3.60)
	barn_root.add_child(b_wall_l)
	var b_wall_r_f := _make_box(Vector3(0.28, 5.55, 4.60), barn_red)
	b_wall_r_f.position = Vector3(4.76, 3.28, -2.30)
	barn_root.add_child(b_wall_r_f)
	var b_wall_r_b := _make_box(Vector3(0.28, 5.55, 1.30), barn_red)
	b_wall_r_b.position = Vector3(4.76, 3.28, -6.55)
	barn_root.add_child(b_wall_r_b)
	var b_wall_r_low := _make_box(Vector3(0.28, 3.44, 1.30), barn_red)
	b_wall_r_low.position = Vector3(4.76, 2.20, -5.25)
	barn_root.add_child(b_wall_r_low)
	var b_wall_r_above := _make_box(Vector3(0.28, 0.56, 1.30), barn_red)
	b_wall_r_above.position = Vector3(4.76, 5.78, -5.25)
	barn_root.add_child(b_wall_r_above)

	# Hayloft Conveyor Hatch Framing, Swung-Open Shutters, Cantilevered Steel Landing Lip & Copper Mash Funnel
	var hatch_sill := _make_box(Vector3(0.46, 0.14, 1.48), cream_trim)
	hatch_sill.position = Vector3(4.80, 4.30, -5.25)
	barn_root.add_child(hatch_sill)
	for h_jamb_z: float in [-5.94, -4.56]:
		var jamb := _make_box(Vector3(0.44, 1.46, 0.14), cream_trim)
		jamb.position = Vector3(4.82, 5.02, h_jamb_z)
		barn_root.add_child(jamb)
		var shutter := _make_box(Vector3(0.08, 1.18, 0.62), barn_red)
		var s_dir: float = -1.0 if h_jamb_z < -5.25 else 1.0
		shutter.position = Vector3(5.06, 5.02, h_jamb_z + s_dir * 0.24)
		shutter.rotation_degrees = Vector3(0.0, s_dir * 62.0, 0.0)
		barn_root.add_child(shutter)
	var landing_lip := _make_box(Vector3(1.10, 0.12, 1.42), iron_mat)
	landing_lip.position = Vector3(5.32, 4.34, -5.25)
	barn_root.add_child(landing_lip)
	for brace_z: float in [-5.78, -4.72]:
		var knee_brace := _make_box(Vector3(0.95, 0.10, 0.10), oak_dark)
		knee_brace.position = Vector3(5.12, 3.92, brace_z)
		knee_brace.rotation_degrees = Vector3(0.0, 0.0, 38.0)
		barn_root.add_child(knee_brace)
	for lip_rail_z: float in [-5.90, -4.60]:
		var lip_rail := _make_box(Vector3(1.06, 0.16, 0.06), brass_mat)
		lip_rail.position = Vector3(5.32, 4.46, lip_rail_z)
		barn_root.add_child(lip_rail)
	var hatch_sign_board := _make_box(Vector3(0.10, 0.30, 1.46), oak_mat)
	hatch_sign_board.position = Vector3(5.38, 5.72, -5.25)
	barn_root.add_child(hatch_sign_board)
	# Protruding Gabled Hayloft Dormer Hood above the opening
	for dm_z: float in [-6.02, -4.48]:
		var dm_cheek := _make_box(Vector3(0.96, 1.15, 0.12), barn_red)
		dm_cheek.position = Vector3(5.05, 5.56, dm_z)
		barn_root.add_child(dm_cheek)
	for dm_s: float in [-1.0, 1.0]:
		var dm_roof := _make_box(Vector3(1.18, 0.14, 1.05), slate_roof)
		dm_roof.position = Vector3(5.12, 6.08, -5.25 + dm_s * 0.44)
		dm_roof.rotation_degrees = Vector3(dm_s * 28.0, 0.0, 0.0)
		barn_root.add_child(dm_roof)
	# Copper Mash Receiving Funnel & Overhead Copper Feed Pipe directly into Grandpa's Pot Boiler!
	var funnel_cone := _make_cyl(0.40, 0.12, 0.46, copper_mat)
	funnel_cone.position = Vector3(4.56, 4.62, -5.72)
	barn_root.add_child(funnel_cone)
	var funnel_rim := _make_cyl(0.42, 0.42, 0.06, brass_mat)
	funnel_rim.position = Vector3(4.56, 4.86, -5.72)
	barn_root.add_child(funnel_rim)
	var mash_riser := _make_cyl(0.08, 0.08, 0.72, copper_mat)
	mash_riser.position = Vector3(4.56, 4.92, -5.88)
	barn_root.add_child(mash_riser)
	var mash_pipe_main := _make_cyl(0.075, 0.075, 3.88, copper_mat)
	mash_pipe_main.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	mash_pipe_main.position = Vector3(2.66, 5.26, -5.88)
	barn_root.add_child(mash_pipe_main)
	var mash_pipe_stub := _make_cyl(0.075, 0.075, 0.44, copper_mat)
	mash_pipe_stub.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	mash_pipe_stub.position = Vector3(0.77, 5.26, -5.68)
	barn_root.add_child(mash_pipe_stub)
	for fc_x: float in [4.10, 2.55, 1.05]:
		var pipe_collar := _make_cyl(0.105, 0.105, 0.08, brass_mat)
		pipe_collar.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		pipe_collar.position = Vector3(fc_x, 5.26, -5.88)
		barn_root.add_child(pipe_collar)
	var b_wall_back := _make_box(Vector3(9.80, 5.55, 0.28), barn_red)
	b_wall_back.position = Vector3(0.0, 3.28, -7.08)
	barn_root.add_child(b_wall_back)

	# Front-left wall, Front-right wall, and Upper Transom above the 5.3m-wide open doorway
	var b_wall_fl := _make_box(Vector3(2.25, 5.55, 0.28), barn_red)
	b_wall_fl.position = Vector3(-3.78, 3.28, -0.10)
	barn_root.add_child(b_wall_fl)
	var b_wall_fr := _make_box(Vector3(2.25, 5.55, 0.28), barn_red)
	b_wall_fr.position = Vector3(3.78, 3.28, -0.10)
	barn_root.add_child(b_wall_fr)
	var b_wall_transom := _make_box(Vector3(5.36, 2.52, 0.28), barn_red)
	b_wall_transom.position = Vector3(0.0, 4.80, -0.10)
	barn_root.add_child(b_wall_transom)

	# Interior Warm Cedar Wainscot & Timber Stud Posts + Side Ladder
	for stud_z: float in [-5.8, -3.6, -1.4]:
		for side_s: float in [-1.0, 1.0]:
			var stud := _make_box(Vector3(0.20, 5.5, 0.24), oak_dark)
			stud.position = Vector3(side_s * 4.54, 3.28, stud_z)
			barn_root.add_child(stud)
	# Walkable Gently-Sloped Timber & Brass Hayloft Ladder along the left interior wall (x = -3.88, z = -2.10 at base -> z = -3.95 at loft deck y = 4.42)
	var lad_dz: float = 1.85
	var lad_dy: float = 3.92
	var lad_len: float = Vector2(lad_dz, lad_dy).length()
	var lad_pitch_deg: float = rad_to_deg(atan2(lad_dz, lad_dy))
	for str_x: float in [-4.26, -3.50]:
		var rail := _make_box(Vector3(0.11, lad_len, 0.14), oak_dark)
		rail.position = Vector3(str_x, 2.50, -3.025)
		rail.rotation_degrees = Vector3(-lad_pitch_deg, 0.0, 0.0)
		barn_root.add_child(rail)
		# Sloped stair handrail running parallel above each stringer
		var handrail := _make_box(Vector3(0.07, lad_len + 0.15, 0.08), oak_mat)
		handrail.position = Vector3(str_x, 3.22, -3.025)
		handrail.rotation_degrees = Vector3(-lad_pitch_deg, 0.0, 0.0)
		barn_root.add_child(handrail)
		var post_bot := _make_box(Vector3(0.08, 0.78, 0.08), oak_dark)
		post_bot.position = Vector3(str_x, 0.92, -2.10)
		barn_root.add_child(post_bot)
		var post_top := _make_box(Vector3(0.08, 0.78, 0.08), oak_dark)
		post_top.position = Vector3(str_x, 4.78, -3.96)
		barn_root.add_child(post_top)
	for step_i in 12:
		var st_u: float = float(step_i + 1) / 12.5
		var st_y: float = lerpf(0.58, 4.38, st_u)
		var st_z: float = lerpf(-2.10, -3.95, st_u)
		var rung := _make_cyl(0.048, 0.048, 0.78, oak_mat)
		rung.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		rung.position = Vector3(-3.88, st_y, st_z)
		barn_root.add_child(rung)
		var rung_sleeve := _make_cyl(0.052, 0.052, 0.12, brass_mat)
		rung_sleeve.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		rung_sleeve.position = Vector3(-3.88, st_y, st_z)
		barn_root.add_child(rung_sleeve)
	var lad_sign_post := _make_box(Vector3(0.92, 0.30, 0.06), oak_dark)
	lad_sign_post.position = Vector3(-3.88, 2.65, -3.45)
	barn_root.add_child(lad_sign_post)

	# Twin Warm Hanging Interior Barn Lantern Lights so the enlarged workshop & blueprints glow brightly
	for lx_lan: float in [-1.85, 1.85]:
		var int_lantern_cord := _make_cyl(0.025, 0.025, 1.15, iron_mat)
		int_lantern_cord.position = Vector3(lx_lan, 4.85, -3.50)
		barn_root.add_child(int_lantern_cord)
		var int_lantern_bulb := _make_sphere(0.22, glow_amber)
		int_lantern_bulb.position = Vector3(lx_lan, 4.25, -3.50)
		barn_root.add_child(int_lantern_bulb)
	var int_light := OmniLight3D.new()
	int_light.light_color = Color(1.0, 0.90, 0.66)
	int_light.light_energy = 1.85
	int_light.omni_range = 12.0
	int_light.position = Vector3(0.0, 4.10, -3.60)
	barn_root.add_child(int_light)

	# Classic White Corner Trim & Top Frieze Band
	for cx: float in [-4.82, 4.82]:
		for cz: float in [-7.12, -0.08]:
			var post := _make_box(Vector3(0.32, 5.60, 0.32), cream_trim)
			post.position = Vector3(cx, 3.30, cz)
			barn_root.add_child(post)
	for top_z: float in [-7.14, -0.06]:
		var frieze := _make_box(Vector3(9.92, 0.24, 0.26), cream_trim)
		frieze.position = Vector3(0.0, 6.00, top_z)
		barn_root.add_child(frieze)

	# 1c. Crisp Classic Gambrel Gable End Walls (smooth polygon mesh, zero stair-stepping!)
	var gable_st := SurfaceTool.new()
	gable_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var g_pts: Array[Vector2] = [
		Vector2(-4.85, 6.00),
		Vector2(4.85, 6.00),
		Vector2(3.04, 7.90),
		Vector2(0.0, 9.02),
		Vector2(-3.04, 7.90),
	]
	for gz_s: Array in [[-0.24, 0.04, 1.0], [-7.22, -6.94, -1.0]]:
		var z0: float = float(gz_s[0])
		var z1: float = float(gz_s[1])
		# Front/back faces (two triangles for lower trapezoid + one triangle for upper peak)
		var tris: Array = [[0, 1, 2], [0, 2, 4], [4, 2, 3]]
		for tr: Array in tris:
			var a: Vector2 = g_pts[int(tr[0])]
			var b: Vector2 = g_pts[int(tr[1])]
			var c: Vector2 = g_pts[int(tr[2])]
			gable_st.set_normal(Vector3(0.0, 0.0, 1.0))
			gable_st.add_vertex(Vector3(a.x, a.y, z1))
			gable_st.add_vertex(Vector3(c.x, c.y, z1))
			gable_st.add_vertex(Vector3(b.x, b.y, z1))
			gable_st.set_normal(Vector3(0.0, 0.0, -1.0))
			gable_st.add_vertex(Vector3(a.x, a.y, z0))
			gable_st.add_vertex(Vector3(b.x, b.y, z0))
			gable_st.add_vertex(Vector3(c.x, c.y, z0))
	var gable_mesh: ArrayMesh = gable_st.commit()
	var gable_mi := MeshInstance3D.new()
	gable_mi.mesh = gable_mesh
	gable_mi.material_override = barn_red
	barn_root.add_child(gable_mi)

	# Classic White-Framed Front Hayloft Window above the main barn doors
	var loft_win_frame := _make_box(Vector3(1.56, 1.48, 0.16), cream_trim)
	loft_win_frame.position = Vector3(0.0, 6.95, 0.06)
	barn_root.add_child(loft_win_frame)
	var loft_win_pane := _make_box(Vector3(1.26, 1.18, 0.18), oak_dark)
	loft_win_pane.position = Vector3(0.0, 6.95, 0.07)
	barn_root.add_child(loft_win_pane)
	var loft_win_v := _make_box(Vector3(0.10, 1.22, 0.20), cream_trim)
	loft_win_v.position = Vector3(0.0, 6.95, 0.08)
	barn_root.add_child(loft_win_v)
	var loft_win_h := _make_box(Vector3(1.30, 0.10, 0.20), cream_trim)
	loft_win_h.position = Vector3(0.0, 6.95, 0.08)
	barn_root.add_child(loft_win_h)

	# Exposed Interior Gambrel Collar Ties & Roof Rafters inside the Upper Hayloft
	for raf_z: float in [-6.10, -4.40, -2.70, -1.00]:
		var collar_tie := _make_box(Vector3(5.6, 0.18, 0.18), oak_dark)
		collar_tie.position = Vector3(0.0, 7.87, raf_z)
		barn_root.add_child(collar_tie)

	# 1c-bis. Walkable Upper Hayloft Mezzanine Deck (y = 4.38m) + Baluster Safety Railing + Secret Golden Shrine & Gramophone Lounge!
	var loft_main_deck := _make_box(Vector3(7.66, 0.14, 6.68), oak_mat)
	loft_main_deck.position = Vector3(0.82, 4.34, -3.58)
	barn_root.add_child(loft_main_deck)
	var loft_back_landing := _make_box(Vector3(1.66, 0.14, 2.86), oak_mat)
	loft_back_landing.position = Vector3(-3.84, 4.34, -5.52)
	barn_root.add_child(loft_back_landing)
	for lp_i in 8:
		var lp_seam := _make_box(Vector3(7.60, 0.03, 0.04), oak_dark)
		lp_seam.position = Vector3(0.82, 4.415, -6.50 + float(lp_i) * 0.84)
		barn_root.add_child(lp_seam)
	# Turned oak safety railing bordering ONLY the ladder stairwell cutout (x = -3.02, z in [-4.05, -2.05])
	var rail_top_bar := _make_box(Vector3(0.12, 0.10, 2.05), oak_dark)
	rail_top_bar.position = Vector3(-3.02, 5.22, -3.05)
	barn_root.add_child(rail_top_bar)
	for bal_i in 4:
		var bal_z: float = -4.02 + float(bal_i) * 0.65
		var baluster := _make_box(Vector3(0.10, 0.82, 0.10), cream_trim if bal_i % 2 == 1 else oak_dark)
		baluster.position = Vector3(-3.02, 4.80, bal_z)
		barn_root.add_child(baluster)
	var newel_cap := _make_sphere(0.12, brass_mat)
	newel_cap.position = Vector3(-3.02, 5.34, -4.02)
	barn_root.add_child(newel_cap)

	# Warm Hayloft Attic Light
	var loft_light := OmniLight3D.new()
	loft_light.light_color = Color(1.0, 0.88, 0.56)
	loft_light.light_energy = 1.65
	loft_light.omni_range = 9.5
	loft_light.position = Vector3(0.85, 7.45, -4.60)
	barn_root.add_child(loft_light)

	# GRANDPA'S SECRET HAYLOFT MOONSHINE STILL (moved to the left/other side of the loft, clear of the stairwell)
	var secret_root := Node3D.new()
	secret_root.position = Vector3(-1.15, 4.41, -5.45)
	barn_root.add_child(secret_root)
	var still_chimney := _make_cyl(0.08, 0.10, 2.25, iron_mat)
	still_chimney.position = Vector3(-0.08, 2.15, -0.45)
	secret_root.add_child(still_chimney)
	var still_chimney_cap := _make_cyl(0.14, 0.14, 0.08, copper_mat)
	still_chimney_cap.position = Vector3(-0.08, 3.30, -0.45)
	secret_root.add_child(still_chimney_cap)
	var rug_border := _make_box(Vector3(4.10, 0.03, 2.75), _mat(Color(0.62, 0.44, 0.24), 0.80))
	rug_border.position = Vector3(0.0, 0.015, 0.25)
	secret_root.add_child(rug_border)
	var rug_center := _make_box(Vector3(3.70, 0.04, 2.35), _mat(Color(0.46, 0.32, 0.18), 0.86))
	rug_center.position = Vector3(0.0, 0.02, 0.25)
	secret_root.add_child(rug_center)

	# Cozy Hay-Bale Hideout & Oak Mash Barrels flanking the Copper Still
	for hb_l: Array in [[Vector3(-2.15, 0.38, -0.35), 0.18], [Vector3(-2.25, 0.38, 0.65), -0.12], [Vector3(-2.18, 1.12, 0.15), 0.05], [Vector3(2.25, 0.38, -0.30), -0.20]]:
		var l_bale := _make_box(Vector3(1.08, 0.74, 0.82), _mat(Color(0.90, 0.76, 0.36)))
		l_bale.position = hb_l[0]
		l_bale.rotation.y = float(hb_l[1])
		secret_root.add_child(l_bale)
	for mb_x: float in [-1.62, 1.72]:
		var mash_barrel := _make_cyl(0.36, 0.32, 0.86, oak_mat)
		mash_barrel.position = Vector3(mb_x, 0.43, -0.35)
		secret_root.add_child(mash_barrel)
		for mh_y: float in [0.18, 0.68]:
			var m_hoop := _make_cyl(0.37, 0.37, 0.05, iron_mat)
			m_hoop.position = Vector3(mb_x, mh_y, -0.35)
			secret_root.add_child(m_hoop)

	# 1) Left: Oak Stash Crate & Glowing Mason Jars of "Caprine Shine" (replaces chest_lid_pivot with hinged crate lid!)
	var chest_base := _make_box(Vector3(0.92, 0.44, 0.62), oak_dark)
	chest_base.position = Vector3(-1.05, 0.22, 0.12)
	secret_root.add_child(chest_base)
	for cb_x: float in [-1.40, -0.70]:
		var c_strap := _make_box(Vector3(0.07, 0.46, 0.66), iron_mat)
		c_strap.position = Vector3(cb_x, 0.23, 0.12)
		secret_root.add_child(c_strap)
	var gold_hoard := _make_box(Vector3(0.78, 0.14, 0.48), _mat(Color(0.88, 0.74, 0.26), 0.35))
	gold_hoard.position = Vector3(-1.05, 0.40, 0.12)
	secret_root.add_child(gold_hoard)
	for jar_i in 4:
		var jar_col: Color = Color(0.58, 0.96, 0.42) if jar_i % 2 == 0 else Color(1.0, 0.84, 0.28)
		var jar_s := _make_cyl(0.08, 0.08, 0.22, _mat(jar_col, 0.16, 0.62))
		jar_s.position = Vector3(-1.28 + float(jar_i) * 0.15, 0.54, 0.12 + float(jar_i % 2 - 0.5) * 0.16)
		secret_root.add_child(jar_s)
	var chest_lid_pivot := Node3D.new()
	chest_lid_pivot.position = Vector3(-1.05, 0.44, -0.18)
	secret_root.add_child(chest_lid_pivot)
	var chest_lid_box := _make_box(Vector3(0.94, 0.14, 0.64), oak_mat)
	chest_lid_box.position = Vector3(0.0, 0.07, 0.31)
	chest_lid_pivot.add_child(chest_lid_box)
	var chest_lock := _make_box(Vector3(0.16, 0.16, 0.08), brass_mat)
	chest_lock.position = Vector3(0.0, 0.04, 0.64)
	chest_lid_pivot.add_child(chest_lock)

	# 2) Center: Brick Firebox Hearth + Hammered Copper Pot Boiler + Pressure Gauge + Swan-Neck Lyne Arm
	var firebox := _make_box(Vector3(1.12, 0.52, 0.98), _mat(Color(0.56, 0.26, 0.22), 0.88))
	firebox.position = Vector3(-0.08, 0.26, -0.22)
	secret_root.add_child(firebox)
	var ember_glow := _make_box(Vector3(0.44, 0.24, 0.08), _mat(Color(1.0, 0.52, 0.14), 0.18, 0.72))
	ember_glow.position = Vector3(-0.08, 0.22, 0.26)
	secret_root.add_child(ember_glow)
	var pot_boiler := _make_cyl(0.46, 0.52, 0.74, copper_mat)
	pot_boiler.position = Vector3(-0.08, 0.88, -0.22)
	secret_root.add_child(pot_boiler)
	var pot_band := _make_cyl(0.51, 0.51, 0.07, brass_mat)
	pot_band.position = Vector3(-0.08, 0.88, -0.22)
	secret_root.add_child(pot_band)
	var pot_dome := _make_sphere(0.45, copper_mat)
	pot_dome.scale = Vector3(1.0, 0.68, 1.0)
	pot_dome.position = Vector3(-0.08, 1.24, -0.22)
	secret_root.add_child(pot_dome)
	var pot_neck := _make_cyl(0.14, 0.20, 0.34, copper_mat)
	pot_neck.position = Vector3(-0.08, 1.56, -0.22)
	secret_root.add_child(pot_neck)
	# Spinning Brass Pressure Gauge & Valve Wheel on the boiler front (uses idol_pivot & idol_halo!)
	var idol_pivot := Node3D.new()
	idol_pivot.position = Vector3(-0.08, 1.05, 0.30)
	secret_root.add_child(idol_pivot)
	var gauge_face := _make_cyl(0.13, 0.13, 0.05, _mat(Color(0.96, 0.94, 0.84), 0.35))
	gauge_face.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	idol_pivot.add_child(gauge_face)
	var idol_halo := Node3D.new()
	idol_halo.position = Vector3(0.0, 0.0, 0.04)
	idol_pivot.add_child(idol_halo)
	var gauge_needle := _make_box(Vector3(0.025, 0.11, 0.025), _mat(Color(0.84, 0.18, 0.16), 0.4))
	gauge_needle.position = Vector3(0.0, 0.03, 0.0)
	idol_halo.add_child(gauge_needle)

	# Curved Copper Swan-Neck Lyne Arm arching to the Condenser Barrel
	var lyne_arm_1 := _make_cyl(0.075, 0.085, 0.86, copper_mat)
	lyne_arm_1.position = Vector3(0.30, 1.62, -0.22)
	lyne_arm_1.rotation_degrees = Vector3(0.0, 0.0, -76.0)
	secret_root.add_child(lyne_arm_1)
	var lyne_arm_2 := _make_cyl(0.065, 0.075, 0.62, copper_mat)
	lyne_arm_2.position = Vector3(0.84, 1.46, -0.16)
	lyne_arm_2.rotation_degrees = Vector3(0.0, 0.0, -48.0)
	secret_root.add_child(lyne_arm_2)

	# 3) Right: Cedar Cooling Condenser Barrel + Copper Worm Coil + Glowing Shine Carboy Jug (uses gram_platter, gram_horn, hayloft_notes!)
	var gram_table := _make_cyl(0.42, 0.38, 0.82, oak_dark)
	gram_table.position = Vector3(1.08, 0.41, -0.12)
	secret_root.add_child(gram_table)
	var gram_platter := Node3D.new()
	gram_platter.position = Vector3(1.08, 0.84, -0.12)
	secret_root.add_child(gram_platter)
	var worm_coil := _make_cyl(0.24, 0.24, 0.08, copper_mat)
	gram_platter.add_child(worm_coil)
	var water_surf := _make_cyl(0.36, 0.36, 0.03, _mat(Color(0.32, 0.72, 0.82), 0.18, 0.45))
	gram_platter.add_child(water_surf)
	var gram_horn := Node3D.new()
	gram_horn.position = Vector3(1.08, 0.34, 0.38)
	secret_root.add_child(gram_horn)
	var shine_spout := _make_cyl(0.03, 0.03, 0.24, brass_mat)
	shine_spout.rotation_degrees = Vector3(72.0, 0.0, 0.0)
	shine_spout.position = Vector3(0.0, 0.10, -0.06)
	gram_horn.add_child(shine_spout)
	var shine_jug := _make_cyl(0.16, 0.20, 0.36, _mat(Color(0.62, 0.96, 0.40), 0.16, 0.62))
	shine_jug.position = Vector3(0.0, -0.14, 0.06)
	gram_horn.add_child(shine_jug)
	var hayloft_notes: Array = []
	for n_i in 3:
		var vapor_n := _make_sphere(0.095, _mat(Color(1.0, 0.88, 0.44), 0.22, 0.55))
		vapor_n.position = Vector3(1.08, 1.15 + float(n_i) * 0.28, -0.12)
		secret_root.add_child(vapor_n)
		hayloft_notes.append(vapor_n)

	var secret_lbl := _make_label_3d("")
	secret_lbl.visible = false
	secret_root.add_child(secret_lbl)

	# Clean Classic Gambrel Roof Slopes with Crisp White Fascia Trim (zero overlapping z-fighting slabs)
	for side_s: float in [-1.0, 1.0]:
		if side_s < 0.0:
			var low_slope := _make_box(Vector3(2.96, 0.20, 7.92), slate_roof)
			low_slope.position = Vector3(side_s * 4.22, 6.95, -3.60)
			low_slope.rotation_degrees = Vector3(0.0, 0.0, -side_s * 48.0)
			barn_root.add_child(low_slope)
		else:
			# Right gambrel slope notched cleanly around the Hayloft Still Intake dormer (z in [-6.09, -4.05])
			for r_seg: Array in [[4.42, -1.84], [1.48, -6.83]]:
				var low_slope := _make_box(Vector3(2.96, 0.20, float(r_seg[0])), slate_roof)
				low_slope.position = Vector3(side_s * 4.22, 6.95, float(r_seg[1]))
				low_slope.rotation_degrees = Vector3(0.0, 0.0, -side_s * 48.0)
				barn_root.add_child(low_slope)

		var up_slope := _make_box(Vector3(3.32, 0.20, 7.92), slate_roof)
		up_slope.position = Vector3(side_s * 1.54, 8.48, -3.60)
		up_slope.rotation_degrees = Vector3(0.0, 0.0, -side_s * 22.0)
		barn_root.add_child(up_slope)

		# Crisp White Eave Fascia Board along left/right eaves
		var eave_beam := _make_box(Vector3(0.22, 0.22, 7.96), cream_trim)
		eave_beam.position = Vector3(side_s * 5.20, 5.96, -3.60)
		barn_root.add_child(eave_beam)

	var ridge_cap := _make_box(Vector3(0.46, 0.24, 8.00), cream_trim)
	ridge_cap.position = Vector3(0.0, 9.08, -3.60)
	barn_root.add_child(ridge_cap)

	# 1d. Rooftop Louvered Cupola Tower & Spinning Brass Weathervane
	var cup_base := _make_box(Vector3(1.65, 1.05, 1.65), barn_red)
	cup_base.position = Vector3(0.0, 9.57, -3.60)
	barn_root.add_child(cup_base)
	for c_post_x: float in [-0.75, 0.75]:
		for c_post_z: float in [-4.35, -2.85]:
			var cp := _make_box(Vector3(0.18, 1.08, 0.18), cream_trim)
			cp.position = Vector3(c_post_x, 9.57, c_post_z)
			barn_root.add_child(cp)
	var cup_louver := _make_box(Vector3(1.72, 0.52, 1.72), slate_dark)
	cup_louver.position = Vector3(0.0, 9.65, -3.60)
	barn_root.add_child(cup_louver)
	for c_s: float in [-1.0, 1.0]:
		var c_roof := _make_box(Vector3(1.22, 0.18, 1.92), slate_roof)
		c_roof.position = Vector3(c_s * 0.50, 10.25, -3.60)
		c_roof.rotation_degrees = Vector3(0.0, 0.0, -c_s * 30.0)
		barn_root.add_child(c_roof)
	var vane_mast := _make_cyl(0.05, 0.06, 1.35, brass_mat)
	vane_mast.position = Vector3(0.0, 10.95, -3.60)
	barn_root.add_child(vane_mast)
	var vane_spinner := Node3D.new()
	vane_spinner.position = Vector3(0.0, 11.50, -3.60)
	barn_root.add_child(vane_spinner)
	var vane_arrow := _make_box(Vector3(1.35, 0.09, 0.08), brass_mat)
	vane_spinner.add_child(vane_arrow)
	var vane_tail := _make_box(Vector3(0.30, 0.36, 0.06), brass_mat)
	vane_tail.position = Vector3(-0.56, 0.08, 0.0)
	vane_spinner.add_child(vane_tail)
	var vane_tip := _make_sphere(0.14, brass_mat)
	vane_tip.position = Vector3(0.62, 0.0, 0.0)
	vane_spinner.add_child(vane_tip)

	# 1e. Wide Open Walkable Barn Doorway + Overhead Iron Sliding Track + Cross-Braced Double Barn Doors
	for jamb_s: float in [-1.0, 1.0]:
		var b_jamb := _make_box(Vector3(0.24, 3.15, 0.36), cream_trim)
		b_jamb.position = Vector3(jamb_s * 2.68, 2.05, -0.05)
		barn_root.add_child(b_jamb)
	var b_door_frame_top := _make_box(Vector3(5.62, 0.26, 0.38), cream_trim)
	b_door_frame_top.position = Vector3(0.0, 3.60, 0.05)
	barn_root.add_child(b_door_frame_top)
	var b_track_rail := _make_box(Vector3(9.2, 0.14, 0.18), iron_mat)
	b_track_rail.position = Vector3(0.0, 3.76, 0.22)
	barn_root.add_child(b_track_rail)
	var b_lantern := _make_sphere(0.24, glow_amber)
	b_lantern.position = Vector3(0.0, 3.34, 0.26)
	barn_root.add_child(b_lantern)

	var b_doors: Array = []
	for d_side: float in [-1.0, 1.0]:
		var d_node := Node3D.new()
		d_node.position = Vector3(d_side * 3.68, 1.92, 0.18)
		barn_root.add_child(d_node)
		var d_panel := _make_box(Vector3(1.88, 3.12, 0.14), barn_red_dark)
		d_node.add_child(d_panel)
		var d_border_t := _make_box(Vector3(1.92, 0.16, 0.18), cream_trim)
		d_border_t.position = Vector3(0.0, 1.48, 0.02)
		d_node.add_child(d_border_t)
		var d_border_b := _make_box(Vector3(1.92, 0.16, 0.18), cream_trim)
		d_border_b.position = Vector3(0.0, -1.48, 0.02)
		d_node.add_child(d_border_b)
		var d_border_m := _make_box(Vector3(1.92, 0.14, 0.18), cream_trim)
		d_node.add_child(d_border_m)
		for st_x: float in [-0.88, 0.88]:
			var stile := _make_box(Vector3(0.16, 3.12, 0.18), cream_trim)
			stile.position = Vector3(st_x, 0.0, 0.02)
			d_node.add_child(stile)
		# Classic X Cross-Buck diagonal braces on upper and lower door halves
		for half_y: float in [-0.74, 0.74]:
			for diag_s: float in [-1.0, 1.0]:
				var x_bar := _make_box(Vector3(1.82, 0.12, 0.19), cream_trim)
				x_bar.position = Vector3(0.0, half_y, 0.02)
				x_bar.rotation_degrees = Vector3(0.0, 0.0, diag_s * 39.0)
				d_node.add_child(x_bar)
		var handle := _make_box(Vector3(0.10, 0.38, 0.24), brass_mat)
		handle.position = Vector3(-d_side * 0.72, 0.05, 0.06)
		d_node.add_child(handle)
		b_doors.append(d_node)

	# Shingled Front Porch Awning above the double doors with timber knee braces
	var porch_roof := _make_box(Vector3(5.2, 0.20, 1.25), slate_roof)
	porch_roof.position = Vector3(0.0, 4.02, 0.56)
	porch_roof.rotation_degrees = Vector3(16.0, 0.0, 0.0)
	barn_root.add_child(porch_roof)
	for br_x: float in [-2.25, 2.25]:
		var knee := _make_box(Vector3(0.18, 0.92, 0.18), oak_dark)
		knee.position = Vector3(br_x, 3.62, 0.40)
		knee.rotation_degrees = Vector3(-38.0, 0.0, 0.0)
		barn_root.add_child(knee)

	# 1f. Upper Hayloft Gable Window + Projecting Hayloft Hoist Beam & Pulley
	var b_loft_frame := _make_box(Vector3(1.76, 1.54, 0.28), cream_trim)
	b_loft_frame.position = Vector3(0.0, 5.82, 0.05)
	barn_root.add_child(b_loft_frame)
	var b_loft_glass := _make_box(Vector3(1.42, 1.22, 0.30), glow_amber)
	b_loft_glass.position = Vector3(0.0, 5.82, 0.06)
	barn_root.add_child(b_loft_glass)
	var mull_v := _make_box(Vector3(0.10, 1.30, 0.33), cream_trim)
	mull_v.position = Vector3(0.0, 5.82, 0.07)
	barn_root.add_child(mull_v)
	var mull_h := _make_box(Vector3(1.46, 0.10, 0.33), cream_trim)
	mull_h.position = Vector3(0.0, 5.82, 0.07)
	barn_root.add_child(mull_h)

	var hoist_beam := _make_box(Vector3(0.26, 0.26, 1.55), oak_dark)
	hoist_beam.position = Vector3(0.0, 7.08, 0.55)
	barn_root.add_child(hoist_beam)
	var pulley := _make_cyl(0.26, 0.26, 0.12, iron_mat)
	pulley.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	pulley.position = Vector3(0.0, 6.80, 1.12)
	barn_root.add_child(pulley)
	var hoist_rope := _make_cyl(0.035, 0.035, 1.45, _mat(Color(0.82, 0.72, 0.48)))
	hoist_rope.position = Vector3(0.0, 6.02, 1.12)
	barn_root.add_child(hoist_rope)

	# 1g. Front Side Windows with Flowerboxes, Banded Cedar Water Barrels & Stacked Golden Hay Bales
	for w_side: float in [-1.0, 1.0]:
		var wx: float = w_side * 3.48
		var win_f := _make_box(Vector3(1.22, 1.28, 0.26), cream_trim)
		win_f.position = Vector3(wx, 2.68, 0.05)
		barn_root.add_child(win_f)
		var win_g := _make_box(Vector3(0.94, 1.00, 0.28), glow_amber)
		win_g.position = Vector3(wx, 2.68, 0.06)
		barn_root.add_child(win_g)
		var fbox := _make_box(Vector3(1.34, 0.28, 0.40), oak_mat)
		fbox.position = Vector3(wx, 1.94, 0.18)
		barn_root.add_child(fbox)
		for fl_i in 3:
			var blossom := _make_sphere(0.16, _mat(Color(0.92, 0.34, 0.30) if fl_i != 1 else Color(0.98, 0.84, 0.32)))
			blossom.position = Vector3(wx - 0.38 + float(fl_i) * 0.38, 2.15, 0.22)
			barn_root.add_child(blossom)

	for bar_i in 2:
		var bx: float = -5.60 - float(bar_i) * 0.95
		var bz: float = -0.65 - float(bar_i) * 0.90
		var barrel := _make_cyl(0.54, 0.48, 1.32, oak_mat)
		barrel.position = Vector3(bx, 0.66, bz)
		barn_root.add_child(barrel)
		for bh_y: float in [0.38, 0.94]:
			var b_hoop := _make_cyl(0.54, 0.54, 0.09, iron_mat)
			b_hoop.position = Vector3(bx, bh_y, bz)
			barn_root.add_child(b_hoop)

	var hay_mat: ShaderMaterial = _mat(Color(0.88, 0.74, 0.38))
	for hb: Array in [[Vector3(5.65, 0.42, -0.65), 0.1], [Vector3(5.75, 0.42, -1.75), -0.15], [Vector3(5.68, 1.18, -1.18), 0.08]]:
		var h_bale := _make_box(Vector3(1.15, 0.76, 0.86), hay_mat)
		h_bale.position = hb[0]
		h_bale.rotation.y = float(hb[1])
		barn_root.add_child(h_bale)

	var b_label := _make_label_3d("BARN")
	b_label.position = Vector3(0.0, 8.2, 0.0)
	b_label.visible = false
	barn_root.add_child(b_label)

	# 1h. Interior Barn Tool Workbench (Mounted along the Right Interior Wall so the Back Wall is completely open!)
	var wb_root := Node3D.new()
	wb_root.position = Vector3(3.88, 0.56, -3.60)
	wb_root.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	barn_root.add_child(wb_root)
	# Heavy Oak Workbench Table, 4 Timber Legs, Lower Shelf & Tool Drawers
	var wb_top := _make_box(Vector3(3.20, 0.16, 1.18), oak_mat)
	wb_top.position = Vector3(0.0, 0.90, 0.0)
	wb_root.add_child(wb_top)
	var wb_shelf := _make_box(Vector3(2.90, 0.10, 0.94), oak_dark)
	wb_shelf.position = Vector3(0.0, 0.28, 0.0)
	wb_root.add_child(wb_shelf)
	for wlx: float in [-1.42, 1.42]:
		for wlz: float in [-0.46, 0.46]:
			var w_leg := _make_box(Vector3(0.18, 0.88, 0.18), oak_dark)
			w_leg.position = Vector3(wlx, 0.44, wlz)
			wb_root.add_child(w_leg)
	for dr_x: float in [-0.74, 0.74]:
		var drawer := _make_box(Vector3(1.15, 0.22, 0.08), oak_dark)
		drawer.position = Vector3(dr_x, 0.70, 0.56)
		wb_root.add_child(drawer)
		var dr_pull := _make_box(Vector3(0.24, 0.06, 0.08), brass_mat)
		dr_pull.position = Vector3(dr_x, 0.70, 0.61)
		wb_root.add_child(dr_pull)

	# Left Side: Cast-Iron Blacksmith Anvil + Forging Hammer & Resting Crescent Blade
	var anvil_base := _make_box(Vector3(0.52, 0.22, 0.36), iron_mat)
	anvil_base.position = Vector3(-1.02, 1.08, 0.02)
	wb_root.add_child(anvil_base)
	var anvil_face := _make_box(Vector3(0.68, 0.18, 0.28), _mat(Color(0.34, 0.37, 0.40), 0.35))
	anvil_face.position = Vector3(-1.02, 1.26, 0.02)
	wb_root.add_child(anvil_face)
	var anvil_horn := _make_cyl(0.03, 0.13, 0.36, _mat(Color(0.34, 0.37, 0.40), 0.35))
	anvil_horn.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	anvil_horn.position = Vector3(-0.54, 1.25, 0.02)
	wb_root.add_child(anvil_horn)
	var hammer_haft := _make_cyl(0.03, 0.035, 0.42, oak_dark)
	hammer_haft.rotation_degrees = Vector3(12.0, 28.0, 82.0)
	hammer_haft.position = Vector3(-0.98, 1.38, 0.20)
	wb_root.add_child(hammer_haft)
	var hammer_head := _make_box(Vector3(0.18, 0.11, 0.11), iron_mat)
	hammer_head.position = Vector3(-1.14, 1.40, 0.14)
	wb_root.add_child(hammer_head)

	# Center: Spinning Sandstone Whetstone Grinding Wheel in Cast-Iron Water Cradle
	var grind_trough := _make_box(Vector3(0.46, 0.26, 0.62), iron_mat)
	grind_trough.position = Vector3(0.05, 1.10, -0.04)
	wb_root.add_child(grind_trough)
	var grinder_wheel := Node3D.new()
	grinder_wheel.position = Vector3(0.05, 1.32, -0.04)
	wb_root.add_child(grinder_wheel)
	var stone_wheel := _make_cyl(0.34, 0.34, 0.14, _mat(Color(0.76, 0.72, 0.63), 0.85))
	stone_wheel.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	grinder_wheel.add_child(stone_wheel)
	var wheel_hub := _make_cyl(0.12, 0.12, 0.22, brass_mat)
	wheel_hub.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	grinder_wheel.add_child(wheel_hub)
	var wheel_crank := _make_box(Vector3(0.06, 0.26, 0.06), iron_mat)
	wheel_crank.position = Vector3(0.13, 0.10, 0.0)
	grinder_wheel.add_child(wheel_crank)

	# Right Side: Cast-Iron Bench Vise + Brass Oil Can
	var vise_body := _make_box(Vector3(0.34, 0.24, 0.38), sage_iron)
	vise_body.position = Vector3(1.02, 1.10, 0.16)
	wb_root.add_child(vise_body)
	var vise_jaw := _make_box(Vector3(0.36, 0.14, 0.08), iron_mat)
	vise_jaw.position = Vector3(1.02, 1.24, 0.32)
	wb_root.add_child(vise_jaw)
	var vise_screw := _make_cyl(0.04, 0.04, 0.32, brass_mat)
	vise_screw.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	vise_screw.position = Vector3(1.02, 1.12, 0.42)
	wb_root.add_child(vise_screw)
	var oil_can := _make_cyl(0.09, 0.12, 0.22, copper_mat)
	oil_can.position = Vector3(1.32, 1.09, -0.18)
	wb_root.add_child(oil_can)

	# Back Pegboard Tool Rack + Hanging Tools + Brass Work Lamp + Flat "TOOL WORKBENCH" Sign
	var pegboard := _make_box(Vector3(3.02, 0.64, 0.10), oak_dark)
	pegboard.position = Vector3(0.0, 1.32, -0.52)
	wb_root.add_child(pegboard)
	var peg_frame := _make_box(Vector3(3.12, 0.70, 0.08), cream_trim)
	peg_frame.position = Vector3(0.0, 1.32, -0.54)
	wb_root.add_child(peg_frame)
	for tool_i in 5:
		var tx: float = -1.04 + float(tool_i) * 0.52
		var t_hang := _make_box(Vector3(0.10, 0.34, 0.06), brass_mat if tool_i % 2 == 0 else iron_mat)
		t_hang.position = Vector3(tx, 1.32, -0.45)
		t_hang.rotation_degrees = Vector3(0.0, 0.0, -8.0 + float(tool_i) * 4.0)
		wb_root.add_child(t_hang)
	var wb_lamp_shade := _make_cyl(0.08, 0.22, 0.16, brass_mat)
	wb_lamp_shade.position = Vector3(0.0, 1.88, -0.22)
	wb_root.add_child(wb_lamp_shade)
	var wb_lamp_glow := _make_sphere(0.11, glow_amber)
	wb_lamp_glow.position = Vector3(0.0, 1.80, -0.22)
	wb_root.add_child(wb_lamp_glow)
	for rod_x: float in [-0.95, 0.95]:
		var wb_rod := _make_cyl(0.025, 0.025, 0.65, iron_mat)
		wb_rod.position = Vector3(rod_x, 3.72, -0.48)
		wb_root.add_child(wb_rod)
	var wb_sign_board := _make_box(Vector3(2.58, 0.48, 0.08), oak_dark)
	wb_sign_board.position = Vector3(0.0, 3.38, -0.48)
	wb_root.add_child(wb_sign_board)
	var wb_sign_trim := _make_box(Vector3(2.66, 0.54, 0.06), brass_mat)
	wb_sign_trim.position = Vector3(0.0, 3.38, -0.50)
	wb_root.add_child(wb_sign_trim)
	var wb_lbl := _make_flat_label_3d("TOOL WORKBENCH", 0.0028, Color(1.0, 0.94, 0.68))
	wb_lbl.position = Vector3(0.0, 3.38, -0.40)
	wb_root.add_child(wb_lbl)

	# 1i. Giant Back-Wall Master Pipeline Blueprint Board (7.40m wide x 3.36m tall at eye level!)
	#     Displays large, high-contrast blocks with simple words showing the chain blarf goes through,
	#     and dynamically adds unlocked tech into the chain with a ★ star next to it!
	var bp_root := Node3D.new()
	bp_root.position = Vector3(0.0, 2.4, -4.4)
	barn_root.add_child(bp_root)

	var bp_blue_mat: StandardMaterial3D = _make_unshaded_mat(Color(0.06, 0.21, 0.44, 1.0))
	var bp_grid_mat: StandardMaterial3D = _make_unshaded_mat(Color(0.14, 0.38, 0.66, 1.0))

	# Framed Blueprint Canvas on the back wall, shifted slightly left of the right-wall workbench so 100% is visible
	var bp_backing := _make_box(Vector3(7.48, 3.38, 0.06), oak_dark)
	bp_backing.position = Vector3(0.0, 0.0, -0.08)
	bp_root.add_child(bp_backing)
	var bp_trim := _make_box(Vector3(7.32, 3.22, 0.06), cream_trim)
	bp_trim.position = Vector3(0.0, 0.0, -0.04)
	bp_root.add_child(bp_trim)
	var bp_canvas := _make_box(Vector3(7.16, 3.06, 0.04), bp_blue_mat)
	bp_canvas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bp_root.add_child(bp_canvas)

	# Brass Corner Brackets & Drafting Pins
	for bc_x: float in [-3.42, 3.42]:
		for bc_y: float in [-1.38, 1.38]:
			var b_pin := _make_cyl(0.09, 0.09, 0.16, brass_mat)
			b_pin.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			b_pin.position = Vector3(bc_x, bc_y, 0.05)
			bp_root.add_child(b_pin)

	# Blueprint Grid Rules (Horizontal & Vertical Cyan Drafting Lines)
	for gy: float in [-1.15, -0.58, 0.0, 0.58, 1.15]:
		var g_h := _make_box(Vector3(6.96, 0.016, 0.02), bp_grid_mat)
		g_h.position = Vector3(0.0, gy, 0.032)
		bp_root.add_child(g_h)
	for gx_i in 15:
		var gx: float = -3.36 + float(gx_i) * 0.48
		var g_v := _make_box(Vector3(0.016, 2.90, 0.02), bp_grid_mat)
		g_v.position = Vector3(gx, 0.0, 0.032)
		bp_root.add_child(g_v)

	# Compact Header Title at Top of Blueprint
	var bp_title := _make_flat_label_3d("BLARF PIPELINE BLUEPRINT", 0.0020, Color(1.0, 0.94, 0.52))
	bp_title.position = Vector3(0.0, 1.24, 0.20)
	bp_root.add_child(bp_title)

	# Dynamic Process Chain Container (Large Station Icons + Compact Words + ★ Star for Newly Unlocked Tech)
	var bp_chain_root := Node3D.new()
	bp_root.add_child(bp_chain_root)

	# Compact Footer Line at Bottom of Blueprint
	var bp_footer_lbl := _make_flat_label_3d("Press [C] to connect stations in order with Conveyor Belts", 0.0014, Color(0.90, 0.98, 1.0))
	bp_footer_lbl.position = Vector3(0.0, -1.24, 0.20)
	bp_root.add_child(bp_footer_lbl)

	var wb_zoo_tiers := _attach_zoo_tiers(wb_root, "workbench", 0.84, Vector3(0.0, 180.0, 0.0), true)
	wb_root.set_meta("keep_with_zoo", true)
	bp_root.set_meta("keep_with_zoo", true)
	secret_root.set_meta("keep_with_zoo", true)
	var barn_zoo_tiers := _attach_zoo_tiers(barn_root, "barn", 1.35, Vector3(0.0, 180.0, 0.0), true)
	grinder_wheel.visible = false
	_barn_group = {
		"root": barn_root,
		"label": b_label,
		"vane": vane_spinner,
		"doors": b_doors,
		"workbench": wb_root,
		"wb_tiers": wb_zoo_tiers,
		"barn_tiers": barn_zoo_tiers,
		"grinder": grinder_wheel,
		"bp_root": bp_root,
		"bp_chain_root": bp_chain_root,
		"secret_root": secret_root,
		"chest_lid": chest_lid_pivot,
		"idol_pivot": idol_pivot,
		"idol_halo": idol_halo,
		"gram_platter": gram_platter,
		"gram_horn": gram_horn,
		"hayloft_notes": hayloft_notes,
		"secret_lbl": secret_lbl,
	}
	_blueprint_sig = -1
	_rebuild_barn_blueprint_chain()

	# 2. 3D Giant Silo Hopper (Stepped Stone Pad, Cross-Braced Timber Frame, Catwalk, Ladder,
	#    Staved Cedar Silo with 12 Vertical Ribs & 5 Riveted Brass Hoops, Funnel Chute, Sight Glass & Cyclone Intake!)
	var hop_root := Node3D.new()
	_mill_root.add_child(hop_root)
	var hop_pad := _make_box(Vector3(6.4, 0.26, 4.8), _mat(Color(0.76, 0.70, 0.58)))
	hop_pad.position = Vector3(0.0, 0.13, 0.0)
	hop_root.add_child(hop_pad)
	var hop_plinth := _make_box(Vector3(4.6, 0.22, 3.8), stone_mat)
	hop_plinth.position = Vector3(0.0, 0.34, 0.0)
	hop_root.add_child(hop_plinth)
	for lx: float in [-1.55, 1.55]:
		for lz: float in [-1.25, 1.25]:
			var leg := _make_box(Vector3(0.40, 2.0, 0.40), oak_dark)
			leg.position = Vector3(lx, 1.2, lz)
			hop_root.add_child(leg)
			var foot := _make_box(Vector3(0.56, 0.18, 0.56), iron_mat)
			foot.position = Vector3(lx, 0.48, lz)
			hop_root.add_child(foot)
	# Cross-bracing struts & lower cast-iron auger discharge housing
	for side_z: float in [-1.25, 1.25]:
		var x_beam := _make_box(Vector3(3.2, 0.18, 0.18), iron_mat)
		x_beam.position = Vector3(0.0, 1.25, side_z)
		x_beam.rotation_degrees = Vector3(0.0, 0.0, 24.0)
		hop_root.add_child(x_beam)
	var funnel := _make_cyl(1.78, 0.62, 1.05, copper_mat)
	funnel.position = Vector3(0.0, 1.48, 0.0)
	hop_root.add_child(funnel)
	var auger_box := _make_box(Vector3(2.4, 0.68, 1.15), sage_iron)
	auger_box.position = Vector3(0.45, 0.82, 0.0)
	hop_root.add_child(auger_box)
	var sluice_wheel := Node3D.new()
	sluice_wheel.position = Vector3(0.0, 1.15, 1.45)
	hop_root.add_child(sluice_wheel)
	var sw_rim := _make_cyl(0.46, 0.46, 0.10, _mat(Color(0.82, 0.28, 0.24), 0.4))
	sw_rim.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	sluice_wheel.add_child(sw_rim)
	for sw_i in 2:
		var sw_spoke := _make_box(Vector3(0.82, 0.10, 0.08), brass_mat)
		sw_spoke.rotation.z = float(sw_i) * PI * 0.5
		sluice_wheel.add_child(sw_spoke)

	# Elevated timber inspection catwalk platform around the silo waist + wooden ladder
	var hop_catwalk := _make_box(Vector3(4.6, 0.18, 3.6), oak_mat)
	hop_catwalk.position = Vector3(0.0, 2.02, 0.0)
	hop_root.add_child(hop_catwalk)
	for rail_i in 6:
		var r_ang: float = float(rail_i) * TAU / 6.0
		var r_post := _make_box(Vector3(0.12, 0.85, 0.12), iron_mat)
		r_post.position = Vector3(cos(r_ang) * 2.15, 2.48, sin(r_ang) * 1.68)
		hop_root.add_child(r_post)
	for rung_i in 8:
		var rung := _make_box(Vector3(0.58, 0.07, 0.08), oak_mat)
		rung.position = Vector3(-1.35, 0.65 + float(rung_i) * 0.48, 1.98)
		hop_root.add_child(rung)
	for rail_x: float in [-1.62, -1.08]:
		var l_rail := _make_box(Vector3(0.09, 4.1, 0.10), oak_dark)
		l_rail.position = Vector3(rail_x, 2.45, 1.98)
		hop_root.add_child(l_rail)

	# Open-top Staved Cedar Silo Drum + 12 Vertical Timber Staves + 5 Brass Tension Hoops + Exposed 4-Blade Mash Agitator
	var hop_vat := _make_cyl(2.12, 1.82, 3.15, _mat(Color(0.68, 0.49, 0.32)))
	hop_vat.position = Vector3(0.0, 3.42, 0.0)
	hop_root.add_child(hop_vat)
	for st_i in 12:
		var s_ang: float = float(st_i) * TAU / 12.0
		var stave := _make_box(Vector3(0.14, 3.15, 0.18), oak_dark)
		stave.position = Vector3(cos(s_ang) * 1.96, 3.42, sin(s_ang) * 1.96)
		stave.rotation.y = -s_ang
		hop_root.add_child(stave)
	for hy: float in [2.15, 2.82, 3.50, 4.18, 4.86]:
		var h_rad: float = lerpf(1.88, 2.14, (hy - 2.15) / 2.71)
		var hoop := _make_cyl(h_rad, h_rad, 0.16, brass_mat)
		hoop.position = Vector3(0.0, hy, 0.0)
		hop_root.add_child(hoop)
		var buckle := _make_box(Vector3(0.32, 0.24, 0.24), brass_mat)
		buckle.position = Vector3(0.0, hy, h_rad + 0.04)
		hop_root.add_child(buckle)

	# Front Brass-Framed Bubbling Sight-Glass Vessel + Oversized Analog Pressure Dial + Swept Copper Suction Hose
	var sight_frame := ArtKit3D.make_skewed_box(Vector3(0.52, 2.28, 0.26), Vector2(0.03, 0.0), 0.94, brass_mat)
	sight_frame.position = Vector3(0.55, 3.52, 1.94)
	hop_root.add_child(sight_frame)
	var sight_core := _make_cyl(0.11, 0.12, 1.88, _mat(Color(0.46, 0.92, 0.22), 0.22, 0.55))
	sight_core.position = Vector3(0.55, 3.52, 2.04)
	hop_root.add_child(sight_core)
	var sight_glass := ArtKit3D.make_lathe_mesh([Vector2(0.18, -0.95), Vector2(0.24, -0.75), Vector2(0.22, 0.0), Vector2(0.24, 0.75), Vector2(0.18, 0.95)], ArtKit3D.make_glass_mat(Color(0.72, 0.98, 0.78, 0.34)), 14)
	sight_glass.position = Vector3(0.55, 3.52, 2.04)
	hop_root.add_child(sight_glass)
	var hop_gauge_d := ArtKit3D.make_gauge_dial(0.40, brass_mat, cream_trim, _mat(Color(0.88, 0.22, 0.18), 0.35))
	(hop_gauge_d["root"] as Node3D).position = Vector3(-0.48, 3.85, 2.04)
	hop_root.add_child(hop_gauge_d["root"])
	var hop_rivets := ArtKit3D.make_rivet_band(2.04, 14, iron_mat)
	hop_rivets.position = Vector3(0.0, 2.82, 0.0)
	hop_root.add_child(hop_rivets)
	var hop_plaque := ArtKit3D.make_skewed_box(Vector3(1.02, 0.36, 0.10), Vector2(-0.04, 0.0), 1.06, brass_mat)
	hop_plaque.position = Vector3(-0.48, 3.12, 2.00)
	hop_root.add_child(hop_plaque)
	_attach_mad_science_coil_3d(hop_root, Vector3(-1.42, 4.95, -0.58), 1.0, Color(0.42, 0.98, 0.48))
	var hop_whistle := _make_cyl(0.08, 0.10, 0.48, brass_mat)
	hop_whistle.position = Vector3(1.15, 5.25, 0.55)
	hop_root.add_child(hop_whistle)
	var intake_elbow := ArtKit3D.make_curved_pipe(PackedVector3Array([Vector3(-2.35, 0.55, 0.25), Vector3(-2.20, 3.25, 0.20), Vector3(-1.65, 5.45, 0.05), Vector3(-0.85, 5.35, 0.0)]), 0.30, copper_mat, 20, 12)
	hop_root.add_child(intake_elbow)

	var hop_cud := _make_cyl(1.90, 1.65, 2.9, _mat(Color(0.24, 0.38, 0.16), 0.6))
	hop_cud.position = Vector3(0.0, 3.45, 0.0)
	hop_root.add_child(hop_cud)
	# Visible spinning 4-blade brass mash agitator churning inside open silo top
	var hop_agitator := Node3D.new()
	hop_agitator.position = Vector3(0.0, 5.12, 0.0)
	hop_root.add_child(hop_agitator)
	var ag_hub := _make_cyl(0.30, 0.30, 0.36, brass_mat)
	hop_agitator.add_child(ag_hub)
	for ag_i in 2:
		var ag_blade := _make_box(Vector3(3.45, 0.18, 0.28), brass_mat)
		ag_blade.rotation.y = float(ag_i) * PI * 0.5
		hop_agitator.add_child(ag_blade)
	var hop_rod := _make_cyl(0.09, 0.09, 1.7, brass_mat)
	hop_rod.position = Vector3(0.65, 5.2, 0.0)
	hop_root.add_child(hop_rod)
	var hop_ball := _make_sphere(0.34, _mat(Color(0.84, 0.32, 0.26), 0.3))
	hop_ball.position = Vector3(0.65, 5.95, 0.0)
	hop_root.add_child(hop_ball)

	# Exposed twin mashing rollers, guillotine chopper & extruding green cud block at the discharge chute
	var hop_rollers: Array = []
	for mr_y: float in [0.95, 1.28]:
		var mr := _make_cyl(0.20, 0.20, 1.15, _mat(Color(0.76, 0.80, 0.84), 0.32))
		mr.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		mr.position = Vector3(1.55, mr_y, 0.0)
		hop_root.add_child(mr)
		hop_rollers.append(mr)
	var hop_cutter := _make_box(Vector3(0.10, 0.55, 0.96), _mat(Color(0.84, 0.88, 0.92), 0.28))
	hop_cutter.position = Vector3(1.92, 1.32, 0.0)
	hop_root.add_child(hop_cutter)
	var out_slide := _make_box(Vector3(1.25, 0.14, 0.95), oak_mat)
	out_slide.position = Vector3(2.25, 0.68, 0.0)
	out_slide.rotation_degrees = Vector3(0.0, 0.0, -10.0)
	hop_root.add_child(out_slide)
	var extrude_loaf := _make_pressed_cud_cake_3d()
	extrude_loaf.position = Vector3(1.78, 0.88, 0.0)
	hop_root.add_child(extrude_loaf)

	# Lv.1 Left Cedar Reserve Barrel with Cradle & Copper Transfer Pipe
	var hop_lv1 := Node3D.new()
	hop_lv1.position = Vector3(-3.15, 0.0, 0.0)
	hop_root.add_child(hop_lv1)
	var lv1_tank := _make_cyl(1.08, 1.02, 2.55, oak_mat)
	lv1_tank.position = Vector3(0.0, 1.75, 0.0)
	hop_lv1.add_child(lv1_tank)
	for l1_y: float in [1.05, 1.75, 2.45]:
		var l1_hoop := _make_cyl(1.09, 1.09, 0.12, brass_mat)
		l1_hoop.position = Vector3(0.0, l1_y, 0.0)
		hop_lv1.add_child(l1_hoop)
	var l1_pipe := _make_cyl(0.16, 0.16, 1.4, copper_mat)
	l1_pipe.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	l1_pipe.position = Vector3(1.1, 1.6, 0.0)
	hop_lv1.add_child(l1_pipe)

	# Lv.2 Right Copper Settling Tank with Hemispherical Dome & Gauge
	var hop_lv2 := Node3D.new()
	hop_lv2.position = Vector3(3.15, 0.0, 0.0)
	hop_root.add_child(hop_lv2)
	var lv2_tank := _make_cyl(1.12, 1.12, 2.65, copper_mat)
	lv2_tank.position = Vector3(0.0, 1.80, 0.0)
	hop_lv2.add_child(lv2_tank)
	var lv2_dome := _make_sphere(1.08, brass_mat)
	lv2_dome.position = Vector3(0.0, 3.05, 0.0)
	hop_lv2.add_child(lv2_dome)
	for l2_y: float in [1.1, 2.4]:
		var l2_band := _make_cyl(1.16, 1.16, 0.14, iron_mat)
		l2_band.position = Vector3(0.0, l2_y, 0.0)
		hop_lv2.add_child(l2_band)

	# Lv.3 Elevated Canopy Hat-Roof on 4 open brass posts so top agitator stays clearly visible!
	var hop_lv3 := Node3D.new()
	hop_lv3.position = Vector3(0.0, 6.25, 0.0)
	hop_root.add_child(hop_lv3)
	for cp_i in 4:
		var cp_ang: float = float(cp_i) * PI * 0.5 + PI * 0.25
		var c_post := _make_cyl(0.08, 0.08, 1.35, brass_mat)
		c_post.position = Vector3(cos(cp_ang) * 1.85, -1.25, sin(cp_ang) * 1.85)
		hop_lv3.add_child(c_post)
	var lv3_cone := _make_cyl(0.22, 2.65, 1.45, slate_roof)
	hop_lv3.add_child(lv3_cone)
	var lv3_rim := _make_cyl(2.68, 2.68, 0.18, brass_mat)
	lv3_rim.position = Vector3(0.0, -0.65, 0.0)
	hop_lv3.add_child(lv3_rim)
	var lv3_finial := _make_sphere(0.28, brass_mat)
	lv3_finial.position = Vector3(0.0, 0.88, 0.0)
	hop_lv3.add_child(lv3_finial)

	var hop_label := _make_label_3d("HOPPER")
	hop_label.position = Vector3(0.0, 6.7, 0.0)
	hop_label.visible = false
	hop_root.add_child(hop_label)
	var hop_cnc := _make_cnc_status_mast_3d(0.75)
	(hop_cnc["root"] as Node3D).position = Vector3(1.62, 4.96, 1.02)
	hop_root.add_child(hop_cnc["root"])
	var hop_zoo_tiers := _attach_zoo_tiers(hop_root, "silo_hopper", 0.82, Vector3.ZERO, true)
	hop_cud.visible = false
	hop_ball.visible = false
	sluice_wheel.visible = false
	hop_vat.visible = false
	intake_elbow.visible = false
	auger_box.visible = false
	hop_agitator.visible = false
	extrude_loaf.visible = false
	_hopper_group = {
		"root": hop_root, "pad": hop_pad, "cud": hop_cud, "ball": hop_ball,
		"wheel": sluice_wheel, "vat": hop_vat, "elbow": intake_elbow, "auger": auger_box,
		"agitator": hop_agitator, "rollers": hop_rollers, "cutter": hop_cutter, "extrude": extrude_loaf,
		"lv1": hop_lv1, "lv2": hop_lv2, "lv3": hop_lv3, "cnc_mast": hop_cnc, "label": hop_label,
		"zoo_tiers": hop_zoo_tiers,
	}

	# 3. 3D Cleated Conveyor Belt (Hidden legacy group kept for dictionary compatibility)
	var belt_root := Node3D.new()
	belt_root.visible = false
	_mill_root.add_child(belt_root)
	var belt_beam := _make_box(Vector3(14.0, 0.42, 1.4), oak_mat)
	belt_root.add_child(belt_beam)
	var belt_track := _make_box(Vector3(13.8, 0.16, 1.05), slate_dark)
	belt_track.position = Vector3(0.0, 0.24, 0.0)
	belt_root.add_child(belt_track)
	var belt_lv1_catwalk := _make_box(Vector3(14.0, 0.22, 2.3), oak_mat)
	belt_root.add_child(belt_lv1_catwalk)
	var belt_lv2_gear := _make_cyl(0.85, 0.85, 0.35, brass_mat)
	belt_root.add_child(belt_lv2_gear)
	var belt_lv3_canopy := _make_box(Vector3(12.5, 0.25, 2.2), sage_iron)
	belt_root.add_child(belt_lv3_canopy)
	var belt_lumps_nodes: Array = []
	for k in 8:
		var lump := _make_pressed_cud_cake_3d()
		lump.visible = false
		belt_root.add_child(lump)
		belt_lumps_nodes.append(lump)
	var belt_label := _make_label_3d("BELT")
	belt_label.visible = false
	belt_root.add_child(belt_label)
	_belt_group = {
		"root": belt_root, "beam": belt_beam, "track": belt_track,
		"lv1": belt_lv1_catwalk, "lv2": belt_lv2_gear, "lv3": belt_lv3_canopy,
		"lumps": belt_lumps_nodes, "label": belt_label,
	}

	# 4. 3D Industrial Ghibli Steam-Press Baler (Corner H-Beam Columns, Riveted Ribbed Chamber,
	#    Twin Chrome Hydraulic Piston Cylinders, 6-Spoke Flywheel + Drive Belt, Pressure Gauge & Discharge Chute!)
	var bal_root := Node3D.new()
	_mill_root.add_child(bal_root)
	var bal_pad := _make_box(Vector3(6.8, 0.26, 5.0), _mat(Color(0.76, 0.70, 0.58)))
	bal_pad.position = Vector3(0.0, 0.13, 0.0)
	bal_root.add_child(bal_pad)
	var bal_plinth := _make_box(Vector3(5.2, 0.24, 3.8), stone_mat)
	bal_plinth.position = Vector3(0.0, 0.35, 0.0)
	bal_root.add_child(bal_plinth)
	var bal_body := _make_box(Vector3(4.3, 4.0, 3.2), sage_iron)
	bal_body.position = Vector3(0.0, 2.25, 0.0)
	bal_root.add_child(bal_body)
	# 4 Heavy Corner Iron H-Beam Columns & 3 Horizontal Riveted Reinforcement Ribs
	for bx: float in [-2.12, 2.12]:
		for bz: float in [-1.58, 1.58]:
			var col_beam := _make_box(Vector3(0.32, 4.25, 0.32), iron_mat)
			col_beam.position = Vector3(bx, 2.32, bz)
			bal_root.add_child(col_beam)
	for rib_y: float in [1.15, 2.25, 3.35]:
		var h_rib := _make_box(Vector3(4.48, 0.16, 3.36), brass_mat)
		h_rib.position = Vector3(0.0, rib_y, 0.0)
		bal_root.add_child(h_rib)
	# Front Compression Chamber Recess, Guide Rails & Side Roller Output Chute
	var chamber_back := _make_box(Vector3(2.15, 2.45, 0.28), _mat(Color(0.18, 0.22, 0.19)))
	chamber_back.position = Vector3(0.35, 2.15, 1.52)
	bal_root.add_child(chamber_back)
	for guide_x: float in [-0.68, 1.38]:
		var guide := _make_box(Vector3(0.16, 2.55, 0.36), iron_mat)
		guide.position = Vector3(guide_x, 2.18, 1.58)
		bal_root.add_child(guide)
	var out_chute := _make_box(Vector3(1.55, 0.28, 1.35), oak_mat)
	out_chute.position = Vector3(2.65, 1.12, 0.0)
	out_chute.rotation_degrees = Vector3(0.0, 0.0, -16.0)
	bal_root.add_child(out_chute)

	var bal_crown := _make_box(Vector3(4.75, 0.52, 3.65), brass_mat)
	bal_crown.position = Vector3(0.0, 4.42, 0.0)
	_attach_mad_science_coil_3d(bal_root, Vector3(-1.65, 4.65, -1.15), 0.95, Color(1.0, 0.72, 0.24))
	bal_root.add_child(bal_crown)
	for pist_x: float in [-0.15, 0.85]:
		var cyl_housing := _make_cyl(0.28, 0.28, 1.25, copper_mat)
		cyl_housing.position = Vector3(pist_x, 4.95, 1.15)
		bal_root.add_child(cyl_housing)

	# Hydraulic Ram Assembly with Twin Chrome Piston Rods
	var bal_ram := Node3D.new()
	bal_ram.position = Vector3(0.35, 3.2, 1.55)
	bal_root.add_child(bal_ram)
	var ram_plate := _make_box(Vector3(1.88, 0.38, 1.85), brass_mat)
	bal_ram.add_child(ram_plate)
	var ram_teeth := _make_box(Vector3(1.76, 0.14, 1.72), iron_mat)
	ram_teeth.position = Vector3(0.0, -0.22, 0.0)
	bal_ram.add_child(ram_teeth)
	for rod_x: float in [-0.50, 0.50]:
		var p_rod := _make_cyl(0.12, 0.12, 1.85, _mat(Color(0.86, 0.89, 0.92), 0.25))
		p_rod.position = Vector3(rod_x, 0.95, -0.35)
		bal_ram.add_child(p_rod)

	# Stage 3: Cured Golden-Sage Brick being compressed inside the Steam Baler + Twin Side-Compression Jaws + Ejecting Bale
	var bal_cud := _make_box(Vector3(1.65, 1.18, 1.65), _mat(Color(0.74, 0.72, 0.40)))
	bal_cud.position = Vector3(0.35, 1.58, 1.55)
	bal_root.add_child(bal_cud)
	var jaw_l := _make_box(Vector3(0.24, 1.12, 1.72), brass_mat)
	jaw_l.position = Vector3(-0.72, 1.58, 1.55)
	bal_root.add_child(jaw_l)
	var jaw_r := _make_box(Vector3(0.24, 1.12, 1.72), brass_mat)
	jaw_r.position = Vector3(1.42, 1.58, 1.55)
	bal_root.add_child(jaw_r)
	var bal_eject := _make_compressed_bale_3d()
	bal_eject.position = Vector3(2.25, 1.38, 0.0)
	bal_root.add_child(bal_eject)

	# 6-Spoke Crimson & Brass Flywheel + Drive Belt Pulley + Pressure Gauge Dial
	var bal_wheel := Node3D.new()
	bal_wheel.position = Vector3(-1.45, 2.35, 1.78)
	bal_root.add_child(bal_wheel)
	var fw_rim := _make_cyl(1.32, 1.32, 0.34, _mat(Color(0.76, 0.33, 0.26), 0.42))
	fw_rim.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	bal_wheel.add_child(fw_rim)
	var fw_hub := _make_cyl(0.38, 0.38, 0.44, brass_mat)
	fw_hub.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	bal_wheel.add_child(fw_hub)
	for sp_i in 3:
		var spoke := _make_box(Vector3(2.42, 0.18, 0.40), brass_mat)
		spoke.rotation.z = float(sp_i) * PI / 3.0
		bal_wheel.add_child(spoke)
	var b_gauge := _make_cyl(0.36, 0.36, 0.16, cream_trim)
	b_gauge.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	b_gauge.position = Vector3(-1.45, 3.82, 1.72)
	bal_root.add_child(b_gauge)
	# Leather Drive-Belt Strap, Brass Steam Whistle & Rivet Studs on the Hydraulic Baler
	var drive_strap := _make_box(Vector3(0.18, 2.15, 0.24), oak_dark)
	drive_strap.position = Vector3(-1.05, 3.25, 1.76)
	drive_strap.rotation_degrees = Vector3(0.0, 0.0, -24.0)
	bal_root.add_child(drive_strap)
	for rv_i in 5:
		var rv_stud := _make_sphere(0.07, brass_mat)
		rv_stud.position = Vector3(-1.60 + float(rv_i) * 0.80, 4.42, 1.84)
		bal_root.add_child(rv_stud)

	# Lv.1 Riveted Copper Potbelly Steam Boiler with Firebox Door & Steam Pipe
	var bal_lv1 := Node3D.new()
	bal_lv1.position = Vector3(-3.35, 0.0, 0.0)
	bal_root.add_child(bal_lv1)
	var b1_body := _make_cyl(1.18, 1.18, 3.25, copper_mat)
	b1_body.position = Vector3(0.0, 1.85, 0.0)
	bal_lv1.add_child(b1_body)
	var b1_dome := _make_sphere(1.14, brass_mat)
	b1_dome.position = Vector3(0.0, 3.42, 0.0)
	bal_lv1.add_child(b1_dome)
	for b1_y: float in [1.05, 2.05, 2.95]:
		var b1_ring := _make_cyl(1.22, 1.22, 0.14, iron_mat)
		b1_ring.position = Vector3(0.0, b1_y, 0.0)
		bal_lv1.add_child(b1_ring)
	var firebox_glow := _make_box(Vector3(0.68, 0.58, 0.26), glow_amber)
	firebox_glow.position = Vector3(0.0, 0.95, 1.08)
	bal_lv1.add_child(firebox_glow)

	# Lv.2 Tall Banded Brick-and-Brass Smokestack
	var bal_lv2 := Node3D.new()
	bal_lv2.position = Vector3(1.15, 5.65, -0.45)
	bal_root.add_child(bal_lv2)
	var stack_tube := _make_cyl(0.44, 0.56, 3.1, _mat(Color(0.56, 0.25, 0.20)))
	bal_lv2.add_child(stack_tube)
	var stack_crown := _make_cyl(0.58, 0.46, 0.36, brass_mat)
	stack_crown.position = Vector3(0.0, 1.48, 0.0)
	bal_lv2.add_child(stack_crown)
	for st_y: float in [-0.8, 0.2, 1.0]:
		var st_band := _make_cyl(0.53, 0.53, 0.12, brass_mat)
		st_band.position = Vector3(0.0, st_y, 0.0)
		bal_lv2.add_child(st_band)

	# Lv.3 Twin Overhead Brass Steam Accumulator Domes with Manifold Pipe
	var bal_lv3 := Node3D.new()
	bal_lv3.position = Vector3(-0.55, 4.95, 0.0)
	bal_root.add_child(bal_lv3)
	var d_main := _make_sphere(1.06, brass_mat)
	bal_lv3.add_child(d_main)
	var d_aux := _make_sphere(0.76, copper_mat)
	d_aux.position = Vector3(1.45, -0.18, 0.0)
	bal_lv3.add_child(d_aux)
	var d_pipe := _make_cyl(0.16, 0.16, 1.6, brass_mat)
	d_pipe.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	d_pipe.position = Vector3(0.75, 0.25, 0.0)
	bal_lv3.add_child(d_pipe)

	var bal_label := _make_label_3d("BALER")
	bal_label.position = Vector3(0.0, 6.9, 0.0)
	bal_label.visible = false
	bal_root.add_child(bal_label)
	var bal_cnc := _make_cnc_status_mast_3d(0.75)
	(bal_cnc["root"] as Node3D).position = Vector3(1.85, 4.68, 1.35)
	bal_root.add_child(bal_cnc["root"])
	var bal_zoo_tiers := _attach_zoo_tiers(bal_root, "baler", 0.84, Vector3.ZERO, true)
	_baler_group = {
		"root": bal_root, "pad": bal_pad, "ram": bal_ram, "cud": bal_cud, "wheel": bal_wheel,
		"jaw_l": jaw_l, "jaw_r": jaw_r, "eject_bale": bal_eject,
		"lv1": bal_lv1, "lv2": bal_lv2, "lv3": bal_lv3, "cnc_mast": bal_cnc, "label": bal_label,
		"zoo_tiers": bal_zoo_tiers,
	}

	# 5. 3D Planked Timber Loading Dock (Timber Pilings, Rubber Dock Bumpers, Side Stairs,
	#    Safety Railings, Platform Weigh Scale, Jib Crane, Truss Awning & Tally Booth!)
	var dock_root := Node3D.new()
	_mill_root.add_child(dock_root)
	var dock_pad := _make_box(Vector3(7.6, 0.24, 5.4), _mat(Color(0.76, 0.70, 0.58)))
	dock_pad.position = Vector3(0.0, 0.12, 0.0)
	dock_root.add_child(dock_pad)
	var dock_deck := _make_box(Vector3(6.6, 0.98, 4.0), oak_mat)
	dock_deck.position = Vector3(0.0, 0.60, 0.0)
	dock_root.add_child(dock_deck)
	# Planked deck board seams, front timber pilings & rubber truck bumpers
	for p_i in 7:
		var seam := _make_box(Vector3(6.56, 0.04, 0.06), oak_dark)
		seam.position = Vector3(0.0, 1.10, -1.75 + float(p_i) * 0.58)
		dock_root.add_child(seam)
	for pil_x: float in [-3.0, -1.5, 0.0, 1.5, 3.0]:
		var piling := _make_cyl(0.22, 0.24, 1.18, oak_dark)
		piling.position = Vector3(pil_x, 0.60, 2.02)
		dock_root.add_child(piling)
		var bumper := _make_box(Vector3(0.36, 0.55, 0.22), iron_mat)
		bumper.position = Vector3(pil_x, 0.72, 2.16)
		dock_root.add_child(bumper)
	# Side 4-step wooden staircase & Rear safety railing
	for st_i in 4:
		var step_b := _make_box(Vector3(0.75, 0.22, 1.25), oak_mat)
		step_b.position = Vector3(-3.65 - float(st_i) * 0.32, 0.88 - float(st_i) * 0.22, 0.85)
		dock_root.add_child(step_b)
	for r_post_x: float in [-3.1, -1.1, 0.9]:
		var rp := _make_box(Vector3(0.16, 1.05, 0.16), oak_dark)
		rp.position = Vector3(r_post_x, 1.58, -1.88)
		dock_root.add_child(rp)
	var rear_rail := _make_box(Vector3(4.3, 0.12, 0.14), oak_mat)
	rear_rail.position = Vector3(-1.1, 2.02, -1.88)
	dock_root.add_child(rear_rail)
	# Cast-Iron Platform Weigh Scale with Brass Dial Stand
	var scale_pad := _make_box(Vector3(1.35, 0.08, 1.15), iron_mat)
	scale_pad.position = Vector3(-2.35, 1.12, 0.65)
	dock_root.add_child(scale_pad)
	var scale_neck := _make_cyl(0.08, 0.10, 1.25, iron_mat)
	scale_neck.position = Vector3(-2.35, 1.72, 0.12)
	dock_root.add_child(scale_neck)
	var scale_dial := _make_cyl(0.32, 0.32, 0.12, brass_mat)
	scale_dial.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	scale_dial.position = Vector3(-2.35, 2.38, 0.12)
	dock_root.add_child(scale_dial)
	# Dockside Brass Dispatch Bell (large, freestanding gantry clear of the dock), Coiled Mooring Rope & Stacked Shipping Crates
	var dock_bell_post := _make_cyl(0.10, 0.12, 2.85, oak_dark)
	dock_bell_post.position = Vector3(5.25, 1.425, 3.15)
	dock_root.add_child(dock_bell_post)
	var dock_bell_arm := _make_box(Vector3(0.75, 0.14, 0.16), brass_mat)
	dock_bell_arm.position = Vector3(5.55, 2.75, 3.15)
	dock_root.add_child(dock_bell_arm)
	var dock_bell_brace := _make_box(Vector3(0.55, 0.10, 0.10), iron_mat)
	dock_bell_brace.position = Vector3(5.42, 2.48, 3.15)
	dock_bell_brace.rotation_degrees = Vector3(0.0, 0.0, 42.0)
	dock_root.add_child(dock_bell_brace)
	var dock_bell_piv := Node3D.new()
	dock_bell_piv.position = Vector3(5.82, 2.70, 3.15)
	dock_root.add_child(dock_bell_piv)
	var dock_bell := _make_cyl(0.16, 0.36, 0.52, brass_mat)
	dock_bell.position = Vector3(0.0, -0.28, 0.0)
	dock_bell_piv.add_child(dock_bell)
	var dock_clapper := _make_sphere(0.11, iron_mat)
	dock_clapper.position = Vector3(0.0, -0.54, 0.0)
	dock_bell_piv.add_child(dock_clapper)
	var dock_rope := _make_cyl(0.03, 0.03, 1.45, _mat(Color(0.84, 0.74, 0.48), 0.90))
	dock_rope.position = Vector3(0.0, -1.05, 0.0)
	dock_bell_piv.add_child(dock_rope)
	var rope_coil := _make_cyl(0.32, 0.34, 0.22, _mat(Color(0.82, 0.72, 0.48), 0.85))
	rope_coil.position = Vector3(-2.85, 1.20, 1.55)
	dock_root.add_child(rope_coil)

	# Lv.1 Swiveling Timber & Iron Jib Crane with Diagonal Strut & Cargo Hook
	var dock_lv1_crane := Node3D.new()
	dock_lv1_crane.position = Vector3(-2.85, 2.45, -1.25)
	dock_root.add_child(dock_lv1_crane)
	var c_mast := _make_cyl(0.20, 0.24, 3.85, oak_dark)
	dock_lv1_crane.add_child(c_mast)
	var crane_arm := _make_box(Vector3(2.85, 0.22, 0.22), oak_mat)
	crane_arm.position = Vector3(1.30, 1.72, 0.0)
	dock_lv1_crane.add_child(crane_arm)
	var crane_strut := _make_box(Vector3(1.95, 0.16, 0.16), iron_mat)
	crane_strut.position = Vector3(0.82, 0.98, 0.0)
	crane_strut.rotation_degrees = Vector3(0.0, 0.0, 38.0)
	dock_lv1_crane.add_child(crane_strut)
	var crane_cable := _make_cyl(0.035, 0.035, 1.35, iron_mat)
	crane_cable.position = Vector3(2.45, 1.02, 0.0)
	dock_lv1_crane.add_child(crane_cable)
	var crane_hook := _make_sphere(0.18, brass_mat)
	crane_hook.position = Vector3(2.45, 0.32, 0.0)
	dock_lv1_crane.add_child(crane_hook)
	var crane_bale := _make_bale_3d()
	crane_bale.scale = Vector3.ONE * 0.85
	crane_bale.position = Vector3(0.0, -0.52, 0.0)
	crane_hook.add_child(crane_bale)

	# Lv.2 Corrugated Sage-Tin & Timber Truss Canopy Roof with Corner Posts & Lanterns
	var dock_lv2_awning := Node3D.new()
	dock_lv2_awning.position = Vector3(0.0, 3.95, 0.0)
	dock_root.add_child(dock_lv2_awning)
	var aw_deck := _make_box(Vector3(6.8, 0.28, 4.2), sage_iron)
	dock_lv2_awning.add_child(aw_deck)
	var aw_ridge := _make_box(Vector3(6.9, 0.22, 1.8), slate_roof)
	aw_ridge.position = Vector3(0.0, 0.22, 0.0)
	dock_lv2_awning.add_child(aw_ridge)
	for ap_x: float in [-3.05, 3.05]:
		for ap_z: float in [-1.75, 1.75]:
			var a_post := _make_box(Vector3(0.20, 2.95, 0.20), oak_dark)
			a_post.position = Vector3(ap_x, -1.48, ap_z)
			dock_lv2_awning.add_child(a_post)

	# Lv.3 Clapboard Dockmaster's Tally Booth with Peaked Roof & Window
	var dock_lv3_booth := Node3D.new()
	dock_lv3_booth.position = Vector3(2.55, 2.15, -0.85)
	dock_root.add_child(dock_lv3_booth)
	var b_hut := _make_box(Vector3(1.85, 2.35, 1.85), barn_red)
	dock_lv3_booth.add_child(b_hut)
	var b_hut_roof := _make_box(Vector3(2.15, 0.28, 2.15), slate_roof)
	b_hut_roof.position = Vector3(0.0, 1.28, 0.0)
	dock_lv3_booth.add_child(b_hut_roof)
	var b_hut_win := _make_box(Vector3(0.95, 0.78, 1.92), glow_amber)
	b_hut_win.position = Vector3(-0.15, 0.28, 0.0)
	dock_lv3_booth.add_child(b_hut_win)

	var dock_bale_nodes: Array = []
	for k in 12:
		var b_node := _make_bale_3d()
		b_node.visible = false
		dock_root.add_child(b_node)
		dock_bale_nodes.append(b_node)
	var dock_label := _make_label_3d("DOCK")
	dock_label.position = Vector3(0.0, 5.2, 0.0)
	dock_label.visible = false
	dock_root.add_child(dock_label)
	var dock_cnc := _make_cnc_status_mast_3d(2.65)
	(dock_cnc["root"] as Node3D).position = Vector3(3.52, 0.24, 2.18)
	dock_root.add_child(dock_cnc["root"])
	var dock_zoo_tiers := _attach_zoo_tiers(dock_root, "dock", 0.84, Vector3.ZERO, true)
	dock_bell_piv.set_meta("keep_with_zoo", true)
	for db_n: Node3D in dock_bale_nodes:
		db_n.set_meta("keep_with_zoo", true)
	var dock_chute := _load_normalized_asset("res://assets/models/kept_poly_pixel/Conveyor.glb", 3.2, Vector3(0.0, 90.0, 0.0), 0.15)
	if dock_chute != null:
		dock_chute.set_meta("keep_with_zoo", true)
		dock_chute.position = Vector3(-2.6, 0.0, 0.0)
		dock_root.add_child(dock_chute)
	var crane_t2 := _load_normalized_asset("res://assets/models/kept_poly_pixel/Crane_1.glb", 4.8, Vector3.ZERO, 0.0)
	if crane_t2 != null:
		crane_t2.position = Vector3(-1.8, 0.0, -2.2)
		dock_lv2_awning.add_child(crane_t2)
	var crane_t3 := _load_normalized_asset("res://assets/models/kept_poly_pixel/Crane_2.glb", 5.6, Vector3.ZERO, 0.0)
	if crane_t3 != null:
		crane_t3.position = Vector3(1.8, 0.0, -2.4)
		dock_lv3_booth.add_child(crane_t3)
	# Tier 4-5 Multi-Bay Freight Extensions (Bay 2 & Bay 3 canopies + parked fleet trucks + Heavy Crane)
	var dock_lv4_bay2 := Node3D.new()
	dock_lv4_bay2.position = Vector3(0.0, 0.0, -5.8)
	dock_lv4_bay2.visible = false
	var crane_t4 := _load_normalized_asset("res://assets/models/kept_poly_pixel/Crane_3.glb", 6.4, Vector3.ZERO, 0.0)
	if crane_t4 != null:
		crane_t4.position = Vector3(-1.5, 0.0, -1.8)
		dock_lv4_bay2.add_child(crane_t4)
	var bay2_canopy := _make_box(Vector3(5.6, 0.25, 4.4), oak_mat)
	bay2_canopy.position = Vector3(0.0, 3.8, 0.0)
	dock_lv4_bay2.add_child(bay2_canopy)
	var bay2_trk := _load_normalized_asset("res://assets/models/kept_poly_pixel/Cargo_Truck.glb", 5.8, Vector3(0.0, 90.0, 0.0), 0.04)
	if bay2_trk != null:
		bay2_trk.position = Vector3(2.8, 0.0, 0.0)
		dock_lv4_bay2.add_child(bay2_trk)
	dock_root.add_child(dock_lv4_bay2)
	var dock_lv5_bay3 := Node3D.new()
	dock_lv5_bay3.position = Vector3(0.0, 0.0, 5.8)
	dock_lv5_bay3.visible = false
	var bay3_canopy := _make_box(Vector3(5.6, 0.25, 4.4), brass_mat)
	bay3_canopy.position = Vector3(0.0, 3.8, 0.0)
	dock_lv5_bay3.add_child(bay3_canopy)
	var bay3_trk := _load_normalized_asset("res://assets/models/kept_poly_pixel/Space_Truck.glb", 5.2, Vector3(0.0, 90.0, 0.0), 0.04)
	if bay3_trk != null:
		bay3_trk.position = Vector3(2.8, 0.0, 0.0)
		dock_lv5_bay3.add_child(bay3_trk)
	dock_root.add_child(dock_lv5_bay3)
	_dock_group = {
		"root": dock_root, "pad": dock_pad, "deck": dock_deck,
		"lv1": dock_lv1_crane, "lv2": dock_lv2_awning, "lv3": dock_lv3_booth,
		"lv4_bay2": dock_lv4_bay2, "lv5_bay3": dock_lv5_bay3,
		"crane_cable": crane_cable, "crane_hook": crane_hook, "crane_bale": crane_bale, "scale_dial": scale_dial,
		"bell": dock_bell_piv, "bell_offset": Vector3(5.65, 2.25, 3.15), "bales": dock_bale_nodes, "cnc_mast": dock_cnc, "label": dock_label,
		"zoo_tiers": dock_zoo_tiers,
	}

	# 6. 3D 1930s Ghibli Farm Lorry with Sprung Chassis, Unsprung Axles/Leaf-Springs/Dual Rear Tires/Steerable Front Wheels,
	#    Single Open-Back Timber Stake Bed, Detailed Cab Interior, Louvered Hood, Mirrors, Horn & Toolboxes!
	var trk_root := Node3D.new()
	_mill_root.add_child(trk_root)
	var trk_body := Node3D.new()
	trk_root.add_child(trk_body)

	# Unsprung Front & Rear Axles + Differential Pumpkin + Leaf Springs + Grounded Wheels (wheel bottom = y 0.00 on trk_root)
	var rear_axle := _make_cyl(0.11, 0.11, 2.75, iron_mat)
	rear_axle.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	rear_axle.position = Vector3(-2.15, 0.65, 0.0)
	trk_root.add_child(rear_axle)
	var rear_diff := _make_sphere(0.28, iron_mat)
	rear_diff.position = Vector3(-2.15, 0.65, 0.0)
	trk_root.add_child(rear_diff)
	var front_axle := _make_cyl(0.095, 0.095, 2.58, iron_mat)
	front_axle.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	front_axle.position = Vector3(2.45, 0.65, 0.0)
	trk_root.add_child(front_axle)
	for ls_x: float in [-2.15, 2.45]:
		for ls_z: float in [-0.76, 0.76]:
			var leaf_sp := _make_box(Vector3(1.18, 0.14, 0.12), iron_mat)
			leaf_sp.position = Vector3(ls_x, 0.77, ls_z)
			trk_root.add_child(leaf_sp)
			var u_clamp := _make_box(Vector3(0.18, 0.24, 0.16), brass_mat)
			u_clamp.position = Vector3(ls_x, 0.71, ls_z)
			trk_root.add_child(u_clamp)

	var tire_mat: ShaderMaterial = _mat(Color(0.17, 0.18, 0.19), 0.78)
	var rim_mat: ShaderMaterial = _mat(Color(0.76, 0.34, 0.28), 0.42)
	var trk_wheels: Array = []
	var front_steers: Array = []
	# Rear Dually Wheels (paired inner + outer tires per side)
	for rwz_s: float in [-1.0, 1.0]:
		var rw_pivot := Node3D.new()
		rw_pivot.position = Vector3(-2.15, 0.65, rwz_s * 1.24)
		trk_body.add_child(rw_pivot)
		for d_off: float in [-0.18, 0.18]:
			var tire_r := _make_cyl(0.65, 0.65, 0.30, tire_mat)
			tire_r.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			tire_r.position = Vector3(0.0, 0.0, rwz_s * d_off)
			rw_pivot.add_child(tire_r)
		for tr_i in 6:
			var t_ang: float = float(tr_i) * PI / 3.0
			var lug := _make_box(Vector3(0.14, 1.32, 0.56), tire_mat)
			lug.rotation.z = t_ang
			rw_pivot.add_child(lug)
		var dish_r := _make_cyl(0.38, 0.38, 0.68, rim_mat)
		dish_r.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		rw_pivot.add_child(dish_r)
		var hub_r := _make_cyl(0.20, 0.22, 0.76, brass_mat)
		hub_r.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		rw_pivot.add_child(hub_r)
		for sp_i in 2:
			var w_spoke := _make_box(Vector3(0.64, 0.10, 0.74), brass_mat)
			w_spoke.rotation.z = float(sp_i) * PI * 0.5
			rw_pivot.add_child(w_spoke)
		trk_wheels.append(rw_pivot)
	# Steerable Front Wheels with knuckles & tread
	for fwz_s: float in [-1.0, 1.0]:
		var steer_piv := Node3D.new()
		steer_piv.position = Vector3(2.45, 0.65, fwz_s * 1.26)
		trk_body.add_child(steer_piv)
		front_steers.append(steer_piv)
		var fw_pivot := Node3D.new()
		steer_piv.add_child(fw_pivot)
		var tire_f := _make_cyl(0.65, 0.65, 0.36, tire_mat)
		tire_f.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		fw_pivot.add_child(tire_f)
		for tr_i in 6:
			var lug_f := _make_box(Vector3(0.12, 1.31, 0.28), tire_mat)
			lug_f.rotation.z = float(tr_i) * PI / 3.0
			fw_pivot.add_child(lug_f)
		var dish_f := _make_cyl(0.36, 0.36, 0.40, rim_mat)
		dish_f.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		fw_pivot.add_child(dish_f)
		var hub_f := _make_cyl(0.18, 0.20, 0.46, brass_mat)
		hub_f.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		fw_pivot.add_child(hub_f)
		for sp_i in 2:
			var fw_sp := _make_box(Vector3(0.60, 0.10, 0.44), brass_mat)
			fw_sp.rotation.z = float(sp_i) * PI * 0.5
			fw_pivot.add_child(fw_sp)
		trk_wheels.append(fw_pivot)

	# Sprung Frame Chassis, Rails, Front Bumper, Crank Handle & Arched Wheel Fenders
	var trk_chassis := _make_box(Vector3(7.6, 0.24, 1.88), iron_mat)
	trk_chassis.position = Vector3(0.30, 0.86, 0.0)
	trk_body.add_child(trk_chassis)
	for rail_z: float in [-0.76, 0.76]:
		var f_rail := _make_box(Vector3(7.9, 0.20, 0.16), iron_mat)
		f_rail.position = Vector3(0.32, 0.84, rail_z)
		trk_body.add_child(f_rail)
	var trk_bumper := _make_box(Vector3(0.24, 0.24, 2.74), brass_mat)
	trk_bumper.position = Vector3(4.24, 0.84, 0.0)
	trk_body.add_child(trk_bumper)
	var crank_shaft := _make_cyl(0.04, 0.04, 0.32, iron_mat)
	crank_shaft.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	crank_shaft.position = Vector3(4.26, 0.94, 0.0)
	trk_body.add_child(crank_shaft)
	var crank_arm := _make_box(Vector3(0.06, 0.28, 0.06), brass_mat)
	crank_arm.position = Vector3(4.42, 0.82, 0.0)
	trk_body.add_child(crank_arm)
	for fx: float in [-2.15, 2.45]:
		for fz_s: float in [-1.0, 1.0]:
			var f_z: float = fz_s * 1.32
			var f_top := _make_box(Vector3(1.18, 0.14, 0.54), barn_red_dark)
			f_top.position = Vector3(fx, 1.46, f_z)
			trk_body.add_child(f_top)
			var f_fore := _make_box(Vector3(0.68, 0.14, 0.54), barn_red_dark)
			f_fore.position = Vector3(fx + 0.76, 1.24, f_z)
			f_fore.rotation_degrees = Vector3(0.0, 0.0, -36.0)
			trk_body.add_child(f_fore)
			var f_aft := _make_box(Vector3(0.68, 0.14, 0.54), barn_red_dark)
			f_aft.position = Vector3(fx - 0.76, 1.24, f_z)
			f_aft.rotation_degrees = Vector3(0.0, 0.0, 36.0)
			trk_body.add_child(f_aft)

	# Single Open-Top, Open-Back Timber Stake Flatbed at the back (with Mudflaps, Chains, Toolbox & Spare Tire)
	var trk_flatbed_root := Node3D.new()
	trk_flatbed_root.position = Vector3(0.65, 0.0, 0.0)
	trk_body.add_child(trk_flatbed_root)
	var trk_bed := _make_box(Vector3(4.42, 0.34, 2.74), oak_mat)
	trk_bed.position = Vector3(-1.90, 1.06, 0.0)
	trk_flatbed_root.add_child(trk_bed)
	var trk_bed_floor := _make_box(Vector3(4.22, 0.06, 2.44), oak_dark)
	trk_bed_floor.position = Vector3(-1.92, 1.24, 0.0)
	trk_flatbed_root.add_child(trk_bed_floor)
	for pk_i in 5:
		var b_seam := _make_box(Vector3(4.18, 0.02, 0.04), iron_mat)
		b_seam.position = Vector3(-1.92, 1.27, -0.92 + float(pk_i) * 0.46)
		trk_flatbed_root.add_child(b_seam)
	var trk_headboard := _make_box(Vector3(0.14, 1.02, 2.70), oak_dark)
	trk_headboard.position = Vector3(0.22, 1.66, 0.0)
	trk_flatbed_root.add_child(trk_headboard)
	var trk_tail_lamps: Array = []
	for side_z: float in [-1.29, 1.29]:
		for rail_h: float in [1.44, 1.76]:
			var s_rail := _make_box(Vector3(4.32, 0.12, 0.10), oak_mat)
			s_rail.position = Vector3(-1.90, rail_h, side_z)
			trk_flatbed_root.add_child(s_rail)
		for st_x: float in [-3.92, -2.57, -1.23, 0.08]:
			var stake := _make_box(Vector3(0.14, 0.84, 0.14), oak_dark)
			stake.position = Vector3(st_x, 1.56, side_z)
			trk_flatbed_root.add_child(stake)
		var side_plaque := _make_box(Vector3(2.45, 0.26, 0.06), cream_trim)
		side_plaque.position = Vector3(-1.90, 1.60, side_z * 1.04)
		trk_flatbed_root.add_child(side_plaque)
		var tail_lamp := _make_sphere(0.12, _mat(Color(0.96, 0.18, 0.16), 0.18, 0.55))
		tail_lamp.position = Vector3(-4.12, 1.06, side_z * 0.90)
		trk_flatbed_root.add_child(tail_lamp)
		trk_tail_lamps.append(tail_lamp)
		var mudflap := _make_box(Vector3(0.06, 0.44, 0.52), tire_mat)
		mudflap.position = Vector3(-3.82, 0.72, side_z * 0.94)
		mudflap.rotation_degrees = Vector3(0.0, 0.0, 12.0)
		trk_flatbed_root.add_child(mudflap)
		var chain_hook := _make_cyl(0.05, 0.05, 0.34, iron_mat)
		chain_hook.position = Vector3(-4.06, 1.48, side_z * 0.98)
		trk_flatbed_root.add_child(chain_hook)
	# Under-bed Riveted Toolbox & Side-Mounted Spare Tire
	var toolbox := _make_box(Vector3(1.12, 0.44, 0.52), sage_iron)
	toolbox.position = Vector3(-0.75, 0.82, 1.18)
	trk_flatbed_root.add_child(toolbox)
	var toolbox_latch := _make_box(Vector3(0.22, 0.14, 0.06), brass_mat)
	toolbox_latch.position = Vector3(-0.75, 0.86, 1.46)
	trk_flatbed_root.add_child(toolbox_latch)
	var spare_tire := _make_cyl(0.54, 0.54, 0.28, tire_mat)
	spare_tire.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	spare_tire.position = Vector3(-0.75, 0.76, -1.24)
	trk_flatbed_root.add_child(spare_tire)
	var spare_hub := _make_cyl(0.24, 0.24, 0.32, brass_mat)
	spare_hub.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	spare_hub.position = Vector3(-0.75, 0.76, -1.24)
	trk_flatbed_root.add_child(spare_hub)

	# Progressive Cargo Bed Fill Layer & Side Fill Gauge inside the single open rear bed
	var trk_cargo_fill := Node3D.new()
	trk_cargo_fill.position = Vector3(-0.02, 1.28, 0.0)
	trk_cargo_fill.visible = false
	trk_flatbed_root.add_child(trk_cargo_fill)
	var cargo_mound := _make_box(Vector3(3.96, 0.68, 2.28), _mat(Color(0.56, 0.70, 0.30), 0.65))
	cargo_mound.position = Vector3(-1.98, 0.34, 0.0)
	trk_cargo_fill.add_child(cargo_mound)
	var cargo_top := _make_box(Vector3(3.84, 0.12, 2.16), _mat(Color(0.72, 0.84, 0.42), 0.55))
	cargo_top.position = Vector3(-1.98, 0.70, 0.0)
	trk_cargo_fill.add_child(cargo_top)
	var trk_fill_bar_bg := _make_box(Vector3(3.90, 0.12, 2.82), _mat(Color(0.16, 0.18, 0.14), 0.85))
	trk_fill_bar_bg.position = Vector3(-1.95, 1.08, 0.0)
	trk_flatbed_root.add_child(trk_fill_bar_bg)
	var trk_fill_bar := Node3D.new()
	trk_fill_bar.position = Vector3(0.0, 1.09, 0.0)
	trk_flatbed_root.add_child(trk_fill_bar)
	var trk_fill_bar_mesh := _make_box(Vector3(3.86, 0.14, 2.86), _mat(Color(0.52, 0.88, 0.28), 0.25))
	trk_fill_bar_mesh.position = Vector3(-1.93, 0.0, 0.0)
	trk_fill_bar.add_child(trk_fill_bar_mesh)

	# Detailed 1930s Driver's Cab (Lower Cowl, Corner Pillars, Bench Seat, Steering Wheel, Dashboard Gauges, Visor, Mirrors & Brass Horn)
	var cab_lower := _make_box(Vector3(2.24, 1.15, 2.52), barn_red)
	cab_lower.position = Vector3(1.80, 1.48, 0.0)
	trk_body.add_child(cab_lower)
	var cab_back := _make_box(Vector3(0.24, 1.12, 2.52), barn_red)
	cab_back.position = Vector3(0.80, 2.54, 0.0)
	trk_body.add_child(cab_back)
	for pz_s: float in [-1.16, 1.16]:
		var f_pillar := _make_box(Vector3(0.18, 1.12, 0.18), barn_red_dark)
		f_pillar.position = Vector3(2.82, 2.54, pz_s)
		trk_body.add_child(f_pillar)
		var m_pillar := _make_box(Vector3(0.18, 1.12, 0.16), barn_red_dark)
		m_pillar.position = Vector3(1.85, 2.54, pz_s)
		trk_body.add_child(m_pillar)
		var door_seam := _make_box(Vector3(1.06, 0.92, 0.05), cream_trim)
		door_seam.position = Vector3(2.05, 1.56, pz_s * 1.10)
		trk_body.add_child(door_seam)
		var door_handle := _make_box(Vector3(0.24, 0.07, 0.10), brass_mat)
		door_handle.position = Vector3(1.62, 1.82, pz_s * 1.12)
		trk_body.add_child(door_handle)
		var mirror_arm := _make_box(Vector3(0.08, 0.08, 0.42), iron_mat)
		mirror_arm.position = Vector3(2.74, 2.38, pz_s * 1.24)
		trk_body.add_child(mirror_arm)
		var mirror_head := _make_box(Vector3(0.10, 0.34, 0.22), brass_mat)
		mirror_head.position = Vector3(2.74, 2.52, pz_s * 1.42)
		trk_body.add_child(mirror_head)
		var clearance_l := _make_sphere(0.09, glow_amber)
		clearance_l.position = Vector3(2.94, 3.16, pz_s * 0.72)
		trk_body.add_child(clearance_l)
	var seat_bench := _make_box(Vector3(0.76, 0.34, 2.02), _mat(Color(0.46, 0.28, 0.18), 0.7))
	seat_bench.position = Vector3(1.42, 1.98, 0.0)
	trk_body.add_child(seat_bench)
	var seat_back := _make_box(Vector3(0.24, 0.72, 2.02), _mat(Color(0.42, 0.24, 0.15), 0.7))
	seat_back.position = Vector3(1.02, 2.42, 0.0)
	trk_body.add_child(seat_back)
	var steer_col := _make_cyl(0.06, 0.06, 0.78, iron_mat)
	steer_col.rotation_degrees = Vector3(0.0, 0.0, 42.0)
	steer_col.position = Vector3(2.42, 2.08, -0.46)
	trk_body.add_child(steer_col)
	var steer_rim := _make_cyl(0.32, 0.32, 0.07, oak_dark)
	steer_rim.rotation_degrees = Vector3(0.0, 0.0, 42.0)
	steer_rim.position = Vector3(2.14, 2.38, -0.46)
	trk_body.add_child(steer_rim)
	var shifter := _make_cyl(0.035, 0.04, 0.56, iron_mat)
	shifter.rotation_degrees = Vector3(0.0, 0.0, -18.0)
	shifter.position = Vector3(2.18, 2.05, 0.0)
	trk_body.add_child(shifter)
	var shift_knob := _make_sphere(0.08, brass_mat)
	shift_knob.position = Vector3(2.08, 2.34, 0.0)
	trk_body.add_child(shift_knob)
	var glass_mat: ShaderMaterial = _mat(Color(0.74, 0.88, 0.94, 0.65), 0.15, 0.4)
	var windshield := _make_box(Vector3(0.10, 0.88, 2.16), glass_mat)
	windshield.position = Vector3(2.86, 2.56, 0.0)
	trk_body.add_child(windshield)
	var ws_post := _make_box(Vector3(0.14, 0.92, 0.10), barn_red_dark)
	ws_post.position = Vector3(2.88, 2.56, 0.0)
	trk_body.add_child(ws_post)
	var cab_roof := _make_box(Vector3(2.44, 0.22, 2.66), cream_trim)
	cab_roof.position = Vector3(1.84, 3.14, 0.0)
	trk_body.add_child(cab_roof)
	var sun_visor := _make_box(Vector3(0.48, 0.10, 2.48), barn_red_dark)
	sun_visor.position = Vector3(3.16, 3.04, 0.0)
	sun_visor.rotation_degrees = Vector3(0.0, 0.0, -18.0)
	trk_body.add_child(sun_visor)
	var air_horn := _make_cyl(0.12, 0.05, 0.58, brass_mat)
	air_horn.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	air_horn.position = Vector3(2.08, 3.34, 0.72)
	trk_body.add_child(air_horn)

	# Louvered Tapered Engine Hood, Brass Radiator Grille & Straps
	var trk_nose := _make_box(Vector3(1.48, 1.24, 2.02), barn_red)
	trk_nose.position = Vector3(3.48, 1.54, 0.0)
	trk_body.add_child(trk_nose)
	var hood_crown := _make_cyl(0.98, 1.02, 1.48, barn_red)
	hood_crown.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	hood_crown.scale = Vector3(0.55, 1.0, 1.0)
	hood_crown.position = Vector3(3.48, 2.12, 0.0)
	trk_body.add_child(hood_crown)
	for lou_i in 4:
		for lou_z: float in [-1.02, 1.02]:
			var louver := _make_box(Vector3(0.10, 0.58, 0.06), iron_mat)
			louver.position = Vector3(3.04 + float(lou_i) * 0.24, 1.62, lou_z)
			trk_body.add_child(louver)
	var hood_strap := _make_box(Vector3(0.14, 0.92, 2.12), oak_dark)
	hood_strap.position = Vector3(3.74, 1.88, 0.0)
	trk_body.add_child(hood_strap)
	var radiator := _make_box(Vector3(0.22, 1.32, 1.68), brass_mat)
	radiator.position = Vector3(4.22, 1.56, 0.0)
	trk_body.add_child(radiator)
	for gr_z in [-0.54, -0.27, 0.0, 0.27, 0.54]:
		var gr_bar := _make_box(Vector3(0.26, 1.12, 0.08), iron_mat)
		gr_bar.position = Vector3(4.25, 1.56, gr_z)
		trk_body.add_child(gr_bar)
	var hood_cap := _make_sphere(0.15, brass_mat)
	hood_cap.position = Vector3(4.18, 2.34, 0.0)
	trk_body.add_child(hood_cap)

	var trk_exhaust := _make_cyl(0.11, 0.13, 1.92, iron_mat)
	trk_exhaust.position = Vector3(0.76, 2.66, -1.24)
	trk_body.add_child(trk_exhaust)
	var ex_shield := _make_cyl(0.18, 0.18, 1.18, brass_mat)
	ex_shield.position = Vector3(0.76, 2.40, -1.24)
	trk_body.add_child(ex_shield)

	for side_z: float in [-0.90, 0.90]:
		var lamp_housing := _make_cyl(0.24, 0.18, 0.30, brass_mat)
		lamp_housing.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		lamp_housing.position = Vector3(4.12, 1.54, side_z)
		trk_body.add_child(lamp_housing)
		var lamp := _make_sphere(0.22, glow_amber)
		lamp.position = Vector3(4.26, 1.54, side_z)
		trk_body.add_child(lamp)
		var step_board := _make_box(Vector3(2.05, 0.12, 0.40), oak_dark)
		step_board.position = Vector3(1.85, 0.78, side_z * 1.48)
		trk_body.add_child(step_board)

	var trk_lv1_canopy := Node3D.new()
	trk_lv1_canopy.visible = false
	trk_flatbed_root.add_child(trk_lv1_canopy)
	var trk_lv2_booster := Node3D.new()
	trk_lv2_booster.visible = false
	trk_body.add_child(trk_lv2_booster)
	var trk_lv4_trailer := Node3D.new()
	trk_lv4_trailer.visible = false
	trk_flatbed_root.add_child(trk_lv4_trailer)
	# Tier 1 Tractor, Tier 2 Tractor + Wagon, Tier 3 Cargo Truck, Tier 4+ Space Truck + Trailer
	var tractor_variant := Node3D.new()
	tractor_variant.visible = false
	var trk_tractor_glb := _load_normalized_asset("res://assets/models/kept_poly_pixel/Tractor.glb", 4.2, Vector3(0.0, 90.0, 0.0), 0.04)
	if trk_tractor_glb != null:
		tractor_variant.add_child(trk_tractor_glb)
	trk_root.add_child(tractor_variant)
	var tractor_cart_variant := Node3D.new()
	tractor_cart_variant.visible = false
	var trk_t2_glb := _load_normalized_asset("res://assets/models/kept_poly_pixel/Tractor.glb", 4.2, Vector3(0.0, 90.0, 0.0), 0.04)
	if trk_t2_glb != null:
		trk_t2_glb.position = Vector3(1.9, 0.0, 0.0)
		tractor_cart_variant.add_child(trk_t2_glb)
	var trk_wagon_glb := _load_normalized_asset("res://assets/models/kept_poly_pixel/Wagon.glb", 4.0, Vector3(0.0, 90.0, 0.0), 0.04)
	if trk_wagon_glb != null:
		trk_wagon_glb.position = Vector3(-2.1, 0.0, 0.0)
		tractor_cart_variant.add_child(trk_wagon_glb)
	trk_root.add_child(tractor_cart_variant)
	var cargo_variant := Node3D.new()
	cargo_variant.visible = false
	var cargo_glb := _load_normalized_asset("res://assets/models/kept_poly_pixel/Cargo_Truck.glb", 7.8, Vector3(0.0, 90.0, 0.0), 0.04)
	if cargo_glb != null:
		cargo_variant.add_child(cargo_glb)
	trk_root.add_child(cargo_variant)
	var space_variant := Node3D.new()
	space_variant.visible = false
	var sp_cab := _load_normalized_asset("res://assets/models/kept_poly_pixel/Space_Truck.glb", 5.2, Vector3(0.0, 90.0, 0.0), 0.04)
	if sp_cab != null:
		sp_cab.position = Vector3(1.85, 0.0, 0.0)
		space_variant.add_child(sp_cab)
	var sp_trl := _load_normalized_asset("res://assets/models/kept_poly_pixel/Space_Truck_Trailer.glb", 6.4, Vector3(0.0, 90.0, 0.0), 0.04)
	if sp_trl != null:
		sp_trl.position = Vector3(-2.45, 0.0, 0.0)
		space_variant.add_child(sp_trl)
	trk_root.add_child(space_variant)
	var trk_bale_nodes: Array = []
	for k in 12:
		var tb := _make_bale_3d()
		tb.visible = false
		trk_flatbed_root.add_child(tb)
		trk_bale_nodes.append(tb)
	var trk_label := _make_label_3d("TRUCK")
	trk_label.position = Vector3(0.0, 4.4, 0.0)
	trk_label.visible = false
	trk_root.add_child(trk_label)
	_truck_group = {
		"root": trk_root, "body": trk_body, "flatbed": trk_flatbed_root, "chassis": trk_chassis,
		"lv1": trk_lv1_canopy, "lv2": trk_lv2_booster, "lv4": trk_lv4_trailer,
		"cargo_fill": trk_cargo_fill, "fill_bar": trk_fill_bar,
		"tractor_variant": tractor_variant, "tractor_cart_variant": tractor_cart_variant, "cargo_variant": cargo_variant, "space_variant": space_variant,
		"bales": trk_bale_nodes, "label": trk_label, "exhaust": trk_exhaust,
		"wheels": trk_wheels, "front_steers": front_steers,
		"tail_lamps": trk_tail_lamps,
	}

	# 7. Placeable Yard Processing Machines (Scrubber, Fermenter, Wax Sealer) + Waterfall & Waterwheel + Hand-Placed Conveyor Pool
	_scrubber_group = _build_yard_processor_3d("scrubber", Color(0.28, 0.56, 0.52), Color(0.86, 0.70, 0.34), "CUD SCRUBBER")
	_fermenter_group = _build_yard_processor_3d("fermenter", Color(0.76, 0.45, 0.30), Color(0.46, 0.68, 0.36), "CLOVER VAT")
	_sealer_group = _build_yard_processor_3d("sealer", Color(0.74, 0.28, 0.24), Color(0.86, 0.72, 0.36), "WAX SEALER")
	_bale_hopper_group = _build_yard_processor_3d("bale_hopper", Color(0.28, 0.44, 0.58), Color(0.86, 0.72, 0.36), "BALE HOLDING HOPPER")
	# Starter 3D Wooden Packing Table (Manual Minute 0-2) + Asset Zoo Bottler & Bio-Gas Gen
	var pt_root := Node3D.new()
	_mill_root.add_child(pt_root)
	var pt_pad := ArtKit3D.make_beveled_box(Vector3(3.2, 0.16, 2.2), 0.04, _mat(Color(0.76, 0.70, 0.58), 0.94))
	pt_pad.position = Vector3(0.0, 0.08, 0.0)
	pt_root.add_child(pt_pad)
	var pt_top := ArtKit3D.make_beveled_box(Vector3(2.4, 0.14, 1.35), 0.04, oak_mat)
	pt_top.position = Vector3(0.0, 0.96, 0.0)
	pt_root.add_child(pt_top)
	for lx_p: float in [-1.02, 1.02]:
		for lz_p: float in [-0.54, 0.54]:
			var pt_leg := _make_box(Vector3(0.14, 0.90, 0.14), oak_dark)
			pt_leg.position = Vector3(lx_p, 0.45, lz_p)
			pt_root.add_child(pt_leg)
	var pt_box := _make_box(Vector3(0.68, 0.48, 0.56), _mat(Color(0.76, 0.58, 0.36), 0.80))
	pt_box.position = Vector3(-0.55, 1.26, 0.0)
	pt_root.add_child(pt_box)
	var pt_funnel := _make_cyl(0.38, 0.14, 0.48, brass_mat)
	pt_funnel.position = Vector3(0.45, 1.28, 0.0)
	pt_root.add_child(pt_funnel)
	_packing_table_group = {"root": pt_root, "box": pt_box}
	_bottler_group = _build_tiered_zoo_machine_3d("bottle", 0.78)
	var tank_prop := _load_normalized_asset("res://assets/models/kept_poly_pixel/Truck_Tank.glb", 3.4, Vector3(0.0, 90.0, 0.0), 0.05)
	if tank_prop != null and _bottler_group.has("t3"):
		tank_prop.position = Vector3(-2.1, 0.0, 1.4)
		(_bottler_group["t3"] as Node3D).add_child(tank_prop)
	_gen_group = _build_tiered_zoo_machine_3d("gen", 0.78)
	var gen_glb := _load_normalized_asset("res://assets/models/kept_poly_pixel/Generator.glb", 2.8, Vector3.ZERO, 0.05)
	if gen_glb != null and _gen_group.has("t2"):
		gen_glb.position = Vector3(1.8, 0.0, 0.0)
		(_gen_group["t2"] as Node3D).add_child(gen_glb)
	_waterwheel_group = _build_waterwheel_3d()
	_extra_belt_groups.clear()
	for b_idx in 4:
		_extra_belt_groups.append(_build_free_conveyor_segment_3d())
	_power_line_groups.clear()
	for p_idx in 4:
		_power_line_groups.append(_build_power_line_segment_3d())
	_placement_ghost_group = _build_placement_ghost_3d()
	_hover_outline_group = _build_hover_footprint_3d()


func _build_power_line_segment_3d() -> Dictionary:
	var p_root := Node3D.new()
	p_root.visible = false
	_mill_root.add_child(p_root)
	var wood_m: ShaderMaterial = _mat(Color(0.44, 0.30, 0.19), 0.85)
	var ceramic_m: ShaderMaterial = _mat(Color(0.86, 0.92, 0.96), 0.25)
	var brass_m: ShaderMaterial = _mat(Color(0.86, 0.70, 0.34), 0.32)
	var wire_m: ShaderMaterial = _mat(Color(0.76, 0.46, 0.24), 0.28, 0.25)
	var poles: Array = []
	for i in 2:
		var pole_n := Node3D.new()
		p_root.add_child(pole_n)
		var pole_glb := _load_normalized_asset("res://assets/models/kept_poly_pixel/Power_Pole.glb", 4.35, Vector3.ZERO, 0.0)
		if pole_glb != null:
			pole_n.add_child(pole_glb)
		else:
			var post := ArtKit3D.make_skewed_box(Vector3(0.24, 4.10, 0.24), Vector2(0.08 if i == 0 else -0.08, 0.04), 0.76, wood_m)
			post.position = Vector3(0.0, 2.05, 0.0)
			pole_n.add_child(post)
			var crossarm := ArtKit3D.make_beveled_box(Vector3(0.22, 0.16, 1.15), 0.04, wood_m)
			crossarm.position = Vector3(0.0, 3.85, 0.0)
			pole_n.add_child(crossarm)
			for iz: float in [-0.42, 0.42]:
				var ins := _make_cyl(0.08, 0.11, 0.22, ceramic_m)
				ins.position = Vector3(0.0, 4.02, iz)
				pole_n.add_child(ins)
			var can := _make_cyl(0.20, 0.20, 0.56, brass_m)
			can.position = Vector3(0.24, 3.15, 0.0)
			pole_n.add_child(can)
		poles.append(pole_n)
	poles[0].position = Vector3(-1.6, 0.0, 0.0)
	poles[1].position = Vector3(1.6, 0.0, 0.0)
	var wire := ArtKit3D.make_curved_pipe(PackedVector3Array([Vector3(-1.6, 4.05, 0.42), Vector3(-0.5, 3.45, 0.42), Vector3(0.5, 3.45, 0.42), Vector3(1.6, 4.05, 0.42)]), 0.045, wire_m, 14, 8)
	p_root.add_child(wire)
	return {"root": p_root, "poles": poles, "wire": wire, "wire_mat": wire_m}


func _attach_mad_science_coil_3d(parent: Node3D, pos: Vector3, scale_f: float = 1.0, glow_col: Color = Color(0.28, 0.96, 0.72)) -> void:
	var coil_grp := Node3D.new()
	coil_grp.position = pos
	coil_grp.scale = Vector3.ONE * scale_f
	parent.add_child(coil_grp)
	var iron_m: ShaderMaterial = _mat(Color(0.22, 0.24, 0.28), 0.42)
	var copper_m: ShaderMaterial = _mat(Color(0.80, 0.46, 0.26), 0.30)
	var brass_m: ShaderMaterial = _mat(Color(0.90, 0.74, 0.32), 0.26)
	var plasma_m: ShaderMaterial = _mat(glow_col, 0.12, 0.70)

	var base_pl := _make_cyl(0.28, 0.32, 0.14, iron_m)
	base_pl.position = Vector3(0.0, 0.07, 0.0)
	coil_grp.add_child(base_pl)
	var core := _make_cyl(0.09, 0.11, 1.12, copper_m)
	core.position = Vector3(0.0, 0.68, 0.0)
	coil_grp.add_child(core)
	for ring_i in 5:
		var tor := _make_cyl(0.22, 0.22, 0.065, brass_m if ring_i % 2 == 0 else copper_m)
		tor.position = Vector3(0.0, 0.30 + float(ring_i) * 0.18, 0.0)
		coil_grp.add_child(tor)
	var top_orb := _make_sphere(0.18, plasma_m)
	top_orb.position = Vector3(0.0, 1.32, 0.0)
	coil_grp.add_child(top_orb)
	# Side bubbling glass alembic sight-tube
	var tube := _make_cyl(0.075, 0.075, 0.78, _mat(glow_col, 0.18, 0.55))
	tube.position = Vector3(0.32, 0.54, 0.0)
	coil_grp.add_child(tube)
	for cap_y: float in [0.15, 0.93]:
		var cap := _make_cyl(0.10, 0.10, 0.07, brass_m)
		cap.position = Vector3(0.32, cap_y, 0.0)
		coil_grp.add_child(cap)


func _build_waterwheel_3d() -> Dictionary:
	var root := Node3D.new()
	_mill_root.add_child(root)

	var stone_dark: ShaderMaterial = _mat(Color(0.44, 0.43, 0.40), 0.92)
	var stone_mid: ShaderMaterial = _mat(Color(0.58, 0.56, 0.51), 0.88)
	var stone_light: ShaderMaterial = _mat(Color(0.72, 0.68, 0.60), 0.85)
	var moss_mat: ShaderMaterial = _mat(Color(0.38, 0.56, 0.34), 0.90)
	var oak_mat: ShaderMaterial = _mat(Color(0.64, 0.46, 0.30), 0.78)
	var oak_dark: ShaderMaterial = _mat(Color(0.42, 0.29, 0.18), 0.82)
	var iron_mat: ShaderMaterial = _mat(Color(0.26, 0.29, 0.32), 0.42)
	var copper_mat: ShaderMaterial = _mat(Color(0.76, 0.46, 0.30), 0.34)
	var brass_mat: ShaderMaterial = _mat(Color(0.88, 0.72, 0.34), 0.28)
	var water_deep: ShaderMaterial = _mat(Color(0.20, 0.62, 0.78), 0.22, 0.45)
	var water_bright: ShaderMaterial = _mat(Color(0.44, 0.84, 0.96), 0.18, 0.55)
	var foam_mat: ShaderMaterial = _mat(Color(0.92, 0.98, 1.0), 0.30, 0.60)

	# 1. Cobblestone Foundation & Stone-Rimmed Turquoise Plunge Pool
	var pad := _make_box(Vector3(7.6, 0.22, 5.6), stone_light)
	pad.position = Vector3(0.0, 0.11, 0.0)
	root.add_child(pad)
	_attach_mad_science_coil_3d(root, Vector3(1.55, 2.35, 0.95), 0.92, Color(0.24, 0.90, 1.0))
	var pool_curb := _make_box(Vector3(4.6, 0.42, 3.2), stone_mid)
	pool_curb.position = Vector3(0.35, 0.24, 0.55)
	root.add_child(pool_curb)
	var pool_water := _make_box(Vector3(4.1, 0.32, 2.7), water_deep)
	pool_water.position = Vector3(0.35, 0.32, 0.55)
	root.add_child(pool_water)

	# 2. Skewed Cartoon Alpine Cliff Outcrop behind the Waterwheel + Climbable Terraced Cliff Steps
	var cliff_main := ArtKit3D.make_skewed_box(Vector3(5.6, 4.8, 2.5), Vector2(-0.22, -0.10), 0.86, stone_dark)
	cliff_main.position = Vector3(0.2, 2.4, -1.45)
	root.add_child(cliff_main)
	var cliff_upper := ArtKit3D.make_skewed_box(Vector3(4.2, 1.4, 1.9), Vector2(0.18, -0.06), 0.82, stone_mid)
	cliff_upper.position = Vector3(0.1, 5.1, -1.55)
	root.add_child(cliff_upper)
	var cliff_moss := _make_box(Vector3(5.5, 0.26, 2.5), moss_mat)
	cliff_moss.position = Vector3(0.2, 4.85, -1.45)
	root.add_child(cliff_moss)
	# Climbable stone steps on the left cliffside (x in [-3.5, -2.1]) leading up to the upper overlook deck!
	for st_i in 5:
		var st_h: float = 0.55 + float(st_i) * 0.68
		var st_z: float = 1.65 - float(st_i) * 0.68
		var step_stone := _make_box(Vector3(1.45, st_h, 0.82), stone_mid)
		step_stone.position = Vector3(-2.85, st_h * 0.5, st_z)
		root.add_child(step_stone)
		var step_top := _make_box(Vector3(1.50, 0.10, 0.86), stone_light)
		step_top.position = Vector3(-2.85, st_h + 0.04, st_z)
		root.add_child(step_top)
	# Upper timber & stone overlook platform at y = 3.65m
	var overlook_deck := _make_box(Vector3(2.2, 0.18, 2.0), oak_mat)
	overlook_deck.position = Vector3(-2.45, 3.65, -1.25)
	root.add_child(overlook_deck)

	# 3. Elevated Timber & Stone Millrace Aqueduct Flume channelling mountain water onto the LEFT side of the wheel
	var flume_trestle := _make_box(Vector3(1.45, 0.22, 2.35), oak_dark)
	flume_trestle.position = Vector3(-1.35, 4.22, -0.55)
	root.add_child(flume_trestle)
	for fl_side: float in [-0.66, 0.66]:
		var fl_wall := _make_box(Vector3(0.14, 0.42, 2.38), oak_mat)
		fl_wall.position = Vector3(-1.35 + fl_side, 4.46, -0.55)
		root.add_child(fl_wall)
	var flume_water := _make_box(Vector3(1.18, 0.24, 2.36), water_bright)
	flume_water.position = Vector3(-1.35, 4.40, -0.50)
	root.add_child(flume_water)

	# 4. Cascading Waterfall Sheets & Churning Plunge-Pool Foam Rings falling down the LEFT side of the wheel
	var water_falls: Array = []
	for wf_i in 5:
		var wf_u: float = float(wf_i) / 4.0
		var wf_y: float = lerpf(4.15, 0.65, wf_u)
		var wf_z: float = lerpf(0.45, 0.56, wf_u * wf_u)
		var wf_seg := _make_box(Vector3(1.05 + wf_u * 0.28, 0.92, 0.24), water_bright if wf_i % 2 == 0 else foam_mat)
		wf_seg.position = Vector3(-1.35, wf_y, wf_z)
		wf_seg.rotation_degrees = Vector3(8.0 + wf_u * 6.0, 0.0, 0.0)
		root.add_child(wf_seg)
		water_falls.append({"node": wf_seg, "base_y": wf_y, "base_z": wf_z, "idx": wf_i})

	var foam_rings: Array = []
	for fr_i in 4:
		var f_ball := _make_sphere(0.32, foam_mat)
		f_ball.position = Vector3(-1.35 + float(fr_i - 1.5) * 0.36, 0.48, 0.52)
		f_ball.scale = Vector3(1.3, 0.55, 1.1)
		root.add_child(f_ball)
		foam_rings.append(f_ball)

	# 5. Main Overshot Timber & Iron Paddle Waterwheel (12 buckets, spoked oak frame, stone bearing piers)
	for pier_z: float in [-0.25, 1.15]:
		var pier := _make_box(Vector3(0.85, 2.35, 0.42), stone_mid)
		pier.position = Vector3(0.15, 1.18, pier_z)
		root.add_child(pier)
	var wheel_pivot := Node3D.new()
	wheel_pivot.position = Vector3(0.15, 2.32, 0.45)
	root.add_child(wheel_pivot)
	var main_axle := _make_cyl(0.18, 0.18, 1.75, iron_mat)
	main_axle.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	wheel_pivot.add_child(main_axle)
	for rim_z: float in [-0.42, 0.42]:
		var hub_disc := _make_cyl(0.42, 0.42, 0.12, brass_mat)
		hub_disc.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		hub_disc.position = Vector3(0.0, 0.0, rim_z)
		wheel_pivot.add_child(hub_disc)
	var wheel_r: float = 1.62
	var paddle_count: int = 12
	for p_i in paddle_count:
		var ang: float = float(p_i) * TAU / float(paddle_count)
		var spoke := _make_box(Vector3(wheel_r * 1.96, 0.14, 0.12), oak_dark)
		spoke.rotation.z = ang
		spoke.position = Vector3(0.0, 0.0, -0.38 if p_i % 2 == 0 else 0.38)
		wheel_pivot.add_child(spoke)
		var px: float = cos(ang) * wheel_r
		var py: float = sin(ang) * wheel_r
		var paddle := _make_box(Vector3(0.42, 0.16, 0.92), oak_mat)
		paddle.position = Vector3(px, py, 0.0)
		paddle.rotation.z = ang + 0.35
		wheel_pivot.add_child(paddle)
		var rim_seg := _make_box(Vector3(0.16, 0.92, 0.86), oak_dark)
		rim_seg.position = Vector3(cos(ang + 0.26) * (wheel_r - 0.08), sin(ang + 0.26) * (wheel_r - 0.08), 0.0)
		rim_seg.rotation.z = ang + 0.26
		wheel_pivot.add_child(rim_seg)

	# 6. Upgrade Tier Visuals:
	# Lv.2+: Iron-rimmedsluice arch & brass governor
	var lv2_node := Node3D.new()
	root.add_child(lv2_node)
	var sluice_arch := _make_box(Vector3(1.65, 0.75, 0.28), iron_mat)
	sluice_arch.position = Vector3(-1.35, 4.75, 0.45)
	lv2_node.add_child(sluice_arch)
	var sluice_wheel := _make_cyl(0.28, 0.28, 0.08, brass_mat)
	sluice_wheel.position = Vector3(-1.35, 5.22, 0.45)
	lv2_node.add_child(sluice_wheel)

	# Lv.3+: Powerhouse Dynamo Generator Deck & Spinning Copper Coils on the right side
	var lv3_dynamo := Node3D.new()
	lv3_dynamo.position = Vector3(2.15, 0.0, 0.45)
	root.add_child(lv3_dynamo)
	var dyn_plinth := _make_box(Vector3(2.1, 1.35, 2.2), stone_mid)
	dyn_plinth.position = Vector3(0.0, 0.68, 0.0)
	lv3_dynamo.add_child(dyn_plinth)
	var dyn_housing := _make_cyl(0.72, 0.72, 1.25, iron_mat)
	dyn_housing.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	dyn_housing.position = Vector3(0.0, 1.85, 0.0)
	lv3_dynamo.add_child(dyn_housing)
	var dynamo_rotor := Node3D.new()
	dynamo_rotor.position = Vector3(0.0, 1.85, 0.0)
	lv3_dynamo.add_child(dynamo_rotor)
	for c_i in 4:
		var coil := _make_box(Vector3(1.38, 0.28, 1.56), copper_mat)
		coil.rotation.x = float(c_i) * PI * 0.25
		dynamo_rotor.add_child(coil)
	var dyn_core := _make_sphere(0.32, _mat(Color(0.28, 0.94, 1.0), 0.14, 0.72))
	dyn_core.position = Vector3(0.0, 2.82, 0.0)
	lv3_dynamo.add_child(dyn_core)
	var dyn_dome := ArtKit3D.make_lathe_mesh([Vector2(0.46, 0.0), Vector2(0.62, 0.36), Vector2(0.54, 0.72), Vector2(0.22, 0.96), Vector2(0.01, 1.04)], ArtKit3D.make_glass_mat(Color(0.56, 0.95, 1.0, 0.36)), 16)
	dyn_dome.position = Vector3(0.0, 2.42, 0.0)
	lv3_dynamo.add_child(dyn_dome)
	var dyn_gauge := ArtKit3D.make_gauge_dial(0.38, brass_mat, _mat(Color(0.96, 0.94, 0.86), 0.5), _mat(Color(0.88, 0.22, 0.18), 0.35))
	(dyn_gauge["root"] as Node3D).position = Vector3(0.0, 1.05, 1.15)
	lv3_dynamo.add_child(dyn_gauge["root"])

	# Lv.4+: High-Pressure Swept Copper Penstock Pipe down the right cliff face
	var lv4_penstock := Node3D.new()
	root.add_child(lv4_penstock)
	var pen_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([Vector3(1.15, 4.95, -1.25), Vector3(1.85, 3.85, -0.65), Vector3(2.15, 2.55, 0.15), Vector3(2.15, 1.85, 0.45)]), 0.30, copper_mat, 18, 12)
	lv4_penstock.add_child(pen_pipe)

	# Lv.5+: Secondary Twin Synchronized Waterwheel & Expanded Cascade!
	var lv5_twin := Node3D.new()
	lv5_twin.position = Vector3(-1.35, 2.32, 0.45)
	root.add_child(lv5_twin)
	for p2_i in 8:
		var ang2: float = float(p2_i) * TAU / 8.0
		var sp2 := _make_box(Vector3(2.6, 0.12, 0.10), brass_mat)
		sp2.rotation.z = ang2
		lv5_twin.add_child(sp2)
		var pad2 := _make_box(Vector3(0.36, 0.14, 0.68), copper_mat)
		pad2.position = Vector3(cos(ang2) * 1.28, sin(ang2) * 1.28, 0.0)
		pad2.rotation.z = ang2 + 0.35
		lv5_twin.add_child(pad2)

	# 7. Live 3D Hydro-Power Plaque on the front of the Powerhouse Stone Pier (clear of the dynamo dome above)
	var plaque_root := Node3D.new()
	plaque_root.set_meta("keep_with_zoo", true)
	plaque_root.position = Vector3(2.15, 0.72, 1.62)
	root.add_child(plaque_root)
	var plaque_border := _make_box(Vector3(2.38, 1.04, 0.08), brass_mat)
	plaque_border.position = Vector3(0.0, 0.0, -0.02)
	plaque_root.add_child(plaque_border)
	var plaque_board := _make_box(Vector3(2.24, 0.90, 0.10), _mat(Color(0.14, 0.20, 0.16), 0.78))
	plaque_root.add_child(plaque_board)
	var face_m := _mat(Color(0.96, 0.94, 0.86), 0.50)
	var needle_m := _mat(Color(0.88, 0.22, 0.18), 0.35)
	var gen_dial := ArtKit3D.make_gauge_dial(0.28, brass_mat, face_m, needle_m)
	(gen_dial["root"] as Node3D).position = Vector3(-0.56, 0.10, 0.06)
	plaque_root.add_child(gen_dial["root"])
	var out_dial := ArtKit3D.make_gauge_dial(0.28, brass_mat, face_m, needle_m)
	(out_dial["root"] as Node3D).position = Vector3(0.56, 0.10, 0.06)
	plaque_root.add_child(out_dial["root"])
	for d_pair: Array in [[-0.56, "SUPPLY kW"], [0.56, "LOAD %"]]:
		var dlbl := _make_label_3d(d_pair[1])
		dlbl.pixel_size = 0.0028
		dlbl.position = Vector3(float(d_pair[0]), -0.30, 0.07)
		dlbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		plaque_root.add_child(dlbl)
	var load_bar_bg := _make_box(Vector3(1.96, 0.14, 0.04), _mat(Color(0.08, 0.10, 0.09), 0.85))
	load_bar_bg.position = Vector3(0.0, -0.46, 0.06)
	plaque_root.add_child(load_bar_bg)
	var load_bar_mat := _mat(Color(0.28, 0.88, 0.42), 0.25, 0.55)
	var load_bar_fill := _make_box(Vector3(1.90, 0.10, 0.05), load_bar_mat)
	load_bar_fill.position = Vector3(0.0, -0.46, 0.075)
	plaque_root.add_child(load_bar_fill)
	var power_lbl := _make_label_3d("LOAD 0 / 16 kW  (MAX 16)")
	power_lbl.pixel_size = 0.0042
	power_lbl.font_size = 24
	power_lbl.outline_size = 6
	power_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	power_lbl.position = Vector3(0.0, 0.56, 0.08)
	power_lbl.visible = true
	plaque_root.add_child(power_lbl)

	var ww_label := _make_label_3d("WATERWHEEL")
	ww_label.position = Vector3(0.0, 5.8, 0.0)
	ww_label.visible = false
	root.add_child(ww_label)
	var ww_cnc := _make_cnc_status_mast_3d(0.72)
	(ww_cnc["root"] as Node3D).position = Vector3(2.85, 1.35, 1.15)
	root.add_child(ww_cnc["root"])

	return {
		"root": root,
		"wheel": wheel_pivot,
		"wheel2": lv5_twin,
		"dynamo_rotor": dynamo_rotor,
		"gen_needle": gen_dial["needle"],
		"out_needle": out_dial["needle"],
		"load_bar_fill": load_bar_fill,
		"load_bar_mat": load_bar_mat,
		"water_falls": water_falls,
		"foam_rings": foam_rings,
		"lv2": lv2_node,
		"lv3": lv3_dynamo,
		"lv4": lv4_penstock,
		"lv5": lv5_twin,
		"cnc_mast": ww_cnc,
		"power_lbl": power_lbl,
		"label": ww_label,
		"zoo_tiers": _attach_zoo_tiers(root, "waterwheel", 0.84, Vector3.ZERO, true),
	}


func _make_cnc_status_mast_3d(pole_h: float = 0.72) -> Dictionary:
	var m_root := Node3D.new()
	m_root.set_meta("keep_with_zoo", true)
	var iron_mat: ShaderMaterial = _mat(Color(0.22, 0.25, 0.28), 0.45)
	var brass_mat: ShaderMaterial = _mat(Color(0.88, 0.72, 0.32), 0.28)
	var collar := _make_cyl(0.14, 0.17, 0.08, brass_mat)
	collar.position = Vector3(0.0, 0.04, 0.0)
	m_root.add_child(collar)
	var pole := _make_cyl(0.055, 0.065, pole_h, iron_mat)
	pole.position = Vector3(0.0, pole_h * 0.5, 0.0)
	m_root.add_child(pole)
	var green_mat: StandardMaterial3D = _make_unshaded_mat(Color(0.14, 0.30, 0.16))
	var yellow_mat: StandardMaterial3D = _make_unshaded_mat(Color(0.32, 0.26, 0.10))
	var red_mat: StandardMaterial3D = _make_unshaded_mat(Color(0.32, 0.12, 0.12))
	var green_halo_mat: StandardMaterial3D = _make_unshaded_mat(Color(0.26, 1.0, 0.46, 0.24))
	var yellow_halo_mat: StandardMaterial3D = _make_unshaded_mat(Color(1.0, 0.86, 0.22, 0.28))
	var red_halo_mat: StandardMaterial3D = _make_unshaded_mat(Color(1.0, 0.24, 0.18, 0.34))
	var lens_mats: Array = [green_mat, yellow_mat, red_mat]
	var halo_mats: Array = [green_halo_mat, yellow_halo_mat, red_halo_mat]
	var halos: Array = []
	var ring_ys: Array[float] = [pole_h + 0.06, pole_h + 0.32, pole_h + 0.58, pole_h + 0.84]
	for ry: float in ring_ys:
		var bezel := _make_cyl(0.16, 0.16, 0.06, iron_mat)
		bezel.position = Vector3(0.0, ry, 0.0)
		m_root.add_child(bezel)
	for li in 3:
		var cy: float = pole_h + 0.19 + float(li) * 0.26
		var lens := _make_cyl(0.14, 0.14, 0.20, lens_mats[li])
		lens.position = Vector3(0.0, cy, 0.0)
		m_root.add_child(lens)
		var halo := _make_sphere(0.30, halo_mats[li])
		halo.position = Vector3(0.0, cy, 0.0)
		halo.visible = false
		m_root.add_child(halo)
		halos.append(halo)
	var cap := _make_cyl(0.06, 0.17, 0.11, brass_mat)
	cap.position = Vector3(0.0, pole_h + 0.92, 0.0)
	m_root.add_child(cap)
	var boost_mat: StandardMaterial3D = _make_unshaded_mat(Color(1.0, 0.88, 0.28))
	var boost_tip := _make_sphere(0.11, boost_mat)
	boost_tip.position = Vector3(0.0, pole_h + 1.06, 0.0)
	boost_tip.visible = false
	m_root.add_child(boost_tip)
	return {
		"root": m_root,
		"green_mat": green_mat,
		"yellow_mat": yellow_mat,
		"red_mat": red_mat,
		"green_halo_mat": green_halo_mat,
		"yellow_halo_mat": yellow_halo_mat,
		"red_halo_mat": red_halo_mat,
		"halos": halos,
		"boost_tip": boost_tip,
	}


func _update_cnc_status_mast_3d(mast: Dictionary, cnc_state: String, boosted: bool, anim_t: float) -> void:
	if mast.is_empty():
		return
	var g_on: bool = (cnc_state == "green")
	var y_on: bool = (cnc_state == "yellow")
	var r_on: bool = (cnc_state == "red")
	var pulse_r: float = 0.72 + 0.28 * sin(anim_t * 10.5)
	var pulse_y: float = 0.80 + 0.20 * sin(anim_t * 6.0)
	var pulse_g: float = 0.88 + 0.12 * sin(anim_t * (11.0 if boosted else 3.2))
	(mast["green_mat"] as StandardMaterial3D).albedo_color = Color(0.24, 1.0, 0.44) * pulse_g if g_on else Color(0.10, 0.22, 0.12)
	(mast["yellow_mat"] as StandardMaterial3D).albedo_color = Color(1.0, 0.84, 0.18) * pulse_y if y_on else Color(0.24, 0.20, 0.08)
	(mast["red_mat"] as StandardMaterial3D).albedo_color = Color(1.0, 0.22, 0.16) * pulse_r if r_on else Color(0.24, 0.09, 0.09)
	var halos: Array = mast.get("halos", [])
	var active_flags: Array[bool] = [g_on, y_on, r_on]
	var base_cols: Array[Color] = [Color(0.28, 1.0, 0.48), Color(1.0, 0.86, 0.22), Color(1.0, 0.26, 0.20)]
	var halo_mats: Array = [mast["green_halo_mat"], mast["yellow_halo_mat"], mast["red_halo_mat"]]
	for hi in mini(3, halos.size()):
		var h_n: Node3D = halos[hi]
		if is_instance_valid(h_n):
			h_n.visible = active_flags[hi]
			if active_flags[hi]:
				var ps: float = 0.92 + 0.26 * sin(anim_t * (10.5 if hi == 2 else (6.5 if hi == 1 else 4.0)))
				h_n.scale = Vector3.ONE * ps
				var hm: StandardMaterial3D = halo_mats[hi]
				hm.albedo_color = Color(base_cols[hi], 0.22 + 0.16 * (ps - 0.92))
	if mast.has("boost_tip") and is_instance_valid(mast["boost_tip"]):
		var bt: Node3D = mast["boost_tip"]
		bt.visible = boosted
		if boosted:
			bt.scale = Vector3.ONE * (0.95 + 0.28 * sin(anim_t * 14.0))


func _make_unshaded_mat(col: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if col.a >= 0.99:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS
	else:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = col
	return mat


## Builds the 3D Ghost Outline & Blueprint Footprint Preview shown when placing/moving any yard machine or trough!
func _build_placement_ghost_3d() -> Dictionary:
	var root := Node3D.new()
	root.visible = false
	_mill_root.add_child(root)

	var edge_mat: StandardMaterial3D = _make_unshaded_mat(Color(0.32, 1.0, 0.74, 0.95))
	var fill_mat: StandardMaterial3D = _make_unshaded_mat(Color(0.24, 0.94, 0.66, 0.26))
	var corner_mat: StandardMaterial3D = _make_unshaded_mat(Color(0.95, 1.0, 0.58, 0.98))

	# 1. Translucent Ground Blueprint Footprint Slab
	var pad := _make_box(Vector3(1.0, 0.06, 1.0), fill_mat)
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pad.position = Vector3(0.0, 0.05, 0.0)
	root.add_child(pad)

	# 2. 12 Wireframe Bounding-Box Outline Beams (4 bottom rails, 4 vertical posts, 4 top roof rails)
	var b_edges: Array = []
	var v_edges: Array = []
	var t_edges: Array = []
	for i in 4:
		var be := _make_box(Vector3(1.0, 0.11, 0.11), edge_mat)
		be.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(be)
		b_edges.append(be)

		var ve := _make_box(Vector3(0.10, 1.0, 0.10), edge_mat)
		ve.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ve)
		v_edges.append(ve)

		var te := _make_box(Vector3(1.0, 0.10, 0.10), edge_mat)
		te.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(te)
		t_edges.append(te)

	# 3. 8 Bright L-Shaped Ground Corner Brackets around the outer perimeter
	var corners: Array = []
	for c_i in 8:
		var cb := _make_box(Vector3(1.1, 0.14, 0.16), corner_mat)
		cb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(cb)
		corners.append(cb)

	# 4. Inner Translucent Ghost Silhouette (Cylinder vat & Rectangular press/trough)
	var ghost_cyl := _make_cyl(1.0, 1.0, 1.0, fill_mat)
	ghost_cyl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ghost_cyl)

	var ghost_box := _make_box(Vector3(1.0, 1.0, 1.0), fill_mat)
	ghost_box.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ghost_box)

	# 5. Bobbing Overhead Placement Arrow Beacon & Floating 3D Ghost Label
	var beacon := Node3D.new()
	root.add_child(beacon)
	var arrow_shaft := _make_cyl(0.14, 0.14, 0.9, corner_mat)
	arrow_shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrow_shaft.position = Vector3(0.0, 0.65, 0.0)
	beacon.add_child(arrow_shaft)
	var arrow_head := _make_cyl(0.42, 0.02, 0.55, corner_mat)
	arrow_head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arrow_head.position = Vector3(0.0, 0.15, 0.0)
	beacon.add_child(arrow_head)

	var lbl := _make_label_3d("PLACE MACHINE HERE")
	lbl.modulate = Color(0.72, 1.0, 0.84)
	lbl.position = Vector3(0.0, 5.5, 0.0)
	root.add_child(lbl)

	# 6. Ghost Conveyor Preview Beams (showing incoming & outgoing free conveyor links to the ghost!)
	var link_in := _make_box(Vector3(1.0, 0.22, 0.65), fill_mat)
	link_in.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	link_in.visible = false
	_mill_root.add_child(link_in)

	var link_out := _make_box(Vector3(1.0, 0.22, 0.65), fill_mat)
	link_out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	link_out.visible = false
	_mill_root.add_child(link_out)

	# 7. Ghost Power Line Poles & Overhead Wire (used when placing Power Lines instead of a ground box!)
	var power_poles: Array = []
	for pp_i in 2:
		var pp_n := Node3D.new()
		pp_n.visible = false
		_mill_root.add_child(pp_n)
		var pp_post := _make_cyl(0.13, 0.16, 4.10, fill_mat)
		pp_post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pp_post.position = Vector3(0.0, 2.05, 0.0)
		pp_n.add_child(pp_post)
		var pp_arm := _make_box(Vector3(0.18, 0.14, 0.78), edge_mat)
		pp_arm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pp_arm.position = Vector3(0.0, 3.85, 0.0)
		pp_n.add_child(pp_arm)
		var pp_ins := _make_cyl(0.10, 0.12, 0.22, corner_mat)
		pp_ins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pp_ins.position = Vector3(0.0, 4.02, 0.0)
		pp_n.add_child(pp_ins)
		power_poles.append(pp_n)
	var power_wire := _make_cyl(0.06, 0.06, 1.0, edge_mat)
	power_wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	power_wire.visible = false
	_mill_root.add_child(power_wire)

	return {
		"root": root,
		"edge_mat": edge_mat,
		"fill_mat": fill_mat,
		"corner_mat": corner_mat,
		"pad": pad,
		"b_edges": b_edges,
		"v_edges": v_edges,
		"t_edges": t_edges,
		"corners": corners,
		"ghost_cyl": ghost_cyl,
		"ghost_box": ghost_box,
		"beacon": beacon,
		"power_poles": power_poles,
		"power_wire": power_wire,
		"label": lbl,
		"link_in": link_in,
		"link_out": link_out,
	}


## Subtle ground footprint outline ring shown under any machine or trough when you aim at it in 3D.
func _build_hover_footprint_3d() -> Dictionary:
	var root := Node3D.new()
	root.visible = false
	_mill_root.add_child(root)
	var h_mat: StandardMaterial3D = _make_unshaded_mat(Color(1.0, 0.90, 0.44, 0.85))
	var edges: Array = []
	for i in 4:
		var e := _make_box(Vector3(1.0, 0.09, 0.10), h_mat)
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(e)
		edges.append(e)
	return {"root": root, "edges": edges, "mat": h_mat}


func _build_yard_processor_3d(kind: String, body_col: Color, accent_col: Color, title_str: String) -> Dictionary:
	var root := Node3D.new()
	root.visible = false
	_mill_root.add_child(root)

	var stone_mat: ShaderMaterial = _mat(Color(0.62, 0.58, 0.50))
	var oak_mat: ShaderMaterial = _mat(Color(0.64, 0.46, 0.30))
	var oak_dark: ShaderMaterial = _mat(Color(0.44, 0.30, 0.19))
	var iron_mat: ShaderMaterial = _mat(Color(0.24, 0.26, 0.28), 0.45)
	var brass_mat: ShaderMaterial = _mat(accent_col, 0.32)
	var copper_mat: ShaderMaterial = _mat(Color(0.76, 0.46, 0.31), 0.38)
	var body_mat: ShaderMaterial = _mat(body_col, 0.48)

	var pad := ArtKit3D.make_beveled_box(Vector3(5.0, 0.24, 4.0), 0.08, _mat(Color(0.76, 0.70, 0.58)), Vector2.ZERO, 0.96)
	pad.position = Vector3(0.0, 0.12, 0.0)
	root.add_child(pad)
	var plinth := ArtKit3D.make_beveled_box(Vector3(4.0, 0.26, 3.2), 0.08, stone_mat, Vector2(0.04, 0.0), 0.94)
	plinth.position = Vector3(0.0, 0.34, 0.0)
	root.add_child(plinth)
	_attach_mad_science_coil_3d(root, Vector3(-1.65, 0.42, -1.05), 0.90, accent_col)
	var feed_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([Vector3(-1.8, 0.45, 0.9), Vector3(-1.95, 1.35, 1.15), Vector3(-1.35, 2.05, 0.65), Vector3(-0.85, 1.85, 0.25)]), 0.13, copper_mat, 14, 10)
	root.add_child(feed_pipe)
	var proc_gauge := ArtKit3D.make_gauge_dial(0.28, brass_mat, _mat(Color(0.96, 0.94, 0.86), 0.5), _mat(Color(0.88, 0.22, 0.18), 0.35))
	(proc_gauge["root"] as Node3D).position = Vector3(1.45, 1.15, 1.38)
	root.add_child(proc_gauge["root"])

	var rotor := Node3D.new()
	var anim_extra: Dictionary = {}
	if kind == "scrubber":
		# Open-Top Rotary Cud Washer & Scrubber: Visible Teal Wash Basin, Counter-Rotating Bristle Drums,
		# Overhead Brass Spray Arch with Falling Water Jets, Boiling Soap Suds & Pass-Through Scrubbing Cud!
		for lx: float in [-1.25, 1.25]:
			for lz: float in [-0.95, 0.95]:
				var leg := _make_box(Vector3(0.32, 0.72, 0.32), iron_mat)
				leg.position = Vector3(lx, 0.62, lz)
				root.add_child(leg)
		var vat := _make_cyl(1.66, 1.54, 1.45, body_mat)
		vat.position = Vector3(0.0, 1.20, 0.0)
		root.add_child(vat)
		for hy: float in [0.75, 1.25, 1.88]:
			var hoop := _make_cyl(1.68, 1.68, 0.12, brass_mat)
			hoop.position = Vector3(0.0, hy, 0.0)
			root.add_child(hoop)
		var wash_bath := _make_cyl(1.52, 1.52, 0.14, _mat(Color(0.32, 0.74, 0.78), 0.22, 0.5))
		wash_bath.position = Vector3(0.0, 1.88, 0.0)
		root.add_child(wash_bath)
		# Front Brass Porthole Sight Window showing bubbly wash water
		var port_ring := _make_cyl(0.50, 0.50, 0.22, brass_mat)
		port_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		port_ring.position = Vector3(0.0, 1.22, 1.56)
		root.add_child(port_ring)
		var port_glass := Node3D.new()
		port_glass.position = Vector3(0.0, 1.22, 1.58)
		root.add_child(port_glass)
		var pg_cyl := _make_cyl(0.38, 0.38, 0.24, _mat(Color(0.54, 0.86, 0.88), 0.22))
		pg_cyl.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		port_glass.add_child(pg_cyl)
		# Copper Water Intake Pipe + Spinning Red Handwheel Valve + Entry/Exit Chutes
		var w_pipe := _make_cyl(0.16, 0.16, 2.25, copper_mat)
		w_pipe.position = Vector3(-1.78, 1.52, 0.0)
		root.add_child(w_pipe)
		var w_valve := Node3D.new()
		w_valve.position = Vector3(-1.78, 1.58, 0.28)
		root.add_child(w_valve)
		var wv_cyl := _make_cyl(0.36, 0.36, 0.10, _mat(Color(0.82, 0.26, 0.22)))
		wv_cyl.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		w_valve.add_child(wv_cyl)
		for wv_i in 2:
			var wv_sp := _make_box(Vector3(0.64, 0.08, 0.08), brass_mat)
			wv_sp.rotation.z = float(wv_i) * PI * 0.5
			w_valve.add_child(wv_sp)
		var in_chute := _make_box(Vector3(1.05, 0.18, 0.95), oak_mat)
		in_chute.position = Vector3(-1.55, 1.98, 0.0)
		in_chute.rotation_degrees = Vector3(0.0, 0.0, 12.0)
		root.add_child(in_chute)
		var chute := _make_box(Vector3(1.15, 0.18, 0.95), oak_mat)
		chute.position = Vector3(1.65, 1.88, 0.0)
		chute.rotation_degrees = Vector3(0.0, 0.0, -14.0)
		root.add_child(chute)
		# Twin Counter-Rotating Cylindrical Bristle-Brush Drums straddling the wash bay
		var brushes: Array = []
		var brush_mat: ShaderMaterial = _mat(Color(0.42, 0.88, 0.86), 0.45)
		for bx: float in [-0.46, 0.46]:
			var b_piv := Node3D.new()
			b_piv.position = Vector3(bx, 2.22, 0.0)
			root.add_child(b_piv)
			var b_drum := _make_cyl(0.32, 0.32, 1.55, brush_mat)
			b_drum.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			b_piv.add_child(b_drum)
			for bf_i in 4:
				var br_fin := _make_box(Vector3(0.76, 0.10, 1.62), brass_mat)
				br_fin.rotation.z = float(bf_i) * PI * 0.25
				b_piv.add_child(br_fin)
			brushes.append(b_piv)
		# Overhead Brass Spray Arch + 6 Falling Water Streams + Soap Suds Puff Bubbles
		var bridge := _make_box(Vector3(2.85, 0.16, 0.28), brass_mat)
		bridge.position = Vector3(0.0, 3.02, 0.0)
		root.add_child(bridge)
		for post_x: float in [-1.35, 1.35]:
			var sp_post := _make_cyl(0.10, 0.10, 1.25, copper_mat)
			sp_post.position = Vector3(post_x, 2.45, 0.0)
			root.add_child(sp_post)
		var sprays: Array = []
		var jet_mat: ShaderMaterial = _mat(Color(0.68, 0.95, 1.0, 0.85), 0.15, 0.5)
		for sp_j in 6:
			var jet := _make_cyl(0.045, 0.06, 0.36, jet_mat)
			jet.position = Vector3(-0.75 + float(sp_j) * 0.30, 2.65, 0.0)
			root.add_child(jet)
			sprays.append(jet)
		var suds: Array = []
		var sud_mat: ShaderMaterial = _mat(Color(0.92, 0.98, 0.98), 0.25)
		for sd_i in 6:
			var s_ang: float = float(sd_i) * TAU / 6.0
			var sd := _make_sphere(0.19, sud_mat)
			sd.position = Vector3(cos(s_ang) * 0.72, 1.98, sin(s_ang) * 0.72)
			root.add_child(sd)
			suds.append(sd)
		var wash_raw := _make_pressed_cud_cake_3d()
		wash_raw.position = Vector3(-1.35, 2.08, 0.0)
		root.add_child(wash_raw)
		var wash_clean := _make_scrubbed_cud_cake_3d()
		wash_clean.position = Vector3(0.55, 2.04, 0.0)
		root.add_child(wash_clean)
		rotor.position = Vector3(0.0, 3.24, 0.0)
		root.add_child(rotor)
		var r_hub := _make_cyl(0.28, 0.28, 0.32, brass_mat)
		rotor.add_child(r_hub)
		var bar_a := _make_box(Vector3(1.65, 0.14, 0.18), brass_mat)
		rotor.add_child(bar_a)
		anim_extra = {
			"vat": vat, "valve": w_valve, "glass": port_glass,
			"brushes": brushes, "sprays": sprays, "suds": suds,
			"wash_raw": wash_raw, "wash_clean": wash_clean,
		}

	elif kind == "fermenter":
		# Open-Top Hammered Copper Clover Spice Vat: Glowing Brick Hearth, Swirling Golden Broth,
		# Stirring Planetary Paddle, Tipping Green Herb Dosing Chute & Rising Golden Aroma Bubbles!
		var hearth := _make_box(Vector3(3.4, 0.68, 2.8), _mat(Color(0.56, 0.26, 0.20)))
		hearth.position = Vector3(0.0, 0.72, 0.0)
		root.add_child(hearth)
		var fire_grate := _make_box(Vector3(1.25, 0.42, 0.22), _mat(Color(0.99, 0.78, 0.28), 0.18))
		fire_grate.position = Vector3(0.0, 0.68, 1.35)
		root.add_child(fire_grate)
		var tun := _make_cyl(1.52, 1.58, 1.85, copper_mat)
		tun.position = Vector3(0.0, 1.85, 0.0)
		root.add_child(tun)
		var collar_rim := _make_cyl(1.60, 1.60, 0.16, brass_mat)
		collar_rim.position = Vector3(0.0, 2.75, 0.0)
		root.add_child(collar_rim)
		var broth_pool := _make_cyl(1.42, 1.42, 0.12, _mat(Color(0.88, 0.66, 0.22), 0.22, 0.5))
		broth_pool.position = Vector3(0.0, 2.72, 0.0)
		root.add_child(broth_pool)
		var onion_dome := _make_cyl(0.62, 0.92, 0.68, _mat(Color(0.84, 0.58, 0.32), 0.32))
		onion_dome.position = Vector3(0.92, 3.05, -0.35)
		root.add_child(onion_dome)
		for fy: float in [1.25, 1.95, 2.55]:
			var band := _make_cyl(1.60, 1.60, 0.12, iron_mat)
			band.position = Vector3(0.0, fy, 0.0)
			root.add_child(band)
		# Front Brass Thermometer Dial + Tipping Clover Herb Dosing Chute
		var dial := _make_cyl(0.34, 0.34, 0.16, _mat(Color(0.96, 0.92, 0.82)))
		dial.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		dial.position = Vector3(0.0, 2.05, 1.56)
		root.add_child(dial)
		var herb_funnel := Node3D.new()
		herb_funnel.position = Vector3(-1.32, 3.18, 0.0)
		root.add_child(herb_funnel)
		var h_scoop := _make_box(Vector3(0.85, 0.22, 0.62), _mat(Color(0.36, 0.72, 0.28), 0.6))
		h_scoop.position = Vector3(0.28, 0.0, 0.0)
		herb_funnel.add_child(h_scoop)
		# Side Coiled Copper Condenser Worm Pipe & Oak Receiving Cask
		var cask := _make_cyl(0.56, 0.52, 1.15, oak_mat)
		cask.position = Vector3(1.88, 0.95, 0.0)
		root.add_child(cask)
		for coil_i in 4:
			var coil := _make_cyl(0.36, 0.36, 0.10, copper_mat)
			coil.position = Vector3(1.88, 1.75 + float(coil_i) * 0.34, 0.0)
			root.add_child(coil)
		var swan_neck := _make_box(Vector3(1.05, 0.16, 0.16), copper_mat)
		swan_neck.position = Vector3(1.42, 3.18, -0.25)
		swan_neck.rotation_degrees = Vector3(0.0, 0.0, -18.0)
		root.add_child(swan_neck)
		# Submerged Stirring Paddle Rotor right inside the open broth
		rotor.position = Vector3(0.0, 2.86, 0.0)
		root.add_child(rotor)
		var f_hub := _make_cyl(0.26, 0.26, 0.42, brass_mat)
		rotor.add_child(f_hub)
		for fp_i in 4:
			var fp_ang: float = float(fp_i) * PI * 0.5
			var f_arm := _make_box(Vector3(1.25, 0.12, 0.16), brass_mat)
			f_arm.position = Vector3(cos(fp_ang) * 0.55, 0.06, sin(fp_ang) * 0.55)
			f_arm.rotation.y = -fp_ang
			rotor.add_child(f_arm)
			var f_blade := _make_box(Vector3(0.14, 0.48, 0.34), oak_mat)
			f_blade.position = Vector3(cos(fp_ang) * 0.95, -0.14, sin(fp_ang) * 0.95)
			f_blade.rotation.y = -fp_ang
			rotor.add_child(f_blade)
		var aroma_bubbles: Array = []
		var bub_mat: ShaderMaterial = _mat(Color(0.98, 0.86, 0.38, 0.85), 0.18, 0.55)
		for ab_i in 5:
			var ab := _make_sphere(0.14, bub_mat)
			ab.position = Vector3(0.0, 2.85, 0.0)
			root.add_child(ab)
			aroma_bubbles.append(ab)
		var brew_item := _make_fermented_cud_cake_3d()
		brew_item.position = Vector3(0.0, 2.84, 0.55)
		root.add_child(brew_item)
		anim_extra = {
			"tun": tun, "dome": onion_dome, "fire": fire_grate,
			"funnel": herb_funnel, "bubbles": aroma_bubbles, "brew_item": brew_item,
		}

	elif kind == "bale_hopper":
		# Dispatch Bale Holding Hopper ("bale_hopper"): Timber & Slate-Blue Steel Buffer Silo
		# with glass-fronted storage chute showing stacked bales + external fork-lift bale elevator!
		for lx: float in [-1.45, 1.45]:
			for lz: float in [-1.05, 1.05]:
				var leg := _make_box(Vector3(0.24, 1.45, 0.24), iron_mat)
				leg.position = Vector3(lx, 0.92, lz)
				root.add_child(leg)
		var bin_body := _make_box(Vector3(3.15, 2.15, 2.25), body_mat)
		bin_body.position = Vector3(0.0, 2.35, 0.0)
		root.add_child(bin_body)
		for band_y: float in [1.55, 2.35, 3.15]:
			var iron_band := _make_box(Vector3(3.26, 0.14, 2.36), brass_mat)
			iron_band.position = Vector3(0.0, band_y, 0.0)
			root.add_child(iron_band)
		var top_funnel := _make_cyl(1.85, 1.20, 0.85, brass_mat)
		top_funnel.position = Vector3(0.0, 3.82, 0.0)
		root.add_child(top_funnel)
		var sight_frame := _make_box(Vector3(1.65, 1.55, 0.12), iron_mat)
		sight_frame.position = Vector3(0.0, 2.35, 1.14)
		root.add_child(sight_frame)
		var sight_glass := _make_box(Vector3(1.42, 1.32, 0.14), _mat(Color(0.56, 0.86, 0.92), 0.18, 0.45))
		sight_glass.position = Vector3(0.0, 2.35, 1.15)
		root.add_child(sight_glass)
		var stored_stacks: Array = []
		for sb_i in 4:
			var sb_n := _make_bale_3d()
			sb_n.scale = Vector3.ONE * 0.62
			sb_n.position = Vector3(-0.35 + float(sb_i % 2) * 0.70, 1.88 + float(sb_i / 2) * 0.56, 1.24)
			sb_n.visible = false
			root.add_child(sb_n)
			stored_stacks.append(sb_n)
		# External Moving Vertical Fork-Lift Elevator Rails + Lift Carriage + Riding Bale
		for lr_z: float in [-0.36, 0.36]:
			var lr_post := _make_box(Vector3(0.12, 3.75, 0.12), iron_mat)
			lr_post.position = Vector3(1.88, 2.15, lr_z)
			root.add_child(lr_post)
		var lift_fork := Node3D.new()
		lift_fork.position = Vector3(1.98, 1.25, 0.0)
		root.add_child(lift_fork)
		var fork_tray := _make_box(Vector3(0.75, 0.12, 0.88), brass_mat)
		lift_fork.add_child(fork_tray)
		var lift_bale := _make_bale_3d()
		lift_bale.scale = Vector3.ONE * 0.68
		lift_bale.position = Vector3(0.05, 0.34, 0.0)
		lift_fork.add_child(lift_bale)
		var gate_chute := _make_box(Vector3(1.35, 0.65, 1.15), oak_mat)
		gate_chute.position = Vector3(0.0, 0.96, 0.45)
		gate_chute.rotation_degrees = Vector3(18.0, 0.0, 0.0)
		root.add_child(gate_chute)
		rotor.position = Vector3(0.0, 4.42, 0.0)
		root.add_child(rotor)
		var h_hub := _make_cyl(0.45, 0.45, 0.24, brass_mat)
		rotor.add_child(h_hub)
		var h_vane := _make_box(Vector3(2.15, 0.20, 0.22), brass_mat)
		rotor.add_child(h_vane)
		anim_extra = {"stored_bales": stored_stacks, "lift_fork": lift_fork, "lift_bale": lift_bale}

	else:
		# Open-Bed Wrapping, Twine-Strapping & Wax-Stamping Line ("sealer"):
		# Visually shows raw cake entering -> 4 kraft flaps folding over -> twine ring strapping -> crimson wax stamp -> ejector!
		var press_bed := _make_box(Vector3(3.95, 0.82, 2.4), iron_mat)
		press_bed.position = Vector3(0.0, 0.80, 0.0)
		root.add_child(press_bed)
		var rollers: Array = []
		for r_i in 6:
			var r_piv := Node3D.new()
			r_piv.position = Vector3(-1.65 + float(r_i) * 0.66, 1.24, 0.0)
			root.add_child(r_piv)
			var roller := _make_cyl(0.13, 0.13, 2.25, _mat(Color(0.78, 0.82, 0.85), 0.3))
			roller.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			r_piv.add_child(roller)
			rollers.append(r_piv)
		for px: float in [-1.42, 1.42]:
			for pz: float in [-0.94, 0.94]:
				var col_post := _make_cyl(0.11, 0.11, 2.25, brass_mat)
				col_post.position = Vector3(px, 2.25, pz)
				root.add_child(col_post)
		var press_crown := _make_box(Vector3(3.45, 0.56, 2.25), body_mat)
		press_crown.position = Vector3(0.0, 3.22, 0.0)
		root.add_child(press_crown)
		var crown_cap := _make_box(Vector3(3.62, 0.20, 2.42), brass_mat)
		crown_cap.position = Vector3(0.0, 3.55, 0.0)
		root.add_child(crown_cap)
		# Heated Crimson Wax Stamping Ram + Red Wax Nib
		var stamp_ram := Node3D.new()
		stamp_ram.position = Vector3(0.0, 2.58, 0.0)
		root.add_child(stamp_ram)
		var ram_shaft := _make_cyl(0.20, 0.24, 0.95, brass_mat)
		ram_shaft.position = Vector3(0.0, 0.35, 0.0)
		stamp_ram.add_child(ram_shaft)
		var ram_head := _make_cyl(0.46, 0.52, 0.30, brass_mat)
		stamp_ram.add_child(ram_head)
		var wax_die := _make_cyl(0.28, 0.28, 0.14, _mat(Color(0.86, 0.16, 0.14), 0.22))
		wax_die.position = Vector3(0.0, -0.18, 0.0)
		stamp_ram.add_child(wax_die)

		# Orbiting Golden Twine Strapping Arch & Ring around center packaging station
		var twine_ring := Node3D.new()
		twine_ring.position = Vector3(0.0, 1.68, 0.0)
		root.add_child(twine_ring)
		for tr_i in 2:
			var tr_arm := _make_box(Vector3(0.10, 1.48, 0.10), _mat(Color(0.92, 0.78, 0.32), 0.35))
			tr_arm.rotation.x = float(tr_i) * PI * 0.5
			twine_ring.add_child(tr_arm)
		var tr_spool_bob := _make_cyl(0.14, 0.14, 0.24, _mat(Color(0.96, 0.82, 0.36), 0.3))
		tr_spool_bob.position = Vector3(0.0, 0.72, 0.0)
		twine_ring.add_child(tr_spool_bob)

		# 4 Hinged Brown Kraft Wrapping Flaps & Brass Folding Arms around the center station
		var kraft_mat: ShaderMaterial = _mat(Color(0.84, 0.70, 0.48), 0.72)
		var flaps: Array = []
		var flap_specs: Array = [
			[Vector3(-0.52, 1.38, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(-0.24, 0.0, 0.0), Vector3(0.48, 0.06, 0.64)],
			[Vector3(0.52, 1.38, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.24, 0.0, 0.0), Vector3(0.48, 0.06, 0.64)],
			[Vector3(0.0, 1.38, -0.52), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, -0.24), Vector3(0.64, 0.06, 0.48)],
			[Vector3(0.0, 1.38, 0.52), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, 0.24), Vector3(0.64, 0.06, 0.48)],
		]
		for fs: Array in flap_specs:
			var f_piv := Node3D.new()
			f_piv.position = fs[0]
			root.add_child(f_piv)
			var f_leaf := _make_box(fs[3], kraft_mat)
			f_leaf.position = fs[2]
			f_piv.add_child(f_leaf)
			flaps.append({"piv": f_piv, "axis": fs[1]})

		# Raw Entering Cud Cake + Dynamic Wrapped Parcel (kraft paper -> +twine -> +crimson wax rosette!)
		var raw_in := _make_fermented_cud_cake_3d()
		raw_in.position = Vector3(-1.55, 1.62, 0.0)
		root.add_child(raw_in)
		var wrapped_parcel := Node3D.new()
		wrapped_parcel.position = Vector3(0.0, 1.62, 0.0)
		root.add_child(wrapped_parcel)
		var wrap_box := _make_box(Vector3(0.86, 0.54, 0.72), kraft_mat)
		wrapped_parcel.add_child(wrap_box)
		var twine_wrap := Node3D.new()
		wrapped_parcel.add_child(twine_wrap)
		var twine_m: ShaderMaterial = _mat(Color(0.92, 0.78, 0.34), 0.42)
		twine_wrap.add_child(_make_box(Vector3(0.90, 0.58, 0.12), twine_m))
		twine_wrap.add_child(_make_box(Vector3(0.12, 0.58, 0.76), twine_m))
		var wax_seal := _make_cyl(0.16, 0.18, 0.08, _mat(Color(0.86, 0.16, 0.14), 0.22, 0.5))
		wax_seal.position = Vector3(0.0, 0.30, 0.0)
		wrapped_parcel.add_child(wax_seal)
		var ejector := _make_box(Vector3(0.22, 0.42, 0.72), brass_mat)
		ejector.position = Vector3(-0.78, 1.60, 0.0)
		root.add_child(ejector)

		# Heated Copper Red-Wax Melting Pot on Back-Left + Twin Golden Twine Spool Reels on Right
		var wax_pot := _make_cyl(0.46, 0.40, 0.92, copper_mat)
		wax_pot.position = Vector3(-1.55, 1.48, -1.25)
		root.add_child(wax_pot)
		var molten_wax := _make_cyl(0.38, 0.38, 0.14, _mat(Color(0.84, 0.18, 0.16), 0.25))
		molten_wax.position = Vector3(-1.55, 1.92, -1.25)
		root.add_child(molten_wax)
		var spools: Array = []
		for sp_x: float in [-0.75, 0.75]:
			var spool := _make_cyl(0.32, 0.32, 0.42, _mat(Color(0.90, 0.74, 0.32), 0.4))
			spool.position = Vector3(sp_x, 3.68, 0.0)
			root.add_child(spool)
			spools.append(spool)
		rotor.position = Vector3(0.0, 3.88, 0.0)
		root.add_child(rotor)
		var s_wheel := _make_cyl(0.72, 0.72, 0.18, brass_mat)
		rotor.add_child(s_wheel)
		var s_bar_a := _make_box(Vector3(2.15, 0.18, 0.20), brass_mat)
		rotor.add_child(s_bar_a)
		anim_extra = {
			"ram": stamp_ram, "parcel": wrapped_parcel, "raw_in": raw_in,
			"twine_ring": twine_ring, "twine_wrap": twine_wrap, "wax_seal": wax_seal,
			"flaps": flaps, "ejector": ejector, "spools": spools, "rollers": rollers, "wax": molten_wax,
		}

	var lbl := _make_label_3d(title_str)
	lbl.position = Vector3(0.0, 4.2, 0.0)
	lbl.visible = false
	root.add_child(lbl)
	var mast_pos := Vector3(1.48, 3.65, 0.95)
	if kind == "scrubber":
		mast_pos = Vector3(1.25, 3.10, 0.0)
	elif kind == "fermenter":
		mast_pos = Vector3(-1.30, 2.83, 0.80)
	elif kind == "bale_hopper":
		mast_pos = Vector3(-1.35, 3.42, 0.92)
	var yp_cnc := _make_cnc_status_mast_3d(0.68)
	(yp_cnc["root"] as Node3D).position = mast_pos
	root.add_child(yp_cnc["root"])
	var zoo_prefix := kind
	if kind == "fermenter":
		zoo_prefix = "still"
	var yp_zoo_tiers := _attach_zoo_tiers(root, zoo_prefix, 0.84, Vector3.ZERO, true)
	return {"root": root, "rotor": rotor, "cnc_mast": yp_cnc, "label": lbl, "anim": anim_extra, "zoo_tiers": yp_zoo_tiers}


func _build_free_conveyor_segment_3d() -> Dictionary:
	var b_root := Node3D.new()
	b_root.visible = false
	_mill_root.add_child(b_root)

	var oak_mat: ShaderMaterial = _mat(Color(0.58, 0.42, 0.28))
	var iron_mat: ShaderMaterial = _mat(Color(0.24, 0.26, 0.28), 0.45)
	var slate_mat: ShaderMaterial = _mat(Color(0.22, 0.26, 0.30), 0.65)
	var brass_mat: ShaderMaterial = _mat(Color(0.86, 0.70, 0.34), 0.32)

	# Beveled Oak & Iron Conveyor Trough + Brass Roller Drums
	var b_beam := ArtKit3D.make_beveled_box(Vector3(14.0, 0.36, 1.38), 0.08, oak_mat)
	b_root.add_child(b_beam)
	for end_x: float in [-6.85, 6.85]:
		var drum := _make_cyl(0.24, 0.24, 1.44, brass_mat)
		drum.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		drum.position = Vector3(end_x, 0.02, 0.0)
		b_root.add_child(drum)
	for side_z: float in [-0.62, 0.62]:
		var guard := _make_box(Vector3(14.0, 0.46, 0.10), iron_mat)
		guard.position = Vector3(0.0, 0.10, side_z)
		b_beam.add_child(guard)
		for b_i in 7:
			var bolt := _make_box(Vector3(0.18, 0.16, 0.16), brass_mat)
			bolt.position = Vector3(-5.8 + float(b_i) * 1.93, 0.12, side_z)
			b_beam.add_child(bolt)

	var b_track := _make_box(Vector3(13.8, 0.14, 1.02), slate_mat)
	b_track.position = Vector3(0.0, 0.21, 0.0)
	b_root.add_child(b_track)
	for cl_i in 9:
		var cleat := _make_box(Vector3(0.22, 0.08, 0.96), brass_mat)
		cleat.position = Vector3(-5.6 + float(cl_i) * 1.40, 0.09, 0.0)
		b_track.add_child(cleat)

	# 4 Splayed Trestle Support Legs, End Drive Rollers & Side Brass Gearbox (unscaled children on b_root)
	var drums: Array = []
	for end_x: float in [-2.05, 2.05]:
		var drum_grp := Node3D.new()
		drum_grp.position = Vector3(end_x, 0.06, 0.0)
		b_root.add_child(drum_grp)
		var drum := _make_cyl(0.24, 0.24, 1.38, iron_mat)
		drum.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		drum_grp.add_child(drum)
		var cap_hub := _make_cyl(0.14, 0.14, 1.48, brass_mat)
		cap_hub.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		drum_grp.add_child(cap_hub)
		drums.append(drum_grp)
	var leg_groups: Array = []
	for leg_x: float in [-1.65, 1.65]:
		var leg_grp := Node3D.new()
		leg_grp.position = Vector3(leg_x, 0.0, 0.0)
		b_root.add_child(leg_grp)
		for leg_z: float in [-0.54, 0.54]:
			var leg := _make_box(Vector3(0.16, 0.68, 0.16), iron_mat)
			leg.position = Vector3(0.0, -0.34, leg_z)
			leg_grp.add_child(leg)
			var foot := _make_box(Vector3(0.28, 0.08, 0.28), brass_mat)
			foot.position = Vector3(0.0, -0.64, leg_z)
			leg_grp.add_child(foot)
		var cross_bar := _make_box(Vector3(0.12, 0.12, 1.08), oak_mat)
		cross_bar.position = Vector3(0.0, -0.38, 0.0)
		leg_grp.add_child(cross_bar)
		leg_groups.append(leg_grp)
	var side_gear := Node3D.new()
	side_gear.position = Vector3(0.0, -0.04, 0.72)
	b_root.add_child(side_gear)
	var sg_cyl := _make_cyl(0.36, 0.36, 0.14, brass_mat)
	sg_cyl.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	side_gear.add_child(sg_cyl)
	for sg_i in 2:
		var sg_bar := _make_box(Vector3(0.64, 0.10, 0.16), iron_mat)
		sg_bar.rotation.z = float(sg_i) * PI * 0.5
		side_gear.add_child(sg_bar)

	var lumps: Array = []
	for k in 6:
		var item_node := _make_conveyor_stage_item_3d()
		item_node.visible = false
		b_root.add_child(item_node)
		lumps.append(item_node)
	return {
		"root": b_root,
		"beam": b_beam,
		"track": b_track,
		"lumps": lumps,
		"gear": side_gear,
		"drums": drums,
		"legs": leg_groups,
	}


# Stage 1 Cud ("raw" out of Trough): Gross, wet, lumpy multi-tone green cud blob with bile curds, foam bubbles & half-chewed grass stalks!
func _make_raw_cud_blob_3d() -> Node3D:
	var root := Node3D.new()
	var core := _make_sphere(0.28, _mat(Color(0.46, 0.72, 0.22), 0.24, 0.55))
	core.scale = Vector3(1.22, 0.84, 1.14)
	root.add_child(core)
	var lumps: Array = [
		[Vector3(0.17, 0.06, 0.11), 0.18, Color(0.64, 0.90, 0.28)],
		[Vector3(-0.19, -0.05, 0.09), 0.17, Color(0.32, 0.54, 0.16)],
		[Vector3(0.05, 0.15, -0.14), 0.16, Color(0.78, 0.96, 0.42)],
		[Vector3(-0.08, 0.12, 0.15), 0.11, Color(0.88, 0.98, 0.62)],
		[Vector3(0.12, -0.11, -0.10), 0.13, Color(0.48, 0.64, 0.18)],
	]
	for lp: Array in lumps:
		var s := _make_sphere(float(lp[1]), _mat(lp[2], 0.22, 0.52))
		s.position = lp[0]
		root.add_child(s)
	var stalk_mat: ShaderMaterial = _mat(Color(0.22, 0.40, 0.12), 0.50)
	for st_i in 3:
		var stalk := _make_box(Vector3(0.28, 0.032, 0.032), stalk_mat)
		stalk.position = Vector3(float(st_i - 1) * 0.09, 0.05, float(st_i % 2) * 0.08 - 0.04)
		stalk.rotation_degrees = Vector3(float(st_i) * 38.0 - 20.0, float(st_i) * 52.0, float(st_i) * 29.0 - 25.0)
		root.add_child(stalk)
	return root


# Stage 2 Cud ("hopper" out of Silo Hopper): Pressed olive-sage filter-cake loaf with 3 extrusion ridges
func _make_pressed_cud_cake_3d() -> Node3D:
	var root := Node3D.new()
	var loaf := _make_box(Vector3(0.84, 0.36, 0.66), _mat(Color(0.56, 0.67, 0.36), 0.72))
	root.add_child(loaf)
	for rx: float in [-0.22, 0.0, 0.22]:
		var ridge := _make_box(Vector3(0.08, 0.40, 0.68), _mat(Color(0.46, 0.57, 0.30), 0.75))
		ridge.position = Vector3(rx, 0.02, 0.0)
		root.add_child(ridge)
	return root


# Stage 2B Cud ("scrubber" out of Rotary Cud Scrubber): Washed, purified sparkling mint-aqua drum cake with glossy teal band & white soap-suds bubbles!
func _make_scrubbed_cud_cake_3d() -> Node3D:
	var root := Node3D.new()
	var disc := _make_cyl(0.42, 0.44, 0.38, _mat(Color(0.32, 0.84, 0.68), 0.28, 0.35))
	root.add_child(disc)
	var teal_band := _make_cyl(0.45, 0.45, 0.12, _mat(Color(0.18, 0.58, 0.56), 0.32))
	root.add_child(teal_band)
	var top_sheen := _make_cyl(0.34, 0.34, 0.04, _mat(Color(0.68, 0.96, 0.88), 0.18, 0.45))
	top_sheen.position = Vector3(0.0, 0.19, 0.0)
	root.add_child(top_sheen)
	var suds_mat: ShaderMaterial = _mat(Color(0.95, 0.99, 1.0), 0.18, 0.45)
	for sb: Array in [
		[Vector3(-0.16, 0.22, 0.10), 0.11],
		[Vector3(0.15, 0.21, -0.11), 0.10],
		[Vector3(0.02, 0.24, 0.16), 0.08],
		[Vector3(-0.12, 0.20, -0.15), 0.09],
		[Vector3(0.20, 0.19, 0.08), 0.07],
	]:
		var bub := _make_sphere(float(sb[1]), suds_mat)
		bub.position = sb[0]
		root.add_child(bub)
	return root


# Stage 2C Cud ("fermenter" out of Copper Clover Spice Vat): Warm golden-amber spiced clover wheel with copper rim & alpine clover blossoms!
func _make_fermented_cud_cake_3d() -> Node3D:
	var root := Node3D.new()
	var wheel := _make_cyl(0.44, 0.40, 0.42, _mat(Color(0.86, 0.62, 0.22), 0.42, 0.25))
	root.add_child(wheel)
	var cop_rim := _make_cyl(0.46, 0.46, 0.10, _mat(Color(0.76, 0.44, 0.26), 0.32))
	cop_rim.position = Vector3(0.0, -0.04, 0.0)
	root.add_child(cop_rim)
	var glaze := _make_cyl(0.38, 0.41, 0.08, _mat(Color(0.96, 0.78, 0.30), 0.25, 0.35))
	glaze.position = Vector3(0.0, 0.19, 0.0)
	root.add_child(glaze)
	var petal_mat: ShaderMaterial = _mat(Color(0.88, 0.34, 0.62), 0.40)
	var leaf_mat: ShaderMaterial = _mat(Color(0.32, 0.68, 0.26), 0.55)
	for fl_p: Vector3 in [Vector3(-0.14, 0.24, 0.08), Vector3(0.14, 0.24, -0.06), Vector3(0.02, 0.24, -0.14)]:
		var leaf := _make_box(Vector3(0.16, 0.03, 0.09), leaf_mat)
		leaf.position = fl_p + Vector3(0.0, -0.02, 0.0)
		root.add_child(leaf)
		var blossom := _make_sphere(0.085, petal_mat)
		blossom.scale = Vector3(1.1, 0.75, 1.1)
		blossom.position = fl_p + Vector3(0.0, 0.02, 0.0)
		root.add_child(blossom)
	return root


# Stage 3 Cud ("baler" out of Steam-Press Baler): Tall compressed golden-chartreuse rectangular hay/cud bale strapped with twin golden twine bands!
func _make_compressed_bale_3d() -> Node3D:
	var root := Node3D.new()
	var block := _make_box(Vector3(0.96, 0.62, 0.74), _mat(Color(0.74, 0.76, 0.34), 0.74))
	block.position = Vector3(0.0, 0.10, 0.0)
	root.add_child(block)
	var top_layer := _make_box(Vector3(0.98, 0.14, 0.76), _mat(Color(0.84, 0.86, 0.44), 0.70))
	top_layer.position = Vector3(0.0, 0.36, 0.0)
	root.add_child(top_layer)
	var mid_seam := _make_box(Vector3(0.98, 0.08, 0.76), _mat(Color(0.58, 0.62, 0.26), 0.78))
	mid_seam.position = Vector3(0.0, 0.08, 0.0)
	root.add_child(mid_seam)
	var twine_mat: ShaderMaterial = _mat(Color(0.92, 0.74, 0.28), 0.42)
	for tx: float in [-0.24, 0.24]:
		var twine := _make_box(Vector3(0.07, 0.66, 0.78), twine_mat)
		twine.position = Vector3(tx, 0.10, 0.0)
		root.add_child(twine)
	return root


# Stage 4 Cud ("sealer" / "dock"): Crisp Packaged Artisan Market Parcel / Crate (with cedar end-slats, cross-ribbons & crimson wax seal!)
func _make_bale_3d() -> Node3D:
	var n := Node3D.new()
	# Cream parchment/burlap wrapped parcel core
	var wrap := _make_box(Vector3(1.08, 0.70, 0.82), _mat(Color(0.93, 0.88, 0.75), 0.78))
	n.add_child(wrap)
	# Warm cedar wood end-slats
	for ex: float in [-0.51, 0.51]:
		var slat := _make_box(Vector3(0.08, 0.72, 0.84), _mat(Color(0.64, 0.45, 0.28), 0.82))
		slat.position = Vector3(ex, 0.0, 0.0)
		n.add_child(slat)
	# Golden twine cross-ribbons
	for sx: float in [-0.24, 0.24]:
		var strap := _make_box(Vector3(0.07, 0.74, 0.86), _mat(Color(0.86, 0.68, 0.30), 0.5))
		strap.position = Vector3(sx, 0.0, 0.0)
		n.add_child(strap)
	var cross_strap := _make_box(Vector3(1.12, 0.74, 0.07), _mat(Color(0.86, 0.68, 0.30), 0.5))
	n.add_child(cross_strap)
	# Bright crimson-red artisan wax seal stamp on top & side
	var wax_top := _make_cyl(0.16, 0.17, 0.06, _mat(Color(0.78, 0.22, 0.20), 0.35))
	wax_top.position = Vector3(0.0, 0.37, 0.0)
	n.add_child(wax_top)
	var wax_front := _make_sphere(0.13, _mat(Color(0.78, 0.22, 0.20), 0.35))
	wax_front.scale = Vector3(1.0, 1.0, 0.35)
	wax_front.position = Vector3(0.0, 0.04, 0.43)
	n.add_child(wax_front)
	return n


func _make_item_for_stage_3d(stage_id: String) -> Node3D:
	match stage_id:
		"raw":
			var r_n := _make_raw_cud_blob_3d()
			r_n.scale = Vector3.ONE * 1.15
			return r_n
		"hopper":
			return _make_pressed_cud_cake_3d()
		"scrubber":
			return _make_scrubbed_cud_cake_3d()
		"fermenter":
			return _make_fermented_cud_cake_3d()
		"baler":
			return _make_compressed_bale_3d()
		"sealer":
			var s_n := _make_bale_3d()
			s_n.position.y = 0.14
			s_n.scale = Vector3.ONE * 0.86
			return s_n
		"bale_hopper":
			# Blue-Steel Banded Export Crate with Brass Dispatch Tag (distinct from wax-sealed parcel!)
			var bh_n := Node3D.new()
			var crate_core := _make_box(Vector3(1.06, 0.72, 0.84), _mat(Color(0.28, 0.46, 0.64), 0.58))
			bh_n.add_child(crate_core)
			var inner_bale := _make_box(Vector3(0.92, 0.76, 0.70), _mat(Color(0.92, 0.86, 0.68), 0.75))
			bh_n.add_child(inner_bale)
			for bx: float in [-0.46, 0.46]:
				var brace := _make_box(Vector3(0.10, 0.78, 0.88), _mat(Color(0.86, 0.68, 0.28), 0.35))
				brace.position = Vector3(bx, 0.0, 0.0)
				bh_n.add_child(brace)
			bh_n.position.y = 0.14
			return bh_n
		"dock":
			# Palletized Market Export Crate sitting on a cedar shipping pallet
			var dk_n := Node3D.new()
			var pallet := _make_box(Vector3(1.18, 0.12, 0.94), _mat(Color(0.56, 0.38, 0.22), 0.85))
			pallet.position = Vector3(0.0, -0.32, 0.0)
			dk_n.add_child(pallet)
			var d_parcel := _make_bale_3d()
			d_parcel.scale = Vector3.ONE * 0.86
			dk_n.add_child(d_parcel)
			dk_n.position.y = 0.18
			return dk_n
		"moonshine":
			# Oak Bootleg Crate with iron corner bands and 4 glowing emerald/amber Mason Jars with brass lids
			var ms_n := Node3D.new()
			var ms_crate := _make_box(Vector3(0.96, 0.34, 0.76), _mat(Color(0.46, 0.30, 0.18), 0.82))
			ms_crate.position = Vector3(0.0, -0.06, 0.0)
			ms_n.add_child(ms_crate)
			for corner_x: float in [-0.46, 0.46]:
				var strap := _make_box(Vector3(0.06, 0.36, 0.78), _mat(Color(0.24, 0.26, 0.28), 0.45))
				strap.position = Vector3(corner_x, -0.06, 0.0)
				ms_n.add_child(strap)
			for jx_i: int in 2:
				for jz_i: int in 2:
					var j_idx: int = jx_i * 2 + jz_i
					var j_col: Color = Color(0.58, 0.96, 0.42) if j_idx % 2 == 0 else Color(1.0, 0.84, 0.28)
					var jar_pos := Vector3(-0.22 + float(jx_i) * 0.44, 0.22, -0.17 + float(jz_i) * 0.34)
					var jar_body := _make_cyl(0.12, 0.12, 0.34, _mat(j_col, 0.16, 0.62))
					jar_body.position = jar_pos
					ms_n.add_child(jar_body)
					var jar_lid := _make_cyl(0.10, 0.10, 0.06, _mat(Color(0.86, 0.70, 0.34), 0.32))
					jar_lid.position = jar_pos + Vector3(0.0, 0.18, 0.0)
					ms_n.add_child(jar_lid)
			ms_n.position.y = 0.20
			return ms_n
		_:
			# Distinctive Violet-Teal Experimental Cube for any newly added station
			var ex_n := Node3D.new()
			var ex_core := _make_box(Vector3(0.82, 0.56, 0.72), _mat(Color(0.54, 0.36, 0.76), 0.45, 0.42))
			ex_n.add_child(ex_core)
			var ex_band := _make_cyl(0.26, 0.26, 0.60, _mat(Color(0.90, 0.76, 0.28), 0.30))
			ex_n.add_child(ex_band)
			return ex_n


func _make_conveyor_stage_item_3d() -> Node3D:
	var holder := Node3D.new()
	for st_key: String in ["raw", "hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock", "moonshine"]:
		var sub := _make_item_for_stage_3d(st_key)
		sub.name = st_key
		sub.visible = (st_key == "hopper")
		holder.add_child(sub)
	holder.set_meta("active_stage", "hopper")
	return holder


func _set_conveyor_item_stage_3d(holder: Node3D, stage_id: String) -> void:
	var norm_stage: String = stage_id
	if not (norm_stage in ["raw", "hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock", "moonshine"]):
		norm_stage = "hopper"
	if str(holder.get_meta("active_stage", "")) == norm_stage:
		return
	holder.set_meta("active_stage", norm_stage)
	for ch: Node in holder.get_children():
		if ch is Node3D:
			(ch as Node3D).visible = (ch.name == norm_stage)


func _make_label_3d(txt: String) -> Label3D:
	var lbl := Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = false
	lbl.fixed_size = false
	lbl.pixel_size = 0.013
	lbl.font = UiStyle.BOLD_FONT
	lbl.font_size = 42
	lbl.outline_size = 12
	lbl.modulate = Color(0.97, 0.94, 0.84)
	lbl.outline_modulate = Color(0.18, 0.14, 0.10)
	lbl.text = txt
	return lbl


func _make_flat_label_3d(txt: String, px_size: float = 0.0016, col: Color = Color(0.97, 0.94, 0.84)) -> Label3D:
	var lbl := Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	lbl.double_sided = false
	lbl.no_depth_test = false
	lbl.fixed_size = false
	lbl.pixel_size = px_size
	lbl.font = UiStyle.BOLD_FONT
	lbl.font_size = 64
	lbl.outline_size = 16
	lbl.modulate = col
	lbl.outline_modulate = Color(0.02, 0.06, 0.14, 1.0)
	lbl.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	lbl.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	lbl.visibility_range_end = 0.0
	lbl.render_priority = 18
	lbl.outline_render_priority = 17
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = txt
	return lbl


func _make_gold_star_3d(scale_s: float = 1.0) -> Node3D:
	var star_root := Node3D.new()
	var gold_mat: StandardMaterial3D = _make_unshaded_mat(Color(1.0, 0.86, 0.18, 1.0))
	var dark_mat: StandardMaterial3D = _make_unshaded_mat(Color(0.18, 0.11, 0.02, 1.0))
	var disc := _make_cyl(0.16 * scale_s, 0.16 * scale_s, 0.024, dark_mat)
	disc.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	star_root.add_child(disc)
	for p_i in 5:
		var ang_deg: float = float(p_i) * 72.0
		var ray := _make_box(Vector3(0.08 * scale_s, 0.25 * scale_s, 0.032), gold_mat)
		ray.rotation_degrees = Vector3(0.0, 0.0, ang_deg)
		star_root.add_child(ray)
	var center_hub := _make_cyl(0.09 * scale_s, 0.09 * scale_s, 0.036, gold_mat)
	center_hub.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	star_root.add_child(center_hub)
	return star_root


func _make_blueprint_station_icon_3d(st_id: String, icon_scale: float = 1.0) -> Node3D:
	var icon := Node3D.new()
	icon.scale = Vector3(icon_scale, icon_scale, 2.2)
	var line_white: StandardMaterial3D = _make_unshaded_mat(Color(0.94, 0.99, 1.0, 1.0))
	var line_cyan: StandardMaterial3D = _make_unshaded_mat(Color(0.46, 0.88, 1.0, 1.0))
	var line_mint: StandardMaterial3D = _make_unshaded_mat(Color(0.54, 0.98, 0.66, 1.0))
	var line_gold: StandardMaterial3D = _make_unshaded_mat(Color(1.0, 0.86, 0.32, 1.0))
	var line_coral: StandardMaterial3D = _make_unshaded_mat(Color(0.98, 0.44, 0.38, 1.0))

	match st_id:
		"trough":
			# Wide feeding trough basin + rim + splayed legs + 3 blarf droplets splashing in
			var basin := _make_box(Vector3(0.58, 0.20, 0.02), line_white)
			basin.position = Vector3(0.0, -0.06, 0.0)
			icon.add_child(basin)
			var rim := _make_box(Vector3(0.66, 0.05, 0.024), line_cyan)
			rim.position = Vector3(0.0, 0.05, 0.0)
			icon.add_child(rim)
			for lx: float in [-0.22, 0.22]:
				var leg := _make_box(Vector3(0.05, 0.14, 0.02), line_cyan)
				leg.position = Vector3(lx, -0.20, 0.0)
				icon.add_child(leg)
			for d_pos: Vector3 in [Vector3(-0.14, 0.17, 0.01), Vector3(0.0, 0.23, 0.01), Vector3(0.14, 0.16, 0.01)]:
				var drop := _make_cyl(0.055, 0.055, 0.024, line_mint)
				drop.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				drop.position = d_pos
				icon.add_child(drop)
		"hopper":
			# Tall cylindrical silo tank with horizontal bands, domed cap & bottom funnel cone
			var tank := _make_box(Vector3(0.38, 0.36, 0.02), line_white)
			tank.position = Vector3(0.0, 0.05, 0.0)
			icon.add_child(tank)
			for hy: float in [-0.06, 0.05, 0.16]:
				var band := _make_box(Vector3(0.42, 0.03, 0.026), line_gold)
				band.position = Vector3(0.0, hy, 0.0)
				icon.add_child(band)
			var cap := _make_box(Vector3(0.44, 0.06, 0.024), line_cyan)
			cap.position = Vector3(0.0, 0.25, 0.0)
			icon.add_child(cap)
			var funnel_top := _make_box(Vector3(0.30, 0.07, 0.022), line_cyan)
			funnel_top.position = Vector3(0.0, -0.16, 0.0)
			icon.add_child(funnel_top)
			var funnel_bot := _make_box(Vector3(0.14, 0.08, 0.024), line_gold)
			funnel_bot.position = Vector3(0.0, -0.23, 0.0)
			icon.add_child(funnel_bot)
		"scrubber":
			# Rotary drum washer with crossed paddle blades & concentric wash rings
			var outer_drum := _make_cyl(0.25, 0.25, 0.02, line_cyan)
			outer_drum.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			icon.add_child(outer_drum)
			var inner_drum := _make_cyl(0.18, 0.18, 0.024, _make_unshaded_mat(Color(0.04, 0.16, 0.34, 1.0)))
			inner_drum.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			icon.add_child(inner_drum)
			for rot_z: float in [25.0, 115.0]:
				var paddle := _make_box(Vector3(0.42, 0.05, 0.03), line_gold)
				paddle.rotation_degrees = Vector3(0.0, 0.0, rot_z)
				icon.add_child(paddle)
		"fermenter":
			# Clover spice vat with 3-leaf clover emblem inside & top agitator T-handle
			var vat := _make_box(Vector3(0.44, 0.38, 0.02), line_white)
			vat.position = Vector3(0.0, -0.02, 0.0)
			icon.add_child(vat)
			var t_bar := _make_box(Vector3(0.26, 0.045, 0.026), line_gold)
			t_bar.position = Vector3(0.0, 0.23, 0.0)
			icon.add_child(t_bar)
			for leaf_p: Vector3 in [Vector3(0.0, 0.05, 0.015), Vector3(-0.08, -0.04, 0.015), Vector3(0.08, -0.04, 0.015)]:
				var lf := _make_cyl(0.075, 0.075, 0.028, line_mint)
				lf.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				lf.position = leaf_p
				icon.add_child(lf)
		"baler":
			# Hydraulic press frame + top piston ram + compressed rectangular bale
			for px: float in [-0.24, 0.24]:
				var pillar := _make_box(Vector3(0.055, 0.50, 0.022), line_cyan)
				pillar.position = Vector3(px, 0.0, 0.0)
				icon.add_child(pillar)
			var beam_t := _make_box(Vector3(0.54, 0.06, 0.024), line_white)
			beam_t.position = Vector3(0.0, 0.24, 0.0)
			icon.add_child(beam_t)
			var piston := _make_box(Vector3(0.07, 0.16, 0.026), line_gold)
			piston.position = Vector3(0.0, 0.14, 0.0)
			icon.add_child(piston)
			var platen := _make_box(Vector3(0.36, 0.05, 0.028), line_gold)
			platen.position = Vector3(0.0, 0.05, 0.0)
			icon.add_child(platen)
			var bale := _make_box(Vector3(0.34, 0.20, 0.026), line_mint)
			bale.position = Vector3(0.0, -0.10, 0.0)
			icon.add_child(bale)
		"sealer":
			# Parcel block with crossed golden twine straps & large red wax seal stamp
			var pkg := _make_box(Vector3(0.46, 0.34, 0.02), line_white)
			icon.add_child(pkg)
			var strap_h := _make_box(Vector3(0.48, 0.05, 0.026), line_gold)
			icon.add_child(strap_h)
			var strap_v := _make_box(Vector3(0.05, 0.36, 0.026), line_gold)
			icon.add_child(strap_v)
			var seal := _make_cyl(0.105, 0.105, 0.032, line_coral)
			seal.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			icon.add_child(seal)
		"dock":
			# Timber loading platform with peaked canopy roof & pyramid of 3 stacked bales
			var deck := _make_box(Vector3(0.58, 0.06, 0.024), line_white)
			deck.position = Vector3(0.0, -0.18, 0.0)
			icon.add_child(deck)
			for roof_s: float in [-1.0, 1.0]:
				var r_sl := _make_box(Vector3(0.32, 0.045, 0.024), line_cyan)
				r_sl.position = Vector3(roof_s * 0.13, 0.21, 0.0)
				r_sl.rotation_degrees = Vector3(0.0, 0.0, -roof_s * 20.0)
				icon.add_child(r_sl)
			for b_pos: Vector3 in [Vector3(-0.12, -0.07, 0.01), Vector3(0.12, -0.07, 0.01), Vector3(0.0, 0.07, 0.01)]:
				var d_bale := _make_box(Vector3(0.20, 0.12, 0.026), line_gold)
				d_bale.position = b_pos
				icon.add_child(d_bale)
		"truck":
			# Flatbed truck profile with cab, flatbed, cargo bale & 2 wheels
			var bed := _make_box(Vector3(0.58, 0.06, 0.022), line_white)
			bed.position = Vector3(0.0, -0.08, 0.0)
			icon.add_child(bed)
			var cab := _make_box(Vector3(0.20, 0.22, 0.024), line_cyan)
			cab.position = Vector3(0.18, 0.05, 0.0)
			icon.add_child(cab)
			var cargo := _make_box(Vector3(0.28, 0.16, 0.024), line_gold)
			cargo.position = Vector3(-0.11, 0.03, 0.0)
			icon.add_child(cargo)
			for wx: float in [-0.16, 0.16]:
				var wh := _make_cyl(0.085, 0.085, 0.028, line_white)
				wh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				wh.position = Vector3(wx, -0.16, 0.0)
				icon.add_child(wh)
		"moonshine":
			# Copper pot still boiler silhouette, angled lyne arm & glowing mason jar
			var pot := _make_cyl(0.18, 0.21, 0.024, line_gold)
			pot.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			pot.position = Vector3(-0.08, -0.06, 0.0)
			icon.add_child(pot)
			var dome := _make_cyl(0.14, 0.14, 0.024, line_white)
			dome.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			dome.position = Vector3(-0.08, 0.12, 0.0)
			icon.add_child(dome)
			var lyne := _make_box(Vector3(0.26, 0.045, 0.026), line_coral)
			lyne.position = Vector3(0.06, 0.18, 0.0)
			lyne.rotation_degrees = Vector3(0.0, 0.0, -24.0)
			icon.add_child(lyne)
			var jar := _make_box(Vector3(0.14, 0.20, 0.026), line_mint)
			jar.position = Vector3(0.18, -0.04, 0.0)
			icon.add_child(jar)
	return icon


func _rebuild_barn_blueprint_chain() -> void:
	if not _barn_group.has("bp_chain_root") or not is_instance_valid(_barn_group["bp_chain_root"]):
		return
	var s_unlk: bool = Game.is_yard_tech_unlocked("scrubber")
	var f_unlk: bool = Game.is_yard_tech_unlocked("fermenter")
	var w_unlk: bool = Game.is_yard_tech_unlocked("sealer")
	var ms_fed: bool = main != null and main.mill != null and main.mill.is_moonshine_still_fed()
	var sig: int = (1 if s_unlk else 0) + (2 if f_unlk else 0) + (4 if w_unlk else 0) + (8 if ms_fed else 0)
	if sig == _blueprint_sig:
		return
	_blueprint_sig = sig

	var chain_root: Node3D = _barn_group["bp_chain_root"]
	for ch in chain_root.get_children():
		ch.queue_free()

	# Simple blocks with large schematic icons and compact words showing the chain blarf goes through.
	# Unresearched tech is shown greyed-out until researched in the Tech Tree!
	var blocks: Array = [
		["trough", "TROUGH", "Blarf In", false, true],
		["hopper", "HOPPER", "Silo Tank", false, true],
		["scrubber", "★ SCRUBBER" if s_unlk else "SCRUBBER", "+30% Value" if s_unlk else "LOCKED TECH", s_unlk, s_unlk],
		["fermenter", "★ CLOVER" if f_unlk else "CLOVER VAT", "+45% Value" if f_unlk else "LOCKED TECH", f_unlk, f_unlk],
		["baler", "BALER", "Make Bales", false, true],
		["sealer", "★ SEALER" if w_unlk else "WAX SEALER", "+60% Value" if w_unlk else "LOCKED TECH", w_unlk, w_unlk],
	]
	if ms_fed:
		blocks.append(["moonshine", "★ STILL", "1.75x Bootleg", true, true])
	blocks.append(["dock", "DOCK", "Load Bales", false, true])
	blocks.append(["truck", "TRUCK", "Sell $$$", false, true])

	var count: int = blocks.size()
	var usable_w: float = 6.72
	var gap_w: float = 0.24 if count <= 6 else (0.14 if count <= 8 else 0.11)
	var box_w: float = (usable_w - float(count - 1) * gap_w) / float(count)
	var box_h: float = 1.68

	var bp_dark_fill: StandardMaterial3D = _make_unshaded_mat(Color(0.03, 0.12, 0.27, 1.0))
	var bp_locked_fill: StandardMaterial3D = _make_unshaded_mat(Color(0.11, 0.14, 0.19, 1.0))
	var bp_core_border: StandardMaterial3D = _make_unshaded_mat(Color(0.92, 0.98, 1.0, 1.0))
	var bp_tech_border: StandardMaterial3D = _make_unshaded_mat(Color(1.0, 0.86, 0.24, 1.0))
	var bp_locked_border: StandardMaterial3D = _make_unshaded_mat(Color(0.42, 0.48, 0.54, 1.0))
	var bp_div_mat: StandardMaterial3D = _make_unshaded_mat(Color(0.32, 0.72, 0.98, 1.0))

	var icon_sc: float = 1.32 if count <= 5 else (1.06 if count <= 7 else 0.86)
	var name_px: float = 0.00102 if count <= 5 else (0.00084 if count <= 7 else 0.00066)
	var sub_px: float = name_px * 0.85

	for i in count:
		var entry: Array = blocks[i]
		var st_id: String = str(entry[0])
		var title_txt: String = str(entry[1])
		var sub_txt: String = str(entry[2])
		var is_new_tech: bool = bool(entry[3])
		var is_unlocked: bool = bool(entry[4])
		var sx: float = -usable_w * 0.5 + box_w * 0.5 + float(i) * (box_w + gap_w)

		var b_mat: StandardMaterial3D = bp_locked_border if not is_unlocked else (bp_tech_border if is_new_tech else bp_core_border)
		var f_mat: StandardMaterial3D = bp_locked_fill if not is_unlocked else bp_dark_fill
		var outer_box := _make_box(Vector3(box_w, box_h, 0.04), b_mat)
		outer_box.position = Vector3(sx, 0.0, 0.06)
		chain_root.add_child(outer_box)

		var inner_box := _make_box(Vector3(box_w - 0.08, box_h - 0.08, 0.04), f_mat)
		inner_box.position = Vector3(sx, 0.0, 0.09)
		chain_root.add_child(inner_box)

		# Large 3D Blueprint Schematic Icon in the upper 2/3 of the block
		var st_icon := _make_blueprint_station_icon_3d(st_id, icon_sc)
		st_icon.position = Vector3(sx, 0.22, 0.15)
		chain_root.add_child(st_icon)

		# Thin divider line below the large icon
		var divider := _make_box(Vector3(box_w - 0.14, 0.020, 0.04), bp_locked_border if not is_unlocked else (bp_tech_border if is_new_tech else bp_div_mat))
		divider.position = Vector3(sx, -0.30, 0.13)
		chain_root.add_child(divider)

		# Much smaller, well-fitted text labels below the divider line (generous Z offset prevents distance clipping!)
		var name_col: Color = Color(0.55, 0.60, 0.66) if not is_unlocked else (Color(1.0, 0.92, 0.32) if is_new_tech else Color(1.0, 0.99, 0.92))
		var name_lbl := _make_flat_label_3d(title_txt, name_px, name_col)
		name_lbl.position = Vector3(sx, -0.47, 0.21)
		chain_root.add_child(name_lbl)

		var sub_col: Color = Color(0.55, 0.60, 0.66) if not is_unlocked else (Color(0.58, 1.0, 0.80) if is_new_tech else Color(0.76, 0.94, 1.0))
		var sub_lbl := _make_flat_label_3d(sub_txt, sub_px, sub_col)
		sub_lbl.position = Vector3(sx, -0.66, 0.21)
		chain_root.add_child(sub_lbl)

		if is_new_tech:
			var star_badge := _make_gold_star_3d(1.10)
			star_badge.position = Vector3(sx + box_w * 0.36, box_h * 0.5 + 0.04, 0.22)
			chain_root.add_child(star_badge)

		if i < count - 1:
			var arr_x: float = sx + box_w * 0.5 + gap_w * 0.5
			var shaft := _make_box(Vector3(gap_w * 0.55, 0.036, 0.04), bp_tech_border)
			shaft.position = Vector3(arr_x - 0.02, 0.0, 0.15)
			chain_root.add_child(shaft)
			var arr_lbl := _make_flat_label_3d(">", 0.0022 if count <= 6 else 0.0018, Color(1.0, 0.88, 0.34))
			arr_lbl.position = Vector3(arr_x + gap_w * 0.18, 0.0, 0.21)
			chain_root.add_child(arr_lbl)


# --- Per-Frame Input, Farmer Movement, Raycasting & 3D World Sync --------------------

func _input(event: InputEvent) -> void:
	if main == null:
		return
	if _intro_active:
		return
	if main.ui != null and main.ui.is_rebinding():
		return
	if _mail_panel != null and _mail_panel.visible:
		if event is InputEventMouseButton:
			var imb_m: InputEventMouseButton = event
			if imb_m.pressed and imb_m.button_index == MOUSE_BUTTON_LEFT:
				if not _mail_panel.get_global_rect().has_point(imb_m.position):
					close_mail_panel()
					get_viewport().set_input_as_handled()
					return
		if event is InputEventKey and event.pressed and not event.echo:
			var ik_m: InputEventKey = event
			if event.is_action_pressed("map_tablet") or ik_m.keycode == KEY_M or ik_m.physical_keycode == KEY_M:
				close_mail_panel()
				toggle_3d_mode()
				get_viewport().set_input_as_handled()
				return
			if ik_m.keycode == KEY_ESCAPE or event.is_action_pressed("interact"):
				close_mail_panel()
				get_viewport().set_input_as_handled()
				return
		return
	if _inspect_panel != null and _inspect_panel.visible:
		if event is InputEventMouseButton:
			var imb: InputEventMouseButton = event
			if imb.pressed and imb.button_index == MOUSE_BUTTON_LEFT:
				if not _inspect_panel.get_global_rect().has_point(imb.position):
					close_inspect_panel()
					get_viewport().set_input_as_handled()
					return
		if event is InputEventKey and event.pressed and not event.echo:
			var ik: InputEventKey = event
			if event.is_action_pressed("map_tablet") or ik.keycode == KEY_M or ik.physical_keycode == KEY_M:
				close_inspect_panel()
				toggle_3d_mode()
				get_viewport().set_input_as_handled()
				return
			if ik.keycode == KEY_ESCAPE or ik.keycode == KEY_F or ik.keycode == KEY_I or event.is_action_pressed("interact"):
				close_inspect_panel()
				get_viewport().set_input_as_handled()
				return
			if ik.keycode == KEY_U or ik.physical_keycode == KEY_U:
				_on_inspect_upgrade_pressed()
				get_viewport().set_input_as_handled()
				return
			if ik.keycode == KEY_L or ik.physical_keycode == KEY_L:
				if _dispatch_truck_with_bell():
					_refresh_inspect_panel()
				else:
					Sfx.play("thud", -10.0, 0.1)
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed("place_machine"):
				_on_inspect_move_pressed()
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed("dismantle"):
				_on_inspect_dismantle_pressed()
				get_viewport().set_input_as_handled()
				return
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: InputEventKey = event
		if not main.ui.is_window_open() and (event.is_action_pressed("map_tablet") or k.keycode == KEY_M or k.physical_keycode == KEY_M):
			toggle_3d_mode()
			get_viewport().set_input_as_handled()
			return
		if not active_3d:
			if not main.ui.is_window_open():
				if (_placing_machine_id != "" or _placing_trough != null) and (k.keycode == KEY_R or k.physical_keycode == KEY_R):
					_rotate_placing_machine(1)
					get_viewport().set_input_as_handled()
					return
				if k.keycode == KEY_F or k.keycode == KEY_I or k.physical_keycode == KEY_F or k.physical_keycode == KEY_I:
					if _placing_machine_id != "" or _placing_trough != null:
						_finish_placing_machine()
						get_viewport().set_input_as_handled()
						return
					elif _aim_kind in ["machine", "trough", "conveyor", "power_line", "contraption", "truck", "barn", "workbench"]:
						open_inspect_for_aim()
						get_viewport().set_input_as_handled()
						return
				if k.keycode == KEY_Q or k.physical_keycode == KEY_Q:
					if _tablet_frame != null and _tablet_frame.tablet_page == 1:
						_tablet_frame.swipe_dir = -1.0
						_tablet_frame.tablet_page = 0
						_tablet_frame.swipe_anim = 1.0
						var stw_q := create_tween()
						stw_q.tween_method(func(v: float) -> void:
							if is_instance_valid(_tablet_frame):
								_tablet_frame.swipe_anim = v
								_tablet_frame.queue_redraw()
						, 1.0, 0.0, 0.22)
						_tablet_frame.queue_redraw()
					else:
						switch_from_tablet_to_journal(true)
					get_viewport().set_input_as_handled()
					return
				if k.keycode == KEY_E or k.physical_keycode == KEY_E:
					if _tablet_frame != null and _tablet_frame.tablet_page == 0:
						_tablet_frame.swipe_dir = 1.0
						_tablet_frame.tablet_page = 1
						_tablet_frame.swipe_anim = 1.0
						var stw_e := create_tween()
						stw_e.tween_method(func(v: float) -> void:
							if is_instance_valid(_tablet_frame):
								_tablet_frame.swipe_anim = v
								_tablet_frame.queue_redraw()
						, 1.0, 0.0, 0.22)
						_tablet_frame.queue_redraw()
					get_viewport().set_input_as_handled()
					return
				if k.keycode == KEY_L or k.physical_keycode == KEY_L:
					_on_tablet_load_truck()
					get_viewport().set_input_as_handled()
					return
				if event.is_action_pressed("place_conveyor") or k.keycode == KEY_C or k.physical_keycode == KEY_C:
					_cycle_conveyor_or_power_line()
					get_viewport().set_input_as_handled()
					return
				if event.is_action_pressed("place_machine"):
					_on_tablet_cycle_place()
					get_viewport().set_input_as_handled()
					return
				if event.is_action_pressed("dismantle"):
					_dismantle_aim_target()
					get_viewport().set_input_as_handled()
					return
			return
		if k.keycode == KEY_ALT:
			_set_mouse_captured(not _mouse_captured)
			get_viewport().set_input_as_handled()
			return
		if not main.ui.is_window_open():
			if (_placing_machine_id != "" or _placing_trough != null) and (k.keycode == KEY_R or k.physical_keycode == KEY_R):
				_rotate_placing_machine(1)
				get_viewport().set_input_as_handled()
				return
			if k.keycode == KEY_F or k.keycode == KEY_I or k.physical_keycode == KEY_F or k.physical_keycode == KEY_I:
				if _aim_kind in ["machine", "trough", "conveyor", "power_line", "contraption", "truck", "barn", "workbench"]:
					open_inspect_for_aim()
					get_viewport().set_input_as_handled()
					return
			if k.keycode == KEY_1:
				_select_or_prompt_gadget("sickle")
				get_viewport().set_input_as_handled()
				return
			if k.keycode == KEY_2:
				_select_or_prompt_gadget("vacuum")
				get_viewport().set_input_as_handled()
				return
			if k.keycode == KEY_3:
				_select_or_prompt_gadget("espresso")
				get_viewport().set_input_as_handled()
				return
			if k.keycode == KEY_T:
				_quick_buy_or_place_contraption("trampoline")
				get_viewport().set_input_as_handled()
				return
			if k.keycode == KEY_V or k.physical_keycode == KEY_V:
				_toggle_relax_mode()
				get_viewport().set_input_as_handled()
				return
			if k.keycode == KEY_L or k.physical_keycode == KEY_L:
				if not _dispatch_truck_with_bell():
					Sfx.play("thud", -10.0, 0.1)
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed("place_conveyor") or k.keycode == KEY_C or k.physical_keycode == KEY_C:
				_cycle_conveyor_or_power_line()
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed("hire_goat"):
				_try_hire_or_upgrade_goat()
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed("place_machine"):
				_cycle_or_start_placing_machine()
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed("dismantle"):
				_dismantle_aim_target()
				get_viewport().set_input_as_handled()
				return
			if event.is_action_pressed("interact"):
				_interact_with_aim_target(false)
				get_viewport().set_input_as_handled()
				return

	if not active_3d:
		if event is InputEventMouseButton:
			var t_mb: InputEventMouseButton = event
			if t_mb.button_index == MOUSE_BUTTON_RIGHT and t_mb.pressed:
				if _placing_machine_id != "" or _placing_trough != null:
					cancel_placing_machine()
				else:
					_update_tablet_map_hover_and_placement()
					if _aim_kind in ["machine", "trough", "conveyor", "power_line", "contraption"]:
						_dismantle_aim_target()
				get_viewport().set_input_as_handled()
		return

	if main.ui.is_window_open() or (_inspect_panel != null and _inspect_panel.visible):
		if _mouse_captured:
			_set_mouse_captured(false)
		return

	if event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _mouse_captured or _rmb_looking:
			farmer_yaw -= mm.relative.x * 0.0032
			farmer_pitch = clampf(farmer_pitch - mm.relative.y * 0.0028, -1.25, 1.15)

	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var w_dir: int = 1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1
			if _placing_machine_id != "" or _placing_trough != null:
				_rotate_placing_machine(w_dir)
			elif zelda_overhead_3d:
				_overhead_zoom = clampf(_overhead_zoom + float(w_dir) * 0.12, 0.55, 1.90)
			else:
				_cycle_owned_gadget(w_dir)
			get_viewport().set_input_as_handled()
			return
		# Ignore clicks on the top 72px HUD bar or bottom-left controls panel
		if mb.position.y < 76.0 or (mb.position.y > 625.0 and mb.position.x < 1050.0):
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if not zelda_overhead_3d and not _mouse_captured:
				_set_mouse_captured(true)
				get_viewport().set_input_as_handled()
				return
			_interact_with_aim_target(not zelda_overhead_3d)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				if _placing_machine_id in ["conveyor", "power_line"]:
					cancel_placing_machine()
				elif _placing_machine_id != "" or _placing_trough != null:
					_drop_carried_as_mini_3d()
				elif _carried_spilled_slop > 0.01:
					var fwd_drop := Vector3(-sin(farmer_yaw), 0.0, -cos(farmer_yaw))
					var drop_p: Vector3 = farmer_pos + fwd_drop * 1.6
					drop_p.y = 0.0
					_add_to_spilled_blarf_pile_3d(drop_p, _carried_spilled_slop, _carried_spilled_value)
					_carried_spilled_slop = 0.0
					_carried_spilled_value = 0.0
					_drop_blarf_cooldown = 1.6
					Sfx.play("thud", -8.0, 0.12)
					_update_prompt_banner()
				elif _aim_kind in ["machine", "trough", "contraption", "dropped_mini"]:
					_pickup_aim_target_3d()
				elif _aim_kind in ["conveyor", "power_line"]:
					_dismantle_aim_target()
				else:
					_rmb_looking = true
				get_viewport().set_input_as_handled()
			else:
				_rmb_looking = false


func _select_or_prompt_gadget(gid: String) -> void:
	if Game.has_gadget(gid):
		Game.equipped_gadget = gid
		Sfx.play("place", -10.0, 0.08)
	else:
		_set_mouse_captured(false)
		main.ui._windows.open_book("gadgets")


func _cycle_owned_gadget(dir: int) -> void:
	var order: Array = ["none"]
	for gid: String in ["sickle", "vacuum", "espresso"]:
		if Game.has_gadget(gid):
			order.append(gid)
	order.append("journal")
	order.append("tablet")
	var idx: int = order.find(Game.equipped_gadget)
	if idx < 0:
		idx = 0
	Game.equipped_gadget = str(order[posmod(idx + dir, order.size())])
	_carry_toast_timer = 1.8
	_update_prompt_banner()
	Sfx.play("place", -12.0, 0.1)


func _toggle_relax_mode() -> void:
	_relax_mode = not _relax_mode
	if _relax_mode:
		_relax_orbit_yaw = farmer_yaw + 0.65
		if is_instance_valid(_farmer_shadow_body):
			_set_shadows_only_recursive(_farmer_shadow_body, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
		if is_instance_valid(_relax_wheat_stalk):
			_relax_wheat_stalk.visible = true
		if is_instance_valid(_hand_root):
			_hand_root.visible = false
	else:
		if is_instance_valid(_farmer_shadow_body):
			_set_shadows_only_recursive(_farmer_shadow_body, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
		if is_instance_valid(_relax_wheat_stalk):
			_relax_wheat_stalk.visible = false
		if is_instance_valid(_hand_root):
			_hand_root.visible = true
	_update_prompt_banner()
	Sfx.play("place", -10.0, 0.05 if _relax_mode else -0.05)


func _quick_buy_or_place_contraption(kind: String) -> void:
	if kind == "trampoline":
		if Game.buy_trampoline():
			Sfx.play("buy")
			start_placing_machine("trampoline")
		elif Game.trampolines_owned > 0:
			start_placing_machine("trampoline")
		else:
			_set_mouse_captured(false)
			main.ui._windows.open_book("gadgets")
	elif kind == "scratch_post":
		if Game.buy_scratch_post():
			Sfx.play("buy")
			start_placing_machine("scratch_post")
		elif Game.scratch_posts_owned > 0:
			start_placing_machine("scratch_post")
		else:
			_set_mouse_captured(false)
			main.ui._windows.open_book("gadgets")


func _process(delta: float) -> void:
	_animate_kitbash_actors(delta)
	if main == null or main.field == null:
		return
	if _intro_active:
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		_update_intro_screen(delta)
	if main.field != _last_field_ref:
		rebuild_for_field()

	var mail_open: bool = (_mail_panel != null and _mail_panel.visible)
	if (main.ui.is_window_open() or (_inspect_panel != null and _inspect_panel.visible) or mail_open or _intro_active) and _mouse_captured:
		_set_mouse_captured(false)

	# Keep the 3D pasture world alive in the background around the Farmer's held-up 2D Map Tablet!
	_update_clouds_3d(delta)
	_update_weather_3d(delta)
	if active_3d and not _intro_active and (_inspect_panel == null or not _inspect_panel.visible) and not mail_open:
		_update_farmer_movement(delta)
		_update_machine_placement_3d()
		_update_carried_and_thrown_goats(delta)
	elif not active_3d and not _intro_active and (_inspect_panel == null or not _inspect_panel.visible) and not mail_open:
		_update_tablet_map_hover_and_placement()
	_sync_grass_slice()
	_sync_obstacles_3d()
	_sync_troughs_And_pipes_3d(delta)
	_sync_mill_and_barn_3d(delta)
	_sync_contraptions_3d(delta)
	_sync_special_patches_3d(delta)
	_sync_goats_3d(delta)
	_update_flying_3d_blobs(delta)
	_update_barf_splashes_3d(delta)
	_update_floating_texts_3d(delta)
	if active_3d:
		_update_aim_target()
	if _inspect_panel != null and _inspect_panel.visible:
		_refresh_inspect_panel()
	_update_tablet_hand_cursor(delta)
	_update_hud_buttons()
	if _hayloft_secret_cooldown > 0.0:
		_hayloft_secret_cooldown = maxf(0.0, _hayloft_secret_cooldown - delta)
	if _drop_blarf_cooldown > 0.0:
		_drop_blarf_cooldown = maxf(0.0, _drop_blarf_cooldown - delta)
	if _special_toast_panel != null and _special_toast_panel.visible:
		_special_toast_timer -= delta
		if _special_toast_timer <= 0.0:
			_special_toast_panel.visible = false
		elif _special_toast_timer < 0.6:
			_special_toast_panel.modulate.a = clampf(_special_toast_timer / 0.6, 0.0, 1.0)


func _update_clouds_3d(delta: float) -> void:
	var fsize_m: Vector2 = main.field.field_size() * PX_TO_M
	for cd: Dictionary in _cloud_nodes:
		var c_node: Node3D = cd["node"]
		if not is_instance_valid(c_node):
			continue
		var ang: float = fposmod(float(cd["ang"]) + delta * float(cd["speed"]), TAU)
		cd["ang"] = ang
		var rad: float = float(cd["radius"])
		c_node.position = Vector3(
			fsize_m.x * 0.5 + cos(ang) * rad,
			float(cd["y"]),
			fsize_m.y * 0.5 + sin(ang) * rad
		)


func _update_weather_3d(delta: float) -> void:
	_weather_cycle_time = fposmod(_weather_cycle_time + delta, 180.0)
	var t: float = _weather_cycle_time
	Game.weather_rain_active = (t >= 145.0)

	# Smoothly blend Alpine Sun, Golden Hour, and Refreshing Mountain Sun-Shower
	var sun_rot := Vector3(-48.0, -35.0, 0.0)
	var sun_col := Color(1.0, 0.95, 0.84)
	var sun_en: float = 1.15
	var sky_top := Color(0.45, 0.67, 0.78)
	var sky_hor := Color(0.95, 0.90, 0.78)
	var fog_col := Color(0.92, 0.89, 0.78)
	var fog_den: float = 0.0020
	var amb_en: float = 0.82

	var gold_rot := Vector3(-24.0, -56.0, 0.0)
	var gold_col := Color(1.0, 0.76, 0.52)
	var gold_top := Color(0.46, 0.52, 0.72)
	var gold_hor := Color(0.98, 0.72, 0.52)
	var gold_fog := Color(0.94, 0.76, 0.58)

	var rain_rot := Vector3(-40.0, -45.0, 0.0)
	var rain_col := Color(0.84, 0.90, 0.96)
	var rain_top := Color(0.36, 0.48, 0.62)
	var rain_hor := Color(0.68, 0.76, 0.84)
	var rain_fog := Color(0.72, 0.80, 0.88)

	if t >= 97.0 and t < 105.0:
		var u: float = clampf((t - 97.0) / 8.0, 0.0, 1.0)
		sun_rot = sun_rot.lerp(gold_rot, u)
		sun_col = sun_col.lerp(gold_col, u)
		sun_en = lerpf(1.15, 1.02, u)
		sky_top = sky_top.lerp(gold_top, u)
		sky_hor = sky_hor.lerp(gold_hor, u)
		fog_col = fog_col.lerp(gold_fog, u)
		fog_den = lerpf(0.0020, 0.0028, u)
		amb_en = lerpf(0.82, 0.74, u)
	elif t >= 105.0 and t < 139.0:
		sun_rot = gold_rot
		sun_col = gold_col
		sun_en = 1.02
		sky_top = gold_top
		sky_hor = gold_hor
		fog_col = gold_fog
		fog_den = 0.0028
		amb_en = 0.74
	elif t >= 139.0 and t < 145.0:
		var u2: float = clampf((t - 139.0) / 6.0, 0.0, 1.0)
		sun_rot = gold_rot.lerp(rain_rot, u2)
		sun_col = gold_col.lerp(rain_col, u2)
		sun_en = lerpf(1.02, 0.82, u2)
		sky_top = gold_top.lerp(rain_top, u2)
		sky_hor = gold_hor.lerp(rain_hor, u2)
		fog_col = gold_fog.lerp(rain_fog, u2)
		fog_den = lerpf(0.0028, 0.0046, u2)
		amb_en = lerpf(0.74, 0.88, u2)
	elif t >= 145.0:
		var u3: float = clampf((t - 172.0) / 8.0, 0.0, 1.0) if t >= 172.0 else 0.0
		sun_rot = rain_rot.lerp(sun_rot, u3)
		sun_col = rain_col.lerp(sun_col, u3)
		sun_en = lerpf(0.82, 1.15, u3)
		sky_top = rain_top.lerp(sky_top, u3)
		sky_hor = rain_hor.lerp(sky_hor, u3)
		fog_col = rain_fog.lerp(fog_col, u3)
		fog_den = lerpf(0.0046, 0.0020, u3)
		amb_en = lerpf(0.88, 0.82, u3)

	if is_instance_valid(_sun_light):
		_sun_light.rotation_degrees = sun_rot
		_sun_light.light_color = sun_col
		_sun_light.light_energy = sun_en
	if _sky_mat != null:
		_sky_mat.sky_top_color = sky_top
		_sky_mat.sky_horizon_color = sky_hor
	if _world_env != null:
		_world_env.fog_light_color = fog_col
		_world_env.fog_density = fog_den
		_world_env.ambient_light_energy = amb_en
	if is_instance_valid(_rain_root):
		_rain_root.visible = Game.weather_rain_active
		if Game.weather_rain_active and is_instance_valid(_camera):
			_rain_root.global_position = Vector3(_camera.global_position.x, 0.0, _camera.global_position.z)
			for r_entry: Array in _rain_streaks:
				var r_node: Node3D = r_entry[0]
				var ry: float = float(r_entry[2]) - delta * float(r_entry[4])
				if ry < 0.5:
					ry += 13.0
				r_entry[2] = ry
				if is_instance_valid(r_node):
					r_node.position.y = ry


func _update_farmer_movement(delta: float) -> void:
	_update_cut_grass_clippings(delta)
	if _carry_toast_timer > 0.0:
		_carry_toast_timer = maxf(0.0, _carry_toast_timer - delta)
		if _carry_toast_timer <= 0.0:
			_update_prompt_banner()
	var book_open: bool = main.ui.is_window_open()
	if book_open:
		if _relax_mode:
			_toggle_relax_mode()
		_journal_open_anim = move_toward(_journal_open_anim, 1.0, delta * 4.5)
		_sickle_node.visible = false
		_vacuum_node.visible = false
		_espresso_node.visible = false
		if is_instance_valid(_tablet_hand_viewmodel):
			_tablet_hand_viewmodel.visible = false
		_carried_goat_viewmodel.visible = false
		if _sickle_slash_trail != null:
			_sickle_slash_trail.visible = false
		_journal_book_viewmodel.visible = true
		var ease_b: float = 1.0 - pow(1.0 - _journal_open_anim, 3.0)
		_hand_root.position = Vector3(0.45, lerpf(-0.62, -0.35, ease_b), lerpf(-0.42, -0.58, ease_b))
		var open_deg: float = lerpf(78.0, 14.0, ease_b)
		if _journal_cover_l != null:
			_journal_cover_l.rotation_degrees.y = open_deg
			_journal_page_l.rotation_degrees.y = open_deg
		if _journal_cover_r != null:
			_journal_cover_r.rotation_degrees.y = -open_deg
			_journal_page_r.rotation_degrees.y = -open_deg
		return

	_journal_open_anim = 0.0
	_journal_book_viewmodel.visible = false

	# Arrow keys also rotate camera smoothly if the user prefers keyboard look
	var look_x: float = (1.0 if Input.is_physical_key_pressed(KEY_RIGHT) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_LEFT) else 0.0)
	var look_y: float = (1.0 if Input.is_physical_key_pressed(KEY_DOWN) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_UP) else 0.0)
	if absf(look_x) > 0.01:
		farmer_yaw -= look_x * delta * 1.9
	if absf(look_y) > 0.01:
		farmer_pitch = clampf(farmer_pitch - look_y * delta * 1.3, -1.2, 1.1)

	var move_in := Vector2.ZERO
	if Input.is_action_pressed("move_up"):
		move_in.y -= 1.0
	if Input.is_action_pressed("move_down"):
		move_in.y += 1.0
	if Input.is_action_pressed("move_left"):
		move_in.x -= 1.0
	if Input.is_action_pressed("move_right"):
		move_in.x += 1.0
	if move_in.length_squared() > 1.0:
		move_in = move_in.normalized()
	if _relax_mode and move_in.length_squared() > 0.01:
		_toggle_relax_mode()

	var sprinting: bool = Input.is_action_pressed("sprint")
	var spd: float = MOVE_SPEED * (SPRINT_MULT if sprinting else 1.0)
	var fwd := Vector3(-sin(farmer_yaw), 0.0, -cos(farmer_yaw))
	var right := Vector3(cos(farmer_yaw), 0.0, -sin(farmer_yaw))
	var cam_fwd_xz := Vector3(-13.5, 0.0, -17.5).normalized()
	var cam_right_xz := Vector3(17.5, 0.0, -13.5).normalized()
	var wish: Vector3 = ((cam_right_xz * move_in.x + cam_fwd_xz * (-move_in.y)) * spd) if zelda_overhead_3d else ((right * move_in.x + fwd * (-move_in.y)) * spd)
	if zelda_overhead_3d and wish.length_squared() > 0.01:
		var target_yaw: float = atan2(-wish.x, -wish.z)
		farmer_yaw = lerp_angle(farmer_yaw, target_yaw, 1.0 - exp(-14.0 * delta))

	# Check if the farmer is standing on / riding a conveyor belt, Loading Dock, or Truck Flatbed!
	var belt_info: Dictionary = _get_conveyor_under_farmer(Vector2(farmer_pos.x, farmer_pos.z))
	var can_stand: bool = bool(belt_info.get("walk_up", false)) or farmer_pos.y >= 0.22
	var support_y: float = float(belt_info["belt_y"]) if (bool(belt_info["on_belt"]) and can_stand) else 0.0
	if support_y > 0.0 and farmer_pos.y <= support_y + 0.22 and farmer_vel.y <= 0.15:
		var belt_dir: Vector2 = belt_info["dir_xz"]
		wish.x += belt_dir.x * 5.6
		wish.z += belt_dir.y * 5.6

	farmer_vel.x = wish.x
	farmer_vel.z = wish.z

	if farmer_pos.y <= support_y + 0.08 and Input.is_action_pressed("chomp"):
		farmer_vel.y = JUMP_VEL
	else:
		farmer_vel.y -= GRAVITY * delta

	farmer_pos += farmer_vel * delta
	var post_belt: Dictionary = _get_conveyor_under_farmer(Vector2(farmer_pos.x, farmer_pos.z))
	var post_can_stand: bool = bool(post_belt.get("walk_up", false)) or farmer_pos.y >= 0.22 or support_y > 0.0
	var fsize_m: Vector2 = main.field.field_size() * PX_TO_M
	var hill_y: float = maxf(0.0, _terrain_height_at(farmer_pos.x, farmer_pos.z, fsize_m))
	var floor_y: float = maxf(hill_y, float(post_belt["belt_y"]) if (bool(post_belt["on_belt"]) and post_can_stand) else 0.0)
	if bool(post_belt.get("instant_climb", false)) and not Input.is_action_pressed("chomp"):
		farmer_pos.y = floor_y
		farmer_vel.y = 0.0
	elif farmer_pos.y < floor_y:
		if bool(post_belt.get("walk_up", false)) and farmer_vel.y <= 0.05 and floor_y - farmer_pos.y > 0.35:
			farmer_pos.y = move_toward(farmer_pos.y, floor_y, delta * 18.0)
		else:
			farmer_pos.y = floor_y
		farmer_vel.y = maxf(0.0, farmer_vel.y)

	farmer_pos.x = clampf(farmer_pos.x, -95.0, fsize_m.x + 110.0)
	farmer_pos.z = clampf(farmer_pos.z, -95.0, fsize_m.y + 95.0)
	if _farmer_avatar != null and is_instance_valid(_farmer_avatar):
		_farmer_avatar.position = farmer_pos
		_farmer_avatar.rotation.y = farmer_yaw
	if _tablet_frame != null and _tablet_frame.visible and _tablet_frame.tablet_page == 1:
		_tablet_frame.queue_redraw()
	_resolve_farmer_building_collisions()

	var horiz_spd: float = Vector2(farmer_vel.x, farmer_vel.z).length()
	if horiz_spd > 0.5 and farmer_pos.y <= 0.01:
		_walk_bob = fposmod(_walk_bob + delta * horiz_spd * 1.15, TAU)
	else:
		_walk_bob = move_toward(_walk_bob, 0.0, delta * 6.0)

	var bob_y: float = sin(_walk_bob * 2.0) * 0.055 if horiz_spd > 0.5 else 0.0
	_cam_jolt = maxf(0.0, _cam_jolt - delta * 3.8)
	var jolt_y: float = sin(Time.get_ticks_msec() * 0.045) * 0.042 * _cam_jolt
	var jolt_roll: float = cos(Time.get_ticks_msec() * 0.038) * 0.018 * _cam_jolt
	if zelda_overhead_3d:
		if _hand_root != null:
			_hand_root.visible = false
		if _crosshair != null:
			_crosshair.visible = false
		if _farmer_avatar != null and is_instance_valid(_farmer_avatar):
			if not _farmer_avatar.visible:
				_farmer_avatar.visible = true
			_set_shadows_only_recursive(_farmer_avatar, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
			_farmer_avatar.position = farmer_pos
			_farmer_avatar.rotation.y = farmer_yaw
			if _farmer_anim != null and is_instance_valid(_farmer_anim):
				var target_anim: String = "Idle"
				if horiz_spd > 0.6:
					target_anim = "Run" if (sprinting and _farmer_anim.has_animation("Run")) else "Walk"
				if _farmer_anim.has_animation(target_anim) and _farmer_anim.current_animation != target_anim:
					_farmer_anim.play(target_anim, 0.14)
				_farmer_anim.speed_scale = 1.25 if target_anim == "Run" else (1.15 if target_anim == "Walk" else 1.0)
		_update_barn_inside_fade()
		var goal_cam: Vector3 = farmer_pos + Vector3(13.5 * _overhead_zoom, 17.5 * _overhead_zoom, 17.5 * _overhead_zoom)
		_camera.position = _camera.position.lerp(goal_cam, 1.0 - exp(-10.0 * delta)) if _camera.position.distance_to(goal_cam) < 25.0 else goal_cam
		_camera.look_at(farmer_pos + Vector3(0.0, 0.8, 0.0), Vector3.UP)
	elif _relax_mode:
		_relax_orbit_yaw = fposmod(_relax_orbit_yaw + delta * 0.14, TAU)
		var focus_pt: Vector3 = farmer_pos + Vector3(0.0, 1.38, 0.0)
		var cam_off := Vector3(sin(_relax_orbit_yaw) * 4.2, 0.85, cos(_relax_orbit_yaw) * 4.2)
		_camera.position = focus_pt + cam_off
		_camera.look_at(focus_pt, Vector3.UP)
		if is_instance_valid(_relax_wheat_stalk):
			var chew_t: float = Time.get_ticks_msec() * 0.0055
			_relax_wheat_stalk.rotation_degrees = Vector3(14.0 + sin(chew_t) * 6.0, 18.0 + cos(chew_t * 0.7) * 4.0, -10.0 + sin(chew_t * 1.3) * 5.0)
	else:
		_camera.position = farmer_pos + Vector3(0.0, EYE_HEIGHT + bob_y + jolt_y, 0.0)
		_camera.rotation = Vector3(farmer_pitch + jolt_y * 0.35, farmer_yaw, jolt_roll)
	if is_instance_valid(_farmer_shadow_body):
		_farmer_shadow_body.position = farmer_pos
		_farmer_shadow_body.rotation.y = farmer_yaw
		var leg_swing: float = sin(_walk_bob) * 0.42 if horiz_spd > 0.5 else 0.0
		if _farmer_shadow_legs.size() >= 2:
			(_farmer_shadow_legs[0] as Node3D).rotation.x = leg_swing
			(_farmer_shadow_legs[1] as Node3D).rotation.x = -leg_swing

	# Hold Left-Click to continuously use your equipped Farmer Gadget ([1] Sickle, [2] Vacuum, [3] Espresso Sprinkler)!
	_reap_cooldown = maxf(0.0, _reap_cooldown - delta)
	_tool_swing = maxf(0.0, _tool_swing - delta * 3.2)
	var eq_gadget: String = Game.equipped_gadget
	if not zelda_overhead_3d and not _relax_mode and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and _carried_goat == null and _reap_cooldown <= 0.0:
		if eq_gadget in ["sickle", "vacuum", "espresso"] and (_aim_kind == "grass" or _aim_kind == "" or eq_gadget == "vacuum" or eq_gadget == "espresso"):
			var target_p: Vector3 = _aim_world_pos if (_aim_kind == "grass" and _aim_world_pos.distance_to(_camera.global_position) < 9.5) else (farmer_pos + fwd * 3.6)
			_reap_grass_at(target_p)

	# Animate 1st-person hand viewmodel (tools, held journal, held tablet, or empty hands!)
	var holding_blarf: bool = (_carried_goat == null and _carried_spilled_slop > 0.01)
	var holding_box: bool = (_carried_goat == null and not holding_blarf and not _carried_box.is_empty())
	var hands_busy: bool = holding_blarf or holding_box
	_sickle_node.visible = (_carried_goat == null and not hands_busy and eq_gadget == "sickle")
	_vacuum_node.visible = (_carried_goat == null and not hands_busy and eq_gadget == "vacuum")
	_espresso_node.visible = (_carried_goat == null and not hands_busy and eq_gadget == "espresso")
	if is_instance_valid(_tablet_hand_viewmodel):
		_tablet_hand_viewmodel.visible = (_carried_goat == null and not hands_busy and eq_gadget == "tablet")
	_journal_book_viewmodel.visible = (_carried_goat == null and not hands_busy and eq_gadget == "journal")
	if _journal_book_viewmodel.visible:
		if _journal_cover_l != null:
			_journal_cover_l.rotation_degrees.y = 58.0
			_journal_page_l.rotation_degrees.y = 58.0
		if _journal_cover_r != null:
			_journal_cover_r.rotation_degrees.y = -58.0
			_journal_page_r.rotation_degrees.y = -58.0
	_carried_goat_viewmodel.visible = (_carried_goat != null)
	if _carried_blarf_viewmodel != null:
		_carried_blarf_viewmodel.visible = holding_blarf
		if holding_blarf:
			var blarf_wobble: float = sin(Time.get_ticks_msec() * 0.014) * 0.06
			var carry_s: float = clampf(0.85 + _carried_spilled_slop * 0.18, 0.85, 1.55)
			_carried_blarf_viewmodel.scale = Vector3(carry_s + blarf_wobble, carry_s - blarf_wobble, carry_s + blarf_wobble)
	if _carried_box_viewmodel != null:
		_carried_box_viewmodel.visible = holding_box
		if holding_box:
			var box_bob: float = sin(_walk_bob) * 0.015
			_carried_box_viewmodel.position = Vector3(-0.22, -0.07 + box_bob, -0.40)
	if _sickle_blade_mi != null and _sickle_node.visible:
		var s_lv: int = Game.gadget_level("sickle")
		var blade_cols: Array = [
			Color(0.84, 0.88, 0.92),
			Color(0.68, 0.84, 0.96),
			Color(0.94, 0.78, 0.42),
			Color(0.46, 0.92, 0.72),
			Color(1.0, 0.88, 0.34),
		]
		var b_col: Color = blade_cols[clampi(s_lv - 1, 0, blade_cols.size() - 1)]
		_sickle_blade_mi.material_override = _mat_vm(b_col, 0.26)
		var sc_scale: float = 1.0 + float(s_lv - 1) * 0.08
		_sickle_blade_mi.scale = Vector3(sc_scale, sc_scale, 1.0)
	if _vacuum_fan != null and _vacuum_node.visible:
		_vacuum_fan.rotation.z += delta * (26.0 if _tool_swing > 0.05 else 5.0)

	var raise_y: float = 0.03 if (_aim_kind == "grass" or _tool_swing > 0.01) else -0.02
	var base_hand_pos := Vector3(0.38, -0.25 + raise_y + sin(_walk_bob) * 0.016, -0.56)
	if _tool_swing > 0.001 and eq_gadget == "sickle" and _carried_goat == null:
		# p goes from 0.0 (start of swing) to 1.0 (end of swing)
		var p: float = 1.0 - _tool_swing
		var swipe_offset := Vector3.ZERO
		var swipe_rot := Vector3.ZERO
		if p < 0.18:
			# Quick wind-up to the right
			var w: float = p / 0.18
			swipe_offset = Vector3(0.12 * w, 0.09 * w, 0.04 * w)
			swipe_rot = Vector3(18.0 * w, -32.0 * w, -26.0 * w)
		elif p < 0.66:
			# Wide, fast horizontal reaping slash across the screen from right to left!
			var s_t: float = (p - 0.18) / 0.48
			var ease_s: float = 1.0 - pow(1.0 - s_t, 2.4)
			swipe_offset = Vector3(lerpf(0.12, -0.64, ease_s), lerpf(0.09, -0.04, ease_s), -sin(s_t * PI) * 0.18)
			swipe_rot = Vector3(lerpf(18.0, -72.0, ease_s), lerpf(-32.0, 82.0, ease_s), lerpf(-26.0, 68.0, ease_s))
		else:
			# Smooth follow-through & recovery back to right hand rest
			var r_t: float = (p - 0.66) / 0.34
			var ease_r: float = r_t * r_t * (3.0 - 2.0 * r_t)
			swipe_offset = Vector3(-0.64 * (1.0 - ease_r), -0.04 * (1.0 - ease_r), 0.0)
			swipe_rot = Vector3(-72.0 * (1.0 - ease_r), 82.0 * (1.0 - ease_r), 68.0 * (1.0 - ease_r))
		_hand_root.position = base_hand_pos + swipe_offset
		_sickle_node.rotation_degrees = swipe_rot

		# Show glowing crescent slash trail ribbon during the active horizontal cut!
		if _sickle_slash_trail != null:
			var show_slash: bool = (p >= 0.14 and p <= 0.68)
			_sickle_slash_trail.visible = show_slash
			if show_slash:
				var slash_u: float = clampf((p - 0.14) / 0.54, 0.0, 1.0)
				var slash_alpha: float = sin(slash_u * PI) * 0.68
				(_sickle_slash_trail.material_override as StandardMaterial3D).albedo_color = Color(0.98, 0.96, 0.76, slash_alpha)
				_sickle_slash_trail.rotation_degrees = Vector3(8.0, lerpf(-24.0, 28.0, slash_u), -6.0)
	else:
		_hand_root.position = base_hand_pos
		var other_swing: float = sin(_tool_swing * PI) * -32.0
		_sickle_node.rotation_degrees = Vector3.ZERO
		_espresso_node.rotation_degrees = Vector3(other_swing * 0.45, 0.0, 0.0)
		if _sickle_slash_trail != null:
			_sickle_slash_trail.visible = false
	if _carried_goat != null:
		_carried_goat_viewmodel.rotation_degrees = Vector3(sin(Time.get_ticks_msec() * 0.012) * 8.0, 180.0 + sin(Time.get_ticks_msec() * 0.008) * 12.0, 0.0)


func _get_conveyor_under_farmer(pos_xz: Vector2) -> Dictionary:
	if main == null or main.mill == null:
		return {"on_belt": false, "dir_xz": Vector2.ZERO, "belt_y": 0.0, "walk_up": false}
	var m: CudMill = main.mill

	# 0. Check Climbable Pasture Trough & Blarfing Standing Platform (walkable at y = 0.24m)
	for tr: Trough in main.troughs:
		if not is_instance_valid(tr) or tr.ghost or tr == _placing_trough:
			continue
		var tr_3d: Vector3 = to_3d(tr.global_position, 0.0)
		var dx_tr: float = absf(pos_xz.x - tr_3d.x)
		var dz_tr: float = absf(pos_xz.y - tr_3d.z)
		var tr_hw: float = 2.45 if tr.vertical else 2.85
		var tr_hd: float = 2.85 if tr.vertical else 2.45
		if dx_tr <= tr_hw and dz_tr <= tr_hd:
			return {"on_belt": true, "dir_xz": Vector2.ZERO, "belt_y": 0.24, "walk_up": true}

	# 1. Check Climbable Truck Flatbed (1.18m), Engine Hood (1.62m), and Cab Roof (2.95m)
	if m.truck_offset_x < 45.0:
		var trk_3d: Vector3 = _truck_world_pos_3d(m, 0.0)
		var t_scale: float = 1.0 + minf(float(m.truck_level()), 5.0) * 0.06
		var dx_t: float = pos_xz.x - trk_3d.x
		var dz_t: float = pos_xz.y - trk_3d.z
		if dx_t >= -4.25 * t_scale and dx_t <= 3.75 * t_scale and absf(dz_t) <= 2.20 * t_scale:
			var trk_y: float = 1.18 * t_scale
			if dx_t > 1.25 * t_scale and dx_t <= 2.65 * t_scale and farmer_pos.y >= 0.85:
				trk_y = 2.95 * t_scale
			elif dx_t > 2.65 * t_scale and farmer_pos.y >= 0.85:
				trk_y = 1.62 * t_scale
			return {"on_belt": true, "dir_xz": Vector2.ZERO, "belt_y": trk_y, "walk_up": true}

	# 2. Check Climbable Loading Dock Deck (1.10m), Side Stairs, and Canopy Roof (3.95m)
	if Game.is_building_placed("dock") and _placing_machine_id != "dock":
		var dock_3d: Vector3 = to_3d(m.global_position + m.station_pos("dock"), 0.0)
		var d_scale: float = _machine_upgrade_scale_3d(m, "dock")
		var dx_d: float = pos_xz.x - dock_3d.x
		var dz_d: float = pos_xz.y - dock_3d.z
		if dx_d >= -3.95 * d_scale and dx_d <= 3.25 * d_scale and absf(dz_d) <= 2.45 * d_scale:
			var deck_y: float = 1.10 * d_scale
			if dx_d < -2.65 * d_scale:
				var stair_u: float = clampf((dx_d - (-3.95 * d_scale)) / maxf(0.1, 1.30 * d_scale), 0.0, 1.0)
				deck_y = lerpf(0.18, 1.10 * d_scale, stair_u)
			elif farmer_pos.y >= 2.25 * d_scale and absf(dx_d) <= 2.85 * d_scale and absf(dz_d) <= 2.05 * d_scale:
				deck_y = 3.95 * d_scale
			return {"on_belt": true, "dir_xz": Vector2.ZERO, "belt_y": deck_y, "walk_up": true}

	# 2.2. Check Climbable Waterfall Cliff Steps & Overlook Deck (y = 0.55m -> 3.65m)
	if Game.is_building_placed("waterwheel") and _placing_machine_id != "waterwheel":
		var ww_3d: Vector3 = to_3d(m.global_position + m._waterwheel_pos(), 0.0)
		var dx_w: float = pos_xz.x - ww_3d.x
		var dz_w: float = pos_xz.y - ww_3d.z
		if dx_w >= -4.15 and dx_w <= 3.65 and dz_w >= -2.95 and dz_w <= 2.65:
			var ww_y: float = 0.55
			if dx_w <= -1.65:
				var step_u: float = clampf((2.20 - dz_w) / 3.90, 0.0, 1.0)
				ww_y = lerpf(0.45, 3.65, step_u)
			elif dz_w <= -0.35 or farmer_pos.y >= 1.85:
				ww_y = 3.65
			else:
				ww_y = 1.35 if farmer_pos.y >= 0.45 else 0.48
			return {"on_belt": true, "dir_xz": Vector2.ZERO, "belt_y": ww_y, "walk_up": true}

	# 2.5. Check Climbable Yard Processing Machines (Hopper, Scrubber, Fermenter, Baler, Sealer, Bale Hopper)
	for st_id: String in ["hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper"]:
		if not Game.is_building_placed(st_id) or _placing_machine_id == st_id:
			continue
		var st_3d: Vector3 = to_3d(m.global_position + m.station_pos(st_id), 0.0)
		var spec: Dictionary = _machine_footprint_spec(st_id)
		var b_scale: float = _machine_upgrade_scale_3d(m, st_id)
		var hw: float = float(spec["w"]) * 0.52 * b_scale
		var hd: float = float(spec["d"]) * 0.52 * b_scale
		var dx_m: float = absf(pos_xz.x - st_3d.x)
		var dz_m: float = absf(pos_xz.y - st_3d.z)
		if dx_m <= hw + 0.55 and dz_m <= hd + 0.55:
			var top_h: float = 4.60 * b_scale if st_id in ["hopper", "baler"] else 3.25 * b_scale
			var mid_h: float = 1.95 * b_scale if st_id in ["hopper", "baler"] else 1.55 * b_scale
			var edge_u: float = maxf(dx_m / maxf(0.1, hw + 0.55), dz_m / maxf(0.1, hd + 0.55))
			var mach_y: float = 0.52 * b_scale
			if farmer_pos.y >= mid_h - 0.35 or edge_u < 0.56:
				mach_y = top_h if (farmer_pos.y >= mid_h + 0.25 or edge_u < 0.38) else mid_h
			elif edge_u < 0.82:
				mach_y = mid_h
			return {"on_belt": true, "dir_xz": Vector2.ZERO, "belt_y": mach_y, "walk_up": true}

	# 2.8. Check Climbable Red Farm Barn (Main Oak Floor 0.54m, Sloped Interior Hayloft Ladder -> Walkable Hayloft Mezzanine 4.42m -> Roof 6.85m)
	if main.barn != null and _barn_group.has("root"):
		var b_pos: Vector3 = (_barn_group["root"] as Node3D).position
		var bx: float = pos_xz.x - b_pos.x
		var bz: float = pos_xz.y - b_pos.z
		# Exterior right stacked hay bales ramp up to the Barn roof eaves
		if bx >= 4.55 and bx <= 6.85 and bz >= -2.85 and bz <= 0.45:
			var bale_u: float = clampf((-bz + 0.45) / 3.10, 0.0, 1.0)
			return {"on_belt": true, "dir_xz": Vector2.ZERO, "belt_y": lerpf(0.75, 2.85, bale_u), "walk_up": true}
		# Interior left wall gently-sloped Hayloft Ladder (x in [-4.55, -3.05], z in [-4.45, -1.95]):
		# Walk straight up the rungs (-Z) to climb smoothly onto the 4.42m Hayloft Mezzanine, or step back (+Z) to climb down!
		if bx >= -4.55 and bx <= -3.05 and bz >= -4.45 and bz <= -1.95:
			var lad_u: float = clampf((-bz - 2.05) / 1.90, 0.0, 1.0)
			return {"on_belt": true, "dir_xz": Vector2.ZERO, "belt_y": lerpf(0.54, 4.42, lad_u), "walk_up": true, "instant_climb": true}
		# Walkable Upper Barn Hayloft Mezzanine Deck (y = 4.42m) & Gambrel Roof when farmer has climbed up (farmer_pos.y >= 3.10)
		if farmer_pos.y >= 3.10 and absf(bx) <= 5.65 and bz >= -7.45 and bz <= 0.35:
			var in_hayloft_hatch: bool = farmer_pos.y < 6.45 and bx >= 4.40 and absf(bz + 5.25) <= 0.78
			var roof_y: float = 4.42
			if not in_hayloft_hatch and (farmer_pos.y >= 6.45 or absf(bx) > 4.72):
				var ridge_u: float = 1.0 - clampf(absf(bx) / 5.25, 0.0, 1.0)
				roof_y = lerpf(6.00, 8.00, ridge_u)
			return {"on_belt": true, "dir_xz": Vector2.ZERO, "belt_y": roof_y, "walk_up": true}
		# Main Barn Interior Oak Plank Floor (y = 0.54m)
		if farmer_pos.y < 3.10 and absf(bx) <= 4.68 and bz >= -6.98 and bz <= 0.15:
			return {"on_belt": true, "dir_xz": Vector2.ZERO, "belt_y": 0.54, "walk_up": true}

	# 3. Check Placed Conveyor Belts (including elevated sloped ramps up to Dock, Truck & Hayloft Hatch!)
	var segments: Array = []
	for st: Dictionary in m.compute_conveyor_flow_states():
		var r_from_2d: Vector2 = st.get("from_2d", Vector2.ZERO)
		var r_to_2d: Vector2 = st.get("to_2d", Vector2.ZERO)
		var f_st: String = str(st.get("from_station", ""))
		var t_st: String = str(st.get("to_station", ""))
		var f_y: float = 4.45 if f_st == "moonshine" else (1.44 if f_st == "truck" else (1.08 if f_st == "dock" else 0.85))
		var t_y: float = 4.45 if t_st == "moonshine" else (1.44 if t_st == "truck" else (1.08 if t_st == "dock" else 0.85))
		segments.append([to_3d(m.global_position + r_from_2d, 0.0), to_3d(m.global_position + r_to_2d, 0.0), f_y, t_y])
	for seg_entry: Array in segments:
		var p_from: Vector3 = seg_entry[0]
		var p_to: Vector3 = seg_entry[1]
		var from_y: float = float(seg_entry[2])
		var to_y: float = float(seg_entry[3])
		var seg := Vector2(p_to.x - p_from.x, p_to.z - p_from.z)
		var seg_len: float = seg.length()
		if seg_len < 0.1:
			continue
		var dir: Vector2 = seg / seg_len
		var nrm := Vector2(-dir.y, dir.x)
		var mid := Vector2((p_from.x + p_to.x) * 0.5, (p_from.z + p_to.z) * 0.5)
		var rel: Vector2 = pos_xz - mid
		var along: float = rel.dot(dir)
		var perp: float = rel.dot(nrm)
		if absf(along) <= seg_len * 0.5 + 0.42 and absf(perp) <= 0.98:
			var u_along: float = clampf((along / maxf(0.1, seg_len)) + 0.5, 0.0, 1.0)
			var b_y: float = lerpf(from_y, to_y, u_along)
			var is_ramp: bool = maxf(from_y, to_y) > 1.2
			return {"on_belt": true, "dir_xz": dir, "belt_y": b_y, "walk_up": is_ramp}
	return {"on_belt": false, "dir_xz": Vector2.ZERO, "belt_y": 0.0, "walk_up": false}


func _push_xz_out_of_box(pos_xz: Vector2, center_x: float, center_z: float, half_w: float, half_d: float) -> Vector2:
	var dx: float = pos_xz.x - center_x
	var dz: float = pos_xz.y - center_z
	var ox: float = half_w - absf(dx)
	var oz: float = half_d - absf(dz)
	if ox > 0.0 and oz > 0.0:
		if ox < oz:
			pos_xz.x = center_x + (half_w if dx >= 0.0 else -half_w)
		else:
			pos_xz.y = center_z + (half_d if dz >= 0.0 else -half_d)
	return pos_xz


func _push_xz_out_of_oriented_segment(pos_xz: Vector2, p_from: Vector3, p_to: Vector3, half_width: float, end_pad: float) -> Vector2:
	var seg := Vector2(p_to.x - p_from.x, p_to.z - p_from.z)
	var seg_len: float = seg.length()
	if seg_len < 0.05:
		return _push_xz_out_of_box(pos_xz, p_from.x, p_from.z, half_width, half_width)
	var dir: Vector2 = seg / seg_len
	var nrm := Vector2(-dir.y, dir.x)
	var mid := Vector2((p_from.x + p_to.x) * 0.5, (p_from.z + p_to.z) * 0.5)
	var rel: Vector2 = pos_xz - mid
	var along: float = rel.dot(dir)
	var perp: float = rel.dot(nrm)
	var half_len: float = seg_len * 0.5 + end_pad
	var ox: float = half_len - absf(along)
	var oz: float = half_width - absf(perp)
	if ox > 0.0 and oz > 0.0:
		if oz <= ox:
			var target_perp: float = half_width if perp >= 0.0 else -half_width
			return mid + dir * along + nrm * target_perp
		else:
			var target_along: float = half_len if along >= 0.0 else -half_len
			return mid + dir * target_along + nrm * perp
	return pos_xz


func _push_farmer_out_of_box(center_x: float, center_z: float, half_w: float, half_d: float) -> void:
	var res: Vector2 = _push_xz_out_of_box(Vector2(farmer_pos.x, farmer_pos.z), center_x, center_z, half_w, half_d)
	farmer_pos.x = res.x
	farmer_pos.z = res.y


func _push_farmer_out_of_oriented_segment(p_from: Vector3, p_to: Vector3, half_width: float, end_pad: float) -> void:
	var res: Vector2 = _push_xz_out_of_oriented_segment(Vector2(farmer_pos.x, farmer_pos.z), p_from, p_to, half_width, end_pad)
	farmer_pos.x = res.x
	farmer_pos.z = res.y


func _machine_upgrade_scale_3d(m: CudMill, st_id: String) -> float:
	match st_id:
		"hopper":
			return 1.0 + minf(float(m.hopper_level()), 5.0) * 0.08
		"baler":
			return 1.0 + minf(float(m.baler_level()), 5.0) * 0.08
		"dock":
			return 1.0 + minf(float(m.dock_level()), 5.0) * 0.075
		"scrubber", "fermenter", "sealer", "bale_hopper":
			return 1.0 + float(maxi(0, Game.yard_machine_level(st_id) - 1)) * 0.10
		"waterwheel":
			return 1.0 + float(maxi(0, Game.waterwheel_level - 1)) * 0.07
		"trough":
			return 1.0 + minf(float(Game.level_of("deeper_troughs")), 5.0) * 0.08
		"truck":
			return 1.0 + minf(float(m.truck_level()), 5.0) * 0.06
	return 1.0


func _resolve_actor_xz_collisions(pos_xz: Vector2, rad: float, is_farmer: bool) -> Vector2:
	# Run 2 passes so sliding into a corner between a building and conveyor never clips through
	for _pass_i in 2:
		# 1. Enlarged Barn Hollow Walls, Exterior Barrels, and Interior Tool Workbench
		#    (Climbable by the farmer via the exterior right hay bales or interior hayloft ladder!)
		if main.barn != null and _barn_group.has("root"):
			var b_pos: Vector3 = (_barn_group["root"] as Node3D).position
			if is_farmer:
				if farmer_pos.y < 7.55:
					# Solid Side & Back Barn Walls (matching 1.35x Barn footprint, leaving center doorway open)
					pos_xz = _push_xz_out_of_box(pos_xz, b_pos.x - 5.80, b_pos.z - 0.40, 0.45 + rad, 5.10 + rad)
					pos_xz = _push_xz_out_of_box(pos_xz, b_pos.x + 5.80, b_pos.z - 0.40, 0.45 + rad, 5.10 + rad)
					pos_xz = _push_xz_out_of_box(pos_xz, b_pos.x, b_pos.z - 5.45, 6.00 + rad, 0.45 + rad)
					if farmer_pos.y < 3.10:
						# Front-Left & Front-Right Barn walls (leaving wide doorway x in [-2.35, 2.35] open)
						pos_xz = _push_xz_out_of_box(pos_xz, b_pos.x - 4.10, b_pos.z + 4.60, 1.70 + rad, 0.45 + rad)
						pos_xz = _push_xz_out_of_box(pos_xz, b_pos.x + 4.10, b_pos.z + 4.60, 1.70 + rad, 0.45 + rad)
					else:
						pos_xz = _push_xz_out_of_box(pos_xz, b_pos.x, b_pos.z + 4.60, 6.00 + rad, 0.45 + rad)
			if is_farmer and main.field != null:
				var fsize_m_g: Vector2 = main.field.field_size() * PX_TO_M
				if not Game.rockslide_cleared:
					pos_xz = _push_xz_out_of_box(pos_xz, -32.0, -8.0, 6.5 + rad, 11.0 + rad)
				if not Game.dirt_se_cleared:
					pos_xz = _push_xz_out_of_box(pos_xz, fsize_m_g.x + 34.0, fsize_m_g.y + 22.0, 6.5 + rad, 6.5 + rad)
				if pos_xz.x > -82.0 and pos_xz.x < fsize_m_g.x + 52.0:
					var river_z: float = fsize_m_g.y + 28.0 + clampf((pos_xz.x + 80.0) / (fsize_m_g.x + 130.0), 0.0, 1.0) * 14.0
					if not Game.bridge_built or absf(pos_xz.x - 2.0) > 2.8:
						pos_xz = _push_xz_out_of_box(pos_xz, pos_xz.x, river_z, 120.0, 3.8 + rad)
				if farmer_pos.y < 2.50:
					# Exterior left water barrels
					pos_xz = _push_xz_out_of_box(pos_xz, b_pos.x - 6.05, b_pos.z - 1.10, 0.90 + rad, 0.95 + rad)
					# Interior Barn Tool Workbench table (mounted along the Right Interior Wall at x = +3.88, z = -3.60)
					pos_xz = _push_xz_out_of_box(pos_xz, b_pos.x + 3.88, b_pos.z - 3.60, 0.66 + rad, 1.62 + rad)
			else:
				# Keep goats outside the entire Barn building & porch footprint
				pos_xz = _push_xz_out_of_box(pos_xz, b_pos.x, b_pos.z - 3.55, 6.20 + rad, 3.85 + rad)

		# 2. Placed Yard Buildings (Hopper, Scrubber, Fermenter, Baler, Sealer, Dock, Waterwheel), Conveyor Belts & Parked Truck
		#    All buildings & machines are climbable by the farmer; only goats are pushed out horizontally!
		if main.mill != null:
			var m: CudMill = main.mill
			if not is_farmer:
				var station_ids: Array = ["hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock", "waterwheel"]
				for st_id: String in station_ids:
					if not Game.is_building_placed(st_id):
						continue
					var st_3d: Vector3 = to_3d(m.global_position + m.station_pos(st_id), 0.0)
					var spec: Dictionary = _machine_footprint_spec(st_id)
					var b_scale: float = _machine_upgrade_scale_3d(m, st_id)
					var hw: float = float(spec["w"]) * 0.49 * b_scale + rad
					var hd: float = float(spec["d"]) * 0.49 * b_scale + rad
					pos_xz = _push_xz_out_of_box(pos_xz, st_3d.x, st_3d.z, hw, hd)

			# Placed Straight-Line Conveyor Belts:
			# Solid when walking on the ground, and jumpable when pressing Space (farmer_pos.y > 0.25 or farmer_vel.y > 0.4)!
			var farmer_jumping_over_belt: bool = is_farmer and (farmer_pos.y > 0.25 or farmer_vel.y > 0.4)
			if not farmer_jumping_over_belt:
				var flow_states: Array = m.compute_conveyor_flow_states()
				for st: Dictionary in flow_states:
					var p_from_3d: Vector3 = to_3d(m.global_position + Vector2(st["from_2d"]), 0.0)
					var p_to_3d: Vector3 = to_3d(m.global_position + Vector2(st["to_2d"]), 0.0)
					pos_xz = _push_xz_out_of_oriented_segment(pos_xz, p_from_3d, p_to_3d, 0.96 + rad, 0.38 + rad)
				for cv_raw: Dictionary in Game.get_field_conveyors():
					var r_from_2d: Vector2 = cv_raw.get("from", cv_raw.get("pos", Vector2.ZERO))
					var r_to_2d: Vector2 = cv_raw.get("to", cv_raw.get("pos", Vector2.ZERO))
					var r_from_3d: Vector3 = to_3d(m.global_position + r_from_2d, 0.0)
					var r_to_3d: Vector3 = to_3d(m.global_position + r_to_2d, 0.0)
					pos_xz = _push_xz_out_of_oriented_segment(pos_xz, r_from_3d, r_to_3d, 0.92 + rad, 0.32 + rad)

			if m.truck_offset_x < 45.0:
				var trk_3d: Vector3 = _truck_world_pos_3d(m, 0.0)
				var t_scale: float = 1.0 + minf(float(m.truck_level()), 5.0) * 0.06
				if is_farmer:
					# Once on the flatbed (farmer_pos.y >= 0.85), the farmer can climb right up onto the truck cab & hood!
					if farmer_pos.y < 0.85:
						pos_xz = _push_xz_out_of_box(pos_xz, trk_3d.x + 2.35 * t_scale, trk_3d.z, 1.15 * t_scale + rad, 1.55 * t_scale + rad)
				else:
					pos_xz = _push_xz_out_of_box(pos_xz, trk_3d.x, trk_3d.z, 3.85 * t_scale + rad, 1.95 * t_scale + rad)

		# 3. Placed Pasture Contraptions (Scratching Posts & Trampolines) - Troughs are sunken into the ground & climbable!
		if is_farmer:
			for sp_item: Dictionary in _scratch_post_nodes:
				var sp_pos: Vector3 = sp_item["pos"]
				if farmer_pos.y < 1.85:
					pos_xz = _push_xz_out_of_box(pos_xz, sp_pos.x, sp_pos.z, 1.05 + rad, 1.05 + rad)
			for tr_item: Dictionary in _trampoline_nodes:
				var tp_pos: Vector3 = tr_item["pos"]
				if farmer_pos.y < 0.55:
					pos_xz = _push_xz_out_of_box(pos_xz, tp_pos.x, tp_pos.z, 1.42 + rad, 1.42 + rad)

			# 4. Prevent Farmer from clipping through Farm Trees, Pasture Obstacles, and Ghibli Hills!
			if main != null and main.farm != null:
				for tr_arr: Array in main.farm._trees:
					var t_pos2d: Vector2 = tr_arr[0]
					var t_r_m: float = maxf(0.46, float(tr_arr[1]) * PX_TO_M * 0.44) + rad
					pos_xz = _push_xz_out_of_circle(pos_xz, t_pos2d.x * PX_TO_M, t_pos2d.y * PX_TO_M, t_r_m)
			if main != null and main.field != null:
				for obs: Obstacle in main.field.obstacles:
					if is_instance_valid(obs) and obs.kind in ["tree", "rock"]:
						var obs_3d: Vector3 = to_3d(obs.global_position, 0.0)
						var obs_r: float = maxf(0.45, obs.radius * PX_TO_M * 0.62) + rad
						pos_xz = _push_xz_out_of_circle(pos_xz, obs_3d.x, obs_3d.z, obs_r)
				var fsize_m: Vector2 = main.field.field_size() * PX_TO_M
				var hwy_z: float = fsize_m.y * 0.56
	return pos_xz


func _push_xz_out_of_circle(pos_xz: Vector2, cx: float, cz: float, radius: float) -> Vector2:
	var d := Vector2(pos_xz.x - cx, pos_xz.y - cz)
	var dist: float = d.length()
	if dist < radius:
		var n: Vector2 = d / dist if dist > 0.001 else Vector2(0.0, 1.0)
		return Vector2(cx, cz) + n * radius
	return pos_xz


func _push_xz_out_of_ellipse(pos_xz: Vector2, cx: float, cz: float, rx: float, rz: float) -> Vector2:
	if rx <= 0.01 or rz <= 0.01:
		return pos_xz
	var nx: float = (pos_xz.x - cx) / rx
	var nz: float = (pos_xz.y - cz) / rz
	var d2: float = nx * nx + nz * nz
	if d2 < 1.0:
		var d: float = sqrt(d2)
		if d > 0.001:
			return Vector2(cx + (nx / d) * rx, cz + (nz / d) * rz)
		return Vector2(cx, cz + rz)
	return pos_xz


func _update_barn_inside_fade() -> void:
	if not _barn_group.has("root") or not is_instance_valid(_barn_group["root"]):
		return
	var b_pos: Vector3 = (_barn_group["root"] as Node3D).position
	var inside: bool = zelda_overhead_3d and absf(farmer_pos.x - b_pos.x) < 6.0 and farmer_pos.z > b_pos.z - 5.6 and farmer_pos.z < b_pos.z + 4.8
	if inside == _barn_faded:
		return
	_barn_faded = inside
	if _barn_fade_cache.is_empty() and _barn_group.has("barn_tiers"):
		var bt: Dictionary = _barn_group["barn_tiers"]
		for key_t: String in ["t1", "t2", "t3"]:
			if bt.has(key_t) and is_instance_valid(bt[key_t]):
				var st_b: Array[Node] = [bt[key_t] as Node]
				while not st_b.is_empty():
					var cur_b: Node = st_b.pop_back()
					for ch_b in cur_b.get_children():
						st_b.append(ch_b)
					if cur_b is MeshInstance3D:
						var mi_b := cur_b as MeshInstance3D
						if mi_b.mesh == null:
							continue
						for s_i in mi_b.mesh.get_surface_count():
							var orig_m: Material = mi_b.get_active_material(s_i)
							var fade_m := StandardMaterial3D.new()
							fade_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
							fade_m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
							var base_col := Color(0.68, 0.34, 0.28, 0.14)
							if orig_m is BaseMaterial3D:
								base_col = (orig_m as BaseMaterial3D).albedo_color
								base_col.a = 0.14
							fade_m.albedo_color = base_col
							_barn_fade_cache.append([mi_b, s_i, orig_m, fade_m])
	for entry: Array in _barn_fade_cache:
		var mi_e: MeshInstance3D = entry[0]
		if is_instance_valid(mi_e):
			mi_e.set_surface_override_material(int(entry[1]), entry[3] if inside else entry[2])


func _resolve_farmer_building_collisions() -> void:
	var resolved: Vector2 = _resolve_actor_xz_collisions(Vector2(farmer_pos.x, farmer_pos.z), 0.46, true)
	farmer_pos.x = resolved.x
	farmer_pos.z = resolved.y


## Smooth cubic Bezier curve for the Market Highway:
## Curves out from the Truck Dock, swings south-east AROUND the foreground hill (keeping the Loading Dock 100% clear),
## and hooks northward behind the hill into the overlapping mountain valley!
func _truck_road_pose_3d(fsize_m: Vector2, u: float, y_h: float = 0.0) -> Dictionary:
	var t: float = clampf(u, 0.0, 1.0)
	var hwy_z: float = fsize_m.y * 0.56
	var p0 := Vector3(fsize_m.x + 12.0, y_h, hwy_z)
	var p1 := Vector3(fsize_m.x + 22.0, y_h, hwy_z + 15.0)
	var p2 := Vector3(fsize_m.x + 48.0, y_h, hwy_z + 13.5)
	var p3 := Vector3(fsize_m.x + 44.0, y_h, hwy_z - 24.0)
	var omt: float = 1.0 - t
	var pos: Vector3 = (omt * omt * omt) * p0 + (3.0 * omt * omt * t) * p1 + (3.0 * omt * t * t) * p2 + (t * t * t) * p3
	var tang: Vector3 = 3.0 * (omt * omt) * (p1 - p0) + 6.0 * (omt * t) * (p2 - p1) + 3.0 * (t * t) * (p3 - p2)
	var yaw: float = -atan2(tang.z, tang.x)
	return {"pos": pos, "yaw": yaw}


func _build_truck_sign_3d(fsize_m: Vector2, hwy_z: float) -> void:
	var sign_root := Node3D.new()
	var sign_pos := Vector3(fsize_m.x + 8.0, 0.0, hwy_z + 7.2)
	sign_root.position = sign_pos
	sign_root.rotation_degrees.y = -145.0
	_env_root.add_child(sign_root)

	var post_mat := _mat(Color(0.28, 0.20, 0.13), 0.88)
	var board_mat := _mat(Color(0.09, 0.13, 0.15), 0.72)
	var card_mat := _mat(Color(0.12, 0.18, 0.20), 0.76)
	var header_mat := _mat(Color(0.20, 0.26, 0.22), 0.65)
	var trim_mat := _mat(Color(0.76, 0.58, 0.26), 0.42)
	var roof_mat := _mat(Color(0.24, 0.30, 0.35), 0.65)
	var track_mat := _mat(Color(0.05, 0.07, 0.08), 0.85)

	# Heavy Skewed Cartoon Timber Support Posts + Brass-Riveted Telemetry Billboard (50/50 A+D)
	for sx: float in [-1.92, 1.92]:
		var skew_dir: float = -0.14 if sx < 0.0 else 0.14
		var post := ArtKit3D.make_skewed_box(Vector3(0.24, 4.10, 0.24), Vector2(skew_dir, 0.0), 0.84, post_mat)
		post.position = Vector3(sx, 2.05, 0.0)
		sign_root.add_child(post)
		var footing := ArtKit3D.make_skewed_box(Vector3(0.42, 0.34, 0.42), Vector2.ZERO, 0.80, _mat(Color(0.45, 0.43, 0.39), 0.90))
		footing.position = Vector3(sx, 0.17, 0.0)
		sign_root.add_child(footing)
	var brace_beam := _make_box(Vector3(4.10, 0.18, 0.18), post_mat)
	brace_beam.position = Vector3(0.0, 0.85, 0.0)
	sign_root.add_child(brace_beam)

	# Large Skewed & Brass-Trimmed Telemetry Billboard
	var backing := ArtKit3D.make_skewed_box(Vector3(4.62, 2.74, 0.20), Vector2(0.08, 0.0), 1.04, trim_mat)
	backing.position = Vector3(0.0, 2.65, 0.0)
	sign_root.add_child(backing)
	var sign_gauge := ArtKit3D.make_gauge_dial(0.32, trim_mat, _mat(Color(0.96, 0.94, 0.84), 0.5), _mat(Color(0.88, 0.22, 0.18), 0.4))
	(sign_gauge["root"] as Node3D).position = Vector3(1.88, 3.68, 0.14)
	sign_root.add_child(sign_gauge["root"])
	var sign_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([Vector3(-1.85, 3.85, -0.04), Vector3(-1.95, 4.45, -0.10), Vector3(-1.60, 4.72, -0.15)]), 0.11, _mat(Color(0.76, 0.46, 0.28), 0.28))
	sign_root.add_child(sign_pipe)

	var face := _make_box(Vector3(4.32, 2.48, 0.08), board_mat)
	face.position = Vector3(0.0, 2.65, 0.07)
	sign_root.add_child(face)

	# Header Banner Plaque
	var hdr_plate := _make_box(Vector3(4.12, 0.46, 0.04), header_mat)
	hdr_plate.position = Vector3(0.0, 3.60, 0.11)
	sign_root.add_child(hdr_plate)

	var status_led_mat := StandardMaterial3D.new()
	status_led_mat.albedo_color = Color(0.24, 0.95, 0.48)
	status_led_mat.emission_enabled = true
	status_led_mat.emission = Color(0.24, 0.95, 0.48)
	status_led_mat.emission_energy_multiplier = 1.4
	var status_led := _make_sphere(0.10, status_led_mat)
	status_led.position = Vector3(-1.82, 3.60, 0.14)
	sign_root.add_child(status_led)

	var hdr_lbl := Label3D.new()
	hdr_lbl.position = Vector3(-1.60, 3.60, 0.15)
	hdr_lbl.pixel_size = 0.0068
	hdr_lbl.font_size = 28
	hdr_lbl.outline_size = 6
	hdr_lbl.modulate = Color(1.0, 0.93, 0.56)
	hdr_lbl.outline_modulate = Color(0.04, 0.05, 0.04)
	hdr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hdr_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hdr_lbl.text = "TRUCK TELEMETRY Lv.1  |  AT DOCK"
	sign_root.add_child(hdr_lbl)

	# Cargo Load Bar Gauge Zone
	var load_lbl := Label3D.new()
	load_lbl.position = Vector3(0.0, 3.16, 0.15)
	load_lbl.pixel_size = 0.0064
	load_lbl.font_size = 24
	load_lbl.outline_size = 5
	load_lbl.modulate = Color(0.92, 0.98, 0.88)
	load_lbl.outline_modulate = Color(0.04, 0.05, 0.04)
	load_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	load_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	load_lbl.text = "CARGO LOAD: 0 / 6 BALES"
	sign_root.add_child(load_lbl)

	var load_track := _make_box(Vector3(3.84, 0.24, 0.04), track_mat)
	load_track.position = Vector3(0.0, 2.86, 0.115)
	sign_root.add_child(load_track)
	var load_bar_piv := Node3D.new()
	load_bar_piv.position = Vector3(-1.88, 2.86, 0.14)
	sign_root.add_child(load_bar_piv)
	var load_bar_mat := _mat(Color(0.32, 0.88, 0.42), 0.25, 0.55)
	var load_bar := _make_box(Vector3(3.76, 0.16, 0.04), load_bar_mat)
	load_bar.position = Vector3(1.88, 0.0, 0.0)
	load_bar_piv.add_child(load_bar)
	for tick_i in 3:
		var tick := _make_box(Vector3(0.03, 0.24, 0.05), trim_mat)
		tick.position = Vector3(-0.94 + float(tick_i) * 0.94, 2.86, 0.14)
		sign_root.add_child(tick)

	# Bottom-Left Card: Route & ETA Telemetry (Lv.2+)
	var route_card := _make_box(Vector3(1.98, 1.08, 0.04), card_mat)
	route_card.position = Vector3(-1.04, 2.06, 0.11)
	sign_root.add_child(route_card)
	var route_track := _make_box(Vector3(1.62, 0.10, 0.04), track_mat)
	route_track.position = Vector3(-1.04, 2.32, 0.135)
	sign_root.add_child(route_track)
	var route_pip := _make_sphere(0.09, _mat(Color(1.0, 0.84, 0.28), 0.20, 0.70))
	route_pip.position = Vector3(-1.82, 2.32, 0.16)
	sign_root.add_child(route_pip)
	var route_lbl := Label3D.new()
	route_lbl.position = Vector3(-1.04, 1.88, 0.15)
	route_lbl.pixel_size = 0.0056
	route_lbl.font_size = 22
	route_lbl.outline_size = 4
	route_lbl.modulate = Color(0.84, 0.96, 0.96)
	route_lbl.outline_modulate = Color(0.04, 0.05, 0.04)
	route_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	route_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	route_lbl.text = "ROUTE & ETA\n(UPGRADE Lv.2)"
	sign_root.add_child(route_lbl)

	# Bottom-Right Card: Market Ledger (Lv.3)
	var ledger_card := _make_box(Vector3(1.98, 1.08, 0.04), card_mat)
	ledger_card.position = Vector3(1.04, 2.06, 0.11)
	sign_root.add_child(ledger_card)
	var ledger_lbl := Label3D.new()
	ledger_lbl.position = Vector3(1.04, 2.06, 0.15)
	ledger_lbl.pixel_size = 0.0056
	ledger_lbl.font_size = 22
	ledger_lbl.outline_size = 4
	ledger_lbl.modulate = Color(0.96, 0.92, 0.72)
	ledger_lbl.outline_modulate = Color(0.04, 0.05, 0.04)
	ledger_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ledger_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ledger_lbl.text = "MARKET LEDGER\n(UPGRADE Lv.3)"
	sign_root.add_child(ledger_lbl)

	# Angled Slate Rain Hood & Beacon
	var hood := _make_box(Vector3(4.86, 0.16, 0.66), roof_mat)
	hood.position = Vector3(0.0, 4.08, 0.10)
	hood.rotation_degrees.x = 12.0
	sign_root.add_child(hood)

	var beacon := _make_sphere(0.14, _mat(Color(0.20, 0.92, 0.55), 0.2, 0.65))
	beacon.position = Vector3(0.0, 4.26, 0.10)
	sign_root.add_child(beacon)

	# Lv.2+: Spinning brass telemetry radar/anemometer on top of the hood
	var dish_piv := Node3D.new()
	dish_piv.position = Vector3(0.0, 4.60, 0.10)
	sign_root.add_child(dish_piv)
	var dish_mast := _make_cyl(0.05, 0.06, 0.44, trim_mat)
	dish_mast.position = Vector3(0.0, -0.18, 0.0)
	dish_piv.add_child(dish_mast)
	var dish_bar := _make_box(Vector3(0.96, 0.07, 0.07), trim_mat)
	dish_piv.add_child(dish_bar)
	for dc_s: float in [-0.46, 0.46]:
		var cup := _make_sphere(0.11, _mat(Color(0.95, 0.78, 0.24), 0.25))
		cup.position = Vector3(dc_s, 0.0, 0.0)
		dish_piv.add_child(cup)

	# Lv.3: Twin glowing telegraph side-lanterns
	var lanterns: Array = []
	for lx: float in [-2.42, 2.42]:
		var lan := _make_sphere(0.15, _mat(Color(1.0, 0.84, 0.28), 0.18, 0.65))
		lan.position = Vector3(lx, 3.60, 0.10)
		sign_root.add_child(lan)
		lanterns.append(lan)

	_truck_sign_group = {
		"root": sign_root,
		"pos": sign_pos,
		"lbl": hdr_lbl,
		"load_lbl": load_lbl,
		"load_bar": load_bar_piv,
		"status_led_mat": status_led_mat,
		"route_pip": route_pip,
		"route_lbl": route_lbl,
		"ledger_lbl": ledger_lbl,
		"beacon": beacon,
		"dish": dish_piv,
		"lanterns": lanterns,
	}


func _build_loading_stall_3d(fsize_m: Vector2, hwy_z: float) -> void:
	var stall_root := Node3D.new()
	stall_root.position = Vector3(fsize_m.x + 12.0, 0.0, hwy_z)
	_env_root.add_child(stall_root)

	var concrete_mat := _mat(Color(0.56, 0.54, 0.50), 0.92)
	var yellow_paint := _mat(Color(0.95, 0.78, 0.16), 0.75)
	var rubber_mat := _mat(Color(0.14, 0.14, 0.16), 0.90)
	var beam_mat := _mat(Color(0.36, 0.24, 0.15), 0.86)
	var steel_mat := _mat(Color(0.28, 0.31, 0.34), 0.50)

	# Concrete Loading Bay Pad
	var apron := _make_box(Vector3(9.4, 0.06, 4.6), concrete_mat)
	apron.position = Vector3(0.0, 0.03, 0.0)
	stall_root.add_child(apron)

	# Painted Yellow Bay Lines & Rear Wheel Stop
	for bz: float in [-1.95, 1.95]:
		var line_b := _make_box(Vector3(8.6, 0.07, 0.18), yellow_paint)
		line_b.position = Vector3(0.0, 0.035, bz)
		stall_root.add_child(line_b)
	var rear_stop := _make_box(Vector3(0.28, 0.24, 3.6), rubber_mat)
	rear_stop.position = Vector3(-4.25, 0.12, 0.0)
	stall_root.add_child(rear_stop)
	for bmp_z: float in [-0.95, 0.95]:
		var bumper := _make_box(Vector3(0.32, 0.48, 0.52), rubber_mat)
		bumper.position = Vector3(-4.42, 0.85, bmp_z)
		stall_root.add_child(bumper)

	# Overhead Timber & Steel Loading Stall Gantry
	for gz: float in [-2.15, 2.15]:
		var post := _make_box(Vector3(0.26, 3.65, 0.26), beam_mat)
		post.position = Vector3(-3.8, 1.825, gz)
		stall_root.add_child(post)
	var cross_beam := _make_box(Vector3(0.32, 0.34, 4.7), beam_mat)
	cross_beam.position = Vector3(-3.8, 3.72, 0.0)
	stall_root.add_child(cross_beam)
	var sign_plate := _make_box(Vector3(0.12, 0.46, 2.8), steel_mat)
	sign_plate.position = Vector3(-3.62, 3.72, 0.0)
	stall_root.add_child(sign_plate)
	var bay_lbl := _make_flat_label_3d("LOADING BAY", 0.0046, Color(0.98, 0.88, 0.36))
	bay_lbl.position = Vector3(-3.54, 3.72, 0.0)
	bay_lbl.rotation_degrees.y = 90.0
	stall_root.add_child(bay_lbl)


## Computes the Truck's 3D world pose, including driving FORWARDS when returning from market
## and executing a smooth, wide 180-degree turnaround loop + reverse backup routine into the Loading Dock!
func _truck_transform_3d(m: CudMill, y_h: float = 0.035) -> Dictionary:
	var fsize_m: Vector2 = main.field.field_size() * PX_TO_M if (main != null and main.field != null) else Vector2(50.0, 35.0)
	var hwy_z: float = fsize_m.y * 0.56
	var u: float = clampf(m.truck_offset_x / 520.0, 0.0, 1.0)
	var pose: Dictionary = _truck_road_pose_3d(fsize_m, u, y_h)
	var pos: Vector3 = pose["pos"]
	var road_yaw: float = float(pose["yaw"])
	var yaw: float = road_yaw
	var wheel_dir: float = -1.0
	var backing_up: bool = false
	var steer: float = clampf(-road_yaw * 0.35, -0.32, 0.32) if m.truck_offset_x > 2.0 else 0.0
	if m.truck_state == CudMill.TruckState.RETURNING:
		if m.truck_offset_x >= 165.0:
			# Driving FORWARDS slowly back from market along the curved highway toward the farm
			yaw = road_yaw + PI
			wheel_dir = -1.0
			steer = clampf(road_yaw * 0.35, -0.32, 0.32)
		elif m.truck_offset_x >= 45.0:
			# Wide realistic turnaround loop on the gravel apron before backing in
			var turn_u: float = clampf((165.0 - m.truck_offset_x) / 120.0, 0.0, 1.0)
			var smooth_turn: float = clampf(turn_u / 0.78, 0.0, 1.0)
			smooth_turn = smooth_turn * smooth_turn * (3.0 - 2.0 * smooth_turn)
			var backup_start := Vector3(fsize_m.x + 18.4, y_h, hwy_z)
			pos = pos.lerp(backup_start, turn_u * turn_u)
			pos.z += sin(turn_u * PI) * 9.8
			pos.x += sin(turn_u * PI) * 6.5
			yaw = lerpf(road_yaw - PI, 0.0, smooth_turn)
			steer = sin(turn_u * PI) * 0.45
			wheel_dir = -1.0 if turn_u < 0.78 else 1.0
			backing_up = (turn_u >= 0.78)
		else:
			# Reverse backup routine: back straight and steadily into the Loading Stall
			var back_u: float = clampf(m.truck_offset_x / 45.0, 0.0, 1.0)
			pos = Vector3(fsize_m.x + 12.0 + back_u * 6.4, y_h, hwy_z)
			yaw = 0.0
			steer = 0.0
			wheel_dir = 1.0
			backing_up = true
	return {
		"pos": to_3d(m.global_position, 0.0) + pos,
		"yaw": yaw,
		"wheel_dir": wheel_dir,
		"backing_up": backing_up,
		"steer": steer,
	}


func _truck_world_pos_3d(m: CudMill, y_h: float = 0.0) -> Vector3:
	return _truck_transform_3d(m, y_h)["pos"]


func _update_aim_target() -> void:
	_aim_kind = ""
	_aim_goat = null
	_aim_station = ""
	_aim_trough = null
	_aim_index = -1
	var cam_pos: Vector3 = _camera.global_position
	var cam_fwd: Vector3 = -_camera.global_transform.basis.z
	var best_score: float = 999.0

	# 1. Check if aiming at any 3D Goat (within interaction distance)
	for goat: Goat in main.herd:
		if not is_instance_valid(goat) or goat == _carried_goat:
			continue
		var g_pos: Vector3 = to_3d(goat.global_position, 0.42)
		var to_g: Vector3 = g_pos - cam_pos
		var dist: float = to_g.length()
		if dist < 11.5 and dist > 0.2:
			var angle: float = acos(clampf(cam_fwd.dot(to_g / dist), -1.0, 1.0))
			if angle < 0.26 and dist * (0.5 + angle * 3.0) < best_score:
				best_score = dist * (0.5 + angle * 3.0)
				_aim_kind = "goat"
				_aim_goat = goat
				_aim_world_pos = g_pos

	# 1.5. Check if aiming at or standing near the Interior Barn Tool Workbench (proximity popup!)
	if _barn_group.has("workbench") and is_instance_valid(_barn_group["workbench"]):
		var wb_node: Node3D = _barn_group["workbench"]
		var wb_pos: Vector3 = wb_node.global_position + Vector3(0.0, 1.15, 0.0)
		var to_wb: Vector3 = wb_pos - cam_pos
		var d_wb: float = to_wb.length()
		var d_farmer_wb: float = Vector2(farmer_pos.x - wb_pos.x, farmer_pos.z - wb_pos.z).length()
		if farmer_pos.y < 2.80 and (d_farmer_wb < 4.5 or (d_wb < 8.2 and d_wb > 0.2)):
			var ang_wb: float = acos(clampf(cam_fwd.dot(to_wb / maxf(0.1, d_wb)), -1.0, 1.0))
			if d_farmer_wb < 4.5 or ang_wb < 0.40:
				var wb_score: float = 0.25 if d_farmer_wb < 4.2 else d_wb * (0.35 + ang_wb * 2.0)
				if wb_score < best_score:
					best_score = wb_score
					_aim_kind = "workbench"
					_aim_station = "workbench"
					_aim_world_pos = wb_pos

	# 1.6. Check if aiming at or standing near Grandpa's Secret Hayloft Shrine, Treasure Chest & Gramophone Lounge!
	if _barn_group.has("secret_root") and is_instance_valid(_barn_group["secret_root"]):
		var sec_node: Node3D = _barn_group["secret_root"]
		var sec_pos: Vector3 = sec_node.global_position + Vector3(0.0, 0.72, -0.10)
		var to_sec: Vector3 = sec_pos - cam_pos
		var d_sec: float = to_sec.length()
		var d_farmer_sec: float = Vector2(farmer_pos.x - sec_pos.x, farmer_pos.z - sec_pos.z).length()
		if farmer_pos.y >= 3.0 and (d_farmer_sec < 3.8 or (d_sec < 8.5 and d_sec > 0.2)):
			var ang_sec: float = acos(clampf(cam_fwd.dot(to_sec / maxf(0.1, d_sec)), -1.0, 1.0))
			if d_farmer_sec < 3.2 or ang_sec < 0.42:
				var sec_score: float = 0.18 if d_farmer_sec < 3.2 else d_sec * (0.32 + ang_sec * 1.8)
				if sec_score < best_score:
					best_score = sec_score
					_aim_kind = "hayloft_secret"
					_aim_station = "hayloft_secret"
					_aim_world_pos = sec_pos

	# 2. Check if aiming at any placed 3D Yard Building (Hopper, Scrubber, Fermenter, Baler, Sealer, Dock, Waterwheel) or Parked Truck / Barn
	if main.mill != null:
		var m: CudMill = main.mill
		var stations: Array = []
		if Game.is_building_placed("hopper"):
			stations.append(["hopper", to_3d(m.global_position + m._hopper_pos(), 2.2), 4.2])
		if Game.yard_machine_level("bottler") > 0:
			stations.append(["bottler", to_3d(m.global_position + m._bottler_pos(), 1.4), 4.2])
		else:
			stations.append(["packing_table", to_3d(m.global_position + m._bottler_pos(), 1.1), 3.8])
		if Game.is_building_placed("gen"):
			stations.append(["gen", to_3d(m.global_position + m._gen_pos(), 1.6), 4.4])
		if Game.is_building_placed("baler"):
			stations.append(["baler", to_3d(m.global_position + m._baler_pos(), 2.2), 4.5])
		if Game.is_building_placed("dock"):
			stations.append(["dock", to_3d(m.global_position + m._dock_pos(), 1.6), 4.8])
		if Game.is_building_placed("scrubber"):
			stations.append(["scrubber", to_3d(m.global_position + m._scrubber_pos(), 1.6), 4.0])
		if Game.is_building_placed("fermenter"):
			stations.append(["fermenter", to_3d(m.global_position + m._fermenter_pos(), 1.6), 4.0])
		if Game.is_building_placed("sealer"):
			stations.append(["sealer", to_3d(m.global_position + m._sealer_pos(), 1.6), 4.0])
		if Game.is_building_placed("bale_hopper"):
			stations.append(["bale_hopper", to_3d(m.global_position + m._bale_hopper_pos(), 2.2), 4.2])
		if Game.is_building_placed("waterwheel"):
			var ww_c: Vector3 = to_3d(m.global_position + m._waterwheel_pos(), 2.2)
			for ww_off: Vector3 in [Vector3.ZERO, Vector3(-2.4, 0.4, -0.8), Vector3(2.4, 0.2, 0.8), Vector3(0.0, 1.4, -2.0)]:
				stations.append(["waterwheel", ww_c + ww_off, 4.8])
		stations.append(["moonshine", to_3d(m.global_position + m._moonshine_pos(), 4.45), 4.2])
		for st: Array in stations:
			var s_pos: Vector3 = st[1]
			var to_s: Vector3 = s_pos - cam_pos
			var dist: float = to_s.length()
			if dist < 14.5:
				var angle: float = acos(clampf(cam_fwd.dot(to_s / maxf(0.1, dist)), -1.0, 1.0))
				if angle < 0.32 and dist * (0.4 + angle * 2.5) < best_score:
					best_score = dist * (0.4 + angle * 2.5)
					_aim_kind = "machine"
					_aim_station = st[0]
					_aim_world_pos = s_pos

		# 2.2. Check if aiming at the Farm Delivery Lorry & Open Rear Flatbed (sample cab, middle bed, and rear tailgate)
		if m.truck_offset_x < 45.0:
			var trk_root3d: Vector3 = _truck_world_pos_3d(m, 0.0)
			for trk_off: Vector3 in [Vector3(-3.0, 1.38, 0.0), Vector3(-1.5, 1.48, 0.0), Vector3(0.8, 1.65, 0.0)]:
				var trk_pos3d: Vector3 = trk_root3d + trk_off
				var to_trk: Vector3 = trk_pos3d - cam_pos
				var d_trk: float = to_trk.length()
				if d_trk < 15.5:
					var ang_trk: float = acos(clampf(cam_fwd.dot(to_trk / maxf(0.1, d_trk)), -1.0, 1.0))
					if ang_trk < 0.34 and d_trk * (0.38 + ang_trk * 2.2) < best_score:
						best_score = d_trk * (0.38 + ang_trk * 2.2)
						_aim_kind = "truck"
						_aim_station = "truck"
						_aim_world_pos = trk_pos3d

		# 2.25. Check if aiming at the Dockside Dispatch Bell, Truck Telemetry Sign, or Roadside Mailbox
		if _dock_group.has("bell") and is_instance_valid(_dock_group["bell"]) and not Game.is_building_dismantled("dock"):
			var bell_pos3d: Vector3 = (_dock_group["bell"] as Node3D).global_position + Vector3(0.0, -0.35, 0.0)
			var to_bell: Vector3 = bell_pos3d - cam_pos
			var d_bell: float = to_bell.length()
			if d_bell < 13.5 and d_bell > 0.2:
				var ang_bell: float = acos(clampf(cam_fwd.dot(to_bell / d_bell), -1.0, 1.0))
				if ang_bell < 0.38 and d_bell * (0.18 + ang_bell * 1.4) < best_score:
					best_score = d_bell * (0.18 + ang_bell * 1.4)
					_aim_kind = "dock_bell"
					_aim_station = "dock_bell"
					_aim_world_pos = bell_pos3d
		if not _truck_sign_group.is_empty() and _truck_sign_group.has("root") and is_instance_valid(_truck_sign_group["root"]):
			var ts_pos3d: Vector3 = (_truck_sign_group["root"] as Node3D).global_position + Vector3(0.0, 2.02, 0.0)
			var to_ts: Vector3 = ts_pos3d - cam_pos
			var d_ts: float = to_ts.length()
			if d_ts < 12.5 and d_ts > 0.2:
				var ang_ts: float = acos(clampf(cam_fwd.dot(to_ts / d_ts), -1.0, 1.0))
				if ang_ts < 0.34 and d_ts * (0.38 + ang_ts * 2.2) < best_score:
					best_score = d_ts * (0.38 + ang_ts * 2.2)
					_aim_kind = "truck_sign"
					_aim_station = "truck_sign"
					_aim_world_pos = ts_pos3d
		if not _mailbox_group.is_empty() and _mailbox_group.has("root") and is_instance_valid(_mailbox_group["root"]):
			var mb_pos3d: Vector3 = (_mailbox_group["root"] as Node3D).global_position
			var to_mb: Vector3 = mb_pos3d - cam_pos
			var d_mb: float = to_mb.length()
			if d_mb < 10.5 and d_mb > 0.2:
				var ang_mb: float = acos(clampf(cam_fwd.dot(to_mb / d_mb), -1.0, 1.0))
				if ang_mb < 0.34 and d_mb * (0.32 + ang_mb * 2.0) < best_score:
					best_score = d_mb * (0.32 + ang_mb * 2.0)
					_aim_kind = "mailbox"
					_aim_station = "mailbox"
					_aim_world_pos = mb_pos3d

		for lm_i in _explore_landmarks.size():
			var lm: Dictionary = _explore_landmarks[lm_i]
			var lm_n: Node3D = lm.get("root")
			if is_instance_valid(lm_n):
				var lm_pos3d: Vector3 = lm_n.global_position + Vector3(0.0, 1.4, 0.0)
				var to_lm: Vector3 = lm_pos3d - cam_pos
				var d_lm: float = to_lm.length()
				if d_lm < 11.5 and d_lm > 0.2:
					var ang_lm: float = acos(clampf(cam_fwd.dot(to_lm / d_lm), -1.0, 1.0))
					if ang_lm < 0.36 and d_lm * (0.30 + ang_lm * 1.8) < best_score:
						best_score = d_lm * (0.30 + ang_lm * 1.8)
						_aim_kind = "landmark"
						_aim_station = str(lm.get("id", ""))
						_aim_index = lm_i
						_aim_world_pos = lm_pos3d

		# 2.5. Check if aiming at any hand-placed 3D Conveyor Belt (sample middle 52% so endpoints inside machines don't steal aim!)
		var convs: Array = Game.get_field_conveyors()
		for c_i in convs.size():
			var c_dict: Dictionary = convs[c_i]
			var c_pos2d: Vector2 = c_dict.get("pos", Vector2.ZERO)
			var c_from3d: Vector3 = to_3d(m.global_position + c_dict.get("from", c_pos2d), 0.88)
			var c_to3d: Vector3 = to_3d(m.global_position + c_dict.get("to", c_pos2d), 0.88)
			var seg_v: Vector3 = c_to3d - c_from3d
			var seg_len_sq: float = seg_v.length_squared()
			var best_pt3d: Vector3 = (c_from3d + c_to3d) * 0.5
			var best_ang: float = 999.0
			var best_dist: float = 999.0
			for sample_i in 7:
				var u_s: float = lerpf(0.24, 0.76, float(sample_i) / 6.0) if seg_len_sq > 0.01 else 0.5
				var pt3d: Vector3 = c_from3d.lerp(c_to3d, u_s)
				var to_pt: Vector3 = pt3d - cam_pos
				var d_pt: float = to_pt.length()
				if d_pt < 12.5 and d_pt > 0.2:
					var ang_pt: float = acos(clampf(cam_fwd.dot(to_pt / d_pt), -1.0, 1.0))
					if ang_pt < best_ang:
						best_ang = ang_pt
						best_dist = d_pt
						best_pt3d = pt3d
			if best_dist < 12.5 and best_ang < 0.26 and best_dist * (0.62 + best_ang * 2.8) < best_score:
				best_score = best_dist * (0.62 + best_ang * 2.8)
				_aim_kind = "conveyor"
				_aim_station = "conveyor"
				_aim_index = c_i
				_aim_world_pos = best_pt3d

		# 2.6. Check if aiming at any hand-placed 3D Power Line
		var pls: Array = Game.get_field_power_lines()
		for p_i in pls.size():
			var p_dict: Dictionary = pls[p_i]
			var p_from3d: Vector3 = to_3d(m.global_position + Vector2(p_dict.get("from", Vector2.ZERO)), 3.9)
			var p_to3d: Vector3 = to_3d(m.global_position + Vector2(p_dict.get("to", Vector2.ZERO)), 3.9)
			var best_pp: Vector3 = (p_from3d + p_to3d) * 0.5
			var best_p_ang: float = 999.0
			var best_p_dist: float = 999.0
			for s_i in 7:
				var u_s: float = lerpf(0.20, 0.80, float(s_i) / 6.0)
				var pt3d: Vector3 = p_from3d.lerp(p_to3d, u_s)
				var to_pt: Vector3 = pt3d - cam_pos
				var d_pt: float = to_pt.length()
				if d_pt < 15.0 and d_pt > 0.2:
					var ang_pt: float = acos(clampf(cam_fwd.dot(to_pt / d_pt), -1.0, 1.0))
					if ang_pt < best_p_ang:
						best_p_ang = ang_pt
						best_p_dist = d_pt
						best_pp = pt3d
			if best_p_dist < 15.0 and best_p_ang < 0.22 and best_p_dist * (0.62 + best_p_ang * 2.8) < best_score:
				best_score = best_p_dist * (0.62 + best_p_ang * 2.8)
				_aim_kind = "power_line"
				_aim_station = "power_line"
				_aim_index = p_i
				_aim_world_pos = best_pp

	# 2.3. Check if aiming at the Red Farm Barn
	if main.barn != null and _barn_group.has("root") and is_instance_valid(_barn_group["root"]):
		var b_pos3d: Vector3 = (_barn_group["root"] as Node3D).position + Vector3(0.0, 2.2, -3.5)
		var to_b: Vector3 = b_pos3d - cam_pos
		var d_b: float = to_b.length()
		if d_b < 15.0 and d_b > 3.8:
			var ang_b: float = acos(clampf(cam_fwd.dot(to_b / maxf(0.1, d_b)), -1.0, 1.0))
			if ang_b < 0.28 and d_b * (0.55 + ang_b * 2.5) < best_score:
				best_score = d_b * (0.55 + ang_b * 2.5)
				_aim_kind = "barn"
				_aim_station = "barn"
				_aim_world_pos = b_pos3d

	# 3. Check if aiming at a placed 3D Contraption (Trampoline or Scratch Post)
	for tr_i in _trampoline_nodes.size():
		var tr_pos: Vector3 = (_trampoline_nodes[tr_i]["pos"] as Vector3) + Vector3(0.0, 0.5, 0.0)
		var to_tr: Vector3 = tr_pos - cam_pos
		var d_tr: float = to_tr.length()
		if d_tr < 12.0:
			var ang_tr: float = acos(clampf(cam_fwd.dot(to_tr / maxf(0.1, d_tr)), -1.0, 1.0))
			if ang_tr < 0.28 and d_tr * (0.45 + ang_tr * 2.5) < best_score:
				best_score = d_tr * (0.45 + ang_tr * 2.5)
				_aim_kind = "contraption"
				_aim_station = "trampoline"
				_aim_index = tr_i
				_aim_world_pos = tr_pos

	for sp_i in _scratch_post_nodes.size():
		var sp_pos: Vector3 = (_scratch_post_nodes[sp_i]["pos"] as Vector3) + Vector3(0.0, 1.1, 0.0)
		var to_sp: Vector3 = sp_pos - cam_pos
		var d_sp: float = to_sp.length()
		if d_sp < 12.0:
			var ang_sp: float = acos(clampf(cam_fwd.dot(to_sp / maxf(0.1, d_sp)), -1.0, 1.0))
			if ang_sp < 0.28 and d_sp * (0.45 + ang_sp * 2.5) < best_score:
				best_score = d_sp * (0.45 + ang_sp * 2.5)
				_aim_kind = "contraption"
				_aim_station = "scratch_post"
				_aim_index = sp_i
				_aim_world_pos = sp_pos

	# 4. Check if aiming at a 3D Trough (sample along its full 4.68m low-profile span so aiming anywhere on the trough works!)
	var tr_user_s: float = Game.get_building_scale("trough")
	for tr: Trough in main.troughs:
		if not is_instance_valid(tr) or tr.ghost:
			continue
		var tr_center: Vector3 = to_3d(tr.global_position, 0.34 * tr_user_s)
		var axis_step: Vector3 = Vector3(0.0, 0.0, 1.0) if tr.vertical else Vector3(1.0, 0.0, 0.0)
		for step_f: float in [-2.1, -1.4, -0.7, 0.0, 0.7, 1.4, 2.1]:
			var t_pos: Vector3 = tr_center + axis_step * (step_f * tr_user_s)
			var to_t: Vector3 = t_pos - cam_pos
			var dist: float = to_t.length()
			if dist < 16.0:
				var angle: float = acos(clampf(cam_fwd.dot(to_t / maxf(0.1, dist)), -1.0, 1.0))
				if angle < 0.34 and dist * (0.45 + angle * 2.2) < best_score:
					best_score = dist * (0.45 + angle * 2.2)
					_aim_kind = "trough"
					_aim_trough = tr
					_aim_world_pos = t_pos

	# 4.5. Check if aiming at a Spilled Blarf Pile on the ground (from an unconnected conveyor belt!)
	for sp_idx in _spilled_blarf_piles.size():
		var sp_pos: Vector3 = (_spilled_blarf_piles[sp_idx]["pos"] as Vector3) + Vector3(0.0, 0.28, 0.0)
		var to_sp_p: Vector3 = sp_pos - cam_pos
		var d_sp_p: float = to_sp_p.length()
		if d_sp_p < 11.5 and d_sp_p > 0.2:
			var ang_sp_p: float = acos(clampf(cam_fwd.dot(to_sp_p / d_sp_p), -1.0, 1.0))
			if ang_sp_p < 0.34 and d_sp_p * (0.38 + ang_sp_p * 2.0) < best_score:
				best_score = d_sp_p * (0.38 + ang_sp_p * 2.0)
				_aim_kind = "spilled_pile"
				_aim_index = sp_idx
				_aim_world_pos = sp_pos

	# 4.6. Check if aiming at a Dropped Miniature Building / Contraption on the ground
	for dm_idx in _dropped_mini_items.size():
		var dm_pos: Vector3 = (_dropped_mini_items[dm_idx]["pos"] as Vector3) + Vector3(0.0, 0.35, 0.0)
		var to_dm: Vector3 = dm_pos - cam_pos
		var d_dm: float = to_dm.length()
		if d_dm < 11.5 and d_dm > 0.2:
			var ang_dm: float = acos(clampf(cam_fwd.dot(to_dm / d_dm), -1.0, 1.0))
			if ang_dm < 0.34 and d_dm * (0.36 + ang_dm * 2.0) < best_score:
				best_score = d_dm * (0.36 + ang_dm * 2.0)
				_aim_kind = "dropped_mini"
				_aim_station = str(_dropped_mini_items[dm_idx].get("station", ""))
				_aim_index = dm_idx
				_aim_world_pos = dm_pos

	# 5. Otherwise, check ground plane intersection for hand-reaping grass or tossing a carried goat!
	if _aim_kind == "" and cam_fwd.y < -0.04:
		var t_ground: float = -cam_pos.y / cam_fwd.y
		if t_ground > 0.0 and t_ground < 18.0:
			var hit_p: Vector3 = cam_pos + cam_fwd * t_ground
			var p2d: Vector2 = to_2d(hit_p)
			if main.field.global_rect().has_point(p2d):
				_aim_kind = "grass"
				_aim_world_pos = hit_p

	_crosshair.queue_redraw()
	_update_prompt_banner()


func _cycle_or_start_placing_machine() -> void:
	if _placing_machine_id == "" and _placing_trough == null:
		if _aim_kind == "machine" and _aim_station != "":
			start_placing_machine(_aim_station)
			return
		elif _aim_kind == "trough" and is_instance_valid(_aim_trough):
			_placing_trough = _aim_trough
			_placing_trough.ghost = false
			_placing_machine_id = ""
			if active_3d:
				_set_mouse_captured(true)
				_update_machine_placement_3d()
			else:
				_update_tablet_map_hover_and_placement()
			Sfx.play("place", -9.0, 0.08)
			return
		elif _aim_kind == "conveyor" and _aim_index >= 0:
			Game.remove_field_conveyor_at(_aim_index)
			start_placing_machine("conveyor")
			return
	var choices: Array = ["conveyor", "hopper", "baler", "dock", "waterwheel"]
	for ym_id: String in ["scrubber", "fermenter", "sealer", "bale_hopper"]:
		if Game.yard_machine_level(ym_id) > 0:
			choices.append(ym_id)
	if main != null and not main.troughs.is_empty():
		choices.append("trough_0")
	var cur_id: String = "trough_0" if _placing_trough != null else _placing_machine_id
	var idx: int = choices.find(cur_id)
	var next_id: String = str(choices[(idx + 1) % choices.size()])
	start_placing_machine(next_id)


func start_placing_machine(m_id: String) -> void:
	if m_id in ["scrubber", "fermenter", "sealer", "bale_hopper"]:
		if not Game.is_yard_tech_unlocked(m_id):
			Sfx.play("thud", -10.0, 0.1)
			if main != null:
				main._popup("Locked! %s" % Game.yard_tech_requirement_text(m_id), Vector2(400.0, 260.0), 18)
			return
		if Game.yard_machine_level(m_id) <= 0:
			Sfx.play("thud", -10.0, 0.1)
			if main != null:
				main._popup("Build this machine in the Journal first!", Vector2(400.0, 260.0), 18)
			return
	_placement_yaw_offset = 0.0
	_conveyor_has_start = false
	_conveyor_start_station = ""
	_conveyor_end_station = ""
	if m_id == "trough_0" and main != null and not main.troughs.is_empty():
		_placing_trough = main.troughs[0]
		_placing_trough.ghost = true
		Game.set_trough_dismantled(0, true)
		_placing_machine_id = ""
	else:
		_placing_machine_id = m_id
		_placing_trough = null
		if m_id in ["hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock", "waterwheel"]:
			Game.set_building_dismantled(m_id, true)
	if active_3d:
		if main == null or main.ui == null or not main.ui.is_window_open():
			_set_mouse_captured(true)
		_update_machine_placement_3d()
	else:
		_update_tablet_map_hover_and_placement()
	_update_prompt_banner()
	Sfx.play("place", -9.0, 0.08)


func cancel_placing_machine() -> void:
	if _placing_machine_id == "" and _placing_trough == null:
		return
	if _placing_machine_id in ["conveyor", "power_line"] and _conveyor_has_start:
		_conveyor_has_start = false
		_conveyor_start_station = ""
		_conveyor_end_station = ""
		Sfx.play("thud", -10.0, 0.1)
		return
	if _placing_trough != null and is_instance_valid(_placing_trough):
		_placing_trough.ghost = false
	_placing_machine_id = ""
	_placing_trough = null
	_placement_yaw_offset = 0.0
	_conveyor_has_start = false
	_conveyor_start_station = ""
	_conveyor_end_station = ""
	Sfx.play("thud", -10.0, 0.1)


func _snap_conveyor_point_3d(raw_3d: Vector3) -> Dictionary:
	if main == null or main.mill == null:
		return {"pos": raw_3d, "station": ""}
	var m: CudMill = main.mill
	# 1. If directly aiming at a placed building, truck, or trough, snap straight to that station!
	if _aim_kind == "truck":
		if not (_conveyor_has_start and _conveyor_start_station == "truck"):
			var trk_aim_3d: Vector3 = to_3d(m.global_position + m._truck_bed_pos(), 0.0)
			return {"pos": trk_aim_3d, "station": "truck"}
	var is_power_mode: bool = (_placing_machine_id == "power_line")
	if _aim_kind == "machine" and ((is_power_mode and _aim_station in ["waterwheel", "hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock", "moonshine"]) or (not is_power_mode and _aim_station in ["hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock", "moonshine"])):
		if not (_conveyor_has_start and _aim_station == _conveyor_start_station):
			var st_3d: Vector3 = to_3d(m.global_position + m.station_pos(_aim_station), 4.45 if _aim_station == "moonshine" else 0.0)
			return {"pos": st_3d, "station": _aim_station}
	if not is_power_mode and _aim_kind == "trough" and is_instance_valid(_aim_trough) and not _aim_trough.ghost:
		if not (_conveyor_has_start and _conveyor_start_station == "trough"):
			var tr_aim_3d: Vector3 = to_3d(_aim_trough.global_position, 0.0)
			return {"pos": tr_aim_3d, "station": "trough"}

	# 2. Check proximity to any placed Yard Building, Truck, Hayloft Still, or Trough within 5.2m
	var best_st: String = ""
	var best_pos: Vector3 = raw_3d
	var best_d: float = 5.2
	var dock_3d_ref: Vector3 = to_3d(m.global_position + m._dock_pos(), 0.0)
	var snap_stations: Array = ["waterwheel", "hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock", "moonshine"] if is_power_mode else ["hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock", "moonshine", "truck"]
	for st_id: String in snap_stations:
		if st_id != "moonshine" and not Game.is_building_placed(st_id):
			continue
		if _conveyor_has_start and st_id == _conveyor_start_station:
			continue
		var st_2d_pt: Vector2 = m._truck_bed_pos() if st_id == "truck" else m.station_pos(st_id)
		var b_pos3d: Vector3 = to_3d(m.global_position + st_2d_pt, 4.45 if st_id == "moonshine" else 0.0)
		var d: float = Vector2(raw_3d.x - b_pos3d.x, raw_3d.z - b_pos3d.z).length()
		if st_id == "moonshine" and d > 3.6:
			continue
		if st_id == "truck":
			var trk_home3d: Vector3 = to_3d(m.global_position + m._truck_home(), 0.0)
			d = minf(d, Vector2(raw_3d.x - trk_home3d.x, raw_3d.z - trk_home3d.z).length())
			if raw_3d.x > dock_3d_ref.x + 0.85 and absf(raw_3d.z - b_pos3d.z) < 3.6:
				d *= 0.55
		if d < best_d:
			best_d = d
			best_pos = b_pos3d
			best_st = st_id
	for tr_s: Trough in main.troughs:
		if not is_instance_valid(tr_s) or tr_s.ghost:
			continue
		if _conveyor_has_start and _conveyor_start_station == "trough":
			continue
		var tr_pos3d: Vector3 = to_3d(tr_s.global_position, 0.0)
		var d_tr: float = Vector2(raw_3d.x - tr_pos3d.x, raw_3d.z - tr_pos3d.z).length()
		if d_tr < best_d:
			best_d = d_tr
			best_pos = tr_pos3d
			best_st = "trough"
	if best_st != "":
		return {"pos": best_pos, "station": best_st}

	# 3. Check proximity to existing conveyor or power line endpoints within 2.6m so links chain seamlessly
	var convs: Array = Game.get_field_power_lines() if is_power_mode else Game.get_field_conveyors()
	var best_ep_d: float = 2.6
	var best_ep_pos: Vector3 = raw_3d
	var best_ep_st: String = ""
	for cv: Dictionary in convs:
		for ep_key: String in ["to", "from"]:
			var ep_2d: Vector2 = cv.get(ep_key, cv.get("pos", Vector2.ZERO))
			var ep_3d: Vector3 = to_3d(m.global_position + ep_2d, 0.0)
			if _conveyor_has_start and ep_3d.distance_to(_conveyor_start_3d) < 0.8:
				continue
			var d_ep: float = Vector2(raw_3d.x - ep_3d.x, raw_3d.z - ep_3d.z).length()
			if d_ep < best_ep_d:
				best_ep_d = d_ep
				best_ep_pos = ep_3d
				best_ep_st = str(cv.get("to_station" if ep_key == "to" else "from_station", ""))
	if best_ep_d < 2.6:
		return {"pos": best_ep_pos, "station": best_ep_st}

	return {"pos": raw_3d, "station": ""}


func _rotate_placing_machine(step_dir: int) -> void:
	_placement_yaw_offset = fposmod(_placement_yaw_offset + float(step_dir) * PI * 0.25, TAU)
	if _placing_trough != null and is_instance_valid(_placing_trough):
		_placing_trough.vertical = not _placing_trough.vertical
	Sfx.play("place", -12.0, 0.12)


func _is_valid_waterwheel_pos_3d(pos_3d: Vector3) -> bool:
	if main == null or main.field == null:
		return false
	var fsize_m: Vector2 = main.field.field_size() * PX_TO_M
	# 1. Mini Waterfall & Stream NE of Barn
	var mini_x: float = fsize_m.x * 0.35 + 10.0
	if absf(pos_3d.x - mini_x) <= 6.0 and pos_3d.z >= -33.0 and pos_3d.z <= -13.0:
		return true
	# 2. Big Waterfall & Stream West of Barn (once West Dirt Pile is cleared)
	if Game.rockslide_cleared and pos_3d.x >= -76.0 and pos_3d.x <= -58.0 and pos_3d.z >= -42.0 and pos_3d.z <= -14.0:
		return true
	return false


func _update_machine_placement_3d() -> void:
	if _placing_machine_id == "" and _placing_trough == null:
		return
	if main == null or main.field == null or main.mill == null:
		return
	var cam_pos: Vector3 = _camera.global_position
	var cam_fwd: Vector3 = -_camera.global_transform.basis.z
	var horiz_fwd := Vector3(-sin(farmer_yaw), 0.0, -cos(farmer_yaw)).normalized()
	var pitch_down: float = clampf(-cam_fwd.y, 0.12, 0.88)
	var reach_m: float = clampf((cam_pos.y / pitch_down) * 0.85, 3.4, 13.5)
	var target_3d: Vector3 = farmer_pos + horiz_fwd * reach_m
	var fsize_m: Vector2 = main.field.field_size() * PX_TO_M
	var min_x: float = -80.0 if _placing_machine_id == "waterwheel" else -12.0
	var min_z: float = -48.0 if _placing_machine_id == "waterwheel" else -14.0
	target_3d.x = clampf(target_3d.x, min_x, fsize_m.x + 16.0)
	target_3d.z = clampf(target_3d.z, min_z, fsize_m.y + 12.0)
	target_3d.y = 0.0
	if _placing_machine_id in ["conveyor", "power_line"]:
		var snap: Dictionary = _snap_conveyor_point_3d(target_3d)
		target_3d = snap["pos"]
		_conveyor_end_3d = target_3d
		_conveyor_end_station = str(snap["station"])
		if not _conveyor_has_start:
			_conveyor_start_3d = target_3d
			_conveyor_start_station = _conveyor_end_station
	_placement_target_3d = target_3d


func _finish_placing_machine() -> void:
	if _placing_machine_id == "" and _placing_trough == null:
		return
	if main != null and main.mill != null:
		var local_2d: Vector2 = to_2d(_placement_target_3d) - main.mill.global_position
		if _placing_machine_id in ["conveyor", "power_line"]:
			if not _conveyor_has_start:
				_conveyor_has_start = true
				_conveyor_start_3d = _conveyor_end_3d
				_conveyor_start_station = _conveyor_end_station
				Sfx.play("place", -8.0, 0.12)
				return
			var from_2d: Vector2 = to_2d(_conveyor_start_3d) - main.mill.global_position
			var to_2d_pt: Vector2 = to_2d(_conveyor_end_3d) - main.mill.global_position
			# Do NOT spawn a phantom stub link when double-clicking the same station or spot!
			if from_2d.distance_to(to_2d_pt) < 24.0 or (_conveyor_start_station != "" and _conveyor_start_station == _conveyor_end_station):
				Sfx.play("thud", -10.0, 0.1)
				return
			if _placing_machine_id == "power_line":
				Game.add_field_power_line(from_2d, to_2d_pt, _conveyor_start_station, _conveyor_end_station)
				if main.mill.is_station_grid_boosted(_conveyor_start_station) or main.mill.is_station_grid_boosted(_conveyor_end_station):
					Sfx.play("unlock", -5.0, 0.12)
					spawn_floating_text_3d("HYDRO GRID WIRED! (+25% SPEED)", _conveyor_end_3d + Vector3(0.0, 2.2, 0.0), Color(0.36, 0.96, 1.0))
			else:
				var c_cost: int = Game.conveyor_cost()
				if not Game.can_buy_conveyor():
					Sfx.play("thud", -8.0, 0.1)
					spawn_floating_text_3d("NEED $%d FOR CONVEYOR" % c_cost, _conveyor_end_3d + Vector3(0.0, 2.0, 0.0), Color(1.0, 0.45, 0.35))
					return
				Game.cud -= float(c_cost)
				Game.add_field_conveyor_line(from_2d, to_2d_pt, _conveyor_start_station, _conveyor_end_station)
				Game.upgrades_changed.emit()
			_conveyor_has_start = false
			_conveyor_start_station = ""
			_conveyor_end_station = ""
			Sfx.play("thud", -8.0, 0.12)
			main.mill.queue_redraw()
			main._write_save()
			return
		elif _placing_machine_id == "trampoline":
			Game.dismantled_trampolines = maxi(0, Game.dismantled_trampolines - 1)
			Game.add_field_contraption("trampoline", _placement_target_3d)
			_ensure_contraption_counts()
		elif _placing_machine_id == "scratch_post":
			Game.dismantled_scratch_posts = maxi(0, Game.dismantled_scratch_posts - 1)
			Game.add_field_contraption("scratch_post", _placement_target_3d)
			_ensure_contraption_counts()
		elif _placing_machine_id in ["hopper", "bottler", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock", "waterwheel", "gen"]:
			if _placing_machine_id == "waterwheel" and not _is_valid_waterwheel_pos_3d(_placement_target_3d):
				Sfx.play("thud", -10.0, 0.1)
				spawn_floating_text_3d("WATERWHEEL NEEDS WATERFALL / STREAM!", _placement_target_3d + Vector3(0.0, 2.2, 0.0), Color(1.0, 0.42, 0.32))
				return
			Game.set_building_dismantled(_placing_machine_id, false)
			Game.set_machine_pos(_placing_machine_id, local_2d)
			main.mill.queue_redraw()
	if _placing_trough != null and is_instance_valid(_placing_trough):
		_placing_trough.global_position = to_2d(_placement_target_3d)
		_placing_trough.drop_point = _placing_trough.global_position - _placing_trough.normal * 24.0
		_placing_trough.ghost = false
		if main != null:
			var t_idx: int = main.troughs.find(_placing_trough)
			if t_idx >= 0:
				Game.set_trough_dismantled(t_idx, false)
				Game.set_machine_pos("trough_%d" % t_idx, _placing_trough.global_position)
			main._remember_troughs()
			main._update_fence_gaps()
	if main != null and main.mill != null:
		main.mill.queue_redraw()
	_placing_machine_id = ""
	_placing_trough = null
	_placement_yaw_offset = 0.0
	_update_prompt_banner()
	main._write_save()


func _hit_test_tablet_map_item(world_2d: Vector2) -> Dictionary:
	var res := {"kind": "", "station": "", "trough": null, "index": -1, "pos_3d": to_3d(world_2d, 0.0)}
	if main == null or main.mill == null:
		return res
	var m: CudMill = main.mill
	var local_2d: Vector2 = world_2d - m.global_position
	var best_d: float = 9999.0

	# 1. Check Placed Yard Machines (hopper, scrubber, fermenter, baler, sealer, bale_hopper, dock, waterwheel)
	for st_id: String in ["hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock", "waterwheel"]:
		if not Game.is_building_placed(st_id):
			continue
		var st_pos: Vector2 = m.station_pos(st_id)
		var hit_r: float = 54.0 if st_id in ["hopper", "baler", "dock", "waterwheel"] else 42.0
		var d_st: float = local_2d.distance_to(st_pos)
		if d_st <= hit_r and d_st < best_d:
			best_d = d_st
			res = {
				"kind": "machine",
				"station": st_id,
				"trough": null,
				"index": -1,
				"pos_3d": to_3d(m.global_position + st_pos, 1.0)
			}

	# 2. Check Parked Delivery Truck (cab + open rear cargo bed)
	if m.truck_offset_x < 40.0:
		var trk_pts: Array = [
			m._truck_bed_pos(),
			m._truck_home() + Vector2(m.truck_offset_x, 0.0),
			m._truck_home() + Vector2(m.truck_offset_x + 42.0, 0.0)
		]
		for tp: Vector2 in trk_pts:
			var d_trk: float = local_2d.distance_to(tp)
			if d_trk <= 48.0 and d_trk < best_d:
				best_d = d_trk
				res = {
					"kind": "truck",
					"station": "truck",
					"trough": null,
					"index": -1,
					"pos_3d": to_3d(m.global_position + m._truck_bed_pos(), 1.2)
				}

	# 3. Check Placed Pasture Troughs
	for tr: Trough in main.troughs:
		if not is_instance_valid(tr) or tr.ghost:
			continue
		var half_ext: Vector2 = Vector2(24.0, 56.0) if tr.vertical else Vector2(56.0, 24.0)
		var tr_rect := Rect2(tr.global_position - half_ext, half_ext * 2.0)
		if tr_rect.has_point(world_2d):
			var d_tr: float = world_2d.distance_to(tr.global_position) * 0.75
			if d_tr < best_d:
				best_d = d_tr
				res = {
					"kind": "trough",
					"station": "trough",
					"trough": tr,
					"index": -1,
					"pos_3d": to_3d(tr.global_position, 0.4)
				}

	# 4. Check Placed Contraptions (Trampolines & Auto-Petter Scratch Posts)
	for tr_i in _trampoline_nodes.size():
		var tr_pos3d: Vector3 = _trampoline_nodes[tr_i]["pos"]
		var tr_p2d: Vector2 = to_2d(tr_pos3d)
		var d_c1: float = world_2d.distance_to(tr_p2d)
		if d_c1 <= 36.0 and d_c1 < best_d:
			best_d = d_c1
			res = {
				"kind": "contraption",
				"station": "trampoline",
				"trough": null,
				"index": tr_i,
				"pos_3d": tr_pos3d + Vector3(0.0, 0.5, 0.0)
			}
	for sp_i in _scratch_post_nodes.size():
		var sp_pos3d: Vector3 = _scratch_post_nodes[sp_i]["pos"]
		var sp_p2d: Vector2 = to_2d(sp_pos3d)
		var d_c2: float = world_2d.distance_to(sp_p2d)
		if d_c2 <= 34.0 and d_c2 < best_d:
			best_d = d_c2
			res = {
				"kind": "contraption",
				"station": "scratch_post",
				"trough": null,
				"index": sp_i,
				"pos_3d": sp_pos3d + Vector3(0.0, 1.0, 0.0)
			}

	# 5. Check Placed Conveyor Belts (distance to segment from_2d .. to_2d)
	var convs: Array = Game.get_field_conveyors()
	for c_i in convs.size():
		var cd: Dictionary = convs[c_i]
		var c_from: Vector2 = cd.get("from", cd.get("pos", Vector2.ZERO))
		var c_to: Vector2 = cd.get("to", c_from)
		var closest_pt: Vector2 = Geometry2D.get_closest_point_to_segment(local_2d, c_from, c_to)
		var d_seg: float = local_2d.distance_to(closest_pt)
		if d_seg <= 22.0 and d_seg + 6.0 < best_d:
			best_d = d_seg + 6.0
			res = {
				"kind": "conveyor",
				"station": "conveyor",
				"trough": null,
				"index": c_i,
				"pos_3d": to_3d(m.global_position + closest_pt, 0.65)
			}

	# 5.5. Check Placed Power Lines (distance to segment from_2d .. to_2d)
	var pls: Array = Game.get_field_power_lines()
	for p_i in pls.size():
		var pd: Dictionary = pls[p_i]
		var p_from: Vector2 = pd.get("from", Vector2.ZERO)
		var p_to: Vector2 = pd.get("to", p_from)
		var closest_pt: Vector2 = Geometry2D.get_closest_point_to_segment(local_2d, p_from, p_to)
		var d_seg: float = local_2d.distance_to(closest_pt)
		if d_seg <= 20.0 and d_seg + 7.0 < best_d:
			best_d = d_seg + 7.0
			res = {
				"kind": "power_line",
				"station": "power_line",
				"trough": null,
				"index": p_i,
				"pos_3d": to_3d(m.global_position + closest_pt, 3.8)
			}

	# 6. Check Red Farm Barn
	if main.barn != null:
		var b_rect: Rect2 = main.barn.Click_rect().grow(12.0)
		if b_rect.has_point(world_2d) and best_d > 900.0:
			res = {
				"kind": "barn",
				"station": "barn",
				"trough": null,
				"index": -1,
				"pos_3d": to_3d(b_rect.get_center(), 2.0)
			}

	return res


func _update_tablet_map_hover_and_placement() -> void:
	if main == null or main.field == null or main.mill == null:
		return
	var world_2d: Vector2 = main.get_global_mouse_position()
	var hit: Dictionary = _hit_test_tablet_map_item(world_2d)
	_aim_goat = null
	_aim_kind = str(hit.get("kind", ""))
	_aim_station = str(hit.get("station", ""))
	_aim_trough = hit.get("trough") as Trough
	_aim_index = int(hit.get("index", -1))
	_aim_world_pos = hit.get("pos_3d", to_3d(world_2d, 0.0))

	# Check if holding-and-dragging a movable building/trough/contraption on the iPad Map
	if _tablet_drag_mode == "move_item" and not _tablet_drag_active:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			if world_2d.distance_to(_tablet_drag_start_2d) > 12.0:
				_tablet_drag_active = true
				_inspect_kind = _tablet_drag_kind
				_inspect_station = _tablet_drag_station
				_inspect_trough = _tablet_drag_trough
				_inspect_index = _tablet_drag_index
				_on_inspect_move_pressed()
		else:
			_tablet_drag_mode = ""

	if _placing_machine_id != "" or _placing_trough != null:
		var target_3d: Vector3 = to_3d(world_2d, 0.0)
		var fsize_m: Vector2 = main.field.field_size() * PX_TO_M
		var min_x: float = -80.0 if _placing_machine_id == "waterwheel" else -12.0
		var min_z: float = -48.0 if _placing_machine_id == "waterwheel" else -14.0
		target_3d.x = clampf(target_3d.x, min_x, fsize_m.x + 16.0)
		target_3d.z = clampf(target_3d.z, min_z, fsize_m.y + 12.0)
		target_3d.y = 0.0
		if _placing_machine_id in ["conveyor", "power_line"]:
			var snap: Dictionary = _snap_conveyor_point_3d(target_3d)
			target_3d = snap["pos"]
			_conveyor_end_3d = target_3d
			_conveyor_end_station = str(snap["station"])
			if not _conveyor_has_start:
				_conveyor_start_3d = target_3d
				_conveyor_start_station = _conveyor_end_station
		_placement_target_3d = target_3d
		var local_2d: Vector2 = to_2d(target_3d) - main.mill.global_position
		if _placing_trough != null and is_instance_valid(_placing_trough):
			_placing_trough.global_position = to_2d(target_3d)
			_placing_trough.drop_point = _placing_trough.global_position - _placing_trough.normal * 24.0
		elif _placing_machine_id in ["hopper", "bottler", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock", "waterwheel", "gen"]:
			Game.set_machine_pos(_placing_machine_id, local_2d)
		main.mill.queue_redraw()

	_update_prompt_banner()


func handle_tablet_map_click(world_2d: Vector2) -> bool:
	if main == null or main.mill == null:
		return false
	if _inspect_panel != null and _inspect_panel.visible:
		return true
	_update_tablet_map_hover_and_placement()
	if _placing_machine_id != "" or _placing_trough != null:
		_finish_placing_machine()
		return true
	# 1. Check if clicking an Input/Output Port Node on the 2D iPad Map to drag-string a Conveyor Belt!
	var port_hit: Dictionary = main.mill.find_port_at_local(world_2d - main.mill.global_position, 28.0)
	if not port_hit.is_empty():
		var st_id: String = str(port_hit.get("station", ""))
		var st_pos_2d: Vector2 = main.mill.global_position + Vector2(port_hit.get("pos", Vector2.ZERO))
		_placing_machine_id = "conveyor"
		_placing_trough = null
		_conveyor_has_start = true
		_conveyor_start_station = st_id
		_conveyor_start_3d = to_3d(st_pos_2d, 0.0)
		_conveyor_end_3d = _conveyor_start_3d
		_conveyor_end_station = st_id
		_tablet_drag_mode = "port_conveyor"
		_tablet_drag_start_2d = world_2d
		_tablet_drag_active = true
		Sfx.play("click")
		main.mill.queue_redraw()
		return true
	# 2. Check if clicking a movable building/trough/contraption (click = Inspect, hold & drag = Move!)
	if _aim_kind in ["machine", "trough", "contraption"]:
		_tablet_drag_mode = "move_item"
		_tablet_drag_start_2d = world_2d
		_tablet_drag_active = false
		_tablet_drag_kind = _aim_kind
		_tablet_drag_station = _aim_station
		_tablet_drag_trough = _aim_trough
		_tablet_drag_index = _aim_index
		_tablet_drag_world_pos = _aim_world_pos
		return true
	if _aim_kind in ["conveyor", "power_line", "truck", "barn"]:
		open_inspect_for_aim()
		return true
	return false


func handle_tablet_map_mouse_release(world_2d: Vector2) -> void:
	if main == null or main.mill == null:
		return
	if _tablet_drag_mode == "port_conveyor":
		_tablet_drag_mode = ""
		_tablet_drag_active = false
		if _placing_machine_id in ["conveyor", "power_line"] and _conveyor_has_start and world_2d.distance_to(_tablet_drag_start_2d) > 22.0:
			_update_tablet_map_hover_and_placement()
			_finish_placing_machine()
			# Stop chaining further belts after a single port-to-port drag
			_placing_machine_id = ""
			_conveyor_has_start = false
			_conveyor_start_station = ""
			_conveyor_end_station = ""
			main.mill.queue_redraw()
	elif _tablet_drag_mode == "move_item":
		var was_dragging: bool = _tablet_drag_active
		_tablet_drag_mode = ""
		_tablet_drag_active = false
		if was_dragging:
			if _placing_machine_id != "" or _placing_trough != null:
				_update_tablet_map_hover_and_placement()
				_finish_placing_machine()
		else:
			_aim_kind = _tablet_drag_kind
			_aim_station = _tablet_drag_station
			_aim_trough = _tablet_drag_trough
			_aim_index = _tablet_drag_index
			_aim_world_pos = _tablet_drag_world_pos
			open_inspect_for_aim()


func _carried_item_display_name(m_id: String) -> String:
	match m_id:
		"hopper": return "Silo Hopper"
		"scrubber": return "Cud Scrubber"
		"fermenter": return "Clover Vat"
		"baler": return "Steam-Press Hydraulic Baler"
		"sealer": return "Wax Sealer"
		"bale_hopper": return "Bale Holding Hopper"
		"dock": return "Timber Loading Dock"
		"waterwheel": return "Hydro Waterwheel"
		"trampoline": return "Goat Trampoline"
		"scratch_post": return "Auto-Petter Scratch Post"
		"conveyor": return "Cleated Conveyor Belt"
		"power_line": return "Overhead Power Line"
		_: return m_id.capitalize()


func _hide_labels_recursive(n: Node) -> void:
	if n is Label3D:
		(n as Label3D).visible = false
	for ch in n.get_children():
		_hide_labels_recursive(ch)


func _build_mini_dropped_node_3d(kind: String, st_id: String) -> Node3D:
	var holder := Node3D.new()
	var src_node: Node3D = null
	if kind == "machine":
		match st_id:
			"hopper": src_node = _hopper_group.get("root", null)
			"scrubber": src_node = _scrubber_group.get("root", null)
			"fermenter": src_node = _fermenter_group.get("root", null)
			"baler": src_node = _baler_group.get("root", null)
			"sealer": src_node = _sealer_group.get("root", null)
			"bale_hopper": src_node = _bale_hopper_group.get("root", null)
			"dock": src_node = _dock_group.get("root", null)
			"waterwheel": src_node = _waterwheel_group.get("root", null)
	if src_node != null and is_instance_valid(src_node):
		var dup := src_node.duplicate() as Node3D
		dup.visible = true
		dup.position = Vector3.ZERO
		dup.rotation = Vector3.ZERO
		dup.scale = Vector3.ONE * 0.24
		_hide_labels_recursive(dup)
		holder.add_child(dup)
	elif kind == "contraption":
		var col := Color(0.88, 0.34, 0.26) if st_id == "trampoline" else Color(0.86, 0.68, 0.28)
		var mini_base := _make_cyl(0.42, 0.46, 0.22, _mat(col, 0.45))
		mini_base.position = Vector3(0.0, 0.11, 0.0)
		holder.add_child(mini_base)
		var mini_top := _make_box(Vector3(0.48, 0.18, 0.48), _mat(Color(0.94, 0.90, 0.72), 0.35))
		mini_top.position = Vector3(0.0, 0.30, 0.0)
		holder.add_child(mini_top)
	else:
		# Miniature wooden feeding trough
		var mini_tr := _make_box(Vector3(0.75, 0.22, 0.34), _mat(Color(0.56, 0.38, 0.22), 0.75))
		mini_tr.position = Vector3(0.0, 0.11, 0.0)
		holder.add_child(mini_tr)
	var ring := _make_cyl(0.58, 0.62, 0.04, _mat(Color(0.38, 0.96, 0.72), 0.2, 0.45))
	ring.position = Vector3(0.0, 0.02, 0.0)
	holder.add_child(ring)
	return holder


func _pickup_aim_target_3d() -> void:
	if _aim_kind == "dropped_mini" and _aim_index >= 0 and _aim_index < _dropped_mini_items.size():
		var dm: Dictionary = _dropped_mini_items[_aim_index]
		if is_instance_valid(dm.get("node")):
			(dm["node"] as Node3D).queue_free()
		_dropped_mini_items.remove_at(_aim_index)
		var dm_kind: String = str(dm.get("kind", "machine"))
		var dm_st: String = str(dm.get("station", ""))
		var dm_tr: Trough = dm.get("trough") as Trough
		if dm_kind == "trough" and is_instance_valid(dm_tr):
			_placing_trough = dm_tr
			_placing_trough.ghost = true
			_placing_machine_id = ""
		else:
			_placing_machine_id = dm_st
			_placing_trough = null
		Sfx.play("place", -8.0, 0.14)
		_update_prompt_banner()
		return
	if _aim_kind == "machine" and _aim_station in ["hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock", "waterwheel"]:
		Game.set_building_dismantled(_aim_station, true)
		_placing_machine_id = _aim_station
		_placing_trough = null
		_placement_yaw_offset = 0.0
		if main != null and main.mill != null:
			main.mill.queue_redraw()
		Sfx.play("place", -8.0, 0.12)
		_update_prompt_banner()
		main._write_save()
	elif _aim_kind == "trough" and is_instance_valid(_aim_trough):
		_aim_trough.ghost = true
		_placing_trough = _aim_trough
		_placing_machine_id = ""
		if main != null:
			var t_idx_p: int = main.troughs.find(_aim_trough)
			if t_idx_p >= 0:
				Game.set_trough_dismantled(t_idx_p, true)
			main._update_fence_gaps()
		Sfx.play("place", -8.0, 0.12)
		_update_prompt_banner()
		main._write_save()
	elif _aim_kind == "contraption" and _aim_index >= 0:
		if _aim_station == "trampoline" and _aim_index < _trampoline_nodes.size():
			var n: Node3D = _trampoline_nodes[_aim_index]["node"]
			if is_instance_valid(n):
				n.queue_free()
			_trampoline_nodes.remove_at(_aim_index)
			Game.remove_field_contraption_at("trampoline", _aim_index)
			Game.dismantled_trampolines = mini(Game.trampolines_owned, Game.dismantled_trampolines + 1)
			_placing_machine_id = "trampoline"
			_placing_trough = null
		elif _aim_station == "scratch_post" and _aim_index < _scratch_post_nodes.size():
			var n_s: Node3D = _scratch_post_nodes[_aim_index]["node"]
			if is_instance_valid(n_s):
				n_s.queue_free()
			_scratch_post_nodes.remove_at(_aim_index)
			Game.remove_field_contraption_at("scratch_post", _aim_index)
			Game.dismantled_scratch_posts = mini(Game.scratch_posts_owned, Game.dismantled_scratch_posts + 1)
			_placing_machine_id = "scratch_post"
			_placing_trough = null
		if main != null and main.mill != null:
			main.mill.queue_redraw()
		Sfx.play("place", -8.0, 0.12)
		_update_prompt_banner()
		main._write_save()


func _drop_carried_as_mini_3d() -> void:
	if _placing_machine_id == "" and _placing_trough == null:
		return
	var fwd := Vector3(-sin(farmer_yaw), 0.0, -cos(farmer_yaw))
	var drop_p: Vector3 = farmer_pos + fwd * 1.9
	drop_p.y = 0.0
	var dm_kind: String = "trough" if _placing_trough != null else ("contraption" if _placing_machine_id in ["trampoline", "scratch_post"] else "machine")
	var dm_st: String = "trough" if _placing_trough != null else _placing_machine_id
	var mini_node: Node3D = _build_mini_dropped_node_3d(dm_kind, dm_st)
	mini_node.position = drop_p
	_mill_root.add_child(mini_node)
	_dropped_mini_items.append({
		"node": mini_node,
		"pos": drop_p,
		"kind": dm_kind,
		"station": dm_st,
		"trough": _placing_trough,
	})
	_placing_machine_id = ""
	_placing_trough = null
	_placement_yaw_offset = 0.0
	Sfx.play("thud", -8.0, 0.14)
	_update_prompt_banner()
	if main != null:
		main._write_save()


func _dismantle_aim_target() -> void:
	if _placing_machine_id != "" or _placing_trough != null:
		cancel_placing_machine()
		return
	if _aim_kind == "machine" and _aim_station in ["hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock", "waterwheel"]:
		Game.set_building_dismantled(_aim_station, true)
		if main != null and main.mill != null:
			main.mill.queue_redraw()
		Sfx.play("thud", -9.0, 0.12)
		main._write_save()
	elif _aim_kind == "conveyor" and _aim_index >= 0:
		Game.remove_field_conveyor_at(_aim_index)
		if main != null and main.mill != null:
			main.mill.queue_redraw()
		Sfx.play("thud", -9.0, 0.12)
		main._write_save()
	elif _aim_kind == "power_line" and _aim_index >= 0:
		Game.remove_field_power_line_at(_aim_index)
		if main != null and main.mill != null:
			main.mill.queue_redraw()
		Sfx.play("thud", -9.0, 0.12)
		main._write_save()
	elif _aim_kind == "contraption" and _aim_index >= 0:
		if _aim_station == "trampoline" and _aim_index < _trampoline_nodes.size():
			var n: Node3D = _trampoline_nodes[_aim_index]["node"]
			if is_instance_valid(n):
				n.queue_free()
			_trampoline_nodes.remove_at(_aim_index)
			Game.remove_field_contraption_at("trampoline", _aim_index)
			Game.dismantled_trampolines = mini(Game.trampolines_owned, Game.dismantled_trampolines + 1)
			if main != null and main.mill != null:
				main.mill.queue_redraw()
			Sfx.play("thud", -9.0, 0.12)
			main._write_save()
		elif _aim_station == "scratch_post" and _aim_index < _scratch_post_nodes.size():
			var n_s: Node3D = _scratch_post_nodes[_aim_index]["node"]
			if is_instance_valid(n_s):
				n_s.queue_free()
			_scratch_post_nodes.remove_at(_aim_index)
			Game.remove_field_contraption_at("scratch_post", _aim_index)
			Game.dismantled_scratch_posts = mini(Game.scratch_posts_owned, Game.dismantled_scratch_posts + 1)
			if main != null and main.mill != null:
				main.mill.queue_redraw()
			Sfx.play("thud", -9.0, 0.12)
			main._write_save()
	elif _aim_kind == "trough" and is_instance_valid(_aim_trough):
		_aim_trough.ghost = true
		if main != null:
			var t_idx_d: int = main.troughs.find(_aim_trough)
			if t_idx_d >= 0:
				Game.set_trough_dismantled(t_idx_d, true)
			main._update_fence_gaps()
		Sfx.play("thud", -9.0, 0.12)
		main._write_save()


func _update_prompt_banner() -> void:
	var txt: String = ""
	var show_stomach: bool = false
	var key_e: String = Settings.key_name("interact")
	var key_x: String = Settings.key_name("dismantle")
	if _crosshair != null:
		_crosshair.queue_redraw()
	if _placing_machine_id in ["conveyor", "power_line"]:
		var link_lbl: String = "Power Pole" if _placing_machine_id == "power_line" else "Conveyor"
		if _conveyor_has_start:
			txt = "LMB  Finish %s\nRMB  Cancel" % link_lbl
		else:
			txt = "LMB  Start %s\nRMB  Cancel" % link_lbl
	elif _placing_machine_id != "" or _placing_trough != null:
		txt = "LMB  Place\nR / Scroll  Rotate"
	elif _aim_kind == "spilled_pile":
		txt = "%s  Scoop Blarf" % key_e
	elif _aim_kind == "trough" and _carried_spilled_slop > 0.01:
		txt = "%s  Deposit Blarf" % key_e
	elif _aim_kind == "trough" and is_instance_valid(_aim_trough) and _aim_trough.slop > 0.05 and _carried_box.is_empty():
		txt = "%s  Scoop Raw Blarf (%.1f L)" % [key_e, _aim_trough.slop]
	elif _aim_kind == "machine" and _aim_station in ["packing_table", "bottler"]:
		if _carried_spilled_slop > 0.01:
			txt = "%s  %s" % [key_e, "Pack Blarf into Box" if _aim_station == "packing_table" else "Feed Raw Blarf to Bottler"]
		elif main != null and main.mill != null and not main.mill.packing_boxes_ready.is_empty() and _carried_box.is_empty():
			txt = "%s  Pick Up Packed Crate (%d)" % [key_e, main.mill.packing_boxes_ready.size()]
		else:
			txt = "%s  Inspect %s" % [key_e, "Packing Table" if _aim_station == "packing_table" else "Bottler"]
	elif _aim_kind == "truck":
		if not _carried_box.is_empty():
			txt = "%s  Load Blarf Box onto Truck" % key_e
		elif main != null and main.mill != null and main.mill.truck_state == CudMill.TruckState.AT_DOCK and not main.mill.truck_bales.is_empty():
			txt = "%s  Dispatch Truck (%d loaded)" % [key_e, main.mill.truck_bales.size()]
		else:
			txt = "%s  Inspect Pickup Truck" % key_e
	elif _aim_kind == "landmark" and _aim_index >= 0 and _aim_index < _explore_landmarks.size():
		var lm_d: Dictionary = _explore_landmarks[_aim_index]
		var lm_kind: String = str(lm_d.get("kind", ""))
		var lm_id: String = str(lm_d.get("id", ""))
		if lm_kind == "power_cascade":
			txt = "Great Cascade (+80 kW Active)" if Game.cascade_tapped else "%s  Tap Great Cascade ($180 -> +80 kW)" % key_e
		elif lm_kind == "power_geo":
			txt = "Geothermal Vent (+150 kW Active)" if Game.geothermal_tapped else "%s  Tap Geothermal & Lava ($450 -> +150 kW)" % key_e
		elif lm_kind == "gate_rockslide":
			var has_tech_rs: bool = Game.yard_machine_level("scrubber") > 0 or bool(Game.research_unlocked.get("scrubber", false))
			if Game.rockslide_cleared:
				txt = "West Dirt Pile Cleared"
			elif not has_tech_rs:
				txt = "West Dirt Pile (Locked: Unlock Scrubber Tech First)"
			else:
				txt = "%s  Use Bulldozer to Clear West Dirt Pile ($150, 2 TP)" % key_e
		elif lm_kind == "gate_dirt_se":
			var has_tech_dse: bool = Game.yard_machine_level("scrubber") > 0 or bool(Game.research_unlocked.get("scrubber", false))
			if Game.dirt_se_cleared:
				txt = "SE Dirt Pile Cleared"
			elif not has_tech_dse:
				txt = "SE Dirt Pile (Locked: Unlock Scrubber Tech First)"
			else:
				txt = "%s  Use Bulldozer to Clear SE Dirt Pile ($150, 2 TP)" % key_e
		elif lm_kind == "gate_bridge":
			var has_tech_br: bool = Game.yard_machine_level("dock") >= 1
			if Game.bridge_built:
				txt = "South River Bridge Repaired"
			elif not has_tech_br:
				txt = "Broken River Bridge (Locked: Build Loading Dock First)"
			else:
				txt = "%s  Use Crane to Repair River Bridge ($120, 1 TP)" % key_e
		elif lm_kind == "annex_pasture":
			txt = "3rd Pasture Annex Unlocked" if Game.annex_field_unlocked else "%s  Unlock 3rd Clover Pasture ($250, 4 TP)" % key_e
		elif lm_kind == "beehive":
			if Game.harvesters_placed.has("beehive"):
				txt = "Beeswax Harvester -> Sealer Active"
			elif Game.yard_machine_level("sealer") <= 0:
				txt = "%s  Inspect Wild Beehive (Build Wax Sealer to Harvest)" % key_e
			else:
				txt = "%s  Place Beeswax Harvester & Convey to Sealer ($75)" % key_e
		elif lm_kind == "mint":
			if Game.harvesters_placed.has("mint_patch"):
				txt = "Mint Harvester -> Bottler Active"
			elif Game.yard_machine_level("bottler") <= 0 and Game.yard_machine_level("fermenter") <= 0:
				txt = "%s  Inspect Wild Mint (Build Bottler/Still to Harvest)" % key_e
			else:
				txt = "%s  Place Mint Harvester & Convey to Bottler ($75)" % key_e
		elif lm_kind == "resin":
			if Game.harvesters_placed.has("pine_resin"):
				txt = "Resin Harvester -> Baler Active"
			elif Game.yard_machine_level("baler") <= 0:
				txt = "%s  Inspect Pine Resin (Build Baler to Harvest)" % key_e
			else:
				txt = "%s  Place Resin Harvester & Convey to Baler ($75)" % key_e
		elif lm_kind == "salt":
			if Game.harvesters_placed.has("salt_lick"):
				txt = "Salt Miner -> Hopper Active"
			elif Game.yard_machine_level("hopper") <= 0:
				txt = "%s  Inspect Salt Lick (Build Silo Hopper to Harvest)" % key_e
			else:
				txt = "%s  Place Salt Miner & Convey to Hopper ($75)" % key_e
		elif lm_kind == "relic":
			txt = "%s (Already Salvaged)" % str(lm_d.get("title", "Relic")) if Game.relics_found.has(lm_id) else "%s  Salvage %s (+3 TP)" % [key_e, str(lm_d.get("title", "Relic"))]
	elif not _carried_box.is_empty():
		txt = "Carrying Blarf Box (Walk to Truck Bed)"
	elif _carried_spilled_slop > 0.01:
		txt = "Blarf: %.1f (To Packing Table / Trough | RMB Drop)" % _carried_spilled_slop

	if _prompt_stomach_icon != null:
		_prompt_stomach_icon.visible = show_stomach
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if active_3d else HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.text = txt
	_prompt_panel.visible = txt != "" and not _intro_active and (_inspect_panel == null or not _inspect_panel.visible)
	if _prompt_panel.visible:
		_prompt_panel.reset_size()
		if active_3d:
			var py: float = 360.0 - _prompt_panel.size.y * 0.5
			_prompt_panel.position = Vector2(662.0, py)
		else:
			_prompt_panel.position = Vector2(640.0 - _prompt_panel.size.x * 0.5, 586.0)

	if _carry_panel != null and _carry_label != null:
		var carry_txt: String = ""
		if _placing_machine_id in ["conveyor", "power_line"]:
			carry_txt = "TOOL: %s  |  LMB Link  ·  C Cycle  ·  RMB Cancel" % _carried_item_display_name(_placing_machine_id)
		elif _placing_machine_id != "":
			carry_txt = "CARRYING: %s  |  LMB Place  ·  R Rotate  ·  RMB Drop Mini" % _carried_item_display_name(_placing_machine_id)
		elif _placing_trough != null and is_instance_valid(_placing_trough):
			carry_txt = "CARRYING: Feeding Trough  |  LMB Place  ·  R Rotate  ·  RMB Drop Mini"
		elif _carried_spilled_slop > 0.01:
			carry_txt = "CARRYING: Raw Blarf (%.1f L)  |  Bring to Packing Table / Bottler  ·  RMB Drop" % _carried_spilled_slop
		elif not _carried_box.is_empty():
			carry_txt = "CARRYING: Blarf Crate ($%.0f)  |  Load onto Pickup Truck  ·  LMB/E at Truck" % float(_carried_box.get("value", 35.0))
		elif _carried_goat != null and is_instance_valid(_carried_goat):
			carry_txt = "CARRYING: %s  |  LMB Toss" % _carried_goat.goat_name
		elif _relax_mode:
			carry_txt = "RELAX MODE  |  Chewing Wheat  ·  Move or [V] to Stand"
		elif _carry_toast_timer > 0.0:
			var held_names := {
				"none": "Empty Hands",
				"sickle": "Crescent Sickle [1]",
				"vacuum": "Slop Vacuum [2]",
				"espresso": "Espresso Sprinkler [3]",
				"journal": "Farm Journal (LMB Open)",
				"tablet": "Field Map Tablet (LMB Open)",
			}
			carry_txt = "HELD: %s  |  Scroll Wheel to Switch" % str(held_names.get(Game.equipped_gadget, Game.equipped_gadget))
		_carry_label.text = carry_txt
		_carry_panel.visible = carry_txt != "" and not _intro_active and (_inspect_panel == null or not _inspect_panel.visible)
		if _carry_panel.visible:
			_carry_panel.reset_size()
			_carry_panel.position = Vector2(640.0 - _carry_panel.size.x * 0.5, 672.0)


func _interact_with_aim_target(allow_tool_swing: bool = true) -> void:
	if _placing_machine_id != "" or _placing_trough != null:
		_finish_placing_machine()
		return
	if _carried_goat != null:
		_toggle_carry_or_yeet_goat()
		return
	if _aim_kind == "dropped_mini" and _aim_index >= 0 and _aim_index < _dropped_mini_items.size():
		_pickup_aim_target_3d()
		return
	if _aim_kind == "spilled_pile" and _aim_index >= 0 and _aim_index < _spilled_blarf_piles.size():
		_scoop_spilled_blarf_pile_at(_aim_index)
		return
	if _aim_kind == "trough" and is_instance_valid(_aim_trough) and _carried_spilled_slop > 0.01:
		_deposit_carried_blarf_into_trough(_aim_trough)
		return
	if _aim_kind == "trough" and is_instance_valid(_aim_trough) and _aim_trough.slop > 0.05 and _carried_box.is_empty() and main != null and main.mill != null:
		var scooped: Dictionary = main.mill.scoop_raw_blarf_from_trough(_aim_trough, 2.0)
		var sc_slop: float = float(scooped.get("slop", 0.0))
		if sc_slop > 0.01:
			_carried_spilled_slop += sc_slop
			_carried_spilled_value += float(scooped.get("value", 0.0))
			Sfx.play("munch", -8.0, 0.12)
			spawn_floating_text_3d("SCOOPED %.1fL BLARF -> CARRY TO TABLE" % sc_slop, _aim_world_pos + Vector3(0.0, 0.85, 0.0), Color(0.76, 1.0, 0.44))
			_update_prompt_banner()
			return
	if _aim_kind == "machine" and _aim_station in ["packing_table", "bottler"] and main != null and main.mill != null:
		if _carried_spilled_slop > 0.01:
			var res_pack: Dictionary = main.mill.deposit_raw_blarf_at_table(_carried_spilled_slop, _carried_spilled_value)
			_carried_spilled_slop = 0.0
			_carried_spilled_value = 0.0
			if bool(res_pack.get("packed", false)):
				_carried_box = res_pack
				Sfx.play("place", -6.0, 0.10)
				spawn_floating_text_3d("PACKED BLARF BOX! CARRY TO TRUCK", _aim_world_pos + Vector3(0.0, 1.15, 0.0), Color(1.0, 0.92, 0.42))
			else:
				Sfx.play("place", -6.0, 0.10)
				spawn_floating_text_3d("FED BOTTLING LINE!", _aim_world_pos + Vector3(0.0, 1.15, 0.0), Color(0.55, 0.96, 0.58))
			_update_prompt_banner()
			return
		elif not main.mill.packing_boxes_ready.is_empty() and _carried_box.is_empty():
			_carried_box = main.mill.take_ready_box_from_table()
			if not _carried_box.is_empty():
				Sfx.play("place", -6.0, 0.12)
				spawn_floating_text_3d("PICKED UP CRATE -> TO TRUCK", _aim_world_pos + Vector3(0.0, 1.15, 0.0), Color(1.0, 0.92, 0.42))
				_update_prompt_banner()
				return
	if _aim_kind == "truck" and main != null and main.mill != null:
		if not _carried_box.is_empty():
			if main.mill.load_box_onto_truck(_carried_box):
				_carried_box = {}
				spawn_floating_text_3d("+LOADED ONTO PICKUP!", _aim_world_pos + Vector3(0.0, 1.25, 0.0), Color(0.62, 1.0, 0.46))
				# Dispatch right away on first manual run or if bed full!
				if main.mill.truck_bales.size() >= main.mill.truck_capacity() or Game.total_truck_loads == 0:
					main.mill.truck_state = CudMill.TruckState.DRIVING_OUT
				_update_prompt_banner()
				return
		elif main.mill.truck_state == CudMill.TruckState.AT_DOCK and not main.mill.truck_bales.is_empty() and Game.yard_machine_level("dock") <= 0:
			main.mill.truck_state = CudMill.TruckState.DRIVING_OUT
			Sfx.play("place", -6.0, 0.08)
			spawn_floating_text_3d("OFF TO MARKET!", _aim_world_pos + Vector3(0.0, 1.35, 0.0), Color(1.0, 0.92, 0.42))
			_update_prompt_banner()
			return
	if _aim_kind == "workbench":
		if not allow_tool_swing:
			_set_mouse_captured(false)
			main.ui._windows.open_workbench()
		return
	if _aim_kind == "hayloft_secret":
		_interact_with_hayloft_secret()
		return
	if _aim_kind == "dock_bell":
		_ring_dock_bell_3d()
		return
	if _aim_kind == "mailbox":
		_collect_mailbox_3d()
		return
	if _aim_kind == "landmark" and _aim_index >= 0:
		_interact_with_landmark_3d(_aim_index)
		return
	if _aim_kind in ["machine", "trough", "conveyor", "power_line", "contraption", "truck", "truck_sign"]:
		open_inspect_for_aim()
		return
	if _aim_kind == "barn" and not allow_tool_swing:
		open_inspect_for_aim()
		return
	if _aim_kind == "goat" and is_instance_valid(_aim_goat):
		_aim_goat.pet()
		Sfx.play("pet", -8.0, 0.1)
		main._popup("2x MUNCH BOOST!", _aim_goat.global_position, 18)
	elif _aim_kind == "grass" or _aim_kind == "":
		if Game.equipped_gadget == "journal":
			return
		elif Game.equipped_gadget == "tablet":
			toggle_3d_mode()
			return
		elif Game.equipped_gadget == "none" or not allow_tool_swing:
			return
		var fwd_aim := Vector3(-sin(farmer_yaw), 0.0, -cos(farmer_yaw))
		var reap_p: Vector3 = _aim_world_pos if (_aim_kind == "grass" and _aim_world_pos.distance_to(_camera.global_position) < 9.5) else (farmer_pos + fwd_aim * 3.6)
		_reap_grass_at(reap_p)


func _ring_dock_bell_3d() -> void:
	if not _dispatch_truck_with_bell():
		_dock_bell_ring_timer = 1.8
		Sfx.play("payout", -4.0, 0.08)
		Sfx.play("thud", -3.0, 0.06)
		spawn_floating_text_3d("CLANG-CLANG!", _aim_world_pos + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.88, 0.32))


func _collect_mailbox_3d() -> void:
	if _mailbox_cooldown > 0.0:
		Sfx.play("thud", -10.0, 0.1)
		spawn_floating_text_3d("NO NEW MAIL (%ds)" % int(ceilf(_mailbox_cooldown)), _aim_world_pos + Vector3(0.0, 0.8, 0.0), Color(0.85, 0.85, 0.78))
		return
	_mailbox_cooldown = 45.0
	var tip_amt: float = roundf(120.0 * (1.0 + float(Game.field_index) * 0.85) + (float(main.mill.truck_capacity()) * 14.0 if main != null and main.mill != null else 0.0))
	Game.deliver(tip_amt, false)
	Game.trigger_frenzy(10.0)
	Sfx.play("payout", -4.0, 0.10)
	Sfx.play("unlock", -6.0, 0.10)
	var letters: Array[Dictionary] = [
		{"from": "Cousin Barnaby (Cheese Inspector)", "body": "Dear Farmer, I smelled your barn from two counties over. Whatever you are feeding those goats is technically illegal in three parishes, and also delicious. Enclosed is a hush-money rebate."},
		{"from": "Grandma Gertie", "body": "Sweetheart, I knitted seventeen tiny sweaters for the goats, then remembered goats eat wool. I sold the yarn to the mill instead. Have you checked the hayloft still lately?"},
		{"from": "Dept. of Questionable Agriculture", "body": "NOTICE: Your farm has been classified as 'Aggressively Productive.' Please stop launching livestock over the fence after 9 PM. Here is your quarterly Pasture Grant."},
		{"from": "Sir Reginald Goatworth III (Esq.)", "body": "Maaaa. Maaaa-aaa. (Translated by Notary: I demand higher-grade clover, a softer trampoline, and 40% more fizz in the afternoon slop. Good day.)"},
		{"from": "Old Man McGuffin Down the Road", "body": "Your delivery truck honked at my mailbox again and woke my prize turnip. Tell that driver he owes me a turnip lullaby. P.S. Found your wrench in my ditch, sold it back to ya."},
		{"from": "The Valley Moonshine Guild", "body": "Greetings, Fellow Scientist! Rumor says someone tried piping goat cud straight into an upstairs copper still. Brilliant. Dangerous. Mostly brilliant. Keep experimenting!"},
		{"from": "Alpine Weather Bureau", "body": "Forecast: 80% chance of sunshine, 20% chance of fizzy green rain. Please do not look directly at the spinning waterwheel during a full moon."},
		{"from": "Trucker Ted", "body": "Left a crisp check in the box! Also, whoever moved the bollards out of my turning circle deserves a medal. My bumper thanks you."}
	]
	var picked: Dictionary = letters[randi() % letters.size()]
	var reward_line: String = "+$%s Postal Rebate  |  +10s Herd Frenzy!" % UiStyle.format_number(tip_amt)
	_show_mail_modal(str(picked["from"]), str(picked["body"]), reward_line)
	spawn_floating_text_3d("POSTAL CHECK! +$%s & 10s FRENZY!" % UiStyle.format_number(tip_amt), _aim_world_pos + Vector3(0.0, 0.9, 0.0), Color(1.0, 0.90, 0.32), 2.4, 0.0072)
	if main != null:
		main._popup("Farm Mail Collected! +$%s Postal Rebate & 10s Herd Frenzy!" % UiStyle.format_number(tip_amt), to_2d(_aim_world_pos), 19)
		main._write_save()
	_update_prompt_banner()


func _whack_or_boost_machine_3d(st_id: String) -> void:
	_tool_swing = 1.0
	if main != null and main.mill != null:
		main.mill.boost_station(st_id, 15.0)
	Sfx.play("smash", -5.0, 0.08)
	Sfx.play("place", -6.0, 0.10)
	spawn_floating_text_3d("CLANG! +50% OVERDRIVE (15s)!", _aim_world_pos + Vector3(0.0, 1.8, 0.0), Color(1.0, 0.88, 0.28))


func _interact_with_hayloft_secret() -> void:
	var sec_pos: Vector3 = _aim_world_pos
	if _barn_group.has("secret_root") and is_instance_valid(_barn_group["secret_root"]):
		sec_pos = (_barn_group["secret_root"] as Node3D).global_position + Vector3(0.0, 0.85, 0.0)
	_hayloft_gramophone_timer = 60.0
	if not Game.hayloft_secret_claimed:
		Game.hayloft_secret_claimed = true
		Game.add_tech_points(4.0, "Hayloft Stash")
		var stash_bonus: float = roundf(2500.0 * (1.0 + float(Game.field_index) * 0.75))
		Game.deliver(stash_bonus, false)
		Game.trigger_frenzy(25.0)
		var unlocked_hat_name: String = ""
		for h_dict: Dictionary in Hats.ALL:
			var h_id: String = str(h_dict.get("id", ""))
			if h_id != "" and not (h_id in Game.hats_owned):
				Game.hats_owned.append(h_id)
				if Game.hat_equipped == "":
					Game.hat_equipped = h_id
				unlocked_hat_name = str(h_dict.get("name", h_id))
				break
		if main != null and main.mill != null:
			main.mill.overdrive_timer = maxf(main.mill.overdrive_timer, 20.0)
		if main != null:
			for g: Goat in main.herd:
				if is_instance_valid(g):
					g.pet()
		Game.upgrades_changed.emit()
		Sfx.play("fanfare")
		Sfx.play("payout")
		var msg_3d: String = "MOONSHINE STASH! +$%s" % UiStyle.format_number(stash_bonus)
		if unlocked_hat_name != "":
			msg_3d += "\n+ HAT: %s" % unlocked_hat_name.to_upper()
		spawn_floating_text_3d(msg_3d, sec_pos + Vector3(0.0, 0.35, 0.0), Color(1.0, 0.90, 0.28), 2.4, 0.0042)
		_hayloft_secret_cooldown = 90.0
		if main != null:
			main._popup("Grandpa's Moonshine Stash! +$%d & Permanent +25%% Mill Value!" % int(stash_bonus), to_2d(sec_pos), 22)
			main._write_save()
	elif _hayloft_secret_cooldown > 0.0:
		Sfx.play("thud", -10.0, 0.1)
		spawn_floating_text_3d("STILL REBREWING (%ds)" % int(ceilf(_hayloft_secret_cooldown)), sec_pos + Vector3(0.0, 0.35, 0.0), Color(0.86, 0.84, 0.72), 1.6, 0.0042)
	else:
		_hayloft_secret_cooldown = 90.0
		Game.trigger_frenzy(15.0)
		if main != null and main.mill != null:
			main.mill.overdrive_timer = maxf(main.mill.overdrive_timer, 15.0)
		if main != null:
			for g: Goat in main.herd:
				if is_instance_valid(g):
					g.pet()
		Sfx.play("fanfare")
		spawn_floating_text_3d("SHINE OVERDRIVE! (15s)", sec_pos + Vector3(0.0, 0.35, 0.0), Color(1.0, 0.88, 0.32), 2.0, 0.0042)
		if main != null:
			main._popup("Moonshine Still Fired Up! Herd Frenzy & Mill Overdrive!", to_2d(sec_pos), 19)
	_update_prompt_banner()


func open_inspect_for_aim() -> void:
	if _aim_kind == "" or _aim_kind == "grass" or _aim_kind == "goat":
		return
	_inspect_kind = _aim_kind
	_inspect_station = _aim_station
	_inspect_trough = _aim_trough
	_inspect_index = _aim_index
	_set_mouse_captured(false)
	_refresh_inspect_panel()
	_inspect_panel.visible = true
	_inspect_panel.reset_size()
	_inspect_panel.position = Vector2(640.0 - _inspect_panel.size.x * 0.5, 190.0)
	Sfx.play("place", -9.0, 0.08)


func close_inspect_panel() -> void:
	if _inspect_panel == null or not _inspect_panel.visible:
		return
	_inspect_panel.visible = false
	_inspect_kind = ""
	if active_3d and (main == null or main.ui == null or not main.ui.is_window_open()):
		_set_mouse_captured(true)
	Sfx.play("thud", -11.0, 0.08)


func _on_inspect_upgrade_pressed() -> void:
	if main == null or main.mill == null:
		return
	var m: CudMill = main.mill
	var bought: bool = false
	if _inspect_kind == "machine":
		if _inspect_station == "waterwheel":
			bought = Game.upgrade_waterwheel()
		elif _inspect_station == "packing_table":
			bought = Game.buy_yard_machine("bottler")
		elif _inspect_station in ["bottler", "scrubber", "fermenter", "sealer", "bale_hopper", "gen"]:
			bought = Game.buy_yard_machine(_inspect_station)
		elif _inspect_station in ["hopper", "baler", "dock"]:
			var u_st: UpgradeData = m._station_upgrade(_inspect_station)
			if u_st != null:
				bought = Game.buy(u_st)
	elif _inspect_kind == "truck":
		var u_trk: UpgradeData = m._station_upgrade("truck")
		if u_trk != null:
			bought = Game.buy(u_trk)
	elif _inspect_kind == "truck_sign":
		bought = Game.upgrade_truck_sign()
	elif _inspect_kind == "trough":
		var u_tr: UpgradeData = m._station_upgrade("trough")
		if u_tr != null:
			bought = Game.buy(u_tr)
	if bought:
		Sfx.play("buy")
		main._write_save()
		_refresh_inspect_panel()
	else:
		Sfx.play("thud", -10.0, 0.1)


func _on_inspect_move_pressed() -> void:
	var k_kind: String = _inspect_kind
	var k_st: String = _inspect_station
	var k_tr: Trough = _inspect_trough
	var k_idx: int = _inspect_index
	close_inspect_panel()
	if k_kind == "machine" and k_st != "":
		start_placing_machine(k_st)
	elif k_kind == "trough" and is_instance_valid(k_tr):
		_placing_trough = k_tr
		_placing_trough.ghost = false
		_placing_machine_id = ""
		if active_3d:
			_set_mouse_captured(true)
			_update_machine_placement_3d()
		else:
			_update_tablet_map_hover_and_placement()
	elif k_kind == "conveyor" and k_idx >= 0:
		Game.remove_field_conveyor_at(k_idx)
		start_placing_machine("conveyor")
	elif k_kind == "contraption" and k_st in ["trampoline", "scratch_post"]:
		if k_st == "trampoline" and k_idx >= 0 and k_idx < _trampoline_nodes.size():
			var n_t: Node3D = _trampoline_nodes[k_idx]["node"]
			if is_instance_valid(n_t):
				n_t.queue_free()
			_trampoline_nodes.remove_at(k_idx)
			Game.remove_field_contraption_at("trampoline", k_idx)
		elif k_st == "scratch_post" and k_idx >= 0 and k_idx < _scratch_post_nodes.size():
			var n_sp: Node3D = _scratch_post_nodes[k_idx]["node"]
			if is_instance_valid(n_sp):
				n_sp.queue_free()
			_scratch_post_nodes.remove_at(k_idx)
			Game.remove_field_contraption_at("scratch_post", k_idx)
		start_placing_machine(k_st)


func _on_inspect_dismantle_pressed() -> void:
	_aim_kind = _inspect_kind
	_aim_station = _inspect_station
	_aim_trough = _inspect_trough
	_aim_index = _inspect_index
	close_inspect_panel()
	_dismantle_aim_target()


func _refresh_inspect_panel() -> void:
	if _inspect_panel == null or main == null or main.mill == null:
		return
	var m: CudMill = main.mill
	var title_t: String = "FIELD ELEMENT"
	var sub_t: String = "Pasture Structure"
	var desc_t: String = ""
	var stats_t: String = ""
	var can_move: bool = false
	var can_dismantle: bool = false
	var upg_txt: String = ""
	var can_upg: bool = false
	var flow_t: String = ""
	var meter_pct: float = -1.0
	var meter_col := Color(0.42, 0.86, 0.34)

	if _inspect_kind == "trough":
		title_t = "SILVER FEED TROUGH"
		sub_t = "Stage 1 Intake  ·  Apron"
		desc_t = "Goats blarf cud into the sunken basin."
		var tr_slop: float = _inspect_trough.slop if is_instance_valid(_inspect_trough) else 0.0
		var tr_cap: float = _inspect_trough.capacity() if is_instance_valid(_inspect_trough) else Game.stat("trough_capacity")
		flow_t = "Goats  ->  [TROUGH]  ->  Suction Pipe  ->  Hopper"
		meter_pct = clampf(tr_slop / maxf(0.1, tr_cap) * 100.0, 0.0, 100.0)
		stats_t = "Fill: %.1f / %.1f  |  Pump: %.2f/s  |  Owned: %d" % [tr_slop, tr_cap, Game.stat("trough_drain") * Game.mill_power_efficiency(), int(Game.stat("troughs"))]
		var u_tr: UpgradeData = m._station_upgrade("trough")
		if u_tr != null and not Game.is_maxed(u_tr):
			upg_txt = "[U] Upgrade %s ($%s)" % [u_tr.name, UiStyle.format_number(Game.cost_of(u_tr))]
			can_upg = Game.can_buy(u_tr)
		can_move = true
		can_dismantle = true
	elif _inspect_kind == "machine":
		can_move = true
		can_dismantle = true
		match _inspect_station:
			"waterwheel":
				var ww_lv: int = Game.waterwheel_level
				var ww_tier: Dictionary = Game.waterwheel_tier_info(ww_lv)
				title_t = "HYDRO WATERWHEEL"
				sub_t = "Powerhouse Lv.%d/%d  ·  %s" % [ww_lv, Game.waterwheel_max_level(), str(ww_tier["name"])]
				desc_t = "Generates hydro-power. Press [C] twice to run Power Lines to machines."
				var sup_kw: float = Game.waterwheel_power_supply()
				var dem_kw: float = Game.mill_power_demand()
				var eff_pct: int = int(roundf(Game.mill_power_efficiency() * 100.0))
				flow_t = "Waterfall  ->  [WATERWHEEL]  ==[C][C] Power Lines==>  Mill"
				meter_pct = clampf(sup_kw / maxf(1.0, dem_kw) * 100.0, 0.0, 100.0)
				meter_col = Color(0.26, 0.84, 0.96)
				stats_t = "Output: %d kW  |  Demand: %d kW  |  Efficiency: %d%%" % [int(roundf(sup_kw)), int(roundf(dem_kw)), eff_pct]
				if ww_lv < Game.waterwheel_max_level():
					var next_t: Dictionary = Game.waterwheel_tier_info(ww_lv + 1)
					upg_txt = "[U] Upgrade Lv.%d (%d kW) - $%s" % [ww_lv + 1, int(next_t.get("supply_kw", 0)), UiStyle.format_number(Game.waterwheel_upgrade_cost())]
					can_upg = Game.can_upgrade_waterwheel()
			"packing_table":
				title_t = "STARTER PACKING TABLE"
				sub_t = "Manual Blarf Boxing Bench (0 kW)"
				desc_t = "Bring scooped raw blarf here to hand-pack boxes, then load them onto your Pickup Truck!"
				flow_t = "Trough (Scoop)  ->  [PACKING TABLE]  ->  Pickup Truck"
				stats_t = "Carry Raw Blarf from Trough -> Press [E] Here -> Load Truck"
				upg_txt = "[U] Upgrade to Starter Packager ($%s)" % UiStyle.format_number(Game.yard_machine_cost("bottler"))
				can_upg = Game.can_buy_yard_machine("bottler")
			"bottler":
				var btl_lv_i: int = Game.yard_machine_level("bottler")
				title_t = "BLARF BOTTLING LINE"
				sub_t = "Liquid Stream Packager (Lv.%d/3)" % btl_lv_i
				desc_t = "Packages Liquid Extract into high-margin Bottled Blarf."
				flow_t = "Scrubber (Liquid) -> Still -> [BOTTLER] -> Sealer -> Dock"
				meter_pct = float(btl_lv_i) * 33.3
				stats_t = "Boxes Staged: %d  |  Value: +%d%%  |  Speed: +%d%%" % [m.packing_boxes_ready.size(), btl_lv_i * 25, btl_lv_i * 25]
				if btl_lv_i < 3:
					upg_txt = "[U] Upgrade Lv.%d ($%s)" % [btl_lv_i + 1, UiStyle.format_number(Game.yard_machine_cost("bottler"))]
					can_upg = Game.can_buy_yard_machine("bottler")
			"gen":
				var gn_lv_i: int = Game.yard_machine_level("gen")
				title_t = "BIO-GAS TURBINE GENERATOR"
				sub_t = "Bio-Gas Power Plant (Lv.%d/3)" % gn_lv_i
				desc_t = "Burns Bio-Gas from the Fermenter Still to generate +%d kW!" % int(roundf(Game.biogas_power_supply()))
				flow_t = "Fermenter Still (Bio-Gas) -> [BIO-GAS GEN] ==[kW]==> Mill"
				meter_pct = Game.biogas_fuel
				meter_col = Color(0.56, 0.94, 0.36)
				stats_t = "Fuel: %d%%  |  Supply: +%d kW  |  Grid Eff: %d%%" % [int(roundf(Game.biogas_fuel)), int(roundf(Game.biogas_power_supply())), int(roundf(Game.mill_power_efficiency() * 100.0))]
				if gn_lv_i < 3:
					upg_txt = "[U] Upgrade Lv.%d ($%s)" % [gn_lv_i + 1, UiStyle.format_number(Game.yard_machine_cost("gen"))]
					can_upg = Game.can_buy_yard_machine("gen")
			"hopper":
				title_t = "GIANT SILO HOPPER"
				sub_t = "Stage 2 Feeder Silo (Lv.%d)" % [m.hopper_level() + 1]
				desc_t = "Stores trough blarf and extrudes cud cakes onto conveyors."
				flow_t = "Troughs  ->  [SILO HOPPER]  ->  Conveyor [C]  ->  Baler"
				meter_pct = clampf(m.hopper_slop / maxf(1.0, m.hopper_capacity()) * 100.0, 0.0, 100.0)
				stats_t = "Fill: %.1f / %.1f  |  Value: $%s  |  Feed: %.2f/s" % [m.hopper_slop, m.hopper_capacity(), UiStyle.format_number(m.hopper_value), Game.stat("hopper_conveyance") * Game.mill_power_efficiency()]
				var u_h: UpgradeData = m._station_upgrade("hopper")
				if u_h != null and not Game.is_maxed(u_h):
					upg_txt = "[U] %s ($%s)" % [u_h.title, UiStyle.format_number(Game.cost_of(u_h))]
					can_upg = Game.can_buy(u_h)
			"scrubber":
				var sc_lv: int = Game.yard_machine_level("scrubber")
				title_t = "ROTARY CUD SCRUBBER"
				sub_t = "Tech Processor Lv.%d" % sc_lv
				desc_t = "Washes cud cakes for higher value & belt speed."
				flow_t = "Hopper  ->  [SCRUBBER]  ->  Baler"
				meter_pct = float(sc_lv) * 20.0
				meter_col = Color(0.28, 0.86, 0.78)
				stats_t = "Value: +%d%%  |  Speed: +%d%%  |  Chain: %.2fx" % [sc_lv * 30, sc_lv * 20, m.connected_value_mult()]
				if sc_lv < 5:
					upg_txt = "[U] Upgrade Lv.%d ($%s)" % [sc_lv + 1, UiStyle.format_number(Game.yard_machine_cost("scrubber"))]
					can_upg = Game.can_buy_yard_machine("scrubber")
			"fermenter":
				var fe_lv: int = Game.yard_machine_level("fermenter")
				title_t = "CLOVER SPICE VAT"
				sub_t = "Tech Processor Lv.%d" % fe_lv
				desc_t = "Simmers cud cakes with alpine clover spice."
				flow_t = "Scrubber/Hopper  ->  [SPICE VAT]  ->  Baler"
				meter_pct = float(fe_lv) * 20.0
				meter_col = Color(0.92, 0.56, 0.28)
				stats_t = "Value: +%d%%  |  Speed: +%d%%  |  Chain: %.2fx" % [fe_lv * 45, fe_lv * 15, m.connected_value_mult()]
				if fe_lv < 5:
					upg_txt = "[U] Upgrade Lv.%d ($%s)" % [fe_lv + 1, UiStyle.format_number(Game.yard_machine_cost("fermenter"))]
					can_upg = Game.can_buy_yard_machine("fermenter")
			"baler":
				title_t = "STEAM HYDRAULIC BALER"
				sub_t = "Stage 3 Press (Lv.%d)" % [m.baler_level() + 1]
				desc_t = "Compresses cud cakes into shippable bales."
				flow_t = "Conveyor  ->  [BALER]  ->  Dock / Holding Hopper"
				meter_pct = clampf(m.baler_progress * 100.0, 0.0, 100.0)
				meter_col = Color(0.92, 0.72, 0.24)
				stats_t = "Press: %d%%  |  Speed: %.2fx  |  Value: %.2fx" % [int(round(m.baler_progress * 100.0)), Game.stat("baler_speed") * m.connected_speed_mult(), m.connected_value_mult()]
				var u_b: UpgradeData = m._station_upgrade("baler")
				if u_b != null and not Game.is_maxed(u_b):
					upg_txt = "[U] %s ($%s)" % [u_b.title, UiStyle.format_number(Game.cost_of(u_b))]
					can_upg = Game.can_buy(u_b)
			"sealer":
				var se_lv: int = Game.yard_machine_level("sealer")
				title_t = "WAX STAMPING PRESS"
				sub_t = "Tech Processor Lv.%d" % se_lv
				desc_t = "Seals finished bales with artisan twine & wax."
				flow_t = "Baler  ->  [WAX SEALER]  ->  Dock / Truck"
				meter_pct = float(se_lv) * 20.0
				meter_col = Color(0.88, 0.34, 0.34)
				stats_t = "Value: +%d%%  |  Speed: +%d%%  |  Chain: %.2fx" % [se_lv * 60, se_lv * 25, m.connected_value_mult()]
				if se_lv < 5:
					upg_txt = "[U] Upgrade Lv.%d ($%s)" % [se_lv + 1, UiStyle.format_number(Game.yard_machine_cost("sealer"))]
					can_upg = Game.can_buy_yard_machine("sealer")
			"bale_hopper":
				var bh_lv: int = Game.yard_machine_level("bale_hopper")
				title_t = "BALE HOLDING HOPPER"
				sub_t = "Dispatch Buffer Silo (Lv.%d)" % bh_lv
				desc_t = "Holds packaged bales while the truck is away."
				flow_t = "Baler  ->  [HOLDING HOPPER]  ->  Dock  ->  Truck"
				meter_pct = clampf(float(m.held_bales.size()) / maxf(1.0, float(m.bale_hopper_capacity())) * 100.0, 0.0, 100.0)
				meter_col = Color(0.36, 0.72, 0.92)
				stats_t = "Held: %d / %d Bales  |  +%d%% Val  |  +%d%% Spd" % [m.held_bales.size(), m.bale_hopper_capacity(), bh_lv * 10, bh_lv * 10]
				if bh_lv < 4:
					upg_txt = "[U] Upgrade Lv.%d ($%s)" % [bh_lv + 1, UiStyle.format_number(Game.yard_machine_cost("bale_hopper"))]
					can_upg = Game.can_buy_yard_machine("bale_hopper")
			"dock":
				title_t = "LOADING DOCK & CRANE"
				sub_t = "Stage 4 Dispatch (Lv.%d)" % [m.dock_level() + 1]
				desc_t = "Stages bales and hoists them onto the truck."
				flow_t = "Baler / Holding Hopper  ->  [DOCK]  ->  Delivery Truck"
				meter_pct = clampf(float(m.dock_bales.size()) / maxf(1.0, float(m.dock_capacity())) * 100.0, 0.0, 100.0)
				var dock_contract_txt: String = ""
				if not m.active_contract.is_empty():
					dock_contract_txt = "  |  Contract: %d/%d (+$%s)" % [int(m.active_contract.get("progress", 0)), int(m.active_contract.get("target", 3)), UiStyle.format_number(float(m.active_contract.get("reward", 75.0)))]
				stats_t = "Bales: %d / %d  |  [L] Dispatch%s" % [m.dock_bales.size(), m.dock_capacity(), dock_contract_txt]
				var u_d: UpgradeData = m._station_upgrade("dock")
				if u_d != null and not Game.is_maxed(u_d):
					upg_txt = "[U] %s ($%s)" % [u_d.title, UiStyle.format_number(Game.cost_of(u_d))]
					can_upg = Game.can_buy(u_d)
			"moonshine":
				title_t = "HAYLOFT MOONSHINE STILL"
				sub_t = "Secret Copper Alembic Still"
				desc_t = "Route a conveyor to the hayloft hatch or press [E] for occasional shine overdrive."
				flow_t = "Conveyor -> Hayloft Hatch -> [STILL] -> +Mill Bonus"
				stats_t = "Hatch Pipeline: %s" % ("CONNECTED" if m.is_hayloft_moonshine_connected() else "NOT CONNECTED")
	elif _inspect_kind == "conveyor":
		title_t = "CLEATED CUD CONVEYOR BELT"
		sub_t = "Straight-Line Pipeline Link"
		desc_t = "Transports pressed cud cakes in a straight line between yard stations. Must be fed from the Silo Hopper to carry items; if the output end is unconnected, cakes tumble off the end!"
		var convs: Array = Game.get_field_conveyors()
		var c_from: String = "Open Ground"
		var c_to: String = "Open End (Drops Items)"
		if _inspect_index >= 0 and _inspect_index < convs.size():
			var cd: Dictionary = convs[_inspect_index]
			if str(cd.get("from_station", "")) != "":
				c_from = str(cd["from_station"]).to_upper()
			if str(cd.get("to_station", "")) != "":
				c_to = str(cd["to_station"]).to_upper()
		stats_t = "Input Source: %s   ->   Output Target: %s" % [c_from, c_to]
		can_move = true
		can_dismantle = true
	elif _inspect_kind == "power_line":
		title_t = "OVERHEAD HYDRO POWER LINE"
		sub_t = "Copper Pole-to-Pole Transmission"
		desc_t = "Carries hydro-electricity from the Waterwheel to yard machines. Press [C][C] to string more."
		var pls: Array = Game.get_field_power_lines()
		var p_from: String = "Open Pole"
		var p_to: String = "Open Pole"
		if _inspect_index >= 0 and _inspect_index < pls.size():
			var pd: Dictionary = pls[_inspect_index]
			if str(pd.get("from_station", "")) != "":
				p_from = str(pd["from_station"]).to_upper()
			if str(pd.get("to_station", "")) != "":
				p_to = str(pd["to_station"]).to_upper()
		flow_t = "%s ==[POWER]==> %s" % [p_from, p_to]
		stats_t = "From: %s  |  To: %s" % [p_from, p_to]
		can_dismantle = true
	elif _inspect_kind == "contraption":
		can_move = true
		can_dismantle = true
		if _inspect_station == "trampoline":
			title_t = "SPRING-LOADED GOAT TRAMPOLINE"
			sub_t = "Pasture Contraption"
			desc_t = "Any goat that wanders onto this bouncy brass-and-canvas pad gets launched through the air straight toward the nearest feeding trough!"
			stats_t = "Active Trampolines: %d / %d Owned  |  Effect: Bounces Goats to Trough" % [_trampoline_nodes.size(), Game.trampolines_owned]
		else:
			title_t = "SPINNING AUTO-PETTER SCRATCHING POST"
			sub_t = "Pasture Contraption"
			desc_t = "Continuously spins soft bristle brushes that automatically pet every goat within range, giving them a 2x Munch & Walk Speed boost!"
			stats_t = "Active Posts: %d / %d Owned  |  Aura Radius: 135 px (Auto-Pets Goats)" % [_scratch_post_nodes.size(), Game.scratch_posts_owned]
	elif _inspect_kind == "truck":
		title_t = "1930s FARM DELIVERY LORRY & FLATBED"
		sub_t = "Stage 5 Market Hauler (Lv.%d)  ·  Climbable Flatbed & Cab" % [m.truck_level() + 1]
		desc_t = "Automatically loads finished cud bales from the Loading Dock onto its timber flatbed (or connect a Conveyor Belt with [C]), then drives around Market Pass Hill to sell your harvest! Press [L] to force-load & dispatch immediately."
		var trk_contract_txt: String = ""
		if not m.active_contract.is_empty():
			trk_contract_txt = "  |  %s: %d/%d (+$%s)" % [str(m.active_contract.get("title", "Contract")), int(m.active_contract.get("progress", 0)), int(m.active_contract.get("target", 3)), UiStyle.format_number(float(m.active_contract.get("reward", 75.0)))]
		stats_t = "Loaded Cargo: %d / %d Bales  |  Speed: %.2fx%s" % [m.truck_bales.size(), m.truck_capacity(), Game.stat("truck_speed"), trk_contract_txt]
		var u_t: UpgradeData = m._station_upgrade("truck")
		if u_t != null and not Game.is_maxed(u_t):
			upg_txt = "[U] %s ($%s)" % [u_t.title, UiStyle.format_number(Game.cost_of(u_t))]
			can_upg = Game.can_buy(u_t)
	elif _inspect_kind == "barn":
		title_t = "RED FARM BARN & BLUEPRINT HALL"
		sub_t = "Farm Headquarters  ·  Climbable Hayloft & Roof"
		desc_t = "Houses the giant Blarf Pipeline Blueprint Board on the back wall (showing the full processing chain and newly unlocked ★ tech) and the Tool Workbench along the right wall. Climb the exterior hay bales or interior ladder to reach the roof!"
		stats_t = "Walk inside to inspect the Master Pipeline Blueprint or upgrade your Farmer Tools!"
	elif _inspect_kind == "workbench":
		title_t = "BARN TOOL WORKBENCH"
		sub_t = "Farmer Gadget & Sickle Upgrade Bench"
		desc_t = "Equipped with a spinning whetstone grinder, blacksmith anvil, and pegboard tool rack. Press [E] or Click to hone your Crescent Sickle, Brass Cud Vacuum, and Golden Espresso Sprinkler!"
		stats_t = "Sickle Lv.%d/5  |  Vacuum Lv.%d/5  |  Espresso Sprinkler Lv.%d/5" % [Game.gadget_level("sickle"), Game.gadget_level("vacuum"), Game.gadget_level("espresso")]
	elif _inspect_kind == "truck_sign":
		title_t = "HIGHWAY TRUCK TELEMETRY SIGN"
		sub_t = "Roadside Dispatch Board (Lv.%d / 3)" % Game.truck_sign_level
		desc_t = "Tracks live market delivery status and cargo load right at the highway entrance. Upgrade the sign to unlock live return ETA, cargo valuation, and lifetime dispatch ledger totals!"
		var st_name: String = "AT DOCK"
		if m.truck_state == CudMill.TruckState.DRIVING_OUT:
			st_name = "EN ROUTE TO MARKET"
		elif m.truck_state == CudMill.TruckState.AT_MARKET:
			st_name = "UNLOADING AT MARKET"
		elif m.truck_state == CudMill.TruckState.RETURNING:
			st_name = "RETURNING TO FARM"
		stats_t = "Status: %s  |  Current Load: %d / %d Bales" % [st_name, m.truck_bales.size(), m.truck_capacity()]
		if Game.truck_sign_level >= 2:
			stats_t += "  |  ETA: %.0fs" % ceilf(m.truck_eta_seconds())
		if Game.truck_sign_level >= 3:
			stats_t += "  |  Trips: %d  |  Revenue: $%s" % [Game.total_truck_loads, UiStyle.format_number(Game.total_truck_revenue)]
		if Game.truck_sign_level < 3:
			var next_feat: String = "ETA & Cargo Value" if Game.truck_sign_level == 1 else "Total Trips & Lifetime Revenue"
			upg_txt = "[U] Upgrade Lv.%d (%s) - $%s" % [Game.truck_sign_level + 1, next_feat, UiStyle.format_number(Game.truck_sign_upgrade_cost())]
			can_upg = Game.can_upgrade_truck_sign()

	if _inspect_cnc_box != null and is_instance_valid(_inspect_cnc_box):
		var show_cnc: bool = (_inspect_kind == "machine" and _inspect_station != "")
		_inspect_cnc_box.visible = show_cnc
		if show_cnc:
			var cnc_info: Dictionary = m.get_station_cnc_status(_inspect_station)
			var st_col: String = str(cnc_info.get("state", "green"))
			var st_reason: String = str(cnc_info.get("reason", "Running smoothly"))
			var c_dot := Color(0.24, 0.92, 0.42)
			var c_txt := Color(0.78, 0.98, 0.84)
			var st_word: String = "GREEN (OPTIMAL)"
			if st_col == "red":
				c_dot = Color(0.96, 0.24, 0.22)
				c_txt = Color(1.0, 0.78, 0.76)
				st_word = "RED (STOPPED)"
			elif st_col == "yellow":
				c_dot = Color(0.98, 0.80, 0.20)
				c_txt = Color(1.0, 0.92, 0.68)
				st_word = "YELLOW (WARNING)"
			if _inspect_cnc_dot != null:
				var dot_sb_cur: StyleBox = _inspect_cnc_dot.get_theme_stylebox("panel")
				if dot_sb_cur is StyleBoxFlat:
					(dot_sb_cur as StyleBoxFlat).bg_color = c_dot
				else:
					_inspect_cnc_dot.self_modulate = c_dot
			if _inspect_cnc_lbl != null:
				_inspect_cnc_lbl.text = "%s: %s" % [st_word, st_reason]
				_inspect_cnc_lbl.add_theme_color_override("font_color", c_txt)
			var mast_lights: Node = _inspect_cnc_box.find_child("MastLights", true, false)
			if mast_lights != null:
				var bulb_map := {
					"RedBulb": Color(0.96, 0.22, 0.20) if st_col == "red" else Color(0.24, 0.10, 0.10),
					"YelBulb": Color(0.98, 0.80, 0.18) if st_col == "yellow" else Color(0.26, 0.22, 0.08),
					"GrnBulb": Color(0.24, 0.94, 0.44) if st_col == "green" else Color(0.10, 0.22, 0.12),
				}
				for b_n: String in bulb_map.keys():
					var b_p: Panel = mast_lights.get_node_or_null(b_n) as Panel
					if b_p != null:
						var b_sb: StyleBox = b_p.get_theme_stylebox("panel")
						if b_sb is StyleBoxFlat:
							(b_sb as StyleBoxFlat).bg_color = bulb_map[b_n]

	var flow_box: Control = _inspect_panel.find_child("FlowBox", true, false) as Control
	var flow_lbl: Label = _inspect_panel.find_child("FlowLbl", true, false) as Label
	if flow_box != null and flow_lbl != null:
		flow_box.visible = (flow_t != "")
		flow_lbl.text = flow_t
	var meter_bar: ProgressBar = _inspect_panel.find_child("MeterBar", true, false) as ProgressBar
	if meter_bar != null:
		meter_bar.visible = (meter_pct >= 0.0)
		if meter_bar.visible:
			meter_bar.value = meter_pct
			var m_fill: StyleBox = meter_bar.get_theme_stylebox("fill")
			if m_fill is StyleBoxFlat:
				(m_fill as StyleBoxFlat).bg_color = meter_col

	if _inspect_kind == "machine" and _inspect_station != "waterwheel" and _inspect_station != "moonshine":
		if m.is_station_grid_boosted(_inspect_station):
			stats_t += "  |  Hydro Grid: +25% OVERDRIVE"

	_inspect_title_lbl.text = title_t
	_inspect_sub_lbl.text = sub_t
	_inspect_desc_lbl.text = desc_t
	_inspect_stats_lbl.text = stats_t
	if _inspect_upgrade_btn != null:
		_inspect_upgrade_btn.visible = (upg_txt != "")
		if upg_txt != "":
			_inspect_upgrade_btn.text = upg_txt
			_inspect_upgrade_btn.disabled = not can_upg
			_inspect_upgrade_btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if can_upg else Color(0.68, 0.68, 0.68, 0.85)
	_inspect_move_btn.visible = can_move
	_inspect_dismantle_btn.visible = can_dismantle


func _toggle_carry_or_yeet_goat() -> void:
	if _placing_machine_id != "" or _placing_trough != null:
		_finish_placing_machine()
		return
	if _carried_goat != null and is_instance_valid(_carried_goat):
		var g: Goat = _carried_goat
		_carried_goat = null
		var cam_fwd: Vector3 = -_camera.global_transform.basis.z
		var land_3d: Vector3 = farmer_pos + Vector3(cam_fwd.x, 0.0, cam_fwd.z).normalized() * 9.5
		if _aim_kind == "goat" and is_instance_valid(_aim_goat):
			land_3d = to_3d(_aim_goat.global_position, 0.0)
		elif _aim_kind == "grass":
			land_3d = _aim_world_pos
		var fsize_m: Vector2 = main.field.field_size() * PX_TO_M
		land_3d.x = clampf(land_3d.x, 1.0, fsize_m.x - 1.0)
		land_3d.z = clampf(land_3d.z, 1.0, fsize_m.y - 1.0)
		_thrown_goats.append({
			"goat": g,
			"from": _camera.global_position + cam_fwd * 1.1,
			"to": land_3d,
			"t": 0.0,
			"dur": 0.62,
		})
		Sfx.play("whistle", -8.0, 0.14)
		Sfx.play_bleat(true, 1.0)
		return

	if _aim_kind == "goat" and is_instance_valid(_aim_goat):
		_carried_goat = _aim_goat
		_carried_goat.being_carried = true
		Sfx.play("pet", -8.0, 0.12)
		Sfx.play_bleat(true, 0.5)


func _update_carried_and_thrown_goats(delta: float) -> void:
	if _carried_goat != null:
		if not is_instance_valid(_carried_goat):
			_carried_goat = null
		else:
			_carried_goat.global_position = to_2d(farmer_pos)
	var i: int = _thrown_goats.size() - 1
	while i >= 0:
		var tg: Dictionary = _thrown_goats[i]
		var g: Goat = tg["goat"]
		if not is_instance_valid(g):
			_thrown_goats.remove_at(i)
			i -= 1
			continue
		tg["t"] = float(tg["t"]) + delta / float(tg["dur"])
		var u: float = clampf(float(tg["t"]), 0.0, 1.0)
		var p3: Vector3 = (tg["from"] as Vector3).lerp(tg["to"] as Vector3, u)
		g.global_position = to_2d(p3)
		if u >= 1.0:
			g.being_carried = false
			var from_trampoline: bool = bool(tg.get("from_trampoline", false))
			# Check if this thrown goat landed near another goat of the same evo_tier to FUSE them!
			var merged: bool = false
			if not from_trampoline and g.evo_tier < Goat.EVO_TIERS.size() - 1:
				for other: Goat in main.herd:
					if is_instance_valid(other) and other != g and not other.being_carried and other.evo_tier == g.evo_tier:
						if other.global_position.distance_to(g.global_position) < 62.0:
							var survivor: Goat = main.merge_goats(other, g)
							if is_instance_valid(survivor) and main.mill != null:
								spawn_barf_arc_3d(p3 + Vector3(0.0, 0.8, 0.0), p3 + Vector3(0.0, 2.6, 0.0))
							merged = true
							break
			if not merged and is_instance_valid(g):
				if not from_trampoline:
					g.pet()
				g._pick_new_target()
			_thrown_goats.remove_at(i)
		i -= 1


func _reap_grass_at(hit_3d: Vector3) -> void:
	var eq_gadget: String = Game.equipped_gadget
	_reap_cooldown = 0.15 if eq_gadget != "sickle" else Game.sickle_cooldown()
	_tool_swing = 1.0
	if eq_gadget == "sickle":
		Sfx.play("place", -14.0, 0.22)
	var max_reach: float = 16.5 if eq_gadget != "sickle" else 11.5
	var effective_3d: Vector3 = hit_3d
	if effective_3d.distance_to(_camera.global_position) > max_reach:
		var fwd_dir := Vector3(-sin(farmer_yaw), 0.0, -cos(farmer_yaw))
		effective_3d = farmer_pos + fwd_dir * 3.6
	var p2d: Vector2 = to_2d(effective_3d)

	# [3] Golden Espresso Sprinkler Can: regrows meadow grass into Golden Clover + boosts nearby goats!
	if eq_gadget == "espresso":
		var esp_lv: int = Game.gadget_level("espresso")
		var esp_rad: int = 4 + esp_lv
		Sfx.play("unlock", -16.0, 0.18)
		var cell_idx_e: int = main.field.cell_at(p2d)
		if cell_idx_e >= 0:
			var cx_e: int = cell_idx_e % main.field.cols
			var cy_e: int = cell_idx_e / main.field.cols
			for dy in range(-esp_rad, esp_rad + 1):
				for dx in range(-esp_rad, esp_rad + 1):
					if dx * dx + dy * dy > esp_rad * esp_rad + 1:
						continue
					var nx: int = cx_e + dx
					var ny: int = cy_e + dy
					if nx >= 0 and ny >= 0 and nx < main.field.cols and ny < main.field.rows:
						var ni: int = ny * main.field.cols + nx
						if main.field.blocked[ni] == Field.OPEN:
							main.field.grass[ni] = main.field.grass_height
							main.field.dense[ni] = maxi(int(main.field.dense[ni]), 2)
							if _grass_mmi != null:
								_grass_mmi.multimesh.set_instance_custom_data(ni, _grass_custom_for_cell(main.field, ni))
		for g: Goat in main.herd:
			if is_instance_valid(g) and g.global_position.distance_to(p2d) < 105.0 + float(esp_lv) * 20.0:
				g.pet()
		spawn_barf_arc_3d(_camera.global_position + (-_camera.global_transform.basis.z) * 0.9, hit_3d + Vector3(0.0, 0.2, 0.0))
		return

	# [2] Brass Cud Vacuum & Leaf-Blower: vacuums a wide swath of grass & trough slop straight into the Silo Hopper!
	if eq_gadget == "vacuum":
		var vac_lv: int = Game.gadget_level("vacuum")
		var vac_rad: float = 48.0 + float(vac_lv - 1) * 11.0
		var vac_mult: float = 1.25 + float(vac_lv - 1) * 0.35
		if main.mill != null:
			main.mill._advance_pipeline(0.18 + float(vac_lv) * 0.04)
		if main.field.global_rect().has_point(p2d) and main.field.density_at(p2d, vac_rad, true) >= 0.16:
			var vac_eaten: Vector2 = main.field.eat(p2d, vac_rad, 9.0 + float(vac_lv), true, vac_mult)
			if vac_eaten.x > 0.12:
				Sfx.play("munch", -13.0, 0.18)
				_refresh_grass_patch_around(p2d, 5 + vac_lv)
				if main.mill != null:
					var hop_3d: Vector3 = to_3d(main.mill.global_position + main.mill._hopper_pos(), 3.4)
					main.mill.hopper_slop = minf(main.mill.hopper_capacity(), main.mill.hopper_slop + vac_eaten.x * 0.14)
					main.mill.hopper_value += vac_eaten.y * Game.stat("cud_per_grass") * vac_mult
					spawn_barf_arc_3d(hit_3d + Vector3(0.0, 0.4, 0.0), hop_3d)
		for tr: Trough in main.troughs:
			if is_instance_valid(tr) and not tr.ghost and tr.slop > 0.2 and main.mill != null:
				main.mill.force_pump_trough(tr)
		return

	# [1] Farmer's Crescent Sickle (upgradable Lv. 1 -> Lv. 5 at the Barn Tool Workbench!)
	var s_lv: int = Game.gadget_level("sickle")
	if hit_3d.distance_to(_camera.global_position) <= max_reach and _harvest_special_patch_near(p2d, 58.0 + float(s_lv) * 6.0, true):
		_spawn_cut_grass_burst_3d(effective_3d + Vector3(0.0, 0.45, 0.0), 8 + s_lv * 2)
		return
	var rock: Obstacle = main.field.rock_near(p2d, 44.0 + float(s_lv) * 4.0)
	var rock_dmg: int = maxi(int(Game.stat("headbutt")), 1 if s_lv >= 3 else 0)
	if rock != null and rock_dmg > 0:
		main.field.hit_rock(rock, rock_dmg)
		Sfx.play("smash", -6.0, 0.1)
		return
	if s_lv >= 5:
		for g_near: Goat in main.herd:
			if is_instance_valid(g_near) and g_near.global_position.distance_to(p2d) < 90.0:
				g_near.pet()
	# Only reap grass when swinging on actual visible uncut grass inside the pasture (never on bare dirt or empty ground!)
	if hit_3d.distance_to(_camera.global_position) > max_reach or not main.field.global_rect().has_point(p2d):
		return
	var s_rad: float = Game.sickle_radius()
	var s_mult: float = Game.sickle_value_mult()
	if main.field.density_at(p2d, s_rad, Game.sickle_cuts_weeds()) < 0.16:
		return
	var eaten: Vector2 = main.field.eat(p2d, s_rad, 6.5 + float(s_lv) * 1.5, Game.sickle_cuts_weeds(), s_mult)
	if eaten.x > 0.10:
		_spawn_cut_grass_burst_3d(effective_3d + Vector3(0.0, 0.45, 0.0), 5 + s_lv * 2)
		Sfx.play("munch", -11.0, 0.15)
		_refresh_grass_patch_around(p2d, 3 + s_lv)
		# Credit reaped grass to the nearest trough without launching a goat blarf blob arc!
		if not main.troughs.is_empty():
			var best_tr: Trough = main.troughs[0]
			var best_d: float = INF
			for tr: Trough in main.troughs:
				if is_instance_valid(tr) and not tr.ghost:
					var d: float = tr.global_position.distance_to(p2d)
					if d < best_d:
						best_d = d
						best_tr = tr
			if is_instance_valid(best_tr):
				best_tr.add_slop(eaten.x * 0.08 * s_mult, eaten.y * Game.stat("cud_per_grass") * s_mult, false)


func _spawn_cut_grass_burst_3d(origin_3d: Vector3, count: int) -> void:
	for i in count:
		var blade := _make_box(Vector3(0.045, 0.34, 0.02), _mat(Color(0.46, 0.72, 0.34), 0.6))
		blade.position = origin_3d + Vector3(randf_range(-0.45, 0.45), randf_range(0.0, 0.25), randf_range(-0.45, 0.45))
		blade.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		_root_3d.add_child(blade)
		_cut_grass_clippings.append({
			"node": blade,
			"vel": Vector3(randf_range(-2.6, 2.6), randf_range(2.2, 4.4), randf_range(-2.6, 2.6)),
			"t": 0.0,
		})


func _update_cut_grass_clippings(delta: float) -> void:
	var idx: int = _cut_grass_clippings.size() - 1
	while idx >= 0:
		var item: Dictionary = _cut_grass_clippings[idx]
		item["t"] = float(item["t"]) + delta
		var t: float = float(item["t"])
		var b_node: MeshInstance3D = item["node"]
		if not is_instance_valid(b_node) or t > 0.55:
			if is_instance_valid(b_node):
				b_node.queue_free()
			_cut_grass_clippings.remove_at(idx)
		else:
			var v: Vector3 = item["vel"]
			v.y -= 12.0 * delta
			item["vel"] = v
			b_node.position += v * delta
			b_node.rotation.x += delta * 9.0
			b_node.rotation.z += delta * 7.0
			b_node.scale = Vector3.ONE * (1.0 - t / 0.55)
		idx -= 1


func _refresh_grass_patch_around(p2d: Vector2, rad_cells: int) -> void:
	var cell_idx: int = main.field.cell_at(p2d)
	if cell_idx >= 0 and _grass_mmi != null:
		var cx: int = cell_idx % main.field.cols
		var cy: int = cell_idx / main.field.cols
		for dy in range(-rad_cells, rad_cells + 1):
			for dx in range(-rad_cells, rad_cells + 1):
				var nx: int = cx + dx
				var ny: int = cy + dy
				if nx >= 0 and ny >= 0 and nx < main.field.cols and ny < main.field.rows:
					var ni: int = ny * main.field.cols + nx
					_grass_mmi.multimesh.set_instance_custom_data(ni, _grass_custom_for_cell(main.field, ni))


func spawn_floating_text_3d(txt: String, pos_3d: Vector3, col: Color = Color(0.76, 0.98, 0.48), dur: float = 1.15, px_size: float = 0.0085) -> void:
	if _floating_texts_3d.size() >= 14:
		return
	var lbl := _make_label_3d(txt)
	lbl.pixel_size = px_size
	lbl.no_depth_test = true
	lbl.modulate = col
	lbl.outline_modulate = Color(0.14, 0.22, 0.10, 0.96)
	lbl.position = pos_3d + Vector3(randf_range(-0.20, 0.20), 0.35, randf_range(-0.20, 0.20))
	_root_3d.add_child(lbl)
	_floating_texts_3d.append({
		"node": lbl,
		"vel": Vector3(randf_range(-0.18, 0.18), 0.72 if dur > 2.0 else 1.45, randf_range(-0.18, 0.18)),
		"t": 0.0,
		"dur": dur,
		"base_col": col,
	})


func _update_floating_texts_3d(delta: float) -> void:
	var idx: int = _floating_texts_3d.size() - 1
	while idx >= 0:
		var item: Dictionary = _floating_texts_3d[idx]
		item["t"] = float(item["t"]) + delta
		var t: float = float(item["t"])
		var dur: float = float(item["dur"])
		var lbl: Label3D = item["node"]
		if not is_instance_valid(lbl) or t >= dur:
			if is_instance_valid(lbl):
				lbl.queue_free()
			_floating_texts_3d.remove_at(idx)
		else:
			lbl.position += (item["vel"] as Vector3) * delta
			var u: float = clampf(t / dur, 0.0, 1.0)
			var alpha: float = 1.0 - pow(u, 1.8)
			var c: Color = item["base_col"]
			lbl.modulate = Color(c.r, c.g, c.b, alpha)
			lbl.outline_modulate = Color(0.14, 0.22, 0.10, alpha * 0.96)
		idx -= 1


func get_goat_barf_origin_3d(g: Goat) -> Vector3:
	if g == null or not is_instance_valid(g):
		return Vector3.ZERO
	var cam_right := Vector3(cos(farmer_yaw), 0.0, -sin(farmer_yaw))
	var hop_m: float = g._jump * PX_TO_M
	if is_instance_valid(g._barf_trough) and (g.is_on_trough_apron(g._barf_trough) or g.global_position.distance_to(g._barf_trough.global_position) < 64.0):
		hop_m = maxf(hop_m, 0.28)
	if _goat_nodes.has(g):
		var d: Dictionary = _goat_nodes[g]
		var g_root: Node3D = d["root"]
		var rig: Node3D = d["rig"]
		var head_pivot: Node3D = d["head_pivot"]
		var p_sz: float = float(d["p_sz"])
		var evo_scale: float = g.evo_stat("scale") * GOAT_3D_SCALE
		g_root.position = to_3d(g.global_position, hop_m)
		rig.rotation.y = atan2(-cam_right.z, cam_right.x)
		var desired_face: float = float(d.get("screen_face", 1.0))
		if is_instance_valid(g._barf_trough):
			var to_tr_3d: Vector3 = to_3d(g._barf_trough.global_position, 0.0) - g_root.position
			var tr_vx: float = to_tr_3d.dot(cam_right)
			if absf(tr_vx) > 0.01:
				desired_face = 1.0 if tr_vx >= 0.0 else -1.0
		d["screen_face"] = desired_face
		d["turn_3d"] = desired_face
		var flip_sign: float = -1.0 if desired_face < 0.0 else 1.0
		rig.scale = Vector3(flip_sign * evo_scale, evo_scale, evo_scale)
		rig.rotation.z = -g._visual.rotation * flip_sign
		var gag_y: float = -0.022 if g.state == Goat.State.BARF else 0.0
		head_pivot.position = Vector3(g._head.position.x * p_sz, -g._head.position.y * p_sz + gag_y, 0.014)
		head_pivot.rotation.z = -g._head.rotation
		head_pivot.scale = Vector3(g._head.scale.x, g._head.scale.y, 1.0)
		if d.has("mouth_marker") and is_instance_valid(d["mouth_marker"]):
			return (d["mouth_marker"] as Node3D).global_position
	var fallback_sign: float = 1.0
	if is_instance_valid(g._barf_trough):
		var to_tr: Vector3 = to_3d(g._barf_trough.global_position, 0.0) - to_3d(g.global_position, 0.0)
		fallback_sign = 1.0 if to_tr.dot(cam_right) >= 0.0 else -1.0
	var evo_s: float = g.evo_stat("scale") * GOAT_3D_SCALE
	return to_3d(g.global_position, hop_m + 0.34 * evo_s) + cam_right * (0.42 * fallback_sign * evo_s)


func spawn_barf_arc_3d(from_3d: Vector3, to_3d_pos: Vector3, intensity: float = 1.0, burst_splash: bool = true, goat: Goat = null) -> void:
	var count: int = (9 if intensity >= 0.75 else 6) if burst_splash else 3
	var cam_right := Vector3(cos(farmer_yaw), 0.0, -sin(farmer_yaw))
	var stream_dir: Vector3 = (to_3d_pos - from_3d).normalized()
	for k in count:
		var is_primary: bool = (k < 3)
		var blob := _make_raw_cud_blob_3d()
		var s_mult: float = randf_range(0.40, 0.56) * clampf(0.84 + intensity * 0.30, 0.84, 1.14) if is_primary else randf_range(0.22, 0.34)
		# Start compact at the open mouth (0.24x) and swell into thick visceral chunks as it drops into the trough.
		blob.scale = Vector3.ONE * (s_mult * 0.24)
		_root_3d.add_child(blob)
		var mouth_spread: float = 0.012 if is_primary else 0.022
		var target_spread: float = 0.12 if is_primary else 0.22
		var start_offset: Vector3 = cam_right * randf_range(-mouth_spread, mouth_spread) + Vector3(0.0, randf_range(-0.014, 0.014), 0.0)
		_flying_3d_blobs.append({
			"node": blob,
			"goat": goat,
			"start_offset": start_offset,
			"from": from_3d + start_offset,
			"to": to_3d_pos + Vector3(randf_range(-target_spread, target_spread), 0.0, randf_range(-target_spread, target_spread)),
			"t": -float(k) * (0.036 if burst_splash else 0.048),
			"speed": randf_range(2.30, 3.10),
			"arc_h": randf_range(0.04, 0.10),
			"base_s": s_mult,
			"primary": is_primary and burst_splash and k == 0,
		})
	# Visceral mouth splatter spray burst & mild nearby camera jolt on main barf launch
	if burst_splash:
		var dist_f: float = from_3d.distance_to(farmer_pos)
		if dist_f < 9.0:
			_cam_jolt = maxf(_cam_jolt, (1.0 - dist_f / 9.0) * (0.14 + 0.16 * intensity))
		if _barf_splashes_3d.size() < 56:
			var spray_mat_a: ShaderMaterial = _mat(Color(0.56, 0.96, 0.22), 0.20, 0.62)
			var spray_mat_b: ShaderMaterial = _mat(Color(0.32, 0.56, 0.14), 0.24, 0.55)
			for s_i in 8:
				var drop := _make_sphere(randf_range(0.030, 0.056), spray_mat_a if s_i % 2 == 0 else spray_mat_b)
				drop.position = from_3d + stream_dir * 0.02
				_root_3d.add_child(drop)
				var v_dir: Vector3 = (stream_dir * 1.48 + cam_right * randf_range(-0.20, 0.20) + Vector3(0.0, randf_range(-0.16, 0.12), 0.0)).normalized()
				_barf_splashes_3d.append({
					"node": drop,
					"vel": v_dir * randf_range(1.15, 2.45),
					"t": 0.0,
					"dur": randf_range(0.22, 0.36),
					"is_ring": false,
					"base_s": 1.0,
				})


func _spawn_trough_splash_3d(impact_pos: Vector3, intensity: float = 1.0) -> void:
	# Trigger physical jiggle recoil on the impacted 3D trough
	for tr: Trough in _trough_nodes.keys():
		if not is_instance_valid(tr):
			continue
		var info: Dictionary = _trough_nodes[tr]
		var r_n: Node3D = info["root"]
		if is_instance_valid(r_n) and r_n.position.distance_to(Vector3(impact_pos.x, 0.0, impact_pos.z)) < 3.6:
			info["jiggle"] = clampf(float(info.get("jiggle", 0.0)) + 0.45 * intensity, 0.0, 0.85)
	if _barf_splashes_3d.size() >= 42:
		return
	# 1. Expanding deep-olive splash ring on the trough fluid surface (at y = 0.28m)
	var ring := _make_cyl(0.15, 0.18, 0.03, _mat(Color(0.30, 0.44, 0.16), 0.25, 0.50))
	ring.position = Vector3(impact_pos.x, maxf(0.26, impact_pos.y), impact_pos.z)
	_root_3d.add_child(ring)
	_barf_splashes_3d.append({
		"node": ring,
		"vel": Vector3.ZERO,
		"t": 0.0,
		"dur": 0.36,
		"is_ring": true,
		"base_s": 0.85 + 0.22 * intensity,
	})
	# 2. Compact dark olive-green cud splash droplets kicking up out of the trough fluid
	var drop_mat: ShaderMaterial = _mat(Color(0.24, 0.36, 0.13), 0.30, 0.44)
	for d_i in 4:
		var ang: float = float(d_i) / 4.0 * TAU + randf_range(-0.3, 0.3)
		var spd_h: float = randf_range(0.45, 1.15)
		var drop := _make_sphere(randf_range(0.030, 0.052), drop_mat)
		drop.position = Vector3(impact_pos.x, maxf(0.28, impact_pos.y), impact_pos.z)
		_root_3d.add_child(drop)
		_barf_splashes_3d.append({
			"node": drop,
			"vel": Vector3(cos(ang) * spd_h, randf_range(1.15, 2.05), sin(ang) * spd_h),
			"t": 0.0,
			"dur": randf_range(0.26, 0.40),
			"is_ring": false,
			"base_s": 1.0,
		})


func _update_barf_splashes_3d(delta: float) -> void:
	var idx: int = _barf_splashes_3d.size() - 1
	while idx >= 0:
		var sp: Dictionary = _barf_splashes_3d[idx]
		sp["t"] = float(sp["t"]) + delta
		var t: float = float(sp["t"])
		var dur: float = float(sp["dur"])
		var node: Node3D = sp["node"]
		if not is_instance_valid(node) or t >= dur:
			if is_instance_valid(node):
				node.queue_free()
			_barf_splashes_3d.remove_at(idx)
		else:
			var u: float = clampf(t / dur, 0.0, 1.0)
			if bool(sp["is_ring"]):
				var r_s: float = lerpf(0.45, 1.45 * float(sp["base_s"]), u)
				node.scale = Vector3(r_s, maxf(0.05, 1.0 - u), r_s)
			else:
				var v: Vector3 = sp["vel"]
				v.y -= 13.5 * delta
				sp["vel"] = v
				node.position += v * delta
				var s_d: float = maxf(0.05, (1.0 - u * u) * float(sp["base_s"]))
				node.scale = Vector3(s_d * 0.88, s_d * 1.25, s_d * 0.88)
		idx -= 1


func _update_flying_3d_blobs(delta: float) -> void:
	var i: int = _flying_3d_blobs.size() - 1
	while i >= 0:
		var b: Dictionary = _flying_3d_blobs[i]
		var spd: float = float(b.get("speed", 2.2))
		b["t"] = float(b["t"]) + delta * spd
		var t: float = float(b["t"])
		var node: Node3D = b["node"]
		if not is_instance_valid(node):
			_flying_3d_blobs.remove_at(i)
			i -= 1
			continue
		if t < 0.0:
			node.visible = false
		elif t < 1.0:
			node.visible = true
			if b.has("goat") and b["goat"] != null and is_instance_valid(b["goat"]) and t < 0.55:
				var live_mouth: Vector3 = get_goat_barf_origin_3d(b["goat"] as Goat)
				var s_off: Vector3 = b.get("start_offset", Vector3.ZERO)
				b["from"] = live_mouth + s_off
			var arc_h: float = float(b.get("arc_h", 0.06))
			var base_s: float = float(b.get("base_s", 1.0))
			var pos: Vector3 = (b["from"] as Vector3).lerp(b["to"] as Vector3, t)
			pos.y += sin(t * PI) * arc_h
			node.position = pos
			node.rotation.x += delta * 7.5
			node.rotation.z += delta * 5.2
			# Keep wet cud lumps realistically proportioned to the goat's mouth and head (0.22x to 0.58x)
			var growth: float = lerpf(0.22, 0.58, pow(clampf(t, 0.0, 1.0), 0.65))
			var cur_s: float = base_s * growth
			# Dynamic liquid squash-and-stretch along the projectile arc
			var stretch: float = 1.0 + absf(cos(t * PI)) * 0.42
			var squash: float = 1.0 / sqrt(stretch)
			node.scale = Vector3(cur_s * squash, cur_s * stretch, cur_s * squash)
		else:
			if bool(b.get("primary", false)):
				_spawn_trough_splash_3d(b["to"] as Vector3, float(b.get("base_s", 1.0)))
			node.queue_free()
			_flying_3d_blobs.remove_at(i)
		i -= 1


# --- Syncing 3D Grass, Goats, Troughs & Cud Mill Machinery ---------------------------

func _sync_grass_slice() -> void:
	if _grass_mmi == null or main == null or main.field == null:
		return
	var field: Field = main.field
	var total: int = field.cols * field.rows
	var batch: int = 700
	for k in batch:
		_grass_sync_cursor = (_grass_sync_cursor + 1) % total
		_grass_mmi.multimesh.set_instance_custom_data(_grass_sync_cursor, _grass_custom_for_cell(field, _grass_sync_cursor))


func _sync_obstacles_3d() -> void:
	var field: Field = main.field
	for obs: Obstacle in _obstacle_nodes.keys():
		if not is_instance_valid(obs) or not (obs in field.obstacles):
			var n: Node3D = _obstacle_nodes[obs]
			if is_instance_valid(n):
				n.queue_free()
			_obstacle_nodes.erase(obs)
	for obs: Obstacle in field.obstacles:
		if not is_instance_valid(obs):
			continue
		if not _obstacle_nodes.has(obs):
			var node: Node3D
			var r_m: float = obs.radius * PX_TO_M
			if obs.kind == "rock":
				node = _make_sphere(r_m, _mat(Color(0.56, 0.54, 0.50), 0.9))
				node.scale = Vector3(1.15, 0.75, 1.05)
			elif obs.kind == "tree":
				node = _build_ghibli_tree_3d(r_m * 1.15, true)
			else:
				node = _build_ghibli_bush_3d(r_m * 1.15)
			node.position = to_3d(obs.global_position, 0.0)
			_env_root.add_child(node)
			_obstacle_nodes[obs] = node


func _sync_troughs_And_pipes_3d(_delta: float) -> void:
	# Rebuild 3D fence whenever active trough positions or count change so there is NEVER a fence in front of a trough!
	if main != null and main.field != null:
		var sig_parts: PackedStringArray = PackedStringArray()
		for tr_check: Trough in main.troughs:
			if is_instance_valid(tr_check) and not tr_check.ghost:
				sig_parts.append("%d:%d" % [int(roundf(tr_check.global_position.x * 0.25)), int(roundf(tr_check.global_position.y * 0.25))])
		var cur_sig: String = ",".join(sig_parts)
		if cur_sig != _last_fence_sig:
			_last_fence_sig = cur_sig
			_build_fence_3d(main.field)

	for tr: Trough in _trough_nodes.keys():
		if not is_instance_valid(tr) or not (tr in main.troughs):
			var d: Dictionary = _trough_nodes[tr]
			if is_instance_valid(d["root"]):
				(d["root"] as Node3D).queue_free()
			if d.has("pipe") and is_instance_valid(d["pipe"]):
				(d["pipe"] as Node3D).queue_free()
			if d.has("pulse") and is_instance_valid(d["pulse"]):
				(d["pulse"] as Node3D).queue_free()
			_trough_nodes.erase(tr)

	var lv: int = Game.level_of("deeper_troughs")
	var t_scale: float = 1.0 + minf(float(lv), 5.0) * 0.08
	for tr: Trough in main.troughs:
		if not is_instance_valid(tr):
			continue
		if tr.ghost:
			if _trough_nodes.has(tr):
				var g_info: Dictionary = _trough_nodes[tr]
				(g_info["root"] as Node3D).visible = false
				(g_info["pipe"] as Node3D).visible = false
				(g_info["pulse"] as Node3D).visible = false
			continue
		if not _trough_nodes.has(tr):
			var t_root := Node3D.new()
			_mill_root.add_child(t_root)
			var stone_m: ShaderMaterial = _mat(Color(0.68, 0.63, 0.54), 0.90)
			var stone_dark_m: ShaderMaterial = _mat(Color(0.50, 0.46, 0.40), 0.92)
			var wood_plank_m: ShaderMaterial = _mat(Color(0.62, 0.44, 0.27), 0.85)
			var galv_bright: ShaderMaterial = _mat(Color(0.86, 0.90, 0.94), 0.22, 0.48)
			var galv_mid: ShaderMaterial = _mat(Color(0.70, 0.76, 0.82), 0.28, 0.40)
			var galv_dark: ShaderMaterial = _mat(Color(0.42, 0.47, 0.52), 0.38, 0.30)
			var pit_dark: ShaderMaterial = _mat(Color(0.18, 0.21, 0.24), 0.70, 0.15)

			# 1. Terraced Cobblestone & Oak BLARFING STANDING APRON on the pasture side (local +Z faces into the pasture!)
			#    Goats walk all the way onto this raised apron (z = +0.72m to +2.68m, y = 0.22m) before blarfing downwards into the trough!
			var apron_step := _make_box(Vector3(5.24, 0.11, 2.24), stone_dark_m)
			apron_step.position = Vector3(0.0, 0.055, 1.72)
			t_root.add_child(apron_step)
			var stand_base := _make_box(Vector3(5.04, 0.20, 1.94), stone_m)
			stand_base.position = Vector3(0.0, 0.10, 1.66)
			t_root.add_child(stand_base)
			var stand_border := _make_box(Vector3(5.16, 0.14, 2.04), stone_dark_m)
			stand_border.position = Vector3(0.0, 0.07, 1.66)
			t_root.add_child(stand_border)
			for p_i in 6:
				var px_x: float = -2.05 + float(p_i) * 0.82
				var plank := _make_box(Vector3(0.72, 0.045, 1.68), wood_plank_m)
				plank.position = Vector3(px_x, 0.21, 1.64)
				t_root.add_child(plank)
			# Brushed silver toe-rail curb along the standing apron edge right in front of the deep trough basin
			var toe_rail := _make_cyl(0.06, 0.06, 4.86, galv_bright)
			toe_rail.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			toe_rail.position = Vector3(0.0, 0.25, 0.78)
			t_root.add_child(toe_rail)
			for boll_x: float in [-2.42, 2.42]:
				var bollard := _make_cyl(0.14, 0.17, 0.34, stone_dark_m)
				bollard.position = Vector3(boll_x, 0.24, 2.48)
				t_root.add_child(bollard)
				# Carved timber hitching post & brass tether ring flanking the trough apron
				var h_post := _make_box(Vector3(0.18, 0.56, 0.18), wood_plank_m)
				h_post.position = Vector3(boll_x, 0.52, 2.48)
				t_root.add_child(h_post)
				var h_cap := _make_sphere(0.11, _mat(Color(0.84, 0.68, 0.28), 0.30, 0.50))
				h_cap.position = Vector3(boll_x, 0.84, 2.48)
				t_root.add_child(h_cap)
				var h_ring := _make_cyl(0.085, 0.085, 0.035, _mat(Color(0.84, 0.68, 0.28), 0.30, 0.50))
				h_ring.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				h_ring.position = Vector3(boll_x, 0.62, 2.36)
				t_root.add_child(h_ring)

			# 2. Deep Hollow Skewed Oak & Brass-Riveted Trough Basin (50/50 A+D)
			var stone_curb := ArtKit3D.make_skewed_box(Vector3(5.24, 0.14, 1.90), Vector2(0.04, 0.0), 0.94, stone_dark_m)
			stone_curb.position = Vector3(0.0, 0.07, 0.0)
			t_root.add_child(stone_curb)
			var drain_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([Vector3(0.0, 0.24, -0.78), Vector3(0.0, 0.16, -1.28), Vector3(0.45, 0.08, -1.65)]), 0.13, _mat(Color(0.76, 0.46, 0.28), 0.28), 12, 10)
			t_root.add_child(drain_pipe)
			# 2. Finalized Asset Zoo Trough Mesh (replaces primitive basin walls while keeping animated fluid + apron)
			var zoo_trough := _build_zoo_trough_prop()
			t_root.add_child(zoo_trough)

			# Galvanized drain coupler & spinning red drain handwheel at one end
			var manifold := _make_cyl(0.12, 0.12, 0.24, galv_dark)
			manifold.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			manifold.position = Vector3(2.44, 0.24, 0.0)
			t_root.add_child(manifold)
			var m_valve := Node3D.new()
			m_valve.position = Vector3(2.58, 0.24, 0.0)
			t_root.add_child(m_valve)
			var mv_cyl := _make_cyl(0.15, 0.15, 0.05, _mat(Color(0.78, 0.24, 0.20), 0.45))
			mv_cyl.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			m_valve.add_child(mv_cyl)
			var mv_spoke := _make_box(Vector3(0.04, 0.26, 0.05), galv_bright)
			m_valve.add_child(mv_spoke)

			# 3. Multi-Layer Animated Fluid Blarf System inside the hollow galvanized basin:
			#    Deep liquid body + 6 undulating wave segments + 5 swirling foam curd islands + 8 rising/popping bubbles!
			var cud := Node3D.new()
			t_root.add_child(cud)
			var cud_base_mat: ShaderMaterial = _mat(Color(0.16, 0.26, 0.11), 0.26, 0.46)
			var cud_wave_mat: ShaderMaterial = _mat(Color(0.22, 0.34, 0.14), 0.22, 0.52)
			var cud_foam_mat: ShaderMaterial = _mat(Color(0.32, 0.46, 0.20), 0.20, 0.55)
			var cud_bub_mat: ShaderMaterial = _mat(Color(0.38, 0.54, 0.24), 0.16, 0.62)
			var cud_base := _make_box(Vector3(4.32, 0.24, 1.26), cud_base_mat)
			cud.add_child(cud_base)
			var cud_waves: Array = []
			for w_i in 6:
				var w_seg := _make_box(Vector3(0.76, 0.10, 1.22), cud_wave_mat)
				w_seg.position = Vector3(-1.75 + float(w_i) * 0.70, 0.12, 0.0)
				cud.add_child(w_seg)
				cud_waves.append(w_seg)
			var cud_curds: Array = []
			for c_i in 5:
				var curd := _make_cyl(0.24, 0.28, 0.045, cud_foam_mat)
				curd.position = Vector3(-1.55 + float(c_i) * 0.78, 0.16, 0.0)
				cud.add_child(curd)
				cud_curds.append(curd)
			var cud_bubbles: Array = []
			for b_i in 8:
				var bub := _make_sphere(0.065, cud_bub_mat)
				cud.add_child(bub)
				cud_bubbles.append(bub)

			var tank_l := Node3D.new()
			t_root.add_child(tank_l)
			var tank_r := Node3D.new()
			t_root.add_child(tank_r)
			var dome := Node3D.new()
			t_root.add_child(dome)
			var lbl := _make_label_3d("TROUGH")
			lbl.position = Vector3(0.0, 1.15, 0.0)
			lbl.visible = false
			t_root.add_child(lbl)
			var pipe_beam := _make_box(Vector3(1.0, 0.28, 0.28), _mat(Color(0.36, 0.50, 0.39), 0.55))
			pipe_beam.visible = false
			_pipe_root.add_child(pipe_beam)
			var pipe_pulse := _make_raw_cud_blob_3d()
			pipe_pulse.visible = false
			_pipe_root.add_child(pipe_pulse)
			_trough_nodes[tr] = {
				"root": t_root, "cud": cud, "cud_base": cud_base,
				"cud_waves": cud_waves, "cud_curds": cud_curds, "cud_bubbles": cud_bubbles,
				"tank_l": tank_l, "tank_r": tank_r, "dome": dome, "label": lbl,
				"pipe": pipe_beam, "pulse": pipe_pulse, "valve": m_valve, "manifold": manifold,
			}
		var info: Dictionary = _trough_nodes[tr]
		var r_node: Node3D = info["root"]
		r_node.visible = true
		r_node.position = to_3d(tr.global_position, 0.0)
		var jiggle: float = maxf(0.0, float(info.get("jiggle", 0.0)) - _delta * 3.4)
		info["jiggle"] = jiggle
		var anim_t: float = Time.get_ticks_msec() * 0.001
		var jig_wave: float = sin(anim_t * 36.0) * jiggle
		var inward_2d: Vector2 = -tr.normal
		var base_yaw: float = atan2(inward_2d.x, inward_2d.y) if inward_2d.length_squared() > 0.01 else (PI * 0.5 if tr.vertical else 0.0)
		# Keep the trough basin and standing apron completely stationary (only the liquid blarf inside ripples!)
		r_node.rotation = Vector3(0.0, base_yaw, 0.0)
		r_node.scale = Vector3(t_scale, 1.0, t_scale)
		if info.has("valve") and is_instance_valid(info["valve"]):
			(info["valve"] as Node3D).rotation.x += _delta * 3.2
		var fill: float = clampf(tr.slop / maxf(1.0, tr.capacity()), 0.0, 1.0)
		var cud_node: Node3D = info["cud"]
		cud_node.visible = fill > 0.01 or jiggle > 0.05
		if cud_node.visible:
			var slosh_z: float = sin(anim_t * 2.8) * 0.032 + jig_wave * 0.09
			var slosh_x: float = cos(anim_t * 2.3) * 0.028 + jig_wave * 0.06
			var surf_y: float = lerpf(0.22, 0.52, fill) + absf(jig_wave) * 0.03
			var c_base: Node3D = info["cud_base"]
			c_base.scale.y = maxf(0.18, fill * 1.45)
			c_base.position.y = surf_y * 0.52
			c_base.rotation = Vector3(slosh_x, 0.0, slosh_z)
			var w_arr: Array = info["cud_waves"]
			for w_i in w_arr.size():
				var w_n: Node3D = w_arr[w_i]
				var w_phase: float = anim_t * 4.2 + float(w_i) * 1.05
				var w_bob: float = sin(w_phase) * (0.022 + jiggle * 0.045)
				w_n.position.y = surf_y + w_bob
				w_n.position.z = cos(w_phase * 0.8) * 0.04
				w_n.rotation = Vector3(cos(w_phase) * 0.08, 0.0, sin(w_phase) * 0.09)
				w_n.scale = Vector3(1.0 + sin(w_phase) * 0.08, 1.0 + cos(w_phase) * 0.22, 1.0 - sin(w_phase) * 0.05)
			var c_arr: Array = info["cud_curds"]
			for c_i in c_arr.size():
				var c_n: Node3D = c_arr[c_i]
				var c_ang: float = anim_t * (1.8 + float(c_i) * 0.25) + float(c_i) * 1.4
				var c_x: float = -1.55 + float(c_i) * 0.78 + sin(c_ang) * 0.18
				var c_z: float = cos(c_ang * 1.15) * 0.34
				c_n.position = Vector3(c_x, surf_y + 0.045 + sin(c_ang * 2.0) * 0.015, c_z)
				c_n.rotation.y = c_ang * 0.6
				var c_s: float = 0.85 + 0.25 * sin(c_ang * 1.7)
				c_n.scale = Vector3(c_s, 1.0, c_s * 0.82)
			var b_arr: Array = info["cud_bubbles"]
			for b_i in b_arr.size():
				var b_n: Node3D = b_arr[b_i]
				var b_u: float = fposmod(anim_t * (0.75 + float(b_i) * 0.14) + float(b_i) * 0.29, 1.0)
				var bx: float = -1.75 + float(b_i) * 0.50 + sin(anim_t * 1.5 + float(b_i)) * 0.12
				var bz: float = sin(float(b_i) * 2.3 + anim_t * 0.9) * 0.42
				b_n.position = Vector3(bx, surf_y + 0.02 + b_u * 0.08, bz)
				var b_scale: float = sin(b_u * PI) * (0.75 + 0.45 * fill)
				b_n.scale = Vector3.ONE * maxf(0.05, b_scale)
		var tr_lbl: Label3D = info["label"]
		tr_lbl.visible = false

		# Hide legacy automatic trough-to-hopper pipe beam; only player-placed conveyor belts are shown
		(info["pipe"] as Node3D).visible = false
		(info["pulse"] as Node3D).visible = false


func _sync_mill_and_barn_3d(delta: float) -> void:
	if main.mill == null:
		return
	var m: CudMill = main.mill
	_dock_bell_ring_timer = maxf(0.0, _dock_bell_ring_timer - delta)
	_mailbox_cooldown = maxf(0.0, _mailbox_cooldown - delta)
	if not _mailbox_group.is_empty() and _mailbox_group.has("flag") and is_instance_valid(_mailbox_group["flag"]):
		var mb_flag: Node3D = _mailbox_group["flag"]
		var target_rx: float = 0.0 if _mailbox_cooldown <= 0.0 else 78.0
		mb_flag.rotation_degrees.x = move_toward(mb_flag.rotation_degrees.x, target_rx, delta * 240.0)

	var anim_t: float = Time.get_ticks_msec() * 0.001
	var pipeline_has_product: bool = m.has_pipeline_product_flowing()

	# 1. Barn position, spinning rooftop weathervane, spinning whetstone grinder & wide-open double barn doors
	if main.barn != null and _barn_group.has("root"):
		var barn_root_n: Node3D = _barn_group["root"]
		barn_root_n.position = to_3d(main.barn.global_position, 0.0)
		barn_root_n.scale = Vector3.ONE
		if _barn_group.has("vane") and is_instance_valid(_barn_group["vane"]):
			(_barn_group["vane"] as Node3D).rotation.y = sin(anim_t * 0.9) * 0.55 + 0.35
		if _barn_group.has("grinder") and is_instance_valid(_barn_group["grinder"]):
			(_barn_group["grinder"] as Node3D).rotation.x += delta * 5.2
		if _barn_group.has("doors"):
			var b_doors: Array = _barn_group["doors"]
			if b_doors.size() >= 2:
				(b_doors[0] as Node3D).position.x = move_toward((b_doors[0] as Node3D).position.x, -3.68, delta * 3.5)
				(b_doors[1] as Node3D).position.x = move_toward((b_doors[1] as Node3D).position.x, 3.68, delta * 3.5)
		var barn_lbl: Label3D = _barn_group["label"]
		barn_lbl.visible = false
		_sync_zoo_tiers({"zoo_tiers": _barn_group.get("barn_tiers", {})}, Game.workbench_level)
		_sync_zoo_tiers({"zoo_tiers": _barn_group.get("wb_tiers", {})}, Game.workbench_level)
		_rebuild_barn_blueprint_chain()
		_hayloft_gramophone_timer = maxf(0.0, _hayloft_gramophone_timer - delta)
		var ms_fed_now: bool = m.is_moonshine_still_fed() and pipeline_has_product
		if ms_fed_now:
			_hayloft_gramophone_timer = maxf(_hayloft_gramophone_timer, 2.5)
		var shine_on: bool = _hayloft_gramophone_timer > 0.0
		if _barn_group.has("chest_lid") and is_instance_valid(_barn_group["chest_lid"]):
			var lid_target_x: float = -66.0 if Game.hayloft_secret_claimed else -14.0
			var c_lid: Node3D = _barn_group["chest_lid"]
			c_lid.rotation_degrees.x = move_toward(c_lid.rotation_degrees.x, lid_target_x, delta * 95.0)
		if _barn_group.has("idol_halo") and is_instance_valid(_barn_group["idol_halo"]):
			var g_needle: Node3D = _barn_group["idol_halo"]
			g_needle.rotation.z = sin(anim_t * (6.5 if shine_on else 2.2)) * (0.95 if shine_on else 0.35) - 0.35
		if _barn_group.has("gram_platter") and is_instance_valid(_barn_group["gram_platter"]):
			var c_coil: Node3D = _barn_group["gram_platter"]
			c_coil.rotation.y += delta * (2.6 if shine_on else 0.9)
		if _barn_group.has("gram_horn") and is_instance_valid(_barn_group["gram_horn"]):
			var jug_n: Node3D = _barn_group["gram_horn"]
			var j_pulse: float = 1.0 + sin(anim_t * (8.0 if shine_on else 3.2)) * (0.045 if shine_on else 0.015)
			jug_n.scale = Vector3(j_pulse, 1.0, j_pulse)
		if _barn_group.has("hayloft_notes"):
			var h_notes: Array = _barn_group["hayloft_notes"]
			for hn_i in h_notes.size():
				var hn_n: Node3D = h_notes[hn_i]
				if is_instance_valid(hn_n):
					var hn_u: float = fposmod(anim_t * (0.85 if shine_on else 0.42) + float(hn_i) * 0.33, 1.0)
					var hn_ang: float = anim_t * 2.0 + float(hn_i) * 2.1
					hn_n.position = Vector3(1.08 + cos(hn_ang) * (0.08 + hn_u * 0.16), 0.95 + hn_u * 0.95, -0.12 + sin(hn_ang) * (0.08 + hn_u * 0.16))
					var hn_s: float = sin(hn_u * PI) * (1.25 if shine_on else 0.85)
					hn_n.scale = Vector3.ONE * maxf(0.05, hn_s)
		if _barn_group.has("secret_lbl") and is_instance_valid(_barn_group["secret_lbl"]):
			(_barn_group["secret_lbl"] as Label3D).visible = false

	# 1.5. Waterfall & Spinning Hydro Waterwheel Powerhouse (Lv.1 -> Lv.6 upgradeable hydro-power generator!)
	if _waterwheel_group.has("root") and is_instance_valid(_waterwheel_group["root"]):
		var ww_root: Node3D = _waterwheel_group["root"]
		ww_root.visible = Game.is_building_placed("waterwheel")
		if ww_root.visible:
			var ww_lv: int = Game.waterwheel_level
			var ww_eff: float = Game.mill_power_efficiency()
			var ww_boost: float = m.get_station_boost_mult("waterwheel")
			var ww_cnc_state: String = str(m.get_station_cnc_status("waterwheel").get("state", "green"))
			ww_root.position = to_3d(m.global_position + m._waterwheel_pos(), 0.0)
			ww_root.scale = Vector3.ONE * _machine_upgrade_scale_3d(m, "waterwheel")
			var spin_spd: float = (1.6 + float(ww_lv) * 0.42) * clampf(ww_eff, 0.45, 1.35) * ww_boost
			if _waterwheel_group.has("wheel") and is_instance_valid(_waterwheel_group["wheel"]):
				(_waterwheel_group["wheel"] as Node3D).rotation.z += delta * spin_spd
			if _waterwheel_group.has("wheel2") and is_instance_valid(_waterwheel_group["wheel2"]):
				(_waterwheel_group["wheel2"] as Node3D).rotation.z += delta * spin_spd * 1.15
			if _waterwheel_group.has("dynamo_rotor") and is_instance_valid(_waterwheel_group["dynamo_rotor"]):
				(_waterwheel_group["dynamo_rotor"] as Node3D).rotation.x += delta * spin_spd * 2.8
			if _waterwheel_group.has("water_falls"):
				var wf_arr: Array = _waterwheel_group["water_falls"]
				for wf_i in wf_arr.size():
					var wf_d: Dictionary = wf_arr[wf_i]
					var wf_n: Node3D = wf_d["node"]
					if is_instance_valid(wf_n):
						var pulse_w: float = 1.0 + sin(anim_t * (8.5 + float(wf_i) * 2.1) + float(wf_i)) * 0.08
						wf_n.scale = Vector3(pulse_w, 1.0, 1.0 / pulse_w)
						wf_n.position.y = float(wf_d["base_y"]) - fposmod(anim_t * 1.8 + float(wf_i) * 0.25, 0.35)
			if _waterwheel_group.has("foam_rings"):
				var fr_arr: Array = _waterwheel_group["foam_rings"]
				for fr_i in fr_arr.size():
					var fr_n: Node3D = fr_arr[fr_i]
					if is_instance_valid(fr_n):
						var r_u: float = fposmod(anim_t * 0.85 + float(fr_i) * 0.33, 1.0)
						var r_scale: float = lerpf(0.55, 1.45, r_u)
						fr_n.scale = Vector3(r_scale, 1.0, r_scale)
			(_waterwheel_group["lv2"] as Node3D).visible = ww_lv >= 2
			(_waterwheel_group["lv3"] as Node3D).visible = ww_lv >= 3
			(_waterwheel_group["lv4"] as Node3D).visible = ww_lv >= 4
			(_waterwheel_group["lv5"] as Node3D).visible = ww_lv >= 5
			var ww_supply: float = Game.waterwheel_power_supply()
			var ww_max_kw: float = float(Game.waterwheel_tier_info(ww_lv).get("supply_kw", 16.0)) * (1.25 if Game.weather_rain_active else 1.0)
			var tot_supply: float = Game.total_power_supply()
			var tot_demand: float = Game.mill_power_demand()
			var load_ratio: float = clampf(tot_demand / maxf(1.0, tot_supply), 0.0, 1.25)
			if _waterwheel_group.has("gen_needle") and is_instance_valid(_waterwheel_group["gen_needle"]):
				(_waterwheel_group["gen_needle"] as Node3D).rotation.z = lerpf(1.9, -1.9, clampf(ww_supply / 210.0, 0.0, 1.0))
			if _waterwheel_group.has("out_needle") and is_instance_valid(_waterwheel_group["out_needle"]):
				(_waterwheel_group["out_needle"] as Node3D).rotation.z = lerpf(1.9, -1.9, clampf(load_ratio, 0.0, 1.0))
			if _waterwheel_group.has("load_bar_fill") and is_instance_valid(_waterwheel_group["load_bar_fill"]):
				var lb_n: Node3D = _waterwheel_group["load_bar_fill"]
				var lb_frac: float = clampf(load_ratio, 0.02, 1.0)
				lb_n.scale.x = lb_frac
				lb_n.position.x = -0.95 * (1.0 - lb_frac)
				if _waterwheel_group.has("load_bar_mat"):
					var lb_m: ShaderMaterial = _waterwheel_group["load_bar_mat"]
					var bar_col := Color(0.28, 0.88, 0.42) if load_ratio <= 0.75 else (Color(0.95, 0.72, 0.22) if load_ratio <= 1.0 else Color(0.94, 0.24, 0.20))
					lb_m.set_shader_parameter("albedo_col", bar_col)
			if _waterwheel_group.has("power_lbl") and is_instance_valid(_waterwheel_group["power_lbl"]):
				var p_lbl: Label3D = _waterwheel_group["power_lbl"]
				p_lbl.visible = true
				p_lbl.text = "LOAD %d / %d kW  (MAX %d)" % [roundi(tot_demand), roundi(tot_supply), roundi(ww_max_kw)]
				p_lbl.modulate = Color(0.86, 0.98, 0.88) if tot_supply >= tot_demand else Color(1.0, 0.48, 0.42)
			_sync_zoo_tiers(_waterwheel_group, ww_lv)
			_update_cnc_status_mast_3d(_waterwheel_group.get("cnc_mast", {}), ww_cnc_state, ww_boost > 1.0, anim_t)

	# 2. Silo Hopper (Alive: spinning sluice handwheel, churning cud, bobbing float ball & breathing silo drum!)
	var h_lv: int = m.hopper_level()
	var h_scale: float = _machine_upgrade_scale_3d(m, "hopper")
	var h_root: Node3D = _hopper_group["root"]
	h_root.visible = Game.is_building_placed("hopper")
	var h_rattle := Vector3.ZERO
	if m.hopper_bottlenecked:
		h_rattle = Vector3(sin(anim_t * 36.0) * 0.045, absf(cos(anim_t * 32.0)) * 0.03, cos(anim_t * 38.0) * 0.045)
	h_root.position = to_3d(m.global_position + m._hopper_pos(), 0.0) + h_rattle
	h_root.scale = Vector3.ONE * h_scale
	var h_fill: float = clampf(m.hopper_slop / maxf(1.0, m.hopper_capacity()), 0.0, 1.0)
	var h_spd: float = clampf(Game.mill_power_efficiency(), 0.35, 1.35) * m.get_station_boost_mult("hopper")
	(_hopper_group["ball"] as Node3D).position.y = 4.6 + h_fill * 1.2 + sin(anim_t * 3.4) * 0.16
	if _hopper_group.has("wheel") and is_instance_valid(_hopper_group["wheel"]):
		(_hopper_group["wheel"] as Node3D).rotation.z -= delta * 2.8 * h_spd
	if _hopper_group.has("cud") and is_instance_valid(_hopper_group["cud"]):
		(_hopper_group["cud"] as Node3D).rotation.y += delta * 1.5 * h_spd
		(_hopper_group["cud"] as Node3D).position.y = 3.42 + sin(anim_t * 2.8) * 0.08
	if _hopper_group.has("vat") and is_instance_valid(_hopper_group["vat"]):
		var h_pulse: float = sin(anim_t * (9.5 if m.hopper_bottlenecked else 4.4)) * (0.042 if m.hopper_bottlenecked else 0.022)
		(_hopper_group["vat"] as Node3D).scale = Vector3(1.0 + h_pulse, 1.0 - h_pulse * 0.7, 1.0 + h_pulse)
	if _hopper_group.has("elbow") and is_instance_valid(_hopper_group["elbow"]):
		(_hopper_group["elbow"] as Node3D).position.y = 5.45 + sin(anim_t * 5.2) * 0.05
	if _hopper_group.has("agitator") and is_instance_valid(_hopper_group["agitator"]):
		(_hopper_group["agitator"] as Node3D).rotation.y += delta * 3.8 * h_spd
	if _hopper_group.has("rollers"):
		var mr_arr: Array = _hopper_group["rollers"]
		for r_i in mr_arr.size():
			var r_n: Node3D = mr_arr[r_i]
			if is_instance_valid(r_n):
				r_n.rotation.z += delta * 4.5 * h_spd * (-1.0 if r_i == 0 else 1.0)
	var hop_u: float = fposmod(anim_t * 0.65, 1.0)
	if _hopper_group.has("cutter") and is_instance_valid(_hopper_group["cutter"]):
		var cutter_drop: float = sin(clampf((hop_u - 0.62) / 0.22, 0.0, 1.0) * PI) * 0.42
		(_hopper_group["cutter"] as Node3D).position.y = 1.38 - cutter_drop
	if _hopper_group.has("extrude") and is_instance_valid(_hopper_group["extrude"]):
		(_hopper_group["extrude"] as Node3D).position = Vector3(lerpf(1.45, 2.55, hop_u), lerpf(0.92, 0.66, hop_u), 0.0)
	(_hopper_group["lv1"] as Node3D).visible = h_lv >= 1
	(_hopper_group["lv2"] as Node3D).visible = h_lv >= 2
	(_hopper_group["lv3"] as Node3D).visible = h_lv >= 3
	var hop_lbl: Label3D = _hopper_group["label"]
	hop_lbl.visible = false
	_sync_zoo_tiers(_hopper_group, h_lv)
	_update_cnc_status_mast_3d(_hopper_group.get("cnc_mast", {}), str(m.get_station_cnc_status("hopper").get("state", "green")), m.get_station_boost_mult("hopper") > 1.0, anim_t)

	# 2.5. Placeable Yard Processing Machines (Scrubber, Fermenter, Wax Sealer - all continuously animated!)
	var extra_machines: Array = [
		["scrubber", _scrubber_group, m._scrubber_pos()],
		["fermenter", _fermenter_group, m._fermenter_pos()],
		["sealer", _sealer_group, m._sealer_pos()],
		["bale_hopper", _bale_hopper_group, m._bale_hopper_pos()],
	]
	for em: Array in extra_machines:
		var em_id: String = em[0]
		var em_grp: Dictionary = em[1]
		var em_pos2d: Vector2 = em[2]
		var em_root: Node3D = em_grp["root"]
		em_root.visible = Game.is_building_placed(em_id)
		if em_root.visible:
			em_root.position = to_3d(m.global_position + em_pos2d, 0.0)
			var base_em_s: float = _machine_upgrade_scale_3d(m, em_id)
			var em_boost: bool = m.get_station_boost_mult(em_id) > 1.0
			var em_spd: float = (1.5 if em_boost else 1.0) * clampf(Game.mill_power_efficiency(), 0.40, 1.25)
			var is_em_processing: bool = m.is_station_wired(em_id) and pipeline_has_product
			var em_sq: float = sin(anim_t * 11.0 + float(em_id.length())) * 0.032 if is_em_processing else 0.0
			em_root.scale = Vector3(base_em_s * (1.0 + em_sq), base_em_s * (1.0 - em_sq * 0.75), base_em_s * (1.0 + em_sq))
			(em_grp["rotor"] as Node3D).rotation.y += delta * (6.2 if is_em_processing else 2.6) * em_spd
			_sync_zoo_tiers(em_grp, Game.yard_machine_level(em_id))
			_update_cnc_status_mast_3d(em_grp.get("cnc_mast", {}), str(m.get_station_cnc_status(em_id).get("state", "green")), em_boost, anim_t)
			var anim_d: Dictionary = em_grp.get("anim", {})
			if em_id == "scrubber":
				if anim_d.has("valve") and is_instance_valid(anim_d["valve"]):
					(anim_d["valve"] as Node3D).rotation.z -= delta * 2.6
				if anim_d.has("vat") and is_instance_valid(anim_d["vat"]):
					var s_slosh: float = sin(anim_t * 5.2) * 0.024
					(anim_d["vat"] as Node3D).scale = Vector3(1.0 + s_slosh, 1.0 - s_slosh * 0.6, 1.0 + s_slosh)
				if anim_d.has("glass") and is_instance_valid(anim_d["glass"]):
					(anim_d["glass"] as Node3D).rotation.z += delta * 1.9
				if anim_d.has("brushes"):
					var br_arr: Array = anim_d["brushes"]
					for b_idx in br_arr.size():
						var br_n: Node3D = br_arr[b_idx]
						if is_instance_valid(br_n):
							br_n.rotation.z += delta * (-5.2 if b_idx == 0 else 5.2)
				if anim_d.has("sprays"):
					var sp_arr: Array = anim_d["sprays"]
					for s_idx in sp_arr.size():
						var sp_j_n: Node3D = sp_arr[s_idx]
						if is_instance_valid(sp_j_n):
							var sp_u: float = fposmod(anim_t * 2.4 + float(s_idx) * 0.19, 1.0)
							sp_j_n.position.y = lerpf(2.85, 2.08, sp_u)
							sp_j_n.scale.y = 0.7 + 0.5 * sin(sp_u * PI)
				if anim_d.has("suds"):
					var sd_arr: Array = anim_d["suds"]
					for sd_idx in sd_arr.size():
						var sd_n: Node3D = sd_arr[sd_idx]
						if is_instance_valid(sd_n):
							sd_n.scale = Vector3.ONE * (0.75 + 0.35 * sin(anim_t * 4.5 + float(sd_idx) * 1.2))
				var wash_u: float = fposmod(anim_t * 0.68, 1.0)
				if anim_d.has("wash_raw") and is_instance_valid(anim_d["wash_raw"]):
					var wr_n: Node3D = anim_d["wash_raw"]
					wr_n.visible = (wash_u < 0.54)
					wr_n.position = Vector3(lerpf(-1.55, 0.05, clampf(wash_u / 0.54, 0.0, 1.0)), 2.04, 0.0)
				if anim_d.has("wash_clean") and is_instance_valid(anim_d["wash_clean"]):
					var wc_n: Node3D = anim_d["wash_clean"]
					wc_n.visible = (wash_u >= 0.46)
					wc_n.position = Vector3(lerpf(-0.05, 1.65, clampf((wash_u - 0.46) / 0.54, 0.0, 1.0)), 2.00, 0.0)
			elif em_id == "fermenter":
				if anim_d.has("dome") and is_instance_valid(anim_d["dome"]):
					var f_bub: float = sin(anim_t * 4.8) * 0.035
					(anim_d["dome"] as Node3D).scale = Vector3(1.0 + f_bub, 0.96 - f_bub * 0.4, 1.0 + f_bub)
				if anim_d.has("tun") and is_instance_valid(anim_d["tun"]):
					var t_bub: float = cos(anim_t * 4.8) * 0.018
					(anim_d["tun"] as Node3D).scale = Vector3(1.0 + t_bub, 1.0, 1.0 + t_bub)
				if anim_d.has("funnel") and is_instance_valid(anim_d["funnel"]):
					var fn_n: Node3D = anim_d["funnel"]
					fn_n.position = Vector3(-1.32, 3.18, 0.0)
					fn_n.rotation.z = -maxf(0.0, sin(anim_t * 2.4)) * 0.55
				if anim_d.has("bubbles"):
					var ab_arr: Array = anim_d["bubbles"]
					for ab_i in ab_arr.size():
						var ab_n: Node3D = ab_arr[ab_i]
						if is_instance_valid(ab_n):
							var ab_u: float = fposmod(anim_t * (0.72 + float(ab_i) * 0.11) + float(ab_i) * 0.24, 1.0)
							var ab_a: float = float(ab_i) * 1.3 + anim_t * 1.4
							ab_n.position = Vector3(cos(ab_a) * 0.75, lerpf(2.76, 3.55, ab_u), sin(ab_a) * 0.75)
							ab_n.scale = Vector3.ONE * maxf(0.1, sin(ab_u * PI))
				if anim_d.has("brew_item") and is_instance_valid(anim_d["brew_item"]):
					var bi_n: Node3D = anim_d["brew_item"]
					var bi_a: float = anim_t * 2.2
					bi_n.position = Vector3(cos(bi_a) * 0.58, 2.78 + sin(anim_t * 3.4) * 0.08, sin(bi_a) * 0.58)
					bi_n.rotation.y = -bi_a
			elif em_id == "sealer":
				var pack_u: float = fposmod(anim_t * 0.72, 1.0)
				if anim_d.has("raw_in") and is_instance_valid(anim_d["raw_in"]):
					var ri_n: Node3D = anim_d["raw_in"]
					ri_n.visible = (pack_u < 0.34)
					ri_n.position = Vector3(lerpf(-1.65, 0.0, clampf(pack_u / 0.34, 0.0, 1.0)), 1.62, 0.0)
				if anim_d.has("flaps"):
					var fold_amt: float = sin(clampf((pack_u - 0.18) / 0.32, 0.0, 1.0) * PI)
					for fl_d: Dictionary in anim_d["flaps"]:
						var f_piv: Node3D = fl_d["piv"]
						var f_axis: Vector3 = fl_d["axis"]
						if is_instance_valid(f_piv):
							f_piv.rotation = -f_axis * (fold_amt * 1.48)
				if anim_d.has("twine_ring") and is_instance_valid(anim_d["twine_ring"]):
					var tr_spd: float = 14.0 if (pack_u >= 0.38 and pack_u <= 0.62) else 3.2
					(anim_d["twine_ring"] as Node3D).rotation.x += delta * tr_spd
				if anim_d.has("ram") and is_instance_valid(anim_d["ram"]):
					var drop_t: float = sin(clampf((pack_u - 0.54) / 0.20, 0.0, 1.0) * PI)
					(anim_d["ram"] as Node3D).position.y = 2.58 - drop_t * 0.68
				if anim_d.has("parcel") and is_instance_valid(anim_d["parcel"]):
					var wp_n: Node3D = anim_d["parcel"]
					wp_n.visible = (pack_u >= 0.28)
					var slide_u: float = clampf((pack_u - 0.70) / 0.28, 0.0, 1.0)
					wp_n.position = Vector3(lerpf(0.0, 1.72, slide_u), 1.62, 0.0)
				if anim_d.has("twine_wrap") and is_instance_valid(anim_d["twine_wrap"]):
					(anim_d["twine_wrap"] as Node3D).visible = (pack_u >= 0.46)
				if anim_d.has("wax_seal") and is_instance_valid(anim_d["wax_seal"]):
					(anim_d["wax_seal"] as Node3D).visible = (pack_u >= 0.62)
				if anim_d.has("ejector") and is_instance_valid(anim_d["ejector"]):
					var ej_s: float = sin(clampf((pack_u - 0.68) / 0.24, 0.0, 1.0) * PI)
					(anim_d["ejector"] as Node3D).position.x = lerpf(-0.78, -0.12, ej_s)
				if anim_d.has("spools"):
					for sp_n: Node3D in anim_d["spools"]:
						if is_instance_valid(sp_n):
							sp_n.rotation.y += delta * 4.2
				if anim_d.has("rollers"):
					for rl_n: Node3D in anim_d["rollers"]:
						if is_instance_valid(rl_n):
							rl_n.rotation.z -= delta * 3.6
			elif em_id == "bale_hopper":
				if anim_d.has("stored_bales"):
					var sb_arr: Array = anim_d["stored_bales"]
					var cap_h: int = maxi(1, m.bale_hopper_capacity())
					var ratio_h: float = float(m.held_bales.size()) / float(cap_h)
					var vis_cnt: int = 0 if m.held_bales.is_empty() else clampi(int(ceil(ratio_h * float(sb_arr.size()))), 1, sb_arr.size())
					for sb_k in sb_arr.size():
						var sb_node: Node3D = sb_arr[sb_k]
						if is_instance_valid(sb_node):
							sb_node.visible = (sb_k < vis_cnt)
				var lift_u: float = fposmod(anim_t * 0.52, 1.0)
				if anim_d.has("lift_fork") and is_instance_valid(anim_d["lift_fork"]):
					(anim_d["lift_fork"] as Node3D).position.y = lerpf(1.05, 3.65, clampf(lift_u * 1.35, 0.0, 1.0))
				if anim_d.has("lift_bale") and is_instance_valid(anim_d["lift_bale"]):
					(anim_d["lift_bale"] as Node3D).visible = (lift_u < 0.78)
			var em_lbl: Label3D = em_grp["label"]
			em_lbl.visible = false

	# 2.7. Starter Packing Table vs Tiered Bottling Line + Bio-Gas Generator
	var btl_lv: int = Game.yard_machine_level("bottler")
	if not _packing_table_group.is_empty() and is_instance_valid(_packing_table_group["root"]):
		var pt_n: Node3D = _packing_table_group["root"]
		pt_n.visible = (btl_lv == 0 and not Game.is_building_dismantled("packing_table"))
		if pt_n.visible:
			pt_n.position = to_3d(m.global_position + m._bottler_pos(), 0.0)
	if not _bottler_group.is_empty() and is_instance_valid(_bottler_group["root"]):
		var bg_n: Node3D = _bottler_group["root"]
		bg_n.visible = (btl_lv > 0 and not Game.is_building_dismantled("bottler"))
		if bg_n.visible:
			bg_n.position = to_3d(m.global_position + m._bottler_pos(), 0.0)
			(_bottler_group["t1"] as Node3D).visible = (btl_lv == 1)
			(_bottler_group["t2"] as Node3D).visible = (btl_lv == 2)
			(_bottler_group["t3"] as Node3D).visible = (btl_lv >= 3)
			_update_cnc_status_mast_3d(_bottler_group.get("cnc_mast", {}), str(m.get_station_cnc_status("bottler").get("state", "green")), m.get_station_boost_mult("bottler") > 1.0, anim_t)
	var gen_lv_3d: int = Game.yard_machine_level("gen")
	if not _gen_group.is_empty() and is_instance_valid(_gen_group["root"]):
		var gn_n: Node3D = _gen_group["root"]
		gn_n.visible = (gen_lv_3d > 0 and not Game.is_building_dismantled("gen"))
		if gn_n.visible:
			gn_n.position = to_3d(m.global_position + m._gen_pos(), 0.0)
			(_gen_group["t1"] as Node3D).visible = (gen_lv_3d == 1)
			(_gen_group["t2"] as Node3D).visible = (gen_lv_3d == 2)
			(_gen_group["t3"] as Node3D).visible = (gen_lv_3d >= 3)
			var gen_state: String = "green" if Game.biogas_fuel > 5.0 else "yellow"
			_update_cnc_status_mast_3d(_gen_group.get("cnc_mast", {}), gen_state, false, anim_t)

	# 3. Hand-Placed Straight-Line Auto-Stretching Conveyor Belts
	#    (Empty unless hooked up to the Silo Hopper; items fall off the end if unconnected!)
	var belt_root: Node3D = _belt_group["root"]
	var belt_lbl: Label3D = _belt_group["label"]
	belt_lbl.visible = false
	if _placing_machine_id in ["conveyor", "power_line"] and _conveyor_has_start:
		belt_root.visible = true
		var p_s_y: float = 4.45 if _conveyor_start_station == "moonshine" else (1.44 if _conveyor_start_station == "truck" else (1.08 if _conveyor_start_station == "dock" else 0.65))
		var p_e_y: float = 4.45 if _conveyor_end_station == "moonshine" else (1.44 if _conveyor_end_station == "truck" else (1.08 if _conveyor_end_station == "dock" else 0.65))
		var p_s: Vector3 = Vector3(_conveyor_start_3d.x, p_s_y, _conveyor_start_3d.z)
		var p_e: Vector3 = Vector3(_conveyor_end_3d.x, p_e_y, _conveyor_end_3d.z)
		var preview_span: float = maxf(1.4, p_s.distance_to(p_e))
		var preview_xz: float = maxf(0.5, Vector2(p_e.x - p_s.x, p_e.z - p_s.z).length())
		var preview_pitch: float = atan2(p_e.y - p_s.y, preview_xz)
		belt_root.position = (p_s + p_e) * 0.5
		belt_root.rotation = Vector3(0.0, -atan2(p_e.z - p_s.z, p_e.x - p_s.x), preview_pitch)
		(_belt_group["beam"] as Node3D).scale.x = preview_span / 14.0
		(_belt_group["track"] as Node3D).scale.x = preview_span / 14.0
		var pr_lumps: Array = _belt_group["lumps"]
		for pl_n: Node3D in pr_lumps:
			pl_n.visible = false
	else:
		belt_root.visible = false

	var flow_states: Array = m.compute_conveyor_flow_states()
	while _extra_belt_groups.size() < flow_states.size():
		_extra_belt_groups.append(_build_free_conveyor_segment_3d())
	for seg_i in _extra_belt_groups.size():
		var seg_grp: Dictionary = _extra_belt_groups[seg_i]
		var seg_root: Node3D = seg_grp["root"]
		if seg_i < flow_states.size():
			seg_root.visible = true
			var st: Dictionary = flow_states[seg_i]
			var from_2d: Vector2 = st["from_2d"]
			var to_2d_pt: Vector2 = st["to_2d"]
			var f_st_id: String = str(st.get("from_station", ""))
			var t_st_id: String = str(st.get("to_station", ""))
			var from_y: float = 4.45 if f_st_id == "moonshine" else (1.44 if f_st_id == "truck" else (1.08 if f_st_id == "dock" else 0.65))
			var to_y: float = 4.45 if t_st_id == "moonshine" else (1.44 if t_st_id == "truck" else (1.08 if t_st_id == "dock" else 0.65))
			var p_from_3d: Vector3 = to_3d(m.global_position + from_2d, from_y)
			var p_to_3d: Vector3 = to_3d(m.global_position + to_2d_pt, to_y)
			var s_span: float = maxf(1.4, p_from_3d.distance_to(p_to_3d))
			var s_span_xz: float = maxf(0.5, Vector2(p_to_3d.x - p_from_3d.x, p_to_3d.z - p_from_3d.z).length())
			var c_yaw: float = -atan2(p_to_3d.z - p_from_3d.z, p_to_3d.x - p_from_3d.x)
			var c_pitch: float = atan2(p_to_3d.y - p_from_3d.y, s_span_xz)
			seg_root.position = (p_from_3d + p_to_3d) * 0.5
			seg_root.rotation = Vector3(0.0, c_yaw, c_pitch)
			(seg_grp["beam"] as Node3D).scale.x = s_span / 14.0
			(seg_grp["track"] as Node3D).scale.x = s_span / 14.0
			if seg_grp.has("drums"):
				var drums_arr: Array = seg_grp["drums"]
				if drums_arr.size() >= 2:
					var drum_half: float = maxf(0.45, s_span * 0.5 - 0.22)
					(drums_arr[0] as Node3D).position.x = -drum_half
					(drums_arr[1] as Node3D).position.x = drum_half
			if seg_grp.has("legs"):
				var legs_arr: Array = seg_grp["legs"]
				if legs_arr.size() >= 2:
					var leg_half: float = maxf(0.40, s_span * 0.36)
					(legs_arr[0] as Node3D).position.x = -leg_half
					(legs_arr[0] as Node3D).rotation.z = -c_pitch
					(legs_arr[1] as Node3D).position.x = leg_half
					(legs_arr[1] as Node3D).rotation.z = -c_pitch

			var fed_from_hopper: bool = bool(st.get("fed_from_hopper", false))
			var has_output_target: bool = bool(st.get("has_output_target", false))
			var active_flow: bool = fed_from_hopper and pipeline_has_product
			var prod_stage: String = str(st.get("product_stage", "hopper"))

			if seg_grp.has("gear") and is_instance_valid(seg_grp["gear"]):
				(seg_grp["gear"] as Node3D).rotation.z -= delta * (4.4 if active_flow else 1.8)
			if seg_grp.has("drums"):
				for dr_n: Node3D in seg_grp["drums"]:
					if is_instance_valid(dr_n):
						dr_n.rotation.z -= delta * (4.6 if active_flow else 1.8)
			var seg_lumps: Array = seg_grp["lumps"]
			var num_visible_lumps: int = clampi(int(round(s_span / 2.2)), 2, seg_lumps.size())
			for lk in seg_lumps.size():
				var sl_n: Node3D = seg_lumps[lk]
				sl_n.visible = active_flow and (lk < num_visible_lumps)
				if sl_n.visible:
					_set_conveyor_item_stage_3d(sl_n, prod_stage)
					var u_f: float = fposmod(m._belt_phase + float(lk) / float(maxi(1, num_visible_lumps)), 1.0)
					var edge_s3d: float = clampf(minf(u_f * 7.0, (1.0 - u_f) * 7.0), 0.28, 1.0)
					sl_n.scale = Vector3.ONE * edge_s3d
					sl_n.position = Vector3(lerpf(-s_span * 0.45, s_span * 0.45, u_f), 0.42, 0.0)

			# If items are flowing on this belt and its output end is NOT connected to any building or belt,
			# drop the stage-specific cud items physically off the end of the conveyor onto the ground!
			if active_flow and not has_output_target and not m.baler_bottlenecked:
				var cur_t: float = float(_belt_drop_timers.get(seg_i, 0.0)) - delta
				if cur_t <= 0.0:
					cur_t = 0.40
					var dir_3d: Vector3 = (p_to_3d - p_from_3d).normalized()
					_spawn_falling_belt_item_3d(p_to_3d + Vector3(0.0, 0.42, 0.0), dir_3d, prod_stage)
				_belt_drop_timers[seg_i] = cur_t
			else:
				_belt_drop_timers[seg_i] = 0.12
		else:
			seg_root.visible = false

	_update_falling_belt_items_3d(delta)

	var pl_states: Array = m.get_power_line_states()
	while _power_line_groups.size() < pl_states.size():
		_power_line_groups.append(_build_power_line_segment_3d())
	for pl_i in _power_line_groups.size():
		var pl_grp: Dictionary = _power_line_groups[pl_i]
		var pl_root: Node3D = pl_grp["root"]
		if pl_i < pl_states.size():
			pl_root.visible = true
			var pls: Dictionary = pl_states[pl_i]
			var p_from_3d: Vector3 = to_3d(m.global_position + Vector2(pls["from_2d"]), 0.0)
			var p_to_3d: Vector3 = to_3d(m.global_position + Vector2(pls["to_2d"]), 0.0)
			var poles_arr: Array = pl_grp["poles"]
			(poles_arr[0] as Node3D).position = p_from_3d
			(poles_arr[1] as Node3D).position = p_to_3d
			var top_a: Vector3 = p_from_3d + Vector3(0.0, 4.00, 0.0)
			var top_b: Vector3 = p_to_3d + Vector3(0.0, 4.00, 0.0)
			var w_span: float = maxf(0.4, top_a.distance_to(top_b))
			var w_xz: float = maxf(0.2, Vector2(top_b.x - top_a.x, top_b.z - top_a.z).length())
			var w_yaw: float = -atan2(top_b.z - top_a.z, top_b.x - top_a.x)
			var w_pitch: float = atan2(top_b.y - top_a.y, w_xz)
			var wire_n: MeshInstance3D = pl_grp["wire"]
			wire_n.position = (top_a + top_b) * 0.5
			wire_n.rotation = Vector3(0.0, w_yaw, w_pitch + PI * 0.5)
			wire_n.scale = Vector3(1.0, w_span, 1.0)
			var w_mat: ShaderMaterial = pl_grp["wire_mat"]
			if bool(pls.get("energized", false)):
				var pulse_e: float = 0.5 + 0.5 * sin(anim_t * 7.5 + float(pl_i))
				w_mat.set_shader_parameter("albedo_color", Color(0.95, 0.88, 0.34).lerp(Color(0.32, 0.96, 0.88), pulse_e * 0.45))
				w_mat.set_shader_parameter("emission_strength", 0.72)
			else:
				w_mat.set_shader_parameter("albedo_color", Color(0.62, 0.38, 0.22))
				w_mat.set_shader_parameter("emission_strength", 0.05)
		else:
			pl_root.visible = false

	# 4. Steam-Press Baler (Continuously spinning 6-spoke flywheel, reciprocating hydraulic ram & chugging boiler!)
	var b_lv: int = m.baler_level()
	var b_scale: float = _machine_upgrade_scale_3d(m, "baler")
	var b_root: Node3D = _baler_group["root"]
	b_root.visible = Game.is_building_placed("baler")
	var b_rattle := Vector3.ZERO
	if m.baler_bottlenecked:
		b_rattle = Vector3(sin(anim_t * 38.0) * 0.042, absf(cos(anim_t * 34.0)) * 0.028, cos(anim_t * 40.0) * 0.042)
	b_root.position = to_3d(m.global_position + m._baler_pos(), 0.0) + b_rattle
	b_root.scale = Vector3.ONE * b_scale
	var b_boost: bool = m.get_station_boost_mult("baler") > 1.0
	var b_spd: float = (1.5 if b_boost else 1.0) * clampf(Game.mill_power_efficiency(), 0.35, 1.35)
	var bal_wheel_n: Node3D = _baler_group["wheel"]
	bal_wheel_n.rotation.z -= delta * (4.8 if m.baler_progress > 0.02 else 2.2) * b_spd
	var ram_cycle: float = m._ram_extend if m._ram_extend > 0.01 else (0.5 + 0.5 * sin(anim_t * 3.8))
	(_baler_group["ram"] as Node3D).position.y = lerpf(3.32, 1.92, ram_cycle)
	(_baler_group["cud"] as Node3D).visible = true
	var cud_prog: float = m.baler_progress if m.baler_progress > 0.02 else (0.45 + 0.25 * (1.0 - ram_cycle))
	(_baler_group["cud"] as Node3D).scale.y = maxf(0.18, cud_prog)
	if _baler_group.has("jaw_l") and is_instance_valid(_baler_group["jaw_l"]):
		(_baler_group["jaw_l"] as Node3D).position.x = lerpf(-0.82, -0.52, ram_cycle)
	if _baler_group.has("jaw_r") and is_instance_valid(_baler_group["jaw_r"]):
		(_baler_group["jaw_r"] as Node3D).position.x = lerpf(1.52, 1.22, ram_cycle)
	if _baler_group.has("eject_bale") and is_instance_valid(_baler_group["eject_bale"]):
		var ej_u: float = fposmod(anim_t * 0.60, 1.0)
		(_baler_group["eject_bale"] as Node3D).position = Vector3(lerpf(1.85, 3.15, ej_u), lerpf(1.38, 0.98, ej_u), 0.0)
	(_baler_group["lv1"] as Node3D).visible = b_lv >= 1
	(_baler_group["lv2"] as Node3D).visible = b_lv >= 2
	(_baler_group["lv3"] as Node3D).visible = b_lv >= 3
	if b_lv >= 1 and is_instance_valid(_baler_group["lv1"]):
		var b_chug: float = 1.0 + sin(anim_t * 7.2) * 0.025
		(_baler_group["lv1"] as Node3D).scale = Vector3(b_chug, 1.0 / b_chug, b_chug)
	var bal_lbl: Label3D = _baler_group["label"]
	bal_lbl.visible = false
	_sync_zoo_tiers(_baler_group, b_lv)
	_update_cnc_status_mast_3d(_baler_group.get("cnc_mast", {}), str(m.get_station_cnc_status("baler").get("state", "green")), b_boost, anim_t)

	# 5. Timber Loading Dock (Swiveling jib crane transferring a hoisted parcel bale toward the truck)
	var d_lv: int = m.dock_level()
	var d_scale: float = _machine_upgrade_scale_3d(m, "dock")
	var d_root: Node3D = _dock_group["root"]
	d_root.visible = Game.is_building_placed("dock")
	d_root.position = to_3d(m.global_position + m._dock_pos(), 0.0)
	d_root.scale = Vector3.ONE * d_scale
	_sync_zoo_tiers(_dock_group, d_lv)
	_update_cnc_status_mast_3d(_dock_group.get("cnc_mast", {}), str(m.get_station_cnc_status("dock").get("state", "green")), m.get_station_boost_mult("dock") > 1.0, anim_t)
	if _dock_group.has("bell") and is_instance_valid(_dock_group["bell"]):
		var d_bell: Node3D = _dock_group["bell"]
		if _dock_bell_ring_timer > 0.0:
			d_bell.rotation.z = sin(anim_t * 30.0) * 0.45 * (_dock_bell_ring_timer / 1.8)
		else:
			d_bell.rotation.z = move_toward(d_bell.rotation.z, 0.0, delta * 3.0)
	(_dock_group["lv1"] as Node3D).visible = true
	var crane_u: float = fposmod(anim_t * 0.42, 1.0)
	var crane_swing: float = sin(clampf(crane_u / 0.72, 0.0, 1.0) * PI)
	(_dock_group["lv1"] as Node3D).rotation.y = lerpf(-0.42, 0.56, crane_swing)
	if _dock_group.has("crane_hook") and is_instance_valid(_dock_group["crane_hook"]):
		var hook_drop: float = sin(clampf((crane_u - 0.25) / 0.30, 0.0, 1.0) * PI) * 0.48
		var hook_y: float = 0.52 - hook_drop
		(_dock_group["crane_hook"] as Node3D).position.y = hook_y
		if _dock_group.has("crane_cable") and is_instance_valid(_dock_group["crane_cable"]):
			(_dock_group["crane_cable"] as Node3D).position.y = lerpf(1.10, 0.88, hook_drop * 2.0)
			(_dock_group["crane_cable"] as Node3D).scale.y = maxf(0.45, 1.0 + hook_drop * 1.1)
	if _dock_group.has("crane_bale") and is_instance_valid(_dock_group["crane_bale"]):
		(_dock_group["crane_bale"] as Node3D).visible = (crane_u >= 0.06 and crane_u <= 0.48)
	(_dock_group["lv2"] as Node3D).visible = d_lv >= 2
	(_dock_group["lv3"] as Node3D).visible = d_lv >= 3
	if _dock_group.has("lv4_bay2") and is_instance_valid(_dock_group["lv4_bay2"]):
		(_dock_group["lv4_bay2"] as Node3D).visible = d_lv >= 4
	if _dock_group.has("lv5_bay3") and is_instance_valid(_dock_group["lv5_bay3"]):
		(_dock_group["lv5_bay3"] as Node3D).visible = d_lv >= 5
	var d_bales: Array = _dock_group["bales"]
	for k in d_bales.size():
		var db: Node3D = d_bales[k]
		if k < m.dock_bales.size():
			db.visible = true
			var col: int = k % 3
			var row: int = k / 3
			db.position = Vector3(-1.8 + float(col) * 1.8, 1.38 + float(row) * 0.76, 0.0)
		else:
			db.visible = false
	var dock_lbl: Label3D = _dock_group["label"]
	dock_lbl.visible = false

	# 6. 1930s Ghibli Farm Lorry & Single Open-Back Flatbed:
	#    Wheels stay squarely grounded on road grade (y = 0.035m), while the sprung chassis compresses with cargo!
	var t_lv: int = m.truck_level()
	var t_scale: float = 1.0 + minf(float(t_lv), 5.0) * 0.06
	var flatbed_len_s: float = 1.0 + minf(float(t_lv), 5.0) * 0.10
	var flatbed_wid_s: float = 1.0 + minf(float(t_lv), 5.0) * 0.05
	var t_root: Node3D = _truck_group["root"]
	var trk_xform: Dictionary = _truck_transform_3d(m, 0.035)
	var is_moving: bool = (m.truck_state == CudMill.TruckState.DRIVING_OUT or m.truck_state == CudMill.TruckState.RETURNING)
	var chug_bob: float = (sin(anim_t * 22.0) * 0.028) if is_moving else (sin(anim_t * 14.0) * 0.012)
	var load_drop: float = minf(0.14, float(m.truck_bales.size()) * 0.012)
	t_root.position = trk_xform["pos"] as Vector3
	t_root.rotation.y = float(trk_xform["yaw"])
	t_root.scale = Vector3.ONE * t_scale
	if _truck_group.has("body") and is_instance_valid(_truck_group["body"]):
		(_truck_group["body"] as Node3D).position.y = -load_drop + chug_bob
	if _truck_group.has("flatbed") and is_instance_valid(_truck_group["flatbed"]):
		(_truck_group["flatbed"] as Node3D).scale = Vector3(flatbed_len_s, 1.0, flatbed_wid_s)
	# Hide truck completely once it has rounded the hill and disappeared deep between the overlapping back hills
	t_root.visible = (m.truck_offset_x < 515.0)
	(_truck_group["lv1"] as Node3D).visible = false
	(_truck_group["lv2"] as Node3D).visible = false
	(_truck_group["lv4"] as Node3D).visible = false
	var use_tractor_trk: bool = (t_lv <= 1)
	var use_cart_trk: bool = (t_lv == 2)
	var use_cargo_trk: bool = (t_lv == 3)
	var use_space_trk: bool = (t_lv >= 4)
	if _truck_group.has("tractor_variant") and is_instance_valid(_truck_group["tractor_variant"]):
		(_truck_group["tractor_variant"] as Node3D).visible = use_tractor_trk
	if _truck_group.has("tractor_cart_variant") and is_instance_valid(_truck_group["tractor_cart_variant"]):
		(_truck_group["tractor_cart_variant"] as Node3D).visible = use_cart_trk
	if _truck_group.has("body") and is_instance_valid(_truck_group["body"]):
		(_truck_group["body"] as Node3D).visible = false
	if _truck_group.has("chassis") and is_instance_valid(_truck_group["chassis"]):
		(_truck_group["chassis"] as Node3D).visible = false
	if _truck_group.has("cargo_variant") and is_instance_valid(_truck_group["cargo_variant"]):
		(_truck_group["cargo_variant"] as Node3D).visible = use_cargo_trk
	if _truck_group.has("space_variant") and is_instance_valid(_truck_group["space_variant"]):
		(_truck_group["space_variant"] as Node3D).visible = use_space_trk
	for ch_t in t_root.get_children():
		if ch_t is MeshInstance3D:
			(ch_t as Node3D).visible = false
	if _truck_group.has("front_steers"):
		var f_steer_ang: float = float(trk_xform.get("steer", 0.0))
		for fs_node: Node3D in _truck_group["front_steers"]:
			if is_instance_valid(fs_node):
				fs_node.rotation.y = f_steer_ang
	if _truck_group.has("wheels"):
		var t_wheels: Array = _truck_group["wheels"]
		var w_dir: float = float(trk_xform.get("wheel_dir", -1.0))
		var w_spin: float = w_dir * m.truck_offset_x * 0.24 + (sin(anim_t * 8.0) * 0.03 if m.truck_offset_x < 1.0 else 0.0)
		for tw_node: Node3D in t_wheels:
			if is_instance_valid(tw_node):
				tw_node.rotation.z = w_spin
	if is_instance_valid(_boom_gate_arm):
		var gate_open_ang: float = 76.0 if (m.truck_offset_x > 2.0 and m.truck_offset_x < 240.0) else 0.0
		_boom_gate_arm.rotation_degrees.z = move_toward(_boom_gate_arm.rotation_degrees.z, gate_open_ang, delta * 95.0)
	var is_reversing: bool = bool(trk_xform.get("backing_up", false))
	if is_reversing:
		_truck_beep_timer -= delta
		if _truck_beep_timer <= 0.0:
			_truck_beep_timer = 0.58
			Sfx.play("tip", -12.0, 0.02)
	else:
		_truck_beep_timer = 0.08
	if _truck_group.has("tail_lamps"):
		var pulse_lamp: float = 1.0 + (0.65 * maxf(0.0, sin(anim_t * 14.0)) if is_reversing else 0.0)
		for lamp_n: Node3D in _truck_group["tail_lamps"]:
			if is_instance_valid(lamp_n):
				lamp_n.scale = Vector3.ONE * pulse_lamp
	# Continuous Visual Cargo Bed Fill inside the single open rear bed so the player can watch where they are at when filling!
	var cap_trk: float = maxf(1.0, float(m.truck_capacity()))
	var flying_prog: float = 0.0
	for fb_entry: Dictionary in m._flying_bales:
		flying_prog += clampf(float(fb_entry.get("t", 0.0)), 0.0, 1.0)
	var staged_prog: float = (float(m.dock_bales.size()) * 0.45 + m.baler_progress * 0.45 + (0.25 if not m.get_active_truck_conveyor_state().is_empty() and pipeline_has_product else 0.0)) if m.truck_state == CudMill.TruckState.AT_DOCK else 0.0
	var bed_fill_ratio: float = clampf((float(m.truck_bales.size()) + flying_prog + staged_prog) / cap_trk, 0.0, 1.0)
	if m.truck_state == CudMill.TruckState.RETURNING:
		bed_fill_ratio = 0.0
	if _truck_group.has("cargo_fill") and is_instance_valid(_truck_group["cargo_fill"]):
		var cf_node: Node3D = _truck_group["cargo_fill"]
		cf_node.visible = (bed_fill_ratio > 0.01)
		if cf_node.visible:
			cf_node.scale = Vector3(clampf(bed_fill_ratio, 0.08, 1.0), clampf(0.35 + bed_fill_ratio * 0.65, 0.35, 1.0), 1.0)
	if _truck_group.has("fill_bar") and is_instance_valid(_truck_group["fill_bar"]):
		var fb_bar: Node3D = _truck_group["fill_bar"]
		fb_bar.visible = (bed_fill_ratio > 0.01)
		if fb_bar.visible:
			fb_bar.scale = Vector3(clampf(bed_fill_ratio, 0.04, 1.0), 1.0, 1.0)
	var t_bales: Array = _truck_group["bales"]
	var total_vis_truck_bales: int = m.truck_bales.size() + m._flying_bales.size()
	for k in t_bales.size():
		var tb: Node3D = t_bales[k]
		var col_b: int = (k / 2) % 3
		var side_b: int = k % 2
		var layer_b: int = k / 6
		var slot_local := Vector3(-0.72 - float(col_b) * 1.25, 1.52 + float(layer_b) * 0.72, -0.52 + float(side_b) * 1.04)
		if k < m.truck_bales.size():
			tb.visible = true
			tb.position = slot_local
		elif k < total_vis_truck_bales:
			# Animate 3D bale sliding off the elevated Truck Conveyor Belt or hoisted from the Loading Dock into the open Truck bed!
			var fb_i: int = k - m.truck_bales.size()
			var fb_d: Dictionary = m._flying_bales[fb_i]
			var fb_u: float = clampf(float(fb_d.get("t", 0.0)), 0.0, 1.0)
			var is_conv_drop: bool = bool(fb_d.get("from_conveyor", false))
			var src_2d: Vector2 = fb_d.get("from", m._truck_bed_pos() if is_conv_drop else m._dock_pos())
			var src_world: Vector3 = to_3d(m.global_position + src_2d, 1.48 if is_conv_drop else 1.85)
			var start_local: Vector3 = (src_world - t_root.position) / maxf(0.1, t_scale)
			var arc_h: float = 0.48 if is_conv_drop else 2.2
			tb.visible = true
			tb.position = start_local.lerp(slot_local, fb_u) + Vector3(0.0, sin(fb_u * PI) * arc_h, 0.0)
		else:
			tb.visible = false
	var trk_lbl: Label3D = _truck_group["label"]
	trk_lbl.visible = false
	if not _truck_sign_group.is_empty() and _truck_sign_group.has("lbl") and is_instance_valid(_truck_sign_group["lbl"]):
		var sign_lbl: Label3D = _truck_sign_group["lbl"]
		var has_dish: bool = _truck_sign_group.has("dish") and is_instance_valid(_truck_sign_group["dish"])
		if has_dish:
			var dish_n: Node3D = _truck_sign_group["dish"]
			dish_n.visible = (Game.truck_sign_level >= 2)
			if dish_n.visible:
				dish_n.rotation.y += delta * 2.8
		var has_beacon: bool = _truck_sign_group.has("beacon") and is_instance_valid(_truck_sign_group["beacon"])
		if has_beacon:
			var beacon_n: Node3D = _truck_sign_group["beacon"]
			beacon_n.visible = (Game.truck_sign_level >= 3)
			if beacon_n.visible:
				beacon_n.scale = Vector3.ONE * (0.92 + 0.28 * sin(anim_t * 6.0))
		if _truck_sign_group.has("lanterns"):
			var lantern_pulse: float = 0.92 + 0.22 * sin(anim_t * 6.0)
			for l_node: Node3D in _truck_sign_group["lanterns"]:
				if is_instance_valid(l_node):
					l_node.visible = (Game.truck_sign_level >= 3)
					if l_node.visible:
						l_node.scale = Vector3.ONE * lantern_pulse
		var st_txt: String = "AT DOCK"
		var led_col := Color(0.24, 0.95, 0.48)
		if m.truck_state == CudMill.TruckState.DRIVING_OUT:
			st_txt = "EN ROUTE"
			led_col = Color(0.98, 0.78, 0.22)
		elif m.truck_state == CudMill.TruckState.AT_MARKET:
			st_txt = "UNLOADING"
			led_col = Color(0.98, 0.56, 0.20)
		elif m.truck_state == CudMill.TruckState.RETURNING:
			st_txt = "RETURNING"
			led_col = Color(0.32, 0.86, 0.98)
		if _truck_sign_group.has("status_led_mat"):
			var smat: StandardMaterial3D = _truck_sign_group["status_led_mat"]
			smat.albedo_color = led_col
			smat.emission = led_col
		var load_cnt: int = m.truck_bales.size()
		var cap_cnt: int = m.truck_capacity()
		sign_lbl.text = "TRUCK TELEMETRY Lv.%d  |  %s" % [Game.truck_sign_level, st_txt]
		if _truck_sign_group.has("load_lbl") and is_instance_valid(_truck_sign_group["load_lbl"]):
			(_truck_sign_group["load_lbl"] as Label3D).text = "CARGO LOAD: %d / %d BALES  (%d%%)" % [load_cnt, cap_cnt, int(roundf(bed_fill_ratio * 100.0))]
		if _truck_sign_group.has("load_bar") and is_instance_valid(_truck_sign_group["load_bar"]):
			var lb_piv: Node3D = _truck_sign_group["load_bar"]
			lb_piv.visible = (bed_fill_ratio > 0.01)
			if lb_piv.visible:
				lb_piv.scale.x = clampf(bed_fill_ratio, 0.03, 1.0)
		var route_u: float = clampf(m.truck_offset_x / 520.0, 0.0, 1.0)
		if _truck_sign_group.has("route_pip") and is_instance_valid(_truck_sign_group["route_pip"]):
			var r_pip: Node3D = _truck_sign_group["route_pip"]
			r_pip.visible = (Game.truck_sign_level >= 2)
			if r_pip.visible:
				r_pip.position.x = lerpf(-1.82, -0.26, route_u)
		if _truck_sign_group.has("route_lbl") and is_instance_valid(_truck_sign_group["route_lbl"]):
			var r_lbl: Label3D = _truck_sign_group["route_lbl"]
			if Game.truck_sign_level >= 2:
				var cargo_val: float = 0.0
				for tb_d: Dictionary in m.truck_bales:
					cargo_val += float(tb_d.get("value", 0.0))
				var eta_s: float = m.truck_eta_seconds()
				var eta_str: String = "READY" if m.truck_state == CudMill.TruckState.AT_DOCK else "%.0fs" % ceilf(eta_s)
				r_lbl.text = "FARM -> MKT (%d%%)\nETA: %s | VAL: $%s\nSPEED: %.1fx" % [int(roundf(route_u * 100.0)), eta_str, UiStyle.format_number(cargo_val), Game.stat("truck_speed")]
			else:
				r_lbl.text = "ROUTE & ETA\n(UPGRADE TO Lv.2)"
		if _truck_sign_group.has("ledger_lbl") and is_instance_valid(_truck_sign_group["ledger_lbl"]):
			var l_lbl: Label3D = _truck_sign_group["ledger_lbl"]
			if Game.truck_sign_level >= 3:
				var avg_trip: float = (Game.total_truck_revenue / float(Game.total_truck_loads)) if Game.total_truck_loads > 0 else 0.0
				var feed_dot: String = "*" if int(floor(anim_t * 3.0)) % 2 == 0 else "o"
				l_lbl.text = "[%s LIVE MARKET FEED]\nTRIPS: %d  |  AVG: $%s\nTOTAL: $%s" % [feed_dot, Game.total_truck_loads, UiStyle.format_number(avg_trip), UiStyle.format_number(Game.total_truck_revenue)]
			else:
				l_lbl.text = "MARKET LEDGER\n(UPGRADE TO Lv.3)"

	_update_spilled_blarf_piles_3d(delta)
	_update_truck_smoke_3d(delta, m, t_root)
	_sync_placement_ghost_3d(delta, m)


func _machine_footprint_spec(m_id: String) -> Dictionary:
	match m_id:
		"waterwheel":
			return {"w": 7.6, "h": 5.4, "d": 5.6, "cyl": false, "title": "WATERWHEEL POWERHOUSE"}
		"hopper":
			return {"w": 6.4, "h": 5.6, "d": 4.8, "cyl": true, "title": "SILO HOPPER"}
		"scrubber":
			return {"w": 5.0, "h": 3.4, "d": 4.0, "cyl": true, "title": "CUD SCRUBBER"}
		"fermenter":
			return {"w": 5.0, "h": 3.6, "d": 4.0, "cyl": true, "title": "CLOVER SPICE VAT"}
		"baler":
			return {"w": 6.8, "h": 5.4, "d": 5.0, "cyl": false, "title": "STEAM BALER"}
		"sealer":
			return {"w": 5.0, "h": 3.4, "d": 4.0, "cyl": false, "title": "WAX SEALER PRESS"}
		"bale_hopper":
			return {"w": 4.2, "h": 4.6, "d": 3.2, "cyl": false, "title": "BALE HOLDING HOPPER"}
		"dock":
			return {"w": 7.6, "h": 4.2, "d": 5.4, "cyl": false, "title": "LOADING DOCK"}
		"trough":
			return {"w": 6.2, "h": 1.2, "d": 3.8, "cyl": false, "title": "FEEDING TROUGH"}
		"conveyor":
			return {"w": 4.6, "h": 1.2, "d": 1.8, "cyl": false, "title": "CONVEYOR BELT"}
		"trampoline":
			return {"w": 3.2, "h": 0.9, "d": 3.2, "cyl": true, "title": "GOAT TRAMPOLINE"}
		"scratch_post":
			return {"w": 2.4, "h": 2.6, "d": 2.4, "cyl": true, "title": "AUTO-PETTER POST"}
	return {"w": 5.4, "h": 3.8, "d": 4.2, "cyl": false, "title": m_id.to_upper()}


func _sync_placement_ghost_3d(_delta: float, _m: CudMill) -> void:
	if _placement_ghost_group.is_empty():
		return
	var g_root: Node3D = _placement_ghost_group["root"]
	var link_in: Node3D = _placement_ghost_group["link_in"]
	var link_out: Node3D = _placement_ghost_group["link_out"]
	var h_root: Node3D = _hover_outline_group.get("root", null)

	var active_placing: bool = (_placing_machine_id != "" or _placing_trough != null)
	var is_power_ghost: bool = (_placing_machine_id == "power_line")
	g_root.visible = active_placing and not is_power_ghost
	link_in.visible = false
	link_out.visible = false
	var p_poles: Array = _placement_ghost_group.get("power_poles", [])
	var p_wire: Node3D = _placement_ghost_group.get("power_wire", null) as Node3D
	for pp: Node3D in p_poles:
		pp.visible = false
	if is_instance_valid(p_wire):
		p_wire.visible = false
	if not active_placing:
		# Show subtle ground hover footprint outline when aiming at a placed building/machine/trough/conveyor/contraption
		if h_root != null:
			var show_hover: bool = (_aim_kind in ["trough", "machine", "conveyor", "contraption"])
			h_root.visible = show_hover
			if show_hover:
				var h_id: String = "trough" if _aim_kind == "trough" else ("conveyor" if _aim_kind == "conveyor" else _aim_station)
				var h_spec: Dictionary = _machine_footprint_spec(h_id)
				var hw_h: float = float(h_spec["w"])
				var hd_h: float = float(h_spec["d"])
				var h_pos: Vector3 = to_3d(_aim_trough.global_position, 0.0) if (_aim_kind == "trough" and is_instance_valid(_aim_trough)) else Vector3(_aim_world_pos.x, 0.0, _aim_world_pos.z)
				h_root.position = h_pos
				var h_edges: Array = _hover_outline_group["edges"]
				(h_edges[0] as Node3D).position = Vector3(0.0, 0.08, -hd_h * 0.5)
				(h_edges[0] as Node3D).scale = Vector3(hw_h, 1.0, 1.0)
				(h_edges[1] as Node3D).position = Vector3(0.0, 0.08, hd_h * 0.5)
				(h_edges[1] as Node3D).scale = Vector3(hw_h, 1.0, 1.0)
				(h_edges[2] as Node3D).position = Vector3(-hw_h * 0.5, 0.08, 0.0)
				(h_edges[2] as Node3D).scale = Vector3(0.10, 1.0, hd_h / 0.10)
				(h_edges[3] as Node3D).position = Vector3(hw_h * 0.5, 0.08, 0.0)
				(h_edges[3] as Node3D).scale = Vector3(0.10, 1.0, hd_h / 0.10)
		_sync_conveyor_snap_rings_3d(_m)
		return

	if h_root != null:
		h_root.visible = false

	var spec_id: String = "trough" if _placing_trough != null else _placing_machine_id
	var spec: Dictionary = _machine_footprint_spec(spec_id)
	var fp_w: float = float(spec["w"])
	var fp_h: float = float(spec["h"])
	var fp_d: float = float(spec["d"])
	var is_cyl: bool = bool(spec["cyl"])

	g_root.position = _placement_target_3d
	if _placing_machine_id in ["conveyor", "power_line"]:
		if _conveyor_has_start:
			var p_s: Vector3 = _conveyor_start_3d
			var p_e: Vector3 = _conveyor_end_3d
			fp_w = maxf(1.8, p_s.distance_to(p_e))
			g_root.position = (p_s + p_e) * 0.5
			g_root.rotation.y = -atan2(p_e.z - p_s.z, p_e.x - p_s.x)
		else:
			fp_w = 2.0
			g_root.rotation.y = farmer_yaw + _placement_yaw_offset
	elif _placing_trough != null and is_instance_valid(_placing_trough):
		g_root.rotation.y = PI * 0.5 if _placing_trough.vertical else 0.0
	else:
		g_root.rotation.y = _placement_yaw_offset
	var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
	var edge_mat: StandardMaterial3D = _placement_ghost_group["edge_mat"]
	var fill_mat: StandardMaterial3D = _placement_ghost_group["fill_mat"]
	if is_power_ghost:
		edge_mat.albedo_color = Color(1.0, 0.88, 0.28, lerpf(0.75, 1.0, pulse))
		fill_mat.albedo_color = Color(0.32, 0.94, 1.0, lerpf(0.28, 0.48, pulse))
		if p_poles.size() >= 2:
			var pole0: Node3D = p_poles[0]
			var pole1: Node3D = p_poles[1]
			if _conveyor_has_start:
				pole0.visible = true
				pole1.visible = true
				pole0.position = _conveyor_start_3d
				pole1.position = _conveyor_end_3d
				if is_instance_valid(p_wire):
					var top_a: Vector3 = _conveyor_start_3d + Vector3(0.0, 4.00, 0.0)
					var top_b: Vector3 = _conveyor_end_3d + Vector3(0.0, 4.00, 0.0)
					var w_span: float = maxf(0.4, top_a.distance_to(top_b))
					var w_xz: float = maxf(0.2, Vector2(top_b.x - top_a.x, top_b.z - top_a.z).length())
					var w_yaw: float = -atan2(top_b.z - top_a.z, top_b.x - top_a.x)
					var w_pitch: float = atan2(top_b.y - top_a.y, w_xz)
					p_wire.visible = true
					p_wire.position = (top_a + top_b) * 0.5
					p_wire.rotation = Vector3(0.0, w_yaw, w_pitch + PI * 0.5)
					p_wire.scale = Vector3(1.0, w_span, 1.0)
			else:
				pole0.visible = true
				pole0.position = _placement_target_3d
		return
	else:
		var invalid_ww: bool = (_placing_machine_id == "waterwheel" and not _is_valid_waterwheel_pos_3d(_placement_target_3d))
		if invalid_ww:
			edge_mat.albedo_color = Color(1.0, 0.28, 0.22, lerpf(0.75, 1.0, pulse))
			fill_mat.albedo_color = Color(0.96, 0.24, 0.20, lerpf(0.22, 0.40, pulse))
		else:
			edge_mat.albedo_color = Color(0.32, 1.0, 0.74, lerpf(0.75, 1.0, pulse))
			fill_mat.albedo_color = Color(0.24, 0.96, 0.68, lerpf(0.20, 0.36, pulse))

	# 1. Ground Footprint Pad
	var pad: Node3D = _placement_ghost_group["pad"]
	pad.scale = Vector3(fp_w, 1.0, fp_d)

	# 2. 12 Wireframe Bounding-Box Outline Beams
	var b_edges: Array = _placement_ghost_group["b_edges"]
	var v_edges: Array = _placement_ghost_group["v_edges"]
	var t_edges: Array = _placement_ghost_group["t_edges"]
	var hw: float = fp_w * 0.5
	var hd: float = fp_d * 0.5

	# Bottom 4 rails
	(b_edges[0] as Node3D).position = Vector3(0.0, 0.09, -hd)
	(b_edges[0] as Node3D).scale = Vector3(fp_w, 1.0, 1.0)
	(b_edges[1] as Node3D).position = Vector3(0.0, 0.09, hd)
	(b_edges[1] as Node3D).scale = Vector3(fp_w, 1.0, 1.0)
	(b_edges[2] as Node3D).position = Vector3(-hw, 0.09, 0.0)
	(b_edges[2] as Node3D).scale = Vector3(0.11, 1.0, fp_d / 0.11)
	(b_edges[3] as Node3D).position = Vector3(hw, 0.09, 0.0)
	(b_edges[3] as Node3D).scale = Vector3(0.11, 1.0, fp_d / 0.11)

	# Vertical 4 corner posts
	var corner_pts: Array = [Vector2(-hw, -hd), Vector2(hw, -hd), Vector2(hw, hd), Vector2(-hw, hd)]
	for ci in 4:
		var cp: Vector2 = corner_pts[ci]
		var ve: Node3D = v_edges[ci]
		ve.position = Vector3(cp.x, fp_h * 0.5, cp.y)
		ve.scale = Vector3(1.0, fp_h, 1.0)

	# Top 4 roof rails
	(t_edges[0] as Node3D).position = Vector3(0.0, fp_h, -hd)
	(t_edges[0] as Node3D).scale = Vector3(fp_w, 1.0, 1.0)
	(t_edges[1] as Node3D).position = Vector3(0.0, fp_h, hd)
	(t_edges[1] as Node3D).scale = Vector3(fp_w, 1.0, 1.0)
	(t_edges[2] as Node3D).position = Vector3(-hw, fp_h, 0.0)
	(t_edges[2] as Node3D).scale = Vector3(0.10, 1.0, fp_d / 0.10)
	(t_edges[3] as Node3D).position = Vector3(hw, fp_h, 0.0)
	(t_edges[3] as Node3D).scale = Vector3(0.10, 1.0, fp_d / 0.10)

	# 3. 8 Outer L-Shaped Ground Corner Brackets
	var corners: Array = _placement_ghost_group["corners"]
	var signs: Array = [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]
	for k in 4:
		var sg: Vector2 = signs[k]
		var cx: float = sg.x * (hw + 0.35)
		var cz: float = sg.y * (hd + 0.35)
		var arm_x: Node3D = corners[k * 2]
		arm_x.position = Vector3(cx - sg.x * 0.45, 0.12, cz)
		arm_x.rotation_degrees = Vector3.ZERO
		var arm_z: Node3D = corners[k * 2 + 1]
		arm_z.position = Vector3(cx, 0.12, cz - sg.y * 0.45)
		arm_z.rotation_degrees = Vector3(0.0, 90.0, 0.0)

	# 4. Inner Translucent Ghost Shape Silhouette
	var ghost_cyl: Node3D = _placement_ghost_group["ghost_cyl"]
	var ghost_box: Node3D = _placement_ghost_group["ghost_box"]
	ghost_cyl.visible = is_cyl
	ghost_box.visible = not is_cyl
	if is_cyl:
		ghost_cyl.position = Vector3(0.0, fp_h * 0.48, 0.0)
		ghost_cyl.scale = Vector3(fp_w * 0.38, fp_h * 0.86, fp_d * 0.38)
	else:
		ghost_box.position = Vector3(0.0, fp_h * 0.46, 0.0)
		ghost_box.scale = Vector3(fp_w * 0.78, fp_h * 0.84, fp_d * 0.78)

	# 5. Bobbing Overhead Beacon Arrow (no floating ghost text label)
	var beacon: Node3D = _placement_ghost_group["beacon"]
	beacon.position = Vector3(0.0, fp_h + 0.65 + pulse * 0.35, 0.0)
	beacon.rotation.y += 0.04
	var lbl: Label3D = _placement_ghost_group["label"]
	lbl.visible = false
	_sync_conveyor_snap_rings_3d(_m)


func _sync_conveyor_snap_rings_3d(m: CudMill) -> void:
	if _placing_machine_id != "conveyor" or m == null:
		for ring_d in _conveyor_snap_rings:
			var rn: Node3D = ring_d.get("node", null)
			if is_instance_valid(rn):
				rn.visible = false
		return
	var targets: Array[Vector3] = []
	for st_id: String in ["hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock", "truck", "moonshine"]:
		if st_id in ["truck", "moonshine"] or Game.is_building_placed(st_id):
			var py: float = 4.45 if st_id == "moonshine" else (1.44 if st_id == "truck" else (1.08 if st_id == "dock" else 0.68))
			targets.append(to_3d(m.global_position + m.station_pos(st_id), py))
	if main != null:
		for tr: Trough in main.troughs:
			if is_instance_valid(tr) and not tr.ghost:
				targets.append(to_3d(tr.global_position, 0.68))
	while _conveyor_snap_rings.size() < targets.size():
		var rmat: StandardMaterial3D = _make_unshaded_mat(Color(0.28, 1.0, 0.72, 0.56))
		var rmesh := _make_cyl(0.68, 0.68, 0.10, rmat)
		rmesh.visible = false
		_mill_root.add_child(rmesh)
		_conveyor_snap_rings.append({"node": rmesh, "mat": rmat})
	var anim_t: float = Time.get_ticks_msec() * 0.001
	var active_cursor: Vector3 = _conveyor_end_3d if _conveyor_has_start else _placement_target_3d
	for ri in _conveyor_snap_rings.size():
		var rd: Dictionary = _conveyor_snap_rings[ri]
		var rn: Node3D = rd["node"]
		if not is_instance_valid(rn):
			continue
		if ri < targets.size():
			var tp: Vector3 = targets[ri]
			rn.visible = true
			rn.position = tp
			var near_snap: bool = Vector2(active_cursor.x - tp.x, active_cursor.z - tp.z).length() <= 2.4
			var sc: float = 1.38 if near_snap else (1.0 + 0.18 * sin(anim_t * 5.5 + float(ri)))
			rn.scale = Vector3(sc, 1.0, sc)
			var rmat_s: StandardMaterial3D = rd["mat"]
			rmat_s.albedo_color = Color(1.0, 0.90, 0.30, 0.88) if near_snap else Color(0.28, 1.0, 0.72, 0.56)
		else:
			rn.visible = false


func _station_local_pos_2d(m: CudMill, st_id: String) -> Vector2:
	return m.station_pos(st_id)


func _spawn_falling_belt_item_3d(drop_pos_3d: Vector3, belt_dir_3d: Vector3, prod_stage: String = "hopper") -> void:
	if _falling_belt_items.size() >= 28:
		return
	var cake := _make_item_for_stage_3d(prod_stage)
	cake.position = drop_pos_3d
	cake.rotation.y = -atan2(belt_dir_3d.z, belt_dir_3d.x)
	_mill_root.add_child(cake)
	var fwd_v: Vector3 = belt_dir_3d * randf_range(2.2, 3.1) + Vector3(randf_range(-0.42, 0.42), randf_range(0.75, 1.35), randf_range(-0.42, 0.42))
	_falling_belt_items.append({
		"node": cake,
		"vel": fwd_v,
		"t": 0.0,
		"bounced": false,
		"slop": 0.38,
		"value": maxf(1.5, Game.stat("cud_per_grass") * 3.0),
	})


func _update_falling_belt_items_3d(delta: float) -> void:
	var idx: int = _falling_belt_items.size() - 1
	while idx >= 0:
		var item: Dictionary = _falling_belt_items[idx]
		var node: Node3D = item["node"]
		item["t"] = float(item["t"]) + delta
		var t: float = float(item["t"])
		if not is_instance_valid(node) or t > 4.0:
			if is_instance_valid(node):
				node.queue_free()
			_falling_belt_items.remove_at(idx)
			idx -= 1
			continue
		var v: Vector3 = item["vel"]
		if node.position.y > 0.18 or v.y > 0.0:
			v.y -= 9.8 * delta
			node.position += v * delta
			node.rotation.z -= delta * 4.8
			node.rotation.x += delta * 2.4
			if node.position.y <= 0.18:
				node.position.y = 0.18
				if not bool(item["bounced"]):
					item["bounced"] = true
					v.y = absf(v.y) * 0.28
					v.x *= 0.40
					v.z *= 0.40
					node.scale = Vector3(1.16, 0.78, 1.16)
				else:
					var land_p := Vector3(node.position.x, 0.0, node.position.z)
					_add_to_spilled_blarf_pile_3d(land_p, float(item.get("slop", 0.38)), float(item.get("value", 3.0)))
					node.queue_free()
					_falling_belt_items.remove_at(idx)
					idx -= 1
					continue
		item["vel"] = v
		idx -= 1


func _add_to_spilled_blarf_pile_3d(pos_3d: Vector3, add_slop: float, add_val: float) -> void:
	var ground_p := Vector3(pos_3d.x, 0.0, pos_3d.z)
	for pile: Dictionary in _spilled_blarf_piles:
		var p_pos: Vector3 = pile["pos"]
		if Vector2(p_pos.x - ground_p.x, p_pos.z - ground_p.z).length() < 2.2:
			pile["slop"] = minf(18.0, float(pile["slop"]) + add_slop)
			pile["value"] = float(pile["value"]) + add_val
			var p_node: Node3D = pile["node"]
			var chunks: Array = pile["chunks"]
			if is_instance_valid(p_node) and chunks.size() < 12:
				var lump := _make_raw_cud_blob_3d()
				var ang: float = float(chunks.size()) * 2.15 + randf_range(-0.3, 0.3)
				var rad_c: float = randf_range(0.18, 0.56)
				lump.position = Vector3(cos(ang) * rad_c, 0.14 + float(chunks.size()) * 0.045, sin(ang) * rad_c)
				lump.rotation = Vector3(randf() * 0.5, randf() * TAU, randf() * 0.5)
				lump.scale = Vector3.ONE * randf_range(0.65, 0.95)
				p_node.add_child(lump)
				chunks.append(lump)
			return
	if _spilled_blarf_piles.size() >= 14:
		return
	var root := Node3D.new()
	root.position = ground_p
	_mill_root.add_child(root)
	var base_puddle := _make_cyl(0.68, 0.78, 0.12, _mat(Color(0.38, 0.64, 0.18), 0.24, 0.54))
	base_puddle.position = Vector3(0.0, 0.06, 0.0)
	root.add_child(base_puddle)
	var core_mound := _make_raw_cud_blob_3d()
	core_mound.position = Vector3(0.0, 0.18, 0.0)
	core_mound.scale = Vector3(1.25, 0.92, 1.25)
	root.add_child(core_mound)
	var lbl := _make_label_3d("SPILLED BLARF")
	lbl.pixel_size = 0.0085
	lbl.position = Vector3(0.0, 0.95, 0.0)
	lbl.visible = false
	root.add_child(lbl)
	_spilled_blarf_piles.append({
		"node": root,
		"pos": ground_p,
		"slop": add_slop,
		"value": add_val,
		"chunks": [core_mound],
		"label": lbl,
	})


func _scoop_spilled_blarf_pile_at(idx: int) -> void:
	if idx < 0 or idx >= _spilled_blarf_piles.size():
		return
	var pile: Dictionary = _spilled_blarf_piles[idx]
	_carried_spilled_slop += float(pile.get("slop", 0.4))
	_carried_spilled_value += float(pile.get("value", 2.0))
	var p_pos: Vector3 = pile["pos"]
	if is_instance_valid(pile.get("node")):
		(pile["node"] as Node3D).queue_free()
	_spilled_blarf_piles.remove_at(idx)
	Sfx.play("munch", -9.0, 0.12)
	spawn_floating_text_3d("SCOOPED BLARF!", p_pos + Vector3(0.0, 0.5, 0.0), Color(0.78, 1.0, 0.44))
	if main != null:
		main._popup("Scooped Spilled Blarf! Bring to Trough", to_2d(p_pos), 17)
	_update_prompt_banner()


func _deposit_carried_blarf_into_trough(tr: Trough) -> void:
	if tr == null or not is_instance_valid(tr) or _carried_spilled_slop <= 0.01:
		return
	var slop_amt: float = _carried_spilled_slop
	var val_amt: float = _carried_spilled_value
	_carried_spilled_slop = 0.0
	_carried_spilled_value = 0.0
	var start_3d: Vector3 = _camera.global_position + (-_camera.global_transform.basis.z) * 0.65 + Vector3(0.0, -0.22, 0.0)
	var end_3d: Vector3 = to_3d(tr.global_position, 0.28)
	spawn_barf_arc_3d(start_3d, end_3d, clampf(slop_amt * 0.6, 0.6, 1.3), true)
	tr.add_slop(slop_amt, val_amt, false)
	Sfx.play_barf(true, 0.85)
	spawn_floating_text_3d("+REDEPOSITED BLARF!", end_3d + Vector3(0.0, 0.55, 0.0), Color(0.78, 1.0, 0.44))
	if main != null:
		main._popup("+Redeposited Blarf!", tr.global_position, 18)
	_update_prompt_banner()


func _update_spilled_blarf_piles_3d(_delta: float) -> void:
	var anim_t: float = Time.get_ticks_msec() * 0.001
	var p_idx: int = _spilled_blarf_piles.size() - 1
	while p_idx >= 0:
		var pile: Dictionary = _spilled_blarf_piles[p_idx]
		var p_node: Node3D = pile["node"]
		if not is_instance_valid(p_node):
			_spilled_blarf_piles.remove_at(p_idx)
			p_idx -= 1
			continue
		var p_pos: Vector3 = pile["pos"]
		var slop_v: float = float(pile.get("slop", 0.4))
		var grow_s: float = clampf(0.78 + sqrt(slop_v) * 0.34, 0.78, 2.25)
		var pulse_w: float = sin(anim_t * 4.5 + float(p_idx)) * 0.04
		p_node.scale = Vector3(grow_s + pulse_w, grow_s * (0.85 - pulse_w), grow_s + pulse_w)
		var dist_farmer: float = Vector2(farmer_pos.x - p_pos.x, farmer_pos.z - p_pos.z).length()
		if pile.has("label") and is_instance_valid(pile["label"]):
			(pile["label"] as Label3D).visible = (dist_farmer < 9.5)
		# Auto-scoop when the farmer walks right over the spilled blarf pile!
		if _drop_blarf_cooldown <= 0.0 and dist_farmer < 1.60 and farmer_pos.y < 0.85:
			_scoop_spilled_blarf_pile_at(p_idx)
			p_idx -= 1
			continue
		# Grazing goats nearby eagerly lap up spilled blarf piles!
		var consumed_by_goat: bool = false
		if main != null:
			var p2d: Vector2 = to_2d(p_pos)
			for g: Goat in main.herd:
				if is_instance_valid(g) and not g.being_carried and g.state == Goat.State.GRAZE and not g.is_belly_full():
					if g.global_position.distance_to(p2d) < 42.0:
						g.belly = minf(g.my_belly_size(), g.belly + slop_v * 2.2)
						g.pending_cud += float(pile.get("value", 2.0)) * 1.15
						g._hop(120.0)
						Sfx.play("munch_1", -6.0, 0.12)
						p_node.queue_free()
						_spilled_blarf_piles.remove_at(p_idx)
						consumed_by_goat = true
						break
		p_idx -= 1
		if consumed_by_goat:
			continue
	# If carrying spilled blarf and walking right onto a Trough's standing apron, automatically redeposit it into the trough!
	if _carried_spilled_slop > 0.01 and main != null:
		for tr: Trough in main.troughs:
			if is_instance_valid(tr) and not tr.ghost:
				var tr_3d: Vector3 = to_3d(tr.global_position, 0.0)
				if Vector2(farmer_pos.x - tr_3d.x, farmer_pos.z - tr_3d.z).length() < 2.85:
					_deposit_carried_blarf_into_trough(tr)
					break


func _update_truck_smoke_3d(delta: float, m: CudMill, t_root: Node3D) -> void:
	var driving: bool = (m.truck_state == CudMill.TruckState.DRIVING_OUT or m.truck_state == CudMill.TruckState.RETURNING)
	var emit_interval: float = 0.14 if driving else 0.42
	_truck_smoke_timer -= delta
	if _truck_smoke_timer <= 0.0 and t_root.visible:
		_truck_smoke_timer = emit_interval
		var exhaust_n: Node3D = _truck_group.get("exhaust", t_root)
		var spawn_p: Vector3 = exhaust_n.global_position + Vector3(0.0, 0.85, 0.0)
		var puff := _make_sphere(0.24, _mat(Color(0.95, 0.93, 0.88), 0.92, 0.35))
		puff.position = spawn_p
		_root_3d.add_child(puff)
		var drift_x: float = (-2.2 if m.truck_state == CudMill.TruckState.DRIVING_OUT else (1.8 if m.truck_state == CudMill.TruckState.RETURNING else -0.45)) + randf_range(-0.35, 0.35)
		_truck_smoke_puffs.append({
			"node": puff,
			"vel": Vector3(drift_x, randf_range(1.6, 2.3), randf_range(-0.3, 0.3)),
			"t": 0.0,
			"dur": 1.35 if driving else 1.15,
		})

	# Grandpa's Moonshine Still chugging smoke from the left-side loft chimney
	if _barn_group.has("secret_root"):
		var s_root: Node3D = _barn_group["secret_root"] as Node3D
		if is_instance_valid(s_root) and s_root.visible:
			_still_smoke_timer -= delta
			if _still_smoke_timer <= 0.0:
				_still_smoke_timer = randf_range(0.28, 0.48)
				var chug_pos: Vector3 = s_root.global_position + Vector3(-0.08, 3.35, -0.45)
				var s_puff := _make_sphere(0.19, _mat(Color(0.92, 0.90, 0.86), 0.92, 0.30))
				s_puff.position = chug_pos
				_root_3d.add_child(s_puff)
				_truck_smoke_puffs.append({
					"node": s_puff,
					"vel": Vector3(randf_range(-0.25, 0.25), randf_range(1.35, 2.05), randf_range(-0.25, 0.15)),
					"t": 0.0,
					"dur": 1.65,
				})

	var idx: int = _truck_smoke_puffs.size() - 1
	while idx >= 0:
		var sp: Dictionary = _truck_smoke_puffs[idx]
		sp["t"] = float(sp["t"]) + delta
		var u: float = float(sp["t"]) / maxf(0.1, float(sp["dur"]))
		var p_node: MeshInstance3D = sp["node"]
		if not is_instance_valid(p_node) or u >= 1.0:
			if is_instance_valid(p_node):
				p_node.queue_free()
			_truck_smoke_puffs.remove_at(idx)
		else:
			p_node.position += (sp["vel"] as Vector3) * delta
			var s_factor: float = (1.0 + u * 2.1) * (1.0 - pow(u, 2.2))
			p_node.scale = Vector3.ONE * maxf(0.05, s_factor)
		idx -= 1


func _station_plaque_text(_station: String, base_txt: String) -> String:
	return base_txt


# --- 3D Placeable Pasture Contraptions (Goat Trampolines & Spinning Scratching Posts) ---

func place_contraption_near_farmer(kind: String) -> void:
	var fwd := Vector3(-sin(farmer_yaw), 0.0, -cos(farmer_yaw))
	var p3d: Vector3 = farmer_pos + fwd * 3.8
	var fsize_m: Vector2 = main.field.field_size() * PX_TO_M
	p3d.x = clampf(p3d.x, 2.5, fsize_m.x - 2.5)
	p3d.z = clampf(p3d.z, 2.5, fsize_m.y - 2.5)
	p3d.y = 0.0
	if kind == "trampoline":
		Game.dismantled_trampolines = maxi(0, Game.dismantled_trampolines - 1)
		Game.add_field_contraption("trampoline", p3d)
		_ensure_contraption_counts()
		if main != null:
			main._write_save()
	elif kind == "scratch_post":
		Game.dismantled_scratch_posts = maxi(0, Game.dismantled_scratch_posts - 1)
		Game.add_field_contraption("scratch_post", p3d)
		_ensure_contraption_counts()
		if main != null:
			main._write_save()


func _ensure_contraption_counts() -> void:
	var saved_trs: Array = Game.get_field_contraptions("trampoline")
	while _trampoline_nodes.size() > saved_trs.size():
		var old_tr: Dictionary = _trampoline_nodes.pop_back()
		if is_instance_valid(old_tr.get("node")):
			(old_tr["node"] as Node3D).queue_free()
	while _trampoline_nodes.size() < saved_trs.size():
		var idx: int = _trampoline_nodes.size()
		var pos_tr: Vector3 = saved_trs[idx]
		var t_dict: Dictionary = _build_trampoline_3d()
		var t_node: Node3D = t_dict["node"]
		t_node.position = pos_tr
		_contraptions_root.add_child(t_node)
		_trampoline_nodes.append({"node": t_node, "pos": pos_tr, "bounce_anim": 0.0, "label": t_dict["label"]})
	for i in _trampoline_nodes.size():
		_trampoline_nodes[i]["pos"] = saved_trs[i]
		(_trampoline_nodes[i]["node"] as Node3D).position = saved_trs[i]

	var saved_sps: Array = Game.get_field_contraptions("scratch_post")
	while _scratch_post_nodes.size() > saved_sps.size():
		var old_sp: Dictionary = _scratch_post_nodes.pop_back()
		if is_instance_valid(old_sp.get("node")):
			(old_sp["node"] as Node3D).queue_free()
	while _scratch_post_nodes.size() < saved_sps.size():
		var idx_s: int = _scratch_post_nodes.size()
		var pos_sp: Vector3 = saved_sps[idx_s]
		var sp_dict: Dictionary = _build_scratch_post_3d()
		(sp_dict["node"] as Node3D).position = pos_sp
		sp_dict["pos"] = pos_sp
		sp_dict["tick"] = 0.0
		_contraptions_root.add_child(sp_dict["node"])
		_scratch_post_nodes.append(sp_dict)
	for j in _scratch_post_nodes.size():
		_scratch_post_nodes[j]["pos"] = saved_sps[j]
		(_scratch_post_nodes[j]["node"] as Node3D).position = saved_sps[j]


func _build_trampoline_3d() -> Dictionary:
	var root := Node3D.new()
	# Brass outer ring + 6 short legs + red/cream bouncy canvas target pad
	var ring := _make_cyl(1.45, 1.52, 0.22, _mat(Color(0.84, 0.68, 0.34), 0.35))
	ring.position = Vector3(0.0, 0.32, 0.0)
	root.add_child(ring)
	var mat_outer := _make_cyl(1.28, 1.28, 0.25, _mat(Color(0.78, 0.32, 0.26), 0.7))
	mat_outer.position = Vector3(0.0, 0.33, 0.0)
	root.add_child(mat_outer)
	var mat_inner := _make_cyl(0.68, 0.68, 0.27, _mat(Color(0.96, 0.92, 0.80), 0.7))
	mat_inner.position = Vector3(0.0, 0.34, 0.0)
	root.add_child(mat_inner)
	for k in 6:
		var ang: float = float(k) * TAU / 6.0
		var leg := _make_cyl(0.08, 0.09, 0.36, _mat(Color(0.36, 0.38, 0.40)))
		leg.position = Vector3(cos(ang) * 1.32, 0.18, sin(ang) * 1.32)
		root.add_child(leg)
	var lbl := _make_label_3d("GOAT TRAMPOLINE")
	lbl.pixel_size = 0.009
	lbl.position = Vector3(0.0, 1.35, 0.0)
	lbl.visible = false
	root.add_child(lbl)
	return {"node": root, "label": lbl}


func _build_scratch_post_3d() -> Dictionary:
	var root := Node3D.new()
	var base := _make_cyl(0.95, 1.05, 0.22, _mat(Color(0.58, 0.42, 0.28)))
	base.position = Vector3(0.0, 0.11, 0.0)
	root.add_child(base)
	var pole := _make_cyl(0.14, 0.16, 2.2, _mat(Color(0.44, 0.31, 0.20)))
	pole.position = Vector3(0.0, 1.15, 0.0)
	root.add_child(pole)
	var brush := Node3D.new()
	brush.position = Vector3(0.0, 1.15, 0.0)
	root.add_child(brush)
	var drum := _make_cyl(0.52, 0.52, 1.25, _mat(Color(0.90, 0.72, 0.28), 0.6))
	brush.add_child(drum)
	for fin_i in 4:
		var rib := _make_box(Vector3(1.16, 1.18, 0.14), _mat(Color(0.76, 0.35, 0.26), 0.6))
		rib.rotation.y = float(fin_i) * PI * 0.25
		brush.add_child(rib)
	var cap := _make_sphere(0.24, _mat(Color(0.86, 0.70, 0.34), 0.3))
	cap.position = Vector3(0.0, 2.32, 0.0)
	root.add_child(cap)
	var lbl := _make_label_3d("AUTO-PETTER POST")
	lbl.pixel_size = 0.009
	lbl.position = Vector3(0.0, 2.85, 0.0)
	lbl.visible = false
	root.add_child(lbl)
	return {"node": root, "brush": brush, "label": lbl}


func _sync_contraptions_3d(delta: float) -> void:
	_ensure_contraption_counts()

	# Tick goat bounce cooldowns
	for g_key in _goat_bounce_cooldowns.keys():
		if not is_instance_valid(g_key):
			_goat_bounce_cooldowns.erase(g_key)
		else:
			_goat_bounce_cooldowns[g_key] = maxf(0.0, float(_goat_bounce_cooldowns[g_key]) - delta)

	# 1. 3D Goat Trampolines: bounce any goat that walks over the pad straight to the nearest trough!
	var now_sec: float = Time.get_ticks_msec() * 0.001
	var tr_base_scale: float = Game.get_building_scale("trampoline")
	for tr_item: Dictionary in _trampoline_nodes:
		var t_node: Node3D = tr_item["node"]
		var t_pos: Vector3 = tr_item["pos"]
		if tr_item.has("label") and is_instance_valid(tr_item["label"]):
			(tr_item["label"] as Label3D).visible = false
		var anim: float = maxf(0.0, float(tr_item["bounce_anim"]) - delta * 3.5)
		tr_item["bounce_anim"] = anim
		var idle_breathe: float = sin(now_sec * 4.5 + t_pos.x) * 0.025
		t_node.scale = Vector3(
			1.0 + sin(anim * PI) * 0.18 + idle_breathe,
			1.0 - sin(anim * PI) * 0.25 - idle_breathe * 0.5,
			1.0 + sin(anim * PI) * 0.18 + idle_breathe
		) * tr_base_scale
		var pad_2d: Vector2 = to_2d(t_pos)
		if Vector2(farmer_pos.x - t_pos.x, farmer_pos.z - t_pos.z).length() < 1.55 * tr_base_scale and farmer_pos.y < 0.95 and farmer_vel.y <= 1.0:
			farmer_vel.y = JUMP_VEL * 2.15
			farmer_pos.y = maxf(farmer_pos.y, 0.28)
			tr_item["bounce_anim"] = 1.0
			Sfx.play("place", -4.0, 0.10)
			spawn_floating_text_3d("SUPER BOING!", t_pos + Vector3(0.0, 1.4, 0.0), Color(0.45, 1.0, 0.68))
		for g: Goat in main.herd:
			if not is_instance_valid(g) or g.being_carried or float(_goat_bounce_cooldowns.get(g, 0.0)) > 0.0:
				continue
			if g.global_position.distance_to(pad_2d) < 38.0 * tr_base_scale and not main.troughs.is_empty():
				_goat_bounce_cooldowns[g] = 4.5
				tr_item["bounce_anim"] = 1.0
				var best_tr: Trough = main.troughs[0]
				var best_d: float = INF
				for tr: Trough in main.troughs:
					if is_instance_valid(tr) and not tr.ghost:
						var d: float = tr.global_position.distance_to(pad_2d)
						if d < best_d:
							best_d = d
							best_tr = tr
				var dest_3d: Vector3 = to_3d(best_tr.global_position + Vector2(-36.0, 0.0), 0.0)
				g.being_carried = true
				_thrown_goats.append({
					"goat": g,
					"from": t_pos + Vector3(0.0, 0.4, 0.0),
					"to": dest_3d,
					"t": 0.0,
					"dur": 0.72,
					"from_trampoline": true,
				})
				main._popup("BOING!", pad_2d, 18)

	# 2. 3D Spinning Auto-Petter Scratching Posts: spin brushes & auto-pet nearby goats!
	var sp_base_scale: float = Game.get_building_scale("scratch_post")
	for sp_item: Dictionary in _scratch_post_nodes:
		var sp_node: Node3D = sp_item["node"]
		var brush: Node3D = sp_item["brush"]
		var sp_pos: Vector3 = sp_item["pos"]
		sp_node.scale = Vector3.ONE * sp_base_scale
		if sp_item.has("label") and is_instance_valid(sp_item["label"]):
			(sp_item["label"] as Label3D).visible = false
		brush.rotation.y += delta * 4.2
		brush.position.y = 0.75 + sin(now_sec * 5.0 + sp_pos.x) * 0.04
		sp_item["tick"] = float(sp_item["tick"]) - delta
		if float(sp_item["tick"]) <= 0.0:
			sp_item["tick"] = 2.4
			var post_2d: Vector2 = to_2d(sp_pos)
			for g: Goat in main.herd:
				if is_instance_valid(g) and g.global_position.distance_to(post_2d) < 135.0 * sp_base_scale:
					g.pet()


func _sync_special_patches_3d(delta: float) -> void:
	if main == null or main.field == null:
		return
	# Keep up to 3 special high-value pasture patches alive on the field ("golden_clover", "fizzy_thistle", "bramble_briar")
	_special_patch_spawn_timer -= delta
	if _special_patch_spawn_timer <= 0.0 and _special_patches.size() < 3:
		_special_patch_spawn_timer = 7.5
		var f_rect: Rect2 = main.field.global_rect().grow(-64.0)
		if f_rect.size.x > 60.0 and f_rect.size.y > 60.0:
			var kinds: Array = ["golden_clover", "fizzy_thistle", "bramble_briar"]
			var pick_kind: String = str(kinds[(_special_patches.size() + randi()) % kinds.size()])
			var p2d := Vector2(
				randf_range(f_rect.position.x, f_rect.end.x),
				randf_range(f_rect.position.y, f_rect.end.y)
			)
			var p3d: Vector3 = to_3d(p2d, 0.0)
			var node_d: Dictionary = _build_special_patch_3d(pick_kind)
			var p_node: Node3D = node_d["root"]
			p_node.position = p3d
			_contraptions_root.add_child(p_node)
			_special_patches.append({
				"kind": pick_kind,
				"pos_2d": p2d,
				"pos_3d": p3d,
				"node": p_node,
				"crown": node_d["crown"],
				"phase": randf() * TAU,
			})

	var now_sec: float = float(Time.get_ticks_msec()) * 0.001
	for i in range(_special_patches.size() - 1, -1, -1):
		var pd: Dictionary = _special_patches[i]
		var p_node: Node3D = pd.get("node")
		if not is_instance_valid(p_node):
			_special_patches.remove_at(i)
			continue
		var crown_n: Node3D = pd.get("crown")
		var ph: float = float(pd.get("phase", 0.0))
		if is_instance_valid(crown_n):
			crown_n.rotation.y += delta * 1.6
			crown_n.position.y = 0.36 + sin(now_sec * 3.8 + ph) * 0.06
			var s_pulse: float = 1.0 + sin(now_sec * 4.5 + ph) * 0.08
			crown_n.scale = Vector3(s_pulse, 1.0 - (s_pulse - 1.0) * 0.4, s_pulse)
		var patch_2d: Vector2 = pd["pos_2d"]
		var kind_s: String = str(pd["kind"])
		# Goats munching near Golden Clover or Fizzy-Thistle trigger their special pasture bonus!
		if kind_s != "bramble_briar":
			for g: Goat in main.herd:
				if is_instance_valid(g) and not g.being_carried and g.global_position.distance_to(patch_2d) < 34.0:
					_trigger_special_patch_reward(pd, false, g)
					p_node.queue_free()
					_special_patches.remove_at(i)
					break


func _harvest_special_patch_near(p2d: Vector2, radius: float, by_farmer: bool) -> bool:
	for i in range(_special_patches.size() - 1, -1, -1):
		var pd: Dictionary = _special_patches[i]
		var patch_2d: Vector2 = pd["pos_2d"]
		if patch_2d.distance_to(p2d) <= radius:
			_trigger_special_patch_reward(pd, by_farmer, null)
			var p_node: Node3D = pd.get("node")
			if is_instance_valid(p_node):
				p_node.queue_free()
			_special_patches.remove_at(i)
			return true
	return false


func _trigger_special_patch_reward(pd: Dictionary, by_farmer: bool, goat: Goat) -> void:
	if main == null:
		return
	var kind_s: String = str(pd.get("kind", "golden_clover"))
	var p2d: Vector2 = pd.get("pos_2d", Vector2.ZERO)
	var p3d: Vector3 = pd.get("pos_3d", Vector3.ZERO)
	var base_val: float = maxf(6.0, Game.stat("cud_per_grass") * 8.0)
	var fwd_txt := Vector3(-sin(farmer_yaw), 0.0, -cos(farmer_yaw))
	var txt_anchor: Vector3 = (farmer_pos + fwd_txt * 4.8 + Vector3(0.0, 2.25, 0.0)) if (by_farmer and farmer_pos.distance_to(p3d) < 4.8) else (p3d + Vector3(0.0, 2.0, 0.0))
	if kind_s == "golden_clover":
		var bonus_cud: float = base_val * 3.0 * (Game.sickle_value_mult() if by_farmer else 1.0)
		Game.add_cud(bonus_cud)
		if main.mill != null:
			main.mill.diet_bonus_timer = 20.0
			main.mill.diet_bonus_kind = kind_s
			spawn_floating_text_3d("GOLDEN CLOVER! +$%s\n+35%% SPECIAL CUD VALUE (20s)" % UiStyle.format_number(bonus_cud), txt_anchor, Color(1.0, 0.92, 0.34), 3.2, 0.0068)
		_show_special_toast("HARVESTED: GOLDEN CLOVER!  +$%s  (+35%% Special Cud Value for 20s)" % UiStyle.format_number(bonus_cud), Color(1.0, 0.92, 0.34))
		Sfx.play("payout", -5.0, 0.14)
		main._popup("GOLDEN CLOVER! +$%s" % UiStyle.format_number(bonus_cud), p2d, 20)
	elif kind_s == "fizzy_thistle":
		Sfx.play("barf", -4.0, 0.12)
		if main.mill != null:
			main.mill.diet_bonus_timer = 20.0
			main.mill.diet_bonus_kind = kind_s
			spawn_floating_text_3d("FIZZY THISTLE GUSHER!\n+35%% SPECIAL CUD VALUE (20s)" , txt_anchor, Color(1.0, 0.92, 0.34), 3.2, 0.0068)
		_show_special_toast("HARVESTED: FIZZY-THISTLE GUSHER!  Slop Bonus +35%% Special Cud Value (20s)", Color(0.58, 0.98, 0.62))
		if is_instance_valid(goat):
			goat.pet()
		if not main.troughs.is_empty():
			var best_tr: Trough = main.troughs[0]
			var best_d: float = INF
			for tr: Trough in main.troughs:
				if is_instance_valid(tr) and not tr.ghost:
					var d: float = tr.global_position.distance_to(p2d)
					if d < best_d:
						best_d = d
						best_tr = tr
			if is_instance_valid(best_tr):
				var gusher_slop: float = 3.2
				var gusher_cud: float = base_val * 2.5
				best_tr.add_slop(gusher_slop, gusher_cud, true)
				var tr_3d: Vector3 = to_3d(best_tr.global_position, 0.45)
				for b_i in 3:
					spawn_barf_arc_3d(p3d + Vector3(randf_range(-0.2, 0.2), 0.55, randf_range(-0.2, 0.2)), tr_3d)
		main._popup("FIZZY-THISTLE GUSHER!", p2d, 20)
	elif kind_s == "bramble_briar":
		var briar_cash: float = base_val * 3.5 * maxf(1.0, Game.sickle_value_mult())
		Game.add_cud(briar_cash)
		spawn_floating_text_3d("BRAMBLE BRIAR BURST! +$%s" % UiStyle.format_number(briar_cash), txt_anchor, Color(0.95, 0.62, 0.92), 3.0, 0.0068)
		_show_special_toast("HARVESTED: BRAMBLE BRIAR!  +$%s Briar Burst!" % UiStyle.format_number(briar_cash), Color(0.98, 0.68, 0.95))
		Sfx.play("smash", -5.0, 0.12)
		Sfx.play("payout", -5.0, 0.16)
		main._popup("BRIAR BURST! +$%s" % UiStyle.format_number(briar_cash), p2d, 20)


func _build_special_patch_3d(kind: String) -> Dictionary:
	var root := Node3D.new()
	var mound_mat: ShaderMaterial = _mat(Color(0.32, 0.52, 0.24), 0.9)
	var mound := _make_cyl(0.62, 0.74, 0.14, mound_mat)
	mound.position.y = 0.07
	root.add_child(mound)
	var crown := Node3D.new()
	crown.position.y = 0.36
	root.add_child(crown)
	if kind == "golden_clover":
		var gold_mat: ShaderMaterial = _mat(Color(1.0, 0.86, 0.22), 0.25, 0.45)
		var stem_mat: ShaderMaterial = _mat(Color(0.38, 0.72, 0.28), 0.7)
		var stem := _make_cyl(0.06, 0.08, 0.34, stem_mat)
		stem.position.y = -0.10
		crown.add_child(stem)
		for lf_i in 4:
			var ang: float = float(lf_i) * PI * 0.5 + PI * 0.25
			var leaf := _make_sphere(0.22, gold_mat)
			leaf.scale = Vector3(1.15, 0.38, 0.95)
			leaf.position = Vector3(cos(ang) * 0.22, 0.08, sin(ang) * 0.22)
			leaf.rotation.y = -ang
			crown.add_child(leaf)
		var gem := _make_sphere(0.12, _mat(Color(1.0, 0.96, 0.68), 0.15, 0.6))
		gem.position.y = 0.18
		crown.add_child(gem)
	elif kind == "fizzy_thistle":
		var mag_mat: ShaderMaterial = _mat(Color(0.94, 0.32, 0.78), 0.3, 0.25)
		var teal_mat: ShaderMaterial = _mat(Color(0.26, 0.82, 0.68), 0.55, 0.2)
		var calyx := _make_cyl(0.24, 0.16, 0.28, teal_mat)
		calyx.position.y = -0.04
		crown.add_child(calyx)
		var puff := _make_sphere(0.28, mag_mat)
		puff.scale = Vector3(1.0, 1.25, 1.0)
		puff.position.y = 0.18
		crown.add_child(puff)
		for b_i in 5:
			var b_ang: float = float(b_i) * TAU / 5.0
			var fiz := _make_sphere(0.08, _mat(Color(0.72, 1.0, 0.88), 0.2, 0.3))
			fiz.position = Vector3(cos(b_ang) * 0.24, 0.34 + float(b_i % 2) * 0.10, sin(b_ang) * 0.24)
			crown.add_child(fiz)
	else:
		var thorn_mat: ShaderMaterial = _mat(Color(0.38, 0.24, 0.18), 0.85)
		var berry_mat: ShaderMaterial = _mat(Color(0.92, 0.18, 0.24), 0.25, 0.35)
		for br_i in 4:
			var br_ang: float = float(br_i) * PI * 0.5
			var vine := _make_box(Vector3(0.12, 0.48, 0.12), thorn_mat)
			vine.position = Vector3(cos(br_ang) * 0.16, 0.06, sin(br_ang) * 0.16)
			vine.rotation = Vector3(sin(br_ang) * 0.35, br_ang, cos(br_ang) * 0.35)
			crown.add_child(vine)
			var berry := _make_sphere(0.13, berry_mat)
			berry.position = Vector3(cos(br_ang) * 0.24, 0.24, sin(br_ang) * 0.24)
			crown.add_child(berry)
	var lbl := Label3D.new()
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = false
	lbl.pixel_size = 0.0042
	lbl.font_size = 34
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.10, 0.07, 0.04, 0.95)
	if kind == "golden_clover":
		lbl.text = "GOLDEN CLOVER (3x)"
		lbl.modulate = Color(1.0, 0.90, 0.35)
	elif kind == "fizzy_thistle":
		lbl.text = "FIZZY-THISTLE (GUSHER)"
		lbl.modulate = Color(1.0, 0.58, 0.92)
	else:
		lbl.text = "BRAMBLE BRIAR (REAP!)"
		lbl.modulate = Color(1.0, 0.48, 0.44)
	lbl.position = Vector3(0.0, 0.95, 0.0)
	lbl.visible = false
	root.add_child(lbl)
	return {"root": root, "crown": crown}


func _sync_goats_3d(delta: float) -> void:
	# Golden Cashmere (Tier 2+) goats periodically shed golden wool bonus cud!
	_cashmere_timer -= delta
	if _cashmere_timer <= 0.0:
		_cashmere_timer = 3.5
		for g_c: Goat in main.herd:
			if is_instance_valid(g_c) and g_c.evo_tier >= 2:
				var wool_bonus: float = maxf(2.0, Game.stat("cud_per_grass") * g_c.evo_stat("cud_mult") * 2.5)
				Game.cud += wool_bonus
				Game.lifetime_cud += wool_bonus
				main._popup("+%s Wool" % UiStyle.format_number(wool_bonus), g_c.global_position, 15)
	for g: Goat in _goat_nodes.keys():
		if not is_instance_valid(g) or not (g in main.herd):
			var info: Dictionary = _goat_nodes[g]
			if is_instance_valid(info["root"]):
				(info["root"] as Node3D).queue_free()
			_goat_nodes.erase(g)

	var cam_right: Vector3 = _camera.global_transform.basis.x
	for g: Goat in main.herd:
		if not is_instance_valid(g):
			continue
		if not _goat_nodes.has(g):
			_goat_nodes[g] = _create_goat_3d(g)
		var d: Dictionary = _goat_nodes[g]
		var g_root: Node3D = d["root"]
		if g == _carried_goat:
			g_root.visible = false
			continue
		g_root.visible = true
		var hop_m: float = g._jump * PX_TO_M
		# Check if this goat is currently flying through the air from a farmer yeet
		var is_thrown: bool = false
		for tg: Dictionary in _thrown_goats:
			if tg["goat"] == g:
				hop_m += sin(clampf(float(tg["t"]), 0.0, 1.0) * PI) * 3.8
				is_thrown = true
		# Raise goat onto the terraced cobblestone & oak Blarfing Standing Apron when on or stepping onto the apron!
		if not is_thrown and main != null:
			for tr_s: Trough in main.troughs:
				if is_instance_valid(tr_s) and not tr_s.ghost and (g.is_on_trough_apron(tr_s) or g.global_position.distance_to(tr_s.global_position) < 58.0):
					hop_m = maxf(hop_m, 0.28)
					break
		# Resolve building & conveyor collisions for walking goats so goats never clip through machines or belts
		if not is_thrown and hop_m < 0.35:
			var g_3d_raw: Vector3 = to_3d(g.global_position, 0.0)
			var g_xz_res: Vector2 = _resolve_actor_xz_collisions(Vector2(g_3d_raw.x, g_3d_raw.z), 0.38, false)
			if g_xz_res.distance_to(Vector2(g_3d_raw.x, g_3d_raw.z)) > 0.001:
				g.global_position = to_2d(Vector3(g_xz_res.x, 0.0, g_xz_res.y))
		g_root.position = to_3d(g.global_position, hop_m)

		# Face the 2.5D layered SVG rig toward the Farmer's 1st-person camera plane
		var rig: Node3D = d["rig"]
		if d.has("poly_mesh") and d["poly_mesh"] != null:
			var evo_scale_p: float = g.evo_stat("scale") * GOAT_3D_SCALE
			var fullness_p: float = clampf(g.belly / maxf(1.0, g.my_belly_size()), 0.0, 1.0)
			var barf_sq_p: float = sin(Time.get_ticks_msec() * 0.036) * 0.08 if g.state == Goat.State.BARF else 0.0
			var vel_3d_p := Vector3(g.velocity.x, 0.0, g.velocity.y)
			var target_yaw: float = rig.rotation.y
			if g.state == Goat.State.BARF and is_instance_valid(g._barf_trough):
				var to_tr_p: Vector3 = to_3d(g._barf_trough.global_position, 0.0) - g_root.position
				if Vector2(to_tr_p.x, to_tr_p.z).length() > 0.05:
					target_yaw = atan2(-to_tr_p.z, to_tr_p.x)
			elif vel_3d_p.length() > 3.0:
				target_yaw = atan2(-vel_3d_p.z, vel_3d_p.x)
			rig.rotation.y = lerp_angle(rig.rotation.y, target_yaw, minf(1.0, delta * 9.0))
			var walk_bob: float = absf(sin(Time.get_ticks_msec() * 0.014)) * 0.06 if vel_3d_p.length() > 6.0 else 0.0
			rig.position.y = walk_bob
			rig.scale = Vector3(evo_scale_p * (1.0 + barf_sq_p), evo_scale_p * (1.0 - barf_sq_p * 0.7), evo_scale_p * (1.0 + barf_sq_p))
			rig.rotation.z = -g._visual.rotation * 0.5
			if d.has("mouth_gullet_3d") and is_instance_valid(d["mouth_gullet_3d"]):
				(d["mouth_gullet_3d"] as Node3D).visible = (g.state == Goat.State.BARF)
			if g.state == Goat.State.BARF and randf() < 0.32 and is_instance_valid(g._barf_trough):
				spawn_barf_arc_3d(g_root.position + Vector3(0.0, 0.65, 0.0), to_3d(g._barf_trough.global_position, 0.28), fullness_p, false, g)
			var lbl_p: Label3D = d["label"]
			var sb_p: MeshInstance3D = d["stomach_badge"]
			var sm_p: ShaderMaterial = d["stomach_mat"]
			var dist_p: float = g_root.position.distance_to(farmer_pos)
			var close_p: bool = (dist_p < GOAT_LABEL_DIST or g == _aim_goat)
			lbl_p.pixel_size = 0.0068
			lbl_p.position = Vector3(0.0, -0.09 * evo_scale_p, 0.0)
			sb_p.position = Vector3(0.0, 0.42 * evo_scale_p, 0.0)
			sb_p.visible = true
			sm_p.set_shader_parameter("fill_ratio", fullness_p)
			var real_name_p: String = g.goat_name if g.goat_name != "" else "Barnaby"
			lbl_p.visible = close_p
			if close_p:
				lbl_p.text = real_name_p
				lbl_p.modulate = Color(1.0, 0.84, 0.42) if g._heart_timer > 0.0 else (Color(0.68, 0.88, 0.48) if g.state == Goat.State.BARF else Color(0.97, 0.94, 0.85))
			continue
		rig.rotation.y = atan2(-cam_right.z, cam_right.x)
		var p_sz: float = float(d["p_sz"])

		# Project the goat's 3D movement vector (velocity.x, 0, velocity.y) onto the camera's right vector
		# so the goat ALWAYS faces the exact direction it is walking on screen (and snaps 100% toward the trough when barfing!)
		var desired_face: float = float(d.get("screen_face", 1.0))
		if g.state == Goat.State.BARF and is_instance_valid(g._barf_trough):
			var to_tr_3d: Vector3 = to_3d(g._barf_trough.global_position, 0.0) - g_root.position
			var tr_vx: float = to_tr_3d.dot(cam_right)
			if absf(tr_vx) > 0.01:
				desired_face = 1.0 if tr_vx >= 0.0 else -1.0
		else:
			var vel_3d := Vector3(g.velocity.x, 0.0, g.velocity.y)
			var screen_vx: float = vel_3d.dot(cam_right)
			if vel_3d.length() > 3.0 and absf(screen_vx) > 1.0:
				desired_face = 1.0 if screen_vx >= 0.0 else -1.0
			elif vel_3d.length() <= 3.0:
				var fallback_vx: float = Vector3(g.facing, 0.0, 0.0).dot(cam_right)
				if absf(fallback_vx) > 0.25:
					desired_face = 1.0 if fallback_vx >= 0.0 else -1.0
		d["screen_face"] = desired_face
		var smooth_turn: float = desired_face if g.state == Goat.State.BARF else move_toward(float(d.get("turn_3d", desired_face)), desired_face, delta * 8.5)
		d["turn_3d"] = smooth_turn
		var flip_sign: float = -1.0 if smooth_turn < 0.0 else 1.0
		var turn_mag: float = clampf(absf(smooth_turn), 0.22, 1.0)
		var turning: float = 1.0 - absf(smooth_turn)
		var evo_scale: float = g.evo_stat("scale") * GOAT_3D_SCALE
		rig.scale = Vector3(flip_sign * turn_mag * evo_scale, (1.0 + 0.07 * turning) * evo_scale, evo_scale)
		rig.rotation.z = -g._visual.rotation * flip_sign

		# Sync all 2D Sprite2D parts (_legs, _body, _head, _jaw, _blink, _hat) onto the 3D Sprite3D layers
		# matching goat.tscn's exact back-to-front draw order (legs behind body, head in front of body)!
		var evo_tint: Color = Goat.EVO_TIERS[clampi(g.evo_tier, 0, Goat.EVO_TIERS.size() - 1)]["tint"]
		var legs_3d: Array = d["legs"]
		var z_legs: Array = [-0.024, -0.018, -0.012, -0.006]
		for l_i in 4:
			var s2d_leg: Sprite2D = g._legs[l_i]
			var s3d_leg: Sprite3D = legs_3d[l_i]
			_sync_s2d_to_s3d(s2d_leg, s3d_leg, float(z_legs[l_i]), p_sz)
			s3d_leg.modulate = evo_tint

		# Gentle belly fullness (capped so the goat never looks bloated!) + visceral abdominal barf heave
		var fullness: float = clampf(g.belly / maxf(1.0, g.my_belly_size()), 0.0, 1.0)
		var barf_squeeze: float = sin(Time.get_ticks_msec() * 0.036) * 0.11 if g.state == Goat.State.BARF else 0.0
		var s3d_body: Sprite3D = d["body"]
		_sync_s2d_to_s3d(g._body, s3d_body, 0.0, p_sz)
		s3d_body.scale = Vector3(1.0 + 0.06 * fullness + barf_squeeze, 1.0 + 0.04 * fullness - barf_squeeze * 0.85, 1.0)
		s3d_body.modulate = evo_tint

		# 3D Volumetric Wool Torso Core & Wiggling Tail Tuft
		if d.has("body_core_3d"):
			var bc: Node3D = d["body_core_3d"]
			bc.position = Vector3(s3d_body.position.x - 0.02, s3d_body.position.y + 0.34, -0.008)
			bc.scale = Vector3(1.35 + 0.14 * fullness + barf_squeeze * 1.4, 0.92 + 0.12 * fullness - barf_squeeze * 1.1, 0.72 + 0.18 * fullness - absf(barf_squeeze) * 0.6)
		if d.has("tail_3d"):
			var tail_n: Node3D = d["tail_3d"]
			var wag_spd: float = 24.0 if g.state == Goat.State.BARF else (18.0 if (g._heart_timer > 0.0 or g.state == Goat.State.GRAZE) else 8.5)
			var wag_ang: float = sin(Time.get_ticks_msec() * 0.001 * wag_spd + float(g.get_instance_id() % 17)) * 22.0
			tail_n.position = Vector3(s3d_body.position.x - 0.25, s3d_body.position.y + 0.44, -0.004)
			tail_n.rotation_degrees = Vector3(0.0, wag_ang * 0.6, 28.0 + wag_ang)
		if d.has("hooves_3d"):
			var hooves_arr: Array = d["hooves_3d"]
			for h_i in mini(4, hooves_arr.size()):
				var s_leg: Sprite3D = legs_3d[h_i]
				var h_node: Node3D = hooves_arr[h_i]
				h_node.position = Vector3(s_leg.position.x + sin(s_leg.rotation.z) * 0.14, maxf(0.03, s_leg.position.y - 0.24), s_leg.position.z)
				h_node.rotation.z = s_leg.rotation.z

		var head_pivot: Node3D = d["head_pivot"]
		var gag_y: float = 0.0
		if g.state == Goat.State.BARF:
			var heave_wave: float = sin(Time.get_ticks_msec() * 0.038)
			gag_y = -0.022 - maxf(0.0, heave_wave) * 0.020
		head_pivot.position = Vector3(g._head.position.x * p_sz, -g._head.position.y * p_sz + gag_y, 0.014)
		head_pivot.rotation.z = -g._head.rotation
		head_pivot.scale = Vector3(g._head.scale.x, g._head.scale.y, 1.0)

		var s3d_head: Sprite3D = d["head"]
		if s3d_head.texture != g._head.texture:
			_apply_s3d_tex_offset(s3d_head, g._head.texture, g._head.offset)
		s3d_head.modulate = evo_tint

		var s3d_jaw: Sprite3D = d["jaw"]
		_sync_s2d_to_s3d(g._jaw, s3d_jaw, 0.008, p_sz)
		if g.state == Goat.State.BARF:
			var jaw_gag: float = maxf(0.0, sin(Time.get_ticks_msec() * 0.044)) * 0.10
			s3d_jaw.position.y -= 0.032 + jaw_gag * 0.08
			s3d_jaw.rotation.z = -0.32 - jaw_gag
		s3d_jaw.modulate = evo_tint

		if d.has("mouth_gullet_3d") and is_instance_valid(d["mouth_gullet_3d"]):
			var gullet_n: Node3D = d["mouth_gullet_3d"]
			gullet_n.visible = (g.state == Goat.State.BARF)
			if gullet_n.visible:
				var g_pulse: float = 1.0 + sin(Time.get_ticks_msec() * 0.048) * 0.28
				gullet_n.scale = Vector3(g_pulse, 1.0 + maxf(0.0, g_pulse - 1.0) * 0.8, g_pulse)
				if d.has("mouth_slime_strands"):
					var strands: Array = d["mouth_slime_strands"]
					for st_i in strands.size():
						var st_n: Node3D = strands[st_i]
						if is_instance_valid(st_n):
							var drip_w: float = sin(Time.get_ticks_msec() * 0.028 + float(st_i) * 1.7)
							st_n.scale.y = 0.85 + 0.45 * absf(drip_w)
							st_n.rotation.z = 0.25 + drip_w * 0.22

		var s3d_blink: Sprite3D = d["blink"]
		_sync_s2d_to_s3d(g._blink, s3d_blink, 0.014, p_sz)

		# Only show a hat if the player has bought & equipped one on this goat (g.hat_id != "")!
		var s3d_hat: Sprite3D = d["hat"]
		s3d_hat.visible = (g.hat_id != "" and g._hat.visible and g._hat.texture != null)
		if s3d_hat.visible:
			if s3d_hat.texture != g._hat.texture:
				_apply_s3d_tex_offset(s3d_hat, g._hat.texture, g._hat.offset)
			s3d_hat.position = Vector3(g._hat.position.x * p_sz, -g._hat.position.y * p_sz, 0.022)
			s3d_hat.rotation.z = -g._hat.rotation

		if g.state == Goat.State.BARF and randf() < 0.32 and is_instance_valid(g._barf_trough):
			var mouth_world: Vector3 = get_goat_barf_origin_3d(g)
			spawn_barf_arc_3d(mouth_world, to_3d(g._barf_trough.global_position, 0.28), fullness, false, g)

		# Visual Stomach Fill Organ Icon directly ON the goat's belly (with bold stroke outline),
		# and proximity-only name label BELOW the goat (name only, no specialty/role suffix!).
		var lbl: Label3D = d["label"]
		var stomach_badge: MeshInstance3D = d["stomach_badge"]
		var stomach_mat: ShaderMaterial = d["stomach_mat"]
		var dist_to_farmer: float = g_root.position.distance_to(farmer_pos)
		var is_close: bool = (dist_to_farmer < GOAT_LABEL_DIST or g == _aim_goat)
		lbl.pixel_size = 0.0068
		lbl.position = Vector3(0.0, -0.09 * evo_scale, 0.0)

		# Position the stomach icon right on the goat's belly center, bobbing with its body!
		var belly_y: float = (0.31 - g._body.position.y * p_sz) * evo_scale
		var belly_x: float = -0.03 * flip_sign * evo_scale
		stomach_badge.position = Vector3(belly_x, belly_y, 0.0)
		stomach_badge.visible = true
		stomach_mat.set_shader_parameter("fill_ratio", fullness)

		var real_name: String = g.goat_name if g.goat_name != "" else "Barnaby"
		if not is_close:
			lbl.visible = false
		else:
			lbl.visible = true
			lbl.text = real_name
			if g._heart_timer > 0.0:
				lbl.modulate = Color(1.0, 0.84, 0.42)
			elif g.state == Goat.State.BARF:
				lbl.modulate = Color(0.68, 0.88, 0.48)
			else:
				lbl.modulate = Color(1.0, 0.92, 0.58) if g.evo_tier > 0 else Color(0.97, 0.94, 0.85)


func _create_goat_3d(g: Goat) -> Dictionary:
	var root := Node3D.new()
	_root_3d.add_child(root)

	# Realistic goat height (~0.85m tall, waist-high compared to the 2.45m farmer eye height!).
	# The Sprite3D parts cast a real goat-shaped directional shadow from the sun onto the grass,
	# with no redundant oval shadow cylinder under their hooves.
	var p_sz: float = 0.0054
	var rig := Node3D.new()
	root.add_child(rig)

	var legs_3d: Array = []
	var hooves_3d: Array = []
	var hoof_mat: ShaderMaterial = _mat(Color(0.24, 0.20, 0.17), 0.75)
	for l_i in 4:
		var s2d_leg: Sprite2D = g._legs[l_i]
		var s3d_leg := _make_goat_sprite_3d(s2d_leg.texture, s2d_leg.offset, p_sz)
		rig.add_child(s3d_leg)
		legs_3d.append(s3d_leg)
		var hoof := _make_cyl(0.026, 0.034, 0.048, hoof_mat)
		rig.add_child(hoof)
		hooves_3d.append(hoof)

	# 3D Volumetric Wool Cushion Core & Wiggling 3D Tail Tuft
	var wool_mat: ShaderMaterial = _mat(Color(0.95, 0.92, 0.84), 0.88)
	var body_core_3d := _make_sphere(0.16, wool_mat)
	rig.add_child(body_core_3d)
	var tail_3d := _make_sphere(0.062, wool_mat)
	tail_3d.scale = Vector3(1.25, 0.78, 0.78)
	rig.add_child(tail_3d)

	var s3d_body := _make_goat_sprite_3d(g._body.texture, g._body.offset, p_sz)
	rig.add_child(s3d_body)

	var head_pivot := Node3D.new()
	rig.add_child(head_pivot)

	# 3D Mouth Marker & Visceral Open-Mouth Gullet attached directly inside head_pivot at the exact throat/jaw opening
	# (x = +36.0px, y = +7.5px in 3D, deep between the upper lip and open lower jaw rather than in front of the snout!)
	var mouth_marker := Node3D.new()
	mouth_marker.position = Vector3(36.0 * p_sz, 7.5 * p_sz, -0.004)
	head_pivot.add_child(mouth_marker)

	var mouth_gullet_3d := Node3D.new()
	mouth_gullet_3d.position = Vector3(37.0 * p_sz, 6.5 * p_sz, -0.003)
	mouth_gullet_3d.visible = false
	head_pivot.add_child(mouth_gullet_3d)
	var gullet_throat := _make_sphere(0.044, _mat(Color(0.24, 0.42, 0.12), 0.25, 0.50))
	gullet_throat.scale = Vector3(1.25, 0.95, 0.65)
	mouth_gullet_3d.add_child(gullet_throat)
	var gullet_gush := _make_cyl(0.026, 0.048, 0.14, _mat(Color(0.62, 0.94, 0.24), 0.20, 0.58))
	gullet_gush.position = Vector3(0.045, -0.025, 0.0)
	gullet_gush.rotation_degrees = Vector3(0.0, 0.0, -68.0)
	mouth_gullet_3d.add_child(gullet_gush)
	var mouth_slime_strands: Array = []
	var slime_mat: ShaderMaterial = _mat(Color(0.68, 0.96, 0.30), 0.18, 0.60)
	for sl_i in 3:
		var strand := _make_cyl(0.006, 0.013, 0.12, slime_mat)
		strand.position = Vector3(0.01 + float(sl_i) * 0.022, -0.075 - float(sl_i % 2) * 0.02, 0.005)
		mouth_gullet_3d.add_child(strand)
		mouth_slime_strands.append(strand)

	# 3D Curved Keratin Horns on the Goat's Head Pivot
	var horn_mat: ShaderMaterial = _mat(Color(0.66, 0.56, 0.42), 0.65)
	for h_z: float in [-0.045, 0.045]:
		var horn_base := _make_cyl(0.018, 0.032, 0.13, horn_mat)
		horn_base.position = Vector3(-0.04, 0.16, h_z)
		horn_base.rotation_degrees = Vector3(h_z * 260.0, 0.0, 34.0)
		head_pivot.add_child(horn_base)
		var horn_tip := _make_cyl(0.006, 0.018, 0.10, horn_mat)
		horn_tip.position = Vector3(-0.09, 0.22, h_z * 1.45)
		horn_tip.rotation_degrees = Vector3(h_z * 320.0, 0.0, 62.0)
		head_pivot.add_child(horn_tip)

	var s3d_head := _make_goat_sprite_3d(g._head.texture, g._head.offset, p_sz)
	head_pivot.add_child(s3d_head)

	var s3d_jaw := _make_goat_sprite_3d(g._jaw.texture, g._jaw.offset, p_sz)
	head_pivot.add_child(s3d_jaw)

	var s3d_blink := _make_goat_sprite_3d(g._blink.texture, g._blink.offset, p_sz)
	s3d_blink.visible = false
	head_pivot.add_child(s3d_blink)

	var s3d_hat := _make_goat_sprite_3d(g._hat.texture, g._hat.offset, p_sz)
	s3d_hat.visible = false
	head_pivot.add_child(s3d_hat)

	var lbl := _make_label_3d("")
	lbl.no_depth_test = true
	lbl.position = Vector3(0.0, -0.09, 0.0)
	lbl.visible = false
	root.add_child(lbl)

	# 3D Billboard Visual Stomach Fill Organ Badge on the goat's belly (with bold stroke outline!)
	var stomach_mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.24, 0.26)
	stomach_mi.mesh = qm
	stomach_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var s_mat := ShaderMaterial.new()
	s_mat.shader = STOMACH_BADGE_3D_SHADER
	s_mat.set_shader_parameter("fill_ratio", 0.0)
	stomach_mi.material_override = s_mat
	stomach_mi.position = Vector3(0.0, 0.31, 0.0)
	stomach_mi.visible = true
	root.add_child(stomach_mi)

	var herd_idx: int = maxi(0, main.herd.find(g)) if main != null else 0
	var goat_variant: int = posmod(herd_idx, 3)
	var poly_mesh: Node3D = null
	if goat_variant == 1:
		poly_mesh = _load_normalized_asset("res://assets/models/kept_poly_pixel/Goat_Poly_1.glb", 1.55, Vector3(0.0, 90.0, 0.0), 0.0)
	elif goat_variant == 2:
		poly_mesh = _load_normalized_asset("res://assets/models/kept_poly_pixel/Goat_Poly_2/Goat.obj", 1.55, Vector3(0.0, 90.0, 0.0), 0.0)
	if poly_mesh != null:
		rig.add_child(poly_mesh)
		for leg_s: Sprite3D in legs_3d:
			leg_s.visible = false
		for hoof_n: Node3D in hooves_3d:
			hoof_n.visible = false
		body_core_3d.visible = false
		tail_3d.visible = false
		s3d_body.visible = false
		s3d_head.visible = false
		s3d_jaw.visible = false
		s3d_blink.visible = false
		s3d_hat.visible = false

	return {
		"root": root, "rig": rig, "p_sz": p_sz, "poly_mesh": poly_mesh,
		"legs": legs_3d, "hooves_3d": hooves_3d,
		"body_core_3d": body_core_3d, "tail_3d": tail_3d,
		"body": s3d_body,
		"head_pivot": head_pivot, "mouth_marker": mouth_marker,
		"mouth_gullet_3d": mouth_gullet_3d, "mouth_slime_strands": mouth_slime_strands,
		"head": s3d_head, "jaw": s3d_jaw,
		"blink": s3d_blink, "hat": s3d_hat, "label": lbl,
		"stomach_badge": stomach_mi, "stomach_mat": s_mat,
	}


func _make_goat_sprite_3d(tex: Texture2D, off2d: Vector2, p_sz: float) -> Sprite3D:
	var s := Sprite3D.new()
	s.pixel_size = p_sz
	s.shaded = false
	s.double_sided = true
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.alpha_scissor_threshold = 0.25
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_apply_s3d_tex_offset(s, tex, off2d)
	return s


func _apply_s3d_tex_offset(s: Sprite3D, tex: Texture2D, off2d: Vector2) -> void:
	s.texture = tex
	if tex != null:
		s.offset = Vector2(off2d.x + tex.get_width() * 0.5, -(off2d.y + tex.get_height() * 0.5))


func _sync_s2d_to_s3d(s2d: Sprite2D, s3d: Sprite3D, z_off: float, p_sz: float) -> void:
	if s3d.texture != s2d.texture:
		_apply_s3d_tex_offset(s3d, s2d.texture, s2d.offset)
	s3d.visible = s2d.visible
	s3d.position = Vector3(s2d.position.x * p_sz, -s2d.position.y * p_sz, z_off)
	s3d.rotation.z = -s2d.rotation
	s3d.scale = Vector3(s2d.scale.x, s2d.scale.y, 1.0)


# --- Quick-Hire / Upgrade Goats Button (Max 6 Goats + Upgrade Those 6 Goats!) --------

func _lowest_evolve_goat() -> Goat:
	if main == null:
		return null
	var best_g: Goat = null
	var best_tier: int = 999
	for g: Goat in main.herd:
		if is_instance_valid(g) and g.evo_tier < Goat.EVO_TIERS.size() - 1 and g.evo_tier < best_tier:
			best_tier = g.evo_tier
			best_g = g
	return best_g


func _next_goat_upgrade() -> UpgradeData:
	var herd_full: bool = (main != null and main.herd.size() >= MAX_HERD_GOATS)
	var goat_ids: Array = (
		["herd_leader", "bottomless_stomach", "chew_toy", "hoof_polish"]
		if herd_full
		else ["billy_goat", "nanny_goat", "kid_goat", "goat_fluencer", "herd_leader", "bottomless_stomach", "chew_toy", "hoof_polish"]
	)
	var best: UpgradeData = null
	var best_cost: float = INF
	for u: UpgradeData in Upgrades.ALL:
		if u.id in goat_ids and Game.is_unlocked(u) and not Game.is_maxed(u):
			var c: float = Game.cost_of(u)
			if c < best_cost:
				best_cost = c
				best = u
	return best


func _update_hud_buttons() -> void:
	if _controls_panel != null:
		_controls_panel.visible = false
	var herd_count: int = mini(MAX_HERD_GOATS, main.herd.size()) if main != null else 1
	var u: UpgradeData = _next_goat_upgrade()
	var evo_g: Goat = _lowest_evolve_goat() if herd_count >= MAX_HERD_GOATS else null
	if evo_g != null and main != null:
		var evo_cost: int = main.evolve_goat_cost(evo_g)
		if u == null or evo_cost <= Game.cost_of(u):
			_hire_goat_btn.visible = true
			_hire_goat_btn.text = "Evolve %s ($%s) | Goats: %d/%d" % [evo_g.goat_name, UiStyle.format_number(evo_cost), herd_count, MAX_HERD_GOATS]
			_hire_goat_btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if Game.cud >= evo_cost else Color(0.75, 0.75, 0.75, 0.85)
			return
	if u != null:
		var cost: int = Game.cost_of(u)
		_hire_goat_btn.visible = true
		_hire_goat_btn.text = "%s ($%s) | Goats: %d/%d" % [u.title, UiStyle.format_number(cost), herd_count, MAX_HERD_GOATS]
		_hire_goat_btn.modulate = Color(1.0, 1.0, 1.0, 1.0) if Game.can_buy(u) else Color(0.75, 0.75, 0.75, 0.85)
	else:
		_hire_goat_btn.text = ("Herd: %d / %d Goats (MAX)" if herd_count >= MAX_HERD_GOATS else "Herd: %d / %d Goats") % [herd_count, MAX_HERD_GOATS]


func _try_hire_or_upgrade_goat() -> void:
	var herd_count: int = mini(MAX_HERD_GOATS, main.herd.size()) if main != null else 1
	var u: UpgradeData = _next_goat_upgrade()
	var evo_g: Goat = _lowest_evolve_goat() if herd_count >= MAX_HERD_GOATS else null
	if evo_g != null and main != null:
		var evo_cost: int = main.evolve_goat_cost(evo_g)
		if (u == null or evo_cost <= Game.cost_of(u)) and Game.cud >= evo_cost:
			if main.evolve_goat_by_cash(evo_g):
				return
	if u != null and Game.can_buy(u):
		if Game.buy(u):
			Sfx.play("buy")
			main._popup("+ %s!" % u.title, to_2d(farmer_pos), 20)
	else:
		_set_mouse_captured(false)
		main.ui.open_barn()


func _find_upgrade(id_str: String) -> UpgradeData:
	for u: UpgradeData in Upgrades.ALL:
		if u.id == id_str:
			return u
	return null


# --- Primitive 3D Mesh Builders -----------------------------------------------------

func _make_box(size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	return mi


func _make_cyl(top_r: float, bot_r: float, h: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = 14
	cm.material = mat
	mi.mesh = cm
	return mi


func _make_sphere(r: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 14
	sm.rings = 8
	sm.material = mat
	mi.mesh = sm
	return mi


func _load_normalized_asset(res_path: String, target_dim: float, rot_deg: Vector3 = Vector3.ZERO, ground_y: float = 0.0) -> Node3D:
	var node: Node3D = ArtKit3D.load_model_runtime(res_path)
	if node == null:
		return null
	var holder := Node3D.new()
	holder.rotation_degrees = rot_deg
	holder.add_child(node)
	var min_v := Vector3(INF, INF, INF)
	var max_v := Vector3(-INF, -INF, -INF)
	var stack: Array[Node] = [node]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		for ch in cur.get_children():
			stack.append(ch)
		if cur is MeshInstance3D:
			var mi := cur as MeshInstance3D
			if mi.mesh != null:
				var low_p: String = res_path.to_lower()
				if low_p.contains("pipe") or low_p.contains("rooftile"):
					for s_i in mi.mesh.get_surface_count():
						var sm: Material = mi.mesh.surface_get_material(s_i)
						if sm is BaseMaterial3D:
							(sm as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
				var aabb: AABB = mi.mesh.get_aabb()
				var xf := Transform3D.IDENTITY
				var p: Node = mi
				while p != null and p != holder:
					if p is Node3D:
						xf = (p as Node3D).transform * xf
					p = p.get_parent()
				for c_i in 8:
					var corner: Vector3 = xf * aabb.get_endpoint(c_i)
					min_v = min_v.min(corner)
					max_v = max_v.max(corner)
	if min_v.x < INF:
		var sz: Vector3 = max_v - min_v
		var max_dim: float = maxf(sz.x, maxf(sz.y, sz.z))
		if max_dim > 0.001:
			var s: float = target_dim / max_dim
			node.scale = Vector3.ONE * s
			var center_xz := Vector2((min_v.x + max_v.x) * 0.5, (min_v.z + max_v.z) * 0.5) * s
			node.position = Vector3(-center_xz.x, ground_y - min_v.y * s, -center_xz.y)
	return holder


func _build_tiered_zoo_machine_3d(prefix: String, default_scale: float = 1.0) -> Dictionary:
	var root := Node3D.new()
	root.visible = false
	if _mill_root != null:
		_mill_root.add_child(root)
	var tiers: Array = []
	for t_i in range(1, 4):
		var mn: Node3D = _build_kitbash_mashup("%s_%d" % [prefix, t_i])
		if mn.get_parent() != null:
			mn.get_parent().remove_child(mn)
		mn.scale = Vector3.ONE * default_scale
		mn.visible = (t_i == 1)
		root.add_child(mn)
		tiers.append(mn)
	var zm_cnc := _make_cnc_status_mast_3d(0.68)
	(zm_cnc["root"] as Node3D).position = Vector3(1.15, 2.55, 0.75)
	root.add_child(zm_cnc["root"])
	return {"root": root, "t1": tiers[0], "t2": tiers[1], "t3": tiers[2], "cnc_mast": zm_cnc}


func _attach_zoo_tiers(parent_root: Node3D, prefix: String, scale_val: float = 0.84, rot_deg: Vector3 = Vector3.ZERO, hide_existing_meshes: bool = true) -> Dictionary:
	if hide_existing_meshes:
		for ch in parent_root.get_children():
			if ch is Node3D and not (ch is Label3D) and not (ch is Light3D) and not ch.has_meta("keep_with_zoo"):
				(ch as Node3D).visible = false
	var tiers: Array = []
	for t_i in range(1, 4):
		var mn: Node3D = _build_kitbash_mashup("%s_%d" % [prefix, t_i])
		if mn.get_parent() != null:
			mn.get_parent().remove_child(mn)
		mn.scale = Vector3.ONE * scale_val
		mn.rotation_degrees = rot_deg
		mn.visible = (t_i == 1)
		parent_root.add_child(mn)
		tiers.append(mn)
	return {"t1": tiers[0], "t2": tiers[1], "t3": tiers[2]}


func _sync_zoo_tiers(grp: Dictionary, tier: int) -> void:
	if not grp.has("zoo_tiers"):
		return
	var zt: Dictionary = grp["zoo_tiers"]
	var t_clamped: int = clampi(tier, 1, 3)
	if zt.has("t1") and is_instance_valid(zt["t1"]):
		(zt["t1"] as Node3D).visible = (t_clamped == 1)
	if zt.has("t2") and is_instance_valid(zt["t2"]):
		(zt["t2"] as Node3D).visible = (t_clamped == 2)
	if zt.has("t3") and is_instance_valid(zt["t3"]):
		(zt["t3"] as Node3D).visible = (t_clamped >= 3)


func _build_kitbash_mashup(kind: String) -> Node3D:
	var root := Node3D.new()
	_root_3d.add_child(root)
	var p_kept := "res://assets/models/kept/"
	var p_scifi := "res://assets/models/kept_scifi_essentials/glTF/"
	var p_cp := "res://assets/models/kept_cyberpunk/Cyberpunk Game Kit - Quaternius/"
	var p_toon := "res://assets/models/kept_toon_shooter/Toon Shooter Game Kit - Dec 2022/"
	var p_nat := "res://assets/models/kept_nature/glTF/"
	var p_poly := "res://assets/models/kept_poly_pixel/"

	var place := func(res_path: String, offset: Vector3, rot_deg: Vector3 = Vector3.ZERO, target_size: float = 2.5, anim: String = "") -> Node3D:
		var node: Node3D = ArtKit3D.load_model_runtime(res_path)
		if node == null:
			return null
		var holder := Node3D.new()
		holder.position = offset
		holder.rotation_degrees = Vector3(rot_deg.x, rot_deg.y + 180.0, rot_deg.z)
		root.add_child(holder)
		holder.add_child(node)
		var min_v := Vector3(INF, INF, INF)
		var max_v := Vector3(-INF, -INF, -INF)
		var stack: Array[Node] = [node]
		while not stack.is_empty():
			var cur: Node = stack.pop_back()
			for ch in cur.get_children():
				stack.append(ch)
			if cur is MeshInstance3D:
				var mi := cur as MeshInstance3D
				if mi.mesh != null:
					var low_p2: String = res_path.to_lower()
					if low_p2.contains("pipe") or low_p2.contains("rooftile"):
						for s_i in mi.mesh.get_surface_count():
							var sm: Material = mi.mesh.surface_get_material(s_i)
							if sm is BaseMaterial3D:
								(sm as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
					var aabb: AABB = mi.mesh.get_aabb()
					var xf := Transform3D.IDENTITY
					var p: Node = mi
					while p != null and p != holder:
						if p is Node3D:
							xf = (p as Node3D).transform * xf
						p = p.get_parent()
					for c_i in 8:
						var corner: Vector3 = xf * aabb.get_endpoint(c_i)
						min_v = min_v.min(corner)
						max_v = max_v.max(corner)
		if min_v.x < INF:
			var sz: Vector3 = max_v - min_v
			var max_dim: float = maxf(sz.x, maxf(sz.y, sz.z))
			if max_dim > 0.001:
				var s: float = target_size / max_dim
				node.scale = Vector3.ONE * s
				var center_xz := Vector2((min_v.x + max_v.x) * 0.5, (min_v.z + max_v.z) * 0.5) * s
				node.position = Vector3(-center_xz.x, 0.06 - min_v.y * s, -center_xz.y)
		if anim == "spin_y":
			_zoo_anim_actors.append({"kind": "spin_y", "node": holder, "speed": 1.6})
		elif anim == "spin_y_slow":
			_zoo_anim_actors.append({"kind": "spin_y", "node": holder, "speed": 0.45})
		elif anim == "hover_bob":
			_zoo_anim_actors.append({"kind": "hover_bob", "node": holder, "base_y": offset.y, "rot_speed": 0.22})
		elif anim == "spin_blades":
			var b_stack: Array[Node] = [node]
			while not b_stack.is_empty():
				var cur_b: Node = b_stack.pop_back()
				for ch_b in cur_b.get_children():
					b_stack.append(ch_b)
				if cur_b is MeshInstance3D and cur_b.name.contains("Blades"):
					var bmi := cur_b as MeshInstance3D
					if bmi.mesh != null:
						var ba: AABB = bmi.mesh.get_aabb()
						var bc: Vector3 = ba.position + ba.size * 0.5
						var bpivot := Node3D.new()
						bpivot.position = bc
						var bpar := bmi.get_parent()
						bpar.add_child(bpivot)
						bpar.remove_child(bmi)
						bpivot.add_child(bmi)
						bmi.position -= bc
						_zoo_anim_actors.append({"kind": "spin_z", "node": bpivot, "speed": 1.85})
		elif anim == "open_barn_doors":
			var d_stack: Array[Node] = [node]
			while not d_stack.is_empty():
				var cur_d: Node = d_stack.pop_back()
				for ch_d in cur_d.get_children():
					d_stack.append(ch_d)
				if cur_d is MeshInstance3D and cur_d.name.begins_with("Barn_Cube"):
					var bmi := cur_d as MeshInstance3D
					if bmi.mesh != null:
						for bs_i in bmi.mesh.get_surface_count():
							var bsm: Material = bmi.mesh.surface_get_material(bs_i)
							if bsm is BaseMaterial3D:
								(bsm as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
				if cur_d is MeshInstance3D and (cur_d.name.begins_with("Barn_Door") or cur_d.name.begins_with("Barn_Window")):
					var dmi := cur_d as MeshInstance3D
					if dmi.mesh != null:
						var da: AABB = dmi.mesh.get_aabb()
						var is_left: bool = (da.position.x + da.size.x * 0.5) < 0.0
						var hinge_x: float = da.position.x if is_left else (da.position.x + da.size.x)
						var hinge_z: float = da.position.z + da.size.z * 0.5
						var hpiv := Node3D.new()
						hpiv.position = Vector3(hinge_x, 0.0, hinge_z)
						var dpar := dmi.get_parent()
						dpar.add_child(hpiv)
						dpar.remove_child(dmi)
						hpiv.add_child(dmi)
						dmi.position -= Vector3(hinge_x, 0.0, hinge_z)
						hpiv.rotation_degrees.y = -160.0 if is_left else 160.0
			# Warm-lit walkable interior wood floor, outer-wall colliders (open doorway), & lantern
			var barn_floor := MeshInstance3D.new()
			var bf_mesh := BoxMesh.new()
			bf_mesh.size = Vector3(7.2, 0.14, 7.4)
			barn_floor.mesh = bf_mesh
			barn_floor.material_override = _mat(Color(0.54, 0.36, 0.20), 0.78)
			barn_floor.position = Vector3(0.0, 0.10, 0.0)
			var bf_body := StaticBody3D.new()
			var bf_col := CollisionShape3D.new()
			var bf_shape := BoxShape3D.new()
			bf_shape.size = bf_mesh.size
			bf_col.shape = bf_shape
			bf_body.add_child(bf_col)
			barn_floor.add_child(bf_body)
			node.add_child(barn_floor)
			# Outer-wall colliders only (left, right, back) so interior space is 100% unobstructed
			var wall_body := StaticBody3D.new()
			for wspec in [
				[Vector3(-3.75, 1.5, 0.0), Vector3(0.25, 3.0, 7.6)],
				[Vector3(3.75, 1.5, 0.0), Vector3(0.25, 3.0, 7.6)],
				[Vector3(0.0, 1.5, -3.85), Vector3(7.6, 3.0, 0.25)],
			]:
				var wcol := CollisionShape3D.new()
				var wshape := BoxShape3D.new()
				wshape.size = wspec[1]
				wcol.shape = wshape
				wcol.position = wspec[0]
				wall_body.add_child(wcol)
			node.add_child(wall_body)
			var barn_lamp := OmniLight3D.new()
			barn_lamp.light_color = Color(1.0, 0.86, 0.58)
			barn_lamp.light_energy = 2.4
			barn_lamp.omni_range = 6.0
			barn_lamp.position = Vector3(0.0, 2.6, 0.6)
			node.add_child(barn_lamp)
		return holder

	if kind.begins_with("barn_"):
		var tier: int = int(kind.trim_prefix("barn_"))
		var rust_pipe_m := _mat(Color(0.62, 0.30, 0.18), 0.55, 0.25)
		var steel_m := _mat(Color(0.28, 0.30, 0.34), 0.42, 0.60)
		var wire_m := _mat(Color(0.10, 0.11, 0.13), 0.72, 0.10)
		var hazard_m := _mat(Color(0.92, 0.74, 0.16), 0.50, 0.15)
		var tin_m := _mat(Color(0.54, 0.57, 0.60), 0.52, 0.45)
		var barn_wood_m := _mat(Color(0.46, 0.26, 0.16), 0.85, 0.0)
		var bio_pipe_m := _mat(Color(0.22, 0.78, 0.36), 0.35, 0.10)
		var propane_pipe_m := _mat(Color(0.84, 0.26, 0.18), 0.40, 0.25)

		# T1: Humble starter barn (doors & loft windows swung open, real interior visible!) + Farmer standing at corner for scale only (Farmer stays 1.65m human scale while barn_grp scales 2x)
		place.call(p_kept + "Barn.obj", Vector3(0.0, 0.0, 0.3), Vector3.ZERO, 4.9, "open_barn_doors")
		place.call(p_nat + "Clover_1.gltf", Vector3(1.1, 0.0, -2.2), Vector3.ZERO, 0.85)

		# T2: Noticeable homestead upgrade: fenced front paddock, porch overhang, stepped-out stone well & hay/pallet stack
		if tier >= 2:
			place.call(p_kept + "Fence.obj", Vector3(-2.1, 0.0, -2.95), Vector3.ZERO, 1.9)
			place.call(p_kept + "Fence.obj", Vector3(2.1, 0.0, -2.95), Vector3.ZERO, 1.9)
			place.call(p_kept + "Fence2.obj", Vector3(2.85, 0.0, -1.6), Vector3(0.0, 90.0, 0.0), 1.8)
			place.call(p_kept + "Well.obj", Vector3(-2.65, 0.0, -2.55), Vector3(0.0, 20.0, 0.0), 0.85)
			place.call(p_toon + "Environment/glTF/Pallet.gltf", Vector3(1.35, 0.0, -2.15), Vector3(0.0, 12.0, 0.0), 1.4)
			place.call(p_kept + "Rope_1.gltf", Vector3(-1.35, 0.0, -2.2), Vector3.ZERO, 1.0)
			place.call(p_toon + "Environment/glTF/TrashContainer_Open.gltf", Vector3(1.95, 0.0, 3.10), Vector3(0.0, -15.0, 0.0), 1.85)

		# T3: Full-height Grain Silo + elevated chute bridge + exterior breezeway + rear loading porch (zero interior intrusion)
		if tier >= 3:
			place.call(p_kept + "Silo_House.obj", Vector3(-3.15, 0.0, 0.55), Vector3(0.0, 15.0, 0.0), 4.4)
			place.call(p_kept + "Prop_Drain.gltf", Vector3(-1.85, 0.0, -2.05), Vector3.ZERO, 1.25)
			var silo_breezeway := _make_box(Vector3(0.55, 1.35, 0.95), barn_wood_m)
			silo_breezeway.position = Vector3(-2.60, 0.68, 0.45)
			root.add_child(silo_breezeway)
			var chute := _make_box(Vector3(1.5, 0.52, 0.62), tin_m)
			chute.position = Vector3(-2.25, 2.55, 0.45)
			chute.rotation_degrees = Vector3(0.0, 0.0, -16.0)
			root.add_child(chute)
			var rear_porch := _make_box(Vector3(2.4, 0.24, 1.15), barn_wood_m)
			rear_porch.position = Vector3(0.0, 0.12, 3.05)
			root.add_child(rear_porch)
			place.call(p_scifi + "Prop_Barrel1.gltf", Vector3(0.65, 0.24, 3.15), Vector3.ZERO, 0.95)

		# T4: Growing Side Lean-To Workshop Room outside the right wall + rear exhaust manifold + underground feed pipe
		if tier >= 4:
			var shed_body := _make_box(Vector3(1.85, 1.55, 2.55), barn_wood_m)
			shed_body.position = Vector3(3.25, 0.78, 0.25)
			root.add_child(shed_body)
			var shed_roof := _make_box(Vector3(2.15, 0.14, 2.8), tin_m)
			shed_roof.position = Vector3(3.30, 1.68, 0.25)
			shed_roof.rotation_degrees = Vector3(0.0, 0.0, -16.0)
			root.add_child(shed_roof)
			place.call(p_kept + "Prop_ACUnit.gltf", Vector3(4.15, 0.45, 0.1), Vector3(0.0, -90.0, 0.0), 1.15)
			place.call(p_kept + "Prop_ACUnit.gltf", Vector3(-0.75, 0.24, 3.05), Vector3(0.0, 180.0, 0.0), 1.1)
			place.call(p_cp + "Platforms/Pipe_1.gltf", Vector3(-1.65, -0.20, -1.45), Vector3(68.0, 20.0, 0.0), 2.1)
			var t4_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-1.75, 0.0, -1.55),
				Vector3(-2.15, 1.25, -0.85),
				Vector3(-2.55, 2.05, 0.15),
			]), 0.11, rust_pipe_m, 10, 8)
			root.add_child(t4_pipe)

		# T5: Weather vane propeller Windmill placed on roof ridge (1.5x barn height) + front-right ChickenCoop annex + rear fence pen
		if tier >= 5:
			place.call(p_kept + "Windmill.obj", Vector3(0.0, 2.35, 1.25), Vector3(0.0, 0.0, 0.0), 3.1, "spin_blades")
			place.call(p_kept + "ChickenCoop.obj", Vector3(2.35, 0.0, -1.85), Vector3(0.0, -18.0, 0.0), 2.05)
			place.call(p_kept + "Fence.obj", Vector3(0.85, 0.0, 3.05), Vector3.ZERO, 1.9)
			place.call(p_nat + "CommonTree_2.gltf", Vector3(-3.15, 0.0, 2.35), Vector3.ZERO, 3.0)
			place.call(p_scifi + "Prop_Barrel2_Open.gltf", Vector3(1.45, 0.0, -2.25), Vector3.ZERO, 1.2)
			place.call(p_kept + "Details_Pipes_Medium.obj", Vector3(1.55, 2.65, -0.45), Vector3(0.0, 90.0, 0.0), 2.1)

		# T6: Elevated Steel-Truss Side Lab Room + rear catwalk deck + GIANT Glowing Green Vat with giant pipes
		if tier >= 6:
			# Cantilevered side platform room with diagonal support struts and enclosed hall back into barn
			place.call(p_cp + "Platforms/Platform_2x2.gltf", Vector3(3.15, 1.85, 0.35), Vector3(0.0, 0.0, -3.0), 2.6)
			place.call(p_cp + "Platforms/Platform_2x1_Empty.gltf", Vector3(-0.35, 1.45, 2.35), Vector3.ZERO, 2.2)
			place.call(p_cp + "Platforms/Support_Long.gltf", Vector3(2.45, 0.95, 0.35), Vector3(0.0, 0.0, -28.0), 2.3)
			var hall_conn := _make_box(Vector3(0.95, 1.05, 1.25), tin_m)
			hall_conn.position = Vector3(2.85, 2.25, 0.35)
			root.add_child(hall_conn)
			# GIANT glowing green vat on reinforced concrete cradle + giant pipes terminating at outer barn wall
			var vat_pad := _make_box(Vector3(1.85, 0.32, 1.85), steel_m)
			vat_pad.position = Vector3(2.95, 0.16, -0.85)
			root.add_child(vat_pad)
			place.call(p_scifi + "Prop_HealthPack_Tube.gltf", Vector3(2.95, 0.30, -0.85), Vector3.ZERO, 3.6)
			var vat_top_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(2.95, 3.55, -0.85),
				Vector3(2.75, 4.15, -0.45),
				Vector3(2.25, 3.85, 0.10),
				Vector3(1.95, 3.35, 0.30),
			]), 0.18, bio_pipe_m, 14, 10)
			root.add_child(vat_top_pipe)
			var vat_low_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(2.75, 1.10, -0.85),
				Vector3(2.55, 0.95, -0.55),
				Vector3(2.35, 1.15, -0.15),
			]), 0.14, steel_m, 10, 8)
			root.add_child(vat_low_pipe)
			place.call(p_kept + "Details_Pipes_Long.obj", Vector3(2.35, -0.30, -1.65), Vector3(76.0, 0.0, 12.0), 2.8)

		# T7: Cantilevered Roof Dormer Room + rear generator shed + GIANT Propane Tank with giant feed pipes + sagging wires
		if tier >= 7:
			# Upper dormer room growing out of the barn roof on steel stilts
			place.call(p_toon + "Environment/glTF/Container_Small.gltf", Vector3(-0.35, 2.75, 0.35), Vector3(0.0, 8.0, 4.0), 3.3)
			place.call(p_toon + "Environment/glTF/Container_Small.gltf", Vector3(1.15, 0.0, 2.85), Vector3(0.0, 12.0, 0.0), 2.4)
			place.call(p_cp + "Platforms/Support.gltf", Vector3(-2.45, 2.35, -0.45), Vector3.ZERO, 1.65)
			place.call(p_cp + "Platforms/Computer_Large.gltf", Vector3(1.85, 0.0, -2.55), Vector3.ZERO, 1.65)
			# GIANT Propane Tank on left flank with giant red/brass pipes terminating at outer wall
			var tank_cradle := _make_box(Vector3(1.9, 0.34, 1.9), steel_m)
			tank_cradle.position = Vector3(-2.95, 0.17, -1.75)
			root.add_child(tank_cradle)
			place.call(p_toon + "Environment/glTF/GasTank.gltf", Vector3(-2.95, 0.32, -1.75), Vector3(0.0, 25.0, 0.0), 3.4)
			var propane_main := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-2.85, 2.85, -1.65),
				Vector3(-2.55, 3.45, -1.05),
				Vector3(-2.15, 3.25, -0.25),
				Vector3(-1.65, 3.05, 0.25),
			]), 0.16, propane_pipe_m, 14, 10)
			root.add_child(propane_main)
			var propane_low := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-2.75, 1.15, -1.65),
				Vector3(-2.55, 0.85, -1.05),
				Vector3(-2.35, 0.95, -0.35),
			]), 0.12, rust_pipe_m, 10, 8)
			root.add_child(propane_low)
			# Sagging power wires & cable bundle
			place.call(p_cp + "Platforms/Cable_Long.gltf", Vector3(1.6, -0.05, -1.2), Vector3(15.0, 45.0, 0.0), 2.4)
			var wire_t7 := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-2.6, 3.5, 0.55),
				Vector3(-1.3, 2.9, 0.25),
				Vector3(0.0, 3.3, 0.35),
				Vector3(1.6, 2.7, 0.35),
				Vector3(3.0, 2.5, 0.35),
			]), 0.04, wire_m, 16, 6)
			root.add_child(wire_t7)

		# T8: Second Silo + Sky-Bridge Wing Room + AC cooling bank + pipes & wires everywhere
		if tier >= 8:
			place.call(p_kept + "Silo_House.obj", Vector3(2.85, 0.0, 2.25), Vector3(0.0, -20.0, 0.0), 4.9)
			place.call(p_toon + "Environment/glTF/Container_Long.gltf", Vector3(0.95, 3.65, 0.55), Vector3(-3.0, 12.0, -4.0), 4.5)
			place.call(p_cp + "Platforms/Support_Long.gltf", Vector3(2.35, 2.25, 0.55), Vector3(0.0, 0.0, 24.0), 2.8)
			place.call(p_cp + "Platforms/AC_Stacked.gltf", Vector3(-2.75, 1.75, -0.35), Vector3(0.0, 90.0, 5.0), 2.2)
			place.call(p_kept + "RoofTile_Pipes1.obj", Vector3(0.85, 3.10, 0.35), Vector3.ZERO, 2.6)
			place.call(p_kept + "RoofTile_Pipes1.obj", Vector3(-0.85, 3.10, 0.35), Vector3(0.0, 180.0, 0.0), 2.6)
			var silo_bridge_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-2.55, 4.15, 0.55),
				Vector3(-0.95, 4.95, 0.95),
				Vector3(1.15, 4.85, 1.55),
				Vector3(2.75, 4.35, 2.15),
			]), 0.14, hazard_m, 16, 8)
			root.add_child(silo_bridge_pipe)
			var extra_wire_a := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-2.95, 3.05, -1.75),
				Vector3(-1.45, 2.25, -1.15),
				Vector3(0.55, 2.55, -0.95),
				Vector3(2.95, 3.15, -0.85),
			]), 0.038, wire_m, 16, 6)
			root.add_child(extra_wire_a)

		# T9: WaterTower + HIGH Steel Lattice Comms Tower on top of pink container with rotating Satellite Dish + spinning Antenna
		if tier >= 9:
			place.call(p_kept + "WaterTower.obj", Vector3(-2.95, 0.0, 2.25), Vector3.ZERO, 5.1)
			# Tall lattice comms tower rising from top of the pink Container_Long with rotating Satellite Dish high on top!
			var tower_x: float = 0.65
			var tower_z: float = 0.55
			for dx in [-0.30, 0.30]:
				for dz in [-0.30, 0.30]:
					var leg := _make_cyl(0.055, 0.075, 3.2, steel_m)
					leg.position = Vector3(tower_x + dx, 6.25, tower_z + dz)
					root.add_child(leg)
			for ring_y in [5.25, 6.25, 7.25]:
				var brace := _make_box(Vector3(0.72, 0.09, 0.72), hazard_m)
				brace.position = Vector3(tower_x, ring_y, tower_z)
				root.add_child(brace)
			var tower_cap := _make_box(Vector3(1.15, 0.16, 1.15), steel_m)
			tower_cap.position = Vector3(tower_x, 7.85, tower_z)
			root.add_child(tower_cap)
			place.call(p_scifi + "Prop_SatelliteDish.gltf", Vector3(tower_x, 7.92, tower_z), Vector3(0.0, 25.0, 0.0), 2.35, "spin_y_slow")
			place.call(p_cp + "Platforms/Antenna_2.gltf", Vector3(-1.55, 5.15, 0.55), Vector3.ZERO, 2.3, "spin_y")
			place.call(p_toon + "Environment/glTF/ExplodingBarrel_Spilled.gltf", Vector3(0.85, 0.0, -2.75), Vector3.ZERO, 1.4)
			place.call(p_cp + "Platforms/Pipe_Corner.gltf", Vector3(-0.85, -0.30, -2.35), Vector3(72.0, -25.0, 0.0), 2.5)
			var tower_wire := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(tower_x, 7.65, tower_z),
				Vector3(-1.45, 5.95, 1.45),
				Vector3(-2.95, 4.55, 2.25),
			]), 0.036, wire_m, 14, 6)
			root.add_child(tower_wire)
			var tower_wire_r := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(tower_x, 7.65, tower_z),
				Vector3(0.15, 6.15, 0.65),
				Vector3(-1.55, 5.15, 0.55),
			]), 0.036, wire_m, 14, 6)
			root.add_child(tower_wire_r)

		# T10: Full Endgame Dystopian Sci-Fi Fortress Barn (1.5x larger animated TowerWindmill rotated 180 deg facing back, Turrets, 1 slow-rotating Orb)
		if tier >= 10:
			place.call(p_kept + "TowerWindmill.obj", Vector3(-0.65, 0.0, 4.35), Vector3(0.0, 165.0, 0.0), 8.7, "spin_blades")
			var tw_breezeway := _make_box(Vector3(1.15, 1.35, 1.10), steel_m)
			tw_breezeway.position = Vector3(-0.35, 0.68, 3.25)
			root.add_child(tw_breezeway)
			place.call(p_cp + "Enemies/Turret_Teleporter.gltf", Vector3(2.35, 0.0, -3.15), Vector3.ZERO, 2.15, "spin_y")
			place.call(p_cp + "Enemies/Turret_GunDouble.gltf", Vector3(-2.45, 4.35, 0.55), Vector3.ZERO, 1.85, "spin_y")
			place.call(p_cp + "Enemies/Turret_Cannon.gltf", Vector3(1.25, 5.05, 0.65), Vector3.ZERO, 1.95, "spin_y")
			# Strictly ONE slow-rotating floating orb patrolling above the fortress barn
			place.call(p_scifi + "Enemy_EyeDrone.gltf", Vector3(0.35, 5.95, -1.25), Vector3.ZERO, 1.45, "hover_bob")
			place.call(p_cp + "Platforms/Sign_1.gltf", Vector3(0.0, 2.75, -1.55), Vector3.ZERO, 1.75)
			place.call(p_cp + "Platforms/Sign_Corner_Hazard.gltf", Vector3(2.95, 2.85, -0.35), Vector3(0.0, -25.0, 0.0), 1.35)
			place.call(p_cp + "Platforms/Pipe_Corner_2.gltf", Vector3(-2.15, 2.95, -0.95), Vector3(0.0, 35.0, 0.0), 2.1)
			var endgame_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-0.65, 6.25, 3.65),
				Vector3(0.25, 6.85, 2.15),
				Vector3(0.65, 6.45, 0.55),
			]), 0.13, bio_pipe_m, 16, 8)
			root.add_child(endgame_pipe)
			var endgame_wire := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-0.65, 6.95, 3.65),
				Vector3(0.15, 5.85, 1.85),
				Vector3(0.65, 7.65, 0.55),
			]), 0.04, wire_m, 16, 6)
			root.add_child(endgame_wire)
		# Scale the entire barn + accessories 2.0x
		var barn_grp := Node3D.new()
		barn_grp.scale = Vector3(2.0, 2.0, 2.0)
		for ch_b in root.get_children():
			root.remove_child(ch_b)
			barn_grp.add_child(ch_b)
		root.add_child(barn_grp)
	elif kind.begins_with("still_"):
		var tier: int = int(kind.trim_prefix("still_"))
		var copper_m := _mat(Color(0.84, 0.46, 0.22), 0.34, 0.18)
		var brass_m := _mat(Color(0.88, 0.72, 0.30), 0.30, 0.20)
		var bio_pipe_m := _mat(Color(0.22, 0.78, 0.36), 0.35, 0.10)
		var steel_m := _mat(Color(0.28, 0.30, 0.34), 0.42, 0.60)
		var hazard_m := _mat(Color(0.92, 0.74, 0.16), 0.50, 0.15)
		# T1 Base: Silo boiler + tight cluster of copper swan-neck pipe & collection barrels (NO pallet, NO green vat at T1; Farmer stays 1.65m human scale)
		place.call(p_kept + "Silo_House.obj", Vector3(-0.75, 0.0, 0.35), Vector3.ZERO, 4.6)
		place.call(p_scifi + "Prop_Barrel2_Open.gltf", Vector3(0.85, 0.0, 0.05), Vector3.ZERO, 1.2)
		place.call(p_scifi + "Prop_Barrel1.gltf", Vector3(0.45, 0.0, -0.85), Vector3.ZERO, 1.1)
		place.call(p_kept + "Prop_Drain.gltf", Vector3(0.15, -0.18, -1.25), Vector3.ZERO, 1.15)
		place.call(p_kept + "Rope_1.gltf", Vector3(-1.35, 0.0, -1.25), Vector3.ZERO, 0.48)
		var still_farmer: Node3D = place.call(p_kept + "Farmer.gltf", Vector3(-5.2, 0.0, -4.0), Vector3(0.0, 15.0, 0.0), 1.65) as Node3D
		var swan_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([
			Vector3(-0.70, 2.85, 0.35),
			Vector3(-0.35, 3.22, 0.31),
			Vector3(0.12, 3.26, 0.24),
			Vector3(0.55, 2.82, 0.15),
			Vector3(0.78, 2.05, 0.09),
			Vector3(0.85, 1.05, 0.05),
		]), 0.12, copper_m, 24, 14)
		root.add_child(swan_pipe)
		var spout_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([
			Vector3(0.85, 0.55, 0.05),
			Vector3(0.65, 0.52, -0.45),
			Vector3(0.45, 0.45, -0.80),
		]), 0.075, brass_m, 14, 10)
		root.add_child(spout_pipe)
		# T2: Double Silo + Pressure Gauge + Glass Sight-Tube Window + Adjacent Green Vat
		if tier >= 2:
			place.call(p_kept + "Silo_House.obj", Vector3(-2.15, 0.0, 0.55), Vector3(0.0, 12.0, 0.0), 4.2)
			place.call(p_scifi + "Prop_HealthPack_Tube.gltf", Vector3(1.65, 0.0, 0.35), Vector3.ZERO, 2.35)
			place.call(p_cp + "Platforms/Pipe_1.gltf", Vector3(-1.45, 1.35, 0.45), Vector3(0.0, 90.0, 0.0), 1.7)
			# Brass pressure gauge mounted on front of main silo
			var gauge: Dictionary = ArtKit3D.make_gauge_dial(0.28, brass_m, _mat(Color(0.96, 0.94, 0.86), 0.7), _mat(Color(0.86, 0.16, 0.12), 0.4))
			var g_root: Node3D = gauge["root"]
			g_root.position = Vector3(-0.75, 2.15, -0.48)
			g_root.rotation_degrees = Vector3(0.0, 180.0, 0.0)
			root.add_child(g_root)
			# Glass sight-tube window on front of main silo showing glowing fermenting brew inside
			var sight_glass := _make_cyl(0.22, 0.22, 1.15, ArtKit3D.make_glass_mat(Color(0.68, 0.96, 0.82, 0.42)))
			sight_glass.position = Vector3(-0.75, 1.25, -0.46)
			root.add_child(sight_glass)
			var brew_m := StandardMaterial3D.new()
			brew_m.albedo_color = Color(0.32, 0.92, 0.38)
			brew_m.roughness = 0.25
			brew_m.emission_enabled = true
			brew_m.emission = Color(0.28, 0.88, 0.34)
			brew_m.emission_energy_multiplier = 1.2
			var sight_brew := _make_cyl(0.16, 0.16, 0.85, brew_m)
			sight_brew.position = Vector3(-0.75, 1.12, -0.46)
			root.add_child(sight_brew)
			for ring_y in [0.70, 1.80]:
				var cap_r := _make_cyl(0.25, 0.25, 0.08, brass_m)
				cap_r.position = Vector3(-0.75, ring_y, -0.46)
				root.add_child(cap_r)
			var vat_feed := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-0.75, 2.35, 0.35),
				Vector3(0.45, 2.65, 0.35),
				Vector3(1.65, 2.25, 0.35),
			]), 0.11, bio_pipe_m, 16, 10)
			root.add_child(vat_feed)
			var silo2_feed := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-2.15, 2.75, 0.55),
				Vector3(-1.45, 3.05, 0.45),
				Vector3(-0.75, 2.75, 0.35),
			]), 0.10, copper_m, 14, 10)
			root.add_child(silo2_feed)
		# T3: NO propane tank; Taller WaterTower; Swapped green vats (LARGER in back, smaller in front) + giant pipe bridges
		if tier >= 3:
			place.call(p_kept + "WaterTower.obj", Vector3(0.15, 0.0, 2.55), Vector3.ZERO, 7.4)
			place.call(p_scifi + "Prop_HealthPack_Tube.gltf", Vector3(2.25, 0.0, 1.35), Vector3.ZERO, 3.3)
			place.call(p_scifi + "Prop_HealthPack_Tube.gltf", Vector3(1.85, 0.0, -0.85), Vector3.ZERO, 2.1)
			place.call(p_cp + "Platforms/AC_Stacked.gltf", Vector3(-2.35, 0.0, -1.65), Vector3(0.0, 25.0, 0.0), 2.4)
			place.call(p_toon + "Environment/glTF/ExplodingBarrel_Spilled.gltf", Vector3(1.45, 0.0, -1.85), Vector3(0.0, 25.0, 0.0), 1.45)
			place.call(p_kept + "Details_Pipes_Long.obj", Vector3(-0.15, 0.85, -1.15), Vector3(0.0, 90.0, 0.0), 2.8)
			place.call(p_cp + "Platforms/Pipe_Corner.gltf", Vector3(2.15, 1.45, 0.85), Vector3(0.0, -45.0, 0.0), 2.1)
			var overhead_loop := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-2.15, 3.55, 0.55),
				Vector3(-0.85, 5.45, 1.65),
				Vector3(0.15, 5.25, 2.55),
				Vector3(1.45, 4.15, 1.85),
				Vector3(2.25, 2.85, 1.35),
			]), 0.14, steel_m, 20, 10)
			root.add_child(overhead_loop)
			var vat_bridge := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-2.35, 1.95, -1.65),
				Vector3(-0.45, 3.35, -0.95),
				Vector3(1.25, 3.05, -0.85),
				Vector3(1.85, 1.95, -0.85),
			]), 0.13, hazard_m, 18, 10)
			root.add_child(vat_bridge)
			var cooler_return := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(2.25, 1.45, 1.35),
				Vector3(1.95, 1.65, 0.75),
				Vector3(1.65, 1.20, 0.35),
			]), 0.10, brass_m, 12, 8)
			root.add_child(cooler_return)
		# Scale fermenter building + pipes 2.0x while keeping Farmer at 1.65m human scale
		var still_grp := Node3D.new()
		still_grp.scale = Vector3(2.0, 2.0, 2.0)
		for ch_s in root.get_children():
			if ch_s != still_farmer:
				root.remove_child(ch_s)
				still_grp.add_child(ch_s)
		root.add_child(still_grp)
	elif kind.begins_with("dock_"):
		var tier: int = int(kind.trim_prefix("dock_"))
		# T1 Base: Raised dock + ramp + clear conveyor intake lane + symmetric pallet stack + wide gantry crane (no truck collision) + open-bed truck
		var concrete_m := _mat(Color(0.56, 0.56, 0.54), 0.88)
		var deck_wood_m := _mat(Color(0.52, 0.36, 0.22), 0.84)
		var pallet_wood_m := _mat(Color(0.68, 0.50, 0.30), 0.82)
		var steel_m := _mat(Color(0.24, 0.26, 0.28), 0.45)
		var hazard_m := _mat(Color(0.92, 0.74, 0.16), 0.55)
		var apron_m := _mat(Color(0.22, 0.23, 0.25), 0.94)
		var cab_m := _mat(Color(0.76, 0.22, 0.18), 0.48, 0.18)
		var glass_m := _mat(Color(0.45, 0.70, 0.85), 0.15, 0.2)
		var tire_m := _mat(Color(0.11, 0.11, 0.12), 0.86)
		var make_sym_pallet := func(pos_v: Vector3, rot_y: float = 0.0) -> Node3D:
			var pal := Node3D.new()
			pal.position = pos_v
			pal.rotation_degrees = Vector3(0.0, rot_y, 0.0)
			for sy in [-0.055, 0.055]:
				for sz in [-0.42, 0.0, 0.42]:
					var slat := _make_box(Vector3(1.35, 0.035, 0.26), pallet_wood_m)
					slat.position = Vector3(0.0, sy, sz)
					pal.add_child(slat)
			for rx in [-0.52, 0.0, 0.52]:
				var runner := _make_box(Vector3(0.12, 0.08, 1.15), pallet_wood_m)
				runner.position = Vector3(rx, 0.0, 0.0)
				pal.add_child(runner)
			root.add_child(pal)
			return pal
		# Raised dock foundation + timber deck
		var dock_base := _make_box(Vector3(5.8, 0.68, 3.2), concrete_m)
		dock_base.position = Vector3(-0.3, 0.34, 0.9)
		root.add_child(dock_base)
		var dock_top := _make_box(Vector3(5.9, 0.08, 3.3), deck_wood_m)
		dock_top.position = Vector3(-0.3, 0.72, 0.9)
		root.add_child(dock_top)
		var bumper := _make_box(Vector3(5.95, 0.12, 0.12), hazard_m)
		bumper.position = Vector3(-0.3, 0.68, -0.74)
		root.add_child(bumper)
		# Clear marked conveyor intake lane & chute on the rear-right edge of the dock
		var conv_lane := _make_box(Vector3(1.25, 0.04, 1.85), apron_m)
		conv_lane.position = Vector3(1.95, 0.77, 1.55)
		root.add_child(conv_lane)
		for cx_rail in [1.32, 2.58]:
			var c_rail := _make_box(Vector3(0.08, 0.18, 1.95), hazard_m)
			c_rail.position = Vector3(cx_rail, 0.86, 1.55)
			root.add_child(c_rail)
		# Sloped ramp on the right side
		var ramp := _make_box(Vector3(2.1, 0.14, 1.65), concrete_m)
		ramp.position = Vector3(3.45, 0.38, 0.4)
		ramp.rotation_degrees = Vector3(0.0, 0.0, -19.5)
		root.add_child(ramp)
		# Marked loading bay apron + Open-Bed Farm Cargo Truck backed cleanly between gantry legs
		var bay := _make_box(Vector3(5.6, 0.03, 2.8), apron_m)
		bay.position = Vector3(-0.2, 0.02, -2.35)
		root.add_child(bay)
		var truck := Node3D.new()
		truck.position = Vector3(0.15, 0.0, -2.35)
		root.add_child(truck)
		var t_chassis := _make_box(Vector3(4.1, 0.24, 1.55), steel_m)
		t_chassis.position = Vector3(0.0, 0.42, 0.0)
		truck.add_child(t_chassis)
		var t_cab := _make_box(Vector3(1.35, 1.25, 1.55), cab_m)
		t_cab.position = Vector3(-1.35, 1.08, 0.0)
		truck.add_child(t_cab)
		var t_windshield := _make_box(Vector3(0.12, 0.55, 1.32), glass_m)
		t_windshield.position = Vector3(-2.00, 1.32, 0.0)
		truck.add_child(t_windshield)
		# Open flatbed at the back of the truck (right under the gantry!)
		var t_bed := _make_box(Vector3(2.65, 0.14, 1.68), deck_wood_m)
		t_bed.position = Vector3(0.68, 0.62, 0.0)
		truck.add_child(t_bed)
		for side_z in [-0.80, 0.80]:
			var s_rail := _make_box(Vector3(2.65, 0.28, 0.08), hazard_m)
			s_rail.position = Vector3(0.68, 0.82, side_z)
			truck.add_child(s_rail)
		for wx in [-1.45, 0.25, 1.45]:
			for wz in [-0.78, 0.78]:
				var wheel := _make_cyl(0.32, 0.32, 0.22, tire_m)
				wheel.rotation_degrees = Vector3(90.0, 0.0, 0.0)
				wheel.position = Vector3(wx, 0.32, wz)
				truck.add_child(wheel)
		# Wide 2x Larger Scaffolding Gantry Crane clear of the truck & cab
		var crane := Node3D.new()
		crane.position = Vector3(0.35, 0.0, 0.0)
		root.add_child(crane)
		for sx in [-3.15, 3.15]:
			place.call(p_cp + "Platforms/Support_Long.gltf", Vector3(0.35 + sx, 0.74, 1.75), Vector3.ZERO, 5.4)
			place.call(p_cp + "Platforms/Support_Long.gltf", Vector3(0.35 + sx, 0.0, -3.95), Vector3.ZERO, 6.2)
		var top_bridge := _make_box(Vector3(6.65, 0.36, 0.36), hazard_m)
		top_bridge.position = Vector3(0.0, 6.15, 1.65)
		crane.add_child(top_bridge)
		var front_bridge := _make_box(Vector3(6.65, 0.36, 0.36), hazard_m)
		front_bridge.position = Vector3(0.0, 6.15, -3.85)
		crane.add_child(front_bridge)
		var rail_l := _make_box(Vector3(0.28, 0.36, 5.8), hazard_m)
		rail_l.position = Vector3(-3.15, 6.15, -1.1)
		crane.add_child(rail_l)
		var rail_r := _make_box(Vector3(0.28, 0.36, 5.8), hazard_m)
		rail_r.position = Vector3(3.15, 6.15, -1.1)
		crane.add_child(rail_r)
		var gantry_beam := _make_box(Vector3(6.6, 0.32, 0.42), steel_m)
		gantry_beam.position = Vector3(0.0, 6.38, 0.45)
		crane.add_child(gantry_beam)
		var trolley := Node3D.new()
		trolley.position = Vector3(0.10, 6.20, 0.45)
		crane.add_child(trolley)
		var cable := _make_cyl(0.04, 0.04, 3.6, steel_m)
		cable.position = Vector3(0.0, -1.8, 0.0)
		trolley.add_child(cable)
		var hook_blk := _make_box(Vector3(0.42, 0.42, 0.42), hazard_m)
		hook_blk.position = Vector3(0.0, -3.6, 0.0)
		trolley.add_child(hook_blk)
		# Stack of 4 symmetric double-faced pallets + active flipping pallet & crate
		for pi in 4:
			make_sym_pallet.call(Vector3(-1.45, 0.83 + float(pi) * 0.16, 0.45), float(pi) * 4.0)
		var active_pallet: Node3D = make_sym_pallet.call(Vector3(0.45, 0.83, 0.45), 0.0) as Node3D
		var active_crate: Node3D = place.call(p_scifi + "Prop_Crate.gltf", Vector3(0.45, 0.90, 0.45), Vector3.ZERO, 1.0) as Node3D
		_zoo_anim_actors.append({
			"kind": "dock_cycle",
			"beam": gantry_beam,
			"trolley": trolley,
			"cable": cable,
			"hook": hook_blk,
			"pallet": active_pallet,
			"crate": active_crate,
			"load_x": 0.45,
			"stack_x": -1.45,
			"truck_z": -2.35,
		})
		# Gas can & rope tucked off to the side of the dock, plus Farmer for scale
		place.call(p_toon + "Environment/glTF/GasCan.gltf", Vector3(-2.85, 0.74, 1.95), Vector3(0.0, 25.0, 0.0), 0.75)
		place.call(p_kept + "Rope_2.gltf", Vector3(-2.35, 0.74, 1.85), Vector3.ZERO, 0.95)
		place.call(p_kept + "Farmer.gltf", Vector3(-3.8, 0.0, -2.2), Vector3(0.0, 18.0, 0.0), 1.65)
		if tier >= 2:
			place.call(p_toon + "Environment/glTF/Container_Long.gltf", Vector3(-0.4, 0.0, 3.45), Vector3.ZERO, 5.2)
		if tier >= 3:
			# Dramatic freight terminal: double-stacked containers, dual floodlights, tarp cargo & cables
			place.call(p_toon + "Environment/glTF/Container_Small.gltf", Vector3(-0.4, 2.25, 3.45), Vector3(0.0, 4.0, 0.0), 3.6)
			place.call(p_cp + "Platforms/Light_Street_1.gltf", Vector3(3.15, 0.0, 2.35), Vector3.ZERO, 5.2)
			place.call(p_cp + "Platforms/Light_Street_1.gltf", Vector3(-3.65, 0.0, 2.35), Vector3(0.0, 180.0, 0.0), 5.2)
			place.call(p_cp + "Platforms/Sign_Corner_Hazard.gltf", Vector3(2.85, 0.74, -0.45), Vector3.ZERO, 1.3)
			place.call(p_toon + "Environment/glTF/Sign.gltf", Vector3(-3.45, 0.0, -1.65), Vector3.ZERO, 1.35)
			place.call(p_scifi + "Prop_Crate_Tarp_Large.gltf", Vector3(-1.85, 0.74, 1.65), Vector3.ZERO, 1.45)
			place.call(p_scifi + "Prop_Crate_Large.gltf", Vector3(0.65, 0.74, 1.55), Vector3(0.0, -15.0, 0.0), 1.3)
			var dock_wire := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-3.65, 4.65, 2.35),
				Vector3(-0.4, 5.45, 2.95),
				Vector3(3.15, 4.65, 2.35),
			]), 0.04, _mat(Color(0.10, 0.11, 0.13), 0.72), 16, 6)
			root.add_child(dock_wire)
	elif kind.begins_with("baler_"):
		var tier: int = int(kind.trim_prefix("baler_"))
		var cud_m := _mat(Color(0.46, 0.72, 0.22), 0.72, 0.05)
		# All-ZIP Cud Shredder & Baler: deliberate inline skid foundation + full 360 backside detail
		place.call(p_cp + "Platforms/Platform_4x1.gltf", Vector3(0.15, 0.35, 0.0), Vector3.ZERO, 4.4)
		for px in [-1.75, 0.15, 2.05]:
			place.call(p_cp + "Platforms/Support_Short.gltf", Vector3(px, 0.0, -0.45), Vector3.ZERO, 1.05)
			place.call(p_cp + "Platforms/Support_Short.gltf", Vector3(px, 0.0, 0.45), Vector3.ZERO, 1.05)
		place.call(p_cp + "Platforms/Platform_2x1_Empty.gltf", Vector3(1.55, 0.0, -1.25), Vector3.ZERO, 1.65)
		place.call(p_cp + "Platforms/Rail_Short.gltf", Vector3(1.55, 0.42, -1.85), Vector3.ZERO, 1.45)
		# Backside hydraulic pump, motor & maintenance manifold (Z > 0.65)
		place.call(p_toon + "Environment/glTF/GasTank.gltf", Vector3(-1.25, 0.0, 1.05), Vector3.ZERO, 1.65)
		place.call(p_kept + "Prop_ACUnit.gltf", Vector3(0.35, 0.0, 1.05), Vector3(0.0, 180.0, 0.0), 1.45)
		place.call(p_toon + "Environment/glTF/Tank.gltf", Vector3(1.55, 0.0, 1.05), Vector3(0.0, 90.0, 0.0), 1.55)
		place.call(p_cp + "Platforms/Pipe_Corner_2.gltf", Vector3(-0.45, 0.85, 0.95), Vector3(0.0, 180.0, 0.0), 1.45)
		place.call(p_cp + "Platforms/Sign_Small_2.gltf", Vector3(0.35, 1.05, 1.15), Vector3(0.0, 180.0, 0.0), 0.95)
		place.call(p_toon + "Environment/glTF/WaterTank_Floor.gltf", Vector3(-0.95, 0.55, 0.0), Vector3.ZERO, 2.2)
		place.call(p_cp + "Platforms/Rail_Long.gltf", Vector3(-0.95, 1.95, -0.85), Vector3.ZERO, 1.85)
		place.call(p_cp + "Platforms/Rail_Long.gltf", Vector3(-0.95, 1.95, 0.85), Vector3.ZERO, 1.85)
		# Dual counter-rotating shredder blade drums using BearTrap_Open + Knife_1 (no cogs)
		for rz in [-0.45, 0.45]:
			var blade_piv := Node3D.new()
			blade_piv.position = Vector3(-0.95, 1.65, rz)
			root.add_child(blade_piv)
			for bi in 4:
				var b_node: Node3D = place.call(p_toon + "Environment/glTF/BearTrap_Open.gltf", Vector3(-0.95, 1.65, rz), Vector3(0.0, 0.0, float(bi) * 90.0), 0.95) as Node3D
				if b_node != null:
					b_node.get_parent().remove_child(b_node)
					blade_piv.add_child(b_node)
					b_node.position = Vector3.ZERO
				var k_node: Node3D = place.call(p_toon + "Environment/glTF/Knife_1.gltf", Vector3(-0.95, 1.65, rz), Vector3(0.0, 90.0, float(bi) * 90.0 + 45.0), 0.95) as Node3D
				if k_node != null:
					k_node.get_parent().remove_child(k_node)
					blade_piv.add_child(k_node)
					k_node.position = Vector3.ZERO
			_zoo_anim_actors.append({"kind": "spin_z", "node": blade_piv, "speed": 3.4 if rz > 0.0 else -3.4})
		# Exiting compressed cud bales on WoodPlanks & Crate (no pallet)
		place.call(p_toon + "Environment/glTF/WoodPlanks.gltf", Vector3(1.15, 0.55, 0.0), Vector3.ZERO, 1.55)
		place.call(p_toon + "Environment/glTF/SackTrench_Small.gltf", Vector3(1.15, 0.72, 0.0), Vector3.ZERO, 1.35)
		place.call(p_cp + "Pickups and Objects/Lever.gltf", Vector3(-0.15, 0.55, -0.95), Vector3.ZERO, 0.85)
		place.call(p_kept + "Farmer.gltf", Vector3(-2.75, 0.0, -1.65), Vector3(0.0, 20.0, 0.0), 1.65)
		if tier >= 2:
			# Hydraulic press frame + reciprocating tank ram + control station + cables & pipes
			place.call(p_cp + "Platforms/Support_Long.gltf", Vector3(0.85, 0.55, -0.95), Vector3.ZERO, 2.55)
			place.call(p_cp + "Platforms/Support_Long.gltf", Vector3(0.85, 0.55, 0.95), Vector3.ZERO, 2.55)
			place.call(p_cp + "Platforms/Platform_2x1_Empty.gltf", Vector3(0.85, 2.85, 0.0), Vector3(0.0, 90.0, 0.0), 2.3)
			var ram: Node3D = place.call(p_cp + "Pickups and Objects/Pickup_Tank.gltf", Vector3(0.85, 2.05, 0.0), Vector3.ZERO, 1.15) as Node3D
			if ram != null:
				_zoo_anim_actors.append({"kind": "bob_y", "node": ram, "base_y": 2.05, "amp": 0.36, "speed": 2.6})
			place.call(p_cp + "Platforms/Computer_Large.gltf", Vector3(1.85, 0.55, -1.35), Vector3(0.0, -25.0, 0.0), 1.55)
			place.call(p_cp + "Platforms/TV_2.gltf", Vector3(1.85, 1.65, -1.35), Vector3(0.0, -25.0, 0.0), 0.95)
			var scr_tex: Texture2D = load("res://assets/models/kept_scifi_essentials/Textures/T_Trim_02_BaseColor.png") as Texture2D
			if scr_tex != null:
				var scr_q := MeshInstance3D.new()
				var qm := QuadMesh.new()
				qm.size = Vector2(0.72, 0.48)
				scr_q.mesh = qm
				var smat := StandardMaterial3D.new()
				smat.albedo_texture = scr_tex
				smat.albedo_color = Color(0.45, 0.92, 1.0)
				smat.emission_enabled = true
				smat.emission_texture = scr_tex
				smat.emission = Color(0.25, 0.78, 0.95)
				smat.emission_energy_multiplier = 0.85
				scr_q.material_override = smat
				scr_q.position = Vector3(1.85, 1.98, -1.55)
				scr_q.rotation_degrees = Vector3(0.0, 155.0, 0.0)
				root.add_child(scr_q)
			place.call(p_cp + "Platforms/Cable_Long.gltf", Vector3(0.85, 0.55, -1.15), Vector3(0.0, 25.0, 0.0), 1.8)
			place.call(p_cp + "Platforms/Pipe_1.gltf", Vector3(-0.15, 1.65, 1.05), Vector3(0.0, 90.0, 0.0), 1.8)
		if tier >= 3:
			# Mega Compactor: bio-vat exhaust + surge tank + double-faced pipe rack + floodlight
			place.call(p_scifi + "Prop_HealthPack_Tube.gltf", Vector3(-1.55, 0.55, 1.45), Vector3.ZERO, 2.8)
			place.call(p_toon + "Environment/glTF/Crate.gltf", Vector3(2.25, 0.55, 1.15), Vector3.ZERO, 1.35)
			place.call(p_kept + "Details_Pipes_Long.obj", Vector3(0.0, 2.35, 1.35), Vector3.ZERO, 2.6)
			place.call(p_cp + "Platforms/Cable_Thick.gltf", Vector3(1.35, 0.55, 1.05), Vector3(0.0, -35.0, 0.0), 1.9)
			place.call(p_cp + "Platforms/Light_Street_1.gltf", Vector3(2.65, 0.0, 1.65), Vector3(0.0, 180.0, 0.0), 4.6)
			var feed_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-1.55, 2.95, 1.45),
				Vector3(-0.95, 3.45, 0.75),
				Vector3(-0.95, 2.65, 0.0),
			]), 0.14, cud_m, 12, 8)
			root.add_child(feed_pipe)
	elif kind.begins_with("gen_"):
		var tier: int = int(kind.trim_prefix("gen_"))
		var plasma_m := StandardMaterial3D.new()
		plasma_m.albedo_color = Color(0.24, 0.92, 0.62)
		plasma_m.roughness = 0.20
		plasma_m.emission_enabled = true
		plasma_m.emission = Color(0.18, 0.95, 0.55)
		plasma_m.emission_energy_multiplier = 1.35
		# Bio-Gas Turbine Generator: stepped plinth foundation, smooth holed flywheel (no gear teeth), full backside
		place.call(p_cp + "Platforms/Platform_2x2_Empty.gltf", Vector3(-0.35, 0.0, 0.0), Vector3.ZERO, 2.95)
		place.call(p_cp + "Platforms/Platform_2x1_Empty.gltf", Vector3(-0.35, 0.0, 1.15), Vector3.ZERO, 2.35)
		for ax in [-1.55, 0.85]:
			place.call(p_cp + "Platforms/Support_Short.gltf", Vector3(ax, 0.0, -1.15), Vector3.ZERO, 1.05)
			place.call(p_cp + "Platforms/Support_Short.gltf", Vector3(ax, 0.0, 1.55), Vector3.ZERO, 1.05)
		place.call(p_cp + "Platforms/Rail_Long.gltf", Vector3(-0.35, 0.42, 1.85), Vector3.ZERO, 2.25)
		place.call(p_toon + "Environment/glTF/Container_Small.gltf", Vector3(-0.35, 0.55, 0.0), Vector3.ZERO, 2.4)
		place.call(p_toon + "Environment/glTF/Pipes.gltf", Vector3(-1.15, 1.95, -0.35), Vector3(0.0, 0.0, 90.0), 2.2)
		# Backside cooling, exhaust stack & junction box (Z < -0.65)
		place.call(p_kept + "Prop_ACUnit.gltf", Vector3(-0.35, 0.55, -1.05), Vector3(0.0, 180.0, 0.0), 1.55)
		place.call(p_cp + "Platforms/AC_Side.gltf", Vector3(0.75, 1.35, -0.95), Vector3(0.0, 180.0, 0.0), 1.55)
		place.call(p_cp + "Pickups and Objects/Lootbox.gltf", Vector3(-1.35, 0.55, -1.05), Vector3(0.0, 180.0, 0.0), 1.25)
		place.call(p_kept + "Details_Pipes_Medium.obj", Vector3(0.15, 2.05, -0.95), Vector3(0.0, 180.0, 0.0), 2.1)
		place.call(p_cp + "Platforms/Pipe_1.gltf", Vector3(-0.35, 2.95, 0.55), Vector3(0.0, 90.0, 0.0), 1.35)
		# Large toothless round flywheel disc with recessed lightening holes (Prop_Barrel1 flattened + Prop_Barrel2_Open hole ring + center hub)
		var fw_piv := Node3D.new()
		fw_piv.position = Vector3(-0.35, 3.25, 1.20)
		root.add_child(fw_piv)
		var fw_node: Node3D = place.call(p_scifi + "Prop_Barrel1.gltf", Vector3(-0.35, 3.25, 1.20), Vector3(90.0, 0.0, 0.0), 1.0) as Node3D
		if fw_node != null:
			fw_node.get_parent().remove_child(fw_node)
			fw_piv.add_child(fw_node)
			fw_node.position = Vector3(0.0, 0.0, -0.18)
			fw_node.scale = Vector3(5.2, 0.34, 5.2)
		for hi in 6:
			var ang: float = deg_to_rad(float(hi) * 60.0)
			var hx: float = cos(ang) * 1.12
			var hy: float = sin(ang) * 1.12
			var hole_ring: Node3D = place.call(p_scifi + "Prop_Barrel2_Open.gltf", Vector3.ZERO, Vector3(90.0, 0.0, 0.0), 1.0) as Node3D
			if hole_ring != null:
				hole_ring.get_parent().remove_child(hole_ring)
				fw_piv.add_child(hole_ring)
				hole_ring.position = Vector3(hx, hy, -0.20)
				hole_ring.scale = Vector3(0.95, 0.38, 0.95)
		var fw_hub: Node3D = place.call(p_cp + "Pickups and Objects/Pickup_Tank.gltf", Vector3(-0.35, 3.25, 1.20), Vector3(90.0, 0.0, 0.0), 1.25) as Node3D
		if fw_hub != null:
			fw_hub.get_parent().remove_child(fw_hub)
			fw_piv.add_child(fw_hub)
			fw_hub.position = Vector3(0.0, 0.0, 0.14)
		_zoo_anim_actors.append({"kind": "spin_z", "node": fw_piv, "speed": 4.2})
		place.call(p_kept + "Farmer.gltf", Vector3(2.45, 0.0, -1.75), Vector3(0.0, -20.0, 0.0), 1.65)
		if tier >= 2:
			# Secondary turbine tank + glowing plasma condenser core + computer + pipes/cables
			place.call(p_toon + "Environment/glTF/Tank.gltf", Vector3(1.25, 0.55, 0.0), Vector3(0.0, 90.0, 0.0), 1.9)
			place.call(p_scifi + "Prop_HealthPack_Tube.gltf", Vector3(1.25, 1.85, 0.0), Vector3.ZERO, 1.8)
			place.call(p_cp + "Platforms/Computer.gltf", Vector3(-1.95, 0.55, -1.05), Vector3(0.0, 30.0, 0.0), 1.45)
			place.call(p_cp + "Platforms/Pipe_Corner.gltf", Vector3(0.55, 1.85, -0.45), Vector3.ZERO, 1.65)
			place.call(p_cp + "Platforms/Cable_Long.gltf", Vector3(-1.25, 0.55, -1.05), Vector3(0.0, -20.0, 0.0), 1.85)
		if tier >= 3:
			# Overload Plant: WaterTank_Platform + AC cooling bank + double-faced pipes + floodlight (NO satellite)
			place.call(p_toon + "Environment/glTF/WaterTank_Platform.gltf", Vector3(0.65, 0.55, -0.85), Vector3.ZERO, 2.8)
			place.call(p_cp + "Platforms/AC_Stacked.gltf", Vector3(-2.15, 0.55, 0.85), Vector3(0.0, 90.0, 0.0), 2.1)
			place.call(p_kept + "Details_Pipes_Long.obj", Vector3(0.0, 2.45, 1.15), Vector3.ZERO, 2.5)
			place.call(p_cp + "Platforms/Cable_Thick.gltf", Vector3(1.35, 0.55, 0.95), Vector3(0.0, 35.0, 0.0), 1.9)
			place.call(p_cp + "Platforms/Light_Street_1.gltf", Vector3(2.45, 0.0, 1.45), Vector3(0.0, 180.0, 0.0), 4.6)
			var hv_arc := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-1.15, 3.05, -0.35),
				Vector3(-0.20, 3.85, -0.55),
				Vector3(0.65, 3.35, -0.85),
			]), 0.07, plasma_m, 12, 8)
			root.add_child(hv_arc)
	elif kind.begins_with("bottle_"):
		var tier: int = int(kind.trim_prefix("bottle_"))
		var steel_m := _mat(Color(0.62, 0.66, 0.72), 0.34, 0.70)
		var wire_m := _mat(Color(0.10, 0.11, 0.13), 0.72, 0.10)
		var brass_m := _mat(Color(0.88, 0.70, 0.26), 0.28, 0.25)
		var blarf_m := StandardMaterial3D.new()
		blarf_m.albedo_color = Color(0.28, 0.92, 0.34)
		blarf_m.roughness = 0.22
		blarf_m.emission_enabled = true
		blarf_m.emission = Color(0.20, 0.88, 0.28)
		blarf_m.emission_energy_multiplier = 0.75
		var glass_m := ArtKit3D.make_glass_mat(Color(0.72, 0.98, 0.86, 0.36))
		# Conveyor bed + legs + rubber conveyor belt + clear end-hookup dock box
		place.call(p_cp + "Platforms/Platform_4x1.gltf", Vector3(0.0, 0.55, 0.0), Vector3.ZERO, 4.6)
		var conv_belt := _make_box(Vector3(4.35, 0.09, 0.72), _mat(Color(0.14, 0.16, 0.19), 0.78, 0.12))
		conv_belt.position = Vector3(0.0, 0.92, 0.0)
		root.add_child(conv_belt)
		for rz in [-0.42, 0.42]:
			place.call(p_cp + "Platforms/Rail_Long.gltf", Vector3(0.0, 0.96, rz), Vector3.ZERO, 4.2)
		for rx in [-2.12, 2.12]:
			var roller := _make_cyl(0.10, 0.10, 0.76, steel_m)
			roller.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			roller.position = Vector3(rx, 0.92, 0.0)
			root.add_child(roller)
		for lx in [-1.85, 0.0, 1.85]:
			place.call(p_cp + "Platforms/Platform_1x1_Empty.gltf", Vector3(lx, 0.0, 0.0), Vector3.ZERO, 1.15)
			place.call(p_cp + "Platforms/Support_Short.gltf", Vector3(lx, 0.0, 0.0), Vector3.ZERO, 1.1)
		place.call(p_cp + "Platforms/Platform_2x1_Empty.gltf", Vector3(1.55, 0.0, -1.15), Vector3.ZERO, 1.55)
		# Backside Blarf chiller, supply tank & rear gantry bracing (Z > 0.65)
		place.call(p_toon + "Environment/glTF/Tank.gltf", Vector3(0.0, 0.0, 1.15), Vector3(0.0, 90.0, 0.0), 1.65)
		place.call(p_kept + "Prop_ACUnit.gltf", Vector3(1.35, 0.0, 1.05), Vector3(0.0, 180.0, 0.0), 1.45)
		place.call(p_cp + "Platforms/Support_Long.gltf", Vector3(0.0, 0.75, 0.65), Vector3.ZERO, 2.35)
		place.call(p_cp + "Platforms/Pipe_2.gltf", Vector3(0.65, 1.25, 0.95), Vector3(0.0, 90.0, 0.0), 1.65)
		# Conveyor intake/output hookup interface box at the left end (X = -2.65)
		place.call(p_cp + "Platforms/Platform_1x1_Empty.gltf", Vector3(-2.65, 0.0, 0.0), Vector3.ZERO, 1.25)
		place.call(p_cp + "Pickups and Objects/Lootbox.gltf", Vector3(-2.65, 0.35, 0.0), Vector3(0.0, 90.0, 0.0), 1.35)
		place.call(p_cp + "Platforms/Pipe_Corner.gltf", Vector3(-2.65, 0.95, 0.0), Vector3(0.0, 90.0, 0.0), 1.15)
		place.call(p_cp + "Platforms/Sign_Small_1.gltf", Vector3(-2.65, 1.45, -0.55), Vector3.ZERO, 0.95)
		# Overhead filler stand (twin Support_Long columns + top bridge holding tank & nozzle)
		for sx in [-0.95, 0.95]:
			place.call(p_cp + "Platforms/Support_Long.gltf", Vector3(sx, 0.75, -0.65), Vector3.ZERO, 2.55)
		place.call(p_cp + "Platforms/Platform_2x1_Empty.gltf", Vector3(0.0, 2.35, -0.25), Vector3.ZERO, 2.4)
		# Glass Blarf header tank mounted solidly on the stand + reciprocating brass filler nozzle
		var hdr_glass := _make_cyl(0.62, 0.62, 1.35, glass_m)
		hdr_glass.position = Vector3(0.0, 3.15, 0.0)
		root.add_child(hdr_glass)
		var hdr_liq := _make_cyl(0.53, 0.53, 0.95, blarf_m)
		hdr_liq.position = Vector3(0.0, 2.98, 0.0)
		root.add_child(hdr_liq)
		var nozzle := _make_cyl(0.11, 0.07, 0.75, brass_m)
		nozzle.position = Vector3(0.0, 1.85, 0.0)
		root.add_child(nozzle)
		_zoo_anim_actors.append({"kind": "bob_y", "node": nozzle, "base_y": 1.85, "amp": 0.20, "speed": 3.4})
		for bi in 5:
			var btl := _make_cyl(0.13, 0.15, 0.44, blarf_m)
			btl.position = Vector3(-1.6 + float(bi) * 0.8, 1.15, 0.0)
			root.add_child(btl)
		place.call(p_kept + "Farmer.gltf", Vector3(-2.55, 0.0, -1.75), Vector3(0.0, 25.0, 0.0), 1.65)
		if tier >= 2:
			# 3-head bottling gantry + extra nozzles + MANY pipes & wires
			for nx in [-0.70, 0.70]:
				var n2 := _make_cyl(0.10, 0.06, 0.70, brass_m)
				n2.position = Vector3(nx, 1.85, 0.0)
				root.add_child(n2)
				_zoo_anim_actors.append({"kind": "bob_y", "node": n2, "base_y": 1.85, "amp": 0.20, "speed": 3.4})
			place.call(p_cp + "Platforms/Computer.gltf", Vector3(1.85, 0.0, -1.25), Vector3(0.0, -25.0, 0.0), 1.45)
			place.call(p_scifi + "Prop_Crate.gltf", Vector3(2.35, 0.0, 0.0), Vector3.ZERO, 1.25)
			place.call(p_cp + "Platforms/Pipe_1.gltf", Vector3(-1.35, 2.55, -0.65), Vector3(0.0, 90.0, 0.0), 2.1)
			place.call(p_cp + "Platforms/Pipe_Corner_2.gltf", Vector3(1.35, 2.55, -0.65), Vector3.ZERO, 1.8)
			place.call(p_cp + "Platforms/Cable_Long.gltf", Vector3(0.25, 0.0, -0.95), Vector3(0.0, 15.0, 0.0), 2.2)
			place.call(p_cp + "Platforms/Cable_Thick.gltf", Vector3(-0.85, 0.0, 0.85), Vector3(0.0, -20.0, 0.0), 2.0)
			for wx in [-0.70, 0.70]:
				var feed_hose := ArtKit3D.make_curved_pipe(PackedVector3Array([
					Vector3(0.0, 2.75, 0.0),
					Vector3(wx * 0.6, 2.45, -0.25),
					Vector3(wx, 2.15, 0.0),
				]), 0.065, blarf_m, 10, 8)
				root.add_child(feed_hose)
			var t2_wire := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(1.85, 1.25, -1.25),
				Vector3(0.95, 0.65, -0.95),
				Vector3(0.0, 2.35, -0.65),
			]), 0.04, wire_m, 12, 6)
			root.add_child(t2_wire)
		if tier >= 3:
			# Auto-Cannery: pipe canopy + surge vat + dense overhead pipes & sagging power wires
			place.call(p_kept + "RoofTile_Pipes1.obj", Vector3(0.0, 3.95, 0.0), Vector3.ZERO, 3.4)
			place.call(p_kept + "Details_Pipes_Medium.obj", Vector3(0.0, 1.95, 1.15), Vector3.ZERO, 2.3)
			place.call(p_cp + "Platforms/Pipe_2.gltf", Vector3(-1.45, 1.45, 0.95), Vector3(0.0, 45.0, 0.0), 2.1)
			place.call(p_cp + "Platforms/AC_Side.gltf", Vector3(1.55, 1.45, 0.85), Vector3(0.0, 180.0, 0.0), 1.6)
			place.call(p_scifi + "Prop_HealthPack_Tube.gltf", Vector3(-1.65, 0.55, 1.15), Vector3.ZERO, 2.5)
			place.call(p_cp + "Platforms/Light_Street_1.gltf", Vector3(-2.85, 0.0, 1.55), Vector3.ZERO, 4.8)
			place.call(p_scifi + "Prop_Crate_Large.gltf", Vector3(2.45, 0.0, 1.35), Vector3(0.0, -18.0, 0.0), 1.45)
			var surge_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-1.65, 2.65, 1.15),
				Vector3(-0.95, 3.55, 0.65),
				Vector3(0.0, 3.45, 0.0),
			]), 0.11, blarf_m, 14, 8)
			root.add_child(surge_pipe)
			var overhead_wire_a := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-2.85, 4.35, 1.55),
				Vector3(-1.25, 3.45, 0.85),
				Vector3(0.95, 3.65, 0.25),
				Vector3(1.55, 2.15, 0.85),
			]), 0.04, wire_m, 16, 6)
			root.add_child(overhead_wire_a)
			var overhead_wire_b := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-2.65, 1.15, 0.0),
				Vector3(-1.55, 0.45, 0.95),
				Vector3(0.35, 0.55, 1.15),
				Vector3(1.55, 1.45, 0.85),
			]), 0.045, steel_m, 16, 6)
			root.add_child(overhead_wire_b)
	elif kind.begins_with("scrubber_"):
		var tier: int = int(kind.trim_prefix("scrubber_"))
		var suds_m := _mat(Color(0.26, 0.78, 0.72), 0.25, 0.05)
		# Stage 3 Game Machine 1: CUD SCRUBBER (deliberate basin plinth + backside pump & drain manifold)
		place.call(p_cp + "Platforms/Platform_2x2_Empty.gltf", Vector3(0.0, 0.0, 0.0), Vector3.ZERO, 3.4)
		for ax in [-1.35, 1.35]:
			place.call(p_cp + "Platforms/Support_Short.gltf", Vector3(ax, 0.0, -1.15), Vector3.ZERO, 1.05)
			place.call(p_cp + "Platforms/Support_Short.gltf", Vector3(ax, 0.0, 1.15), Vector3.ZERO, 1.05)
		place.call(p_kept + "Prop_ACUnit.gltf", Vector3(0.0, 0.55, 1.25), Vector3(0.0, 180.0, 0.0), 1.45)
		place.call(p_toon + "Environment/glTF/GasTank.gltf", Vector3(1.15, 0.55, 1.15), Vector3.ZERO, 1.55)
		place.call(p_toon + "Environment/glTF/WaterTank_Floor.gltf", Vector3(0.0, 0.55, 0.0), Vector3.ZERO, 2.35)
		for rz in [-0.42, 0.42]:
			var scrub_piv := Node3D.new()
			scrub_piv.position = Vector3(0.0, 1.65, rz)
			root.add_child(scrub_piv)
			var br_node: Node3D = place.call(p_scifi + "Prop_Barrel1.gltf", Vector3(0.0, 1.65, rz), Vector3(90.0, 0.0, 0.0), 1.0) as Node3D
			if br_node != null:
				br_node.get_parent().remove_child(br_node)
				scrub_piv.add_child(br_node)
				br_node.position = Vector3(0.0, 0.0, -0.28)
				br_node.scale = Vector3(1.15, 0.55, 1.15)
			var rope_brush: Node3D = place.call(p_kept + "Rope_1.gltf", Vector3(0.0, 1.65, rz), Vector3(90.0, 0.0, 0.0), 1.35) as Node3D
			if rope_brush != null:
				rope_brush.get_parent().remove_child(rope_brush)
				scrub_piv.add_child(rope_brush)
				rope_brush.position = Vector3(0.0, 0.0, 0.05)
			_zoo_anim_actors.append({"kind": "spin_z", "node": scrub_piv, "speed": 3.6 if rz > 0.0 else -3.6})
		place.call(p_cp + "Platforms/Pipe_1.gltf", Vector3(-1.95, 1.15, 0.0), Vector3(0.0, 90.0, 0.0), 1.6)
		place.call(p_cp + "Platforms/Pipe_1.gltf", Vector3(1.95, 1.15, 0.0), Vector3(0.0, 90.0, 0.0), 1.6)
		place.call(p_kept + "Farmer.gltf", Vector3(-2.65, 0.0, -1.65), Vector3(0.0, 20.0, 0.0), 1.65)
		if tier >= 2:
			place.call(p_toon + "Environment/glTF/Tank.gltf", Vector3(-1.45, 0.55, 1.15), Vector3.ZERO, 1.75)
			place.call(p_cp + "Platforms/Computer.gltf", Vector3(1.55, 0.55, -1.15), Vector3(0.0, -25.0, 0.0), 1.45)
			place.call(p_cp + "Platforms/Cable_Long.gltf", Vector3(0.85, 0.55, -1.05), Vector3(0.0, 25.0, 0.0), 1.9)
		if tier >= 3:
			place.call(p_kept + "Details_Pipes_Medium.obj", Vector3(0.0, 2.35, 1.25), Vector3.ZERO, 2.5)
			place.call(p_scifi + "Prop_HealthPack_Tube.gltf", Vector3(1.55, 0.55, 1.25), Vector3.ZERO, 2.4)
			place.call(p_cp + "Platforms/Light_Street_1.gltf", Vector3(2.45, 0.0, 1.55), Vector3(0.0, 180.0, 0.0), 4.6)
			var wash_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-1.45, 2.15, 1.15),
				Vector3(-0.75, 2.65, 0.65),
				Vector3(0.0, 2.15, 0.0),
			]), 0.12, suds_m, 12, 8)
			root.add_child(wash_pipe)
	elif kind.begins_with("sealer_"):
		var tier: int = int(kind.trim_prefix("sealer_"))
		var wax_m := _mat(Color(0.82, 0.22, 0.18), 0.35, 0.12)
		# Stage 3 Game Machine 2: WAX SEALER (deliberate footed conveyor skid + backside heater & manifold)
		place.call(p_cp + "Platforms/Platform_4x1.gltf", Vector3(0.0, 0.55, 0.0), Vector3.ZERO, 4.6)
		for lx in [-1.85, 0.0, 1.85]:
			place.call(p_cp + "Platforms/Platform_1x1_Empty.gltf", Vector3(lx, 0.0, 0.0), Vector3.ZERO, 1.15)
			place.call(p_cp + "Platforms/Support_Short.gltf", Vector3(lx, 0.0, 0.0), Vector3.ZERO, 1.1)
		place.call(p_kept + "Prop_ACUnit.gltf", Vector3(0.45, 0.0, 1.05), Vector3(0.0, 180.0, 0.0), 1.45)
		place.call(p_toon + "Environment/glTF/Tank.gltf", Vector3(1.45, 0.0, 1.05), Vector3(0.0, 90.0, 0.0), 1.55)
		for sx in [-0.85, 0.85]:
			place.call(p_cp + "Platforms/Support_Long.gltf", Vector3(sx, 0.55, -0.65), Vector3.ZERO, 2.45)
		place.call(p_cp + "Platforms/Platform_2x1_Empty.gltf", Vector3(0.0, 2.35, -0.25), Vector3.ZERO, 2.3)
		var stamp: Node3D = place.call(p_cp + "Pickups and Objects/Pickup_Tank.gltf", Vector3(0.0, 1.85, 0.0), Vector3.ZERO, 1.05) as Node3D
		if stamp != null:
			_zoo_anim_actors.append({"kind": "bob_y", "node": stamp, "base_y": 1.85, "amp": 0.26, "speed": 3.0})
		for pi in 3:
			place.call(p_toon + "Environment/glTF/CardboardBoxes_2.gltf", Vector3(-1.2 + float(pi) * 1.2, 0.95, 0.0), Vector3.ZERO, 0.95)
		place.call(p_kept + "Farmer.gltf", Vector3(-2.55, 0.0, -1.65), Vector3(0.0, 25.0, 0.0), 1.65)
		if tier >= 2:
			place.call(p_toon + "Environment/glTF/GasTank.gltf", Vector3(-1.65, 0.0, 1.25), Vector3.ZERO, 1.85)
			place.call(p_cp + "Platforms/Pipe_Corner_2.gltf", Vector3(-0.95, 1.95, 0.65), Vector3.ZERO, 1.75)
			place.call(p_cp + "Platforms/Cable_Thick.gltf", Vector3(0.95, 0.0, -0.95), Vector3(0.0, -25.0, 0.0), 1.9)
		if tier >= 3:
			place.call(p_kept + "Details_Pipes_Long.obj", Vector3(0.0, 2.45, 1.15), Vector3.ZERO, 2.5)
			place.call(p_scifi + "Prop_Crate_Large.gltf", Vector3(2.25, 0.0, 0.85), Vector3(0.0, -15.0, 0.0), 1.35)
			place.call(p_cp + "Platforms/Light_Street_1.gltf", Vector3(2.55, 0.0, 1.55), Vector3(0.0, 180.0, 0.0), 4.6)
			var wax_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-1.65, 1.85, 1.25),
				Vector3(-0.95, 2.55, 0.65),
				Vector3(0.0, 2.35, 0.0),
			]), 0.10, wax_m, 12, 8)
			root.add_child(wax_pipe)
	elif kind.begins_with("bale_hopper_"):
		var tier: int = int(kind.trim_prefix("bale_hopper_"))
		# Stage 3 Game Machine 3: BALE HOLDING HOPPER (solid pier-and-deck foundation + backside chute)
		place.call(p_cp + "Platforms/Platform_4x1.gltf", Vector3(0.0, 0.35, 0.35), Vector3.ZERO, 4.4)
		for ax in [-1.75, 0.0, 1.75]:
			for az in [-0.25, 0.95]:
				place.call(p_cp + "Platforms/Platform_1x1_Empty.gltf", Vector3(ax, 0.0, az), Vector3.ZERO, 1.15)
				place.call(p_cp + "Platforms/Support_Short.gltf", Vector3(ax, 0.0, az), Vector3.ZERO, 1.05)
		place.call(p_toon + "Environment/glTF/WoodPlanks.gltf", Vector3(0.0, 0.52, 0.35), Vector3.ZERO, 2.6)
		place.call(p_cp + "Platforms/Platform_2x1_Empty.gltf", Vector3(1.25, 0.0, -0.95), Vector3.ZERO, 1.65)
		place.call(p_kept + "Prop_ACUnit.gltf", Vector3(-0.35, 0.55, 1.25), Vector3(0.0, 180.0, 0.0), 1.45)
		place.call(p_cp + "Platforms/Pipe_Corner_2.gltf", Vector3(0.85, 1.35, 1.05), Vector3(0.0, 180.0, 0.0), 1.55)
		place.call(p_toon + "Environment/glTF/Container_Long.gltf", Vector3(0.0, 0.65, 0.35), Vector3.ZERO, 3.6)
		place.call(p_cp + "Pickups and Objects/Lootbox.gltf", Vector3(1.95, 0.55, -0.45), Vector3(0.0, 90.0, 0.0), 1.35)
		place.call(p_toon + "Environment/glTF/CardboardBoxes_3.gltf", Vector3(-1.35, 0.55, -0.95), Vector3.ZERO, 1.25)
		place.call(p_cp + "Pickups and Objects/Lever.gltf", Vector3(1.25, 0.55, -1.15), Vector3.ZERO, 0.9)
		place.call(p_kept + "Farmer.gltf", Vector3(-2.65, 0.0, -1.65), Vector3(0.0, 20.0, 0.0), 1.65)
		if tier >= 2:
			place.call(p_toon + "Environment/glTF/WaterTank_Platform.gltf", Vector3(-0.65, 2.15, 0.35), Vector3.ZERO, 2.8)
			place.call(p_cp + "Platforms/Pipe_2.gltf", Vector3(1.45, 1.85, 0.35), Vector3.ZERO, 1.85)
			place.call(p_cp + "Platforms/Cable_Long.gltf", Vector3(0.55, 0.55, -1.15), Vector3(0.0, 20.0, 0.0), 1.9)
		if tier >= 3:
			place.call(p_cp + "Platforms/AC_Stacked.gltf", Vector3(-2.05, 0.55, 0.95), Vector3(0.0, 90.0, 0.0), 2.1)
			place.call(p_scifi + "Prop_Crate_Tarp_Large.gltf", Vector3(2.25, 0.0, 1.15), Vector3.ZERO, 1.45)
			place.call(p_cp + "Platforms/Light_Street_1.gltf", Vector3(2.55, 0.0, 1.65), Vector3(0.0, 180.0, 0.0), 4.6)
	elif kind == "prop_mailbox":
		var mb := _build_zoo_mailbox_prop()
		mb.get_parent().remove_child(mb)
		mb.scale = Vector3.ONE * 1.15
		root.add_child(mb)
		place.call(p_toon + "Environment/glTF/WoodPlanks.gltf", Vector3(0.0, 0.02, 0.0), Vector3.ZERO, 1.15)
		place.call(p_toon + "Environment/glTF/CardboardBoxes_1.gltf", Vector3(-0.62, 0.06, -0.28), Vector3(0.0, 18.0, 0.0), 0.95)
		place.call(p_kept + "Fence2.obj", Vector3(0.85, 0.0, 0.55), Vector3(0.0, 90.0, 0.0), 2.30)
	elif kind == "prop_trough":
		var tr := _build_zoo_trough_prop()
		tr.get_parent().remove_child(tr)
		root.add_child(tr)
		place.call(p_toon + "Environment/glTF/SackTrench_Small.gltf", Vector3(1.95, 0.0, -0.35), Vector3(0.0, -25.0, 0.0), 1.15)
		place.call(p_kept + "Rope_1.gltf", Vector3(-1.85, 0.0, 0.25), Vector3.ZERO, 1.05)
		var brass_m := _mat(Color(0.84, 0.68, 0.34), 0.30, 0.45)
		var intake := ArtKit3D.make_curved_pipe(PackedVector3Array([
			Vector3(-1.45, 0.65, 0.25),
			Vector3(-1.95, 0.55, 0.55),
			Vector3(-2.15, 0.05, 0.75),
		]), 0.09, brass_m, 10, 8)
		root.add_child(intake)
	elif kind == "prop_conveyor":
		var oak_m := _mat(Color(0.58, 0.42, 0.28), 0.82)
		var iron_m := _mat(Color(0.26, 0.28, 0.31), 0.45, 0.55)
		var slate_m := _mat(Color(0.18, 0.21, 0.25), 0.75, 0.12)
		var brass_m := _mat(Color(0.86, 0.70, 0.34), 0.30, 0.45)
		var beam := ArtKit3D.make_beveled_box(Vector3(4.2, 0.24, 1.15), 0.05, oak_m)
		beam.position = Vector3(0.0, 0.82, 0.0)
		root.add_child(beam)
		var belt := _make_box(Vector3(4.05, 0.09, 0.88), slate_m)
		belt.position = Vector3(0.0, 0.96, 0.0)
		root.add_child(belt)
		for ci in 6:
			var cleat := _make_box(Vector3(0.10, 0.05, 0.84), brass_m)
			cleat.position = Vector3(-1.65 + float(ci) * 0.66, 1.02, 0.0)
			root.add_child(cleat)
		for sz in [-0.52, 0.52]:
			var guard := _make_box(Vector3(4.2, 0.26, 0.08), iron_m)
			guard.position = Vector3(0.0, 0.98, sz)
			root.add_child(guard)
			for bi in 4:
				var bolt := _make_box(Vector3(0.10, 0.10, 0.12), brass_m)
				bolt.position = Vector3(-1.5 + float(bi) * 1.0, 1.0, sz)
				root.add_child(bolt)
		for ex in [-2.08, 2.08]:
			var drum := _make_cyl(0.17, 0.17, 1.24, brass_m)
			drum.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			drum.position = Vector3(ex, 0.84, 0.0)
			root.add_child(drum)
		for lx in [-1.55, 1.55]:
			for lz in [-0.42, 0.42]:
				var leg := ArtKit3D.make_skewed_box(Vector3(0.16, 0.82, 0.16), Vector2(-0.08 if lx < 0.0 else 0.08, 0.0), 0.92, oak_m)
				leg.position = Vector3(lx, 0.41, lz)
				root.add_child(leg)
		var gbox := _make_box(Vector3(0.45, 0.42, 0.34), iron_m)
		gbox.position = Vector3(-1.65, 0.72, -0.72)
		root.add_child(gbox)
		place.call(p_toon + "Environment/glTF/Crate.gltf", Vector3(0.45, 1.02, 0.0), Vector3(0.0, 8.0, 0.0), 0.85)
		place.call(p_toon + "Environment/glTF/SackTrench_Small.gltf", Vector3(-0.95, 1.02, 0.0), Vector3.ZERO, 0.85)
	elif kind == "prop_power_pole":
		var wood_m := _mat(Color(0.44, 0.30, 0.19), 0.85)
		var ceramic_m := _mat(Color(0.88, 0.94, 0.98), 0.25)
		var brass_m := _mat(Color(0.86, 0.70, 0.34), 0.32, 0.40)
		var copper_m := _mat(Color(0.76, 0.46, 0.24), 0.28, 0.35)
		for px in [-1.55, 1.55]:
			var post := ArtKit3D.make_skewed_box(Vector3(0.22, 3.85, 0.22), Vector2(0.06 if px < 0.0 else -0.06, 0.03), 0.78, wood_m)
			post.position = Vector3(px, 1.92, 0.0)
			root.add_child(post)
			var arm := ArtKit3D.make_beveled_box(Vector3(0.20, 0.15, 1.10), 0.04, wood_m)
			arm.position = Vector3(px, 3.60, 0.0)
			root.add_child(arm)
			for iz in [-0.38, 0.38]:
				var ins := _make_cyl(0.07, 0.10, 0.20, ceramic_m)
				ins.position = Vector3(px, 3.76, iz)
				root.add_child(ins)
			var can := _make_cyl(0.18, 0.18, 0.50, brass_m)
			can.position = Vector3(px + (0.22 if px < 0.0 else -0.22), 2.95, 0.0)
			root.add_child(can)
			place.call(p_kept + "Rope_2.gltf", Vector3(px, 0.02, 0.0), Vector3.ZERO, 0.75)
		for wz in [-0.38, 0.38]:
			var sag := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-1.55, 3.82, wz),
				Vector3(-0.55, 3.22, wz),
				Vector3(0.55, 3.22, wz),
				Vector3(1.55, 3.82, wz),
			]), 0.042, copper_m, 14, 8)
			root.add_child(sag)
	elif kind == "prop_trampoline":
		var tr_dict: Dictionary = _build_trampoline_3d()
		var tr_node: Node3D = tr_dict["node"]
		root.add_child(tr_node)
		place.call(p_kept + "Rope_2.gltf", Vector3(1.55, 0.02, -0.55), Vector3.ZERO, 0.85)
		place.call(p_toon + "Environment/glTF/WoodPlanks.gltf", Vector3(-1.35, 0.02, -0.65), Vector3(0.0, 28.0, 0.0), 0.95)
	elif kind == "prop_scratch_post":
		var sp_dict: Dictionary = _build_scratch_post_3d()
		var sp_node: Node3D = sp_dict["node"]
		root.add_child(sp_node)
		var sp_brush: Node3D = sp_dict.get("brush") as Node3D
		if sp_brush != null:
			_zoo_anim_actors.append({"kind": "spin_y", "node": sp_brush, "speed": 2.8})
		place.call(p_kept + "Rope_1.gltf", Vector3(0.0, 0.18, 0.0), Vector3.ZERO, 0.95)
		place.call(p_toon + "Environment/glTF/SackTrench_Small.gltf", Vector3(1.05, 0.0, -0.45), Vector3(0.0, -20.0, 0.0), 0.95)
	elif kind.begins_with("silo_hopper_"):
		var tier: int = int(kind.trim_prefix("silo_hopper_"))
		var cud_m := _mat(Color(0.46, 0.72, 0.22), 0.72, 0.05)
		# Giant Silo Hopper (2x larger): vertical side intake collar, pipes attached flush to silo, NO windmill on T3
		place.call(p_cp + "Platforms/Platform_2x2_Empty.gltf", Vector3(0.0, 0.0, 0.0), Vector3.ZERO, 4.6)
		for ax in [-2.1, 2.1]:
			for az in [-2.1, 2.1]:
				place.call(p_cp + "Platforms/Support_Short.gltf", Vector3(ax, 0.0, az), Vector3.ZERO, 1.65)
		place.call(p_toon + "Environment/glTF/WoodPlanks.gltf", Vector3(0.0, 0.22, -2.55), Vector3.ZERO, 2.4)
		place.call(p_kept + "Silo_House.obj", Vector3(0.0, 0.40, 0.0), Vector3.ZERO, 5.4)
		place.call(p_toon + "Environment/glTF/WaterTank_Floor.gltf", Vector3(-1.55, 2.85, 0.0), Vector3(0.0, 180.0, 90.0), 2.4)
		place.call(p_kept + "Prop_ACUnit.gltf", Vector3(-0.95, 0.40, 2.15), Vector3(0.0, 180.0, 0.0), 2.1)
		place.call(p_kept + "Details_Pipes_Long.obj", Vector3(1.15, 2.35, 1.35), Vector3(0.0, 135.0, 0.0), 2.8)
		place.call(p_kept + "Farmer.gltf", Vector3(-3.45, 0.0, -2.65), Vector3(0.0, 20.0, 0.0), 1.65)
		if tier >= 2:
			place.call(p_toon + "Environment/glTF/Tank.gltf", Vector3(2.25, 0.40, 0.0), Vector3(0.0, 90.0, 0.0), 2.4)
			place.call(p_cp + "Platforms/Pipe_Corner_2.gltf", Vector3(1.45, 3.65, 0.0), Vector3.ZERO, 2.2)
			place.call(p_toon + "Environment/glTF/SackTrench_Small.gltf", Vector3(-2.35, 0.40, -1.85), Vector3.ZERO, 1.65)
		if tier >= 3:
			place.call(p_scifi + "Prop_HealthPack_Tube.gltf", Vector3(-2.25, 0.40, 0.85), Vector3.ZERO, 4.0)
			place.call(p_cp + "Platforms/Light_Street_1.gltf", Vector3(3.85, 0.0, 2.55), Vector3(0.0, 180.0, 0.0), 5.6)
			var suc_pipe := ArtKit3D.make_curved_pipe(PackedVector3Array([
				Vector3(-2.25, 4.15, 0.85),
				Vector3(-1.45, 5.15, 0.45),
				Vector3(-0.75, 4.85, 0.0),
			]), 0.22, cud_m, 14, 8)
			root.add_child(suc_pipe)
	elif kind.begins_with("waterwheel_"):
		var tier: int = int(kind.trim_prefix("waterwheel_"))
		var water_m := ArtKit3D.make_glass_mat(Color(0.22, 0.62, 0.82, 0.78))
		var wood_m := _mat(Color(0.56, 0.40, 0.26), 0.85)
		var brass_m := _mat(Color(0.86, 0.70, 0.34), 0.30, 0.45)
		var iron_m := _mat(Color(0.26, 0.28, 0.32), 0.45, 0.55)
		# Hydro Waterwheel (2x larger, NO hen house): stone creek flume + 12-spoke wheel + stone/steel dynamo gearbox
		var flume := _make_box(Vector3(7.6, 0.34, 2.8), water_m)
		flume.position = Vector3(0.0, 0.17, 1.25)
		root.add_child(flume)
		for fz in [-0.25, 2.75]:
			place.call(p_toon + "Environment/glTF/BrickWall_1.gltf", Vector3(-1.45, 0.0, fz), Vector3.ZERO, 1.85)
			place.call(p_toon + "Environment/glTF/BrickWall_2.gltf", Vector3(1.45, 0.0, fz), Vector3.ZERO, 1.85)
		place.call(p_toon + "Environment/glTF/WoodPlanks.gltf", Vector3(-2.15, 0.48, 1.25), Vector3(0.0, 90.0, 0.0), 2.4)
		var ww_piv := Node3D.new()
		ww_piv.position = Vector3(0.65, 2.75, 1.25)
		root.add_child(ww_piv)
		var axle := _make_cyl(0.28, 0.28, 4.2, brass_m)
		axle.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		axle.position = Vector3(0.0, 0.0, -0.45)
		ww_piv.add_child(axle)
		for rim_z in [-0.68, 0.68]:
			for si in 12:
				var ang: float = float(si) * TAU / 12.0
				var spoke := _make_box(Vector3(0.16, 4.6, 0.14), wood_m)
				spoke.rotation.z = ang
				spoke.position = Vector3(0.0, 0.0, rim_z)
				ww_piv.add_child(spoke)
				var seg := _make_box(Vector3(1.25, 0.22, 0.16), iron_m)
				seg.position = Vector3(cos(ang) * 2.22, sin(ang) * 2.22, rim_z)
				seg.rotation.z = ang + PI * 0.5
				ww_piv.add_child(seg)
		for pi in 12:
			var ang: float = float(pi) * TAU / 12.0
			var paddle := _make_box(Vector3(0.14, 0.65, 1.48), wood_m)
			paddle.position = Vector3(cos(ang) * 2.38, sin(ang) * 2.38, 0.0)
			paddle.rotation.z = ang
			ww_piv.add_child(paddle)
		_zoo_anim_actors.append({"kind": "spin_z", "node": ww_piv, "speed": 1.6})
		for pz in [-0.45, 2.95]:
			place.call(p_cp + "Platforms/Support_Long.gltf", Vector3(0.65, 0.0, pz), Vector3.ZERO, 2.6)
		# Coupled hydro gearbox & dynamo housing behind the wheel (no hen house)
		place.call(p_toon + "Environment/glTF/Container_Small.gltf", Vector3(0.65, 0.0, -1.65), Vector3.ZERO, 2.55)
		place.call(p_scifi + "Prop_Barrel1.gltf", Vector3(0.65, 2.75, -0.55), Vector3(90.0, 0.0, 0.0), 1.45)
		place.call(p_kept + "Prop_ACUnit.gltf", Vector3(0.65, 0.0, -2.55), Vector3(0.0, 180.0, 0.0), 1.65)
		place.call(p_cp + "Pickups and Objects/Lever.gltf", Vector3(-1.35, 0.0, -1.25), Vector3.ZERO, 1.25)
		place.call(p_kept + "Farmer.gltf", Vector3(-3.35, 0.0, -1.95), Vector3(0.0, 25.0, 0.0), 1.65)
		if tier >= 2:
			place.call(p_toon + "Environment/glTF/Tank.gltf", Vector3(2.15, 0.0, -1.65), Vector3(0.0, 90.0, 0.0), 2.35)
			place.call(p_cp + "Platforms/Pipe_Corner_2.gltf", Vector3(-0.35, 2.25, -1.65), Vector3.ZERO, 1.85)
			place.call(p_kept + "Rope_1.gltf", Vector3(-2.45, 0.0, -0.85), Vector3.ZERO, 1.45)
		if tier >= 3:
			place.call(p_kept + "WaterTower.obj", Vector3(-2.15, 0.0, -1.85), Vector3.ZERO, 6.8)
			place.call(p_scifi + "Prop_HealthPack_Tube.gltf", Vector3(2.45, 0.0, -2.15), Vector3.ZERO, 3.4)
			place.call(p_cp + "Platforms/Light_Street_1.gltf", Vector3(3.65, 0.0, 2.45), Vector3(0.0, 180.0, 0.0), 5.4)
	elif kind.begins_with("truck_stall_"):
		var tier: int = int(kind.trim_prefix("truck_stall_"))
		var road_m := _mat(Color(0.24, 0.25, 0.27), 0.90, 0.08)
		var stripe_m := _mat(Color(0.88, 0.72, 0.22), 0.72, 0.10)
		var concrete_m := _mat(Color(0.64, 0.62, 0.58), 0.88, 0.05)
		var tin_m := _mat(Color(0.48, 0.52, 0.56), 0.55, 0.35)
		# Delivery Truck & Loading Stall: clean asphalt driveway + solid concrete/brick dock (no stacked Platform_4x1)
		var driveway := _make_box(Vector3(5.8, 0.04, 7.6), road_m)
		driveway.position = Vector3(0.0, 0.02, -1.15)
		root.add_child(driveway)
		for sx in [-2.45, 2.45]:
			var line := _make_box(Vector3(0.14, 0.05, 7.0), stripe_m)
			line.position = Vector3(sx, 0.03, -1.15)
			root.add_child(line)
		# Solid raised concrete loading dock at Z = +2.25
		var dock_deck := ArtKit3D.make_beveled_box(Vector3(5.4, 0.78, 2.1), 0.06, concrete_m)
		dock_deck.position = Vector3(0.0, 0.39, 2.25)
		root.add_child(dock_deck)
		place.call(p_toon + "Environment/glTF/BrickWall_2.gltf", Vector3(0.0, 0.0, 3.25), Vector3.ZERO, 2.2)
		place.call(p_toon + "Environment/glTF/WoodPlanks.gltf", Vector3(-2.85, 0.32, 2.05), Vector3(0.0, 0.0, 22.0), 1.85)
		# Truck per tier: T1 FarmTruck_Bus -> T2 Cargo_Truck -> T3 Space_Truck + Trailer
		if tier == 1:
			place.call(p_kept + "FarmTruck_Bus.obj", Vector3(0.0, 0.04, -0.35), Vector3(0.0, 180.0, 0.0), 3.35)
		elif tier == 2:
			place.call(p_poly + "Cargo_Truck.glb", Vector3(0.0, 0.04, -0.35), Vector3(0.0, 180.0, 0.0), 3.75)
		else:
			place.call(p_poly + "Space_Truck.glb", Vector3(0.0, 0.04, -2.45), Vector3(0.0, 180.0, 0.0), 2.75)
			place.call(p_poly + "Space_Truck_Trailer.glb", Vector3(0.0, 0.04, -0.05), Vector3(0.0, 180.0, 0.0), 2.75)
		place.call(p_toon + "Environment/glTF/Crate.gltf", Vector3(-1.25, 0.78, 2.15), Vector3.ZERO, 1.15)
		place.call(p_toon + "Environment/glTF/CardboardBoxes_2.gltf", Vector3(1.15, 0.78, 2.15), Vector3.ZERO, 1.15)
		place.call(p_toon + "Environment/glTF/Sign.gltf", Vector3(-3.15, 0.0, -3.55), Vector3.ZERO, 1.35)
		place.call(p_kept + "Farmer.gltf", Vector3(-2.65, 0.0, -0.85), Vector3(0.0, 45.0, 0.0), 1.65)
		if tier >= 2:
			# 0.5x traffic cones + clean corrugated tin dock canopy on timber posts
			for cx_cone in [-2.45, 2.45]:
				place.call(p_toon + "Environment/glTF/TrafficCone.gltf", Vector3(cx_cone, 0.04, -4.35), Vector3.ZERO, 0.5)
			for px in [-2.35, 2.35]:
				place.call(p_cp + "Platforms/Support_Long.gltf", Vector3(px, 0.78, 1.55), Vector3.ZERO, 2.2)
			var canopy := _make_box(Vector3(5.6, 0.14, 2.5), tin_m)
			canopy.position = Vector3(0.0, 3.25, 2.25)
			canopy.rotation_degrees = Vector3(-6.0, 0.0, 0.0)
			root.add_child(canopy)
			place.call(p_toon + "Environment/glTF/SackTrench.gltf", Vector3(0.0, 0.78, 2.15), Vector3.ZERO, 1.25)
			place.call(p_cp + "Platforms/Light_Street_2.gltf", Vector3(3.15, 0.0, -2.65), Vector3(0.0, 180.0, 0.0), 4.6)
		if tier >= 3:
			place.call(p_toon + "Environment/glTF/Container_Long.gltf", Vector3(0.0, 0.78, 3.85), Vector3.ZERO, 3.4)
			place.call(p_scifi + "Prop_Crate_Tarp_Large.gltf", Vector3(2.85, 0.0, 1.45), Vector3.ZERO, 1.35)
			place.call(p_cp + "Platforms/Light_Street_1.gltf", Vector3(-3.35, 0.0, 2.45), Vector3.ZERO, 5.2)
			place.call(p_cp + "Platforms/Light_Street_1.gltf", Vector3(3.35, 0.0, 2.45), Vector3(0.0, 180.0, 0.0), 5.2)
	elif kind.begins_with("workbench_"):
		var tier: int = int(kind.trim_prefix("workbench_"))
		var oak_m := _mat(Color(0.56, 0.39, 0.24), 0.84)
		var steel_m := _mat(Color(0.32, 0.35, 0.39), 0.40, 0.65)
		var brass_m := _mat(Color(0.86, 0.70, 0.34), 0.28, 0.45)
		# Barn Interior Workbench & Telemetry (redesigned): rustic oak butcher-block bench + barn backdrop + telemetry
		place.call(p_toon + "Environment/glTF/WoodPlanks.gltf", Vector3(0.0, 0.03, 0.0), Vector3.ZERO, 2.8)
		place.call(p_toon + "Environment/glTF/BrickWall_1.gltf", Vector3(0.0, 0.0, 1.35), Vector3.ZERO, 2.1)
		var top := ArtKit3D.make_beveled_box(Vector3(3.2, 0.16, 1.15), 0.04, oak_m)
		top.position = Vector3(0.0, 1.02, 0.0)
		root.add_child(top)
		var shelf := _make_box(Vector3(2.9, 0.10, 0.95), oak_m)
		shelf.position = Vector3(0.0, 0.35, 0.0)
		root.add_child(shelf)
		for lx in [-1.35, 1.35]:
			for lz in [-0.45, 0.45]:
				var leg := _make_box(Vector3(0.14, 0.96, 0.14), steel_m)
				leg.position = Vector3(lx, 0.48, lz)
				root.add_child(leg)
		var vise := _make_box(Vector3(0.32, 0.24, 0.28), brass_m)
		vise.position = Vector3(-1.25, 1.20, -0.35)
		root.add_child(vise)
		place.call(p_scifi + "Prop_Mug.gltf", Vector3(0.85, 1.10, -0.25), Vector3.ZERO, 0.28)
		place.call(p_kept + "Rope_1.gltf", Vector3(-0.55, 0.40, 0.0), Vector3.ZERO, 0.85)
		place.call(p_toon + "Environment/glTF/Crate.gltf", Vector3(0.75, 0.40, 0.0), Vector3.ZERO, 0.85)
		place.call(p_toon + "Environment/glTF/SackTrench_Small.gltf", Vector3(-2.05, 0.0, 0.35), Vector3.ZERO, 1.05)
		place.call(p_kept + "Farmer.gltf", Vector3(2.15, 0.0, -0.65), Vector3(0.0, -30.0, 0.0), 1.65)
		if tier >= 2:
			place.call(p_cp + "Platforms/Computer_Large.gltf", Vector3(0.35, 1.10, 0.15), Vector3(0.0, -10.0, 0.0), 0.95)
			place.call(p_cp + "Platforms/TV_2.gltf", Vector3(-0.55, 1.10, 0.20), Vector3(0.0, 12.0, 0.0), 0.85)
			place.call(p_kept + "Details_Pipes_Small.obj", Vector3(0.0, 1.65, 1.05), Vector3(0.0, 180.0, 0.0), 1.35)
			place.call(p_cp + "Platforms/Cable_Long.gltf", Vector3(0.15, 0.08, 0.85), Vector3.ZERO, 1.45)
		if tier >= 3:
			place.call(p_cp + "Platforms/TV_3.gltf", Vector3(0.0, 1.85, 0.75), Vector3.ZERO, 1.15)
			place.call(p_scifi + "Prop_Shelves_WideShort.gltf", Vector3(-2.15, 0.0, 0.85), Vector3(0.0, 155.0, 0.0), 1.35)
			place.call(p_scifi + "Prop_HealthPack_Tube.gltf", Vector3(1.95, 0.0, 0.85), Vector3.ZERO, 1.85)
			place.call(p_cp + "Platforms/Light_Square.gltf", Vector3(0.0, 2.75, 0.25), Vector3(90.0, 0.0, 0.0), 1.25)
	elif kind == "goat_bored":
		var g_parts: Dictionary = GoatCoats.ALL["saanen"]
		var p_sz: float = 0.0082
		var wool_mat: ShaderMaterial = _mat(Color(0.95, 0.92, 0.84), 0.88)
		var g_rig := Node3D.new()
		g_rig.position = Vector3(0.0, 0.44, 0.0)
		root.add_child(g_rig)
		var core := _make_sphere(0.24, wool_mat)
		core.scale = Vector3(1.35, 0.95, 0.72)
		core.position = Vector3(0.0, 0.22, -0.02)
		g_rig.add_child(core)
		var gb_body := _make_goat_sprite_3d(g_parts["body"], Vector2(-100, -158), p_sz)
		gb_body.position = Vector3(0.0, 0.05, 0.0)
		g_rig.add_child(gb_body)
		var gb_head := _make_goat_sprite_3d(g_parts["head"], Vector2(-144, -94), p_sz)
		gb_head.position = Vector3(44.0 * p_sz, 64.0 * p_sz + 0.05, 0.02)
		g_rig.add_child(gb_head)
		var gb_jaw := _make_goat_sprite_3d(g_parts["jaw"], Vector2(-144, -94), p_sz)
		gb_jaw.position = Vector3(0.0, 0.0, 0.01)
		gb_head.add_child(gb_jaw)
	elif kind == "goat_poly_1":
		place.call(p_poly + "Goat_Poly_1.glb", Vector3(0.0, 0.02, 0.0), Vector3(0.0, 125.0, 0.0), 1.95)
	elif kind == "goat_poly_2":
		place.call(p_poly + "Goat_Poly_2/Goat.obj", Vector3(0.0, 0.02, 0.0), Vector3(0.0, 125.0, 0.0), 1.95)
	elif kind == "truck_farm_bus":
		place.call(p_kept + "FarmTruck_Bus.obj", Vector3(0.0, 0.04, 0.0), Vector3(0.0, 90.0, 0.0), 3.65)
	elif kind == "truck_cargo":
		place.call(p_poly + "Cargo_Truck.glb", Vector3(0.0, 0.04, 0.0), Vector3(0.0, 90.0, 0.0), 4.05)
	elif kind == "truck_space":
		place.call(p_poly + "Space_Truck.glb", Vector3(-1.35, 0.04, 0.0), Vector3(0.0, 90.0, 0.0), 2.85)
		place.call(p_poly + "Space_Truck_Trailer.glb", Vector3(1.45, 0.04, 0.0), Vector3(0.0, 90.0, 0.0), 3.05)
	return root


func _place_zoo_pad_and_sign(pos: Vector3, title_str: String, w: float, d: float) -> void:
	var pad := _make_box(Vector3(w, 0.06, d), _mat(Color(0.76, 0.72, 0.62), 0.92, 0.12))
	pad.position = pos + Vector3(0.0, 0.03, 0.0)
	_root_3d.add_child(pad)

	var sign_root := Node3D.new()
	sign_root.position = pos + Vector3(0.0, 0.0, d * 0.5 + 0.55)
	_root_3d.add_child(sign_root)

	var post := _make_box(Vector3(0.14, 1.05, 0.14), _mat(Color(0.46, 0.30, 0.18), 0.85))
	post.position = Vector3(0.0, 0.525, 0.0)
	sign_root.add_child(post)

	var board := _make_box(Vector3(2.2, 0.52, 0.08), _mat(Color(0.24, 0.18, 0.13), 0.82))
	board.position = Vector3(0.0, 0.96, 0.04)
	sign_root.add_child(board)

	var lbl := Label3D.new()
	lbl.text = title_str
	lbl.font_size = 42
	lbl.pixel_size = 0.0042
	lbl.modulate = Color(1.0, 0.95, 0.80)
	lbl.outline_modulate = Color(0.10, 0.08, 0.06)
	lbl.outline_size = 6
	lbl.position = Vector3(0.0, 0.96, 0.095)
	sign_root.add_child(lbl)


func _build_zoo_trough_prop() -> Node3D:
	var t_root := Node3D.new()
	var trough_glb := _load_normalized_asset("res://assets/models/kept_poly_pixel/Feeding_Trough.glb", 5.2, Vector3(0.0, 75.0, 0.0), -0.98)
	if trough_glb != null:
		var steel_m: ShaderMaterial = _mat(Color(0.70, 0.76, 0.82), 0.28, 0.40)
		var stack_t: Array[Node] = [trough_glb]
		while not stack_t.is_empty():
			var c_t: Node = stack_t.pop_back()
			for ch_t in c_t.get_children():
				stack_t.append(ch_t)
			if c_t is MeshInstance3D:
				(c_t as MeshInstance3D).material_override = steel_m
		t_root.add_child(trough_glb)
		return t_root
	var stone_m: ShaderMaterial = _mat(Color(0.68, 0.63, 0.54), 0.90)
	var wood_m: ShaderMaterial = _mat(Color(0.62, 0.44, 0.27), 0.85)
	var galv_m: ShaderMaterial = _mat(Color(0.76, 0.82, 0.88), 0.28, 0.40)
	var cud_m: ShaderMaterial = _mat(Color(0.46, 0.78, 0.24), 0.32, 0.45)

	var base := ArtKit3D.make_skewed_box(Vector3(3.4, 0.22, 1.5), Vector2(0.06, 0.0), 0.94, stone_m)
	base.position = Vector3(0.0, 0.11, 0.0)
	t_root.add_child(base)
	var basin := ArtKit3D.make_skewed_box(Vector3(2.9, 0.62, 1.05), Vector2(0.04, 0.0), 1.06, wood_m)
	basin.position = Vector3(0.0, 0.52, 0.0)
	t_root.add_child(basin)
	var rim := _make_box(Vector3(3.04, 0.08, 1.18), galv_m)
	rim.position = Vector3(0.0, 0.84, 0.0)
	t_root.add_child(rim)
	var slop := _make_box(Vector3(2.74, 0.06, 0.90), cud_m)
	slop.position = Vector3(0.0, 0.78, 0.0)
	t_root.add_child(slop)
	return t_root


func _build_zoo_mailbox_prop() -> Node3D:
	var mb_root := Node3D.new()
	var post_m: ShaderMaterial = _mat(Color(0.48, 0.32, 0.20), 0.88)
	var tin_m: ShaderMaterial = _mat(Color(0.68, 0.74, 0.80), 0.32, 0.42)
	var brass_m: ShaderMaterial = _mat(Color(0.86, 0.70, 0.34), 0.32)
	var flag_m: ShaderMaterial = _mat(Color(0.88, 0.24, 0.20), 0.45)

	var post := ArtKit3D.make_skewed_box(Vector3(0.22, 1.35, 0.22), Vector2(0.06, 0.03), 0.88, post_m)
	post.position = Vector3(0.0, 0.68, 0.0)
	mb_root.add_child(post)
	var body := ArtKit3D.make_skewed_box(Vector3(0.56, 0.38, 0.82), Vector2(0.04, 0.0), 1.04, tin_m)
	body.position = Vector3(0.0, 1.44, 0.0)
	mb_root.add_child(body)
	var roof := _make_cyl(0.28, 0.28, 0.84, brass_m)
	roof.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	roof.position = Vector3(0.0, 1.62, 0.0)
	mb_root.add_child(roof)
	var flag := _make_box(Vector3(0.04, 0.36, 0.14), flag_m)
	flag.position = Vector3(0.30, 1.56, 0.16)
	flag.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
	mb_root.add_child(flag)
	return mb_root


func _build_zoo_tech_board() -> Node3D:
	var root := Node3D.new()
	_root_3d.add_child(root)
	var oak_m := _mat(Color(0.46, 0.30, 0.18), 0.86)
	var slate_m := _mat(Color(0.14, 0.19, 0.22), 0.72)
	var brass_m := _mat(Color(0.86, 0.70, 0.34), 0.32)
	var cyan_m := _mat(Color(0.28, 0.90, 0.96), 0.18, 0.6)
	var amber_m := _mat(Color(0.96, 0.78, 0.28), 0.20, 0.5)
	for ex: float in [-1.5, 1.5]:
		var leg := _make_box(Vector3(0.18, 3.0, 0.18), oak_m)
		leg.position = Vector3(ex, 1.5, -0.10)
		root.add_child(leg)
	var frame := ArtKit3D.make_skewed_box(Vector3(3.6, 2.2, 0.14), Vector2(0.03, 0.0), 0.98, brass_m)
	frame.position = Vector3(0.0, 2.1, 0.0)
	root.add_child(frame)
	var board := _make_box(Vector3(3.38, 1.98, 0.16), slate_m)
	board.position = Vector3(0.0, 2.1, 0.01)
	root.add_child(board)
	var hdr := _make_label_3d("MAD-SCIENCE TECH BOARD")
	hdr.pixel_size = 0.0038
	hdr.position = Vector3(0.0, 2.86, 0.11)
	hdr.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	root.add_child(hdr)
	var nodes_xy: Array = [
		[-1.1, 2.25, "SCRUBBER", cyan_m],
		[0.0, 2.25, "CLOVER VAT", amber_m],
		[1.1, 2.25, "WAX SEALER", cyan_m],
		[-0.55, 1.55, "HYDRO GRID", amber_m],
		[0.55, 1.55, "NANOBOTS", cyan_m],
	]
	for n_i in nodes_xy.size():
		var nd: Array = nodes_xy[n_i]
		var box := _make_box(Vector3(0.76, 0.42, 0.08), brass_m)
		box.position = Vector3(float(nd[0]), float(nd[1]), 0.10)
		root.add_child(box)
		var gem := _make_sphere(0.09, nd[3])
		gem.position = Vector3(float(nd[0]) - 0.24, float(nd[1]), 0.16)
		root.add_child(gem)
		var nl := _make_label_3d(nd[2])
		nl.pixel_size = 0.0022
		nl.position = Vector3(float(nd[0]) + 0.08, float(nd[1]), 0.16)
		nl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		root.add_child(nl)
	return root


func _build_zoo_xray_board() -> Node3D:
	var root := Node3D.new()
	_root_3d.add_child(root)
	var iron_m := _mat(Color(0.22, 0.26, 0.30), 0.55)
	var brass_m := _mat(Color(0.86, 0.70, 0.34), 0.32)
	var xray_bg := _mat(Color(0.08, 0.18, 0.14), 0.35, 0.4)
	var glow_green := _mat(Color(0.46, 0.94, 0.32), 0.22, 0.65)
	var sil_m := _mat(Color(0.20, 0.38, 0.32), 0.60)
	for ex: float in [-1.5, 1.5]:
		var leg := _make_box(Vector3(0.18, 3.0, 0.18), iron_m)
		leg.position = Vector3(ex, 1.5, -0.10)
		root.add_child(leg)
	var frame := ArtKit3D.make_skewed_box(Vector3(3.6, 2.3, 0.16), Vector2(-0.03, 0.0), 0.98, brass_m)
	frame.position = Vector3(0.0, 2.1, 0.0)
	root.add_child(frame)
	var screen := _make_box(Vector3(3.38, 2.06, 0.18), xray_bg)
	screen.position = Vector3(0.0, 2.1, 0.01)
	root.add_child(screen)
	var hdr := _make_label_3d("GOAT RUMEN X-RAY MAP")
	hdr.pixel_size = 0.0036
	hdr.position = Vector3(0.0, 2.92, 0.12)
	hdr.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	root.add_child(hdr)
	# Goat torso X-ray silhouette + 3 glowing rumen chambers + pH/Yield dials
	var torso := _make_box(Vector3(1.45, 0.85, 0.06), sil_m)
	torso.position = Vector3(-0.35, 2.05, 0.11)
	root.add_child(torso)
	var head_s := _make_box(Vector3(0.46, 0.42, 0.06), sil_m)
	head_s.position = Vector3(-1.22, 2.38, 0.11)
	root.add_child(head_s)
	for ch_x: float in [-0.72, -0.34, 0.04]:
		var chamber := _make_sphere(0.22, glow_green)
		chamber.scale = Vector3(1.15, 0.95, 0.25)
		chamber.position = Vector3(ch_x, 2.05, 0.14)
		root.add_child(chamber)
	var face_m := _mat(Color(0.95, 0.93, 0.84), 0.5)
	var needle_m := _mat(Color(0.88, 0.22, 0.18), 0.35)
	var ph_dial := ArtKit3D.make_gauge_dial(0.24, brass_m, face_m, needle_m)
	(ph_dial["root"] as Node3D).position = Vector3(1.05, 2.35, 0.14)
	root.add_child(ph_dial["root"])
	var y_dial := ArtKit3D.make_gauge_dial(0.24, brass_m, face_m, needle_m)
	(y_dial["root"] as Node3D).position = Vector3(1.05, 1.65, 0.14)
	root.add_child(y_dial["root"])
	var ph_lbl := _make_label_3d("pH 6.2")
	ph_lbl.pixel_size = 0.0024
	ph_lbl.position = Vector3(1.05, 2.02, 0.16)
	ph_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	root.add_child(ph_lbl)
	var y_lbl := _make_label_3d("YIELD 35L")
	y_lbl.pixel_size = 0.0024
	y_lbl.position = Vector3(1.05, 1.32, 0.16)
	y_lbl.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	root.add_child(y_lbl)
	return root


func _animate_kitbash_actors(delta: float) -> void:
	_zoo_time += delta
	for act: Dictionary in _zoo_anim_actors:
		var k: String = act["kind"]
		if k == "spin_y":
			var sn: Node3D = act["node"]
			if is_instance_valid(sn):
				sn.rotation.y += delta * float(act.get("speed", 1.5))
		elif k == "spin_z":
			var szn: Node3D = act["node"]
			if is_instance_valid(szn):
				szn.rotation.z += delta * float(act.get("speed", 1.8))
		elif k == "bob_y":
			var bn: Node3D = act["node"]
			if is_instance_valid(bn):
				bn.position.y = float(act.get("base_y", 1.0)) + sin(_zoo_time * float(act.get("speed", 2.5))) * float(act.get("amp", 0.25))
		elif k == "dock_cycle":
			var beam: Node3D = act["beam"]
			var trolley: Node3D = act["trolley"]
			var pallet: Node3D = act["pallet"]
			var crate: Node3D = act["crate"]
			var load_x: float = float(act.get("load_x", 0.45))
			var stack_x: float = float(act.get("stack_x", -1.45))
			var truck_z: float = float(act.get("truck_z", -2.35))
			if is_instance_valid(beam) and is_instance_valid(trolley) and is_instance_valid(pallet) and is_instance_valid(crate):
				var cyc: float = fposmod(_zoo_time / 6.0, 1.0)
				if cyc < 0.20:
					# Empty pallet flips off the stack in an arc onto the dock loading spot
					var p: float = cyc / 0.20
					beam.position.z = 0.45
					trolley.position.z = 0.45
					pallet.visible = true
					var arc_y: float = lerpf(1.42, 0.83, p) + sin(p * PI) * 0.95
					pallet.position = Vector3(lerpf(stack_x, load_x, p), arc_y, 0.45)
					pallet.rotation_degrees = Vector3(0.0, 180.0, lerpf(0.0, 180.0, p))
					crate.visible = false
				elif cyc < 0.36:
					# Product crate drops onto the freshly flipped pallet
					var p: float = (cyc - 0.20) / 0.16
					beam.position.z = 0.45
					trolley.position.z = 0.45
					pallet.visible = true
					pallet.position = Vector3(load_x, 0.83, 0.45)
					pallet.rotation_degrees = Vector3(0.0, 180.0, 0.0)
					crate.visible = true
					crate.position = Vector3(load_x, lerpf(1.95, 0.90, p), 0.45)
				elif cyc < 0.50:
					# Lift loaded pallet off the dock
					var p: float = (cyc - 0.36) / 0.14
					var lift_y: float = lerpf(0.83, 2.25, p)
					beam.position.z = 0.45
					trolley.position.z = 0.45
					pallet.visible = true
					pallet.position = Vector3(load_x, lift_y, 0.45)
					crate.visible = true
					crate.position = Vector3(load_x, lift_y + 0.16, 0.45)
				elif cyc < 0.72:
					# Carry loaded pallet out over the open truck bed
					var p: float = (cyc - 0.50) / 0.22
					var cur_z: float = lerpf(0.45, truck_z, p)
					beam.position.z = cur_z
					trolley.position.z = cur_z
					pallet.visible = true
					pallet.position = Vector3(load_x, 2.25, cur_z)
					crate.visible = true
					crate.position = Vector3(load_x, 2.41, cur_z)
				elif cyc < 0.86:
					# Lower loaded pallet onto the open truck bed
					var p: float = (cyc - 0.72) / 0.14
					var drop_y: float = lerpf(2.25, 0.78, p)
					beam.position.z = truck_z
					trolley.position.z = truck_z
					pallet.visible = true
					pallet.position = Vector3(load_x, drop_y, truck_z)
					crate.visible = true
					crate.position = Vector3(load_x, drop_y + 0.16, truck_z)
				else:
					# Retract empty gantry back to dock while truck holds load briefly
					var p: float = (cyc - 0.86) / 0.14
					var ret_z: float = lerpf(truck_z, 0.45, p)
					beam.position.z = ret_z
					trolley.position.z = ret_z
					pallet.visible = p < 0.75
					pallet.position = Vector3(load_x, 0.78, truck_z)
					crate.visible = p < 0.75
					crate.position = Vector3(load_x, 0.94, truck_z)
		elif k == "hover_bob":
			var hn: Node3D = act["node"]
			if is_instance_valid(hn):
				hn.position.y = float(act["base_y"]) + sin(_zoo_time * 2.2) * 0.16
				hn.rotation.y += delta * float(act.get("rot_speed", 0.22))


func _terrain_height_at(x: float, z: float, fsize_m: Vector2) -> float:
	return _valley_env.terrain_height_at(x, z, fsize_m)


func _build_terrain_mesh_3d(fsize_m: Vector2) -> MeshInstance3D:
	return _valley_env.build_terrain_mesh(fsize_m)


func _place_nature_prop(parent: Node3D, res_path: String, pos: Vector3, target_dim: float, yaw_deg: float) -> void:
	var n: Node3D = _load_normalized_asset(res_path, target_dim, Vector3(0.0, yaw_deg, 0.0), 0.0)
	if n != null:
		if res_path.contains("kenney_nature/tree_"):
			_tint_kenney_tree(n, res_path.contains("_fall"))
		n.position = pos
		parent.add_child(n)


func _build_outer_landmarks_3d(fsize_m: Vector2) -> void:
	_hill_colliders.clear()
	_valley_env.build_outer_landmarks(self, _env_root, _explore_landmarks, fsize_m)


func _interact_with_landmark_3d(lm_idx: int) -> void:
	if lm_idx < 0 or lm_idx >= _explore_landmarks.size():
		return
	var lm: Dictionary = _explore_landmarks[lm_idx]
	var lm_kind: String = str(lm.get("kind", ""))
	var lm_id: String = str(lm.get("id", ""))
	var lm_title: String = str(lm.get("title", "Landmark"))
	var lm_root: Node3D = lm.get("root")
	var pos_3d: Vector3 = lm_root.global_position + Vector3(0.0, 2.2, 0.0) if is_instance_valid(lm_root) else farmer_pos

	if lm_kind == "power_cascade":
		if Game.cascade_tapped:
			spawn_floating_text_3d("Cascade Online (+80 kW)", pos_3d, Color(0.55, 0.94, 1.0))
			return
		if Game.cud >= 180.0:
			Game.cud -= 180.0
			Game.cascade_tapped = true
			Game.add_tech_points(2.0, "Tapped Great Cascade")
			Game.upgrades_changed.emit()
			Sfx.play("buy", -6.0, 0.1)
			spawn_floating_text_3d("+80 kW Cascade Tapped! (+2 TP)", pos_3d, Color(0.55, 0.96, 1.0))
		else:
			spawn_floating_text_3d("Need $180 to Tap Cascade", pos_3d, Color(1.0, 0.72, 0.36))
	elif lm_kind == "power_geo":
		if Game.geothermal_tapped:
			spawn_floating_text_3d("Geothermal Online (+150 kW)", pos_3d, Color(1.0, 0.62, 0.24))
			return
		if Game.cud >= 450.0:
			Game.cud -= 450.0
			Game.geothermal_tapped = true
			Game.add_tech_points(3.0, "Tapped Geothermal Vent")
			Game.upgrades_changed.emit()
			Sfx.play("buy", -6.0, 0.1)
			spawn_floating_text_3d("+150 kW Geothermal Tapped! (+3 TP)", pos_3d, Color(1.0, 0.68, 0.28))
		else:
			spawn_floating_text_3d("Need $450 to Tap Geothermal", pos_3d, Color(1.0, 0.72, 0.36))
	elif lm_kind == "gate_rockslide":
		if Game.rockslide_cleared:
			spawn_floating_text_3d("Rockslide Pass Open", pos_3d, Color(0.75, 0.96, 0.72))
			return
		var has_tech_rs: bool = Game.yard_machine_level("scrubber") > 0 or bool(Game.research_unlocked.get("scrubber", false))
		if not has_tech_rs:
			spawn_floating_text_3d("Unlock Scrubber Tech First!", pos_3d, Color(1.0, 0.65, 0.35))
			return
		if Game.cud >= 150.0 and Game.tech_points >= 2.0:
			Game.cud -= 150.0
			Game.tech_points -= 2.0
			Game.rockslide_cleared = true
			if lm.has("gate_node") and is_instance_valid(lm["gate_node"]):
				(lm["gate_node"] as Node3D).visible = false
			Game.upgrades_changed.emit()
			Sfx.play("buy", -6.0, 0.1)
			spawn_floating_text_3d("Bulldozer Repaired! Rockslide Cleared!", pos_3d, Color(0.98, 0.84, 0.32))
		else:
			spawn_floating_text_3d("Need $150 & 2 TP to Clear Rockslide", pos_3d, Color(1.0, 0.72, 0.36))
	elif lm_kind == "gate_dirt_se":
		if Game.dirt_se_cleared:
			spawn_floating_text_3d("SE Dirt Pile Cleared", pos_3d, Color(0.75, 0.96, 0.72))
			return
		var has_tech_dse: bool = Game.yard_machine_level("scrubber") > 0 or bool(Game.research_unlocked.get("scrubber", false))
		if not has_tech_dse:
			spawn_floating_text_3d("Unlock Scrubber Tech First!", pos_3d, Color(1.0, 0.65, 0.35))
			return
		if Game.cud >= 150.0 and Game.tech_points >= 2.0:
			Game.cud -= 150.0
			Game.tech_points -= 2.0
			Game.dirt_se_cleared = true
			if lm.has("gate_node") and is_instance_valid(lm["gate_node"]):
				(lm["gate_node"] as Node3D).visible = false
			Game.upgrades_changed.emit()
			Sfx.play("buy", -6.0, 0.1)
			spawn_floating_text_3d("Bulldozer Cleared SE Dirt Pile!", pos_3d, Color(0.98, 0.84, 0.32))
		else:
			spawn_floating_text_3d("Need $150 & 2 TP to Clear Dirt Pile", pos_3d, Color(1.0, 0.72, 0.36))
	elif lm_kind == "gate_bridge":
		if Game.bridge_built:
			spawn_floating_text_3d("River Bridge Open", pos_3d, Color(0.75, 0.96, 0.72))
			return
		if Game.yard_machine_level("dock") < 1:
			spawn_floating_text_3d("Build Loading Dock First!", pos_3d, Color(1.0, 0.65, 0.35))
			return
		if Game.cud >= 120.0 and Game.tech_points >= 1.0:
			Game.cud -= 120.0
			Game.tech_points -= 1.0
			Game.bridge_built = true
			if lm.has("bridge_node") and is_instance_valid(lm["bridge_node"]):
				(lm["bridge_node"] as Node3D).visible = true
			if lm.has("broken_node") and is_instance_valid(lm["broken_node"]):
				(lm["broken_node"] as Node3D).visible = false
			Game.upgrades_changed.emit()
			Sfx.play("buy", -6.0, 0.1)
			spawn_floating_text_3d("River Bridge Repaired!", pos_3d, Color(0.65, 0.96, 1.0))
		else:
			spawn_floating_text_3d("Need $120 & 1 TP to Build Bridge", pos_3d, Color(1.0, 0.72, 0.36))
	elif lm_kind == "annex_pasture":
		if Game.annex_field_unlocked:
			spawn_floating_text_3d("3rd Clover Pasture Open", pos_3d, Color(0.58, 0.96, 0.52))
			return
		if Game.cud >= 250.0 and Game.tech_points >= 4.0:
			Game.cud -= 250.0
			Game.tech_points -= 4.0
			Game.annex_field_unlocked = true
			if lm.has("field_node") and is_instance_valid(lm["field_node"]):
				(lm["field_node"] as Node3D).visible = true
			Game.upgrades_changed.emit()
			Sfx.play("buy", -6.0, 0.1)
			spawn_floating_text_3d("3rd Clover Pasture Unlocked!", pos_3d, Color(0.58, 0.98, 0.52))
		else:
			spawn_floating_text_3d("Need $250 & 4 TP to Unlock 3rd Pasture", pos_3d, Color(1.0, 0.72, 0.36))
	elif lm_kind in ["beehive", "mint", "resin", "salt"]:
		var target_st := "sealer" if lm_kind == "beehive" else ("bottler" if lm_kind == "mint" else ("baler" if lm_kind == "resin" else "hopper"))
		var has_req_machine: bool = (Game.yard_machine_level(target_st) > 0) or (lm_kind == "mint" and Game.yard_machine_level("fermenter") > 0)
		if Game.harvesters_placed.has(lm_id):
			spawn_floating_text_3d("%s -> %s Active" % [lm_title, target_st.capitalize()], pos_3d, Color(0.76, 0.96, 0.68))
			return
		if not has_req_machine:
			spawn_floating_text_3d("Inspecting %s: Build %s First!" % [lm_title, target_st.capitalize()], pos_3d, Color(1.0, 0.82, 0.42))
			return
		if Game.cud < 75.0:
			spawn_floating_text_3d("Need $75 to Place Harvester & Conveyor", pos_3d, Color(1.0, 0.72, 0.36))
			return
		Game.cud -= 75.0
		Game.harvesters_placed[lm_id] = true
		if lm_kind == "beehive":
			Game.beeswax_stock += 3
		elif lm_kind == "mint":
			Game.mint_stock += 3
		elif lm_kind == "resin":
			Game.resin_stock += 3
		elif lm_kind == "salt":
			Game.salt_stock += 3
		Game.add_tech_points(2.0, "Automated %s" % lm_title)
		if main != null and main.mill != null and is_instance_valid(lm_root):
			var harv_rig := _load_normalized_asset("res://assets/models/kept_poly_pixel/Electric_Miner.glb", 2.2, Vector3.ZERO, 0.0)
			if harv_rig != null:
				harv_rig.position = Vector3(1.6, 0.0, 1.4)
				lm_root.add_child(harv_rig)
			var from_2d: Vector2 = to_2d(lm_root.global_position) - main.mill.global_position
			var to_2d_st: Vector2 = main.mill.station_pos(target_st)
			Game.add_field_conveyor_line(from_2d, to_2d_st, lm_id, target_st)
		Game.upgrades_changed.emit()
		Sfx.play("buy", -6.0, 0.1)
		spawn_floating_text_3d("Harvester + Conveyor -> %s! (+2 TP)" % target_st.capitalize(), pos_3d, Color(0.55, 0.98, 0.65))
	elif lm_kind == "relic":
		if Game.relics_found.has(lm_id):
			spawn_floating_text_3d("%s Already Salvaged" % lm_title, pos_3d, Color(0.80, 0.80, 0.75))
			return
		Game.relics_found[lm_id] = true
		Game.add_tech_points(3.0, "Salvaged %s" % lm_title)
		Game.upgrades_changed.emit()
		Sfx.play("buy", -6.0, 0.15)
		spawn_floating_text_3d("Salvaged %s! +3 TP" % lm_title, pos_3d, Color(0.98, 0.88, 0.38))
	if main != null:
		main._write_save()
