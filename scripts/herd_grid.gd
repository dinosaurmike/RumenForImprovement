## A spatial grid for the herd: answers "which goats are near here?" without
## checking every goat against every other goat, so big herds stay fast.
class_name HerdGrid
extends RefCounted

const CELL: float = 40.0

var _cells: Dictionary = {}  # Vector2i -> Array of goats


## Re-buckets every goat. Call once per frame.
func rebuild(goats: Array) -> void:
	_cells.clear()
	for goat: Node2D in goats:
		var key := Vector2i(floori(goat.global_position.x / CELL), floori(goat.global_position.y / CELL))
		if not _cells.has(key):
			_cells[key] = []
		(_cells[key] as Array).append(goat)


## Goats in the 3 x 3 cells around a point.
func near(point: Vector2) -> Array:
	var found: Array = []
	var cx: int = floori(point.x / CELL)
	var cy: int = floori(point.y / CELL)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			var key := Vector2i(cx + dx, cy + dy)
			if _cells.has(key):
				found.append_array(_cells[key])
	return found
