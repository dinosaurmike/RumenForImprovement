## Civilization-style horizontal Tech Tree: technologies flow left-to-right
## across six Pasture Eras, with prerequisite pipes, port sockets, directional
## arrowheads, and an interactive bottom Inspector bar.
## Starts zoomed out and horizontally centered on the right-most progression row.
## Drag to pan, scroll to zoom, click to buy, right-click to pin.
class_name TechTree
extends Control

const NODE_SIZE := Vector2(188.0, 66.0)
const COL_STEP: float = 236.0
const ROW_STEP: float = 76.0
const TOP_MARGIN: float = 48.0
const LEFT_MARGIN: float = 32.0
const DEFAULT_ZOOM: float = 0.50
const MIN_ZOOM: float = 0.28
const MAX_ZOOM: float = 1.45
const ERA_ROMAN: Array = ["I", "II", "III", "IV", "V", "VI"]

var _canvas: TreeCanvas
var _nodes: Dictionary = {}  # upgrade id -> Dictionary
var _dragging: bool = false
var _drag_moved: bool = false
var _did_initial_focus: bool = false
var _refresh_timer: float = 0.0
var _selected: UpgradeData
var _inspector_title: Label
var _inspector_desc: Label
var _inspector_buy: Button
var _inspector_pin: Button


## The inner pan/zoom canvas: draws Era banners, horizontal S-curve dependency
## pipes, port sockets, and arrowheads behind the tech cards.
class TreeCanvas extends Control:
	var edges: Array = []  # [{"from": Vector2, "to": Vector2, "req": String, "dest": String, "owned": bool, "highlight": bool}]
	var eras: Array = []   # [{"field": int, "x0": float, "x1": float, "title": String}]
	var canvas_height: float = 640.0
	var frontier_x: float = -1.0

	func _draw() -> void:
		# 1. Draw hand-inked Era headings & penciled vertical divider lines directly on the notebook paper.
		var font: Font = UiStyle.BOLD_FONT
		for era: Dictionary in eras:
			var f_idx: int = int(era["field"])
			var x0: float = float(era["x0"])
			var x1: float = float(era["x1"])
			var unlocked_era: bool = f_idx <= Game.highest_field

			# Penciled vertical dashed Era divider lines on the ruled paper
			var div_col := Color(0.38, 0.27, 0.17, 0.32 if unlocked_era else 0.18)
			var dy: float = 16.0
			while dy < canvas_height - 20.0:
				draw_line(Vector2(x0, dy), Vector2(x0, minf(dy + 10.0, canvas_height - 20.0)), div_col, 1.6)
				dy += 18.0

			# Hand-stamped sepia ink Era heading at top of column group
			var header_rect := Rect2(Vector2(x0 + 10.0, 10.0), Vector2(x1 - x0 - 20.0, 30.0))
			var hdr_bg: Color = Color(0.87, 0.79, 0.64, 0.72) if unlocked_era else Color(0.80, 0.74, 0.63, 0.38)
			var hdr_style := UiStyle.flat(hdr_bg, 6)
			hdr_style.border_color = Color(0.32, 0.21, 0.12, 0.68 if unlocked_era else 0.35)
			hdr_style.set_border_width_all(1)
			hdr_style.border_width_bottom = 2
			draw_style_box(hdr_style, header_rect)
			var title: String = str(era["title"])
			var t_col: Color = Color(0.22, 0.13, 0.06) if unlocked_era else Color(0.38, 0.30, 0.22, 0.75)
			var t_size: Vector2 = font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
			draw_string(font, Vector2(header_rect.get_center().x - t_size.x * 0.5, header_rect.position.y + 20.0), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, t_col)

		# Highlight the right-most unlocked progression column with a hand-penciled gold bracket box.
		if frontier_x >= 0.0:
			var f_rect := Rect2(Vector2(frontier_x - 10.0, 44.0), Vector2(NODE_SIZE.x + 20.0, canvas_height - 56.0))
			var f_style := UiStyle.flat(Color(0.96, 0.84, 0.38, 0.12), 10)
			f_style.border_color = Color(0.76, 0.52, 0.14, 0.62)
			f_style.set_border_width_all(2)
			draw_style_box(f_style, f_rect)

		# 2. Draw hand-inked fountain-pen / charcoal dependency curves with port dots and arrowheads.
		for pass_idx in 2:
			for edge: Dictionary in edges:
				var active: bool = bool(edge["owned"]) or bool(edge["highlight"])
				if (pass_idx == 0 and active) or (pass_idx == 1 and not active):
					continue
				var from: Vector2 = edge["from"]
				var to: Vector2 = edge["to"]
				var dx: float = maxf(40.0, (to.x - from.x) * 0.48)
				var c1 := Vector2(from.x + dx, from.y)
				var c2 := Vector2(to.x - dx, to.y)
				var pts := PackedVector2Array()
				var steps: int = 20
				for i in range(steps + 1):
					var t: float = float(i) / float(steps)
					var u: float = 1.0 - t
					pts.append(u * u * u * from + 3.0 * u * u * t * c1 + 3.0 * u * t * t * c2 + t * t * t * to)

				var line_col: Color
				if bool(edge["highlight"]):
					draw_polyline(pts, Color(0.92, 0.68, 0.16, 0.34), 8.0, true)
					line_col = Color(0.78, 0.48, 0.08, 1.0)
				elif bool(edge["owned"]):
					draw_polyline(pts, Color(0.28, 0.58, 0.20, 0.22), 7.0, true)
					line_col = Color(0.22, 0.48, 0.16, 0.94)
				else:
					line_col = Color(0.34, 0.24, 0.15, 0.58)

				draw_polyline(pts, line_col, 3.2 if active else 2.2, true)
				draw_circle(from, 4.2, line_col)
				var tip: Vector2 = to
				var dir: Vector2 = (pts[steps] - pts[steps - 1]).normalized()
				if dir.length_squared() < 0.01:
					dir = Vector2.RIGHT
				var side: Vector2 = dir.orthogonal() * 5.4
				draw_colored_polygon(PackedVector2Array([tip, tip - dir * 10.5 + side, tip - dir * 10.5 - side]), line_col)


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(400.0, 300.0)
	_canvas = TreeCanvas.new()
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_build()
	_build_inspector()
	_refresh()
	resized.connect(_on_resized)
	focus_available(true)
	call_deferred("focus_available", true)


