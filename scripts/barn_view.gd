## Inside the Tech Tree tab of the Farm Journal: switches between the zoomed-out
## Civilization-style Tech Tree graph, the All Upgrades list, or granular branch
## shelves (Legs, Mouth, Belly, Weeds, Pasture, Herd, Instincts, Troughs, Hat rack).
class_name BarnView
extends VBoxContainer

const EVERYTHING: String = "All upgrades"
const TREE: String = "Tech tree"
const HATS: String = "Hat rack"
const GRANULAR_BRANCHES: Array = ["Legs", "Mouth", "Belly", "Weeds", "Pasture", "Herd", "Instincts"]
const SHELF_BG := Color(0.84, 0.77, 0.65)
const SHELF_ON := Color(0.99, 0.96, 0.87)
const SHELF_TEXT := Color(0.24, 0.16, 0.10)

## The view shown last time, defaulting to the Civilization-style Tech Tree.
static var last_tab: String = TREE
static var buy_amount: int = 1
static var show_maxed: bool = false

var ui: GameUI

var _tab: String = TREE
var _tab_buttons: Dictionary = {}  # tab -> Button
var _buy_mode_button: Button
var _zoom_out_button: Button
var _zoom_reset_button: Button
var _zoom_in_button: Button
var _center_tree_button: Button
var _active_tree: TechTree = null
var _holder: MarginContainer
var _grid: GridContainer
var _cards: Dictionary = {}  # upgrade id -> {"button", "content", "cost", "level", "preview", "badge", "glow", "accent"}
var _refresh_timer: float = 0.0


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	# Granular sub-tab bar inside the Tech Tree Journal section, parted across the Left Page & Right Page!
	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 0)
	add_child(top_bar)

	var left_bar := HBoxContainer.new()
	left_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_bar.add_theme_constant_override("separation", 4)
	top_bar.add_child(left_bar)

	var valley_gap := Control.new()
	valley_gap.custom_minimum_size = Vector2(68.0, 0.0)
	top_bar.add_child(valley_gap)

	var right_bar := HBoxContainer.new()
	right_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_bar.add_theme_constant_override("separation", 4)
	top_bar.add_child(right_bar)

	var tabs: Array = [TREE, EVERYTHING] + GRANULAR_BRANCHES
	for t_idx in tabs.size():
		var tab: String = tabs[t_idx]
		var is_primary: bool = (tab == TREE or tab == EVERYTHING)
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.custom_minimum_size = Vector2(98.0 if is_primary else 68.0, 28.0)
		button.pressed.connect(func() -> void:
			var prev_t: String = _tab
			_show_tab(tab)
			if prev_t != tab and ui != null and ui.get("_windows") != null:
				ui._windows.trigger_page_turn_effect(1 if tabs.find(tab) >= tabs.find(prev_t) else -1)
		)
		var margin := MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.add_theme_constant_override("margin_left", 4)
		margin.add_theme_constant_override("margin_right", 4)
		button.add_child(margin)
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.add_theme_constant_override("separation", 3)
		margin.add_child(row)
		var icon := UiStyle.BranchIcon.new(tab, 7.5)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		var label := UiStyle.make_label(tab, 11, SHELF_TEXT, true)
		label.clip_text = true
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var count_badge := UiStyle.make_label("", 10, Color.WHITE, true)
		var count_box := UiStyle.flat(UiStyle.ACTION_GREEN, 5)
		count_box.content_margin_left = 3.0
		count_box.content_margin_right = 3.0
		count_badge.add_theme_stylebox_override("normal", count_box)
		count_badge.visible = false
		row.add_child(count_badge)
		if t_idx < 6:
			left_bar.add_child(button)
		else:
			right_bar.add_child(button)
		_tab_buttons[tab] = {"button": button, "label": label, "badge": count_badge}

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_bar.add_child(spacer)

	_zoom_out_button = Button.new()
	_zoom_out_button.text = "-"
	_zoom_out_button.custom_minimum_size = Vector2(24.0, 28.0)
	_zoom_out_button.tooltip_text = "Zoom out Tech Tree"
	UiStyle.style_button(_zoom_out_button, SHELF_BG.lightened(0.08), SHELF_TEXT, 13)
	_zoom_out_button.pressed.connect(func() -> void:
		if _active_tree != null:
			_active_tree.zoom_by(1.0 / 1.15)
			_update_zoom_label()
	)
	right_bar.add_child(_zoom_out_button)

	_zoom_reset_button = Button.new()
	_zoom_reset_button.text = "58%"
	_zoom_reset_button.custom_minimum_size = Vector2(44.0, 28.0)
	_zoom_reset_button.tooltip_text = "Reset Tech Tree zoom & center on rightmost progression row"
	UiStyle.style_button(_zoom_reset_button, SHELF_BG.lightened(0.08), SHELF_TEXT, 11)
	_zoom_reset_button.pressed.connect(func() -> void:
		if _active_tree != null:
			_active_tree.focus_available(true)
			_update_zoom_label()
	)
	right_bar.add_child(_zoom_reset_button)

	_zoom_in_button = Button.new()
	_zoom_in_button.text = "+"
	_zoom_in_button.custom_minimum_size = Vector2(24.0, 28.0)
	_zoom_in_button.tooltip_text = "Zoom in Tech Tree"
	UiStyle.style_button(_zoom_in_button, SHELF_BG.lightened(0.08), SHELF_TEXT, 13)
	_zoom_in_button.pressed.connect(func() -> void:
		if _active_tree != null:
			_active_tree.zoom_by(1.15)
			_update_zoom_label()
	)
	right_bar.add_child(_zoom_in_button)

	_center_tree_button = Button.new()
	_center_tree_button.text = "Center"
	_center_tree_button.custom_minimum_size = Vector2(60.0, 28.0)
	_center_tree_button.tooltip_text = "Center horizontally on your right-most unlocked progression row."
	UiStyle.style_button(_center_tree_button, SHELF_BG.lightened(0.08), SHELF_TEXT, 11)
	_center_tree_button.pressed.connect(func() -> void:
		if _active_tree != null:
			_active_tree.focus_available(false)
			_update_zoom_label()
	)
	right_bar.add_child(_center_tree_button)

	_buy_mode_button = Button.new()
	_buy_mode_button.custom_minimum_size = Vector2(68.0, 28.0)
	_buy_mode_button.tooltip_text = "Click to cycle how many levels a single click buys. Right-click any upgrade to pin it to the HUD."
	UiStyle.style_button(_buy_mode_button, SHELF_ON, UiStyle.TEXT_DARK, 11)
	_buy_mode_button.pressed.connect(_cycle_buy_amount)
	right_bar.add_child(_buy_mode_button)
	_update_buy_mode_label()

	_holder = MarginContainer.new()
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_holder)
	Settings.changed.connect(_on_settings_changed)
	if not _tab_buttons.has(last_tab):
		last_tab = TREE
	_show_tab(last_tab)


