## The heads-up display: a bar across the top with Cud, belly, sprint and
## streak, field progress and buttons (Barn, Goals, Herd, Stats, Fields,
## Menu); weather along the bottom; the field-cleared screen, milestone
## toasts, farmer notes, the trough-placement hint and touch buttons.
##
## Upgrades live in the barn (barn.gd in the world, barn_view.gd inside).
## Bigger screens (the barn, goals, herd, stats, fields, settings, pause)
## live in windows.gd.
class_name GameUI
extends CanvasLayer

signal next_field_requested
signal reset_requested
signal travel_requested(index: int)
signal replant_requested(index: int)
signal remix_requested(index: int)
## An on-screen touch button was pressed or released.
signal touch_action(action: String, pressed: bool)

var field: Field
var player: Goat
var main: Node

## Upgrades that appeared since you last looked (id -> true): NEW badges.
var new_ids: Dictionary = {}

var _known: Dictionary = {}  # Upgrades already unlocked (id -> true).
var _ready_count: int = 0
var _scan_timer: float = 0.0
var _ready_done: bool = false
var _barn_button: Button
var _barn_label: Label
var _herd_button: Button
var _fields_button: Button
var _journal_button: Button
var _music_icon: UiStyle.NavIcon
var _action_pills: Dictionary = {}
var _action_labels: Dictionary = {}
var _next_button: Button
var _done_label: Label
var _stars: StarsView
var _hint_label: Label
var _placement_label: Label
var _toast: PanelContainer
var _toast_label: Label
var _toast_queue: Array = []
var _note: PanelContainer
var _note_label: Label
var _note_queue: Array = []
var _chime_cooldown: float = 0.0
var _windows: Windows
var _hud_stomach_icon: UiStyle.StomachIcon

@onready var hud: Control = $HUD
@onready var cud_label: Label = $HUD/CudLabel
@onready var rate_label: Label = $HUD/RateLabel
@onready var belly_bar: ProgressBar = $HUD/BellyBar
@onready var belly_label: Label = $HUD/BellyLabel
@onready var status_label: Label = $HUD/StatusLabel
@onready var field_name_label: Label = $HUD/FieldNameLabel
@onready var field_bar: ProgressBar = $HUD/FieldBar
@onready var field_percent_label: Label = $HUD/FieldPercentLabel
@onready var conditions_label: Label = $HUD/ConditionsLabel
@onready var cleared_label: Label = $HUD/ClearedLabel


func _ready() -> void:
	_style_hud()
	_build_buttons()
	_build_overlays()
	_build_action_bar()
	_windows = Windows.new()
	_windows.ui = self
	add_child(_windows)
	_build_touch_controls()
	Game.upgrades_changed.connect(_scan_upgrades)
	Game.cud_paid.connect(_on_cud_paid)
	Game.milestone_reached.connect(_on_milestone)
	Game.note_requested.connect(_on_note)
	_scan_upgrades()
	_ready_done = true


func _process(delta: float) -> void:
	if get_tree().paused:
		if Input.is_action_just_pressed("pause") and not _windows.is_rebinding():
			toggle_pause()
		return
	var clean_2d: bool = main != null and bool(main.get("zelda_2d_mode"))
	if clean_2d:
		cud_label.text = "$%s" % format_number(Game.cud)
		rate_label.visible = false
	else:
		cud_label.text = "$%s  |  %d TP" % [format_number(Game.cud), int(floorf(Game.tech_points))]
		var per_minute: float = Game.cud_per_minute()
		var sup_kw: int = int(roundf(Game.total_power_supply()))
		var dem_kw: int = int(roundf(Game.mill_power_demand()))
		var rate_part: String = "+$%s/min" % format_number(per_minute) if per_minute > 0.0 else "Manual Loop"
		rate_label.text = "%s  ·  %d/%d kW" % [rate_part, sup_kw, dem_kw]
	_chime_cooldown -= delta
	_update_belly()
	_update_field()
	_update_nav_buttons()
	_update_action_bar()
	_hint_label.visible = false
	_scan_timer -= delta
	if _scan_timer <= 0.0:
		_scan_timer = 0.25
		_scan_upgrades()