func _on_resized() -> void:
	if not _did_initial_focus and size.x > 450.0 and size.y > 300.0:
		_did_initial_focus = true
		focus_available(true)
	else:
		_clamp_canvas()


func _draw() -> void:
	# Drawn directly on the open two-page notebook parchment so the ruled lines and central spine show through!
	pass


func _process(delta: float) -> void:
	_refresh_timer -= delta
	if _refresh_timer <= 0.0:
		_refresh_timer = 0.2
		_refresh()


func zoom_by(factor: float, pivot_screen: Vector2 = Vector2(-1.0, -1.0)) -> void:
	var old_scale: float = _canvas.scale.x
	var new_scale: float = clampf(old_scale * factor, MIN_ZOOM, MAX_ZOOM)
	var pivot: Vector2 = pivot_screen
	if pivot.x < 0.0:
		var view_w: float = size.x if size.x > 400.0 else 1160.0
		var view_h: float = size.y if size.y > 300.0 else 500.0
		pivot = Vector2(view_w * 0.5, maxf(180.0, view_h - 72.0) * 0.5)
	var before: Vector2 = (pivot - _canvas.position) / old_scale
	_canvas.scale = Vector2(new_scale, new_scale)
	_canvas.position = pivot - before * new_scale
	_clamp_canvas()