func _update_zoom_label() -> void:
	if _zoom_reset_button != null and _active_tree != null:
		_zoom_reset_button.text = "%d%%" % _active_tree.get_zoom_percent()


func _process(delta: float) -> void:
	_refresh_timer -= delta
	if _refresh_timer <= 0.0:
		_refresh_timer = 0.15
		_refresh()
		_update_zoom_label()


func _show_tab(tab: String) -> void:
	_tab = tab
	last_tab = tab
	_active_tree = null
	for child in _holder.get_children():
		child.queue_free()
	_cards.clear()
	_grid = null
	var is_tree: bool = (tab == TREE)
	if _center_tree_button != null:
		_center_tree_button.visible = is_tree
	if _zoom_out_button != null:
		_zoom_out_button.visible = is_tree
	if _zoom_reset_button != null:
		_zoom_reset_button.visible = is_tree
	if _zoom_in_button != null:
		_zoom_in_button.visible = is_tree
	match tab:
		TREE:
			var tree := TechTree.new()
			tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
			tree.custom_minimum_size = Vector2(0.0, 0.0)
			_holder.add_child(tree)
			_active_tree = tree
			_update_zoom_label()
		HATS:
			_build_hats()
		_:
			_build_shelf(tab)
	_refresh()


# --- Upgrade shelves -----------------------------------------------------------------

