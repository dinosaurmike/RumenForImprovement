## The barn, where upgrades live. It stands on the top fence with its big
## doors opening onto the field: walk your goat onto the doormat (or click the
## barn, or press B) to go in and shop. A badge on the roof counts upgrades
## you can afford right now.
##
## Its origin is where the door meets the fence line.
class_name Barn
extends Node2D

const INK := Color(0.21, 0.16, 0.12, 0.94)
const RED := Color(0.73, 0.35, 0.28)
const RED_DARK := Color(0.55, 0.24, 0.19)
const RED_LIGHT := Color(0.83, 0.45, 0.37)
const TRIM := Color(0.95, 0.91, 0.82)
const TRIM_SHADE := Color(0.84, 0.79, 0.69)
const ROOF := Color(0.33, 0.39, 0.44)
const ROOF_DARK := Color(0.24, 0.29, 0.34)
const ROOF_LIGHT := Color(0.45, 0.51, 0.56)
const STONE := Color(0.58, 0.54, 0.48)
const STONE_DARK := Color(0.44, 0.40, 0.36)
const INSIDE := Color(0.20, 0.14, 0.10)
const HAY := Color(0.88, 0.74, 0.42)
const HAY_DARK := Color(0.72, 0.58, 0.30)
const MAT := Color(0.58, 0.44, 0.31)
const MAT_LIGHT := Color(0.72, 0.57, 0.41)
const BADGE := Color(0.38, 0.58, 0.38)
const SIGN := Color(0.80, 0.64, 0.46)
const SIGN_TEXT := Color(0.26, 0.18, 0.12)
const BARN_TEX: Texture2D = preload("res://assets/world/barn.svg")
const HALF_WIDTH: float = 104.0
const WALL_TOP: float = -100.0
const DOOR_HALF: float = 38.0
const DOOR_TOP: float = -82.0

## How many upgrades you can afford (set by the UI). Shown on the roof.
var ready_count: int = 0
## True while your goat is close: the doors slide open.
var near: bool = false

var _open: float = 0.0  # 0 = doors shut, 1 = wide open
var _time: float = 0.0


func _process(delta: float) -> void:
	_time += delta
	_open = move_toward(_open, 1.0 if near else 0.0, delta * 3.2)
	queue_redraw()


## True if a world point is on the barn or its doormat (for clicking it).
func hit(world_point: Vector2) -> bool:
	var on_barn: bool = Rect2(global_position + Vector2(-HALF_WIDTH - 20.0, -205.0), Vector2(HALF_WIDTH * 2.0 + 40.0, 234.0)).has_point(world_point)
	var on_mat: bool = world_point.distance_to(mat_point()) < 48.0
	return on_barn or on_mat


## Where your goat stands to go in (world position, just inside the top-left fence gateway).
func mat_point() -> Vector2:
	return global_position + Vector2(168.0, 62.0)


func _draw() -> void:
	var fence: float = -Farm.FENCE_OUT
	var clean_2d: bool = get_parent() != null and (get_parent().get("zelda_2d_mode") == true)
	if not clean_2d:
		_draw_mat()

	var bob: float = sin(_time * 2.2) * 1.2 if not clean_2d else 0.0
	var w: float = 250.0 if clean_2d else 256.0
	var h: float = w * (float(BARN_TEX.get_height()) / float(BARN_TEX.get_width()))
	draw_texture_rect(BARN_TEX, Rect2(Vector2(-w * 0.5, fence + 12.0 - h + bob), Vector2(w, h)), false)

	if not clean_2d:
		# Gentle floating "z" from the sleeping orange tabby cat curled by the doorway
		var z_phase: float = fposmod(_time * 0.55, 1.0)
		var z_pos := Vector2(22.0 + sin(z_phase * TAU) * 3.0, fence - 18.0 - z_phase * 18.0)
		var z_alpha: float = sin(z_phase * PI) * 0.85
		draw_string(UiStyle.BOLD_FONT, z_pos, "z", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.98, 0.90, z_alpha))

		# When the goat approaches the doormat, slide open the double barn doors to reveal the lantern-lit interior!
		if _open > 0.02:
			_draw_doors(fence)


