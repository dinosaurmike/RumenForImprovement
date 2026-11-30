## The unified physical Leather-Bound Farm Journal and pop-up windows:
## Top-level Journal tabs:
##   [1] Tech Tree (Tech Tree Map, All Upgrades, and granular branch filters)
##   [2] Goats (My 6 Goats Roster with live coat portraits, Hat Rack, Breeds & Evolution Guide)
##   [3] Gadgets & Mill (1st-Person Hand Gadgets, 3D Pasture Contraptions, Cud Mill Machinery)
##   [4] Pastures (Pasture Map & Travel, Star Perks)
##   [5] Goals & Stats (Milestones & Goals, Farm Statistics)
##   [6] Settings (Audio & Display, Controls & Keybinds, Save & New Game)
class_name Windows
extends Control

enum SettingsState { NORMAL, REBINDING, RESET_ARMED }

var ui: GameUI
## Which window/tab is open ("" = none).
var current: String = ""

var _dim: ColorRect
var _window: PanelContainer
var _barn_cud_label: Label
var book_tab: String = "barn"
var _herd_subtab: String = "roster"
var _gadgets_subtab: String = "mill"
var _fields_subtab: String = "map"
var _journal_tab: String = "goals"
var _settings_subtab: String = "audio"
var _show_locked_machines: bool = false
var _show_all_perks: bool = false
var _show_completed_goals: bool = false
var _show_all_goals: bool = false
var _settings_state: SettingsState = SettingsState.NORMAL
var _rebinding: String = ""
var _refresh_timer: float = 0.0
var _key_frame: int = -1  # The frame a key was taken for rebinding.
var _animate_book_open: bool = false
var _animate_page_flip: bool = false
var _subtab_flip_pending: bool = false
var _silent_refresh: bool = false
var _reopening_internal: bool = false
var _page_flip_dir: int = 1
var _cover_overlay: NotebookCoverOverlay
var _page_margin_ref: MarginContainer
var _book_target_pos: Vector2 = Vector2.ZERO

const BOOK_SECTIONS: Array = ["barn", "herd", "fields", "journal", "settings"]


## Custom-drawn Worn/Used Field Notebook backdrop:
## - Weathered saddle-leather outer cover starting below the protruding top index divider tabs
## - Hand-stitched cream linen thread around the cover perimeter + tarnished brass corner plates
## - Stacked cream/tan paper page thickness edges along the left, right, and bottom
## - Warm used-parchment two-page spread with hand-ruled blue-grey notebook lines, red margin line,
##   central stitched spine crease, coffee-cup ring stain, smudge marks, and a dog-eared corner.
class WornNotebookCanvas extends Control:
	const COVER_TOP: float = 40.0
	const PAGE_LEFT: float = 16.0
	const PAGE_TOP: float = 50.0
	const PAGE_RIGHT_INSET: float = 16.0
	const PAGE_BOTTOM_INSET: float = 18.0

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 100.0 or h < 100.0:
			return

		# 1. Outer drop shadow beneath the leather cover
		var shadow_box := UiStyle.flat(Color(0.03, 0.02, 0.01, 0.52), 18)
		draw_style_box(shadow_box, Rect2(Vector2(6.0, COVER_TOP + 8.0), Vector2(w - 4.0, h - COVER_TOP - 2.0)))

		# 2. Weathered Saddle-Leather Outer Cover (starts at y = COVER_TOP so top tabs protrude!)
		var cover_rect := Rect2(Vector2(0.0, COVER_TOP), Vector2(w, h - COVER_TOP))
		var leather_box := UiStyle.flat(Color(0.28, 0.17, 0.10), 16)
		leather_box.border_color = Color(0.16, 0.09, 0.05)
		leather_box.set_border_width_all(4)
		draw_style_box(leather_box, cover_rect)

		# Worn scuffed leather patches along cover edges
		var scuff_col := Color(0.38, 0.24, 0.14, 0.35)
		draw_circle(Vector2(42.0, COVER_TOP + 26.0), 28.0, scuff_col)
		draw_circle(Vector2(w - 52.0, h - 34.0), 36.0, scuff_col)
		draw_circle(Vector2(74.0, h - 28.0), 30.0, Color(0.20, 0.11, 0.06, 0.42))

		# Tarnished brass corner plates on the 4 corners of the leather cover
		var brass_col := Color(0.68, 0.53, 0.25, 0.88)
		var brass_dark := Color(0.34, 0.24, 0.10, 0.90)
		var c_len: float = 26.0
		# Top-left corner plate
		draw_colored_polygon(PackedVector2Array([
			Vector2(2.0, COVER_TOP + 2.0), Vector2(2.0 + c_len, COVER_TOP + 2.0), Vector2(2.0, COVER_TOP + 2.0 + c_len)
		]), brass_col)
		draw_circle(Vector2(9.0, COVER_TOP + 9.0), 2.2, brass_dark)
		# Top-right corner plate
		draw_colored_polygon(PackedVector2Array([
			Vector2(w - 2.0, COVER_TOP + 2.0), Vector2(w - 2.0 - c_len, COVER_TOP + 2.0), Vector2(w - 2.0, COVER_TOP + 2.0 + c_len)
		]), brass_col)
		draw_circle(Vector2(w - 9.0, COVER_TOP + 9.0), 2.2, brass_dark)
		# Bottom-left corner plate
		draw_colored_polygon(PackedVector2Array([
			Vector2(2.0, h - 2.0), Vector2(2.0 + c_len, h - 2.0), Vector2(2.0, h - 2.0 - c_len)
		]), brass_col)
		draw_circle(Vector2(9.0, h - 9.0), 2.2, brass_dark)
		# Bottom-right corner plate
		draw_colored_polygon(PackedVector2Array([
			Vector2(w - 2.0, h - 2.0), Vector2(w - 2.0 - c_len, h - 2.0), Vector2(w - 2.0, h - 2.0 - c_len)
		]), brass_col)
		draw_circle(Vector2(w - 9.0, h - 9.0), 2.2, brass_dark)

		# Hand-stitched cream linen thread around the perimeter of the leather cover
		var stitch_col := Color(0.84, 0.75, 0.56, 0.68)
		var sx0: float = 8.0
		var sx1: float = w - 8.0
		var sy0: float = COVER_TOP + 6.0
		var sy1: float = h - 7.0
		var x_cur: float = sx0 + 14.0
		while x_cur < sx1 - 14.0:
			draw_line(Vector2(x_cur, sy0), Vector2(x_cur + 8.0, sy0), stitch_col, 2.0)
			draw_line(Vector2(x_cur, sy1), Vector2(x_cur + 8.0, sy1), stitch_col, 2.0)
			x_cur += 15.0
		var y_cur: float = sy0 + 14.0
		while y_cur < sy1 - 14.0:
			draw_line(Vector2(sx0, y_cur), Vector2(sx0, y_cur + 8.0), stitch_col, 2.0)
			draw_line(Vector2(sx1, y_cur), Vector2(sx1, y_cur + 8.0), stitch_col, 2.0)
			y_cur += 15.0

		# 3. Stacked Paper Page Block (3 stepped layers showing 200-page thickness)
		for stack_i in range(3, 0, -1):
			var off: float = float(stack_i) * 3.0
			var stack_rect := Rect2(
				Vector2(PAGE_LEFT - off * 0.5, PAGE_TOP + off * 0.6),
				Vector2(w - PAGE_LEFT - PAGE_RIGHT_INSET + off, h - PAGE_TOP - PAGE_BOTTOM_INSET + off * 0.8)
			)
			var stack_col := Color(0.84 - stack_i * 0.04, 0.78 - stack_i * 0.04, 0.66 - stack_i * 0.04)
			var stack_box := UiStyle.flat(stack_col, 8)
			stack_box.border_color = Color(0.36, 0.26, 0.16, 0.65)
			stack_box.set_border_width_all(1)
			draw_style_box(stack_box, stack_rect)

		# 4. Open Worn Parchment Page Spread
		var page_rect := Rect2(
			Vector2(PAGE_LEFT, PAGE_TOP),
			Vector2(w - PAGE_LEFT - PAGE_RIGHT_INSET, h - PAGE_TOP - PAGE_BOTTOM_INSET)
		)
		var page_box := UiStyle.flat(Color(0.94, 0.89, 0.78), 7)
		page_box.border_color = Color(0.48, 0.36, 0.23, 0.85)
		page_box.set_border_width_all(2)
		draw_style_box(page_box, page_rect)

		# Aged darker parchment borders / thumb-worn corners on the paper
		var age_border := UiStyle.flat(Color(0.0, 0.0, 0.0, 0.0), 7)
		age_border.border_color = Color(0.68, 0.55, 0.36, 0.26)
		age_border.set_border_width_all(10)
		draw_style_box(age_border, page_rect.grow(-2.0))

		# 5. Faint Hand-Ruled Horizontal Notebook Lines & Left/Right Red Margin Lines
		var spine_x: float = w * 0.5
		var valley_half: float = 30.0
		var rule_col := Color(0.44, 0.52, 0.58, 0.18)
		var rule_y: float = page_rect.position.y + 52.0
		while rule_y < page_rect.end.y - 14.0:
			# Left page ruled line (stops cleanly before central page valley)
			draw_line(
				Vector2(page_rect.position.x + 10.0, rule_y),
				Vector2(spine_x - valley_half, rule_y),
				rule_col,
				1.0
			)
			# Right page ruled line (starts cleanly after central page valley)
			draw_line(
				Vector2(spine_x + valley_half, rule_y),
				Vector2(page_rect.end.x - 10.0, rule_y),
				rule_col,
				1.0
			)
			rule_y += 26.0
		# Faded vertical red notebook margin lines on both Left Page and Right Page
		var left_margin_x: float = page_rect.position.x + 34.0
		var right_margin_x: float = spine_x + 36.0
		draw_line(
			Vector2(left_margin_x, page_rect.position.y + 6.0),
			Vector2(left_margin_x, page_rect.end.y - 6.0),
			Color(0.74, 0.32, 0.28, 0.22),
			1.5
		)
		draw_line(
			Vector2(right_margin_x, page_rect.position.y + 6.0),
			Vector2(right_margin_x, page_rect.end.y - 6.0),
			Color(0.74, 0.32, 0.28, 0.22),
			1.5
		)

		# 6. Central Vertical Page Valley (Book Gutter Shading & Stitched Twine Binding Loops)
		draw_rect(Rect2(Vector2(spine_x - 32.0, page_rect.position.y + 2.0), Vector2(64.0, page_rect.size.y - 4.0)), Color(0.34, 0.23, 0.13, 0.07))
		draw_rect(Rect2(Vector2(spine_x - 18.0, page_rect.position.y + 2.0), Vector2(36.0, page_rect.size.y - 4.0)), Color(0.28, 0.18, 0.10, 0.10))
		draw_rect(Rect2(Vector2(spine_x - 6.0, page_rect.position.y + 2.0), Vector2(12.0, page_rect.size.y - 4.0)), Color(0.22, 0.13, 0.07, 0.16))
		draw_line(Vector2(spine_x, page_rect.position.y + 2.0), Vector2(spine_x, page_rect.end.y - 2.0), Color(0.18, 0.10, 0.05, 0.52), 2.2)
		# Stitched binding loops along the central spine crease
		for ring_i in 7:
			var ry: float = lerpf(page_rect.position.y + 44.0, page_rect.end.y - 44.0, float(ring_i) / 6.0)
			draw_circle(Vector2(spine_x - 7.0, ry), 2.4, Color(0.25, 0.16, 0.09, 0.65))
			draw_circle(Vector2(spine_x + 7.0, ry), 2.4, Color(0.25, 0.16, 0.09, 0.65))
			draw_line(Vector2(spine_x - 7.0, ry), Vector2(spine_x + 7.0, ry), Color(0.76, 0.66, 0.48, 0.85), 2.2)

		# Red cloth bookmark ribbon tail peeking out of the bottom of the central spine
		var rib_pts := PackedVector2Array([
			Vector2(spine_x - 6.0, page_rect.end.y - 2.0),
			Vector2(spine_x + 6.0, page_rect.end.y - 2.0),
			Vector2(spine_x + 9.0, h - 1.0),
			Vector2(spine_x + 1.0, h - 7.0),
			Vector2(spine_x - 5.0, h - 1.0),
		])
		draw_colored_polygon(rib_pts, Color(0.68, 0.19, 0.16, 0.92))

		# 7. Worn Field Details: Coffee-Cup Ring Stain, Ink Smudge, and Dog-Eared Top-Right Corner
		var coffee_center := Vector2(page_rect.end.x - 130.0, page_rect.end.y - 86.0)
		draw_arc(coffee_center, 42.0, 0.2, TAU - 0.15, 40, Color(0.50, 0.33, 0.16, 0.11), 4.0, true)
		draw_arc(coffee_center + Vector2(3.0, -2.0), 39.5, 0.6, TAU - 0.5, 36, Color(0.44, 0.27, 0.12, 0.08), 1.8, true)
		draw_circle(coffee_center + Vector2(46.0, 14.0), 4.5, Color(0.48, 0.31, 0.15, 0.10))
		draw_circle(Vector2(page_rect.position.x + 88.0, page_rect.end.y - 42.0), 18.0, Color(0.46, 0.35, 0.22, 0.07))

		# Dog-eared top-right page corner fold
		var dog_sz: float = 24.0
		var px1: float = page_rect.end.x - 1.0
		var py0: float = page_rect.position.y + 1.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(px1 - dog_sz, py0),
			Vector2(px1, py0),
			Vector2(px1, py0 + dog_sz),
		]), Color(0.32, 0.21, 0.13, 0.85))
		draw_colored_polygon(PackedVector2Array([
			Vector2(px1 - dog_sz, py0),
			Vector2(px1 - dog_sz, py0 + dog_sz),
			Vector2(px1, py0 + dog_sz),
		]), Color(0.85, 0.78, 0.64, 0.96))
		draw_line(Vector2(px1 - dog_sz, py0), Vector2(px1, py0 + dog_sz), Color(0.45, 0.34, 0.22, 0.65), 1.5)


