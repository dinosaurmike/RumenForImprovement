## The field: a grid of cells, each holding grass. Cells can also be weeds,
## dense grass or flowerbeds (worth more), or blocked by rocks, trees,
## bushes, water or sand.
##
## The grid is drawn by shaders/grass.gdshader from two small images, one
## pixel per cell:
##   map (changes as goats eat): R = grass, G = weed, B = dense/flower,
##     A = not cleared yet (for the missed-spot glow)
##   terrain (fixed): R = water, G = sand, B = flowerbed
##
## Cells are grouped into chunks (5 x 5 cells). Chunks drive goat decisions
## (where the good grass is) and path-finding around obstacles.
class_name Field
extends Node2D

## Emitted once, when every clearable cell has been eaten down to dirt.
signal field_cleared

const CHUNK: int = 5
const GRASS_SHADER: Shader = preload("res://shaders/grass.gdshader")
const SOIL_EDGE := Color(0.45, 0.34, 0.22)
const BALE_TEX: Texture2D = preload("res://assets/world/hay_bale.svg")

const FENCE_DARK := Color(0.40, 0.28, 0.18)
const FENCE_WOOD := Color(0.66, 0.48, 0.32)
const FENCE_LIGHT := Color(0.78, 0.60, 0.42)

## Cell kinds in `blocked`.
const OPEN: int = 0
const ROCK: int = 1  # Has grass under it; clearable once the rock is smashed.
const SOLID: int = 2  # Water, sand, trees, bushes: no grass, not counted.
const BRIDGE: int = 3  # Walkable, no grass, not counted.

## Eaten grass grows back up to this share of full height.
@export var regrow_cap: float = 0.3
@export var regrow_per_second: float = 0.002

var data: FieldData
var field_name: String = "Backyard patch"
var cols: int = 100
var rows: int = 70
var cell_size: float = 8.0
var grass_height: float = 1.0
## The node that y-sorts goats; obstacles and apples go in it too.
var actors: Node2D
## Where the herd flag is planted (helpers favour grass near it), if any.
var flag_position: Vector2 = Vector2.ZERO
var has_flag: bool = false
## Openings in the fence, as [distance along the fence, half width]: the barn
## door, the gate and each trough's head gate. Set with set_fence_gaps().
var fence_gaps: Array = []

var grass: PackedFloat32Array = PackedFloat32Array()
var weed: PackedByteArray = PackedByteArray()  # 1 = weed
var dense: PackedByteArray = PackedByteArray()  # 1 = dense grass, 2 = flowerbed
var blocked: PackedByteArray = PackedByteArray()  # OPEN, ROCK, SOLID or BRIDGE
var cleared_count: int = 0
var clearable_count: int = 0
var weeds_left: int = 0
var obstacles: Array = []  # of Obstacle
var has_river: bool = false

var _ever_cleared: PackedByteArray = PackedByteArray()
var _water: PackedByteArray = PackedByteArray()
var _sand: PackedByteArray = PackedByteArray()
var _cell_chunk: PackedInt32Array = PackedInt32Array()
var _chunk_grass: PackedFloat32Array = PackedFloat32Array()  # edible non-weed grass
var _chunk_weed: PackedFloat32Array = PackedFloat32Array()
var _chunk_bonus: PackedFloat32Array = PackedFloat32Array()  # extra value from dense/flower
var _chunk_remaining: PackedInt32Array = PackedInt32Array()  # clearable cells not cleared yet
var _chunk_open_left: PackedInt32Array = PackedInt32Array()  # the same, minus cells under rocks
var _chunk_claims: PackedInt32Array = PackedInt32Array()  # helpers heading there
var _chunk_region: PackedInt32Array = PackedInt32Array()  # connected area id, -1 = solid
var _chunk_cols: int = 0
var _chunk_rows: int = 0
var _astar: AStarGrid2D
var _map_image: Image
var _map_texture: ImageTexture
var _terrain_image: Image
var _terrain_texture: ImageTexture
var _material: ShaderMaterial
var _dirty: bool = false
var _regrow_timer: float = 0.0
var _regrow_cursor: int = 0
var _finished: bool = false
var _highlight: float = 0.0
var _apples: Array = []
var _apple_timer: float = 4.0
var _golden_timer: float = 38.0
var _bridge_node: Bridge
var _rng := RandomNumberGenerator.new()
var seed_override: int = 0


func active_seed() -> int:
	return seed_override if seed_override != 0 else data.random_seed


## Call before adding the field to the scene.
func setup(field_data: FieldData, custom_seed: int = 0) -> void:
	data = field_data
	seed_override = custom_seed
	field_name = data.field_name
	cols = data.cols
	rows = data.rows
	cell_size = data.cell_size
	grass_height = data.grass_height
	has_river = data.river


func _ready() -> void:
	_rng.seed = active_seed()
	var count: int = cols * rows
	weed = _zeroed_bytes(count)
	dense = _zeroed_bytes(count)
	blocked = _zeroed_bytes(count)
	_water = _zeroed_bytes(count)
	_sand = _zeroed_bytes(count)
	_ever_cleared = _zeroed_bytes(count)
	grass.resize(count)
	grass.fill(grass_height)

	_generate_terrain()
	_generate_obstacles()
	_generate_weeds_and_dense()
	_reset_grass_and_counts()

	_chunk_cols = ceili(float(cols) / CHUNK)
	_chunk_rows = ceili(float(rows) / CHUNK)
	var chunk_count: int = _chunk_cols * _chunk_rows
	_chunk_grass.resize(chunk_count)
	_chunk_weed.resize(chunk_count)
	_chunk_bonus.resize(chunk_count)
	_chunk_remaining.resize(chunk_count)
	_chunk_open_left.resize(chunk_count)
	_chunk_claims.resize(chunk_count)
	_chunk_claims.fill(0)
	_chunk_region.resize(chunk_count)
	_cell_chunk.resize(count)
	for i in count:
		_cell_chunk[i] = _chunk_of_cell(i)
	_rebuild_chunks()
	_build_navigation()

	_map_image = Image.create_empty(cols, rows, false, Image.FORMAT_RGBA8)
	_terrain_image = Image.create_empty(cols, rows, false, Image.FORMAT_RGBA8)
	for i in count:
		_paint(i)
		_paint_terrain(i)
	_map_texture = ImageTexture.create_from_image(_map_image)
	_terrain_texture = ImageTexture.create_from_image(_terrain_image)

	_material = ShaderMaterial.new()
	_material.shader = GRASS_SHADER
	_material.set_shader_parameter("map_size", Vector2(cols, rows))
	_material.set_shader_parameter("terrain_map", _terrain_texture)
	_material.set_shader_parameter("colorblind", Settings.colorblind)
	var sprite := Sprite2D.new()
	sprite.texture = _map_texture
	sprite.centered = false
	sprite.scale = Vector2(cell_size, cell_size)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	sprite.material = _material
	sprite.show_behind_parent = true
	add_child(sprite)
	Settings.changed.connect(_on_settings_changed)
	if Game.stat("bridge") >= 1.0:
		build_bridge()


