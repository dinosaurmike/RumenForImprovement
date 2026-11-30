## A galvanized feed trough just outside the fence, sitting on a cobbled stone
## pad. Goats poke their heads through a gap in the fence and barf cud into it.
class_name Trough
extends Node2D

const INK := Color(0.21, 0.16, 0.12, 0.96)
const STEEL_DARK := Color(0.42, 0.46, 0.50)
const STEEL := Color(0.76, 0.80, 0.85)
const STEEL_SIDE := Color(0.58, 0.63, 0.68)
const STEEL_LIGHT := Color(0.90, 0.94, 0.98)
const BASIN := Color(0.28, 0.32, 0.36)
const CUD := Color(0.24, 0.36, 0.16)
const CUD_DARK := Color(0.14, 0.24, 0.09)
const CUD_LIGHT := Color(0.36, 0.50, 0.23)
const GRAVEL := Color(0.78, 0.72, 0.61)
const GRAVEL_LIGHT := Color(0.86, 0.81, 0.70)
const GRAVEL_DARK := Color(0.58, 0.52, 0.43)
const COPPER := Color(0.74, 0.46, 0.32)
const COPPER_DARK := Color(0.54, 0.32, 0.22)
const BRASS := Color(0.62, 0.67, 0.72)
const WARNING := Color(0.80, 0.36, 0.28)
const LONG: float = 82.0
const SHORT: float = 36.0
const DEPTH: float = 10.0
const STONES: Array = [
	Vector2(-0.78, -0.58), Vector2(-0.34, 0.78), Vector2(0.18, -0.82), Vector2(0.68, 0.54),
	Vector2(0.86, -0.22), Vector2(-0.86, 0.28), Vector2(0.44, 0.86), Vector2(-0.52, -0.18),
]

var vertical: bool = true
var normal: Vector2 = Vector2.LEFT
var drop_point: Vector2 = Vector2.ZERO
var perimeter_pos: float = 0.0
var slop: float = 0.0
var stored_value: float = 0.0
var last_from_helper: bool = false
var pipe_blocked: bool = false
var ghost: bool = false
var mill: Variant = null

var _splat: float = 1.0
var _tip: float = 1.0
var _wobble: float = 0.0
var _pad_style: StyleBoxFlat
var _pad_inner_style: StyleBoxFlat
var _tub_style: StyleBoxFlat
var _side_style: StyleBoxFlat
var _basin_style: StyleBoxFlat
var _slop_style: StyleBoxFlat
var _shadow_style: StyleBoxFlat


func _ready() -> void:
	_pad_style = _rounded(GRAVEL, 12, INK, 2)
	_pad_inner_style = _rounded(GRAVEL_LIGHT, 10, Color(0, 0, 0, 0), 0)
	_tub_style = _rounded(STEEL, 10, INK, 2)
	_side_style = _rounded(STEEL_SIDE, 10, INK, 2)
	_basin_style = _rounded(BASIN, 7, INK, 2)
	_slop_style = _rounded(CUD, 6, Color(0, 0, 0, 0), 0)
	_shadow_style = _rounded(Color(0.05, 0.10, 0.04, 0.24), 10, Color(0, 0, 0, 0), 0)


func place(field: Field, p: float) -> void:
	var spot: Dictionary = field.perimeter_point(p)
	perimeter_pos = p
	position = spot["center"]
	drop_point = spot["drop"]
	vertical = spot["vertical"]
	normal = spot["normal"]
	queue_redraw()


func capacity() -> float:
	return Game.stat("trough_capacity")


func is_full() -> bool:
	return slop >= capacity()


## Shortest distance from world point `p` to the trough's front feeding lip
## (along its entire 74px length) or `drop_point`, so approaching any part of
## the trough works reliably.
func distance_to_lip(p: Vector2) -> float:
	var tr_s: float = Game.get_building_scale("trough")
	var half_span: float = (LONG - 10.0) * 0.5 * tr_s
	var a: Vector2 = drop_point + (Vector2(0.0, -half_span) if vertical else Vector2(-half_span, 0.0))
	var b: Vector2 = drop_point + (Vector2(0.0, half_span) if vertical else Vector2(half_span, 0.0))
	var closest_on_lip: Vector2 = Geometry2D.get_closest_point_to_segment(p, a, b)
	var closest_on_tub: Vector2 = Geometry2D.get_closest_point_to_segment(p,
		global_position + (Vector2(0.0, -half_span) if vertical else Vector2(-half_span, 0.0)),
		global_position + (Vector2(0.0, half_span) if vertical else Vector2(half_span, 0.0)))
	return minf(p.distance_to(closest_on_lip), p.distance_to(closest_on_tub))


func add_slop(amount: float, value_amount: float = 0.0, by_helper: bool = false) -> void:
	slop += amount
	stored_value += value_amount
	last_from_helper = by_helper
	_splat = 0.0
	_wobble = 1.0