func _build_shelf(tab: String) -> void:
	var scroller := ScrollContainer.new()
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_holder.add_child(scroller)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	scroller.add_child(column)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 68)
	_grid.add_theme_constant_override("v_separation", 10)
	column.add_child(_grid)
	var shown: int = 0
	var later: int = 0
	# Upgrades you can still buy first (in tree order), maxed ones at the end.
	var open_ones: Array = []
	var maxed_ones: Array = []
	for upgrade: UpgradeData in Upgrades.ALL:
		if tab != EVERYTHING and upgrade.branch != tab:
			continue
		if not Game.is_unlocked(upgrade):
			later += 1
			continue
		if Game.is_maxed(upgrade):
			maxed_ones.append(upgrade)
		else:
			open_ones.append(upgrade)
	for upgrade: UpgradeData in open_ones:
		_add_card(upgrade)
		shown += 1
	if show_maxed:
		for upgrade_m: UpgradeData in maxed_ones:
			_add_card(upgrade_m)
			shown += 1
	var footer_row := HBoxContainer.new()
	footer_row.add_theme_constant_override("separation", 12)
	column.add_child(footer_row)
	if not maxed_ones.is_empty():
		var toggle_max_btn := Button.new()
		toggle_max_btn.text = "Hide Maxed (%d)" % maxed_ones.size() if show_maxed else "Show Maxed (%d)" % maxed_ones.size()
		toggle_max_btn.custom_minimum_size = Vector2(150.0, 28.0)
		UiStyle.style_button(toggle_max_btn, SHELF_BG.lightened(0.08), SHELF_TEXT, 12)
		toggle_max_btn.pressed.connect(func() -> void:
			show_maxed = not show_maxed
			_show_tab(_tab)
		)
		footer_row.add_child(toggle_max_btn)
	var note: String = ""
	if open_ones.is_empty() and not show_maxed:
		note = "All unlocked upgrades on this shelf are maxed!" if not maxed_ones.is_empty() else "Nothing on this shelf yet. Keep grazing."
	if later > 0:
		note += ("  ·  " if note != "" else "") + "+%d more unlock as you progress" % later
	if note != "":
		var note_lbl := UiStyle.make_label(note, 12, SHELF_TEXT, false)
		note_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		footer_row.add_child(note_lbl)


func _add_card(upgrade: UpgradeData) -> void:
	var big: bool = Settings.large_text
	var accent: Color = UiStyle.BRANCH_COLORS.get(upgrade.branch, Color(0.6, 0.6, 0.6))
	var button := Button.new()
	button.custom_minimum_size = Vector2(0.0, 98.0 if big else 88.0)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.tooltip_text = "%s\nShift-click to buy max. Right-click to pin to the top bar." % upgrade.description
	button.pressed.connect(_on_card_pressed.bind(upgrade, button))
	button.gui_input.connect(_on_card_gui_input.bind(upgrade))
	button.mouse_entered.connect(_on_card_hovered.bind(upgrade))

	var content := MarginContainer.new()
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_theme_constant_override("margin_left", 14)
	content.add_theme_constant_override("margin_top", 8)
	content.add_theme_constant_override("margin_right", 12)
	content.add_theme_constant_override("margin_bottom", 8)
	button.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var main_hbox := HBoxContainer.new()
	main_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_hbox.add_theme_constant_override("separation", 10)
	content.add_child(main_hbox)

	var medallion := UiStyle.BranchIcon.new(upgrade.branch, 18.0)
	medallion.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	main_hbox.add_child(medallion)

	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 3)
	main_hbox.add_child(rows)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 6)
	rows.add_child(top_row)
	var name_label := UiStyle.make_label(upgrade.display_name, 18 if big else 16, UiStyle.TEXT_DARK, true)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	top_row.add_child(name_label)
	var pin_badge := UiStyle.make_label("PIN", 11, Color(1.0, 1.0, 1.0), true)
	var pin_box := UiStyle.flat(Color(0.32, 0.56, 0.25), 6)
	pin_box.content_margin_left = 5.0
	pin_box.content_margin_right = 5.0
	pin_badge.add_theme_stylebox_override("normal", pin_box)
	pin_badge.visible = false
	top_row.add_child(pin_badge)
	var badge := UiStyle.make_label("NEW", 11, Color(1.0, 1.0, 1.0), true)
	var badge_box := UiStyle.flat(Color(0.90, 0.40, 0.30), 6)
	badge_box.content_margin_left = 5.0
	badge_box.content_margin_right = 5.0
	badge.add_theme_stylebox_override("normal", badge_box)
	badge.visible = false
	top_row.add_child(badge)
	var cost_label := UiStyle.make_label("", 15 if big else 14, Color.WHITE, true)
	top_row.add_child(cost_label)

	var description := UiStyle.make_label(upgrade.description, 13 if big else 12, UiStyle.TEXT_MUTED, false)
	description.clip_text = true
	rows.add_child(description)

	var bottom_row := HBoxContainer.new()
	bottom_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_row.add_theme_constant_override("separation", 8)
	rows.add_child(bottom_row)
	var preview := UiStyle.make_label("", 13 if big else 12, UiStyle.COST_OK, true)
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.clip_text = true
	bottom_row.add_child(preview)
	var level_label := UiStyle.make_label("", 12, UiStyle.TEXT_MUTED, true)
	bottom_row.add_child(level_label)

	var level_bar := UiStyle.LevelBar.new()
	rows.add_child(level_bar)

	_grid.add_child(button)
	_cards[upgrade.id] = {
		"button": button, "content": content, "cost": cost_label, "level": level_label,
		"preview": preview, "badge": badge, "pin": pin_badge, "level_bar": level_bar,
		"glow": -1, "accent": accent,
	}