func _draw_side_windows() -> void:
	for side: float in [-1.0, 1.0]:
		var cx: float = side * 72.0
		var win := Rect2(Vector2(cx - 13.0, WALL_TOP + 28.0), Vector2(26.0, 28.0))
		# Outer white window frame.
		draw_rect(win.grow(3.0), TRIM)
		draw_rect(win.grow(3.0), INK, false, 2.0)
		# Warm golden interior glow in the window panes.
		draw_rect(win, Color(0.32, 0.24, 0.20))
		draw_rect(win.grow(-2.0), Color(0.98, 0.84, 0.48, 0.72 + 0.08 * sin(_time * 2.4)))
		draw_line(Vector2(cx, win.position.y), Vector2(cx, win.end.y), TRIM, 2.2)
		draw_line(Vector2(win.position.x, win.get_center().y), Vector2(win.end.x, win.get_center().y), TRIM, 2.2)
		draw_rect(win, INK, false, 1.6)
		# Wooden flowerbox under the window with cheerful blossoms.
		var box := Rect2(Vector2(cx - 16.0, win.end.y + 2.0), Vector2(32.0, 7.0))
		draw_rect(box, SIGN)
		draw_rect(box, INK, false, 1.6)
		for fx: float in [-10.0, -3.0, 4.0, 10.0]:
			draw_circle(Vector2(cx + fx, box.position.y - 1.5), 3.2, Color(0.32, 0.58, 0.26))
			draw_circle(Vector2(cx + fx, box.position.y - 2.5), 2.2, Color(0.95, 0.36, 0.32) if absf(fx) > 5.0 else Color(1.0, 0.86, 0.34))


func _draw_mat() -> void:
	# Stepping-stone garden path from the Top-Left Corner Barn down to the pasture gateway
	var stones: Array = [
		[Vector2(8.0, 8.0), Vector2(22.0, 12.0)],
		[Vector2(48.0, 18.0), Vector2(20.0, 11.0)],
		[Vector2(88.0, 28.0), Vector2(22.0, 12.0)],
		[Vector2(128.0, 38.0), Vector2(20.0, 11.0)],
	]
	for st: Array in stones:
		var sp: Vector2 = st[0]
		var sr: Vector2 = st[1]
		draw_set_transform(sp + Vector2(2.0, 3.0), 0.0, Vector2(1.0, sr.y / sr.x))
		draw_circle(Vector2.ZERO, sr.x, Color(0.06, 0.12, 0.04, 0.22))
		draw_set_transform(sp, 0.0, Vector2(1.0, sr.y / sr.x))
		draw_circle(Vector2.ZERO, sr.x - 1.0, Color(0.91, 0.85, 0.72))
		draw_circle(Vector2(-3.0, -2.0), sr.x * 0.52, Color(0.96, 0.91, 0.80))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var mat_c := Vector2(168.0, 50.0)
	if _open > 0.01:
		var glow := PackedVector2Array([
			Vector2(-DOOR_HALF - 24.0, 0.0),
			Vector2(DOOR_HALF - 24.0, 0.0),
			mat_c + Vector2(42.0, 26.0),
			mat_c + Vector2(-42.0, 26.0),
		])
		draw_colored_polygon(glow, Color(1.0, 0.88, 0.52, 0.24 * _open))
	var mat := Rect2(mat_c + Vector2(-36.0, 0.0), Vector2(72.0, 25.0))
	draw_rect(Rect2(mat.position + Vector2(2.0, 4.0), mat.size), Color(0.06, 0.10, 0.04, 0.25))
	draw_rect(mat, MAT)
	draw_rect(mat.grow(-3.0), MAT_LIGHT)
	for k in 6:
		var line_x: float = mat.position.x + 8.0 + k * 11.0
		draw_line(Vector2(line_x, mat.position.y + 4.0), Vector2(line_x, mat.end.y - 4.0), MAT, 1.8)
	draw_rect(mat, INK, false, 2.0)


