## A handcrafted wooden footbridge over the river, with arched side beams,
## beveled timber planks, nail heads, and corner posts.
class_name Bridge
extends Node2D

const INK := Color(0.18, 0.13, 0.10, 0.92)
const BEAM := Color(0.44, 0.30, 0.19)
const PLANK := Color(0.69, 0.51, 0.34)
const PLANK_ALT := Color(0.64, 0.46, 0.30)
const PLANK_LIGHT := Color(0.78, 0.61, 0.43)
const POST := Color(0.52, 0.36, 0.23)

## The bridge's size in pixels (width across the river, height along it).
var size: Vector2 = Vector2(80.0, 56.0)


func _draw() -> void:
	var box := Rect2(-size / 2.0, size)
	# Soft water shadow under the bridge.
	draw_rect(Rect2(box.position + Vector2(3.0, 6.0), box.size), Color(0.05, 0.14, 0.22, 0.28))
	# Side support stringers.
	draw_rect(box, BEAM)
	draw_rect(box, INK, false, 2.2)

	var planks: int = maxi(4, int(size.x / 11.0))
	var step: float = size.x / float(planks)
	for k in planks:
		var x: float = box.position.x + k * step
		var p_rect := Rect2(x + 1.2, box.position.y + 4.0, step - 2.4, size.y - 8.0)
		var base_col: Color = PLANK if k % 2 == 0 else PLANK_ALT
		draw_rect(p_rect, base_col)
		draw_line(p_rect.position + Vector2(1.5, 2.0), Vector2(p_rect.position.x + 1.5, p_rect.end.y - 2.0), PLANK_LIGHT, 1.5)
		draw_rect(p_rect, INK, false, 1.4)
		# Tiny iron nail heads at top and bottom of each plank.
		draw_circle(Vector2(p_rect.get_center().x, p_rect.position.y + 4.0), 1.1, INK)
		draw_circle(Vector2(p_rect.get_center().x, p_rect.end.y - 4.0), 1.1, INK)

	# Top and bottom handrails with sturdy corner posts.
	for y_off: float in [box.position.y, box.end.y - 5.0]:
		var rail := Rect2(Vector2(box.position.x - 2.0, y_off), Vector2(size.x + 4.0, 5.0))
		draw_rect(rail, BEAM)
		draw_line(rail.position + Vector2(2.0, 1.5), Vector2(rail.end.x - 2.0, rail.position.y + 1.5), PLANK_LIGHT, 1.5)
		draw_rect(rail, INK, false, 1.8)
	for cx: float in [box.position.x, box.end.x]:
		for cy: float in [box.position.y + 2.5, box.end.y - 2.5]:
			var post := Rect2(Vector2(cx - 4.5, cy - 4.5), Vector2(9.0, 9.0))
			draw_rect(post, POST)
			draw_rect(post.grow(-2.0), PLANK_LIGHT)
			draw_rect(post, INK, false, 1.8)