func _exit_tree() -> void:
	for obstacle: Obstacle in obstacles:
		if is_instance_valid(obstacle):
			obstacle.queue_free()
	for apple: Apple in _apples:
		if is_instance_valid(apple):
			apple.queue_free()
	if is_instance_valid(_bridge_node):
		_bridge_node.queue_free()


func _process(delta: float) -> void:
	# Regrowth runs over a quarter of the field every 0.25 s, so large
	# fields never stall a frame.
	_regrow_timer += delta
	if _regrow_timer >= 0.25:
		_regrow_timer = 0.0
		var passes: int = 1 + (Game.yard_machine_level("seeder") if Game.mill_power_efficiency() >= 0.5 else 0)
		for _rp in passes:
			_regrow_slice(grass.size() / 4 + 1)
	if data.trees > 0:
		_apple_timer -= delta
		if _apple_timer <= 0.0:
			_apple_timer = randf_range(4.0, 8.0)
			_drop_apple()
	elif not _finished:
		_golden_timer -= delta
		if _golden_timer <= 0.0:
			_golden_timer = randf_range(35.0, 60.0) if Game.total_stars() >= 6 else randf_range(50.0, 80.0)
			_drop_golden_snack()
	# The missed-spot glow fades in once the field is 95% cleared.
	var want_glow: float = 1.0 if cleared_fraction() >= 0.95 and not _finished else 0.0
	if not is_equal_approx(_highlight, want_glow):
		_highlight = move_toward(_highlight, want_glow, delta)
		_material.set_shader_parameter("highlight", _highlight)
	if _dirty:
		_map_texture.update(_map_image)
		_dirty = false


func _draw() -> void:
	# Soft scalloped organic meadow border instead of a rigid rectangular frame
	var area: Vector2 = field_size()
	for b_i in 24:
		var bx: float = lerpf(0.0, area.x, float(b_i) / 23.0)
		draw_circle(Vector2(bx, -6.0 + sin(float(b_i) * 1.7) * 3.0), 14.0, Color(0.32, 0.52, 0.25, 0.35))
		draw_circle(Vector2(bx, area.y + 6.0 + cos(float(b_i) * 1.5) * 3.0), 14.0, Color(0.32, 0.52, 0.25, 0.35))
	for b_j in 18:
		var by: float = lerpf(0.0, area.y, float(b_j) / 17.0)
		draw_circle(Vector2(-6.0 + cos(float(b_j) * 1.6) * 3.0, by), 14.0, Color(0.32, 0.52, 0.25, 0.35))
		draw_circle(Vector2(area.x + 6.0 + sin(float(b_j) * 1.4) * 3.0, by), 14.0, Color(0.32, 0.52, 0.25, 0.35))
	var out: float = Farm.FENCE_OUT
	_draw_fence_side(Vector2(-out, -out), Vector2.RIGHT, area.x + 2.0 * out, -out)
	_draw_fence_side(Vector2(area.x + out, -out), Vector2.DOWN, area.y + 2.0 * out, area.x - out)
	_draw_fence_side(Vector2(area.x + out, area.y + out), Vector2.LEFT, area.x + 2.0 * out, area.x + area.y - out)
	_draw_fence_side(Vector2(-out, area.y + out), Vector2.UP, area.y + 2.0 * out, 2.0 * area.x + area.y - out)
	if get_parent() != null and (get_parent().get("zelda_2d_mode") == true):
		# Two tall upright golden hay bales tucked cozily in the top-right corner of the pasture
		for bx: float in [area.x - 102.0, area.x - 52.0]:
			var bp := Vector2(bx, 56.0)
			draw_set_transform(bp + Vector2(3.0, 22.0), 0.0, Vector2(1.0, 0.45))
			draw_circle(Vector2.ZERO, 20.0, Color(0.14, 0.24, 0.10, 0.20))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			draw_texture_rect(BALE_TEX, Rect2(bp - Vector2(21.0, 38.0), Vector2(42.0, 68.0)), false)


func set_fence_gaps(gaps: Array) -> void:
	fence_gaps = gaps
	queue_redraw()


func _draw_fence_side(start: Vector2, direction: Vector2, length: float, start_p: float) -> void:
	var perimeter: float = perimeter_length()
	var holes: Array = []
	for gap: Array in fence_gaps:
		var s: float = fposmod(float(gap[0]) - start_p, perimeter)
		var half: float = float(gap[1])
		if s - half < length and s + half > 0.0:
			holes.append(Vector2(maxf(0.0, s - half), minf(length, s + half)))
	holes.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var across := Vector2(-direction.y, direction.x)
	var from: float = 0.0
	for hole: Vector2 in holes:
		if hole.x > from:
			_draw_rails(start, direction, across, from, hole.x)
		from = maxf(from, hole.y)
	if from < length:
		_draw_rails(start, direction, across, from, length)
	var posts: int = maxi(1, roundi(length / 50.0))
	for k in posts + 1:
		var s: float = length * k / posts
		var inside_hole: bool = false
		for hole: Vector2 in holes:
			if s > hole.x - 10.0 and s < hole.y + 10.0:
				inside_hole = true
		if not inside_hole:
			_draw_post(start + direction * s)
	# Sturdier posts either side of each opening.
	for hole: Vector2 in holes:
		for s: float in [hole.x, hole.y]:
			if s > 0.5 and s < length - 0.5:
				_draw_post(start + direction * s, 1.3)


func _draw_rails(start: Vector2, direction: Vector2, across: Vector2, from: float, to: float) -> void:
	for offset: float in [-4.0, 4.0]:
		_draw_rail(start + direction * from + across * offset, start + direction * to + across * offset)


# --- Basics -----------------------------------------------------------------------

func field_size() -> Vector2:
	return Vector2(cols, rows) * cell_size


func global_rect() -> Rect2:
	return Rect2(global_position, field_size())