func _draw_roof() -> void:
	var eave: float = HALF_WIDTH + 18.0
	# 1. Shingled slate roof deck extending above and behind the front gambrel gable
	var roof := PackedVector2Array([
		Vector2(-eave - 4.0, WALL_TOP + 6.0),
		Vector2(-HALF_WIDTH - 6.0, WALL_TOP - 46.0),
		Vector2(-48.0, WALL_TOP - 88.0),
		Vector2(48.0, WALL_TOP - 88.0),
		Vector2(HALF_WIDTH + 6.0, WALL_TOP - 46.0),
		Vector2(eave + 4.0, WALL_TOP + 6.0),
	])
	draw_colored_polygon(roof, ROOF)
	for k in range(1, 6):
		var y: float = WALL_TOP + 4.0 - k * 15.0
		var half: float = _roof_half_width(y)
		draw_line(Vector2(-half + 4.0, y), Vector2(half - 4.0, y), ROOF_DARK, 2.4)
		draw_line(Vector2(-half + 4.0, y - 1.5), Vector2(half - 4.0, y - 1.5), ROOF_LIGHT, 1.5)
	var roof_outline := roof.duplicate()
	roof_outline.append(roof[0])
	draw_polyline(roof_outline, INK, 2.8, true)

	# 2. Upper crimson gambrel gable face IN FRONT OF the roof deck
	var gable := PackedVector2Array([
		Vector2(-HALF_WIDTH, WALL_TOP + 1.0),
		Vector2(-HALF_WIDTH + 14.0, WALL_TOP - 40.0),
		Vector2(0.0, WALL_TOP - 74.0),
		Vector2(HALF_WIDTH - 14.0, WALL_TOP - 40.0),
		Vector2(HALF_WIDTH, WALL_TOP + 1.0),
	])
	draw_colored_polygon(gable, RED)
	var gx: float = -HALF_WIDTH + 20.0
	while gx < HALF_WIDTH - 14.0:
		var top_y: float = _gable_top_y(gx)
		if top_y < WALL_TOP:
			draw_line(Vector2(gx, top_y), Vector2(gx, WALL_TOP), RED_DARK, 1.4)
		gx += 10.0

	# Deep eave shadow directly under the white gambrel bargeboards
	var shadow_barge := PackedVector2Array([
		Vector2(-eave, WALL_TOP + 8.0),
		Vector2(-HALF_WIDTH + 10.0, WALL_TOP - 38.0),
		Vector2(0.0, WALL_TOP - 71.0),
		Vector2(HALF_WIDTH - 10.0, WALL_TOP - 38.0),
		Vector2(eave, WALL_TOP + 8.0),
	])
	draw_polyline(shadow_barge, Color(0.15, 0.05, 0.04, 0.42), 5.5, true)

	# 3. Crisp cream-white fascia trim along the gambrel roof bargeboards
	var fascia := PackedVector2Array([
		Vector2(-eave, WALL_TOP + 5.0),
		Vector2(-HALF_WIDTH + 10.0, WALL_TOP - 42.0),
		Vector2(0.0, WALL_TOP - 76.0),
		Vector2(HALF_WIDTH - 10.0, WALL_TOP - 42.0),
		Vector2(eave, WALL_TOP + 5.0),
	])
	draw_polyline(fascia, INK, 7.5, true)
	draw_polyline(fascia, TRIM, 4.2, true)

	# 4. Circular gable vent & cozy hayloft opening with golden hay bale inside
	draw_circle(Vector2(0.0, WALL_TOP - 63.0), 6.5, INK)
	draw_circle(Vector2(0.0, WALL_TOP - 63.0), 5.0, TRIM)
	draw_circle(Vector2(0.0, WALL_TOP - 63.0), 3.2, ROOF_DARK)

	var loft := Rect2(Vector2(-18.0, WALL_TOP - 50.0), Vector2(36.0, 30.0))
	draw_rect(loft.grow(3.0), TRIM)
	draw_rect(loft.grow(3.0), INK, false, 2.0)
	draw_rect(loft, INSIDE)
	# Warm golden hay bale peeking out of the hayloft
	draw_circle(Vector2(-5.0, loft.end.y - 5.0), 8.5, HAY_DARK)
	draw_circle(Vector2(5.0, loft.end.y - 4.0), 7.5, HAY)
	draw_rect(Rect2(Vector2(loft.position.x + 2.0, loft.end.y - 5.0), Vector2(loft.size.x - 4.0, 5.0)), HAY)
	# Open mini shutters on either side of the hayloft
	for l_side: float in [-1.0, 1.0]:
		var sh_x: float = (loft.position.x - 11.0) if l_side < 0.0 else (loft.end.x + 2.0)
		var sh := Rect2(Vector2(sh_x, loft.position.y), Vector2(9.0, loft.size.y))
		draw_rect(sh, RED_LIGHT)
		draw_rect(sh, TRIM, false, 1.6)
		draw_rect(sh, INK, false, 1.6)
	draw_rect(loft, INK, false, 1.8)
	# Hayloft hoist beam jutting from the peak
	draw_rect(Rect2(Vector2(-3.0, WALL_TOP - 56.0), Vector2(6.0, 5.0)), INK)