# --- Public API (used by main.gd and windows.gd) ----------------------------------------

func format_number(value: float) -> String:
	return UiStyle.format_number(value)


func is_window_open() -> bool:
	return _windows.is_open()


func is_rebinding() -> bool:
	return _windows.is_rebinding()


func toggle_pause() -> void:
	if _windows.current == "pause":
		_windows.close()
	else:
		_windows.open("pause")


func open_barn() -> void:
	_windows.open_book("barn")


func toggle_barn() -> void:
	if _windows.is_book_open():
		_windows.close()
	else:
		_windows.open_book(_windows.book_tab)


func is_barn_open() -> bool:
	return _windows.is_book_open()


## How many upgrades you can afford right now (updated four times a second).
func affordable_count() -> int:
	return _ready_count


func show_offline_report(report: Dictionary) -> void:
	_windows.open_offline(report)


func set_placement_hint(text: String) -> void:
	_placement_label.text = text
	_placement_label.visible = text != ""


## Shows the "cleared" screen with the stars earned this time.
func show_field_cleared(earned: int, celebrate: bool) -> void:
	cleared_label.text = "%s cleared!" % field.field_name
	cleared_label.visible = true
	_stars.earned = earned
	_stars.visible = true
	_stars.queue_redraw()
	if Game.has_next_field() and Game.field_index == Game.highest_field:
		_next_button.text = Game.current_field_data().next_field_text
		_next_button.visible = true
	elif not Game.has_next_field():
		_done_label.text = "That's every field. Thanks for grazing!"
		_done_label.visible = true
	if celebrate:
		cleared_label.pivot_offset = cleared_label.size / 2.0
		cleared_label.scale = Vector2(0.6, 0.6)
		var tween := cleared_label.create_tween()
		tween.tween_property(cleared_label, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func hide_field_cleared() -> void:
	cleared_label.visible = false
	_next_button.visible = false
	_done_label.visible = false
	_stars.visible = false


## After moving to another field: new upgrades may appear.
func on_field_changed() -> void:
	_scan_upgrades()


func emit_travel(index: int) -> void:
	travel_requested.emit(index)


func emit_replant(index: int) -> void:
	replant_requested.emit(index)


func emit_remix(index: int) -> void:
	remix_requested.emit(index)


func emit_reset() -> void:
	reset_requested.emit()


# --- HUD ------------------------------------------------------------------------------

func _update_belly() -> void:
	if player == null:
		return
	var size: float = maxf(1.0, player.my_belly_size())
	var ratio: float = clampf(player.belly / size, 0.0, 1.0)
	belly_bar.visible = false
	if _hud_stomach_icon != null:
		_hud_stomach_icon.fill_ratio = ratio
	var herd_cnt: int = main.herd.size() if main != null else 1
	var g_name: String = player.goat_name if player.goat_name != "" else "Barnaby"
	if player.at_full_trough:
		belly_label.text = "%s: Trough backed up! Pumping to Hopper..." % g_name
		belly_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.42))
	elif player.is_belly_full():
		belly_label.text = "%s's Stomach Full! Walking to Trough..." % g_name
		belly_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45))
	else:
		belly_label.text = "%s  ·  Herd: %d / 6 Goats" % [g_name, herd_cnt]
		belly_label.add_theme_color_override("font_color", Color(UiStyle.TEXT_LIGHT, 0.90))
	var parts: Array = []
	if Game.frenzy_timer > 0.0:
		parts.append("Frenzy! %.0fs" % ceilf(Game.frenzy_timer))
	status_label.text = "  ·  ".join(parts)