func _refresh() -> void:
	_refresh_tabs()
	for upgrade: UpgradeData in Upgrades.ALL:
		if not _cards.has(upgrade.id):
			continue
		var card: Dictionary = _cards[upgrade.id]
		var button: Button = card["button"]
		var content: Control = card["content"]
		var cost_label: Label = card["cost"]
		var level_label: Label = card["level"]
		var preview: Label = card["preview"]
		var badge: Label = card["badge"]
		var pin_badge: Label = card["pin"]
		var level_bar: UiStyle.LevelBar = card["level_bar"]
		var accent: Color = card["accent"]
		badge.visible = ui != null and ui.new_ids.has(upgrade.id)
		pin_badge.visible = Game.pinned_upgrade == upgrade.id
		var level: int = Game.level_of(upgrade.id)
		var maxed: bool = Game.is_maxed(upgrade)
		var affordable: bool = false
		var cost_prog: float = 0.0
		if maxed:
			cost_label.text = "MAX"
			preview.text = "Fully upgraded"
			level_label.text = "Lv %d/%d" % [level, upgrade.max_level]
		else:
			var cost: int = Game.cost_of(upgrade)
			affordable = Game.cud >= cost
			cost_prog = clampf(float(Game.cud) / maxf(1.0, float(cost)), 0.0, 1.0)
			cost_label.text = "%s Cud" % UiStyle.format_number(cost)
			preview.text = UiStyle.preview_text(upgrade)
			var wait: float = Game.seconds_until(cost)
			if not affordable and wait > 0.0 and wait < 36000.0:
				level_label.text = "Lv %d/%d (~%s)" % [level, upgrade.max_level, UiStyle.format_time(wait)]
			else:
				level_label.text = "Lv %d/%d" % [level, upgrade.max_level]
		level_bar.set_state(level, upgrade.max_level, cost_prog, accent)
		button.disabled = maxed or not affordable
		content.modulate.a = 1.0 if (affordable or maxed) else 0.86
		var glow_state: int = 2 if maxed else (1 if affordable else 0)
		if int(card["glow"]) != glow_state:
			card["glow"] = glow_state
			var base: Color = Color(0.90, 0.95, 0.85) if maxed else (Color(0.99, 1.0, 0.96) if affordable else Color(0.97, 0.94, 0.88))
			button.add_theme_stylebox_override("normal", UiStyle.card_style(base, accent, affordable))
			button.add_theme_stylebox_override("hover", UiStyle.card_style(Color(0.95, 0.99, 0.91), accent, affordable))
			button.add_theme_stylebox_override("pressed", UiStyle.card_style(Color(0.88, 0.95, 0.83), accent, affordable))
			button.add_theme_stylebox_override("disabled", UiStyle.card_style(base, accent.lerp(Color(0.80, 0.76, 0.70), 0.35), false))
			button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			var pill_bg: Color = Color(0.30, 0.58, 0.22) if affordable else (Color(0.42, 0.56, 0.36) if maxed else Color(0.84, 0.79, 0.70))
			var pill_fg: Color = Color.WHITE if (affordable or maxed) else UiStyle.TEXT_DARK
			var pill_box := UiStyle.flat(pill_bg, 8)
			pill_box.content_margin_left = 8.0
			pill_box.content_margin_right = 8.0
			pill_box.content_margin_top = 2.0
			pill_box.content_margin_bottom = 2.0
			cost_label.add_theme_stylebox_override("normal", pill_box)
			cost_label.add_theme_color_override("font_color", pill_fg)


