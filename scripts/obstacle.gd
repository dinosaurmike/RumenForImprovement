## A rock, tree or bush on the field, illustrated with organic shapes, warm
## ink outlines, layered highlights, and gentle wind sway.
## Rocks can be smashed with Headbutt; trees drop apples; bushes sway in the breeze.
class_name Obstacle
extends Node2D

const INK := Color(0.18, 0.14, 0.11, 0.92)
const ROCK := Color(0.58, 0.56, 0.54)
const ROCK_DARK := Color(0.41, 0.39, 0.38)
const ROCK_LIGHT := Color(0.75, 0.73, 0.70)
const MOSS := Color(0.38, 0.62, 0.30)
const TRUNK := Color(0.48, 0.33, 0.22)
const TRUNK_DARK := Color(0.35, 0.23, 0.15)
const LEAVES_DEEP := Color(0.18, 0.36, 0.19)
const LEAVES := Color(0.28, 0.52, 0.25)
const LEAVES_MID := Color(0.36, 0.62, 0.29)
const LEAVES_LIGHT := Color(0.48, 0.74, 0.34)
const BUSH_DEEP := Color(0.20, 0.39, 0.21)
const BUSH := Color(0.29, 0.53, 0.27)
const BUSH_LIGHT := Color(0.42, 0.68, 0.34)
const SHADOW := Color(0.06, 0.12, 0.05, 0.20)

## "rock", "tree" or "bush".
var kind: String = "rock"
## Blocking radius in pixels.
var radius: float = 18.0
var hp: int = 3
var max_hp: int = 3

var _shake: float = 0.0
var _phase: float = 0.0


func _ready() -> void:
	_phase = fposmod(position.x * 0.13 + position.y * 0.29, TAU)


func _process(delta: float) -> void:
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 4.0)
	if kind != "rock" or _shake > 0.0:
		queue_redraw()


## A headbutt landed: wobble and crack a little more.
func hit() -> void:
	_shake = 1.0
	queue_redraw()


func _draw() -> void:
	var wobble := Vector2(sin(_shake * 40.0) * 3.5 * _shake, 0.0)
	match kind:
		"rock":
			_draw_rock(wobble)
		"tree":
			_draw_tree()
		_:
			_draw_bush()


func _draw_rock(wobble: Vector2) -> void:
	draw_set_transform(Vector2(4.0, 4.0), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, radius * 1.18, SHADOW)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Smooth 16-point rounded boulder silhouette with base, mid-tone, and sunlit top facet.
	var outer := PackedVector2Array()
	var top_facet := PackedVector2Array()
	var mid_facet := PackedVector2Array()
	var steps: int = 16
	for k in steps:
		var a: float = TAU * float(k) / float(steps)
		var n: float = 0.90 + 0.08 * sin(a * 2.0 + _phase) + 0.05 * cos(a * 3.0 - _phase)
		var rx: float = radius * 1.18 * n
		var ry: float = radius * 0.86 * n
		var pt := wobble + Vector2(cos(a) * rx, sin(a) * ry - radius * 0.34)
		outer.append(pt)
		mid_facet.append(wobble + Vector2(cos(a) * rx * 0.88 - 1.2, sin(a) * ry * 0.84 - radius * 0.40))
		top_facet.append(wobble + Vector2(cos(a) * rx * 0.56 - 3.5, sin(a) * ry * 0.50 - radius * 0.54))
	outer.append(outer[0])

	draw_colored_polygon(outer, ROCK_DARK)
	draw_colored_polygon(mid_facet, ROCK)
	draw_colored_polygon(top_facet, ROCK_LIGHT)
	draw_polyline(outer, INK, 2.2, true)

	# Soft moss tufts nestled at the base of the boulder.
	for m: Vector2 in [Vector2(-radius * 0.65, 2.0), Vector2(-radius * 0.42, 4.0), Vector2(radius * 0.55, 3.0)]:
		draw_circle(wobble + m, 3.6, MOSS)

	# Branching cracks appear as the rock takes hits.
	var damage: int = max_hp - hp
	if damage >= 1:
		var c1 := PackedVector2Array([
			wobble + Vector2(-4.0, -radius * 0.92),
			wobble + Vector2(1.5, -radius * 0.52),
			wobble + Vector2(-2.5, -radius * 0.12),
		])
		draw_polyline(c1, INK, 2.2, true)
		draw_line(wobble + Vector2(1.5, -radius * 0.52), wobble + Vector2(6.0, -radius * 0.36), INK, 1.6, true)
	if damage >= 2:
		var c2 := PackedVector2Array([
			wobble + Vector2(6.5, -radius * 0.80),
			wobble + Vector2(3.0, -radius * 0.38),
			wobble + Vector2(8.5, 1.0),
		])
		draw_polyline(c2, INK, 2.2, true)