func _update_field() -> void:
	if field == null:
		return
	var clean_2d: bool = main != null and bool(main.get("zelda_2d_mode"))
	var fraction: float = field.cleared_fraction()
	field_name_label.text = field.field_name
	field_bar.value = fraction
	if clean_2d:
		field_percent_label.text = "%d%% cleared" % floori(fraction * 100.0)
	else:
		var progress: String = "%d%% cleared  ·  %s" % [floori(fraction * 100.0), UiStyle.format_time(Game.field_time(Game.field_index))]
		if field.weeds_blocking():
			progress += "  ·  weeds need Tough stomach"
		elif field.river_blocking():
			progress += "  ·  build the Bridge"
		elif field.rocks_blocking() and fraction > 0.9:
			progress += "  ·  smash the rocks"
		field_percent_label.text = progress
	var conditions: Array = []
	var pinned: UpgradeData = Game.pinned_upgrade_data()
	if pinned != null:
		var cost: int = Game.cost_of(pinned)
		if Game.cud >= cost:
			conditions.append("Pin: %s (READY!)" % pinned.display_name)
		else:
			conditions.append("Pin: %s (%s / %s)" % [pinned.display_name, format_number(floorf(Game.cud)), format_number(cost)])
	if main != null and main.weather != null:
		conditions.append(main.weather.time_of_day())
		if main.weather.raining:
			conditions.append("Rain: grass regrows faster")
	if Game.fast_forward_on:
		conditions.append("Fast-forward x2")
	elif Game.stat("fast_forward") >= 1.0:
		conditions.append("Fast-forward: %s" % Settings.key_name("fast_forward"))
	conditions_label.text = "  ·  ".join(conditions)


func _on_cud_paid(_amount: float) -> void:
	if _chime_cooldown <= 0.0:
		_chime_cooldown = 0.35
		Sfx.play("payout", -18.0, 0.03)
	cud_label.scale = Vector2(1.08, 1.08)
	var pulse := cud_label.create_tween()
	pulse.tween_property(cud_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# --- Top bar buttons and the barn --------------------------------------------------------

func _build_buttons() -> void:
	var row := HBoxContainer.new()
	var clean_2d: bool = (get_parent() != null and get_parent().get("zelda_2d_mode") == true) or (main != null and main.get("zelda_2d_mode") == true)
	row.position = Vector2(752.0, 660.0) if clean_2d else Vector2(760.0, 14.0)
	row.custom_minimum_size = Vector2(504.0, 42.0)
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 6)
	hud.add_child(row)

	# Unified Physical Farm Journal prompt badge (opened physically with Tab / J / B in 1st-person!)
	_barn_button = _make_nav_button("Farm Journal [Tab / J]", "journal", Color(0.54, 0.34, 0.20), UiStyle.TEXT_LIGHT, 210.0)
	_barn_button.tooltip_text = "Open your physical leather-bound Farm Journal (Tab, J, or B) to access Barn Upgrades, Herd & Fusion, Farmer Gadgets, Pastures, and Goals."
	_barn_button.pressed.connect(func() -> void: toggle_barn())
	row.add_child(_barn_button)

	_update_nav_buttons()


func _make_nav_button(label_text: String, icon_kind: String, fill: Color, ink: Color, min_width: float) -> Button:
	var button := Button.new()
	button.text = ""
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(min_width, 42.0)
	UiStyle.style_button(button, fill, ink, 13)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	button.add_child(margin)
	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 8)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(hbox)
	hbox.add_child(UiStyle.NavIcon.new(icon_kind, ink))
	var lbl := UiStyle.make_label(label_text, 13, ink, true)
	hbox.add_child(lbl)
	_barn_label = lbl
	return button


func _update_nav_buttons() -> void:
	if _music_icon != null and _music_icon.muted != Settings.music_muted:
		_music_icon.muted = Settings.music_muted


## Notices newly unlocked upgrades (NEW badges, a sound, a toast pointing to
## the barn) and counts what you can afford.
func _scan_upgrades() -> void:
	var fresh: Array = []
	var count: int = 0
	for upgrade: UpgradeData in Upgrades.ALL:
		if Game.is_unlocked(upgrade) and not _known.has(upgrade.id):
			_known[upgrade.id] = true
			if _ready_done:
				new_ids[upgrade.id] = true
				fresh.append(upgrade.display_name)
		if Game.can_buy(upgrade):
			count += 1
	if not fresh.is_empty():
		Sfx.play("unlock", -12.0, 0.0)
		if fresh.size() == 1:
			_queue_toast("New in the barn: %s" % fresh[0])
		else:
			_queue_toast("%d new upgrades in the barn" % fresh.size())
	_ready_count = count
	if count > 0:
		Game.show_note("barn")
	if _barn_label != null:
		_barn_label.text = "Journal [Tab / J] (%d)" % count if count > 0 else "Farm Journal [Tab / J]"


