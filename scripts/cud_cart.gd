## A wooden cud cart that trundles round the dirt track outside the fence,
## emptying every trough it passes. Drawn with spoked wheels, slatted timber
## sides, warm ink outlines, and bubbling green cud when full.
class_name CudCart
extends Node2D

const INK := Color(0.18, 0.13, 0.10, 0.92)
const WOOD_DARK := Color(0.45, 0.31, 0.20)
const WOOD := Color(0.68, 0.50, 0.33)
const WOOD_LIGHT := Color(0.80, 0.63, 0.45)
const IRON := Color(0.32, 0.34, 0.36)

var field: Field
var troughs: Array = []
var track_pos: float = 0.0

var _carrying: float = 0.0
var _wheel: float = 0.0
var _bump: float = 0.0


func _process(delta: float) -> void:
	if field == null:
		return
	var step: float = Game.stat("cart_speed") * delta
	var area: Vector2 = field.field_size()
	track_pos = fposmod(track_pos + step, Farm.track_length(area))
	var spot: Dictionary = Farm.track_point(area, track_pos)
	position = field.position + (spot["position"] as Vector2)
	rotation = lerp_angle(rotation, float(spot["angle"]), 1.0 - exp(-12.0 * delta))
	_wheel += step * 0.2
	_bump += step * 0.08
	_carrying = maxf(0.0, _carrying - delta)
	var p: float = spot["p"]
	for trough: Trough in troughs:
		if trough.slop > 0.0 and absf(_fence_gap(trough.perimeter_pos, p)) < 24.0:
			trough.empty()
			_carrying = 3.0
	queue_redraw()


func _fence_gap(trough_p: float, cart_p: float) -> float:
	var length: float = field.perimeter_length()
	var gap: float = fposmod(trough_p - cart_p, length)
	return gap - length if gap > length / 2.0 else gap


func _draw() -> void:
	var bounce: float = absf(sin(_bump)) * 1.5
	draw_set_transform(Vector2(2.0, 3.0), 0.0, Vector2(1.0, 0.65))
	draw_circle(Vector2.ZERO, 22.0, Color(0.06, 0.10, 0.04, 0.22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Four iron-rimmed spoked wheels.
	for x: float in [-11.5, 11.5]:
		for y: float in [-12.0, 12.0]:
			var w_pos := Vector2(x, y)
			draw_circle(w_pos, 5.6, INK)
			draw_circle(w_pos, 4.4, WOOD_DARK)
			for s in 2:
				var dir := Vector2.from_angle(_wheel + s * PI * 0.5) * 3.8
				draw_line(w_pos - dir, w_pos + dir, WOOD_LIGHT, 1.4, true)
			draw_circle(w_pos, 1.5, IRON)

	# Front pull shafts & crossbar.
	draw_line(Vector2(15.0, -5.0 - bounce), Vector2(26.0, -3.5 - bounce), INK, 3.6, true)
	draw_line(Vector2(15.0, 5.0 - bounce), Vector2(26.0, 3.5 - bounce), INK, 3.6, true)
	draw_line(Vector2(15.0, -5.0 - bounce), Vector2(26.0, -3.5 - bounce), WOOD, 2.0, true)
	draw_line(Vector2(15.0, 5.0 - bounce), Vector2(26.0, 3.5 - bounce), WOOD, 2.0, true)
	draw_line(Vector2(25.0, -5.5 - bounce), Vector2(25.0, 5.5 - bounce), IRON, 2.4, true)

	# Wagon bed with plank lines and iron corner brackets.
	var box := Rect2(-17.0, -11.0 - bounce, 34.0, 22.0)
	draw_rect(box, WOOD_DARK)
	draw_rect(box.grow(-2.5), WOOD)
	for py: float in [-4.0, 4.0]:
		draw_line(Vector2(-14.5, py - bounce), Vector2(14.5, py - bounce), WOOD_DARK, 1.4)
	draw_line(Vector2(-14.5, -8.5 - bounce), Vector2(14.5, -8.5 - bounce), WOOD_LIGHT, 1.6)
	draw_rect(box, INK, false, 2.0)

	if _carrying > 0.0:
		var cud_box := Rect2(-13.0, -7.5 - bounce, 26.0, 15.0)
		draw_rect(cud_box, Color(0.45, 0.62, 0.25))
		draw_circle(Vector2(-4.0, -2.0 - bounce), 4.2, Color(0.64, 0.80, 0.36))
		draw_circle(Vector2(5.0, 2.0 - bounce), 3.4, Color(0.64, 0.80, 0.36))
		draw_rect(cud_box, INK, false, 1.4)
