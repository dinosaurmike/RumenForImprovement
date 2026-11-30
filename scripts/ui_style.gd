## Shared look and helpers for the interface: colours, fonts, button and
## card styles, number formatting and upgrade previews.
class_name UiStyle

const BOLD_FONT: Font = preload("res://assets/fonts/Quicksand-Bold.ttf")
const TEXT_LIGHT := Color(0.98, 0.95, 0.86)
const TEXT_DARK := Color(0.29, 0.22, 0.16)
const TEXT_MUTED := Color(0.52, 0.44, 0.35)
const COST_OK := Color(0.25, 0.52, 0.18)
const OUTLINE := Color(0.16, 0.24, 0.12)
const PANEL_BG := Color(0.97, 0.94, 0.86)
const ACTION_GREEN := Color(0.33, 0.60, 0.24)
const GLOW := Color(0.42, 0.72, 0.30)
## Accent colour for each tech-tree branch.
const BRANCH_COLORS: Dictionary = {
	"Legs": Color(0.36, 0.60, 0.86),
	"Mouth": Color(0.45, 0.70, 0.30),
	"Belly": Color(0.88, 0.47, 0.56),
	"Herd": Color(0.90, 0.58, 0.26),
	"Troughs": Color(0.66, 0.48, 0.30),
	"Pasture": Color(0.27, 0.64, 0.62),
	"Instincts": Color(0.60, 0.46, 0.82),
	"Weeds": Color(0.66, 0.42, 0.74),
}
const BRANCH_ORDER: Array = ["Legs", "Mouth", "Belly", "Herd", "Troughs", "Pasture", "Instincts", "Weeds"]
## How each stat is named in upgrade previews ("" = an on/off unlock).
const STAT_NAMES: Dictionary = {
	"goat_count": "Helpers", "goat_speed": "Speed", "eat_rate": "Eating", "bite_radius": "Bite",
	"belly_size": "Belly", "barf_time": "Blarf time", "barf_range": "Blarf reach", "cud_per_grass": "Cud per bite",
	"troughs": "Troughs", "trough_capacity": "Trough cap", "trough_drain": "Pipe pump", "hopper_capacity": "Hopper cap",
	"hopper_conveyance": "Auger rate", "baler_speed": "Baler speed", "dock_capacity": "Dock bales",
	"truck_capacity": "Truck bales", "truck_speed": "Truck speed", "carts": "Carts",
	"cart_speed": "Cart speed", "snap": "Tidiness", "regrow_mult": "Regrowth", "weed_value": "Weed value",
	"dense_value": "Dense value", "flower_value": "Flower value", "apple_value": "Apple value",
	"sprint_time": "Sprint", "chomp_mult": "Chomp", "streak_max": "Top streak", "headbutt": "Headbutt",
	"offline_hours": "Offline hours", "spread_out": "", "eat_weeds": "", "keen_nose": "", "bridge": "",
	"fast_forward": "", "herd_hats": "",
}
const MULTIPLIER_STATS: Array = ["cud_per_grass", "regrow_mult", "weed_value", "dense_value", "flower_value", "chomp_mult", "streak_max"]
const SECONDS_STATS: Array = ["barf_time", "sprint_time"]


static func flat(background: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.set_corner_radius_all(radius)
	return box


static func card_style(background: Color, accent: Color, glow: bool) -> StyleBoxFlat:
	var box := flat(background, 14)
	box.border_width_left = 7
	box.border_width_top = 1
	box.border_width_right = 1
	box.border_width_bottom = 3
	box.border_color = accent.darkened(0.08)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.14)
	box.shadow_size = 5
	box.shadow_offset = Vector2(0.0, 3.0)
	if glow:
		box.border_width_top = 2
		box.border_width_right = 2
		box.border_width_bottom = 3
		box.border_color = GLOW
		box.shadow_color = Color(GLOW, 0.42)
		box.shadow_size = 8
	return box


## A rounded, flat button with readable text in every state.
static func style_button(button: Button, background: Color, text_color: Color, font_size: int) -> void:
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", BOLD_FONT)
	button.add_theme_font_size_override("font_size", font_size)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(state, text_color)
	button.add_theme_color_override("font_disabled_color", Color(text_color, 0.45))
	var normal := flat(background, 10)
	normal.set_content_margin_all(6.0)
	normal.border_color = Color(0.0, 0.0, 0.0, 0.12)
	normal.set_border_width_all(1)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = background.lightened(0.08)
	var pressed: StyleBoxFlat = normal.duplicate()
	pressed.bg_color = background.darkened(0.08)
	var disabled: StyleBoxFlat = normal.duplicate()
	disabled.bg_color = background.lerp(Color(0.85, 0.82, 0.76), 0.5)
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())