# --- Minimal Bottom Ability Strip (only unlocked special abilities & urgent prompts) ---

func _build_action_bar() -> void:
	var bar := HBoxContainer.new()
	bar.position = Vector2(720.0, 676.0)
	bar.custom_minimum_size = Vector2(540.0, 32.0)
	bar.alignment = BoxContainer.ALIGNMENT_END
	bar.add_theme_constant_override("separation", 8)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(bar)

	_add_action_pill(bar, "interact", Settings.key_name("interact"), "Interact", "interact")
	_add_action_pill(bar, "whistle", Settings.key_name("whistle"), "Whistle Herd", "whistle")
	_add_action_pill(bar, "fast_forward", Settings.key_name("fast_forward"), "2x Speed", "fast_forward")


func _add_action_pill(parent: HBoxContainer, id: String, key_text: String, desc_text: String, action_name: String) -> void:
	var pill := PanelContainer.new()
	var style := UiStyle.flat(Color(0.14, 0.22, 0.12, 0.84), 8)
	style.border_color = Color(1.0, 1.0, 1.0, 0.20)
	style.set_border_width_all(1)
	style.content_margin_left = 8.0
	style.content_margin_right = 10.0
	style.content_margin_top = 4.0
	style.content_margin_bottom = 4.0
	pill.add_theme_stylebox_override("panel", style)
	pill.mouse_filter = Control.MOUSE_FILTER_PASS if action_name != "" else Control.MOUSE_FILTER_IGNORE
	pill.visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_child(row)

	var key_cap := PanelContainer.new()
	var cap_style := UiStyle.flat(Color(0.96, 0.92, 0.82), 5)
	cap_style.content_margin_left = 6.0
	cap_style.content_margin_right = 6.0
	cap_style.content_margin_top = 1.0
	cap_style.content_margin_bottom = 1.0
	key_cap.add_theme_stylebox_override("panel", cap_style)
	key_cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var key_lbl := UiStyle.make_label(key_text, 11, UiStyle.TEXT_DARK, true)
	key_cap.add_child(key_lbl)
	row.add_child(key_cap)

	var desc_lbl := UiStyle.make_label(desc_text, 12, UiStyle.TEXT_LIGHT, true)
	row.add_child(desc_lbl)

	if action_name == "fast_forward":
		pill.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
				Game.fast_forward_on = not Game.fast_forward_on
		)
	elif action_name != "":
		pill.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
				touch_action.emit(action_name, ev.pressed)
		)

	parent.add_child(pill)
	_action_pills[id] = pill
	_action_labels[id] = {"key": key_lbl, "desc": desc_lbl, "style": style}


func _update_action_bar() -> void:
	if _action_pills.is_empty():
		return

	# Contextual [E] interact keycap only when manual barf or rock headbutting is active
	var interact_pill: Control = _action_pills["interact"]
	var interact_desc: String = ""
	var interact_urgent: bool = false
	if player != null and Settings.manual_barf and player.can_barf():
		interact_desc = "Blarf at Trough"
		interact_urgent = player.is_belly_full()
	elif field != null and field.rocks_blocking() and Game.stat("headbutt") > 0.0:
		interact_desc = "Smash Rock"
	interact_pill.visible = interact_desc != ""
	if interact_pill.visible:
		_action_labels["interact"]["key"].text = Settings.key_name("interact")
		_action_labels["interact"]["desc"].text = interact_desc
		var int_style: StyleBoxFlat = _action_labels["interact"]["style"]
		int_style.bg_color = Color(0.76, 0.36, 0.16, 0.95) if interact_urgent else Color(0.14, 0.22, 0.12, 0.84)

	var has_herd: bool = Game.stat("goat_count") > 0.0
	_action_pills["whistle"].visible = has_herd
	if has_herd:
		_action_labels["whistle"]["key"].text = Settings.key_name("whistle")

	var has_ff: bool = Game.stat("fast_forward") >= 1.0
	_action_pills["fast_forward"].visible = has_ff
	if has_ff:
		_action_labels["fast_forward"]["key"].text = Settings.key_name("fast_forward")
		_action_labels["fast_forward"]["desc"].text = "2x Speed (ON)" if Game.fast_forward_on else "2x Speed"
		var ff_style: StyleBoxFlat = _action_labels["fast_forward"]["style"]
		ff_style.bg_color = Color(0.24, 0.56, 0.25, 0.92) if Game.fast_forward_on else Color(0.14, 0.22, 0.12, 0.84)