func empty() -> Dictionary:
	var taken := {"slop": slop, "value": stored_value}
	if slop <= 0.0:
		return taken
	if mill != null and is_instance_valid(mill):
		mill.deposit_from_cart(slop, stored_value)
	slop = 0.0
	stored_value = 0.0
	_tip = 0.0
	return taken


func _process(delta: float) -> void:
	_splat = minf(1.0, _splat + delta * 2.5)
	_tip = minf(1.0, _tip + delta * 2.0)
	_wobble = maxf(0.0, _wobble - delta * 2.5)
	var tr_s: float = Game.get_building_scale("trough")
	scale = Vector2.ONE * tr_s
	queue_redraw()


func _draw() -> void:
	modulate.a = 0.55 if ghost else 1.0
	var lv: int = Game.level_of("deeper_troughs")
	var scale_mult: float = 1.0 + minf(float(lv), 5.0) * 0.075
	var cur_long: float = LONG * scale_mult
	var cur_short: float = SHORT * (1.0 + minf(float(lv), 5.0) * 0.055)
	var top_size := Vector2(cur_short, cur_long) if vertical else Vector2(cur_long, cur_short)
	var half: Vector2 = top_size / 2.0

	# Sunken in-ground cobblestone & timber Blarfing Standing Area on the pasture side (-normal),
	# plus flush ground-level galvanized silver curb rim around the recessed ground pit!
	var pad_extra := Vector2(30.0 + float(lv) * 4.0, 30.0 + float(lv) * 4.0)
	var pad := Rect2(-half - pad_extra * 0.5, top_size + pad_extra)
	var stand_offset: Vector2 = -normal * 26.0
	var stand_size: Vector2 = Vector2(32.0, cur_long + 20.0) if vertical else Vector2(cur_long + 20.0, 32.0)
	var stand_rect := Rect2(stand_offset - stand_size * 0.5, stand_size)
	draw_style_box(_pad_style, stand_rect.grow(3.0))
	draw_rect(stand_rect, Color(0.58, 0.43, 0.29), true)
	draw_rect(stand_rect, INK, false, 2.0)
	var plank_count: int = 5
	for p_i in range(1, plank_count):
		var pu: float = float(p_i) / float(plank_count)
		if vertical:
			var py: float = lerpf(stand_rect.position.y + 3.0, stand_rect.end.y - 3.0, pu)
			draw_line(Vector2(stand_rect.position.x + 2.0, py), Vector2(stand_rect.end.x - 2.0, py), Color(0.38, 0.26, 0.17, 0.75), 1.6)
		else:
			var px: float = lerpf(stand_rect.position.x + 3.0, stand_rect.end.x - 3.0, pu)
			draw_line(Vector2(px, stand_rect.position.y + 2.0), Vector2(px, stand_rect.end.y - 2.0), Color(0.38, 0.26, 0.17, 0.75), 1.6)

	draw_style_box(_pad_style, pad)
	draw_style_box(_pad_inner_style, pad.grow(-3.0))
	for k in STONES.size():
		var stone: Vector2 = STONES[k]
		var sp: Vector2 = pad.get_center() + stone * pad.size / 2.0 * 0.84
		draw_circle(sp, 2.8, GRAVEL_DARK)
		draw_circle(sp + Vector2(-0.5, -0.5), 1.6, GRAVEL)

	# Tipping rocks the tub; a barf makes it jiggle.
	var tilt: float = sin(_tip * PI) * 0.12 + sin(_wobble * 18.0) * _wobble * 0.04
	var squash: float = 1.0 + _wobble * 0.04
	draw_set_transform(Vector2.ZERO, tilt, Vector2(squash, 2.0 - squash))

	# Recessed ground pit shadow & flush galvanized silver ground rim (no tall legs, set into the ground!)
	draw_style_box(_shadow_style, Rect2(-half - Vector2(2.0, 2.0), top_size + Vector2(4.0, 4.0)))

	# Lv.2+: Twin riveted copper auxiliary overflow side-drums connected by brass manifold pipes!
	if lv >= 2:
		for s_dir: float in [-1.0, 1.0]:
			var tank_off: Vector2 = Vector2(0.0, s_dir * (half.y + 11.0)) if vertical else Vector2(s_dir * (half.x + 11.0), 0.0)
			var pipe_p: Vector2 = tank_off * 0.72
			draw_line(Vector2.ZERO, pipe_p, INK, 7.0)
			draw_line(Vector2.ZERO, pipe_p, BRASS, 4.0)
			draw_circle(tank_off + Vector2(2.0, 4.0), 10.5, Color(0.06, 0.10, 0.05, 0.25))
			draw_circle(tank_off, 10.5, INK)
			draw_circle(tank_off, 8.6, COPPER_DARK)
			draw_circle(tank_off + Vector2(-1.2, -1.5), 6.8, COPPER)
			draw_circle(tank_off + Vector2(-2.5, -2.5), 3.0, BRASS)

	var top := Rect2(-half, top_size)
	draw_style_box(_tub_style, top)

	# Brass binding hoops and warm oak stave lines (more hoops as upgraded).
	var ribs: int = 4 + mini(lv, 3)
	for k in range(1, ribs):
		var t: float = float(k) / ribs
		if vertical:
			var y: float = top.position.y + top.size.y * t
			draw_line(Vector2(top.position.x + 2.0, y), Vector2(top.end.x - 2.0, y), BRASS, 3.0)
		else:
			var x: float = top.position.x + top.size.x * t
			draw_line(Vector2(x, top.position.y + 2.0), Vector2(x, top.end.y - 2.0), BRASS, 3.0)
	draw_line(top.position + Vector2(8.0, 2.5), Vector2(top.end.x - 8.0, top.position.y + 2.5), Color(STEEL_LIGHT, 0.95), 2.6, true)
	for corner: Vector2 in [top.position + Vector2(5.5, 5.5), Vector2(top.end.x - 5.5, top.position.y + 5.5),
			Vector2(top.position.x + 5.5, top.end.y - 5.5), top.end - Vector2(5.5, 5.5)]:
		draw_circle(corner, 2.4, INK)
		draw_circle(corner, 1.4, BRASS)

	# Lv.4+: Brass suction regulator dome & pressure dial mounted on the outer rim!
	if lv >= 4:
		var dome_p: Vector2 = normal * (half.x + 5.0 if vertical else half.y + 5.0) + Vector2(0.0, -6.0)
		draw_circle(dome_p, 8.2, INK)
		draw_circle(dome_p, 6.4, BRASS)
		draw_circle(dome_p, 4.0, Color(0.95, 0.91, 0.80))
		draw_line(dome_p, dome_p + Vector2(2.4, -2.2), INK, 1.6)

	# Deep basin with 3D inner bevel walls, dark grated bottom shadow, and animated fluid blarf
	var basin: Rect2 = top.grow(-5.0)
	draw_style_box(_basin_style, basin)
	var inner_floor: Rect2 = basin.grow(-4.5)
	draw_rect(inner_floor, Color(0.14, 0.17, 0.20, 0.92), true)
	# Sloped interior galvanized steel wall bevels showing hollow depth
	draw_line(basin.position + Vector2(2, 2), inner_floor.position, Color(0.45, 0.50, 0.55, 0.85), 2.0)
	draw_line(Vector2(basin.end.x - 2, basin.position.y + 2), Vector2(inner_floor.end.x, inner_floor.position.y), Color(0.45, 0.50, 0.55, 0.85), 2.0)
	draw_line(Vector2(basin.position.x + 2, basin.end.y - 2), Vector2(inner_floor.position.x, inner_floor.end.y), Color(0.32, 0.36, 0.40, 0.85), 2.0)
	draw_line(basin.end - Vector2(2, 2), inner_floor.end, Color(0.32, 0.36, 0.40, 0.85), 2.0)
	var fill: float = clampf(slop / maxf(capacity(), 1.0), 0.0, 1.0)
	if fill > 0.01:
		var time_sec: float = Time.get_ticks_msec() * 0.0035
		_slop_style.bg_color = CUD_DARK.lerp(CUD, 0.35 + 0.65 * fill)
		var inner: Rect2 = basin.grow(-2.0)
		var level: Rect2
		if vertical:
			var h: float = maxf(8.0, inner.size.y * fill)
			level = Rect2(Vector2(inner.position.x, inner.end.y - h), Vector2(inner.size.x, h))
		else:
			var w: float = maxf(8.0, inner.size.x * fill)
			level = Rect2(inner.position, Vector2(w, inner.size.y))
		draw_style_box(_slop_style, level)
		# Multi-wave fluid ripples, swirling foam curds, and rising/popping bubbles inside the trough
		var lump := Color(CUD_LIGHT, 0.84 + 0.16 * fill)
		var foam := Color(0.44, 0.58, 0.28, 0.76)
		var wave_count: int = maxi(2, int(ceilf(fill * 6.0)))
		for m in wave_count:
			var frac: float = (float(m) + 0.5) / float(wave_count)
			var mp: Vector2 = level.position.lerp(level.end, frac)
			var slosh_a: float = sin(time_sec * 1.9 + float(m) * 1.3) * (2.2 + _wobble * 3.5)
			var slosh_b: float = cos(time_sec * 1.5 - float(m) * 1.1) * (1.8 + _wobble * 2.5)
			var center_p: Vector2 = Vector2(level.get_center().x + slosh_b, mp.y + slosh_a * 0.45) if vertical else Vector2(mp.x + slosh_a * 0.45, level.get_center().y + slosh_b)
			draw_circle(center_p, 4.8 + sin(time_sec * 2.2 + float(m)) * 0.9, CUD)
			draw_circle(center_p + Vector2(-1.2, -1.0), 2.8, lump)
			if m % 2 == 0:
				draw_circle(center_p + Vector2(1.4, -0.8), 1.5, foam)
		for b_i in 3:
			var b_phase: float = fposmod(time_sec * (0.65 + float(b_i) * 0.22) + float(b_i) * 0.37, 1.0)
			var b_u: float = 0.2 + 0.6 * fposmod(float(b_i) * 0.31 + sin(time_sec * 0.4 + float(b_i)) * 0.15, 1.0)
			var bp: Vector2 = Vector2(level.get_center().x + sin(float(b_i) * 2.1) * 4.0, lerpf(level.position.y + 3.0, level.end.y - 3.0, b_u)) if vertical else Vector2(lerpf(level.position.x + 3.0, level.end.x - 3.0, b_u), level.get_center().y + sin(float(b_i) * 2.1) * 4.0)
			var br: float = lerpf(1.2, 3.2, b_phase)
			draw_arc(bp, br, 0.0, TAU, 12, Color(0.46, 0.60, 0.30, (1.0 - b_phase) * 0.85), 1.2)
		if fill >= 0.98:
			for k in 3:
				var x: float = lerpf(top.position.x + 10.0, top.end.x - 10.0, (k + 0.5) / 3.0)
				var drip_y: float = top.end.y + 4.0 + 3.0 * sin(time_sec * 1.4 + k)
				draw_line(Vector2(x, top.end.y - 2.0), Vector2(x, drip_y), INK, 4.4, true)
				draw_line(Vector2(x, top.end.y - 2.0), Vector2(x, drip_y), CUD, 2.8, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if fill > 0.02 and not ghost:
		_draw_gauge(pad, fill)
	if _splat < 1.0:
		draw_arc(Vector2.ZERO, 10.0 + 24.0 * _splat, 0.0, TAU, 32, Color(CUD_LIGHT, 1.0 - _splat), 3.0, true)
	if (is_full() or pipe_blocked) and not ghost:
		var pulse: float = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.01)
		var badge := Vector2(0.0, -half.y - DEPTH - 16.0)
		draw_circle(badge, 12.0, Color(INK, pulse))
		draw_circle(badge, 10.2, Color(WARNING, pulse))
		draw_string(UiStyle.BOLD_FONT, badge + Vector2(-3.5, 6.0), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1.0, 1.0, 1.0, pulse))