static func make_label(words: String, font_size: int, color: Color, bold: bool) -> Label:
	var label := Label.new()
	label.text = words
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	if bold:
		label.add_theme_font_override("font", BOLD_FONT)
	return label


static func format_number(value: float) -> String:
	if value < 10000.0:
		return str(floori(value))
	var units: Array = ["k", "M", "B", "T", "Qa"]
	var scaled: float = value
	var unit: int = -1
	while scaled >= 1000.0 and unit < units.size() - 1:
		scaled /= 1000.0
		unit += 1
	return ("%.1f%s" if scaled < 100.0 else "%.0f%s") % [scaled, units[unit]]


static func format_time(seconds: float) -> String:
	var total: int = int(seconds)
	if total < 60:
		return "%ds" % total
	if total < 3600:
		return "%dm %02ds" % [total / 60, total % 60]
	return "%dh %02dm" % [total / 3600, (total % 3600) / 60]


static func format_stat(stat_name: String, value: float) -> String:
	if MULTIPLIER_STATS.has(stat_name):
		return "x%.2f" % value
	if SECONDS_STATS.has(stat_name):
		return "%.2fs" % value
	if stat_name == "trough_drain":
		return "%.1f blarfs/min" % (value * 60.0)
	if stat_name == "snap":
		return "%d%%" % roundi(value * 100.0)
	if value >= 100.0 or is_equal_approx(value, roundf(value)):
		return format_number(value)
	return "%.1f" % value


## "Belly 20 -> 30", or "Unlocks" for on/off upgrades.
static func preview_text(upgrade: UpgradeData) -> String:
	var label: String = STAT_NAMES.get(upgrade.stat, upgrade.stat)
	if label == "":
		return "Unlocks"
	var values: Array = Game.preview(upgrade)
	return "%s %s -> %s" % [label, format_stat(upgrade.stat, values[0]), format_stat(upgrade.stat, values[1])]