## A single physical die-cut cardstock index divider tab sticking out of the top of the notebook.
class NotebookDividerTab extends Button:
	var tab_label: String = ""
	var tab_hotkey: String = ""
	var tape_color: Color = Color(0.72, 0.28, 0.22)
	var is_active_tab: bool = false
	var badge_text: String = ""

	func _init(p_hotkey: String, p_label: String, p_color: Color, p_active: bool, p_badge: String = "") -> void:
		tab_hotkey = p_hotkey
		tab_label = p_label
		tape_color = p_color
		is_active_tab = p_active
		badge_text = p_badge
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		flat = true
		custom_minimum_size = Vector2(154.0 if is_active_tab else 148.0, 52.0)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		var hovered: bool = is_hovered()
		var top_y: float = 1.0 if is_active_tab else (6.0 if hovered else 9.0)
		var bot_y: float = h + (3.0 if is_active_tab else -2.0)
		var slant: float = 8.0

		# Die-cut trapezoid cardstock tab polygon
		var tab_pts := PackedVector2Array([
			Vector2(2.0, bot_y),
			Vector2(2.0 + slant, top_y),
			Vector2(w - 2.0 - slant, top_y),
			Vector2(w - 2.0, bot_y),
		])
		# Drop shadow behind tab
		var sh_pts := PackedVector2Array([
			Vector2(5.0, bot_y),
			Vector2(5.0 + slant, top_y + 2.0),
			Vector2(w + 1.0 - slant, top_y + 2.0),
			Vector2(w + 1.0, bot_y),
		])
		draw_colored_polygon(sh_pts, Color(0.05, 0.03, 0.01, 0.38))

		# Cardstock fill (bright warm parchment when active, weathered manila/kraft when inactive)
		var card_col: Color = Color(0.95, 0.90, 0.79) if is_active_tab else (
			Color(0.86, 0.79, 0.66) if hovered else Color(0.79, 0.71, 0.58)
		)
		draw_colored_polygon(tab_pts, card_col)

		# Colored cloth index tape across the top edge of the divider tab
		var tape_h: float = 11.0 if is_active_tab else 8.5
		var tape_pts := PackedVector2Array([
			Vector2(2.0 + slant * 0.72, top_y + tape_h),
			Vector2(2.0 + slant, top_y),
			Vector2(w - 2.0 - slant, top_y),
			Vector2(w - 2.0 - slant * 0.72, top_y + tape_h),
		])
		draw_colored_polygon(tape_pts, tape_color if is_active_tab else tape_color.darkened(0.14))

		# Stitched/inked outline around the top and sides of the tab
		var border_col: Color = Color(0.28, 0.18, 0.10, 0.92) if is_active_tab else Color(0.24, 0.15, 0.09, 0.78)
		draw_polyline(tab_pts, border_col, 2.2 if is_active_tab else 1.6, true)
		if not is_active_tab:
			# Shadow crease where inactive tab tucks behind the open page edge
			draw_line(Vector2(2.0, bot_y - 1.0), Vector2(w - 2.0, bot_y - 1.0), Color(0.18, 0.11, 0.06, 0.65), 2.5)
		else:
			# Seamless cream bridge connecting the active tab directly into the open page below!
			draw_rect(Rect2(Vector2(4.0, bot_y - 4.0), Vector2(w - 8.0, 6.0)), Color(0.94, 0.89, 0.78))

		# Small brass reinforced eyelet hole on the left of the tab
		var hole_pos := Vector2(15.0, (top_y + tape_h + bot_y) * 0.5)
		draw_circle(hole_pos, 4.2, Color(0.66, 0.50, 0.24, 0.90))
		draw_circle(hole_pos, 2.1, Color(0.22, 0.14, 0.08, 0.90))

		# Tab label in bold dark typewriter/stamped ink (no number prefix)
		var font: Font = UiStyle.BOLD_FONT
		var full_str: String = tab_label
		var f_size: int = 13 if is_active_tab else 12
		var txt_col: Color = Color(0.17, 0.10, 0.05) if is_active_tab else Color(0.26, 0.18, 0.11, 0.92)
		var text_y: float = (top_y + tape_h + bot_y) * 0.5 + 5.0
		draw_string(font, Vector2(23.0, text_y), full_str, HORIZONTAL_ALIGNMENT_LEFT, w - (50.0 if badge_text != "" else 28.0), f_size, txt_col)

		# Optional count badge pill (e.g. affordable upgrades or 3/6 goats)
		if badge_text != "":
			var b_w: float = maxf(22.0, font.get_string_size(badge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 8.0)
			var b_rect := Rect2(Vector2(w - b_w - 8.0, text_y - 12.0), Vector2(b_w, 16.0))
			var b_box := UiStyle.flat(tape_color.darkened(0.08), 6)
			draw_style_box(b_box, b_rect)
			draw_string(font, Vector2(b_rect.position.x + 4.0, b_rect.position.y + 12.0), badge_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.99, 0.96, 0.88))


## Dramatic 3D-perspective Leather Cover Unfolding & Page-Turn Curl Overlay:
## - During book opening (`mode == "open"`): draws the heavy saddle-leather front cover (with embossed
##   brass plaque "FARMER'S FIELD NOTEBOOK" and brass clasp) hinging open from right to left across
##   the central spine while fanning pages cast a sweeping shadow wave across the parchment.
## - During tab switching (`mode == "flip"`): draws a curling parchment sheet flipping across the spine.
class NotebookCoverOverlay extends Control:
	var mode: String = "open"
	var flip_dir: int = 1
	var progress: float = 1.0:
		set(v):
			progress = clampf(v, 0.0, 1.0)
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if progress >= 0.995:
			return
		var w: float = size.x
		var h: float = size.y
		var spine_x: float = w * 0.5
		var top_y: float = 42.0
		var bot_y: float = h - 10.0
		var page_h: float = bot_y - top_y
		var half_w: float = spine_x - 16.0

		if mode == "open":
			# 1. Sweeping Spine & Fanning Page Shadow across the opening spread
			var shadow_alpha: float = (1.0 - progress) * 0.55
			var shadow_span: float = lerpf(half_w * 0.95, 24.0, progress)
			draw_rect(
				Rect2(Vector2(spine_x - shadow_span, top_y + 6.0), Vector2(shadow_span * 2.0, page_h - 12.0)),
				Color(0.10, 0.06, 0.02, shadow_alpha * 0.65)
			)
			# Fanning parchment sheets fluttering open before settling flat
			for fan_i in 3:
				var fan_t: float = clampf(progress * 1.25 - float(fan_i) * 0.10, 0.0, 1.0)
				if fan_t < 0.98:
					var fan_ang: float = fan_t * PI
					var fan_x: float = spine_x + cos(fan_ang) * (half_w * 0.94)
					var arch_y: float = sin(fan_ang) * (36.0 - float(fan_i) * 7.0)
					var sheet_pts := PackedVector2Array([
						Vector2(spine_x, top_y + 8.0),
						Vector2(fan_x, top_y + 8.0 - arch_y),
						Vector2(fan_x, bot_y - 8.0 - arch_y * 0.6),
						Vector2(spine_x, bot_y - 8.0),
					])
					var sheet_col := Color(0.95 - fan_i * 0.03, 0.90 - fan_i * 0.03, 0.78 - fan_i * 0.03, (1.0 - fan_t) * 0.85)
					draw_colored_polygon(sheet_pts, sheet_col)
					draw_polyline(sheet_pts, Color(0.38, 0.27, 0.16, (1.0 - fan_t) * 0.75), 1.8, true)

			# 2. Heavy Saddle-Leather Front Cover swinging open across the spine (progress 0.0 -> 0.82)
			var cov_t: float = clampf(progress / 0.82, 0.0, 1.0)
			if cov_t < 0.99:
				var ang: float = cov_t * PI
				var free_x: float = spine_x + cos(ang) * half_w
				var lift_y: float = sin(ang) * 44.0
				var cov_pts := PackedVector2Array([
					Vector2(spine_x, top_y),
					Vector2(free_x, top_y - lift_y),
					Vector2(free_x, bot_y - lift_y * 0.55),
					Vector2(spine_x, bot_y),
				])
				var is_outer_face: bool = (cos(ang) >= 0.0)
				var cov_col: Color = Color(0.27, 0.16, 0.09, 0.97) if is_outer_face else Color(0.36, 0.23, 0.14, 0.92 * (1.0 - cov_t * 0.5))
				draw_colored_polygon(cov_pts, cov_col)
				draw_polyline(cov_pts, Color(0.14, 0.08, 0.04, 0.95), 3.5, true)
				# Embossed brass field-notebook plaque on the outer leather front cover
				if is_outer_face and abs(free_x - spine_x) > 140.0:
					var mid_x: float = (spine_x + free_x) * 0.5
					var mid_y: float = (top_y + bot_y) * 0.44 - lift_y * 0.45
					var p_w: float = abs(free_x - spine_x) * 0.56
					var p_h: float = 68.0
					var plaque_rect := Rect2(Vector2(mid_x - p_w * 0.5, mid_y - p_h * 0.5), Vector2(p_w, p_h))
					var plaque_box := UiStyle.flat(Color(0.68, 0.53, 0.24, 0.92), 8)
					plaque_box.border_color = Color(0.32, 0.22, 0.08, 0.95)
					plaque_box.set_border_width_all(2)
					draw_style_box(plaque_box, plaque_rect)
					if p_w > 160.0:
						draw_string(
							UiStyle.BOLD_FONT,
							Vector2(plaque_rect.position.x + 14.0, plaque_rect.position.y + 38.0),
							"FARMER'S JOURNAL",
							HORIZONTAL_ALIGNMENT_CENTER,
							p_w - 28.0,
							16,
							Color(0.18, 0.11, 0.04)
						)
		elif mode == "flip":
			# Dramatic Multi-Sheet 3D-Curving Parchment Page Turn across the central spine valley!
			var dir_f: float = 1.0 if flip_dir >= 0 else -1.0
			# 1. Sweeping Spine Valley Shadow Wave across both pages
			var valley_alpha: float = sin(progress * PI) * 0.44
			var valley_span: float = lerpf(half_w * 0.65, 34.0, absf(progress - 0.5) * 2.0)
			draw_rect(
				Rect2(Vector2(spine_x - valley_span, top_y + 8.0), Vector2(valley_span * 2.0, page_h - 16.0)),
				Color(0.10, 0.06, 0.02, valley_alpha)
			)

			# 2. Fan of 3 Opaque 3D-Arching Parchment Pages sweeping across the spine (drawn back-to-front)
			for fan_i in range(2, -1, -1):
				var fan_t: float = clampf(progress * 1.18 - float(fan_i) * 0.08, 0.0, 1.0)
				if fan_t <= 0.001 or fan_t >= 0.992:
					continue
				var ang: float = fan_t * PI
				var span_w: float = half_w * (0.97 - float(fan_i) * 0.025)
				var free_x: float = spine_x + dir_f * cos(ang) * span_w
				var curl_y: float = sin(ang) * (68.0 - float(fan_i) * 12.0)
				var bot_curl_y: float = curl_y * 0.62
				var belly_arch: float = sin(ang) * (38.0 - float(fan_i) * 7.0)

				# Deep cast shadow of the lifted page falling onto the open notebook page underneath
				var sh_offset_x: float = dir_f * sin(ang) * 44.0
				var sh_pts := PackedVector2Array([
					Vector2(spine_x, top_y + 10.0),
					Vector2(lerpf(spine_x, free_x + sh_offset_x, 0.5), top_y + 16.0 + belly_arch * 0.25),
					Vector2(free_x + sh_offset_x, top_y + 14.0),
					Vector2(free_x + sh_offset_x, bot_y - 6.0),
					Vector2(lerpf(spine_x, free_x + sh_offset_x, 0.5), bot_y - 2.0),
					Vector2(spine_x, bot_y - 8.0),
				])
				draw_colored_polygon(sh_pts, Color(0.07, 0.04, 0.01, sin(ang) * (0.46 - float(fan_i) * 0.10)))

				# Build a 16-point 3D cylinder-curved parchment page polygon (curved top & bottom edges!)
				var flip_pts := PackedVector2Array()
				var segs: int = 7
				for si in range(segs + 1):
					var u: float = float(si) / float(segs)
					var px: float = lerpf(spine_x, free_x, u)
					var py: float = (top_y + 8.0) - u * curl_y - sin(u * PI) * belly_arch
					flip_pts.append(Vector2(px, py))
				for si in range(segs, -1, -1):
					var u: float = float(si) / float(segs)
					var px: float = lerpf(spine_x, free_x, u)
					var py: float = (bot_y - 8.0) - u * bot_curl_y - sin(u * PI) * (belly_arch * 0.72)
					flip_pts.append(Vector2(px, py))

				var is_front_side: bool = (cos(ang) >= 0.0)
				# Physical parchment sheet is opaque while turning, settling smoothly at the very end
				var settle_fade: float = clampf((1.0 - fan_t) * 7.5, 0.0, 1.0)
				var sheet_alpha: float = (0.98 - float(fan_i) * 0.06) * settle_fade
				var base_col: Color = Color(0.95, 0.90, 0.79, sheet_alpha) if is_front_side else Color(0.89, 0.82, 0.69, sheet_alpha)
				draw_colored_polygon(flip_pts, base_col)

				# On the primary turning page (fan_i == 0), draw curved ruled lines, red margin, faux ink notes & 3D curl shading!
				if fan_i == 0 and absf(free_x - spine_x) > 26.0:
					# Inner cylindrical curl shading near the spine and outer curl highlight ribbon
					var mid_u_x: float = lerpf(spine_x, free_x, 0.32)
					var shade_pts := PackedVector2Array([
						Vector2(spine_x, top_y + 8.0),
						Vector2(mid_u_x, (top_y + 8.0) - 0.32 * curl_y - sin(0.32 * PI) * belly_arch),
						Vector2(mid_u_x, (bot_y - 8.0) - 0.32 * bot_curl_y - sin(0.32 * PI) * (belly_arch * 0.72)),
						Vector2(spine_x, bot_y - 8.0),
					])
					draw_colored_polygon(shade_pts, Color(0.28, 0.18, 0.08, sin(ang) * 0.18 * settle_fade))

					var rule_col := Color(0.38, 0.46, 0.52, sheet_alpha * 0.38)
					var ink_col := Color(0.26, 0.18, 0.10, sheet_alpha * 0.42)
					var line_count: int = 16
					for li in range(1, line_count):
						var v_u: float = float(li) / float(line_count)
						var base_sy: float = lerpf(top_y + 30.0, bot_y - 22.0, v_u)
						var lift_scale: float = lerpf(curl_y, bot_curl_y, v_u)
						var arch_scale: float = lerpf(belly_arch, belly_arch * 0.72, v_u)
						var p0 := Vector2(lerpf(spine_x, free_x, 0.06), base_sy - 0.06 * lift_scale - sin(0.06 * PI) * arch_scale)
						var pm := Vector2(lerpf(spine_x, free_x, 0.50), base_sy - 0.50 * lift_scale - arch_scale)
						var p1 := Vector2(lerpf(spine_x, free_x, 0.94), base_sy - 0.94 * lift_scale - sin(0.94 * PI) * arch_scale)
						draw_line(p0, pm, rule_col, 1.1)
						draw_line(pm, p1, rule_col, 1.1)
						# Faux handwritten farmer's ink scribble bars on alternating ruled lines
						if li % 2 == 0 and li < 14:
							var scrib_end_u: float = 0.52 + float((li * 37) % 34) * 0.01
							var ps0 := Vector2(lerpf(spine_x, free_x, 0.16), base_sy - 4.0 - 0.16 * lift_scale - sin(0.16 * PI) * arch_scale)
							var psm := Vector2(lerpf(spine_x, free_x, 0.42), base_sy - 4.0 - 0.42 * lift_scale - sin(0.42 * PI) * arch_scale)
							var ps1 := Vector2(lerpf(spine_x, free_x, scrib_end_u), base_sy - 4.0 - scrib_end_u * lift_scale - sin(scrib_end_u * PI) * arch_scale)
							draw_line(ps0, psm, ink_col, 2.2)
							draw_line(psm, ps1, ink_col, 2.0)

					# Faded red vertical margin line on the turning sheet
					var m_u: float = 0.12
					var m_x: float = lerpf(spine_x, free_x, m_u)
					draw_line(
						Vector2(m_x, top_y + 12.0 - curl_y * m_u - sin(m_u * PI) * belly_arch),
						Vector2(m_x, bot_y - 12.0 - bot_curl_y * m_u - sin(m_u * PI) * (belly_arch * 0.72)),
						Color(0.74, 0.30, 0.26, sheet_alpha * 0.45),
						1.6
					)
					# Bright curved paper-curl highlight ribbon along the outer turning edge
					var edge_u: float = 0.86
					var edge_in: float = lerpf(spine_x, free_x, edge_u)
					var hi_pts := PackedVector2Array([
						Vector2(edge_in, (top_y + 8.0) - edge_u * curl_y - sin(edge_u * PI) * belly_arch),
						Vector2(free_x, (top_y + 8.0) - curl_y),
						Vector2(free_x, (bot_y - 8.0) - bot_curl_y),
						Vector2(edge_in, (bot_y - 8.0) - edge_u * bot_curl_y - sin(edge_u * PI) * (belly_arch * 0.72)),
					])
					draw_colored_polygon(hi_pts, Color(1.0, 0.99, 0.94, sin(ang) * 0.62 * settle_fade))

				# Crisp sepia page-edge outline around the 3D-curved parchment sheet
				var border_pts := flip_pts.duplicate()
				border_pts.append(flip_pts[0])
				draw_polyline(border_pts, Color(0.36, 0.24, 0.13, sheet_alpha * 0.96), 2.5 if fan_i == 0 else 1.6, true)


