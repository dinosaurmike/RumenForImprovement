## A fallen apple. Goats that walk over it eat it for bonus Cud.
## Golden apples pay 5x and trigger a Herd Frenzy.
class_name Apple
extends Node2D

const INK := Color(0.20, 0.14, 0.11, 0.92)
var golden: bool = false


func _ready() -> void:
	scale = Vector2(0.2, 0.2)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(_delta: float) -> void:
	if golden:
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(1.0, 1.8), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 6.8, Color(0.06, 0.12, 0.05, 0.20))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if golden:
		var t: float = Time.get_ticks_msec() * 0.006
		var pulse: float = 0.5 + 0.5 * sin(t)
		draw_circle(Vector2(0.0, -4.5), 9.5 + pulse * 2.5, Color(1.0, 0.90, 0.35, 0.26 + 0.16 * pulse))
		# Plump two-lobed apple silhouette with warm ink outline.
		draw_circle(Vector2(-2.0, -4.8), 5.8, INK)
		draw_circle(Vector2(2.0, -4.8), 5.8, INK)
		draw_circle(Vector2(-2.0, -4.8), 4.4, Color(0.96, 0.72, 0.14))
		draw_circle(Vector2(2.0, -4.8), 4.4, Color(0.99, 0.82, 0.22))
		draw_circle(Vector2(-2.2, -6.2), 1.9, Color(1.0, 0.97, 0.80))
	else:
		draw_circle(Vector2(-1.8, -4.6), 5.4, INK)
		draw_circle(Vector2(1.8, -4.6), 5.4, INK)
		draw_circle(Vector2(-1.8, -4.6), 4.0, Color(0.76, 0.19, 0.18))
		draw_circle(Vector2(1.8, -4.6), 4.0, Color(0.88, 0.26, 0.22))
		draw_circle(Vector2(-2.0, -6.0), 1.6, Color(1.0, 0.68, 0.62))
	# Curved stem and cute leaf.
	draw_line(Vector2(0.0, -8.5), Vector2(1.2, -12.0), INK, 2.2, true)
	var leaf := PackedVector2Array([Vector2(0.8, -10.2), Vector2(4.2, -12.2), Vector2(6.5, -10.0), Vector2(3.5, -8.4)])
	draw_colored_polygon(leaf, Color(0.44, 0.72, 0.32))
	draw_polyline(PackedVector2Array([leaf[0], leaf[1], leaf[2], leaf[3], leaf[0]]), INK, 1.3, true)