## Vector medallion icon for an upgrade branch or Barn tab.
class BranchIcon extends Control:
	var branch: String = "Mouth"
	var radius: float = 16.0

	func _init(branch_name: String = "Mouth", icon_radius: float = 16.0) -> void:
		branch = branch_name
		radius = icon_radius
		custom_minimum_size = Vector2(radius * 2.0, radius * 2.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		var color: Color = UiStyle.BRANCH_COLORS.get(branch, Color(0.55, 0.50, 0.42))
		if branch == "Everything":
			color = Color(0.38, 0.64, 0.28)
		elif branch == "Tech tree":
			color = Color(0.32, 0.56, 0.76)
		elif branch == "Hat rack":
			color = Color(0.84, 0.50, 0.32)
		draw_circle(c + Vector2(0.0, 1.5), radius, Color(0.0, 0.0, 0.0, 0.16))
		draw_circle(c, radius, color)
		draw_arc(c, radius - 1.0, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.35), 1.5, true)
		var fg := Color(0.99, 0.97, 0.92)
		var s: float = radius / 16.0
		match branch:
			"Legs":
				# Winged hoof / boot silhouette
				draw_rect(Rect2(c + Vector2(-5.0, -6.0) * s, Vector2(6.0, 9.0) * s), fg)
				draw_rect(Rect2(c + Vector2(-5.0, 1.0) * s, Vector2(11.0, 5.0) * s), fg)
				draw_line(c + Vector2(-8.0, -2.0) * s, c + Vector2(-3.0, -5.0) * s, fg, 2.0 * s)
			"Mouth":
				# Lush three-blade grass tuft
				draw_colored_polygon(PackedVector2Array([c + Vector2(-2.0, 7.0) * s, c + Vector2(0.0, -8.0) * s, c + Vector2(3.0, 7.0) * s]), fg)
				draw_colored_polygon(PackedVector2Array([c + Vector2(-7.0, 7.0) * s, c + Vector2(-8.0, -5.0) * s, c + Vector2(-2.0, 7.0) * s]), fg)
				draw_colored_polygon(PackedVector2Array([c + Vector2(2.0, 7.0) * s, c + Vector2(8.0, -5.0) * s, c + Vector2(7.0, 7.0) * s]), fg)
			"Belly":
				# Rounded belly / heart-apple
				draw_circle(c + Vector2(-2.5, 1.0) * s, 5.5 * s, fg)
				draw_circle(c + Vector2(2.5, 1.0) * s, 5.5 * s, fg)
				draw_line(c + Vector2(0.0, -4.0) * s, c + Vector2(2.0, -8.0) * s, fg, 2.2 * s)
			"Herd":
				# Brass cowbell
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-4.5, -5.0) * s, c + Vector2(4.5, -5.0) * s,
					c + Vector2(7.5, 4.5) * s, c + Vector2(-7.5, 4.5) * s,
				]), fg)
				draw_circle(c + Vector2(0.0, 6.5) * s, 2.4 * s, fg)
				draw_arc(c + Vector2(0.0, -5.5) * s, 2.8 * s, PI, TAU, 10, fg, 1.8 * s)
			"Troughs":
				# Wooden trough + legs
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-8.5, -3.5) * s, c + Vector2(8.5, -3.5) * s,
					c + Vector2(6.5, 3.5) * s, c + Vector2(-6.5, 3.5) * s,
				]), fg)
				draw_line(c + Vector2(-5.0, 3.0) * s, c + Vector2(-6.5, 7.0) * s, fg, 2.2 * s)
				draw_line(c + Vector2(5.0, 3.0) * s, c + Vector2(6.5, 7.0) * s, fg, 2.2 * s)
			"Pasture":
				# Sun / blossom
				draw_circle(c, 4.2 * s, fg)
				for i in 6:
					var a: float = float(i) * TAU / 6.0
					draw_circle(c + Vector2.from_angle(a) * 6.8 * s, 2.2 * s, fg)
			"Instincts":
				# Four-point star spark
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0.0, -8.5) * s, c + Vector2(2.5, -2.5) * s,
					c + Vector2(8.5, 0.0) * s, c + Vector2(2.5, 2.5) * s,
					c + Vector2(0.0, 8.5) * s, c + Vector2(-2.5, 2.5) * s,
					c + Vector2(-8.5, 0.0) * s, c + Vector2(-2.5, -2.5) * s,
				]), fg)
			"Weeds":
				# Spiky thistle crown
				draw_circle(c + Vector2(0.0, 3.0) * s, 4.5 * s, fg)
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-6.5, -1.0) * s, c + Vector2(-4.0, -7.5) * s,
					c + Vector2(0.0, -3.0) * s, c + Vector2(0.0, -8.5) * s,
					c + Vector2(4.0, -7.5) * s, c + Vector2(6.5, -1.0) * s,
				]), fg)
			"Tech tree":
				# Connected node graph
				draw_line(c + Vector2(0.0, -5.5) * s, c + Vector2(-5.5, 4.5) * s, fg, 2.0 * s)
				draw_line(c + Vector2(0.0, -5.5) * s, c + Vector2(5.5, 4.5) * s, fg, 2.0 * s)
				draw_circle(c + Vector2(0.0, -5.5) * s, 3.0 * s, fg)
				draw_circle(c + Vector2(-5.5, 4.5) * s, 3.0 * s, fg)
				draw_circle(c + Vector2(5.5, 4.5) * s, 3.0 * s, fg)
			"Hat rack":
				# Top hat silhouette
				draw_rect(Rect2(c + Vector2(-8.5, 2.5) * s, Vector2(17.0, 3.0) * s), fg)
				draw_rect(Rect2(c + Vector2(-5.0, -6.5) * s, Vector2(10.0, 9.5) * s), fg)
			_:
				# Everything: 4-square grid
				for dx: float in [-4.5, 1.0]:
					for dy: float in [-4.5, 1.0]:
						draw_rect(Rect2(c + Vector2(dx, dy) * s, Vector2(3.8, 3.8) * s), fg)