func get_zoom_percent() -> int:
	return int(roundf(_canvas.scale.x * 100.0)) if _canvas != null else int(roundf(DEFAULT_ZOOM * 100.0))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event
		if button.button_index == MOUSE_BUTTON_LEFT:
			_dragging = button.pressed
			if button.pressed:
				_drag_moved = false
		elif button.pressed and (button.button_index == MOUSE_BUTTON_WHEEL_UP or button.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var factor: float = 1.12 if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.12
			zoom_by(factor, button.position)
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var rel: Vector2 = (event as InputEventMouseMotion).relative
		if rel.length_squared() > 1.0:
			_drag_moved = true
		_canvas.position += rel
		_clamp_canvas()
		accept_event()


func _clamp_canvas() -> void:
	var s: float = _canvas.scale.x
	var scaled_size: Vector2 = _canvas.size * s
	var view_w: float = size.x if size.x > 400.0 else 1160.0
	var view_h: float = size.y if size.y > 300.0 else 500.0
	var usable_h: float = maxf(200.0, view_h - 72.0)

	# Allow any column (from Col 0 to the rightmost column) to be horizontally centered at view_w * 0.5.
	var min_x: float = minf(16.0, view_w * 0.5 - scaled_size.x)
	var max_x: float = maxf(36.0, view_w * 0.5)
	_canvas.position.x = clampf(_canvas.position.x, min_x, max_x)

	var center_y: float = (usable_h - scaled_size.y) * 0.5
	if scaled_size.y <= usable_h:
		_canvas.position.y = center_y
	else:
		var min_y: float = usable_h - scaled_size.y - 16.0
		var max_y: float = 16.0
		_canvas.position.y = clampf(_canvas.position.y, min_y, max_y)
	_part_tree_at_page_valley()


## Dynamically parts the Tech Tree columns around the notebook's central page valley
## so no tech card ever sits on the stitched central spine crease!
func _part_tree_at_page_valley() -> void:
	if _canvas == null or _nodes.is_empty():
		return
	var view_w: float = size.x if size.x > 400.0 else 1188.0
	var s: float = maxf(0.25, _canvas.scale.x)
	var spine_local_x: float = (view_w * 0.5 - _canvas.position.x) / s
	var valley_half_gap: float = 78.0

	for u_id: String in _nodes:
		var n_dict: Dictionary = _nodes[u_id]
		var btn: Control = n_dict["button"]
		var base_p: Vector2 = n_dict["base_pos"]
		var base_cx: float = base_p.x + NODE_SIZE.x * 0.5
		var shift_x: float = -valley_half_gap if base_cx <= spine_local_x else valley_half_gap
		btn.position = Vector2(base_p.x + shift_x, base_p.y)

	# Re-sync edge endpoints and frontier highlight to the parted node positions!
	for edge: Dictionary in _canvas.edges:
		var req_id: String = str(edge["req"])
		var dest_id: String = str(edge["dest"])
		if _nodes.has(req_id) and _nodes.has(dest_id):
			var p_from: Vector2 = (_nodes[req_id]["button"] as Control).position
			var p_to: Vector2 = (_nodes[dest_id]["button"] as Control).position
			edge["from"] = p_from + Vector2(NODE_SIZE.x, NODE_SIZE.y * 0.5)
			edge["to"] = p_to + Vector2(0.0, NODE_SIZE.y * 0.5)

	var highest_x: float = -INF
	for upgrade: UpgradeData in Upgrades.ALL:
		if (Game.is_unlocked(upgrade) or Game.level_of(upgrade.id) > 0) and _nodes.has(upgrade.id):
			var pos: Vector2 = (_nodes[upgrade.id]["button"] as Control).position
			if pos.x > highest_x:
				highest_x = pos.x
	if highest_x > -INF:
		_canvas.frontier_x = highest_x
	_canvas.queue_redraw()


## Starts zoomed out and horizontally centered so the right-most unlocked progression
## column sits cleanly on the Right Page (just right of the page valley) while its
## prerequisite column sits cleanly on the Left Page (just left of the page valley)!
func focus_available(reset_zoom: bool = true) -> void:
	var highest_x: float = -INF
	var highest_nodes: Array = []
	for upgrade: UpgradeData in Upgrades.ALL:
		if (Game.is_unlocked(upgrade) or Game.level_of(upgrade.id) > 0) and _nodes.has(upgrade.id):
			var pos: Vector2 = _nodes[upgrade.id]["base_pos"]
			if pos.x > highest_x + 2.0:
				highest_x = pos.x
				highest_nodes = [pos]
			elif absf(pos.x - highest_x) <= 2.0:
				highest_nodes.append(pos)

	var target_valley_x: float = LEFT_MARGIN + NODE_SIZE.x * 0.5
	var target_center_y: float = _canvas.size.y * 0.5
	if not highest_nodes.is_empty():
		# Place the page valley just to the left of the highest unlocked column so the
		# frontier column sits on the Right Page and its prerequisites sit on the Left Page!
		target_valley_x = highest_x - (COL_STEP - NODE_SIZE.x) * 0.5
		var sum_y: float = 0.0
		for p: Vector2 in highest_nodes:
			sum_y += p.y + NODE_SIZE.y * 0.5
		target_center_y = sum_y / float(highest_nodes.size())

	var view_w: float = size.x if size.x > 400.0 else 1188.0
	var view_h: float = size.y if size.y > 300.0 else 496.0
	var usable_h: float = maxf(200.0, view_h - 68.0)
	var fit_zoom: float = clampf((usable_h - 14.0) / maxf(1.0, _canvas.size.y), MIN_ZOOM, DEFAULT_ZOOM)
	var s: float = fit_zoom if reset_zoom else _canvas.scale.x
	_canvas.scale = Vector2(s, s)

	var center_tree_y: float = (usable_h - _canvas.size.y * s) * 0.5
	var focus_node_y: float = usable_h * 0.5 - target_center_y * s
	var start_x: float = 14.0 if highest_x <= LEFT_MARGIN + COL_STEP * 1.5 else (view_w * 0.5 - target_valley_x * s)
	_canvas.position = Vector2(
		start_x,
		center_tree_y if (_canvas.size.y * s <= usable_h) else lerpf(center_tree_y, focus_node_y, 0.5)
	)
	_clamp_canvas()


func _build() -> void:
	var by_id: Dictionary = {}
	for u: UpgradeData in Upgrades.ALL:
		by_id[u.id] = u

	# Compute sub-tier within each Era (min_field) so all dependencies go strictly left-to-right.
	var sub_tier: Dictionary = {}
	for pass_i in 6:
		for u: UpgradeData in Upgrades.ALL:
			var st: int = int(sub_tier.get(u.id, 0))
			for req_id: String in u.requires:
				if by_id.has(req_id):
					var req_u: UpgradeData = by_id[req_id]
					if req_u.min_field == u.min_field:
						st = maxi(st, int(sub_tier.get(req_id, 0)) + 1)
			sub_tier[u.id] = st

	# Determine how many columns each Era (min_field 0..5) spans.
	var era_max_sub: Dictionary = {}
	for f in Fields.ALL.size():
		era_max_sub[f] = 0
	for u: UpgradeData in Upgrades.ALL:
		era_max_sub[u.min_field] = maxi(int(era_max_sub.get(u.min_field, 0)), int(sub_tier[u.id]))

	var era_start_col: Dictionary = {}
	var next_col: int = 0
	for f in Fields.ALL.size():
		era_start_col[f] = next_col
		next_col += int(era_max_sub[f]) + 1

	# Group upgrades by global column index.
	var col_items: Dictionary = {}
	var node_col: Dictionary = {}
	for u: UpgradeData in Upgrades.ALL:
		if u.branch == "Troughs":
			continue
		var c: int = int(era_start_col[u.min_field]) + int(sub_tier[u.id])
		node_col[u.id] = c
		if not col_items.has(c):
			col_items[c] = []
		(col_items[c] as Array).append(u)

	# Preferred vertical lane order by branch so related paths stay aligned horizontally.
	var branch_lane: Dictionary = {
		"Legs": 0.0,
		"Mouth": 1.2,
		"Belly": 2.6,
		"Weeds": 3.8,
		"Pasture": 4.5,
		"Herd": 5.4,
		"Instincts": 6.4,
		"Troughs": 7.4,
	}

	var positions: Dictionary = {}
	var max_rows_in_any_col: int = 5
	for c in next_col:
		var items: Array = col_items.get(c, [])
		max_rows_in_any_col = maxi(max_rows_in_any_col, items.size())

	var tree_height: float = TOP_MARGIN + max_rows_in_any_col * ROW_STEP + 28.0
	_canvas.canvas_height = tree_height

	# Position nodes column by column from left to right, aligning each node toward its prerequisite's Y.
	for c in next_col:
		var items: Array = col_items.get(c, [])
		if items.is_empty():
			continue
		items.sort_custom(func(a: UpgradeData, b: UpgradeData) -> bool:
			var ya: float = float(branch_lane.get(a.branch, 4.0)) * ROW_STEP
			var yb: float = float(branch_lane.get(b.branch, 4.0)) * ROW_STEP
			for req_a: String in a.requires:
				if positions.has(req_a):
					ya = lerpf(ya, (positions[req_a] as Vector2).y, 0.65)
			for req_b: String in b.requires:
				if positions.has(req_b):
					yb = lerpf(yb, (positions[req_b] as Vector2).y, 0.65)
			return ya < yb if not is_equal_approx(ya, yb) else a.base_cost < b.base_cost
		)
		var count: int = items.size()
		var usable_top: float = TOP_MARGIN
		var usable_bottom: float = tree_height - 18.0
		var usable_mid: float = (usable_top + usable_bottom) * 0.5
		var start_y: float = usable_mid - (float(count - 1) * ROW_STEP + NODE_SIZE.y) * 0.5
		var x: float = LEFT_MARGIN + c * COL_STEP
		var raw_ys: Array = []
		for row_i in count:
			var u: UpgradeData = items[row_i]
			var desired_y: float = start_y + row_i * ROW_STEP
			if count <= 5 and not u.requires.is_empty() and positions.has(u.requires[0]):
				var parent_y: float = (positions[u.requires[0]] as Vector2).y
				desired_y = lerpf(desired_y, parent_y, 0.35)
			if row_i > 0:
				desired_y = maxf(desired_y, float(raw_ys[row_i - 1]) + ROW_STEP)
			raw_ys.append(desired_y)
		# Vertically center-justify the entire column around usable_mid!
		var col_top: float = float(raw_ys[0])
		var col_bottom: float = float(raw_ys[count - 1]) + NODE_SIZE.y
		var shift_y: float = usable_mid - (col_top + col_bottom) * 0.5
		for row_i in count:
			var u: UpgradeData = items[row_i]
			var final_y: float = clampf(float(raw_ys[row_i]) + shift_y, usable_top, usable_bottom - NODE_SIZE.y)
			var spot := Vector2(x, final_y)
			positions[u.id] = spot
			_add_node(u, spot)

	# Build Era bands for TreeCanvas._draw().
	for f in Fields.ALL.size():
		var c0: int = int(era_start_col[f])
		var c1: int = c0 + int(era_max_sub[f])
		var x0: float = LEFT_MARGIN + c0 * COL_STEP - 18.0
		var x1: float = LEFT_MARGIN + c1 * COL_STEP + NODE_SIZE.x + 18.0
		var f_name: String = (Fields.ALL[f] as FieldData).field_name.to_upper()
		_canvas.eras.append({
			"field": f,
			"x0": x0,
			"x1": x1,
			"title": "ERA %s · %s" % [ERA_ROMAN[f], f_name],
		})

	# Build left-to-right dependency edges.
	for u: UpgradeData in Upgrades.ALL:
		for req_id: String in u.requires:
			if positions.has(req_id) and positions.has(u.id):
				var p_from: Vector2 = positions[req_id]
				var p_to: Vector2 = positions[u.id]
				var from_pt := p_from + Vector2(NODE_SIZE.x, NODE_SIZE.y * 0.5)
				var to_pt := p_to + Vector2(0.0, NODE_SIZE.y * 0.5)
				_canvas.edges.append({
					"from": from_pt,
					"to": to_pt,
					"req": req_id,
					"dest": u.id,
					"owned": false,
					"highlight": false,
				})

	_canvas.size = Vector2(LEFT_MARGIN + next_col * COL_STEP + 40.0, tree_height + 16.0)


func _add_node(upgrade: UpgradeData, spot: Vector2) -> void:
	var button := Button.new()
	button.position = spot
	button.size = NODE_SIZE
	button.custom_minimum_size = NODE_SIZE
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.pressed.connect(_on_node_pressed.bind(upgrade))
	button.gui_input.connect(_on_node_gui_input.bind(upgrade))
	button.mouse_entered.connect(_select_upgrade.bind(upgrade))
	var rows := VBoxContainer.new()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", 2)
	button.add_child(rows)
	rows.position = Vector2(12.0, 5.0)
	rows.size = NODE_SIZE - Vector2(18.0, 10.0)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 6)
	rows.add_child(top)
	var icon := UiStyle.BranchIcon.new(upgrade.branch, 9.5)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(icon)
	var name_label := UiStyle.make_label(upgrade.display_name, 14, UiStyle.TEXT_DARK, true)
	name_label.clip_text = true
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)
	var info := UiStyle.make_label("", 12, UiStyle.TEXT_MUTED, true)
	info.clip_text = true
	info.custom_minimum_size = Vector2(NODE_SIZE.x - 22.0, 0.0)
	rows.add_child(info)
	var extra := UiStyle.make_label("", 11, UiStyle.COST_OK, false)
	extra.clip_text = true
	extra.custom_minimum_size = Vector2(NODE_SIZE.x - 22.0, 0.0)
	rows.add_child(extra)
	var level_bar := UiStyle.LevelBar.new()
	level_bar.custom_minimum_size = Vector2(NODE_SIZE.x - 22.0, 5.0)
	rows.add_child(level_bar)
	_canvas.add_child(button)
	_nodes[upgrade.id] = {"button": button, "base_pos": spot, "name": name_label, "info": info, "extra": extra, "level_bar": level_bar, "state": ""}