## The nearest point inside the field, with a small margin from the fence.
func clamp_point(point: Vector2) -> Vector2:
	var rect: Rect2 = global_rect().grow(-8.0)
	return point.clamp(rect.position, rect.end)


func center() -> Vector2:
	return global_position + field_size() / 2.0


func cleared_fraction() -> float:
	if clearable_count <= 0:
		return 1.0
	return float(cleared_count) / float(clearable_count)


func is_finished() -> bool:
	return _finished


## True while weeds remain that the herd can't eat yet.
func weeds_blocking() -> bool:
	return weeds_left > 0 and Game.stat("eat_weeds") <= 0.0


## True while unsmashed rocks still hide grass.
func rocks_blocking() -> bool:
	for obstacle: Obstacle in obstacles:
		if obstacle.kind == "rock":
			return true
	return false


## True while the river cuts off grass and there's no bridge yet.
func river_blocking() -> bool:
	return has_river and Game.stat("bridge") < 1.0


func cell_at(world_pos: Vector2) -> int:
	var p: Vector2 = to_local(world_pos) / cell_size
	var x: int = floori(p.x)
	var y: int = floori(p.y)
	if x < 0 or y < 0 or x >= cols or y >= rows:
		return -1
	return y * cols + x


## Goats can stand here: inside the fence, not in water, sand or obstacles.
func is_walkable(world_pos: Vector2) -> bool:
	if not global_rect().grow(-6.0).has_point(world_pos):
		return false
	var i: int = cell_at(world_pos)
	return i >= 0 and (blocked[i] == OPEN or blocked[i] == BRIDGE)


## Moves from `from` towards `to`, sliding along obstacles instead of
## walking through them.
func move(from: Vector2, to: Vector2) -> Vector2:
	var goal: Vector2 = clamp_point(to)
	if is_walkable(goal):
		return goal
	var slide_x := Vector2(goal.x, from.y)
	if is_walkable(slide_x):
		return slide_x
	var slide_y := Vector2(from.x, goal.y)
	if is_walkable(slide_y):
		return slide_y
	return from


# --- Eating -----------------------------------------------------------------------

## Average edible grass inside a circle, as a share of full height. Goats
## use it to decide whether to keep munching here or walk on.
func density_at(world_pos: Vector2, radius: float, weeds_ok: bool) -> float:
	var cells: PackedInt32Array = _cells_in_circle(world_pos, radius)
	if cells.is_empty():
		return 0.0
	var total: float = 0.0
	for i in cells:
		if blocked[i] == OPEN and (weeds_ok or weed[i] == 0):
			total += grass[i]
	return total / cells.size() / grass_height


## Eats up to `budget` grass from the edible cells within `radius` of
## `world_pos`. Returns Vector2(grass eaten, its value): weeds, dense grass
## and flowerbeds are worth more.
func eat(world_pos: Vector2, radius: float, budget: float, weeds_ok: bool, weed_bonus: float) -> Vector2:
	if budget <= 0.0:
		return Vector2.ZERO
	var cells: PackedInt32Array = _cells_in_circle(world_pos, radius)
	var edible: PackedInt32Array = PackedInt32Array()
	var total: float = 0.0
	for i in cells:
		if grass[i] > 0.0 and blocked[i] == OPEN and (weeds_ok or weed[i] == 0):
			edible.append(i)
			total += grass[i]
	if total <= 0.0:
		return Vector2.ZERO

	# Take the same share from every cell, so the bite fades evenly.
	var snap: float = Game.stat("snap") * grass_height
	var weed_value: float = Game.stat("weed_value") * weed_bonus
	var dense_value: float = Game.stat("dense_value")
	var flower_value: float = Game.stat("flower_value")
	var share: float = minf(budget, total) / total
	var grass_eaten: float = 0.0
	var value: float = 0.0
	for i in edible:
		var before: float = grass[i]
		var after: float = before * (1.0 - share)
		if after < snap:
			after = 0.0
		grass[i] = after
		var eaten: float = before - after
		grass_eaten += eaten
		var chunk: int = _cell_chunk[i]
		if weed[i] == 1:
			_chunk_weed[chunk] = maxf(0.0, _chunk_weed[chunk] - eaten)
			value += eaten * weed_value
			if after == 0.0:
				weed[i] = 0  # This weed is gone for good.
				weeds_left -= 1
				Game.add_counter("weeds", 1.0)
		else:
			_chunk_grass[chunk] = maxf(0.0, _chunk_grass[chunk] - eaten)
			var multiplier: float = 1.0
			if dense[i] == 1:
				multiplier = dense_value
			elif dense[i] == 2:
				multiplier = flower_value
			value += eaten * multiplier
			_chunk_bonus[chunk] = maxf(0.0, _chunk_bonus[chunk] - eaten * (multiplier - 1.0))
		if after == 0.0 and _ever_cleared[i] == 0:
			_mark_cleared(i)
		_paint(i)
	_dirty = true

	if not _finished and cleared_count >= clearable_count:
		_finished = true
		field_cleared.emit()
	return Vector2(grass_eaten, value)


# --- Goat decisions ---------------------------------------------------------------

## The connected area a point belongs to (goats only aim for grass in their
## own area, so they never try to walk across the river without a bridge).
func region_at(world_pos: Vector2) -> int:
	var c: int = _chunk_at(world_pos)
	if c < 0:
		return -1
	if _chunk_region[c] >= 0:
		return _chunk_region[c]
	# Standing in a mostly blocked chunk: use the nearest open neighbour.
	var cx: int = c % _chunk_cols
	var cy: int = floori(float(c) / float(_chunk_cols))
	for radius in range(1, 4):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var nx: int = cx + dx
				var ny: int = cy + dy
				if nx >= 0 and ny >= 0 and nx < _chunk_cols and ny < _chunk_rows:
					var n: int = ny * _chunk_cols + nx
					if _chunk_region[n] >= 0:
						return _chunk_region[n]
	return -1


## Picks the best chunk for a helper to graze next, or -1. Looks nearby
## first, then anywhere. Considers grass, dense grass, leftovers, the herd
## flag and (with `spread`) where other helpers are already heading.
func pick_chunk(from: Vector2, region: int, spread: bool, picky: float, weeds_ok: bool) -> int:
	var c: int = _chunk_at(from)
	var cx: int = c % _chunk_cols if c >= 0 else 0
	var cy: int = floori(float(c) / float(_chunk_cols)) if c >= 0 else 0
	var best: int = -1
	if not has_flag:
		best = _best_chunk_in(cx - 12, cy - 12, cx + 12, cy + 12, from, region, spread, picky, weeds_ok)
	if best < 0:
		best = _best_chunk_in(0, 0, _chunk_cols - 1, _chunk_rows - 1, from, region, spread, picky, weeds_ok)
	return best


