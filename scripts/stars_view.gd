## Three stars, drawn as shapes, with `earned` of them filled in.
class_name StarsView
extends Control

var earned: int = 0
var star_size: float = 22.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _get_minimum_size() -> Vector2:
	return Vector2(star_size * 3.6, star_size * 1.2)


func _draw() -> void:
	for k in 3:
		var center := Vector2(star_size * 0.6 + k * star_size * 1.2, star_size * 0.6)
		var points := PackedVector2Array()
		for p in 10:
			var r: float = star_size * (0.5 if p % 2 == 0 else 0.22)
			var angle: float = -PI / 2.0 + p * PI / 5.0
			points.append(center + Vector2(cos(angle), sin(angle)) * r)
		var filled: bool = k < earned
		draw_colored_polygon(points, Color(1.0, 0.82, 0.30) if filled else Color(0.0, 0.0, 0.0, 0.25))
		points.append(points[0])
		draw_polyline(points, Color(0.55, 0.40, 0.12) if filled else Color(1.0, 1.0, 1.0, 0.35), 1.5, true)