func _build_inspector() -> void:
	# Parted across the Left Page and Right Page so the central spine valley is never covered!
	var bottom_split := HBoxContainer.new()
	bottom_split.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_split.offset_left = 6.0
	bottom_split.offset_right = -6.0
	bottom_split.offset_top = -62.0
	bottom_split.offset_bottom = -4.0
	bottom_split.add_theme_constant_override("separation", 0)
	bottom_split.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bottom_split)

	var note_style := UiStyle.flat(Color(0.90, 0.84, 0.70, 0.94), 8)
	note_style.border_color = Color(0.42, 0.30, 0.19, 0.78)
	note_style.set_border_width_all(1)
	note_style.border_width_bottom = 2
	note_style.set_content_margin_all(8.0)

	# Left Page Inspector Note (Selected Tech Name & Details)
	var left_note := PanelContainer.new()
	left_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_note.add_theme_stylebox_override("panel", note_style)
	bottom_split.add_child(left_note)
	var text_col := VBoxContainer.new()
	text_col.add_theme_constant_override("separation", 2)
	left_note.add_child(text_col)
	_inspector_title = UiStyle.make_label("Hover any node on the Tech Tree to inspect (Drag to pan, Scroll to zoom)", 13, UiStyle.TEXT_DARK, true)
	_inspector_title.clip_text = true
	text_col.add_child(_inspector_title)
	_inspector_desc = UiStyle.make_label("Click an affordable node to research it, or right-click to pin it to the HUD.", 11, UiStyle.TEXT_MUTED, false)
	_inspector_desc.clip_text = true
	text_col.add_child(_inspector_desc)

	# Central Page Valley Gutter (68px wide so the stitched notebook spine stays completely clear!)
	var valley_gap := Control.new()
	valley_gap.custom_minimum_size = Vector2(68.0, 0.0)
	valley_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom_split.add_child(valley_gap)

	# Right Page Inspector Note (Action Buttons & Legend)
	var right_note := PanelContainer.new()
	right_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_note.add_theme_stylebox_override("panel", note_style)
	bottom_split.add_child(right_note)
	var right_row := HBoxContainer.new()
	right_row.add_theme_constant_override("separation", 10)
	right_note.add_child(right_row)
	var legend_lbl := UiStyle.make_label("Right-most unlocked row sits on the right page; prerequisites flow from the left page.", 11, UiStyle.TEXT_MUTED, false)
	legend_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend_lbl.clip_text = true
	right_row.add_child(legend_lbl)
	_inspector_pin = Button.new()
	_inspector_pin.text = "Pin"
	_inspector_pin.visible = false
	UiStyle.style_button(_inspector_pin, Color(0.96, 0.91, 0.80), UiStyle.TEXT_DARK, 12)
	_inspector_pin.pressed.connect(func() -> void:
		if _selected != null:
			Game.toggle_pin(_selected)
			Sfx.play("place", -10.0, 0.05)
			_refresh())
	right_row.add_child(_inspector_pin)
	_inspector_buy = Button.new()
	_inspector_buy.text = "Buy"
	_inspector_buy.visible = false
	UiStyle.style_button(_inspector_buy, UiStyle.ACTION_GREEN, UiStyle.TEXT_LIGHT, 13)
	_inspector_buy.pressed.connect(func() -> void:
		if _selected != null:
			_buy_upgrade(_selected))
	right_row.add_child(_inspector_buy)