func claim_chunk(c: int) -> void:
	if c >= 0 and c < _chunk_claims.size():
		_chunk_claims[c] += 1


func release_chunk(c: int) -> void:
	if c >= 0 and c < _chunk_claims.size():
		_chunk_claims[c] = maxi(0, _chunk_claims[c] - 1)


## The grassiest edible cell in a chunk (dense grass first), as a world point.
func target_in_chunk(c: int, weeds_ok: bool) -> Vector2:
	var cx: int = c % _chunk_cols
	var cy: int = floori(float(c) / float(_chunk_cols))
	var best_amount: float = -1.0
	var best: Vector2 = _chunk_center(c)
	for y in range(cy * CHUNK, mini(rows, (cy + 1) * CHUNK)):
		for x in range(cx * CHUNK, mini(cols, (cx + 1) * CHUNK)):
			var i: int = y * cols + x
			if blocked[i] != OPEN or (weed[i] == 1 and not weeds_ok):
				continue
			var amount: float = grass[i] * (1.5 if dense[i] > 0 else 1.0) + randf() * 0.1
			if _ever_cleared[i] == 0:
				amount += 0.3 * grass_height
			if amount > best_amount:
				best_amount = amount
				best = global_position + (Vector2(x, y) + Vector2(0.5, 0.5)) * cell_size
	return best


## Centres of the nearest chunks that still have uncleared cells, for the
## Keen nose arrows.
func remaining_spots(from: Vector2, how_many: int) -> Array:
	var found: Array = []
	for c in _chunk_remaining.size():
		if _chunk_remaining[c] > 0:
			found.append([_chunk_center(c).distance_squared_to(from), c])
	found.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	var spots: Array = []
	for k in mini(how_many, found.size()):
		spots.append(_chunk_center(int(found[k][1])))
	return spots


## A path of world points from `from` to `to` around obstacles, or empty
## when the straight line is clear (or no path exists).
func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	if _line_is_clear(from, to):
		return points
	var start: int = _nearest_open_chunk(_chunk_at(from))
	var finish: int = _nearest_open_chunk(_chunk_at(to))
	if start < 0 or finish < 0:
		return points
	var start_id := Vector2i(start % _chunk_cols, floori(float(start) / float(_chunk_cols)))
	var finish_id := Vector2i(finish % _chunk_cols, floori(float(finish) / float(_chunk_cols)))
	var ids: Array[Vector2i] = _astar.get_id_path(start_id, finish_id)
	for id: Vector2i in ids:
		points.append(_chunk_center(id.y * _chunk_cols + id.x))
	return points


# --- Troughs on the fence -----------------------------------------------------------

func perimeter_length() -> float:
	var area: Vector2 = field_size()
	return 2.0 * (area.x + area.y)


## A point on the fence by distance along it (clockwise from the top-left
## corner): its trough centre, the drop point a goat's mouth goes to, and
## whether a trough there stands upright.
func perimeter_point(p: float) -> Dictionary:
	var area: Vector2 = field_size()
	var length: float = perimeter_length()
	var t: float = fposmod(p, length)
	var edge: Vector2
	var normal: Vector2
	if t < area.x:
		edge = Vector2(t, 0.0)
		normal = Vector2.UP
	elif t < area.x + area.y:
		edge = Vector2(area.x, t - area.x)
		normal = Vector2.RIGHT
	elif t < 2.0 * area.x + area.y:
		edge = Vector2(area.x - (t - area.x - area.y), area.y)
		normal = Vector2.DOWN
	else:
		edge = Vector2(0.0, area.y - (t - 2.0 * area.x - area.y))
		normal = Vector2.LEFT
	var inset: float = 10.0
	return {
		"edge": global_position + edge,
		"normal": normal,
		"center": global_position + edge + normal * Farm.TROUGH_OUT,
		"drop": global_position + edge - normal * inset,
		"vertical": normal == Vector2.LEFT or normal == Vector2.RIGHT,
	}


## The distance along the fence closest to a world point.
func project_to_perimeter(world_pos: Vector2) -> float:
	var area: Vector2 = field_size()
	var p: Vector2 = (world_pos - global_position).clamp(Vector2.ZERO, area)
	var to_top: float = p.y
	var to_right: float = area.x - p.x
	var to_bottom: float = area.y - p.y
	var to_left: float = p.x
	var nearest: float = minf(minf(to_top, to_right), minf(to_bottom, to_left))
	if nearest == to_top:
		return p.x
	if nearest == to_right:
		return area.x + p.y
	if nearest == to_bottom:
		return area.x + area.y + (area.x - p.x)
	return 2.0 * area.x + area.y + (area.y - p.y)


## Default trough spots: placed along the top-center-left and bottom fences so the
## Top-Left Corner stays dedicated to the Barn and the right side to the Cud Mill.
func default_trough_spots() -> Array:
	var area: Vector2 = field_size()
	return [
		area.x * 0.28,
		area.x + area.y + area.x * 0.50,
		area.x + area.y + area.x * 0.22,
		area.x + area.y + area.x * 0.78,
	]


# --- Rocks, apples, bridge ------------------------------------------------------

## The nearest rock within `reach` of a point, or null.
func rock_near(world_pos: Vector2, reach: float) -> Obstacle:
	var best: Obstacle = null
	var best_distance: float = INF
	for obstacle: Obstacle in obstacles:
		if obstacle.kind != "rock":
			continue
		var distance: float = obstacle.global_position.distance_to(world_pos) - obstacle.radius
		if distance <= reach and distance < best_distance:
			best = obstacle
			best_distance = distance
	return best


## Headbutts a rock. Returns true when it smashes, freeing the grass under it.
func hit_rock(rock: Obstacle, power: int) -> bool:
	var rock_pos: Vector2 = rock.global_position
	rock.hp -= power
	rock.hit()
	_spawn_rock_chips(rock_pos, rock.hp <= 0)
	if rock.hp > 0:
		return false
	obstacles.erase(rock)
	var center_cell: Vector2 = to_local(rock_pos) / cell_size
	var r: float = rock.radius / cell_size + 0.5
	for y in range(maxi(0, floori(center_cell.y - r)), mini(rows, ceili(center_cell.y + r) + 1)):
		for x in range(maxi(0, floori(center_cell.x - r)), mini(cols, ceili(center_cell.x + r) + 1)):
			var i: int = y * cols + x
			if blocked[i] == ROCK:
				blocked[i] = OPEN
				_paint(i)
	_dirty = true
	rock.queue_free()
	_rebuild_chunks()
	_build_navigation()
	Game.add_counter("rocks", 1.0)
	return true