# --- Overlays: cleared screen, hint, toasts, notes ------------------------------

func _build_overlays() -> void:
	_stars = StarsView.new()
	_stars.star_size = 34.0
	_stars.position = Vector2(640.0 - 61.0, 344.0)
	_stars.visible = false
	hud.add_child(_stars)

	_next_button = Button.new()
	_next_button.visible = false
	_next_button.position = Vector2(440.0, 404.0)
	_next_button.size = Vector2(400.0, 54.0)
	UiStyle.style_button(_next_button, UiStyle.ACTION_GREEN, UiStyle.TEXT_LIGHT, 18)
	_next_button.pressed.connect(func() -> void: next_field_requested.emit())
	hud.add_child(_next_button)

	_done_label = UiStyle.make_label("", 22, UiStyle.TEXT_LIGHT, true)
	_done_label.visible = false
	_done_label.position = Vector2(240.0, 404.0)
	_done_label.size = Vector2(800.0, 40.0)
	_done_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_done_label.add_theme_color_override("font_outline_color", UiStyle.OUTLINE)
	_done_label.add_theme_constant_override("outline_size", 8)
	hud.add_child(_done_label)

	_hint_label = UiStyle.make_label("Move with WASD or Left-Click  ·  Hold Space to Chomp  ·  Blarf into the trough when full", 14, Color(UiStyle.TEXT_LIGHT, 0.92), true)
	_hint_label.position = Vector2(240.0, 678.0)
	_hint_label.size = Vector2(800.0, 22.0)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_color_override("font_outline_color", UiStyle.OUTLINE)
	_hint_label.add_theme_constant_override("outline_size", 5)
	hud.add_child(_hint_label)

	_placement_label = UiStyle.make_label("", 16, UiStyle.TEXT_LIGHT, true)
	_placement_label.visible = false
	_placement_label.position = Vector2(240.0, 84.0)
	_placement_label.size = Vector2(800.0, 30.0)
	_placement_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_placement_label.add_theme_color_override("font_outline_color", UiStyle.OUTLINE)
	_placement_label.add_theme_constant_override("outline_size", 6)
	hud.add_child(_placement_label)

	_toast = PanelContainer.new()
	var toast_style := UiStyle.flat(Color(0.20, 0.30, 0.17, 0.95), 14)
	toast_style.set_content_margin_all(12.0)
	_toast.add_theme_stylebox_override("panel", toast_style)
	_toast.position = Vector2(440.0, 596.0)
	_toast.custom_minimum_size = Vector2(400.0, 0.0)
	_toast.visible = false
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_label = UiStyle.make_label("", 15, UiStyle.TEXT_LIGHT, true)
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast.add_child(_toast_label)
	add_child(_toast)

	_note = PanelContainer.new()
	var note_style := UiStyle.flat(Color(0.99, 0.96, 0.86), 6)
	note_style.set_content_margin_all(16.0)
	note_style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	note_style.shadow_size = 10
	_note.add_theme_stylebox_override("panel", note_style)
	_note.position = Vector2(56.0, 470.0)
	_note.custom_minimum_size = Vector2(360.0, 0.0)
	_note.rotation = -0.02
	_note.visible = false
	var note_rows := VBoxContainer.new()
	note_rows.add_theme_constant_override("separation", 8)
	_note.add_child(note_rows)
	note_rows.add_child(UiStyle.make_label("A note from the farmer", 13, UiStyle.TEXT_MUTED, true))
	_note_label = UiStyle.make_label("", 15, UiStyle.TEXT_DARK, false)
	_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note_label.custom_minimum_size = Vector2(328.0, 0.0)
	note_rows.add_child(_note_label)
	var okay := Button.new()
	okay.text = "Okay"
	UiStyle.style_button(okay, UiStyle.ACTION_GREEN, UiStyle.TEXT_LIGHT, 14)
	okay.pressed.connect(_next_note)
	note_rows.add_child(okay)
	add_child(_note)