func _select_upgrade(upgrade: UpgradeData) -> void:
	_selected = upgrade
	_refresh_inspector()
	_update_edges()


func _refresh_inspector() -> void:
	if _inspector_title == null or _selected == null:
		return
	if _selected.min_field > Game.highest_field:
		_inspector_title.text = "???  ·  Era %s (%s)" % [ERA_ROMAN[_selected.min_field], (Fields.ALL[_selected.min_field] as FieldData).field_name]
		_inspector_desc.text = "Reach %s to unlock this Era of the Tech Tree." % (Fields.ALL[_selected.min_field] as FieldData).field_name
		_inspector_pin.visible = false
		_inspector_buy.visible = false
		return
	var level: int = Game.level_of(_selected.id)
	var maxed: bool = Game.is_maxed(_selected)
	var pinned: bool = Game.pinned_upgrade == _selected.id
	var req_names: Array = []
	for req_id: String in _selected.requires:
		req_names.append(_display_name(req_id))
	var req_str: String = "  ·  Requires: %s" % ", ".join(req_names) if not req_names.is_empty() else "  ·  Starter Tech"
	_inspector_title.text = "%s  ·  %s  ·  Lv %d/%d%s%s" % [_selected.display_name, _selected.branch, level, _selected.max_level, req_str, "  [PINNED]" if pinned else ""]
	_inspector_desc.text = "%s   (%s)" % [_selected.description, "MAX" if maxed else UiStyle.preview_text(_selected)]
	_inspector_pin.visible = not maxed
	_inspector_pin.text = "Unpin" if pinned else "Pin to HUD"
	_inspector_buy.visible = not maxed and Game.is_unlocked(_selected)
	if _inspector_buy.visible:
		var cost: int = Game.cost_of(_selected)
		_inspector_buy.text = "Research · %s Cud" % UiStyle.format_number(cost)
		_inspector_buy.disabled = Game.cud < cost