func _draw_gauge(pad: Rect2, fill: float) -> void:
	var color: Color = WARNING if (is_full() or pipe_blocked) else ( Color(0.95, 0.72, 0.22) if fill >= 0.75 else CUD_LIGHT )
	var gauge: Rect2
	if vertical:
		var x: float = pad.end.x + 4.0 if normal == Vector2.RIGHT else pad.position.x - 12.0
		gauge = Rect2(Vector2(x, pad.position.y + 4.0), Vector2(8.0, pad.size.y - 8.0))
		draw_rect(gauge, Color(0.12, 0.14, 0.12, 0.82))
		var h: float = (gauge.size.y - 3.0) * fill
		draw_rect(Rect2(Vector2(gauge.position.x + 1.5, gauge.end.y - h - 1.5), Vector2(gauge.size.x - 3.0, h)), color)
		for seg in range(1, 4):
			var sy: float = gauge.position.y + gauge.size.y * (float(seg) / 4.0)
			draw_line(Vector2(gauge.position.x + 1.0, sy), Vector2(gauge.end.x - 1.0, sy), Color(INK, 0.55), 1.2)
		draw_rect(gauge, INK, false, 1.8)
	else:
		var y: float = pad.position.y - 12.0 if normal == Vector2.UP else pad.end.y + 4.0
		gauge = Rect2(Vector2(pad.position.x + 4.0, y), Vector2(pad.size.x - 8.0, 8.0))
		draw_rect(gauge, Color(0.12, 0.14, 0.12, 0.82))
		var w: float = (gauge.size.x - 3.0) * fill
		draw_rect(Rect2(gauge.position + Vector2(1.5, 1.5), Vector2(w, gauge.size.y - 3.0)), color)
		for seg in range(1, 4):
			var sx: float = gauge.position.x + gauge.size.x * (float(seg) / 4.0)
			draw_line(Vector2(sx, gauge.position.y + 1.0), Vector2(sx, gauge.end.y - 1.0), Color(INK, 0.55), 1.2)
		draw_rect(gauge, INK, false, 1.8)


func _rounded(color: Color, radius: int, border: Color, border_width: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.border_color = border
	box.set_border_width_all(border_width)
	box.anti_aliasing = true
	return box