func _spawn_rock_chips(at: Vector2, smashed: bool) -> void:
	if actors == null:
		return
	var chips := CPUParticles2D.new()
	chips.position = at + Vector2(0.0, -8.0)
	chips.emitting = true
	chips.one_shot = true
	chips.explosiveness = 0.92
	chips.amount = 18 if smashed else 8
	chips.lifetime = 0.55 if smashed else 0.38
	chips.direction = Vector2.UP
	chips.spread = 140.0
	chips.gravity = Vector2(0.0, 320.0)
	chips.initial_velocity_min = 60.0 if smashed else 35.0
	chips.initial_velocity_max = 150.0 if smashed else 85.0
	chips.scale_amount_min = 2.5
	chips.scale_amount_max = 5.5 if smashed else 4.0
	chips.color = Obstacle.ROCK
	actors.add_child(chips)
	chips.create_tween().tween_callback(chips.queue_free).set_delay(0.7)


## Eats an apple within `reach` of a mouth. Returns 0 (none), 1 (normal), or 2 (golden).
func eat_apple_near(mouth: Vector2, reach: float) -> int:
	for apple: Apple in _apples:
		if apple.global_position.distance_to(mouth) <= reach:
			var kind: int = 2 if apple.golden else 1
			_apples.erase(apple)
			apple.queue_free()
			Game.add_counter("apples", 1.0)
			return kind
	return 0


## The nearest apple within `max_distance`, or Vector2.INF.
func nearest_apple(from: Vector2, max_distance: float) -> Vector2:
	var best: Vector2 = Vector2.INF
	var best_distance: float = max_distance
	for apple: Apple in _apples:
		var distance: float = apple.global_position.distance_to(from)
		if distance < best_distance:
			best_distance = distance
			best = apple.global_position
	return best


## Builds the footbridge across the middle of the river.
func build_bridge() -> void:
	if not has_river or is_instance_valid(_bridge_node):
		return
	var y0: int = floori(rows / 2.0) - 3
	var x_min: int = cols
	var x_max: int = 0
	for y in range(y0, y0 + 7):
		for x in cols:
			var i: int = y * cols + x
			if _water[i] == 1:
				blocked[i] = BRIDGE
				x_min = mini(x_min, x)
				x_max = maxi(x_max, x)
	_build_navigation()
	_bridge_node = Bridge.new()
	_bridge_node.size = Vector2((x_max - x_min + 3) * cell_size, 7.0 * cell_size)
	_bridge_node.position = global_position + Vector2((x_min + x_max + 1) / 2.0, y0 + 3.5) * cell_size
	_bridge_node.z_index = -1
	if actors != null:
		actors.add_child(_bridge_node)


# --- Saving -------------------------------------------------------------------

func to_save() -> Dictionary:
	var rocks_left: Array = []
	for obstacle: Obstacle in obstacles:
		if obstacle.kind == "rock":
			rocks_left.append([obstacle.global_position, obstacle.hp])
	return {
		"cols": cols,
		"rows": rows,
		"grass": grass,
		"weed": weed,
		"blocked": blocked,
		"ever_cleared": _ever_cleared,
		"cleared_count": cleared_count,
		"weeds_left": weeds_left,
		"finished": _finished,
		"rocks_left": rocks_left,
	}


## Restores a saved field. Call after the field is in the scene.
func apply_save(state: Dictionary) -> void:
	if int(state.get("cols", 0)) != cols or int(state.get("rows", 0)) != rows:
		return  # Saved for a different field size, so start fresh.
	var count: int = cols * rows
	var saved_grass: PackedFloat32Array = state.get("grass", PackedFloat32Array())
	var saved_weed: PackedByteArray = state.get("weed", PackedByteArray())
	var saved_blocked: PackedByteArray = state.get("blocked", PackedByteArray())
	var saved_cleared: PackedByteArray = state.get("ever_cleared", PackedByteArray())
	if saved_grass.size() != count or saved_weed.size() != count or saved_blocked.size() != count or saved_cleared.size() != count:
		return
	grass = saved_grass
	weed = saved_weed
	blocked = saved_blocked
	_ever_cleared = saved_cleared
	cleared_count = int(state.get("cleared_count", 0))
	weeds_left = int(state.get("weeds_left", 0))
	_finished = bool(state.get("finished", false))
	# Remove rocks that were smashed, and restore cracks on the rest.
	var rocks_left: Array = state.get("rocks_left", [])
	for obstacle: Obstacle in obstacles.duplicate():
		if obstacle.kind != "rock":
			continue
		var still_there: bool = false
		for entry: Array in rocks_left:
			var spot: Vector2 = entry[0]
			if spot.distance_to(obstacle.global_position) < 1.0:
				still_there = true
				obstacle.hp = int(entry[1])
		if not still_there:
			obstacles.erase(obstacle)
			obstacle.queue_free()
	_rebuild_chunks()
	_build_navigation()
	for i in count:
		_paint(i)
	_map_texture.update(_map_image)
	if Game.stat("bridge") >= 1.0:
		build_bridge()


## Starts this field over: fresh grass, weeds and rocks.
func replant(new_seed: int = 0) -> void:
	if new_seed != 0:
		seed_override = new_seed
	_finished = false
	for obstacle: Obstacle in obstacles:
		obstacle.queue_free()
	obstacles = []
	for apple: Apple in _apples:
		if is_instance_valid(apple):
			apple.queue_free()
	_apples.clear()
	_rng.seed = active_seed()
	weed = _zeroed_bytes(cols * rows)
	dense = _zeroed_bytes(cols * rows)
	blocked = _zeroed_bytes(cols * rows)
	_water = _zeroed_bytes(cols * rows)
	_sand = _zeroed_bytes(cols * rows)
	_ever_cleared = _zeroed_bytes(cols * rows)
	grass.fill(grass_height)
	_generate_terrain()
	_generate_obstacles()
	_generate_weeds_and_dense()
	_reset_grass_and_counts()
	_chunk_claims.fill(0)
	_rebuild_chunks()
	_build_navigation()
	for i in grass.size():
		_paint(i)
		_paint_terrain(i)
	_map_texture.update(_map_image)
	_terrain_texture.update(_terrain_image)
	if is_instance_valid(_bridge_node):
		_bridge_node.queue_free()
	if Game.stat("bridge") >= 1.0:
		build_bridge()