func _on_milestone(milestone: Dictionary) -> void:
	_queue_toast("Milestone: %s\n%s" % [milestone["name"], milestone["reward"]])


func _queue_toast(text: String) -> void:
	_toast_queue.append(text)
	if not _toast.visible:
		_show_next_toast()


func _show_next_toast() -> void:
	if _toast_queue.is_empty():
		_toast.visible = false
		return
	_toast_label.text = _toast_queue.pop_front()
	_toast.visible = true
	_toast.modulate.a = 0.0
	Sfx.play("unlock", -8.0, 0.0)
	var tween := _toast.create_tween()
	tween.tween_property(_toast, "modulate:a", 1.0, 0.3)
	tween.tween_interval(3.0)
	tween.tween_property(_toast, "modulate:a", 0.0, 0.5)
	tween.tween_callback(_show_next_toast)


func _on_note(note_id: String) -> void:
	if note_id == "start":
		return
	_note_queue.append(Notes.ALL[note_id])
	if not _note.visible:
		_next_note()


func _next_note() -> void:
	if _note_queue.is_empty():
		_note.visible = false
		return
	_note_label.text = _note_queue.pop_front()
	_note.visible = true
	_note.reset_size()


# --- Touch controls -------------------------------------------------------------

## Buttons for phones and tablets (also usable with a mouse).
func _build_touch_controls() -> void:
	if not DisplayServer.is_touchscreen_available():
		return
	var row := HBoxContainer.new()
	row.position = Vector2(48.0, 628.0)
	row.add_theme_constant_override("separation", 8)
	hud.add_child(row)
	for entry: Array in [["Chomp", "chomp"], ["Sprint", "sprint"], ["Act", "interact"], ["Whistle", "whistle"], ["Flag", "flag"]]:
		var button := Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(76.0, 48.0)
		UiStyle.style_button(button, Color(1.0, 1.0, 1.0, 0.85), UiStyle.TEXT_DARK, 14)
		var action: String = entry[1]
		button.button_down.connect(func() -> void: touch_action.emit(action, true))
		button.button_up.connect(func() -> void: touch_action.emit(action, false))
		row.add_child(button)


# --- Styling -------------------------------------------------------------------