## Shelf labels, each with how many of its upgrades you can afford.
func _refresh_tabs() -> void:
	var ready: Dictionary = {}
	var unlocked_in_branch: Dictionary = {}
	var total: int = 0
	for upgrade: UpgradeData in Upgrades.ALL:
		if Game.is_unlocked(upgrade):
			unlocked_in_branch[upgrade.branch] = int(unlocked_in_branch.get(upgrade.branch, 0)) + 1
		if Game.can_buy(upgrade):
			ready[upgrade.branch] = int(ready.get(upgrade.branch, 0)) + 1
			total += 1
	for tab: String in _tab_buttons:
		var entry: Dictionary = _tab_buttons[tab]
		var button: Button = entry["button"]
		var label: Label = entry["label"]
		var count_badge: Label = entry["badge"]
		var is_primary: bool = (tab == EVERYTHING or tab == TREE)
		# Progressive disclosure: only show branch shelf tabs once at least 1 upgrade in that branch is unlocked!
		button.visible = is_primary or int(unlocked_in_branch.get(tab, 0)) > 0 or tab == _tab
		var count: int = total if is_primary else int(ready.get(tab, 0))
		var show_count: bool = tab != HATS and count > 0
		count_badge.visible = show_count
		if show_count:
			count_badge.text = str(count)
		var selected: bool = tab == _tab
		var accent: Color = UiStyle.BRANCH_COLORS.get(tab, UiStyle.GLOW)
		var key: String = "%s|%s" % [selected, count > 0]
		if button.get_meta("style_key", "") != key:
			button.set_meta("style_key", key)
			var box := UiStyle.flat(SHELF_ON if selected else SHELF_BG, 6)
			box.set_border_width_all(1)
			box.border_width_left = 4
			box.border_width_bottom = 3 if selected else 1
			box.border_color = accent if (selected or count > 0) else Color(0.45, 0.34, 0.22, 0.72)
			var hover := box.duplicate() as StyleBoxFlat
			hover.bg_color = (SHELF_ON if selected else SHELF_BG.lightened(0.08))
			for state: String in ["normal", "pressed", "focus"]:
				button.add_theme_stylebox_override(state, box)
			button.add_theme_stylebox_override("hover", hover)
			label.add_theme_color_override("font_color", UiStyle.TEXT_DARK if selected else SHELF_TEXT)


func _cycle_buy_amount() -> void:
	match buy_amount:
		1:
			buy_amount = 5
		5:
			buy_amount = 9999
		_:
			buy_amount = 1
	Sfx.play("place", -10.0, 0.05)
	_update_buy_mode_label()


func _update_buy_mode_label() -> void:
	if _buy_mode_button == null:
		return
	var label_str: String = "Max" if buy_amount >= 9999 else "%dx" % buy_amount
	_buy_mode_button.text = "Buy: %s" % label_str


func _on_card_gui_input(event: InputEvent, upgrade: UpgradeData) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			Game.toggle_pin(upgrade)
			Sfx.play("place", -10.0, 0.05)
			_refresh()
			accept_event()