## Hand-sketched Farmer's Graphite Pencil Checkbox with multi-stroke Pencil Tickmark (✓) when done!
class PencilCheckbox extends Control:
	var is_checked: bool = false

	func _init(p_checked: bool = false) -> void:
		is_checked = p_checked
		custom_minimum_size = Vector2(24.0, 24.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var box_col := Color(0.26, 0.23, 0.19, 0.88)
		var fill_col := Color(0.96, 0.93, 0.84, 0.92) if not is_checked else Color(0.90, 0.94, 0.82, 0.95)
		draw_rect(Rect2(Vector2(3.0, 3.0), Vector2(18.0, 18.0)), fill_col)
		# Hand-penciled double-sketched square outline (slightly organic corners like a field sketch)
		draw_line(Vector2(2.5, 3.2), Vector2(21.2, 2.8), box_col, 1.8)
		draw_line(Vector2(20.8, 2.6), Vector2(21.3, 21.4), box_col, 1.8)
		draw_line(Vector2(21.4, 20.8), Vector2(2.6, 21.2), box_col, 1.8)
		draw_line(Vector2(3.1, 21.4), Vector2(2.8, 2.5), box_col, 1.8)
		# Second light graphite pass
		draw_line(Vector2(3.5, 4.0), Vector2(20.2, 3.7), Color(0.26, 0.23, 0.19, 0.38), 1.1)

		if is_checked:
			# Expressive multi-stroke farmer's graphite pencil tickmark (✓) extending briskly past the top-right corner
			var p1 := Vector2(5.5, 12.5)
			var p2 := Vector2(10.2, 18.0)
			var p3 := Vector2(22.8, 2.2)
			var lead_dark := Color(0.16, 0.24, 0.14, 0.96)
			var lead_soft := Color(0.22, 0.32, 0.19, 0.58)
			draw_line(p1, p2, lead_dark, 3.0)
			draw_line(p2, p3, lead_dark, 2.8)
			# Parallel pencil-lead texture stroke
			draw_line(p1 + Vector2(0.8, -0.7), p2 + Vector2(0.8, -0.6), lead_soft, 1.8)
			draw_line(p2 + Vector2(0.6, -0.8), p3 + Vector2(-0.5, 1.1), lead_soft, 1.6)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func is_book_open() -> bool:
	return current in BOOK_SECTIONS


func open_book(section: String = "") -> void:
	var target: String = section if (section != "" and section in BOOK_SECTIONS) else book_tab
	if is_book_open() and target == book_tab:
		return
	open(target)


func flip_adjacent_tab(step: int) -> void:
	var cur_idx: int = BOOK_SECTIONS.find(book_tab)
	if cur_idx < 0:
		return
	var next_idx: int = cur_idx + step
	# Pressing E/Right past the end of the journal transitions straight to the Tablet.
	if next_idx >= BOOK_SECTIONS.size():
		switch_to_ipad_map()
		return
	if next_idx < 0:
		return
	open_book(str(BOOK_SECTIONS[next_idx]))


func _process(delta: float) -> void:
	if is_book_open():
		if is_instance_valid(_barn_cud_label):
			var rate: float = Game.cud_per_minute()
			_barn_cud_label.text = "%s Cud%s" % [UiStyle.format_number(Game.cud), ("   ·   +%s / min" % UiStyle.format_number(rate)) if rate > 0.0 else ""]
	# The stats tab shows live numbers.
	if current == "stats" or (current == "journal" and _journal_tab == "stats"):
		_refresh_timer -= delta
		if _refresh_timer <= 0.0:
			_refresh_timer = 1.0
			_silent_refresh = true
			open(current)
			_silent_refresh = false


func _input(event: InputEvent) -> void:
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	var typing_text: bool = (focus_owner is LineEdit)
	if not typing_text and _settings_state != SettingsState.REBINDING and event is InputEventKey and event.pressed and not event.echo:
		var k_ev: InputEventKey = event
		if event.is_action_pressed("pause") or k_ev.keycode == KEY_ESCAPE or k_ev.physical_keycode == KEY_ESCAPE:
			if ui != null and ui.main != null:
				if ui.main.get("world_3d") != null:
					var w3d = ui.main.world_3d
					if w3d._placing_machine_id != "" or w3d._placing_trough != null:
						w3d.cancel_placing_machine()
						get_viewport().set_input_as_handled()
						return
					if not w3d.active_3d and not is_open():
						w3d.toggle_3d_mode()
						get_viewport().set_input_as_handled()
						return
				if ui.main._ghost != null:
					ui.main._finish_placement(true)
					get_viewport().set_input_as_handled()
					return
			if is_open():
				close()
			elif ui != null:
				ui.toggle_pause()
			get_viewport().set_input_as_handled()
			return
		var is_2d: bool = ui != null and ui.main != null and (ui.main.get("zelda_2d_mode") == true)
		if not is_2d and (event.is_action_pressed("map_tablet") or k_ev.keycode == KEY_M or k_ev.physical_keycode == KEY_M):
			if is_open():
				switch_to_ipad_map()
				get_viewport().set_input_as_handled()
				return
		if event.is_action_pressed("barn") or k_ev.keycode == KEY_TAB or k_ev.keycode == KEY_J or k_ev.physical_keycode == KEY_TAB or k_ev.physical_keycode == KEY_J:
			if ui != null:
				if ui.main != null:
					if not is_2d and ui.main.get("world_3d") != null:
						var w3d_b = ui.main.world_3d
						if w3d_b._placing_machine_id != "" or w3d_b._placing_trough != null:
							w3d_b.cancel_placing_machine()
						if not w3d_b.active_3d and not is_open():
							w3d_b.switch_from_tablet_to_journal()
							get_viewport().set_input_as_handled()
							return
					if ui.main._ghost != null:
						ui.main._finish_placement(true)
				ui.toggle_barn()
				if not is_2d and ui.main != null and ui.main.get("world_3d") != null and ui.main.world_3d.active_3d:
					ui.main.world_3d._set_mouse_captured(not is_open())
			get_viewport().set_input_as_handled()
			return
		if is_book_open():
			if k_ev.keycode == KEY_LEFT or k_ev.keycode == KEY_Q or k_ev.physical_keycode == KEY_Q:
				flip_adjacent_tab(-1)
				get_viewport().set_input_as_handled()
				return
			elif k_ev.keycode == KEY_RIGHT or k_ev.keycode == KEY_E or k_ev.physical_keycode == KEY_E:
				flip_adjacent_tab(1)
				get_viewport().set_input_as_handled()
				return
	if _settings_state != SettingsState.REBINDING or _rebinding == "" or not event is InputEventKey:
		return
	var key: InputEventKey = event
	if not key.pressed or key.echo:
		return
	get_viewport().set_input_as_handled()
	_key_frame = Engine.get_process_frames()
	if key.physical_keycode != KEY_ESCAPE:
		Settings.rebind(_rebinding, key.physical_keycode)
	_rebinding = ""
	_settings_state = SettingsState.NORMAL
	open("settings")


func switch_to_ipad_map() -> void:
	if ui != null and ui.main != null and (ui.main.get("zelda_2d_mode") == true):
		return
	close()
	if ui != null and ui.main != null and ui.main.get("world_3d") != null:
		var w3d = ui.main.world_3d
		if w3d.has_method("open_tablet_from_journal_swap"):
			w3d.open_tablet_from_journal_swap()
		elif w3d.active_3d:
			w3d.toggle_3d_mode()


func is_open() -> bool:
	return current != ""


func is_rebinding() -> bool:
	return _settings_state == SettingsState.REBINDING or _key_frame == Engine.get_process_frames()


func toggle(kind: String) -> void:
	if current == kind or (kind == "pause" and current == "settings"):
		close()
	else:
		open(kind)


func close() -> void:
	get_tree().paused = false
	current = ""
	_rebinding = ""
	_settings_state = SettingsState.NORMAL
	if is_instance_valid(_dim):
		_dim.queue_free()
	if is_instance_valid(_window):
		_window.queue_free()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _reopening_internal and ui != null and ui.main != null and ui.main.get("world_3d") != null and ui.main.world_3d.active_3d:
		ui.main.world_3d._set_mouse_captured(true)


func open(kind: String) -> void:
	if kind == "pause":
		kind = "settings"
	var was_open: bool = is_book_open()
	var prev_tab: String = book_tab
	var keep_rebinding: String = _rebinding if kind == "settings" else ""
	var keep_state: SettingsState = _settings_state if kind == "settings" else SettingsState.NORMAL
	_reopening_internal = true
	close()
	_reopening_internal = false
	current = kind
	if kind in BOOK_SECTIONS:
		book_tab = kind
	elif kind in ["goals", "stats"]:
		book_tab = "journal"
	var old_idx: int = BOOK_SECTIONS.find(prev_tab)
	var new_idx: int = BOOK_SECTIONS.find(book_tab)
	var tab_changed: bool = (book_tab != prev_tab)
	if tab_changed:
		_page_flip_dir = -1 if (new_idx >= 0 and old_idx >= 0 and new_idx < old_idx) else 1
	_animate_book_open = (not was_open) and (book_tab in BOOK_SECTIONS)
	_animate_page_flip = was_open and (not _silent_refresh) and (tab_changed or _subtab_flip_pending)
	_subtab_flip_pending = false
	_rebinding = keep_rebinding
	_settings_state = keep_state
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if ui != null and ui.main != null and ui.main.get("world_3d") != null:
		ui.main.world_3d._set_mouse_captured(false)
	match kind:
		"settings":
			_open_settings()
		"journal":
			_open_journal()
		"goals":
			_journal_tab = "goals"
			book_tab = "journal"
			current = "journal"
			_open_journal()
		"herd":
			_open_herd()
		"gadgets":
			_open_gadgets()
		"barn":
			_open_barn()
		"stats":
			_journal_tab = "stats"
			book_tab = "journal"
			current = "journal"
			_open_journal()
		"fields":
			_open_fields()
	_animate_book_open = false
	_animate_page_flip = false


func open_offline(report: Dictionary) -> void:
	close()
	current = "offline"
	var body: VBoxContainer = _make_window("While you were away", Vector2(520.0, 260.0), false)
	var is_2d_off: bool = ui != null and ui.main != null and (ui.main.get("zelda_2d_mode") == true)
	var tail_msg: String = "Your Barn Factory processed it into fresh crates!" if is_2d_off else "Nobody cleaned up."
	var text: String = "You were gone for %s. Your herd kept grazing and blarfed %s Cud. %s" % [
		UiStyle.format_time(float(report["seconds"])), UiStyle.format_number(float(report["cud"])), tail_msg]
	body.add_child(_wrapped(text, 17))
	body.add_child(_action_button("Nice", close))


# --- Window frame -------------------------------------------------------------

func _make_window(title: String, window_size: Vector2, scroll: bool, wood: bool = false) -> VBoxContainer:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim = ColorRect.new()
	_dim.color = Color(0.05, 0.08, 0.04, 0.55)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.gui_input.connect(_on_dim_input)
	add_child(_dim)

	_window = PanelContainer.new()
	var style := UiStyle.flat(Color(0.33, 0.22, 0.15) if wood else UiStyle.PANEL_BG, 18)
	if wood:
		style.border_color = Color(0.22, 0.14, 0.09)
		style.set_border_width_all(6)
	style.set_content_margin_all(18.0)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.4)
	style.shadow_size = 16
	_window.add_theme_stylebox_override("panel", style)
	_window.position = (Vector2(1280.0, 720.0) - window_size) / 2.0
	_window.custom_minimum_size = window_size
	_window.size = window_size
	add_child(_window)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	_window.add_child(outer)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	outer.add_child(header)
	var title_label := UiStyle.make_label(title, 26 if wood else 24, Color(0.98, 0.93, 0.82) if wood else UiStyle.TEXT_DARK, true)
	title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_label)
	var close_button := Button.new()
	close_button.text = "Close"
	UiStyle.style_button(close_button, Color(1.0, 1.0, 1.0), UiStyle.TEXT_DARK, 14)
	close_button.pressed.connect(close)
	header.add_child(close_button)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if scroll:
		var scroller := ScrollContainer.new()
		scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
		outer.add_child(scroller)
		scroller.add_child(body)
	else:
		outer.add_child(body)
	return body


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		close()


func _wrapped(text: String, font_size: int) -> Label:
	var label := UiStyle.make_label(text, font_size, UiStyle.TEXT_DARK, false)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(300.0, 0.0)
	return label