## Recalculates chunk grass and bonus values after dense/flower upgrades change.
func refresh_bonuses() -> void:
	_rebuild_chunks()


# --- Generation -----------------------------------------------------------------

func _zeroed_bytes(count: int) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(count)
	bytes.fill(0)
	return bytes


func _generate_terrain() -> void:
	if data.river:
		# A wobbly river running top to bottom, two thirds of the way across.
		for y in rows:
			var middle: float = cols * 0.7 + 3.0 * sin(y * 0.08)
			for x in cols:
				if absf(x + 0.5 - middle) < 3.5:
					_set_solid(y * cols + x, "water")
	if data.pond:
		_blob(Vector2(cols * 0.56, rows * 0.45), Vector2(14.0, 9.0), "water")
	for k in data.bunkers:
		var spot: Vector2 = _random_spot(14.0, 8.0)
		_blob(spot, Vector2(_rng.randf_range(4.0, 7.0), _rng.randf_range(3.0, 5.0)), "sand")
	for k in data.flowerbeds:
		var spot: Vector2 = _random_spot(14.0, 8.0)
		var size := Vector2i(_rng.randi_range(8, 12), _rng.randi_range(5, 7))
		for y in range(int(spot.y), mini(rows - 2, int(spot.y) + size.y)):
			for x in range(int(spot.x), mini(cols - 2, int(spot.x) + size.x)):
				var i: int = y * cols + x
				if blocked[i] == OPEN:
					dense[i] = 2


func _blob(center_cell: Vector2, radii: Vector2, kind: String) -> void:
	for y in range(maxi(0, floori(center_cell.y - radii.y - 2)), mini(rows, ceili(center_cell.y + radii.y + 2))):
		for x in range(maxi(0, floori(center_cell.x - radii.x - 2)), mini(cols, ceili(center_cell.x + radii.x + 2))):
			var d := Vector2((x + 0.5 - center_cell.x) / radii.x, (y + 0.5 - center_cell.y) / radii.y)
			if d.length() + 0.12 * sin(x * 0.9 + y * 0.7) < 1.0:
				_set_solid(y * cols + x, kind)


func _set_solid(i: int, kind: String) -> void:
	blocked[i] = SOLID
	if kind == "water":
		_water[i] = 1
	elif kind == "sand":
		_sand[i] = 1


## A random cell away from the middle (where the herd starts), the fence
## and the trough spots.
func _random_spot(center_clearance: float, edge_margin: float) -> Vector2:
	var spot := Vector2.ZERO
	for attempt in 40:
		spot = Vector2(_rng.randf_range(edge_margin, cols - edge_margin), _rng.randf_range(edge_margin, rows - edge_margin))
		var from_center: float = spot.distance_to(Vector2(cols / 2.0, rows / 2.0))
		var near_trough: bool = absf(spot.y - rows / 2.0) < 10.0 and (spot.x < 16.0 or spot.x > cols - 16.0)
		near_trough = near_trough or (absf(spot.x - cols / 2.0) < 10.0 and (spot.y < 14.0 or spot.y > rows - 14.0))
		var i: int = int(spot.y) * cols + int(spot.x)
		if from_center > center_clearance and not near_trough and blocked[i] == OPEN:
			return spot
	return spot


func _generate_obstacles() -> void:
	var kinds: Array = []
	for k in data.rocks:
		kinds.append("rock")
	for k in data.trees:
		kinds.append("tree")
	for k in data.bushes:
		kinds.append("bush")
	for kind: String in kinds:
		var spot: Vector2 = _random_spot(16.0, 9.0)
		var too_close: bool = false
		for other: Obstacle in obstacles:
			if (other.position / cell_size).distance_to(spot) < 7.0:
				too_close = true
		if too_close:
			spot = _random_spot(16.0, 9.0)
		var obstacle := Obstacle.new()
		obstacle.kind = kind
		obstacle.radius = {"rock": 18.0, "tree": 20.0, "bush": 16.0}[kind]
		obstacle.hp = 3
		obstacle.max_hp = 3
		obstacle.position = global_position + spot * cell_size
		obstacles.append(obstacle)
		if actors != null:
			actors.add_child(obstacle)
		var r: float = obstacle.radius / cell_size
		for y in range(maxi(0, floori(spot.y - r)), mini(rows, ceili(spot.y + r) + 1)):
			for x in range(maxi(0, floori(spot.x - r)), mini(cols, ceili(spot.x + r) + 1)):
				if Vector2(x + 0.5, y + 0.5).distance_to(spot) <= r:
					var i: int = y * cols + x
					if blocked[i] == OPEN:
						blocked[i] = ROCK if kind == "rock" else SOLID


func _generate_weeds_and_dense() -> void:
	var count: int = cols * rows
	var s: int = active_seed()
	if data.weed_coverage > 0.0:
		_scatter(s, 0.07, data.weed_coverage, "weed")
	if data.dense_coverage > 0.0:
		_scatter(s + 101, 0.11, data.dense_coverage, "dense")
	weeds_left = 0
	for i in count:
		if blocked[i] != OPEN and blocked[i] != ROCK:
			weed[i] = 0
			dense[i] = 0
		if weed[i] == 1:
			weeds_left += 1


## Marks roughly `coverage` of the open cells as weeds or dense grass,
## in smooth noise clumps.
func _scatter(noise_seed: int, frequency: float, coverage: float, kind: String) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = noise_seed
	noise.frequency = frequency
	var values := PackedFloat32Array()
	values.resize(cols * rows)
	for i in values.size():
		values[i] = noise.get_noise_2d(i % cols, floori(float(i) / float(cols)))
	var sorted_values: PackedFloat32Array = values.duplicate()
	sorted_values.sort()
	var cutoff: int = clampi(int((1.0 - coverage) * sorted_values.size()), 0, sorted_values.size() - 1)
	var threshold: float = sorted_values[cutoff]
	for i in values.size():
		if values[i] <= threshold or blocked[i] != OPEN:
			continue
		if kind == "weed":
			weed[i] = 1
		elif weed[i] == 0 and dense[i] == 0:
			dense[i] = 1