func _on_card_pressed(upgrade: UpgradeData, button: Button) -> void:
	var amount: int = 9999 if Input.is_key_pressed(KEY_SHIFT) else buy_amount
	var bought: int = Game.buy_up_to(upgrade, amount)
	if bought == 0:
		return
	Sfx.play("buy", -10.0, 0.06)
	_on_card_hovered(upgrade)
	button.pivot_offset = button.size / 2.0
	button.scale = Vector2(0.96, 0.96)
	var pop := button.create_tween()
	pop.tween_property(button, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_refresh()


func _on_card_hovered(upgrade: UpgradeData) -> void:
	if ui != null:
		ui.new_ids.erase(upgrade.id)


func _on_settings_changed() -> void:
	if _tab != TREE and _tab != HATS:
		_show_tab(_tab)


# --- Hat rack ------------------------------------------------------------------------

func _build_hats() -> void:
	var scroller := ScrollContainer.new()
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_holder.add_child(scroller)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	scroller.add_child(column)
	var note: String = "Every hat grants a special gameplay perk to any goat wearing it! Buy hats here to equip them on your 6 Goats."
	column.add_child(UiStyle.make_label(note, 14, SHELF_TEXT, true))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	for hat: Dictionary in Hats.ALL:
		var card := PanelContainer.new()
		var card_style := UiStyle.flat(Color(0.98, 0.95, 0.88), 10)
		card_style.set_content_margin_all(10.0)
		card.add_theme_stylebox_override("panel", card_style)
		var rows := VBoxContainer.new()
		rows.custom_minimum_size = Vector2(215.0, 0.0)
		rows.add_theme_constant_override("separation", 5)
		card.add_child(rows)
		var preview := TextureRect.new()
		var atlas := AtlasTexture.new()
		atlas.atlas = hat["texture"]
		atlas.region = Rect2(146.0, 0.0, 72.0, 54.0)
		preview.texture = atlas
		preview.custom_minimum_size = Vector2(144.0, 82.0)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		rows.add_child(preview)
		rows.add_child(UiStyle.make_label(hat["name"], 15, UiStyle.TEXT_DARK, true))
		var perk_lbl := UiStyle.make_label(str(hat.get("perk", "")), 12, UiStyle.COST_OK, true)
		perk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		perk_lbl.custom_minimum_size = Vector2(200.0, 34.0)
		rows.add_child(perk_lbl)
		var id: String = hat["id"]
		var wearer: Goat = _find_goat_wearing_hat(id)
		var button := Button.new()
		if wearer != null:
			button.text = "On %s (Remove)" % wearer.goat_name
			UiStyle.style_button(button, Color(1.0, 1.0, 1.0), UiStyle.TEXT_DARK, 13)
			button.pressed.connect(func() -> void:
				wearer.set_hat("")
				if wearer.is_player:
					Game.hat_equipped = ""
				if ui != null and ui.main != null:
					ui.main._write_save()
				_show_tab(HATS))
		elif Game.hats_owned.has(id):
			button.text = "Put on 1 Goat"
			UiStyle.style_button(button, Color(1.0, 0.99, 0.96), UiStyle.TEXT_DARK, 13)
			button.pressed.connect(func() -> void:
				_assign_hat_to_one_goat(id)
				_show_tab(HATS))
		else:
			button.text = "Buy · %s Cud" % UiStyle.format_number(float(hat["price"]))
			UiStyle.style_button(button, UiStyle.ACTION_GREEN, UiStyle.TEXT_LIGHT, 14)
			button.disabled = Game.cud < float(hat["price"])
			button.pressed.connect(func() -> void:
				if Game.buy_hat(id):
					Sfx.play("buy", -8.0, 0.0)
					_assign_hat_to_one_goat(id)
					_show_tab(HATS))
		rows.add_child(button)
		grid.add_child(card)


func _find_goat_wearing_hat(hat_id: String) -> Goat:
	if hat_id == "" or ui == null or ui.main == null:
		return null
	for g: Goat in ui.main.herd:
		if is_instance_valid(g) and g.hat_id == hat_id:
			return g
	return null


func _assign_hat_to_one_goat(hat_id: String) -> void:
	if ui == null or ui.main == null:
		return
	for g: Goat in ui.main.herd:
		if is_instance_valid(g) and g.hat_id == hat_id:
			g.set_hat("")
	var target: Goat = null
	for g: Goat in ui.main.herd:
		if is_instance_valid(g) and g.hat_id == "":
			target = g
			break
	if target == null and is_instance_valid(ui.player):
		target = ui.player
	if target != null:
		target.set_hat(hat_id)
		if target.is_player:
			Game.hat_equipped = hat_id
	ui.main._write_save()