func _draw_tree() -> void:
	var t: float = Time.get_ticks_msec() * 0.0018 + _phase
	var sway: float = sin(t) * 2.6
	draw_set_transform(Vector2(10.0 + sway * 0.4, 5.0), 0.0, Vector2(1.0, 0.42))
	draw_circle(Vector2.ZERO, radius * 2.25, SHADOW)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Tapered organic trunk with flared roots, bark shading, and warm ink outline.
	var trunk_pts := PackedVector2Array([
		Vector2(-11.0, 3.0),
		Vector2(-7.0, -8.0),
		Vector2(-5.5 + sway * 0.2, -36.0),
		Vector2(5.5 + sway * 0.2, -36.0),
		Vector2(7.0, -8.0),
		Vector2(11.0, 3.0),
		Vector2(4.0, 4.5),
		Vector2(-4.0, 4.5),
	])
	var trunk_shade := PackedVector2Array([
		Vector2(1.0 + sway * 0.15, -36.0),
		Vector2(5.5 + sway * 0.2, -36.0),
		Vector2(7.0, -8.0),
		Vector2(11.0, 3.0),
		Vector2(3.5, 4.5),
		Vector2(1.5, -10.0),
	])
	draw_colored_polygon(trunk_pts, TRUNK)
	draw_colored_polygon(trunk_shade, TRUNK_DARK)
	var trunk_outline := trunk_pts.duplicate()
	trunk_outline.append(trunk_pts[0])
	draw_polyline(trunk_outline, INK, 2.2, true)
	draw_line(Vector2(-2.0, -24.0), Vector2(-2.5, -10.0), TRUNK_DARK, 1.6, true)

	# Cloud-like multi-layered canopy that sways gently in the wind.
	var c := Vector2(sway, -52.0)
	var puffs: Array = [
		[Vector2(-18.0, 6.0), radius * 1.12],
		[Vector2(18.0, 6.0), radius * 1.12],
		[Vector2(0.0, 8.0), radius * 1.28],
		[Vector2(-13.0, -6.0), radius * 1.18],
		[Vector2(14.0, -5.0), radius * 1.15],
		[Vector2(0.0, -14.0), radius * 1.22],
	]
	# Outer dark ink silhouette ring.
	for puff: Array in puffs:
		draw_circle(c + (puff[0] as Vector2), float(puff[1]) + 2.4, INK)
	# Deep underside foliage shadow.
	for puff: Array in puffs:
		draw_circle(c + (puff[0] as Vector2), float(puff[1]), LEAVES_DEEP)
	# Rich mid-tone foliage puffs.
	for puff: Array in puffs:
		draw_circle(c + (puff[0] as Vector2) * 0.92 + Vector2(-1.0, -3.5), float(puff[1]) * 0.88, LEAVES)
	# Sunlit upper foliage puffs.
	draw_circle(c + Vector2(-10.0, -10.0), radius * 0.92, LEAVES_MID)
	draw_circle(c + Vector2(10.0, -9.0), radius * 0.86, LEAVES_MID)
	draw_circle(c + Vector2(-3.0, -18.0), radius * 0.95, LEAVES_LIGHT)
	draw_circle(c + Vector2(-11.0, -14.0), radius * 0.55, LEAVES_LIGHT)

	# Glossy apples nestled in the boughs.
	for apple_offset: Vector2 in [Vector2(-14.0, 4.0), Vector2(10.0, -7.0), Vector2(17.0, 8.0)]:
		var ap: Vector2 = c + apple_offset
		draw_circle(ap, 4.8, INK)
		draw_circle(ap, 3.6, Color(0.88, 0.24, 0.21))
		draw_circle(ap + Vector2(-1.1, -1.1), 1.3, Color(1.0, 0.72, 0.66))


func _draw_bush() -> void:
	var t: float = Time.get_ticks_msec() * 0.002 + _phase
	var sway: float = sin(t) * 1.4
	draw_set_transform(Vector2(5.0, 3.5), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, radius * 1.38, SHADOW)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var puffs: Array = [
		[Vector2(-radius * 0.62 + sway * 0.5, -radius * 0.48), radius * 0.76],
		[Vector2(radius * 0.62 + sway * 0.5, -radius * 0.46), radius * 0.74],
		[Vector2(sway * 0.8, -radius * 0.88), radius * 0.88],
	]
	for puff: Array in puffs:
		draw_circle(puff[0], float(puff[1]) + 2.2, INK)
	for puff: Array in puffs:
		draw_circle(puff[0], float(puff[1]), BUSH_DEEP)
	for puff: Array in puffs:
		draw_circle((puff[0] as Vector2) + Vector2(-0.8, -2.2), float(puff[1]) * 0.86, BUSH)
	draw_circle(Vector2(-2.0 + sway, -radius * 1.02), radius * 0.62, BUSH_LIGHT)
	draw_circle(Vector2(-radius * 0.48 + sway * 0.6, -radius * 0.62), radius * 0.42, BUSH_LIGHT)
	# Small pastel blossoms on the bush.
	for blossom: Vector2 in [Vector2(-radius * 0.45, -radius * 0.55), Vector2(radius * 0.38, -radius * 0.68), Vector2(1.5, -radius * 1.05)]:
		var bp: Vector2 = blossom + Vector2(sway * 0.7, 0.0)
		draw_circle(bp, 2.4, Color(1.0, 0.95, 0.82))
		draw_circle(bp, 1.1, Color(0.96, 0.72, 0.28))