func _update_edges() -> void:
	var sel_id: String = _selected.id if _selected != null else ""
	var highest_x: float = -INF
	for upgrade: UpgradeData in Upgrades.ALL:
		if (Game.is_unlocked(upgrade) or Game.level_of(upgrade.id) > 0) and _nodes.has(upgrade.id):
			var pos: Vector2 = (_nodes[upgrade.id]["button"] as Control).position
			if pos.x > highest_x:
				highest_x = pos.x
	if highest_x > -INF:
		_canvas.frontier_x = highest_x
	for edge: Dictionary in _canvas.edges:
		var req_id: String = str(edge["req"])
		var dest_id: String = str(edge["dest"])
		edge["owned"] = Game.level_of(req_id) > 0
		edge["highlight"] = (sel_id != "" and (req_id == sel_id or dest_id == sel_id))
	_canvas.queue_redraw()


func _refresh() -> void:
	for upgrade: UpgradeData in Upgrades.ALL:
		var node: Dictionary = _nodes[upgrade.id]
		var button: Button = node["button"]
		var name_label: Label = node["name"]
		var info: Label = node["info"]
		var extra: Label = node["extra"]
		var level_bar: UiStyle.LevelBar = node["level_bar"]
		var accent: Color = UiStyle.BRANCH_COLORS.get(upgrade.branch, Color(0.6, 0.6, 0.6))
		var level: int = Game.level_of(upgrade.id)
		var pin_prefix: String = "[PIN] " if Game.pinned_upgrade == upgrade.id else ""
		var state: String
		var cost_prog: float = 0.0
		if upgrade.min_field > Game.highest_field:
			state = "hidden"
			name_label.text = "???"
			info.text = "Era %s: %s" % [ERA_ROMAN[upgrade.min_field], (Fields.ALL[upgrade.min_field] as FieldData).field_name]
			extra.text = "Locked Era"
			button.tooltip_text = ""
		elif not Game.is_unlocked(upgrade):
			state = "locked"
			name_label.text = pin_prefix + upgrade.display_name
			var needs: Array = []
			for required: String in upgrade.requires:
				if Game.level_of(required) == 0:
					needs.append(_display_name(required))
			info.text = "Requires %s" % ", ".join(needs)
			extra.text = UiStyle.preview_text(upgrade)
			button.tooltip_text = ""
		elif Game.is_maxed(upgrade):
			state = "maxed"
			name_label.text = upgrade.display_name
			info.text = "COMPLETED  ·  Lv %d" % level
			extra.text = "Max Level"
			button.tooltip_text = ""
		else:
			var cost: int = Game.cost_of(upgrade)
			cost_prog = clampf(float(Game.cud) / maxf(1.0, float(cost)), 0.0, 1.0)
			state = "affordable" if Game.cud >= cost else "open"
			name_label.text = pin_prefix + upgrade.display_name
			info.text = "%s Cud  ·  Lv %d/%d" % [UiStyle.format_number(cost), level, upgrade.max_level]
			extra.text = UiStyle.preview_text(upgrade)
			button.tooltip_text = ""
		level_bar.set_state(level, upgrade.max_level, cost_prog, accent)
		if node["state"] != state:
			node["state"] = state
			var background := Color(1.0, 0.99, 0.96)
			match state:
				"hidden":
					background = Color(0.78, 0.74, 0.67)
				"locked":
					background = Color(0.91, 0.87, 0.79)
				"maxed":
					background = Color(0.84, 0.93, 0.78)
			var style := UiStyle.card_style(background, accent, state == "affordable")
			for item: String in ["normal", "hover", "pressed", "disabled"]:
				button.add_theme_stylebox_override(item, style)
			button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
			button.modulate.a = 0.72 if state == "hidden" else 1.0
	_update_edges()
	_refresh_inspector()


func _display_name(upgrade_id: String) -> String:
	for upgrade: UpgradeData in Upgrades.ALL:
		if upgrade.id == upgrade_id:
			return upgrade.display_name
	return upgrade_id


func _on_node_gui_input(event: InputEvent, upgrade: UpgradeData) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and upgrade.min_field <= Game.highest_field and not Game.is_maxed(upgrade):
			_selected = upgrade
			Game.toggle_pin(upgrade)
			Sfx.play("place", -10.0, 0.05)
			_refresh()
			accept_event()


func _on_node_pressed(upgrade: UpgradeData) -> void:
	if _drag_moved:
		return
	_selected = upgrade
	_buy_upgrade(upgrade)


func _buy_upgrade(upgrade: UpgradeData) -> void:
	var amount: int = 9999 if Input.is_key_pressed(KEY_SHIFT) else BarnView.buy_amount
	var bought: int = Game.buy_up_to(upgrade, amount)
	if bought > 0:
		Sfx.play("buy", -10.0, 0.06)
		_refresh()
	else:
		_refresh_inspector()