func _gable_top_y(x: float) -> float:
	var ax: float = absf(x)
	if ax > HALF_WIDTH - 14.0:
		return lerpf(WALL_TOP - 40.0, WALL_TOP, (ax - (HALF_WIDTH - 14.0)) / 14.0)
	return lerpf(WALL_TOP - 74.0, WALL_TOP - 40.0, ax / (HALF_WIDTH - 14.0))


func _roof_half_width(y: float) -> float:
	var rise: float = WALL_TOP + 5.0 - y
	if rise < 48.0:
		return lerpf(HALF_WIDTH + 16.0, HALF_WIDTH - 8.0, rise / 48.0)
	return lerpf(HALF_WIDTH - 8.0, 44.0, (rise - 48.0) / 35.0)


func _draw_doors(fence: float) -> void:
	var cx: float = -24.0
	var opening := Rect2(Vector2(cx - DOOR_HALF, DOOR_TOP), Vector2(DOOR_HALF * 2.0, fence - DOOR_TOP))
	# Inside: warm cozy barn interior with stacked golden hay and glowing lantern.
	draw_rect(opening, INSIDE)
	draw_circle(Vector2(cx - 14.0, fence - 5.0), 21.0, HAY_DARK)
	draw_circle(Vector2(cx + 13.0, fence - 3.0), 18.0, HAY)
	draw_rect(Rect2(Vector2(cx - DOOR_HALF, fence - 7.0), Vector2(DOOR_HALF * 2.0, 7.0)), HAY_DARK)
	var lantern := Vector2(cx + 18.0, DOOR_TOP + 18.0)
	draw_line(Vector2(cx + 18.0, DOOR_TOP), lantern, INK, 1.8)
	draw_circle(lantern, 16.0, Color(1.0, 0.86, 0.44, 0.28 + 0.14 * sin(_time * 3.0)))
	draw_circle(lantern, 4.5, Color(1.0, 0.92, 0.56))
	draw_circle(lantern, 4.5, INK, false, 1.4)

	# White doorway casing.
	draw_rect(opening.grow(3.5), TRIM)
	draw_rect(opening.grow(3.5), INK, false, 2.0)

	# Two sliding cross-buck barn doors with iron hangers.
	var slide: float = _ease(_open) * DOOR_HALF * 0.96
	for side: float in [-1.0, 1.0]:
		var left: float = cx + (-DOOR_HALF if side < 0.0 else 0.0) + side * slide
		var door := Rect2(Vector2(left, DOOR_TOP), Vector2(DOOR_HALF, fence - DOOR_TOP))
		draw_rect(door, RED_LIGHT if side < 0.0 else RED)
		var inner := door.grow(-3.0)
		draw_line(inner.position, inner.end, TRIM, 3.0, true)
		draw_line(Vector2(inner.end.x, inner.position.y), Vector2(inner.position.x, inner.end.y), TRIM, 3.0, true)
		draw_line(Vector2(inner.position.x, inner.get_center().y), Vector2(inner.end.x, inner.get_center().y), TRIM, 3.0)
		draw_rect(door, TRIM, false, 3.0)
		draw_rect(door, INK, false, 2.0)
		# Iron roller straps at top of door.
		for rx: float in [door.position.x + 7.0, door.end.x - 7.0]:
			draw_rect(Rect2(Vector2(rx - 2.0, DOOR_TOP - 6.0), Vector2(4.0, 10.0)), INK)
			draw_circle(Vector2(rx, DOOR_TOP - 5.5), 3.0, Color(0.32, 0.30, 0.30))

	# Iron sliding track bar above the doorway.
	var track := Rect2(Vector2(cx - DOOR_HALF - 44.0, DOOR_TOP - 7.0), Vector2(DOOR_HALF * 2.0 + 88.0, 4.5))
	draw_rect(track, Color(0.28, 0.25, 0.25))
	draw_rect(track, INK, false, 1.6)