## Segmented level bar + affordability progress bar for upgrade cards.
class LevelBar extends Control:
	var level: int = 0
	var max_level: int = 1
	var cost_progress: float = 0.0
	var accent: Color = Color(0.42, 0.72, 0.30)

	func _init() -> void:
		custom_minimum_size = Vector2(80.0, 8.0)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_state(lv: int, max_lv: int, prog: float, col: Color) -> void:
		if level == lv and max_level == max_lv and is_equal_approx(cost_progress, prog) and accent == col:
			return
		level = lv
		max_level = maxi(1, max_lv)
		cost_progress = clampf(prog, 0.0, 1.0)
		accent = col
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var bg := Color(0.28, 0.22, 0.16, 0.14)
		var owned_col := Color(0.33, 0.64, 0.24) if level >= max_level else accent
		var next_col := Color(0.92, 0.72, 0.24, 0.65)
		if max_level <= 12:
			var gap: float = 3.0
			var seg_w: float = maxf(4.0, (w - gap * float(max_level - 1)) / float(max_level))
			for i in max_level:
				var rect := Rect2(Vector2(float(i) * (seg_w + gap), 0.0), Vector2(seg_w, h))
				draw_rect(rect, bg)
				if i < level:
					draw_rect(rect, owned_col)
				elif i == level and cost_progress > 0.02:
					draw_rect(Rect2(rect.position, Vector2(rect.size.x * cost_progress, h)), next_col)
		else:
			draw_rect(Rect2(Vector2.ZERO, size), bg)
			var frac: float = float(level) / float(max_level)
			if frac > 0.0:
				draw_rect(Rect2(Vector2.ZERO, Vector2(w * frac, h)), owned_col)
			if level < max_level and cost_progress > 0.02:
				var start_x: float = w * frac
				var rem_w: float = (w - start_x) / float(max_level - level)
				draw_rect(Rect2(Vector2(start_x, 0.0), Vector2(maxf(4.0, rem_w * cost_progress), h)), next_col)


## Vector icon for top-bar HUD buttons (barn, herd, fields, journal, music, settings).
class NavIcon extends Control:
	var kind: String = "barn"
	var icon_color: Color = Color.WHITE
	var muted: bool = false

	func _init(nav_kind: String = "barn", col: Color = Color.WHITE) -> void:
		kind = nav_kind
		icon_color = col
		custom_minimum_size = Vector2(20.0, 20.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		var col: Color = icon_color
		match kind:
			"barn":
				# Gambrel barn roof + doorway
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-8.0, 0.0), c + Vector2(-5.0, -6.0), c + Vector2(0.0, -8.0),
					c + Vector2(5.0, -6.0), c + Vector2(8.0, 0.0), c + Vector2(7.0, 7.0), c + Vector2(-7.0, 7.0),
				]), col)
				draw_rect(Rect2(c + Vector2(-3.0, 1.0), Vector2(6.0, 6.0)), Color(0.24, 0.14, 0.10))
			"herd":
				# Cute goat head with horns & ears
				draw_circle(c + Vector2(0.0, 1.5), 5.0, col)
				draw_line(c + Vector2(-3.0, -2.0), c + Vector2(-5.5, -7.5), col, 2.0)
				draw_line(c + Vector2(3.0, -2.0), c + Vector2(5.5, -7.5), col, 2.0)
				draw_line(c + Vector2(-4.0, 0.0), c + Vector2(-8.0, 1.0), col, 2.0)
				draw_line(c + Vector2(4.0, 0.0), c + Vector2(8.0, 1.0), col, 2.0)
			"fields":
				# Five-point star
				var pts := PackedVector2Array()
				for i in 10:
					var r: float = 8.0 if i % 2 == 0 else 3.6
					var a: float = float(i) * TAU / 10.0 - PI / 2.0
					pts.append(c + Vector2.from_angle(a) * r)
				draw_colored_polygon(pts, col)
			"journal":
				# Trophy cup / ribbon
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(-6.0, -7.0), c + Vector2(6.0, -7.0),
					c + Vector2(4.0, 1.0), c + Vector2(-4.0, 1.0),
				]), col)
				draw_rect(Rect2(c + Vector2(-1.5, 1.0), Vector2(3.0, 4.0)), col)
				draw_rect(Rect2(c + Vector2(-5.0, 5.0), Vector2(10.0, 2.2)), col)
			"music":
				# Beamed eighth notes
				draw_circle(c + Vector2(-4.0, 4.5), 3.0, col)
				draw_circle(c + Vector2(4.0, 3.0), 3.0, col)
				draw_line(c + Vector2(-1.5, 4.5), c + Vector2(-1.5, -5.5), col, 2.0)
				draw_line(c + Vector2(6.5, 3.0), c + Vector2(6.5, -7.0), col, 2.0)
				draw_line(c + Vector2(-1.5, -5.5), c + Vector2(6.5, -7.0), col, 2.5)
				if muted:
					draw_line(c + Vector2(-7.5, -7.5), c + Vector2(7.5, 7.5), Color(0.92, 0.32, 0.26), 2.5)
			"settings":
				# Gear cog
				draw_circle(c, 5.2, col)
				for i in 8:
					var a: float = float(i) * TAU / 8.0
					draw_line(c + Vector2.from_angle(a) * 4.0, c + Vector2.from_angle(a) * 8.0, col, 2.4)
				draw_circle(c, 2.4, Color(0.93, 0.89, 0.80))


