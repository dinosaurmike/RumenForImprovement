## A lump of barfed cud, flying from a goat's mouth into a trough.
## main.gd moves it along an arc and removes it when it lands.
class_name CudBlob
extends Node2D

const COLOR := Color(0.50, 0.60, 0.28)
const SHINE := Color(0.70, 0.80, 0.42)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 5.5, COLOR)
	draw_circle(Vector2(-1.8, -1.8), 1.8, SHINE)