func _draw_sign() -> void:
	var cx: float = -24.0
	var font: Font = UiStyle.BOLD_FONT
	var text: String = "[%s] UPGRADES" % Settings.key_name("barn") if (near or ready_count > 0) else "UPGRADES"
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 18.0
	var board := Rect2(Vector2(cx - width / 2.0, WALL_TOP + 8.0), Vector2(width, 20.0))
	draw_rect(Rect2(board.position + Vector2(2.0, 2.5), board.size), Color(0.0, 0.0, 0.0, 0.25))
	draw_rect(board, Color(0.42, 0.29, 0.18))
	draw_rect(board.grow(-2.0), SIGN)
	draw_rect(board, INK, false, 2.0)
	draw_circle(board.position + Vector2(5.0, 10.0), 1.6, INK)
	draw_circle(Vector2(board.end.x - 5.0, board.position.y + 10.0), 1.6, INK)
	draw_string(font, board.position + Vector2(9.0, 14.5), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, SIGN_TEXT)


func _draw_weathervane() -> void:
	# Cupola spire and wrought-iron goat weathervane turning in the breeze.
	var base := Vector2(0.0, WALL_TOP - 78.0)
	draw_line(base, base + Vector2(0.0, -24.0), INK, 2.4, true)
	draw_circle(base + Vector2(0.0, -10.0), 3.2, INK)
	var turn: float = sin(_time * 0.7) * 0.85
	var at: Vector2 = base + Vector2(0.0, -26.0)
	draw_line(at + Vector2(-13.0 * turn, 3.0), at + Vector2(13.0 * turn, 3.0), INK, 2.0, true)
	draw_circle(at + Vector2(-2.0 * turn, -3.0), 4.5, INK)
	draw_circle(at + Vector2(6.5 * turn, -7.0), 3.2, INK)
	draw_line(at + Vector2(6.5 * turn, -9.0), at + Vector2(3.0 * turn, -13.0), INK, 1.8, true)


func _draw_badge() -> void:
	if ready_count <= 0:
		return
	var bob: float = sin(_time * 3.2) * 3.5
	var at := Vector2(HALF_WIDTH - 4.0, WALL_TOP - 64.0 + bob)
	var pop: float = 1.0 + 0.07 * maxf(0.0, sin(_time * 6.4))
	draw_circle(at + Vector2(2.0, 3.0), 18.0 * pop, Color(0.0, 0.0, 0.0, 0.28))
	draw_circle(at, 18.0 * pop, INK)
	draw_circle(at, 16.0 * pop, BADGE)
	draw_arc(at, 14.2 * pop, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.45), 1.6, true)
	var text: String = str(ready_count) if ready_count < 100 else "99+"
	var font: Font = UiStyle.BOLD_FONT
	var size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
	draw_string(font, at + Vector2(-size.x / 2.0, 6.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, TRIM)


func _ease(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)