func _reset_grass_and_counts() -> void:
	cleared_count = 0
	clearable_count = 0
	for i in grass.size():
		if blocked[i] == SOLID or blocked[i] == BRIDGE:
			grass[i] = 0.0
			_ever_cleared[i] = 1
		else:
			grass[i] = grass_height * (1.25 if dense[i] == 1 else 1.0)
			clearable_count += 1


# --- Chunks and navigation ------------------------------------------------------

func _rebuild_chunks() -> void:
	_chunk_grass.fill(0.0)
	_chunk_weed.fill(0.0)
	_chunk_bonus.fill(0.0)
	_chunk_remaining.fill(0)
	_chunk_open_left.fill(0)
	var dense_extra: float = Game.stat("dense_value") - 1.0
	var flower_extra: float = Game.stat("flower_value") - 1.0
	for i in grass.size():
		var c: int = _cell_chunk[i]
		if blocked[i] == OPEN:
			if weed[i] == 1:
				_chunk_weed[c] += grass[i]
			else:
				_chunk_grass[c] += grass[i]
				if dense[i] == 1:
					_chunk_bonus[c] += grass[i] * dense_extra
				elif dense[i] == 2:
					_chunk_bonus[c] += grass[i] * flower_extra
		if _ever_cleared[i] == 0 and (blocked[i] == OPEN or blocked[i] == ROCK):
			_chunk_remaining[c] += 1
			if blocked[i] == OPEN:
				_chunk_open_left[c] += 1


## Marks mostly-blocked chunks as solid for path-finding and works out which
## chunks connect to which (so the far side of the river is a separate area).
func _build_navigation() -> void:
	if _chunk_cols == 0:
		return
	var walkable_cells := PackedInt32Array()
	walkable_cells.resize(_chunk_cols * _chunk_rows)
	walkable_cells.fill(0)
	for i in blocked.size():
		if blocked[i] == OPEN or blocked[i] == BRIDGE:
			walkable_cells[_cell_chunk[i]] += 1
	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, _chunk_cols, _chunk_rows)
	_astar.cell_size = Vector2(CHUNK * cell_size, CHUNK * cell_size)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	var solid := PackedByteArray()
	solid.resize(_chunk_cols * _chunk_rows)
	for c in solid.size():
		var is_solid: bool = walkable_cells[c] * 2 < CHUNK * CHUNK
		solid[c] = 1 if is_solid else 0
		_astar.set_point_solid(Vector2i(c % _chunk_cols, floori(float(c) / float(_chunk_cols))), is_solid)
	# Flood fill connected areas.
	_chunk_region.fill(-1)
	var next_region: int = 0
	for start in solid.size():
		if solid[start] == 1 or _chunk_region[start] >= 0:
			continue
		var queue: Array = [start]
		_chunk_region[start] = next_region
		while not queue.is_empty():
			var c: int = queue.pop_back()
			var cx: int = c % _chunk_cols
			var cy: int = floori(float(c) / float(_chunk_cols))
			for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var nx: int = cx + step.x
				var ny: int = cy + step.y
				if nx < 0 or ny < 0 or nx >= _chunk_cols or ny >= _chunk_rows:
					continue
				var n: int = ny * _chunk_cols + nx
				if solid[n] == 0 and _chunk_region[n] < 0:
					_chunk_region[n] = next_region
					queue.append(n)
		next_region += 1


func _best_chunk_in(x0: int, y0: int, x1: int, y1: int, from: Vector2, region: int, spread: bool, picky: float, weeds_ok: bool) -> int:
	var per_chunk: float = float(CHUNK * CHUNK) * grass_height
	var late: bool = cleared_fraction() > 0.85
	var best_score: float = -INF
	var best: int = -1
	for cy in range(maxi(0, y0), mini(_chunk_rows, y1 + 1)):
		for cx in range(maxi(0, x0), mini(_chunk_cols, x1 + 1)):
			var c: int = cy * _chunk_cols + cx
			if region >= 0 and _chunk_region[c] != region:
				continue
			var amount: float = _chunk_grass[c] + (_chunk_weed[c] if weeds_ok else 0.0)
			if amount < 0.3 * grass_height:
				continue
			var spot: Vector2 = _chunk_center(c)
			var score: float = amount / per_chunk
			score += _chunk_bonus[c] / per_chunk * (0.6 + picky)
			if late and _chunk_open_left[c] > 0:
				# Near the end, the last uncleared spots beat regrown grass
				# by a long way, so the herd mops up instead of re-grazing.
				score += 2.0 + float(_chunk_open_left[c]) / float(CHUNK * CHUNK) * 0.8
			score -= spot.distance_to(from) / 500.0
			score -= float(_chunk_claims[c]) * (0.5 if spread else 0.12)
			if has_flag:
				var fd: float = spot.distance_to(flag_position)
				if fd < 260.0:
					score += 6.0
				else:
					score += 3.5 * maxf(0.0, 1.0 - fd / 800.0)
			score += randf() * 0.05
			if score > best_score:
				best_score = score
				best = c
	return best


func _line_is_clear(from: Vector2, to: Vector2) -> bool:
	var distance: float = from.distance_to(to)
	var steps: int = maxi(1, int(distance / (cell_size * 1.5)))
	for k in range(1, steps):
		if not is_walkable(from.lerp(to, float(k) / steps)):
			return false
	return true


func _nearest_open_chunk(c: int) -> int:
	if c < 0:
		return -1
	if _chunk_region[c] >= 0:
		return c
	var cx: int = c % _chunk_cols
	var cy: int = floori(float(c) / float(_chunk_cols))
	for radius in range(1, 5):
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				var nx: int = cx + dx
				var ny: int = cy + dy
				if nx >= 0 and ny >= 0 and nx < _chunk_cols and ny < _chunk_rows:
					var n: int = ny * _chunk_cols + nx
					if _chunk_region[n] >= 0:
						return n
	return -1


func _chunk_at(world_pos: Vector2) -> int:
	var p: Vector2 = to_local(world_pos) / (cell_size * CHUNK)
	var cx: int = clampi(floori(p.x), 0, _chunk_cols - 1)
	var cy: int = clampi(floori(p.y), 0, _chunk_rows - 1)
	return cy * _chunk_cols + cx


func _chunk_of_cell(i: int) -> int:
	var x: int = i % cols
	var y: int = floori(float(i) / float(cols))
	return floori(float(y) / CHUNK) * _chunk_cols + floori(float(x) / CHUNK)