func _action_button(text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	UiStyle.style_button(button, UiStyle.ACTION_GREEN, UiStyle.TEXT_LIGHT, 15)
	button.pressed.connect(on_press)
	return button


func _plain_button(text: String, on_press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	UiStyle.style_button(button, Color(1.0, 1.0, 1.0), UiStyle.TEXT_DARK, 14)
	button.pressed.connect(on_press)
	return button


func _subtab_bar(items: Array, active_id: String, on_select: Callable) -> HBoxContainer:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 6)
	var active_idx: int = 0
	for k in items.size():
		if str(items[k][0]) == active_id:
			active_idx = k
			break
	for item_idx in items.size():
		var entry: Array = items[item_idx]
		var sid: String = str(entry[0])
		var stitle: String = str(entry[1])
		var is_on: bool = (sid == active_id)
		var btn := Button.new()
		btn.text = stitle
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.custom_minimum_size = Vector2(142.0, 30.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# Styled like taped paper sub-divider slips pinned onto the right notebook page
		var bg_col: Color = Color(0.99, 0.96, 0.87) if is_on else Color(0.84, 0.77, 0.65)
		var box := UiStyle.flat(bg_col, 6)
		box.border_color = Color(0.28, 0.48, 0.22) if is_on else Color(0.45, 0.34, 0.22, 0.72)
		box.set_border_width_all(2 if is_on else 1)
		box.border_width_bottom = 3 if is_on else 2
		box.content_margin_left = 8.0
		box.content_margin_right = 8.0
		box.content_margin_top = 3.0
		box.content_margin_bottom = 3.0
		var hover_box := box.duplicate() as StyleBoxFlat
		hover_box.bg_color = bg_col.lightened(0.06)
		for st: String in ["normal", "pressed", "focus"]:
			btn.add_theme_stylebox_override(st, box)
		btn.add_theme_stylebox_override("hover", hover_box)
		btn.add_theme_font_override("font", UiStyle.BOLD_FONT)
		btn.add_theme_font_size_override("font_size", 12)
		btn.add_theme_color_override("font_color", Color(0.18, 0.36, 0.14) if is_on else UiStyle.TEXT_DARK)
		btn.pressed.connect(func() -> void:
			if is_on:
				return
			Sfx.play("place", -12.0, 0.06)
			_subtab_flip_pending = true
			_page_flip_dir = 1 if item_idx >= active_idx else -1
			on_select.call(sid))
		bar.add_child(btn)
	return bar


## Helper that parts any Journal page into a Left Page VBox and a Right Page VBox
## separated by a 68px central page-valley gutter so nothing ever crosses the spine crease.
func _make_two_page_spread(parent: Control, sep: int = 8) -> Dictionary:
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation", 0)
	spread.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spread.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(spread)

	var left_page := VBoxContainer.new()
	left_page.custom_minimum_size = Vector2(548.0, 0.0)
	left_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_page.add_theme_constant_override("separation", sep)
	spread.add_child(left_page)

	var spine_gutter := Control.new()
	spine_gutter.custom_minimum_size = Vector2(68.0, 0.0)
	spine_gutter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spread.add_child(spine_gutter)

	var right_page := VBoxContainer.new()
	right_page.custom_minimum_size = Vector2(548.0, 0.0)
	right_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_page.add_theme_constant_override("separation", sep)
	spread.add_child(right_page)

	return {"left": left_page, "right": right_page, "spread": spread}


func _row(cells: Array, widths: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for k in cells.size():
		var cell: Control = cells[k]
		if k < widths.size() and float(widths[k]) > 0.0:
			cell.custom_minimum_size.x = float(widths[k])
		else:
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(cell)
	return row


# --- Physical Leather-Bound Farm Journal (Unified Worn Field Notebook) ----------------

func _make_journal_book(subtitle: String, scroll: bool, _dark_parchment: bool = false, top_bar_out: Array = []) -> VBoxContainer:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim = ColorRect.new()
	_dim.color = Color(0.06, 0.08, 0.04, 0.56)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.gui_input.connect(_on_dim_input)
	add_child(_dim)

	var window_size := Vector2(1244.0, 696.0)
	var target_pos: Vector2 = (Vector2(1280.0, 720.0) - window_size) / 2.0
	_window = PanelContainer.new()
	# Transparent outer container so the protruding top divider tabs and custom-drawn
	# WornNotebookCanvas (leather cover, stitching, stacked pages, ruled parchment) shine through!
	_window.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_window.position = target_pos
	_window.custom_minimum_size = window_size
	_window.size = window_size
	add_child(_window)

	var book_stack := Control.new()
	book_stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	book_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window.add_child(book_stack)

	var notebook_canvas := WornNotebookCanvas.new()
	notebook_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	notebook_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	book_stack.add_child(notebook_canvas)

	# Visual Gloved Farmer Thumbs holding the bottom-left and bottom-right corners of the physical notebook!
	for side_x: float in [22.0, window_size.x - 102.0]:
		var thumb := Panel.new()
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var t_style := UiStyle.flat(Color(0.74, 0.52, 0.30), 22)
		t_style.border_color = Color(0.32, 0.20, 0.11)
		t_style.set_border_width_all(3)
		thumb.add_theme_stylebox_override("panel", t_style)
		thumb.size = Vector2(82.0, 44.0)
		thumb.position = Vector2(side_x, window_size.y - 34.0)
		thumb.rotation = 0.18 if side_x < 500.0 else -0.18
		book_stack.add_child(thumb)

	# Big Left-Side Hand-Switch Arrow Button ("Switch Hands -> iPad Map [M]") mounted along the left edge of the screen!
	var swap_left_btn := Button.new()
	swap_left_btn.focus_mode = Control.FOCUS_NONE
	swap_left_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	swap_left_btn.position = Vector2(-14.0, 248.0)
	swap_left_btn.size = Vector2(76.0, 184.0)
	swap_left_btn.z_index = 25
	swap_left_btn.text = "◄\n\nFIELD\nMAP\n[M]"
	swap_left_btn.tooltip_text = "Switch to Field Map [M]"
	var sl_box := UiStyle.flat(Color(0.19, 0.25, 0.18, 0.98), 16)
	sl_box.border_color = Color(0.92, 0.76, 0.34, 0.98)
	sl_box.set_border_width_all(3)
	sl_box.shadow_color = Color(0.0, 0.0, 0.0, 0.52)
	sl_box.shadow_size = 10
	var sl_hover := sl_box.duplicate() as StyleBoxFlat
	sl_hover.bg_color = Color(0.26, 0.34, 0.24, 1.0)
	swap_left_btn.add_theme_stylebox_override("normal", sl_box)
	swap_left_btn.add_theme_stylebox_override("hover", sl_hover)
	swap_left_btn.add_theme_stylebox_override("pressed", sl_box)
	swap_left_btn.add_theme_font_override("font", UiStyle.BOLD_FONT)
	swap_left_btn.add_theme_font_size_override("font_size", 15)
	swap_left_btn.add_theme_color_override("font_color", Color(0.98, 0.94, 0.78))
	swap_left_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.88))
	swap_left_btn.pressed.connect(switch_to_ipad_map)
	var is_2d_mode: bool = ui != null and ui.main != null and (ui.main.get("zelda_2d_mode") == true)
	if not is_2d_mode:
		book_stack.add_child(swap_left_btn)

	# 1. Protruding Top Physical Cardstock Index Divider Tabs (sticking out above the leather cover!)
	var tabs_row := HBoxContainer.new()
	tabs_row.position = Vector2(24.0, 0.0)
	tabs_row.size = Vector2(window_size.x - 48.0, 52.0)
	tabs_row.add_theme_constant_override("separation", 4)
	book_stack.add_child(tabs_row)

	var bookmark_defs: Array = [
		["barn", "1", "TECH TREE", Color(0.76, 0.28, 0.21)],
		["herd", "2", "GOATS", Color(0.28, 0.54, 0.32)],
		["fields", "3", "PASTURES", Color(0.29, 0.48, 0.62)],
		["journal", "4", "GOALS & PERKS", Color(0.54, 0.35, 0.58)],
		["settings", "5", "SETTINGS", Color(0.45, 0.39, 0.33)],
	]
	var div_tabs: Array = []
	for b_def: Array in bookmark_defs:
		var tab_id: String = b_def[0]
		var tab_hotkey: String = b_def[1]
		var tab_title: String = b_def[2]
		var ribbon_col: Color = b_def[3]
		var badge_str: String = ""
		if tab_id == "barn" and ui != null and ui.affordable_count() > 0:
			badge_str = str(ui.affordable_count())
		elif tab_id == "herd" and ui != null and ui.main != null:
			badge_str = "%d/6" % mini(6, ui.main.herd.size())
		var active: bool = (book_tab == tab_id)
		var div_tab := NotebookDividerTab.new(tab_hotkey, tab_title, ribbon_col, active, badge_str)
		div_tab.pressed.connect(func() -> void:
			Sfx.play("place", -11.0, 0.08)
			open_book(tab_id))
		tabs_row.add_child(div_tab)
		div_tabs.append(div_tab)

	var tab_spacer := Control.new()
	tab_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tab_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tabs_row.add_child(tab_spacer)

	# Stamped Cud Ledger Tag + Close Button tucked into the top-right corner of the notebook cover
	var right_strip := HBoxContainer.new()
	right_strip.alignment = BoxContainer.ALIGNMENT_END
	right_strip.size_flags_vertical = Control.SIZE_SHRINK_END
	right_strip.add_theme_constant_override("separation", 6)
	tabs_row.add_child(right_strip)

	_barn_cud_label = UiStyle.make_label("%s Cud" % UiStyle.format_number(Game.cud), 13, Color(0.99, 0.93, 0.68), true)
	var cud_box := UiStyle.flat(Color(0.22, 0.14, 0.08, 0.96), 8)
	cud_box.content_margin_left = 10.0
	cud_box.content_margin_right = 10.0
	cud_box.content_margin_top = 4.0
	cud_box.content_margin_bottom = 4.0
	cud_box.border_color = Color(0.78, 0.61, 0.28, 0.78)
	cud_box.set_border_width_all(1)
	_barn_cud_label.add_theme_stylebox_override("normal", cud_box)
	right_strip.add_child(_barn_cud_label)

	var cur_sec_idx: int = BOOK_SECTIONS.find(book_tab)
	var prev_btn := Button.new()
	prev_btn.text = "<"
	prev_btn.tooltip_text = "Previous Tab"
	prev_btn.custom_minimum_size = Vector2(28.0, 30.0)
	prev_btn.disabled = (cur_sec_idx <= 0)
	UiStyle.style_button(prev_btn, Color(0.89, 0.82, 0.69), UiStyle.TEXT_DARK, 12)
	prev_btn.pressed.connect(func() -> void: flip_adjacent_tab(-1))
	right_strip.add_child(prev_btn)

	var next_btn := Button.new()
	next_btn.text = ">"
	next_btn.tooltip_text = "Next Tab"
	next_btn.custom_minimum_size = Vector2(28.0, 30.0)
	next_btn.disabled = (cur_sec_idx < 0 or cur_sec_idx >= BOOK_SECTIONS.size() - 1)
	UiStyle.style_button(next_btn, Color(0.89, 0.82, 0.69), UiStyle.TEXT_DARK, 12)
	next_btn.pressed.connect(func() -> void: flip_adjacent_tab(1))
	right_strip.add_child(next_btn)

	var close_button := Button.new()
	close_button.text = "Close [Esc]"
	close_button.custom_minimum_size = Vector2(96.0, 30.0)
	UiStyle.style_button(close_button, Color(0.89, 0.82, 0.69), UiStyle.TEXT_DARK, 12)
	close_button.pressed.connect(close)
	right_strip.add_child(close_button)

	# 2. Inner Open Notebook Page Area (positioned strictly inside the parchment page spread!)
	var page_margin := MarginContainer.new()
	page_margin.position = Vector2(28.0, 58.0)
	page_margin.size = Vector2(window_size.x - 56.0, window_size.y - 84.0)
	page_margin.custom_minimum_size = page_margin.size
	book_stack.add_child(page_margin)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 6)
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_margin.add_child(outer)

	# Part the Top Header across the Central Page Valley (Left Page Title/Subtitle | 68px Spine Valley | Right Page Sub-Tabs)!
	if subtitle != "" or not top_bar_out.is_empty():
		var hdr_spread := HBoxContainer.new()
		hdr_spread.add_theme_constant_override("separation", 0)
		hdr_spread.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		outer.add_child(hdr_spread)

		var hdr_left := VBoxContainer.new()
		hdr_left.custom_minimum_size = Vector2(548.0, 0.0)
		hdr_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr_spread.add_child(hdr_left)
		if subtitle != "":
			var sub_lbl := UiStyle.make_label(subtitle, 13, Color(0.32, 0.22, 0.13, 0.94), true)
			sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hdr_left.add_child(sub_lbl)

		var hdr_valley := Control.new()
		hdr_valley.custom_minimum_size = Vector2(68.0, 0.0)
		hdr_valley.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hdr_spread.add_child(hdr_valley)

		var subheader_slot := VBoxContainer.new()
		subheader_slot.custom_minimum_size = Vector2(548.0, 0.0)
		subheader_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		subheader_slot.add_theme_constant_override("separation", 4)
		hdr_spread.add_child(subheader_slot)
		top_bar_out.append(subheader_slot)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if scroll:
		var scroller := ScrollContainer.new()
		scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
		outer.add_child(scroller)
		scroller.add_child(body)
	else:
		outer.add_child(body)

	# 3. Dramatic Physical Notebook Opening Animation & Page-Turn Curl Animation!
	var cover_overlay := NotebookCoverOverlay.new()
	cover_overlay.position = Vector2.ZERO
	cover_overlay.size = window_size
	cover_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cover_overlay.z_index = 20
	book_stack.add_child(cover_overlay)
	_cover_overlay = cover_overlay
	_page_margin_ref = page_margin
	_book_target_pos = target_pos

	if _animate_book_open:
		Sfx.play("place", -6.0, -0.18)
		Sfx.play("rustle", -7.0, -0.06)
		_dim.modulate.a = 0.0
		var dim_tw := _dim.create_tween()
		dim_tw.tween_property(_dim, "modulate:a", 1.0, 0.28)

		# Dramatic 3D-feel sweep up from the farmer's satchel while the heavy leather front cover hinges open!
		_window.pivot_offset = Vector2(window_size.x * 0.5, window_size.y * 0.94)
		_window.position = target_pos + Vector2(-18.0, 230.0)
		_window.scale = Vector2(0.46, 0.68)
		_window.rotation = -0.10
		_window.modulate.a = 0.0

		page_margin.pivot_offset = Vector2(page_margin.size.x * 0.5, page_margin.size.y * 0.5)
		page_margin.scale = Vector2(0.84, 0.96)
		page_margin.modulate = Color(0.86, 0.80, 0.68, 0.15)

		cover_overlay.mode = "open"
		cover_overlay.progress = 0.0

		var open_tw := _window.create_tween().set_parallel(true)
		open_tw.tween_property(_window, "position", target_pos, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		open_tw.tween_property(_window, "scale", Vector2.ONE, 0.44).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		open_tw.tween_property(_window, "rotation", 0.0, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		open_tw.tween_property(_window, "modulate:a", 1.0, 0.16)
		open_tw.tween_property(page_margin, "scale", Vector2.ONE, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		open_tw.tween_property(page_margin, "modulate", Color.WHITE, 0.34).set_delay(0.08)
		open_tw.tween_property(cover_overlay, "progress", 1.0, 0.46).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

		# Staggered pop-up wave for the 6 physical cardstock divider tabs along the top edge
		for tab_i in div_tabs.size():
			var dtab: Control = div_tabs[tab_i]
			dtab.pivot_offset = Vector2(dtab.custom_minimum_size.x * 0.5, 48.0)
			dtab.scale = Vector2(0.85, 0.25)
			open_tw.tween_property(dtab, "scale", Vector2.ONE, 0.24).set_delay(0.10 + float(tab_i) * 0.032).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	elif _animate_page_flip:
		trigger_page_turn_effect(_page_flip_dir)

	return body


func trigger_page_turn_effect(dir: int = 1) -> void:
	if not is_instance_valid(_window) or not is_instance_valid(_page_margin_ref) or not is_instance_valid(_cover_overlay):
		return
	Sfx.play("rustle", -6.0, 0.08)
	Sfx.play("place", -11.0, 0.14)

	var window_size: Vector2 = _window.size
	_window.pivot_offset = Vector2(window_size.x * 0.5, window_size.y * 0.90)
	_window.position = _book_target_pos + Vector2(float(-dir) * 9.0, 14.0)
	_window.scale = Vector2(0.96, 0.985)
	_window.rotation = -0.022 * float(dir)

	_page_margin_ref.pivot_offset = Vector2(_page_margin_ref.size.x * 0.5, _page_margin_ref.size.y * 0.5)
	_page_margin_ref.scale = Vector2(0.94, 0.98)
	_page_margin_ref.modulate = Color(0.95, 0.91, 0.84, 1.0)

	_cover_overlay.mode = "flip"
	_cover_overlay.flip_dir = dir
	_cover_overlay.progress = 0.0

	var flip_tw := _window.create_tween().set_parallel(true)
	flip_tw.tween_property(_window, "position", _book_target_pos, 0.36).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	flip_tw.tween_property(_window, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	flip_tw.tween_property(_window, "rotation", 0.0, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	flip_tw.tween_property(_page_margin_ref, "scale", Vector2.ONE, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	flip_tw.tween_property(_page_margin_ref, "modulate", Color.WHITE, 0.32).set_delay(0.06)
	flip_tw.tween_property(_cover_overlay, "progress", 1.0, 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# --- Tab [1]: Tech Tree & Granular Upgrade Shelves ------------------------------------

func _open_barn() -> void:
	var body: VBoxContainer = _make_journal_book(
		"",
		false,
		true
	)
	var view := BarnView.new()
	view.ui = ui
	body.add_child(view)
	Sfx.play("place", -12.0, 0.05)


# --- Tab [2]: Goats (My 6 Goats Roster, Hat Rack, Breeds & Evolution Guide) -----------

func _find_fusable_goat_pair() -> Array:
	if ui == null or ui.main == null:
		return []
	var by_tier: Dictionary = {}
	for g: Goat in ui.main.herd:
		if not is_instance_valid(g) or g.evo_tier >= Goat.EVO_TIERS.size() - 1:
			continue
		if not by_tier.has(g.evo_tier):
			by_tier[g.evo_tier] = []
		(by_tier[g.evo_tier] as Array).append(g)
		if (by_tier[g.evo_tier] as Array).size() >= 2:
			return [by_tier[g.evo_tier][0], by_tier[g.evo_tier][1]]
	return []


func _open_herd() -> void:
	var top_slot: Array = []
	var herd_count: int = mini(6, ui.main.herd.size()) if (ui != null and ui.main != null) else 1
	var has_evo: bool = false
	if ui != null and ui.main != null:
		for g_chk: Goat in ui.main.herd:
			if is_instance_valid(g_chk) and g_chk.evo_tier > 0:
				has_evo = true
				break
	var body: VBoxContainer = _make_journal_book(
		"My Herd (%d / 6 Goats)  ·  Rename, equip hats, or evolve." % herd_count,
		false,
		false,
		top_slot
	)
	var herd_tabs: Array = [
		["roster", "My Goats (%d/6)" % herd_count],
		["hats", "Hat Rack (%d/%d)" % [Game.hats_owned.size(), Hats.ALL.size()]],
	]
	# Progressive disclosure: reveal Breeds & Tiers guide once player has 2+ goats or an evolved goat
	if herd_count >= 2 or has_evo or _herd_subtab == "breeds":
		herd_tabs.append(["breeds", "Breeds & Tiers"])
	var sub_bar := _subtab_bar(
		herd_tabs,
		_herd_subtab,
		func(sid: String) -> void:
			_herd_subtab = sid
			open("herd")
	)
	(top_slot[0] as Control).add_child(sub_bar)

	if _herd_subtab == "hats":
		_fill_goat_hats(body)
		return
	elif _herd_subtab == "breeds":
		_fill_goat_breeds_and_evo(body)
		return

	if ui.main == null:
		return
	var herd: Array = ui.main.herd
	var pages: Dictionary = _make_two_page_spread(body, 10)
	var left_page: VBoxContainer = pages["left"]
	var right_page: VBoxContainer = pages["right"]

	# Progressive disclosure: only show owned goats + the single next hireable stall (instead of 5 empty stalls!)
	var slots_to_show: int = mini(6, herd.size() + 1)
	for idx in slots_to_show:
		var target_col: VBoxContainer = left_page if idx < 3 else right_page
		if idx >= herd.size():
			var empty_card := PanelContainer.new()
			var e_style := UiStyle.flat(Color(0.91, 0.85, 0.73, 0.45), 8)
			e_style.border_color = Color(0.48, 0.36, 0.24, 0.32)
			e_style.set_border_width_all(1)
			e_style.set_content_margin_all(10.0)
			empty_card.add_theme_stylebox_override("panel", e_style)
			var e_row := HBoxContainer.new()
			e_row.add_theme_constant_override("separation", 10)
			var rem_stalls: int = 6 - herd.size() - 1
			var slot_txt: String = "Next Stall (#%d)" % (idx + 1)
			if rem_stalls > 0:
				slot_txt += "  ·  +%d more later" % rem_stalls
			e_row.add_child(UiStyle.make_label(slot_txt, 13, UiStyle.TEXT_MUTED, true))
			var spacer := Control.new()
			spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			e_row.add_child(spacer)
			var hire_upg: UpgradeData = null
			for u_chk: UpgradeData in Upgrades.ALL:
				if u_chk.id == "more_goats":
					hire_upg = u_chk
					break
			if hire_upg != null and Game.is_unlocked(hire_upg) and not Game.is_maxed(hire_upg):
				var h_cost: int = Game.cost_of(hire_upg)
				var h_btn := _action_button("Hire Goat ($%s)" % UiStyle.format_number(h_cost), func() -> void:
					if Game.buy(hire_upg):
						Sfx.play("buy")
						open("herd"))
				h_btn.disabled = Game.cud < h_cost
				e_row.add_child(h_btn)
			else:
				e_row.add_child(UiStyle.make_label("Unlock in Tech Tree", 12, UiStyle.TEXT_MUTED, false))
			empty_card.add_child(e_row)
			target_col.add_child(empty_card)
			continue

		var goat: Goat = herd[idx]
		var target_goat: Goat = goat

		var card := PanelContainer.new()
		var c_style := UiStyle.flat(Color(0.98, 0.94, 0.85, 0.90), 8)
		c_style.border_color = Color(0.46, 0.34, 0.22, 0.55)
		c_style.set_border_width_all(1)
		c_style.border_width_bottom = 2
		c_style.set_content_margin_all(8.0)
		card.add_theme_stylebox_override("panel", c_style)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		# 1. Live Coat Portrait
		var portrait := GoatCoats.make_coat_preview_control(goat.coat, goat.hat_id, Vector2(68.0, 52.0))
		row.add_child(portrait)

		# 2. Simplified Name + 1-line Breed/Hat Info
		var who := VBoxContainer.new()
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.alignment = BoxContainer.ALIGNMENT_CENTER
		who.add_theme_constant_override("separation", 2)

		var name_row := HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 6)
		var name_edit := LineEdit.new()
		name_edit.text = goat.goat_name
		name_edit.placeholder_text = "Name..."
		name_edit.custom_minimum_size = Vector2(120.0, 26.0)
		name_edit.max_length = 16
		name_edit.add_theme_font_override("font", UiStyle.BOLD_FONT)
		name_edit.add_theme_font_size_override("font_size", 14)
		name_edit.add_theme_color_override("font_color", UiStyle.TEXT_DARK)
		var edit_box := UiStyle.flat(Color(1.0, 0.99, 0.94), 6)
		edit_box.border_color = Color(0.55, 0.44, 0.32, 0.65)
		edit_box.set_border_width_all(1)
		edit_box.content_margin_left = 7.0
		edit_box.content_margin_right = 7.0
		name_edit.add_theme_stylebox_override("normal", edit_box)
		name_edit.text_changed.connect(func(new_txt: String) -> void:
			var cleaned: String = new_txt.strip_edges()
			if cleaned != "" and is_instance_valid(target_goat):
				target_goat.goat_name = cleaned)
		name_row.add_child(name_edit)

		var evo_badge := UiStyle.make_label("Lv.%d" % (goat.evo_tier + 1), 12, UiStyle.COST_OK if goat.evo_tier > 0 else UiStyle.TEXT_MUTED, true)
		name_row.add_child(evo_badge)
		who.add_child(name_row)

		var hat: Dictionary = Hats.find(goat.hat_id)
		var sub_line: String = goat.breed_name()
		if not hat.is_empty():
			sub_line += "  ·  %s" % str(hat["name"])
		who.add_child(UiStyle.make_label(sub_line, 11, UiStyle.COST_OK if not hat.is_empty() else UiStyle.TEXT_MUTED, not hat.is_empty()))
		row.add_child(who)

		# 3. Visual Stomach Fill Icon
		var st_icon := UiStyle.StomachIcon.new(Vector2(30.0, 30.0))
		st_icon.fill_ratio = clampf(goat.belly / maxf(1.0, goat.my_belly_size()), 0.0, 1.0)
		row.add_child(st_icon)

		# 4. Compact Action Buttons (Progressive disclosure: show Evolve once relevant)
		var actions := HBoxContainer.new()
		actions.alignment = BoxContainer.ALIGNMENT_END
		actions.add_theme_constant_override("separation", 5)
		var show_evolve: bool = (goat.evo_tier < Goat.EVO_TIERS.size() - 1) and (herd.size() >= 2 or goat.evo_tier > 0 or Game.cud >= 90.0)
		if show_evolve:
			var upg_cost: int = int(roundf(120.0 * pow(3.2, goat.evo_tier)))
			var upg_btn := _action_button("Evolve $%s" % UiStyle.format_number(upg_cost), func() -> void:
				if Game.cud >= upg_cost and is_instance_valid(target_goat) and target_goat.evo_tier < Goat.EVO_TIERS.size() - 1:
					Game.cud -= upg_cost
					target_goat.evo_tier += 1
					target_goat.pet()
					Sfx.play("fanfare", -6.0, 0.08)
					open("herd"))
			upg_btn.disabled = Game.cud < upg_cost
			actions.add_child(upg_btn)
		actions.add_child(_plain_button("Hat" if hat.is_empty() else "Swap Hat", func() -> void:
			if Game.hats_owned.is_empty():
				_herd_subtab = "hats"
				open("herd")
			else:
				_cycle_goat_hat(target_goat)))
		row.add_child(actions)

		target_col.add_child(card)


func _find_goat_wearing_hat(hat_id: String) -> Goat:
	if hat_id == "" or ui == null or ui.main == null:
		return null
	for g: Goat in ui.main.herd:
		if is_instance_valid(g) and g.hat_id == hat_id:
			return g
	return null


func _assign_hat_to_single_goat(hat_id: String, preferred_goat: Goat = null) -> void:
	if ui == null or ui.main == null:
		return
	# Ensure 1 owned hat is only ever worn by 1 goat at a time!
	for g: Goat in ui.main.herd:
		if is_instance_valid(g) and g.hat_id == hat_id:
			g.set_hat("")
	var target: Goat = preferred_goat
	if target == null or not is_instance_valid(target):
		for g: Goat in ui.main.herd:
			if is_instance_valid(g) and g.hat_id == "":
				target = g
				break
	if (target == null or not is_instance_valid(target)) and is_instance_valid(ui.player):
		target = ui.player
	if target != null and is_instance_valid(target):
		target.set_hat(hat_id)
		if target.is_player:
			Game.hat_equipped = hat_id
	if is_instance_valid(ui.player):
		Game.hat_equipped = ui.player.hat_id
	ui.main._write_save()


func _fill_goat_hats(body: VBoxContainer) -> void:
	var pages: Dictionary = _make_two_page_spread(body, 8)
	var left_grid := GridContainer.new()
	left_grid.columns = 2
	left_grid.add_theme_constant_override("h_separation", 10)
	left_grid.add_theme_constant_override("v_separation", 10)
	(pages["left"] as VBoxContainer).add_child(left_grid)

	var right_grid := GridContainer.new()
	right_grid.columns = 2
	right_grid.add_theme_constant_override("h_separation", 10)
	right_grid.add_theme_constant_override("v_separation", 10)
	(pages["right"] as VBoxContainer).add_child(right_grid)

	var half_count: int = int(ceil(float(Hats.ALL.size()) * 0.5))
	for h_idx in Hats.ALL.size():
		var hat: Dictionary = Hats.ALL[h_idx]
		var card := PanelContainer.new()
		var card_style := UiStyle.flat(Color(0.99, 0.96, 0.89), 8)
		card_style.border_color = Color(0.50, 0.38, 0.25, 0.45)
		card_style.set_border_width_all(1)
		card_style.set_content_margin_all(8.0)
		card.add_theme_stylebox_override("panel", card_style)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

		var rows := VBoxContainer.new()
		rows.add_theme_constant_override("separation", 4)
		card.add_child(rows)

		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 8)
		var preview := TextureRect.new()
		var atlas := AtlasTexture.new()
		atlas.atlas = hat["texture"]
		atlas.region = Rect2(146.0, 0.0, 72.0, 54.0)
		preview.texture = atlas
		preview.custom_minimum_size = Vector2(54.0, 40.0)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		top_r.add_child(preview)

		var title_col := VBoxContainer.new()
		title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_col.add_child(UiStyle.make_label(hat["name"], 13, UiStyle.TEXT_DARK, true))
		var perk_lbl := UiStyle.make_label(str(hat.get("perk", "")), 11, UiStyle.COST_OK, true)
		perk_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_col.add_child(perk_lbl)
		top_r.add_child(title_col)
		rows.add_child(top_r)

		var id: String = hat["id"]
		var wearer: Goat = _find_goat_wearing_hat(id)
		var button := Button.new()
		if wearer != null:
			button.text = "On %s (Remove)" % wearer.goat_name
			UiStyle.style_button(button, Color(1.0, 1.0, 1.0), UiStyle.TEXT_DARK, 12)
			button.pressed.connect(func() -> void:
				wearer.set_hat("")
				if wearer.is_player:
					Game.hat_equipped = ""
				if ui != null and ui.main != null:
					ui.main._write_save()
				open("herd"))
		elif Game.hats_owned.has(id):
			button.text = "Put on 1 Goat"
			UiStyle.style_button(button, Color(1.0, 0.99, 0.96), UiStyle.TEXT_DARK, 12)
			button.pressed.connect(func() -> void:
				_assign_hat_to_single_goat(id)
				open("herd"))
		else:
			button.text = "Buy · $%s" % UiStyle.format_number(float(hat["price"]))
			UiStyle.style_button(button, UiStyle.ACTION_GREEN, UiStyle.TEXT_LIGHT, 12)
			button.disabled = Game.cud < float(hat["price"])
			button.pressed.connect(func() -> void:
				if Game.buy_hat(id):
					Sfx.play("buy", -8.0, 0.0)
					_assign_hat_to_single_goat(id)
					open("herd"))
		rows.add_child(button)

		if h_idx < half_count:
			left_grid.add_child(card)
		else:
			right_grid.add_child(card)


func _apply_hat_to_herd() -> void:
	if Game.hat_equipped != "":
		_assign_hat_to_single_goat(Game.hat_equipped, ui.player if ui != null else null)


func _fill_goat_breeds_and_evo(body: VBoxContainer) -> void:
	var pages: Dictionary = _make_two_page_spread(body, 8)
	var left_page: VBoxContainer = pages["left"]
	var right_page: VBoxContainer = pages["right"]

	var max_tier_seen: int = 0
	var active_coats: Array = []
	if ui != null and ui.main != null:
		for g: Goat in ui.main.herd:
			if is_instance_valid(g):
				max_tier_seen = maxi(max_tier_seen, g.evo_tier)
				if not active_coats.has(g.coat):
					active_coats.append(g.coat)

	left_page.add_child(UiStyle.make_label("Evolution Tiers", 14, UiStyle.TEXT_DARK, true))
	var tier_limit: int = mini(Goat.EVO_TIERS.size(), max_tier_seen + 2)
	for t_idx in tier_limit:
		var t_data: Dictionary = Goat.EVO_TIERS[t_idx]
		var reached: bool = (t_idx <= max_tier_seen)
		var t_title := UiStyle.make_label("Lv.%d %s%s" % [t_idx + 1, str(t_data["name"]), "" if reached else " (Next)"], 13, UiStyle.COST_OK if reached and t_idx > 0 else UiStyle.TEXT_DARK, true)
		var t_desc := UiStyle.make_label("Eat %.1fx · Belly %.1fx · Value %.1fx" % [float(t_data["eat_mult"]), float(t_data["belly_mult"]), float(t_data["cud_mult"])], 11, UiStyle.TEXT_MUTED, false)
		left_page.add_child(_row([t_title, t_desc], [190.0, 0.0]))
	if tier_limit < Goat.EVO_TIERS.size():
		left_page.add_child(UiStyle.make_label("+%d higher evolution tiers unlock as your goats evolve." % (Goat.EVO_TIERS.size() - tier_limit), 11, UiStyle.TEXT_MUTED, false))

	var reroll_btn := _plain_button("Roll Fresh Herd Coats", func() -> void:
		Game._roll_new_coat_seed()
		if ui != null and ui.main != null:
			for idx in ui.main.herd.size():
				var g: Goat = ui.main.herd[idx]
				if is_instance_valid(g) and idx < Game.run_coat_order.size():
					g.set_coat(str(Game.run_coat_order[idx]))
		Sfx.play("place", -10.0, 0.08)
		open("herd"))
	left_page.add_child(reroll_btn)

	right_page.add_child(UiStyle.make_label("Herd Breeds (%d / %d in Herd)" % [active_coats.size(), GoatCoats.COAT_IDS.size()], 14, UiStyle.TEXT_DARK, true))
	var breed_grid := GridContainer.new()
	breed_grid.columns = 2
	breed_grid.add_theme_constant_override("h_separation", 8)
	breed_grid.add_theme_constant_override("v_separation", 6)
	right_page.add_child(breed_grid)
	for cid: String in GoatCoats.COAT_IDS:
		var b_info: Dictionary = HerdData.BREEDS.get(cid, {})
		var in_herd: bool = active_coats.has(cid)
		var item_box := HBoxContainer.new()
		item_box.add_theme_constant_override("separation", 6)
		item_box.custom_minimum_size = Vector2(260.0, 40.0)
		var b_prev := GoatCoats.make_coat_preview_control(cid, "", Vector2(48.0, 36.0))
		b_prev.modulate = Color.WHITE if in_herd else Color(0.75, 0.72, 0.66, 0.72)
		item_box.add_child(b_prev)
		var txt_col := VBoxContainer.new()
		txt_col.add_child(UiStyle.make_label(str(b_info.get("name", cid)) + (" ★" if in_herd else ""), 12, UiStyle.COST_OK if in_herd else UiStyle.TEXT_DARK, true))
		txt_col.add_child(UiStyle.make_label(str(b_info.get("coat_desc", "")), 10, UiStyle.TEXT_MUTED, false))
		item_box.add_child(txt_col)
		breed_grid.add_child(item_box)


func _cycle_goat_hat(goat: Goat) -> void:
	if goat == null or Game.hats_owned.is_empty():
		return
	var choices: Array = [""] + Game.hats_owned
	var idx: int = choices.find(goat.hat_id)
	var next_hat: String = str(choices[(idx + 1) % choices.size()])
	if next_hat == "":
		goat.set_hat("")
		if goat.is_player:
			Game.hat_equipped = ""
		if ui != null and ui.main != null:
			ui.main._write_save()
	else:
		_assign_hat_to_single_goat(next_hat, goat)
	Sfx.play("place", -10.0, 0.05)
	open("herd")


# --- Tab [3]: Buildings (Mill & Troughs, Tools & Contraptions) ------------------------

func open_workbench() -> void:
	_gadgets_subtab = "hand"
	open("gadgets")


func _open_gadgets() -> void:
	if _gadgets_subtab == "contraptions":
		_gadgets_subtab = "hand"
	var top_slot: Array = []
	var body: VBoxContainer = _make_journal_book(
		"Buildings & Workbench  ·  Place climbable buildings, upgrade your Waterwheel hydro-power, and hone tools.",
		true,
		false,
		top_slot
	)
	var sub_bar := _subtab_bar(
		[
			["mill", "Mill & Troughs"],
			["hand", "Tools & Contraptions"],
		],
		_gadgets_subtab,
		func(sid: String) -> void:
			_gadgets_subtab = sid
			open("gadgets")
	)
	(top_slot[0] as Control).add_child(sub_bar)

	if _gadgets_subtab == "mill":
		_fill_mill_machinery(body)
		return

	var pages: Dictionary = _make_two_page_spread(body, 8)
	var left_page: VBoxContainer = pages["left"]
	var right_page: VBoxContainer = pages["right"]

	# Left Page: Barn Hand Tools (show locked tools greyed-out until prerequisite owned)
	left_page.add_child(UiStyle.make_label("Barn Hand Tools  ·  Hold Left-Click in 3D to use", 14, UiStyle.TEXT_DARK, true))
	var tool_ids: Array = ["sickle", "vacuum", "espresso"]
	for gid: String in tool_ids:
		var gdata: Dictionary = Game.GADGET_DATA[gid]
		var owned: bool = Game.has_gadget(gid)
		var unlocked_tool: bool = owned or gid != "espresso" or Game.has_gadget("vacuum") or Game.cud >= 150.0 or Game.highest_field >= 1
		var equipped: bool = (Game.equipped_gadget == gid)
		var cost: int = int(gdata.get("price", gdata.get("cost", 0)))
		var lv: int = Game.gadget_level(gid)
		var max_lv: int = Game.gadget_max_level(gid)
		var tier_name: String = Game.gadget_tier_title(gid)
		var upg_cost: int = Game.gadget_upgrade_cost(gid)
		var is_max_lv: bool = (lv >= max_lv)

		var info := VBoxContainer.new()
		info.add_theme_constant_override("separation", 2)
		var status_tag: String = ("  ·  Lv.%d/%d (%s)%s" % [lv, max_lv, tier_name, " [EQUIPPED]" if equipped else ""]) if owned else ("  ·  Locked (Requires Leaf Blower Vacuum)" if not unlocked_tool else "  ·  Unbuilt")
		var name_col: Color = UiStyle.COST_OK if equipped else (UiStyle.TEXT_DARK if unlocked_tool else UiStyle.TEXT_MUTED)
		info.add_child(UiStyle.make_label("%s%s" % [gdata["name"], status_tag], 13, name_col, true))
		var stat_summary: String = str(gdata["desc"])
		if gid == "sickle" and owned:
			stat_summary = "Swath %dpx · Swing %.2fs · Yield %.2fx%s" % [
				int(Game.sickle_radius()),
				Game.sickle_cooldown(),
				Game.sickle_value_mult(),
				" · Cuts Weeds" if Game.sickle_cuts_weeds() else " · Lv.2 cuts weeds",
			]
		var d_lbl := UiStyle.make_label(stat_summary, 11, UiStyle.TEXT_MUTED, false)
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.add_child(d_lbl)

		var btn_box := HBoxContainer.new()
		btn_box.alignment = BoxContainer.ALIGNMENT_END
		btn_box.add_theme_constant_override("separation", 4)
		if owned:
			if not equipped:
				btn_box.add_child(_plain_button("Equip [%s]" % str(gdata.get("key", "1")), func() -> void:
					Game.equipped_gadget = gid
					Sfx.play("place", -10.0, 0.08)
					open("gadgets")))
			var upg_btn := _action_button("MAX" if is_max_lv else ("Lv+ $%s" % UiStyle.format_number(upg_cost)), func() -> void:
				if Game.upgrade_gadget(gid):
					Sfx.play("buy")
					open("gadgets"))
			upg_btn.disabled = is_max_lv or not Game.can_upgrade_gadget(gid)
			btn_box.add_child(upg_btn)
		elif not unlocked_tool:
			var lock_btn := Button.new()
			lock_btn.text = "Locked"
			UiStyle.style_button(lock_btn, Color(0.76, 0.73, 0.68), UiStyle.TEXT_MUTED, 13)
			lock_btn.disabled = true
			btn_box.add_child(lock_btn)
		else:
			var buy_btn := _action_button("Buy $%s" % UiStyle.format_number(cost), func() -> void:
				if Game.buy_gadget(gid):
					Sfx.play("buy")
					open("gadgets"))
			buy_btn.disabled = Game.cud < cost
			btn_box.add_child(buy_btn)
		var g_row := _row([info, btn_box], [0.0, 175.0])
		if not unlocked_tool:
			g_row.modulate = Color(0.76, 0.75, 0.72, 0.86)
		left_page.add_child(g_row)

	# Right Page: Pasture Contraptions (Trampoline & Scratching Post side-by-side in one place!)
	right_page.add_child(UiStyle.make_label("Pasture Contraptions  ·  Place in 3D", 14, UiStyle.TEXT_DARK, true))

	var t_cost: int = Game.trampoline_cost()
	var t_info := VBoxContainer.new()
	t_info.add_theme_constant_override("separation", 2)
	t_info.add_child(UiStyle.make_label("Goat Trampoline  ·  Owned: %d" % Game.trampolines_owned, 13, UiStyle.COST_OK if Game.trampolines_owned > 0 else UiStyle.TEXT_DARK, true))
	var t_desc := UiStyle.make_label("Launches goats in a high 3D arc straight to the nearest trough standing apron.", 11, UiStyle.TEXT_MUTED, false)
	t_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t_info.add_child(t_desc)
	var t_btns := HBoxContainer.new()
	t_btns.alignment = BoxContainer.ALIGNMENT_END
	t_btns.add_theme_constant_override("separation", 4)
	if Game.trampolines_owned > 0:
		t_btns.add_child(_plain_button("Place", func() -> void:
			_start_placing_yard_station("trampoline")))
	var t_btn := _action_button("Buy $%s" % UiStyle.format_number(t_cost), func() -> void:
		if Game.buy_trampoline():
			Sfx.play("buy")
			_start_placing_yard_station("trampoline"))
	t_btn.disabled = Game.cud < t_cost
	t_btns.add_child(t_btn)
	right_page.add_child(_row([t_info, t_btns], [0.0, 170.0]))

	var s_cost: int = Game.scratch_post_cost()
	var s_info := VBoxContainer.new()
	s_info.add_theme_constant_override("separation", 2)
	s_info.add_child(UiStyle.make_label("Auto-Petter Scratching Post  ·  Owned: %d" % Game.scratch_posts_owned, 13, UiStyle.COST_OK if Game.scratch_posts_owned > 0 else UiStyle.TEXT_DARK, true))
	var s_desc := UiStyle.make_label("Spinning brush post that auto-pets and 2x boosts nearby goats.", 11, UiStyle.TEXT_MUTED, false)
	s_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	s_info.add_child(s_desc)
	var s_btns := HBoxContainer.new()
	s_btns.alignment = BoxContainer.ALIGNMENT_END
	s_btns.add_theme_constant_override("separation", 4)
	if Game.scratch_posts_owned > 0:
		s_btns.add_child(_plain_button("Place", func() -> void:
			_start_placing_yard_station("scratch_post")))
	var s_btn := _action_button("Buy $%s" % UiStyle.format_number(s_cost), func() -> void:
		if Game.buy_scratch_post():
			Sfx.play("buy")
			_start_placing_yard_station("scratch_post"))
	s_btn.disabled = Game.cud < s_cost
	s_btns.add_child(s_btn)
	right_page.add_child(_row([s_info, s_btns], [0.0, 170.0]))


func _start_placing_yard_station(station_id: String) -> void:
	close()
	if ui != null and ui.main != null and ui.main.get("world_3d") != null:
		ui.main.world_3d.start_placing_machine(station_id)


func _fill_mill_machinery(body: VBoxContainer) -> void:
	var pages: Dictionary = _make_two_page_spread(body, 6)
	var left_page: VBoxContainer = pages["left"]
	var right_page: VBoxContainer = pages["right"]

	# LEFT PAGE: Compact Pipeline Blueprint Bar, Waterfall & Waterwheel Hydro-Power Card, Sunken Silver Trough & Trough Upgrades
	var bp_card := PanelContainer.new()
	var bp_style := UiStyle.flat(Color(0.08, 0.24, 0.45, 0.96), 8)
	bp_style.border_color = Color(0.55, 0.85, 1.0, 0.85)
	bp_style.set_border_width_all(1)
	bp_style.set_content_margin_all(8.0)
	bp_card.add_theme_stylebox_override("panel", bp_style)
	var bp_col := VBoxContainer.new()
	bp_col.add_theme_constant_override("separation", 4)
	bp_card.add_child(bp_col)
	var chain_str: String = "Manual: Trough -> Pack Table -> Pickup"
	if Game.yard_machine_level("scrubber") > 0:
		chain_str = "Hopper -> Scrubber -> [Liquid: Still -> Bottler] + [Solid: Baler] -> Sealer -> Dock"
	elif Game.yard_machine_level("hopper") > 0:
		chain_str = "Troughs -> Silo Hopper -> Bottler -> Dock -> Truck"
	elif Game.yard_machine_level("bottler") > 0:
		chain_str = "Trough -> Bottler T%d -> %s -> Pickup" % [Game.yard_machine_level("bottler"), "Dock" if Game.yard_machine_level("dock") > 0 else "Carry to Truck"]
	var bp_top := HBoxContainer.new()
	bp_top.add_theme_constant_override("separation", 6)
	var chain_lbl := UiStyle.make_label("Flow: " + chain_str, 11, Color(0.95, 0.99, 1.0), true)
	chain_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chain_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bp_top.add_child(chain_lbl)
	bp_col.add_child(bp_top)
	var bp_btns := HBoxContainer.new()
	bp_btns.add_theme_constant_override("separation", 6)
	bp_btns.add_child(UiStyle.make_label("Tech Points: %.0f TP  ·  Bio-Gas: %d%%  ·  Conveyors: %d ($%d)" % [Game.tech_points, int(roundf(Game.biogas_fuel)), Game.get_field_conveyors().size(), Game.conveyor_cost()], 11, Color(1.0, 0.90, 0.58), true))
	var bp_sp := Control.new()
	bp_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bp_btns.add_child(bp_sp)
	bp_btns.add_child(_action_button("Place Conveyor [%s]" % Settings.key_name("place_conveyor"), func() -> void:
		_start_placing_yard_station("conveyor")))
	bp_btns.add_child(_plain_button("Reset Yard", func() -> void:
		if ui != null and ui.main != null:
			Game.reset_machine_positions_for_field()
			if ui.main.get("world_3d") != null:
				ui.main.world_3d._layout_world_3d()
		Sfx.play("place", -9.0, 0.05)
		open("gadgets")))
	bp_col.add_child(bp_btns)
	left_page.add_child(bp_card)

	# Waterfall & Hydro Waterwheel Powerhouse Card
	var ww_lv: int = Game.waterwheel_level
	var ww_tier: Dictionary = Game.waterwheel_tier_info(maxi(1, ww_lv))
	var sup_kw: int = int(roundf(Game.total_power_supply()))
	var dem_kw: int = int(roundf(Game.mill_power_demand()))
	var eff_pct: int = int(roundf(Game.mill_power_efficiency() * 100.0))
	var ww_card := PanelContainer.new()
	var ww_style := UiStyle.flat(Color(0.89, 0.96, 0.97, 0.94), 8)
	ww_style.border_color = Color(0.22, 0.54, 0.66, 0.80) if sup_kw >= dem_kw else Color(0.82, 0.45, 0.18, 0.90)
	ww_style.set_border_width_all(2)
	ww_style.set_content_margin_all(7.0)
	ww_card.add_theme_stylebox_override("panel", ww_style)
	var ww_vbox := VBoxContainer.new()
	ww_vbox.add_theme_constant_override("separation", 3)
	ww_card.add_child(ww_vbox)
	var ww_hdr := HBoxContainer.new()
	ww_hdr.add_theme_constant_override("separation", 6)
	var ww_name_str: String = "Unbuilt" if ww_lv == 0 else str(ww_tier["name"])
	var ww_title := UiStyle.make_label("Hydro Waterwheel (Lv.%d/%d: %s)" % [ww_lv, Game.waterwheel_max_level(), ww_name_str], 12, Color(0.10, 0.34, 0.44), true)
	ww_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ww_hdr.add_child(ww_title)
	var kw_col: Color = UiStyle.COST_OK if sup_kw >= dem_kw else Color(0.84, 0.36, 0.14)
	ww_hdr.add_child(UiStyle.make_label("%d / %d kW (%d%% Speed)" % [sup_kw, dem_kw, eff_pct], 11, kw_col, true))
	ww_vbox.add_child(ww_hdr)
	var ww_bot := HBoxContainer.new()
	ww_bot.add_theme_constant_override("separation", 6)
	var ww_desc := UiStyle.make_label(str(ww_tier["desc"]), 10, UiStyle.TEXT_MUTED, false)
	ww_desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ww_desc.clip_text = true
	ww_bot.add_child(ww_desc)
	if ww_lv > 0:
		ww_bot.add_child(_plain_button("Move", func() -> void:
			_start_placing_yard_station("waterwheel")))
	var ww_is_max: bool = (ww_lv >= Game.waterwheel_max_level())
	var ww_cost: int = Game.waterwheel_upgrade_cost()
	var ww_tp_need: int = int(Game.machine_tp_cost("waterwheel"))
	var ww_btn_txt: String = "MAX" if ww_is_max else (("Build (%d TP + $%s)" % [ww_tp_need, UiStyle.format_number(ww_cost)]) if ww_lv == 0 else ("Lv+ (%d kW) $%s" % [int(Game.waterwheel_tier_info(ww_lv + 1).get("supply_kw", 0)), UiStyle.format_number(ww_cost)]))
	var ww_btn := _action_button(ww_btn_txt, func() -> void:
		if Game.upgrade_waterwheel():
			Sfx.play("buy")
			if ui != null and ui.main != null:
				ui.main._write_save()
			open("gadgets"))
	ww_btn.disabled = ww_is_max or not Game.can_upgrade_waterwheel()
	ww_bot.add_child(ww_btn)
	ww_vbox.add_child(ww_bot)
	left_page.add_child(ww_card)

	# Sunken In-Ground Galvanized Silver Feed Trough Card
	var tr_card := PanelContainer.new()
	var tr_style := UiStyle.flat(Color(0.98, 0.94, 0.85, 0.90), 8)
	tr_style.border_color = Color(0.46, 0.34, 0.22, 0.55)
	tr_style.set_border_width_all(1)
	tr_style.set_content_margin_all(7.0)
	tr_card.add_theme_stylebox_override("panel", tr_style)
	var tr_vbox := VBoxContainer.new()
	tr_vbox.add_theme_constant_override("separation", 3)
	tr_card.add_child(tr_vbox)
	var tr_hdr := HBoxContainer.new()
	tr_hdr.add_theme_constant_override("separation", 6)
	var tr_title := UiStyle.make_label("Sunken Silver Trough & Standing Apron (Owned: %d)" % int(Game.stat("troughs")), 12, UiStyle.COST_OK, true)
	tr_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tr_hdr.add_child(tr_title)
	tr_hdr.add_child(_plain_button("Move Trough", func() -> void:
		_start_placing_yard_station("trough_0")))
	tr_vbox.add_child(tr_hdr)
	var tr_desc := UiStyle.make_label("Set flush into the ground with an open fence gap and cobblestone standing platform for downward blarfing.", 10, UiStyle.TEXT_MUTED, false)
	tr_vbox.add_child(tr_desc)
	left_page.add_child(tr_card)

	left_page.add_child(UiStyle.make_label("Trough & Intake Upgrades", 13, UiStyle.TEXT_DARK, true))
	for upgrade: UpgradeData in Upgrades.ALL:
		if upgrade.branch != "Troughs":
			continue
		var lv: int = Game.level_of(upgrade.id)
		var maxed: bool = Game.is_maxed(upgrade)
		if maxed:
			continue
		var unlocked_u: bool = Game.is_unlocked(upgrade)
		var cost: int = Game.cost_of(upgrade)
		var info := VBoxContainer.new()
		if unlocked_u:
			info.add_child(UiStyle.make_label("%s (Lv %d/%d)" % [upgrade.display_name, lv, upgrade.max_level], 12, UiStyle.TEXT_DARK, true))
			info.add_child(UiStyle.make_label(UiStyle.preview_text(upgrade), 11, UiStyle.TEXT_MUTED, false))
			var target_u: UpgradeData = upgrade
			var btn := _action_button("Upgrade $%s" % UiStyle.format_number(cost), func() -> void:
				if Game.buy(target_u):
					Sfx.play("buy")
					open("gadgets"))
			btn.disabled = Game.cud < cost
			left_page.add_child(_row([info, btn], [0.0, 128.0]))
		else:
			info.add_child(UiStyle.make_label("%s  ·  [Locked]" % upgrade.display_name, 12, UiStyle.TEXT_MUTED, true))
			info.add_child(UiStyle.make_label("Research prerequisites in Tech Tree", 11, Color(0.45, 0.42, 0.38, 0.85), false))
			var lock_u_btn := Button.new()
			lock_u_btn.text = "Locked (Tech Tree)"
			UiStyle.style_button(lock_u_btn, Color(0.76, 0.73, 0.68), UiStyle.TEXT_MUTED, 11)
			lock_u_btn.disabled = true
			var u_row := _row([info, lock_u_btn], [0.0, 128.0])
			u_row.modulate = Color(0.78, 0.77, 0.74, 0.88)
			left_page.add_child(u_row)

	# RIGHT PAGE: Yard Processing Buildings (Blueprint Research with TP + Build/Upgrade with $)
	right_page.add_child(UiStyle.make_label("Factory Blueprints & Yard Machines (TP: %.0f  |  Cash: $%s)" % [Game.tech_points, UiStyle.format_number(Game.cud)], 14, UiStyle.TEXT_DARK, true))

	for mdef: Dictionary in Game.YARD_MACHINE_DEFS:
		var mid: String = str(mdef["id"])
		var m_lv: int = Game.yard_machine_level(mid)
		var tech_ok: bool = Game.is_yard_tech_unlocked(mid) or m_lv > 0
		var m_max: int = int(mdef["max_level"])
		var m_cost: int = Game.yard_machine_cost(mid)
		var tp_cost: int = int(ceilf(Game.machine_tp_cost(mid)))
		var is_max: bool = (m_lv >= m_max)
		var stream_tag: String = str(mdef.get("stream", "")).to_upper()
		var kw_info: String = ("+%d kW" % int(mdef.get("kw_supply", 40))) if mid == "gen" else ("%d kW" % int(roundf(float(mdef.get("kw_base", 0)) + float(mdef.get("kw_per_level", 0)) * float(maxi(0, m_lv)))))

		var m_card := PanelContainer.new()
		var mc_style := UiStyle.flat(Color(0.98, 0.94, 0.85, 0.90) if tech_ok else Color(0.86, 0.84, 0.79, 0.84), 8)
		mc_style.border_color = Color(0.46, 0.34, 0.22, 0.55) if tech_ok else Color(0.46, 0.43, 0.39, 0.55)
		mc_style.set_border_width_all(1)
		mc_style.set_content_margin_all(6.0)
		m_card.add_theme_stylebox_override("panel", mc_style)

		var m_vbox := VBoxContainer.new()
		m_vbox.add_theme_constant_override("separation", 3)
		m_card.add_child(m_vbox)

		var top_r := HBoxContainer.new()
		top_r.add_theme_constant_override("separation", 6)
		var req_txt: String = Game.yard_tech_requirement_text(mid)
		var status_str: String = ("[%s]" % req_txt) if not tech_ok else ("(Ready to Build)" if m_lv == 0 else ("(Lv %d/%d)" % [m_lv, m_max]))
		var title_col: Color = UiStyle.TEXT_MUTED if not tech_ok else (UiStyle.COST_OK if m_lv > 0 else UiStyle.TEXT_DARK)
		var title_lbl := UiStyle.make_label("[%s | %s] %s  ·  %s" % [stream_tag, kw_info, str(mdef["name"]), status_str], 11, title_col, true)
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_r.add_child(title_lbl)
		m_vbox.add_child(top_r)

		var bot_r := HBoxContainer.new()
		bot_r.add_theme_constant_override("separation", 6)
		var desc_col: Color = UiStyle.TEXT_MUTED if tech_ok else Color(0.45, 0.42, 0.38, 0.85)
		var d_lbl := UiStyle.make_label(str(mdef["desc"]), 10, desc_col, false)
		d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d_lbl.clip_text = true
		bot_r.add_child(d_lbl)
		if not tech_ok:
			var res_btn := _action_button("Research (%d TP)" % tp_cost, func() -> void:
				if Game.research_blueprint(mid):
					Sfx.play("unlock")
					if ui != null and ui.main != null:
						ui.main._write_save()
					open("gadgets"))
			res_btn.disabled = not Game.can_research_blueprint(mid)
			bot_r.add_child(res_btn)
		else:
			if m_lv > 0:
				bot_r.add_child(_plain_button("Move", func() -> void:
					_start_placing_yard_station(mid)))
			var buy_lbl: String = "MAX" if is_max else (("Build $%s" % UiStyle.format_number(m_cost)) if m_lv == 0 else ("Lv+ $%s" % UiStyle.format_number(m_cost)))
			var was_unbuilt: bool = (m_lv == 0)
			var buy_btn := _action_button(buy_lbl, func() -> void:
				if Game.buy_yard_machine(mid):
					Sfx.play("buy")
					if was_unbuilt:
						_start_placing_yard_station(mid)
					else:
						open("gadgets"))
			buy_btn.disabled = is_max or (Game.cud < m_cost)
			bot_r.add_child(buy_btn)
		m_vbox.add_child(bot_r)
		right_page.add_child(m_card)


# --- Tab [4]: Pastures (Unified Two-Page Spread: Pastures Left, Star Perks Right) ----

func _open_fields() -> void:
	var earned_stars: int = Game.total_stars()
	var max_stars: int = Fields.ALL.size() * 3
	var body: VBoxContainer = _make_journal_book(
		"Pastures & Star Perks (%d / %d ★)  ·  ★1 Clear 100%%  ·  ★2 Beat Par  ·  ★3 Beat 60%% Par." % [earned_stars, max_stars],
		true,
		false
	)

	var pages: Dictionary = _make_two_page_spread(body, 8)
	var left_page: VBoxContainer = pages["left"]
	var right_page: VBoxContainer = pages["right"]

	# LEFT PAGE: Unlocked Pastures + Single Next Pasture (Progressive Disclosure!)
	left_page.add_child(UiStyle.make_label("Pasture Map & Travel", 14, UiStyle.TEXT_DARK, true))
	var pasture_limit: int = mini(Fields.ALL.size(), Game.highest_field + 2)
	for index in pasture_limit:
		var data: FieldData = Fields.ALL[index]
		if index > Game.highest_field:
			var prev_name: String = Fields.ALL[Game.highest_field].field_name
			left_page.add_child(_row([
				UiStyle.make_label("Next: ???", 13, UiStyle.TEXT_MUTED, true),
				UiStyle.make_label("Clear 100%% of %s to unlock" % prev_name, 11, UiStyle.TEXT_MUTED, false)
			], [110.0, 0.0]))
			continue
		var info := VBoxContainer.new()
		info.add_child(UiStyle.make_label(data.field_name + (" (Current)" if index == Game.field_index else ""), 13, UiStyle.COST_OK if index == Game.field_index else UiStyle.TEXT_DARK, true))
		info.add_child(UiStyle.make_label("Par %d min  ·  Best %s" % [int(data.par_minutes), UiStyle.format_time(Game.field_time(index))], 11, UiStyle.TEXT_MUTED, false))
		var stars := StarsView.new()
		stars.star_size = 15.0
		stars.earned = Game.best_stars(index)
		var buttons := HBoxContainer.new()
		buttons.add_theme_constant_override("separation", 4)
		if index != Game.field_index:
			var target: int = index
			buttons.add_child(_action_button("Go", func() -> void:
				close()
				ui.emit_travel(target)))
		var replant_index: int = index
		buttons.add_child(_plain_button("Replant", func() -> void:
			close()
			ui.emit_replant(replant_index)))
		if Game.best_stars(index) > 0:
			buttons.add_child(_plain_button("Remix", func() -> void:
				close()
				ui.emit_remix(replant_index)))
		left_page.add_child(_row([info, stars, buttons], [0.0, 62.0, 184.0]))

	var hidden_pastures: int = Fields.ALL.size() - pasture_limit
	if hidden_pastures > 0:
		left_page.add_child(UiStyle.make_label("+%d more pastures beyond as you clear the valley." % hidden_pastures, 11, UiStyle.TEXT_MUTED, false))

	# RIGHT PAGE: Current Pasture Overview & Star Mastery Guide (Star Perks now live under Goals & Perks!)
	var cur_field_data: FieldData = Fields.ALL[Game.field_index]
	right_page.add_child(UiStyle.make_label("Current Pasture: %s" % cur_field_data.field_name, 15, UiStyle.TEXT_DARK, true))
	right_page.add_child(UiStyle.make_label("Par Time: %d min  ·  Best Time: %s" % [int(cur_field_data.par_minutes), UiStyle.format_time(Game.field_time(Game.field_index))], 12, UiStyle.TEXT_MUTED, false))
	var cur_stars := StarsView.new()
	cur_stars.star_size = 20.0
	cur_stars.earned = Game.best_stars(Game.field_index)
	right_page.add_child(cur_stars)

	var p_sep := Control.new()
	p_sep.custom_minimum_size = Vector2(0.0, 8.0)
	right_page.add_child(p_sep)

	right_page.add_child(UiStyle.make_label("How Stars Work (%d / %d ★)" % [earned_stars, max_stars], 14, UiStyle.TEXT_DARK, true))
	right_page.add_child(UiStyle.make_label("★  Clear 100% of the pasture grass & weeds.", 12, UiStyle.TEXT_DARK, false))
	right_page.add_child(UiStyle.make_label("★★  Clear the pasture within Par Time.", 12, UiStyle.TEXT_DARK, false))
	right_page.add_child(UiStyle.make_label("★★★  Clear within 60% of Par Time for full mastery.", 12, UiStyle.TEXT_DARK, false))
	right_page.add_child(_plain_button("View Star Mastery Perks in Goals & Perks →", func() -> void:
		_journal_tab = "goals"
		open_book("journal")))


# --- Tab [4]: Goals & Perks (Goals Left, Star Mastery Perks Right, plus Farm Stats subtab) ---

func _open_journal() -> void:
	var done_list: Array = []
	var active_list: Array = []
	for m: Dictionary in Milestones.ALL:
		if Game.is_milestone_done(m["id"]):
			done_list.append(m)
		else:
			active_list.append(m)
	# Sort active goals by closest to completion first (progressive disclosure!)
	active_list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: float = clampf(Game.counter(a["counter"]) / maxf(1.0, float(a["goal"])), 0.0, 1.0)
		var rb: float = clampf(Game.counter(b["counter"]) / maxf(1.0, float(b["goal"])), 0.0, 1.0)
		return ra > rb
	)

	var earned_stars: int = Game.total_stars()
	var max_stars: int = Fields.ALL.size() * 3
	var top_slot: Array = []
	var body: VBoxContainer = _make_journal_book(
		"Goals & Perks (%d / %d Goals  ·  %d / %d ★)" % [done_list.size(), Milestones.ALL.size(), earned_stars, max_stars],
		true,
		false,
		top_slot
	)
	var sub_bar := _subtab_bar(
		[
			["goals", "Goals & Perks"],
			["stats", "Farm Stats"],
		],
		_journal_tab,
		func(jid: String) -> void:
			_journal_tab = jid
			open("journal")
	)
	(top_slot[0] as Control).add_child(sub_bar)

	var pages: Dictionary = _make_two_page_spread(body, 8)
	var left_page: VBoxContainer = pages["left"]
	var right_page: VBoxContainer = pages["right"]

	if _journal_tab == "stats":
		left_page.add_child(UiStyle.make_label("Farm Ledger & Stats", 14, UiStyle.TEXT_DARK, true))
		var helpers: int = ui.main.helpers.size() if ui.main != null else 0
		var total_time: float = 0.0
		for key: String in Game.field_times:
			total_time += float(Game.field_times[key])
		var rows: Array = [
			["Cud per minute", UiStyle.format_number(Game.cud_per_minute())],
			["Lifetime Cud earned", UiStyle.format_number(Game.lifetime_cud)],
			["Total Blarfs", UiStyle.format_number(Game.counter("barfs"))],
			["Grass munched", UiStyle.format_number(Game.counter("grass"))],
			["Goats petted", UiStyle.format_number(Game.counter("pets"))],
			["Weeds & Apples", "%s / %s" % [UiStyle.format_number(Game.counter("weeds")), UiStyle.format_number(Game.counter("apples"))]],
			["Herd size", "%d / 6 Goats" % (helpers + 1)],
			["Pastures cleared", "%d of %d" % [int(Game.counter("fields_cleared")), Fields.ALL.size()]],
			["Star Mastery", "%d of %d ★" % [int(Game.counter("stars")), max_stars]],
			["Time on pasture / Total", "%s / %s" % [UiStyle.format_time(Game.field_time(Game.field_index)), UiStyle.format_time(total_time)]],
		]
		for entry: Array in rows:
			left_page.add_child(_row([UiStyle.make_label(entry[0], 13, UiStyle.TEXT_DARK, false), UiStyle.make_label(entry[1], 13, UiStyle.TEXT_DARK, true)], [0.0, 150.0]))
		right_page.add_child(UiStyle.make_label("Pasture Mastery Summary", 14, UiStyle.TEXT_DARK, true))
		for index in mini(Fields.ALL.size(), Game.highest_field + 1):
			var fdata: FieldData = Fields.ALL[index]
			var fstars := StarsView.new()
			fstars.star_size = 14.0
			fstars.earned = Game.best_stars(index)
			right_page.add_child(_row([UiStyle.make_label(fdata.field_name, 13, UiStyle.TEXT_DARK, false), fstars, UiStyle.make_label(UiStyle.format_time(Game.field_time(index)), 12, UiStyle.TEXT_MUTED, false)], [0.0, 58.0, 56.0]))
		return

	# LEFT PAGE: Top Next Goals (Progressive Disclosure: show top 5 active goals by default)
	left_page.add_child(UiStyle.make_label("Next Field Goals (%d Done)" % done_list.size(), 14, UiStyle.TEXT_DARK, true))
	var to_render: Array = []
	var limit_active: int = active_list.size() if _show_all_goals else mini(5, active_list.size())
	for i in limit_active:
		to_render.append(active_list[i])
	if _show_completed_goals:
		for dm: Dictionary in done_list:
			to_render.append(dm)

	for milestone: Dictionary in to_render:
		var done: bool = Game.is_milestone_done(milestone["id"])
		var goal: float = float(milestone["goal"])
		var progress: float = minf(Game.counter(milestone["counter"]), goal)

		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tile_bg: Color = Color(0.93, 0.95, 0.85, 0.90) if done else Color(0.98, 0.94, 0.85, 0.88)
		var t_style := UiStyle.flat(tile_bg, 7)
		t_style.border_color = Color(0.28, 0.44, 0.22, 0.68) if done else Color(0.45, 0.35, 0.24, 0.48)
		t_style.set_border_width_all(1)
		t_style.set_content_margin_all(6.0)
		tile.add_theme_stylebox_override("panel", t_style)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 7)
		tile.add_child(hbox)
		hbox.add_child(PencilCheckbox.new(done))

		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 2)
		hbox.add_child(col)

		var name_row := HBoxContainer.new()
		name_row.add_theme_constant_override("separation", 6)
		var name_lbl := UiStyle.make_label("%s  ·  %s" % [str(milestone["name"]), str(milestone["text"])], 12, Color(0.16, 0.28, 0.12) if done else UiStyle.TEXT_DARK, true)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.clip_text = true
		name_row.add_child(name_lbl)
		name_row.add_child(UiStyle.make_label(str(milestone["reward"]), 11, UiStyle.COST_OK, true))
		col.add_child(name_row)

		var bar_row := HBoxContainer.new()
		bar_row.add_theme_constant_override("separation", 6)
		var bar := ProgressBar.new()
		bar.max_value = maxf(1.0, goal)
		bar.value = progress
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(120.0, 7.0)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var bar_bg := UiStyle.flat(Color(0.22, 0.16, 0.10, 0.15), 4)
		bar.add_theme_stylebox_override("background", bar_bg)
		bar.add_theme_stylebox_override("fill", UiStyle.flat(Color(0.28, 0.56, 0.24) if done else Color(0.80, 0.58, 0.22), 4))
		bar_row.add_child(bar)
		var prog_txt: String = "Done" if done else "%s/%s" % [UiStyle.format_number(progress), UiStyle.format_number(goal)]
		bar_row.add_child(UiStyle.make_label(prog_txt, 10, UiStyle.COST_OK if done else UiStyle.TEXT_MUTED, true))
		col.add_child(bar_row)
		left_page.add_child(tile)

	var goal_toggles := HBoxContainer.new()
	goal_toggles.add_theme_constant_override("separation", 6)
	if active_list.size() > 5:
		var rem_g: int = active_list.size() - 5
		goal_toggles.add_child(_plain_button("Show Top 5" if _show_all_goals else ("Show +%d More Goals" % rem_g), func() -> void:
			_show_all_goals = not _show_all_goals
			open("journal")))
	if not done_list.is_empty():
		goal_toggles.add_child(_plain_button("Hide Completed (%d)" % done_list.size() if _show_completed_goals else ("Show Completed (%d)" % done_list.size()), func() -> void:
			_show_completed_goals = not _show_completed_goals
			open("journal")))
	if goal_toggles.get_child_count() > 0:
		left_page.add_child(goal_toggles)

	# RIGHT PAGE: Star Mastery Perks (Active + Next 2 Upcoming Perks by default)
	right_page.add_child(UiStyle.make_label("Star Mastery Perks (%d / %d ★)" % [earned_stars, max_stars], 14, UiStyle.TEXT_DARK, true))
	var upcoming_shown: int = 0
	var hidden_perks: int = 0
	for p_idx in Game.STAR_PERKS.size():
		var perk: Dictionary = Game.STAR_PERKS[p_idx]
		var need: int = int(perk["stars"])
		var active: bool = earned_stars >= need
		if not active and not _show_all_perks:
			upcoming_shown += 1
			if upcoming_shown > 2:
				hidden_perks += 1
				continue
		var perk_box := VBoxContainer.new()
		perk_box.add_child(UiStyle.make_label("%s (%d ★)" % [perk["name"], need], 13, UiStyle.TEXT_DARK if active else UiStyle.TEXT_MUTED, true))
		perk_box.add_child(UiStyle.make_label(str(perk.get("desc", perk.get("text", ""))), 11, UiStyle.TEXT_MUTED, false))
		var state_label := UiStyle.make_label("Active" if active else "%d/%d ★" % [earned_stars, need], 12, UiStyle.COST_OK if active else UiStyle.TEXT_MUTED, true)
		right_page.add_child(_row([perk_box, state_label], [0.0, 72.0]))

	if hidden_perks > 0 or _show_all_perks:
		var p_btn_txt: String = "Show Fewer Perks" if _show_all_perks else ("Show All Perks (+%d more)" % hidden_perks)
		right_page.add_child(_plain_button(p_btn_txt, func() -> void:
			_show_all_perks = not _show_all_perks
			open("journal")))


# --- Tab [6]: Settings (Inside the Journal Book: Audio, Controls, Save & Quit) ---

func _make_quit_game_button() -> Button:
	var quit_btn := Button.new()
	quit_btn.text = "Save & Quit to Desktop"
	quit_btn.custom_minimum_size = Vector2(0.0, 46.0)
	quit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiStyle.style_button(quit_btn, Color(0.72, 0.20, 0.16), UiStyle.TEXT_LIGHT, 16)
	quit_btn.pressed.connect(func() -> void:
		get_tree().paused = false
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		AudioServer.set_bus_mute(0, true)
		if Sfx != null and Sfx.has_method("_cleanup"):
			Sfx._cleanup()
		if ui != null and ui.main != null:
			ui.main.quit_game()
		else:
			get_tree().quit(0))
	return quit_btn


func _open_settings() -> void:
	if _settings_subtab == "save":
		_settings_subtab = "audio"
	var top_slot: Array = []
	var body: VBoxContainer = _make_journal_book(
		"Settings & Game Menu  ·  Adjust audio, display, keybinds, or save and quit.",
		true,
		false,
		top_slot
	)
	var sub_bar := _subtab_bar(
		[
			["audio", "Settings & Quit"],
			["controls", "Controls & Keybinds"],
		],
		_settings_subtab,
		func(sid: String) -> void:
			_settings_subtab = sid
			open("settings")
	)
	(top_slot[0] as Control).add_child(sub_bar)

	var pages: Dictionary = _make_two_page_spread(body, 10)
	var left_page: VBoxContainer = pages["left"]
	var right_page: VBoxContainer = pages["right"]

	if _settings_subtab == "controls":
		left_page.add_child(UiStyle.make_label("Movement & Actions (Click to rebind, Esc to cancel)", 14, UiStyle.TEXT_DARK, true))
		right_page.add_child(UiStyle.make_label("Yard, Herd & Menus (Click to rebind, Esc to cancel)", 14, UiStyle.TEXT_DARK, true))
		var half_act: int = int(ceil(float(Settings.ACTIONS.size()) * 0.5))
		for act_i in Settings.ACTIONS.size():
			var action: Dictionary = Settings.ACTIONS[act_i]
			var id: String = action["id"]
			var is_rebind: bool = _settings_state == SettingsState.REBINDING and _rebinding == id
			var key_button := _plain_button("Press a key..." if is_rebind else Settings.key_name(id), func() -> void:
				_rebinding = id
				_settings_state = SettingsState.REBINDING
				open("settings"))
			var dest_p: VBoxContainer = left_page if act_i < half_act else right_page
			dest_p.add_child(_row([UiStyle.make_label(action["label"], 14, UiStyle.TEXT_DARK, false), key_button], [0.0, 140.0]))
		var ctrl_bottom := HBoxContainer.new()
		ctrl_bottom.add_theme_constant_override("separation", 10)
		var rst_btn := _plain_button("Reset Controls to Defaults", func() -> void:
			Settings.reset_bindings()
			open("settings"))
		rst_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ctrl_bottom.add_child(rst_btn)
		if not OS.has_feature("web"):
			ctrl_bottom.add_child(_make_quit_game_button())
		right_page.add_child(ctrl_bottom)
		return

	# Right Page: Sound & Music + Display & Gameplay
	right_page.add_child(UiStyle.make_label("Sound & Music", 15, UiStyle.TEXT_DARK, true))
	right_page.add_child(_toggle("Mute background music", Settings.music_muted, func(on: bool) -> void:
		Settings.music_muted = on
		Settings.apply()))
	right_page.add_child(_slider("Music", Settings.music_volume, func(value: float) -> void:
		Settings.music_volume = value
		if value > 0.01:
			Settings.music_muted = false
		Settings.apply()))
	right_page.add_child(_slider("Sound effects", Settings.sfx_volume, func(value: float) -> void:
		Settings.sfx_volume = value
		Settings.apply()))

	var right_sep := Control.new()
	right_sep.custom_minimum_size = Vector2(0.0, 6.0)
	right_page.add_child(right_sep)

	right_page.add_child(UiStyle.make_label("Display & Gameplay", 15, UiStyle.TEXT_DARK, true))
	right_page.add_child(_toggle("Fullscreen", Settings.fullscreen, func(on: bool) -> void:
		Settings.fullscreen = on
		Settings.apply()))
	right_page.add_child(_toggle("Large text on upgrade cards", Settings.large_text, func(on: bool) -> void:
		Settings.large_text = on
		Settings.apply()))
	right_page.add_child(_toggle("Colourblind-friendly weeds and dense grass", Settings.colorblind, func(on: bool) -> void:
		Settings.colorblind = on
		Settings.apply()))
	right_page.add_child(_toggle("Blarf only when I press %s" % Settings.key_name("interact"), Settings.manual_barf, func(on: bool) -> void:
		Settings.manual_barf = on
		Settings.apply()))

	# Left Page: Prominent Game Session & Quit Card at the very top, plus Controls & New Game
	var session_card := PanelContainer.new()
	var sc_style := UiStyle.flat(Color(0.98, 0.94, 0.85, 0.94), 10)
	sc_style.border_color = Color(0.46, 0.34, 0.22, 0.65)
	sc_style.set_border_width_all(2)
	sc_style.set_content_margin_all(12.0)
	session_card.add_theme_stylebox_override("panel", sc_style)
	var sc_vbox := VBoxContainer.new()
	sc_vbox.add_theme_constant_override("separation", 10)
	session_card.add_child(sc_vbox)

	sc_vbox.add_child(UiStyle.make_label("Game Session", 16, UiStyle.TEXT_DARK, true))
	var resume_btn := _action_button("Resume Game [Esc / Tab]", close)
	resume_btn.custom_minimum_size = Vector2(0.0, 42.0)
	sc_vbox.add_child(resume_btn)
	var menu_btn := Button.new()
	menu_btn.text = "Save & Main Menu"
	menu_btn.custom_minimum_size = Vector2(0.0, 42.0)
	UiStyle.style_button(menu_btn, Color(1.0, 1.0, 1.0), Color(0.28, 0.44, 0.32), 15)
	menu_btn.pressed.connect(func() -> void:
		if ui != null and ui.main != null and ui.main.has_method("_write_save"):
			ui.main._write_save()
		Game.skip_intro_once = false
		get_tree().paused = false
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		get_tree().reload_current_scene())
	sc_vbox.add_child(menu_btn)
	if not OS.has_feature("web"):
		sc_vbox.add_child(_make_quit_game_button())
	left_page.add_child(session_card)

	var rebind_card := PanelContainer.new()
	var rb_style := UiStyle.flat(Color(0.96, 0.91, 0.80, 0.80), 10)
	rb_style.border_color = Color(0.48, 0.36, 0.24, 0.45)
	rb_style.set_border_width_all(1)
	rb_style.set_content_margin_all(10.0)
	rebind_card.add_theme_stylebox_override("panel", rb_style)
	var rb_vbox := VBoxContainer.new()
	rb_vbox.add_theme_constant_override("separation", 6)
	rebind_card.add_child(rb_vbox)
	rb_vbox.add_child(UiStyle.make_label("Controls & Keybinds", 15, UiStyle.TEXT_DARK, true))
	var open_ctrl_btn := _plain_button("Customize Controls & Keybinds...", func() -> void:
		_settings_subtab = "controls"
		open("settings"))
	open_ctrl_btn.custom_minimum_size = Vector2(0.0, 36.0)
	rb_vbox.add_child(open_ctrl_btn)
	left_page.add_child(rebind_card)

	var reset_card := PanelContainer.new()
	reset_card.add_theme_stylebox_override("panel", rb_style.duplicate())
	var rs_vbox := VBoxContainer.new()
	rs_vbox.add_theme_constant_override("separation", 6)
	reset_card.add_child(rs_vbox)
	rs_vbox.add_child(UiStyle.make_label("New Game & Fresh Herd Roll", 15, UiStyle.TEXT_DARK, true))
	var reset_note := UiStyle.make_label("Starting a New Game resets your progress and rolls 6 brand-new goat breeds.", 12, UiStyle.TEXT_MUTED, false)
	reset_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rs_vbox.add_child(reset_note)
	var reset := Button.new()
	reset.text = "Confirm New Game (Erase save & roll new goats)" if _settings_state == SettingsState.RESET_ARMED else "New Game / Reset Progress"
	reset.custom_minimum_size = Vector2(0.0, 36.0)
	UiStyle.style_button(reset, Color(1.0, 1.0, 1.0), Color(0.62, 0.22, 0.18), 14)
	reset.pressed.connect(func() -> void:
		if _settings_state == SettingsState.RESET_ARMED:
			close()
			ui.emit_reset()
		else:
			_settings_state = SettingsState.RESET_ARMED
			reset.text = "Confirm New Game (Erase save & roll new goats)")
	rs_vbox.add_child(reset)
	left_page.add_child(reset_card)


func _slider(label: String, value: float, on_change: Callable) -> HBoxContainer:
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(240.0, 24.0)
	slider.value_changed.connect(on_change)
	return _row([UiStyle.make_label(label, 14, UiStyle.TEXT_DARK, false), slider], [0.0, 260.0])


func _toggle(label: String, on: bool, on_change: Callable) -> CheckButton:
	var check := CheckButton.new()
	check.text = label
	check.button_pressed = on
	check.focus_mode = Control.FOCUS_NONE
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		check.add_theme_color_override(state, UiStyle.TEXT_DARK)
	check.toggled.connect(on_change)
	return check