## Visual Goat Stomach Icon that fills with green cud from bottom to top instead of showing % numbers.
class StomachIcon extends Control:
	var fill_ratio: float = 0.0:
		set(v):
			var clamped: float = clampf(v, 0.0, 1.0)
			if not is_equal_approx(fill_ratio, clamped):
				fill_ratio = clamped
				queue_redraw()

	func _init(min_sz: Vector2 = Vector2(36.0, 36.0)) -> void:
		custom_minimum_size = min_sz
		size = min_sz
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_fill(v: float) -> void:
		fill_ratio = v

	func _draw() -> void:
		UiStyle.draw_stomach_at(self, size * 0.5, minf(size.x, size.y) * 0.42, fill_ratio, 3.0)


static func draw_stomach_at(canvas: CanvasItem, c: Vector2, r: float, fill_ratio: float, stroke_width: float = 3.0) -> void:
	var halo_col := Color(0.98, 0.94, 0.84, 0.96)
	var ink := Color(0.11, 0.07, 0.04, 0.98)
	var empty_bg := Color(0.95, 0.90, 0.80, 0.98)
	var cud_col: Color = Color(0.96, 0.78, 0.28) if fill_ratio >= 0.95 else Color(0.42, 0.74, 0.26)
	var cud_hi: Color = cud_col.lightened(0.26)

	# Build a distinct J-shaped / bean-shaped stomach silhouette (bulging right fundus, indented left notch)
	var pts := PackedVector2Array()
	var steps: int = 28
	for i in steps:
		var a: float = float(i) * TAU / float(steps)
		var ca: float = cos(a)
		var sa: float = sin(a)
		var notch: float = maxf(0.0, -ca) * (1.0 - sa * sa) * 0.42
		var rx: float = (ca + notch + 0.14 * sin(a * 2.0)) * r * 1.02
		var ry: float = (sa - 0.12 * cos(a)) * r * 0.95
		pts.append(c + Vector2(rx, ry))

	var closed_pts := pts.duplicate()
	closed_pts.append(pts[0])

	# Outer cream sticker halo so the dark stroke outline stands out on dark goat coats too
	canvas.draw_polyline(closed_pts, halo_col, stroke_width + 2.6, true)

	# Esophagus inlet tube at top-left & pylorus outlet at bottom-left
	canvas.draw_line(c + Vector2(-r * 0.36, -r * 1.12), c + Vector2(-r * 0.12, -r * 0.62), halo_col, stroke_width + 4.4)
	canvas.draw_line(c + Vector2(-r * 0.36, -r * 1.12), c + Vector2(-r * 0.12, -r * 0.62), ink, stroke_width + 2.4)
	canvas.draw_line(c + Vector2(-r * 0.36, -r * 1.12), c + Vector2(-r * 0.12, -r * 0.62), empty_bg, 2.4)
	canvas.draw_line(c + Vector2(-r * 0.48, r * 0.36), c + Vector2(-r * 0.96, r * 0.12), halo_col, stroke_width + 4.0)
	canvas.draw_line(c + Vector2(-r * 0.48, r * 0.36), c + Vector2(-r * 0.96, r * 0.12), ink, stroke_width + 2.0)
	canvas.draw_line(c + Vector2(-r * 0.48, r * 0.36), c + Vector2(-r * 0.96, r * 0.12), cud_col if fill_ratio > 0.35 else empty_bg, 2.2)

	# Empty stomach chamber background
	canvas.draw_colored_polygon(pts, empty_bg)

	# Filled cud liquid clipped by horizontal y-level from bottom to top
	if fill_ratio > 0.01:
		var y_bot: float = c.y + r * 0.95
		var y_top: float = c.y - r * 0.95
		var level_y: float = lerpf(y_bot, y_top, fill_ratio)
		var fill_pts := PackedVector2Array()
		for p: Vector2 in pts:
			fill_pts.append(Vector2(p.x, maxf(p.y, level_y)))
		if fill_pts.size() >= 3:
			canvas.draw_colored_polygon(fill_pts, cud_col)
		# Meniscus highlight line across the liquid surface
		var half_w: float = r * sin(acos(clampf((level_y - c.y) / (r * 0.98), -0.95, 0.95))) * 0.72
		if half_w > 2.0:
			canvas.draw_line(Vector2(c.x - half_w * 0.6, level_y), Vector2(c.x + half_w, level_y), cud_hi, 2.0)

	# Bold outer stomach wall stroke outline
	canvas.draw_polyline(closed_pts, ink, stroke_width, true)