func _chunk_center(c: int) -> Vector2:
	var cx: int = c % _chunk_cols
	var cy: int = floori(float(c) / float(_chunk_cols))
	var cell_pos := Vector2((cx + 0.5) * CHUNK, (cy + 0.5) * CHUNK)
	return global_position + cell_pos * cell_size


func _cells_in_circle(world_pos: Vector2, radius: float) -> PackedInt32Array:
	var cells: PackedInt32Array = PackedInt32Array()
	var p: Vector2 = to_local(world_pos) / cell_size
	var r: float = radius / cell_size
	var x0: int = maxi(0, floori(p.x - r))
	var x1: int = mini(cols - 1, floori(p.x + r))
	var y0: int = maxi(0, floori(p.y - r))
	var y1: int = mini(rows - 1, floori(p.y + r))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dx: float = x + 0.5 - p.x
			var dy: float = y + 0.5 - p.y
			if dx * dx + dy * dy <= r * r:
				cells.append(y * cols + x)
	return cells


func _mark_cleared(i: int) -> void:
	_ever_cleared[i] = 1
	cleared_count += 1
	_chunk_remaining[_cell_chunk[i]] -= 1
	_chunk_open_left[_cell_chunk[i]] -= 1


# --- Regrowth, apples, painting ------------------------------------------------------

func _regrow_slice(how_many: int) -> void:
	var growth: float = regrow_per_second * grass_height * Game.stat("regrow_mult") * Game.weather_regrow
	var cap: float = regrow_cap * grass_height
	var dense_extra: float = Game.stat("dense_value") - 1.0
	var flower_extra: float = Game.stat("flower_value") - 1.0
	var count: int = grass.size()
	for k in how_many:
		var i: int = _regrow_cursor
		_regrow_cursor = (_regrow_cursor + 1) % count
		if blocked[i] == OPEN and grass[i] < cap:
			var before: float = grass[i]
			grass[i] = minf(cap, before + growth)
			var added: float = grass[i] - before
			var c: int = _cell_chunk[i]
			if weed[i] == 1:
				_chunk_weed[c] += added
			else:
				_chunk_grass[c] += added
				if dense[i] == 1:
					_chunk_bonus[c] += added * dense_extra
				elif dense[i] == 2:
					_chunk_bonus[c] += added * flower_extra
			_paint(i)
			_dirty = true


func _drop_apple() -> void:
	if _apples.size() >= data.trees * 2 or actors == null:
		return
	var trees: Array = []
	for obstacle: Obstacle in obstacles:
		if obstacle.kind == "tree":
			trees.append(obstacle)
	if trees.is_empty():
		return
	var tree: Obstacle = trees.pick_random()
	var golden_chance: float = 0.24 if Game.total_stars() >= 6 else 0.12
	for attempt in 8:
		var spot: Vector2 = tree.global_position + Vector2.from_angle(randf() * TAU) * randf_range(28.0, 52.0)
		if is_walkable(spot):
			var apple := Apple.new()
			apple.golden = randf() < golden_chance
			apple.position = spot
			actors.add_child(apple)
			_apples.append(apple)
			return


func _drop_golden_snack() -> void:
	if _apples.size() >= 2 or actors == null:
		return
	for attempt in 10:
		var cell: Vector2 = _random_spot(12.0, 8.0)
		var spot: Vector2 = global_position + cell * cell_size
		if is_walkable(spot):
			var apple := Apple.new()
			apple.golden = true
			apple.position = spot
			actors.add_child(apple)
			_apples.append(apple)
			return


## Map pixel: red = grass (share of full height), green = weed,
## blue = dense (0.5) or flowerbed (1), alpha = not cleared yet.
func _paint(i: int) -> void:
	var x: int = i % cols
	var y: int = floori(float(i) / float(cols))
	var remaining: float = 1.0 if _ever_cleared[i] == 0 and blocked[i] != SOLID else 0.0
	var visible_grass: float = 0.0 if blocked[i] == ROCK else minf(1.0, grass[i] / grass_height)
	_map_image.set_pixel(x, y, Color(visible_grass, float(weed[i]), dense[i] * 0.5, remaining))


func _paint_terrain(i: int) -> void:
	var x: int = i % cols
	var y: int = floori(float(i) / float(cols))
	_terrain_image.set_pixel(x, y, Color(float(_water[i]), float(_sand[i]), 1.0 if dense[i] == 2 else 0.0, 1.0))


func _on_settings_changed() -> void:
	_material.set_shader_parameter("colorblind", Settings.colorblind)


func _draw_rail(from: Vector2, to: Vector2) -> void:
	# Soft diagonal ground shadow cast by the lineless fence rail
	draw_line(from + Vector2(3.0, 6.0), to + Vector2(3.0, 6.0), Color(0.14, 0.24, 0.10, 0.20), 6.0, true)
	# Warm lineless timber rail + sunlit top edge (Untitled Goose Game style)
	draw_line(from + Vector2(0.0, 1.5), to + Vector2(0.0, 1.5), Color(0.64, 0.44, 0.27), 5.0, true)
	draw_line(from, to, Color(0.75, 0.54, 0.35), 4.2, true)
	draw_line(from - Vector2(0.0, 1.1), to - Vector2(0.0, 1.1), Color(0.84, 0.64, 0.44), 1.8, true)


func _draw_post(at: Vector2, size: float = 1.0) -> void:
	# Soft diagonal ground shadow
	draw_circle(at + Vector2(4.0, 6.0) * size, 7.8 * size, Color(0.14, 0.24, 0.10, 0.22))
	# Warm lineless upright timber post
	var w: float = 13.0 * size
	var h: float = 18.0 * size
	var body := Rect2(at + Vector2(-w * 0.5, -h * 0.68), Vector2(w, h))
	draw_rect(body, Color(0.62, 0.42, 0.26))
	draw_rect(Rect2(body.position, Vector2(body.size.x * 0.65, body.size.y)), Color(0.74, 0.53, 0.34))
	# Sunlit post cap on top
	var cap := Rect2(body.position + Vector2(-1.0 * size, -2.5 * size), Vector2(w + 2.0 * size, 7.0 * size))
	draw_rect(cap, Color(0.75, 0.54, 0.35))
	draw_rect(Rect2(cap.position + Vector2(1.5 * size, 1.2 * size), Vector2(cap.size.x - 3.0 * size, 3.0 * size)), Color(0.85, 0.65, 0.45))