func _style_hud() -> void:
	var clean_2d: bool = (get_parent() != null and get_parent().get("zelda_2d_mode") == true) or (main != null and main.get("zelda_2d_mode") == true)
	if clean_2d:
		if has_node("HUDBackdrop"):
			(get_node("HUDBackdrop") as CanvasItem).visible = false
		if hud.has_node("CudIcon"):
			(hud.get_node("CudIcon") as CanvasItem).visible = false
		var cream_bg := Color(0.96, 0.94, 0.87, 0.98)
		var forest_ink := Color(0.18, 0.36, 0.22)

		var cash_pill := Panel.new()
		cash_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cash_pill.position = Vector2(20.0, 16.0)
		cash_pill.size = Vector2(206.0, 56.0)
		var cp_sb := UiStyle.flat(cream_bg, 28)
		cp_sb.shadow_color = Color(0.12, 0.22, 0.14, 0.18)
		cp_sb.shadow_size = 6
		cp_sb.shadow_offset = Vector2(0, 3)
		cash_pill.add_theme_stylebox_override("panel", cp_sb)
		hud.add_child(cash_pill)
		hud.move_child(cash_pill, 0)

		var coin_badge := Panel.new()
		coin_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		coin_badge.position = Vector2(158.0, 10.0)
		coin_badge.size = Vector2(36.0, 36.0)
		coin_badge.add_theme_stylebox_override("panel", UiStyle.flat(Color(0.96, 0.78, 0.24), 18))
		cash_pill.add_child(coin_badge)
		var coin_lbl := UiStyle.make_label("$", 20, Color(0.76, 0.52, 0.08), true)
		coin_lbl.position = Vector2(11.0, 4.0)
		coin_badge.add_child(coin_lbl)

		var prog_pill := Panel.new()
		prog_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prog_pill.position = Vector2(934.0, 16.0)
		prog_pill.size = Vector2(326.0, 56.0)
		var pp_sb := UiStyle.flat(cream_bg, 28)
		pp_sb.shadow_color = Color(0.12, 0.22, 0.14, 0.18)
		pp_sb.shadow_size = 6
		pp_sb.shadow_offset = Vector2(0, 3)
		prog_pill.add_theme_stylebox_override("panel", pp_sb)
		hud.add_child(prog_pill)
		hud.move_child(prog_pill, 0)

		cud_label.position = Vector2(44.0, 22.0)
		cud_label.add_theme_font_override("font", UiStyle.BOLD_FONT)
		cud_label.add_theme_font_size_override("font_size", 30)
		cud_label.add_theme_color_override("font_color", forest_ink)
		cud_label.pivot_offset = Vector2(0.0, cud_label.size.y / 2.0)
		rate_label.visible = false
		belly_label.visible = false
		status_label.visible = false
		belly_bar.visible = false
		field_name_label.visible = false
		field_bar.position = Vector2(948.0, 26.0)
		field_bar.size = Vector2(142.0, 36.0)
		field_bar.add_theme_stylebox_override("background", UiStyle.flat(Color(0.87, 0.85, 0.76), 18))
		field_bar.add_theme_stylebox_override("fill", UiStyle.flat(Color(0.21, 0.44, 0.28), 18))
		field_percent_label.position = Vector2(1102.0, 31.0)
		field_percent_label.add_theme_font_override("font", UiStyle.BOLD_FONT)
		field_percent_label.add_theme_font_size_override("font_size", 18)
		field_percent_label.add_theme_color_override("font_color", forest_ink)
		conditions_label.visible = false
		if _barn_button != null and _barn_button.get_parent() != null:
			(_barn_button.get_parent() as Control).position = Vector2(752.0, 660.0)
		cleared_label.add_theme_font_override("font", UiStyle.BOLD_FONT)
		cleared_label.add_theme_color_override("font_color", forest_ink)
		return
	cud_label.add_theme_font_override("font", UiStyle.BOLD_FONT)
	cud_label.add_theme_color_override("font_color", UiStyle.TEXT_LIGHT)
	cud_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.35))
	cud_label.add_theme_constant_override("shadow_offset_y", 2)
	cud_label.pivot_offset = Vector2(0.0, cud_label.size.y / 2.0)
	rate_label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55, 0.9))
	belly_label.add_theme_color_override("font_color", Color(UiStyle.TEXT_LIGHT, 0.7))
	status_label.add_theme_color_override("font_color", Color(UiStyle.TEXT_LIGHT, 0.65))
	belly_bar.visible = false
	_hud_stomach_icon = UiStyle.StomachIcon.new(Vector2(44.0, 44.0))
	_hud_stomach_icon.position = Vector2(268.0, 14.0)
	hud.add_child(_hud_stomach_icon)
	belly_label.position.x = 320.0
	status_label.position.x = 320.0
	field_name_label.add_theme_font_override("font", UiStyle.BOLD_FONT)
	field_name_label.add_theme_color_override("font_color", UiStyle.TEXT_LIGHT)
	field_percent_label.add_theme_color_override("font_color", Color(UiStyle.TEXT_LIGHT, 0.75))
	conditions_label.add_theme_color_override("font_color", Color(UiStyle.TEXT_LIGHT, 0.6))
	field_bar.add_theme_stylebox_override("background", UiStyle.flat(Color(0.0, 0.0, 0.0, 0.3), 6))
	field_bar.add_theme_stylebox_override("fill", UiStyle.flat(Color(0.62, 0.84, 0.40), 6))
	cleared_label.add_theme_font_override("font", UiStyle.BOLD_FONT)
	cleared_label.add_theme_color_override("font_color", UiStyle.TEXT_LIGHT)
	cleared_label.add_theme_color_override("font_outline_color", UiStyle.OUTLINE)
	cleared_label.add_theme_constant_override("outline_size", 12)
	conditions_label.add_theme_color_override("font_outline_color", UiStyle.OUTLINE)
	conditions_label.add_theme_constant_override("outline_size", 4)
