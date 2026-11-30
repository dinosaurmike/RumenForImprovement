## The herd flag. Helpers favour grass near it until you pick it up.
class_name HerdFlag
extends Node2D

const INK := Color(0.18, 0.13, 0.10, 0.92)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var t: float = Time.get_ticks_msec() * 0.005
	var pulse: float = 0.5 + 0.5 * sin(t)

	# Soft rally ring on the grass showing that helpers gather here.
	draw_set_transform(Vector2(0.0, 1.0), 0.0, Vector2(1.0, 0.42))
	draw_arc(Vector2.ZERO, 24.0 + pulse * 3.0, 0.0, TAU, 36, Color(1.0, 0.88, 0.42, 0.28 + 0.12 * pulse), 2.0, true)
	draw_circle(Vector2(3.0, 1.0), 7.5, Color(0.06, 0.12, 0.05, 0.24))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Clean lineless wooden flagpole & red-and-cream flag matching mockup
	draw_line(Vector2.ZERO, Vector2(0.0, -34.0), Color(0.54, 0.37, 0.24), 3.2, true)
	var banner := PackedVector2Array([
		Vector2(1.0, -33.0),
		Vector2(16.0, -32.0 + sin(t * 1.4) * 1.5),
		Vector2(16.0, -21.0 + sin(t * 1.4) * 1.5),
		Vector2(1.0, -20.0),
	])
	draw_colored_polygon(banner, Color(0.84, 0.30, 0.26))
	draw_colored_polygon(PackedVector2Array([
		Vector2(9.0, -32.5 + sin(t * 1.4) * 0.8),
		Vector2(16.0, -32.0 + sin(t * 1.4) * 1.5),
		Vector2(16.0, -21.0 + sin(t * 1.4) * 1.5),
		Vector2(9.0, -20.5 + sin(t * 1.4) * 0.8),
	]), Color(0.96, 0.94, 0.87))
