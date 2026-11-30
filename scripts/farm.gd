## The farm around the field: mown lawn, the cart track, the farmhouse, trees
## and hay bales, the gate to the next field, and glimpses of the fields
## either side. It makes the fence read as one paddock in a bigger world.
## The barn is its own node (barn.gd) so it can sit above the carts.
class_name Farm
extends Node2D

## Distances outwards from the field's edge.
const FENCE_OUT: float = 14.0
const TROUGH_OUT: float = 18.0
const TRACK_OUT: float = 160.0
const TRACK_WIDTH: float = 32.0
## Where the barn door and the gate are, as a share of their fence side.
const BARN_AT: float = 0.50  # centered on top fence leading to Barn
const GATE_AT: float = 0.85  # down the right fence (bottom-right of perimeter)
const BARN_HALF_GAP: float = 92.0
const GATE_HALF_GAP: float = 34.0
## How much farm to keep in view around the field when it's framed whole
## (left, top, right, bottom). Frames the Top-Left Barn Corner and spaced-out Equipment Perimeter.
const VIEW_MARGIN: Array = [230.0, 296.0, 340.0, 96.0]
const GROUND_SHADER: Shader = preload("res://shaders/ground.gdshader")
const TREE_1_TEX: Texture2D = preload("res://assets/world/tree_1.svg")
const TREE_2_TEX: Texture2D = preload("res://assets/world/tree_2.svg")
const BUSH_TEX: Texture2D = preload("res://assets/world/bush.svg")
const BALE_TEX: Texture2D = preload("res://assets/world/hay_bale.svg")

const DIRT := Color(0.81, 0.70, 0.55)
const DIRT_DARK := Color(0.68, 0.56, 0.42)
const WOOD_DARK := Color(0.42, 0.30, 0.20)
const WOOD := Color(0.64, 0.48, 0.33)
const WOOD_LIGHT := Color(0.77, 0.61, 0.45)
const LEAF_DARK := Color(0.24, 0.38, 0.25)
const LEAF := Color(0.34, 0.50, 0.32)
const LEAF_LIGHT := Color(0.46, 0.61, 0.40)
const HAY := Color(0.86, 0.73, 0.42)
const HAY_DARK := Color(0.70, 0.56, 0.30)
const WALL := Color(0.95, 0.90, 0.78)
const WALL_SHADE := Color(0.84, 0.77, 0.64)
const ROOF := Color(0.66, 0.33, 0.26)
const ROOF_DARK := Color(0.50, 0.23, 0.19)
const WINDOW := Color(0.55, 0.74, 0.86)
const LUSH := Color(0.50, 0.73, 0.32)
const LUSH_DARK := Color(0.36, 0.60, 0.26)
const STUBBLE := Color(0.70, 0.74, 0.46)
const STUBBLE_DARK := Color(0.60, 0.65, 0.38)
const SHADOW := Color(0.0, 0.0, 0.0, 0.18)
const SIGN_TEXT := Color(0.30, 0.20, 0.12)

## Field size in pixels.
var area: Vector2 = Vector2(800.0, 560.0)
## True once the gate to the next field is open.
var gate_open: bool = false
var next_name: String = ""
var prev_name: String = ""

var _trees: Array = []  # [position, radius, tint]
var _bushes: Array = []  # [position, radius]
var _bales: Array = []  # [position, upright]
var _flowers: Array = []  # [position, colour]
var _house: Rect2  # The house walls (the roof sits above).
var _next_plot: Rect2
var _prev_plot: Rect2
var _gate_swing: float = 0.0  # 0 = shut, 1 = wide open
var _arrow: GateArrow
var _rng := RandomNumberGenerator.new()


## A pulsing arrow on the path once the gate is open (its own node, so the
## rest of the farm isn't redrawn every frame).
class GateArrow extends Node2D:
	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var pulse: float = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.006)
		var nudge: float = 6.0 * sin(Time.get_ticks_msec() * 0.006)
		var tip := Vector2(nudge, 0.0)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-24.0, -15.0), tip + Vector2(-24.0, 15.0)]), Color(1.0, 0.92, 0.5, pulse))


func _ready() -> void:
	# The lawn: one huge rectangle with a world-space shader, behind everything.
	var ground := ColorRect.new()
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.show_behind_parent = true
	var ground_material := ShaderMaterial.new()
	ground_material.shader = GROUND_SHADER
	ground.material = ground_material
	ground.position = Vector2(-4000.0, -4000.0)
	ground.size = Vector2(8000.0, 8000.0) + area
	ground.name = "Ground"
	add_child(ground)
	_arrow = GateArrow.new()
	_arrow.visible = false
	add_child(_arrow)


## Lays the farm out around a field (call after the field is built).
func setup(field: Field, index: int) -> void:
	area = field.field_size()
	position = field.position
	next_name = (Fields.ALL[index + 1] as FieldData).field_name if index + 1 < Fields.ALL.size() else ""
	prev_name = (Fields.ALL[index - 1] as FieldData).field_name if index > 0 else ""
	var ground: ColorRect = get_node_or_null("Ground")
	if ground != null:
		ground.size = Vector2(8000.0, 8000.0) + area
	_rng.seed = field.data.random_seed * 7919 + 17
	_layout()
	_arrow.position = Vector2(area.x + TRACK_OUT + 56.0, area.y * GATE_AT)
	queue_redraw()


func _process(delta: float) -> void:
	_water_anim += delta
	var goal: float = 1.0 if gate_open else 0.0
	if not is_equal_approx(_gate_swing, goal):
		_gate_swing = move_toward(_gate_swing, goal, delta * 1.6)
	_arrow.visible = next_name != "" and _gate_swing > 0.5
	queue_redraw()


# --- Positions other scripts need ------------------------------------------------

## The part of the world to frame when showing the whole field.
func view_rect() -> Rect2:
	var left: float = VIEW_MARGIN[0]
	var top: float = VIEW_MARGIN[1]
	return Rect2(position + Vector2(-left, -top), area + Vector2(left + float(VIEW_MARGIN[2]), top + float(VIEW_MARGIN[3])))


## How far the camera may wander when following your goat.
func world_rect() -> Rect2:
	return Rect2(position + Vector2(-620.0, -300.0), area + Vector2(1240.0, 560.0))


## Where the Barn stands: centered on the top fence in clean 2D mode, or top-left corner in legacy mode.
func barn_door() -> Vector2:
	if get_parent() != null and (get_parent().get("zelda_2d_mode") == true):
		return position + Vector2(area.x * BARN_AT, 0.0)
	return position + Vector2(-96.0, -42.0)


## Where the gate to the next field is (world position, on the fence line).
func gate_point() -> Vector2:
	return position + Vector2(area.x, area.y * GATE_AT)


## Fence openings for Field.set_fence_gaps(): the barn door and the gate.
func fence_gaps() -> Array:
	return [[area.x * BARN_AT, BARN_HALF_GAP], [area.x + area.y * GATE_AT, GATE_HALF_GAP]]


## Distance along the fence of the barn door, top-right equipment strip, right equipment strip,
## gate, and left Barn corner, so troughs place cleanly away from the Barn corner.
func reserved_spots() -> Array:
	return [
		[area.x * BARN_AT, BARN_HALF_GAP + 92.0],
		[area.x * 0.66, area.x * 0.32],
		[area.x + area.y * 0.40, area.y * 0.40],
		[area.x + area.y * GATE_AT, GATE_HALF_GAP + 65.0],
		[2.0 * area.x + area.y + area.y * 0.50, area.y * 0.52],
	]


static func track_length(size: Vector2) -> float:
	return 2.0 * (size.x + size.y) + TAU * TRACK_OUT


## A point on the cart track, `u` pixels along it clockwise from the top-left
## corner: {"position" (local), "angle" (direction of travel), "p" (the
## matching distance along the fence, for emptying troughs)}.
static func track_point(size: Vector2, u: float) -> Dictionary:
	var t: float = TRACK_OUT
	var quarter: float = PI * t / 2.0
	var s: float = fposmod(u, track_length(size))
	if s < size.x:
		return {"position": Vector2(s, -t), "angle": 0.0, "p": s}
	s -= size.x
	if s < quarter:
		var a: float = -PI / 2.0 + s / t
		return {"position": Vector2(size.x, 0.0) + Vector2.from_angle(a) * t, "angle": a + PI / 2.0, "p": size.x}
	s -= quarter
	if s < size.y:
		return {"position": Vector2(size.x + t, s), "angle": PI / 2.0, "p": size.x + s}
	s -= size.y
	if s < quarter:
		var a: float = s / t
		return {"position": size + Vector2.from_angle(a) * t, "angle": a + PI / 2.0, "p": size.x + size.y}
	s -= quarter
	if s < size.x:
		return {"position": Vector2(size.x - s, size.y + t), "angle": PI, "p": size.x + size.y + s}
	s -= size.x
	if s < quarter:
		var a: float = PI / 2.0 + s / t
		return {"position": Vector2(0.0, size.y) + Vector2.from_angle(a) * t, "angle": a + PI / 2.0, "p": 2.0 * size.x + size.y}
	s -= quarter
	if s < size.y:
		return {"position": Vector2(-t, size.y - s), "angle": -PI / 2.0, "p": 2.0 * size.x + size.y + s}
	s -= size.y
	var corner: float = PI + s / t
	return {"position": Vector2.from_angle(corner) * t, "angle": corner + PI / 2.0, "p": 0.0}


# --- Layout ------------------------------------------------------------------------

func _layout() -> void:
	var t: float = TRACK_OUT
	var gate_y: float = area.y * GATE_AT
	_house = Rect2(Vector2(area.x + t + 70.0, maxf(150.0, area.y * 0.30)), Vector2(200.0, 86.0))
	var plot_top: float = minf(gate_y - 70.0, area.y * 0.56)
	_next_plot = Rect2(Vector2(area.x + t + 110.0, plot_top), Vector2(2600.0, area.y - plot_top + 1200.0))
	_prev_plot = Rect2(Vector2(-t - 120.0 - 2600.0, -1200.0), Vector2(2600.0, area.y * 0.62 + 1200.0))
	var barn_rect := Rect2(Vector2(-190.0, -275.0), Vector2(area.x + 250.0, 275.0))
	var right_equip_rect := Rect2(Vector2(area.x, -80.0), Vector2(420.0, area.y * 0.85 + 80.0))
	var keep_out: Array = [
		Rect2(Vector2.ZERO, area).grow(t + 34.0),
		barn_rect.grow(30.0),
		right_equip_rect.grow(30.0),
	]
	_trees.clear()
	_bushes.clear()
	_bales.clear()
	_flowers.clear()
	var region := Rect2(Vector2(-720.0, -460.0), area + Vector2(1440.0, 880.0))
	for attempt in 220:
		var spot := Vector2(_rng.randf_range(region.position.x, region.end.x), _rng.randf_range(region.position.y, region.end.y))
		var radius: float = _rng.randf_range(30.0, 48.0)
		if _blocked(spot, radius, keep_out) or _near(spot, _trees, 92.0):
			continue
		_trees.append([spot, radius, _rng.randf_range(-0.06, 0.06)])
	for attempt in 160:
		var side: int = _rng.randi_range(0, 3)
		var along: float = _rng.randf()
		var out: float = t + _rng.randf_range(40.0, 120.0)
		var spot: Vector2
		match side:
			0:
				spot = Vector2(along * area.x, -out)
			1:
				spot = Vector2(area.x + out, along * area.y)
			2:
				spot = Vector2(along * area.x, area.y + out)
			_:
				spot = Vector2(-out, along * area.y)
		var radius: float = _rng.randf_range(12.0, 20.0)
		if _blocked(spot, radius, keep_out) or _near(spot, _trees, 70.0) or _near(spot, _bushes, 46.0):
			continue
		_bushes.append([spot, radius])
		if _bushes.size() >= 14:
			break
	if get_parent() != null and (get_parent().get("zelda_2d_mode") == true):
		# Frame the fenced pasture cozily with pastel-green & warm-gold trees + top-right hay bales
		var framed_trees: Array = [
			[Vector2(area.x * 0.5 - 235.0, -82.0), 42.0, 0.04],
			[Vector2(area.x * 0.5 - 325.0, -104.0), 36.0, -0.04],
			[Vector2(area.x * 0.5 + 235.0, -82.0), 42.0, 0.04],
			[Vector2(-86.0, 86.0), 46.0, 0.04],
			[Vector2(-94.0, 265.0), 48.0, -0.04],
			[Vector2(-82.0, 445.0), 44.0, 0.04],
			[Vector2(area.x + 86.0, 96.0), 48.0, -0.04],
			[Vector2(area.x + 94.0, 275.0), 46.0, 0.04],
			[Vector2(area.x + 82.0, 455.0), 44.0, -0.04],
		]
		for ft: Array in framed_trees:
			_trees.append(ft)
		_bales.append([Vector2(area.x - 108.0, 46.0), true])
		_bales.append([Vector2(area.x - 54.0, 46.0), true])
	else:
		# Hay bales stacked cozily to the left of the corner barn.
		for spot: Vector2 in [Vector2(-232.0, -86.0), Vector2(-216.0, -52.0)]:
			_bales.append([spot, _rng.randf() < 0.5])
	for attempt in 40:
		var spot := Vector2(_rng.randf_range(region.position.x, region.end.x), _rng.randf_range(region.position.y, region.end.y))
		if _blocked(spot, 20.0, keep_out):
			continue
		var colours: Array = [Color(0.98, 0.95, 0.88), Color(0.98, 0.84, 0.36), Color(0.86, 0.58, 0.85)]
		_flowers.append([spot, colours[_rng.randi_range(0, colours.size() - 1)]])


func _blocked(spot: Vector2, radius: float, rects: Array) -> bool:
	for rect: Rect2 in rects:
		if rect.grow(radius).has_point(spot):
			return true
	return false


func _near(spot: Vector2, items: Array, distance: float) -> bool:
	for item: Array in items:
		if (item[0] as Vector2).distance_to(spot) < distance:
			return true
	return false


# --- Drawing -----------------------------------------------------------------------

var _water_anim: float = 0.0


func _draw_valley_hills_2d() -> void:
	# Soft rolling valley hills framing the pasture on all four sides so the farm sits in a cozy valley.
	var hill_far := Color(0.55, 0.72, 0.39)
	var hill_mid := Color(0.61, 0.77, 0.43)
	var hill_near := Color(0.67, 0.82, 0.47)
	var crest_hi := Color(0.76, 0.88, 0.54, 0.45)

	# North distant ridge behind the barn & top trees
	var north_far: Array = [
		[Vector2(-380.0, -165.0), 340.0, 140.0, hill_far],
		[Vector2(180.0, -185.0), 420.0, 155.0, hill_far],
		[Vector2(760.0, -170.0), 380.0, 145.0, hill_far],
		[Vector2(area.x + 280.0, -160.0), 360.0, 135.0, hill_far],
		[Vector2(-240.0, -130.0), 310.0, 115.0, hill_mid],
		[Vector2(310.0, -145.0), 330.0, 120.0, hill_mid],
		[Vector2(860.0, -135.0), 320.0, 118.0, hill_mid],
	]
	# West & East valley slopes
	var side_hills: Array = [
		[Vector2(-460.0, 120.0), 340.0, 260.0, hill_far],
		[Vector2(-420.0, 420.0), 320.0, 250.0, hill_mid],
		[Vector2(-370.0, area.y + 80.0), 310.0, 210.0, hill_near],
		[Vector2(area.x + 460.0, 140.0), 340.0, 260.0, hill_far],
		[Vector2(area.x + 410.0, 440.0), 320.0, 240.0, hill_mid],
		[Vector2(area.x + 360.0, area.y + 90.0), 300.0, 200.0, hill_near],
	]
	# South gentle foreground foothills
	var south_hills: Array = [
		[Vector2(-120.0, area.y + 260.0), 380.0, 150.0, hill_mid],
		[Vector2(area.x * 0.48, area.y + 285.0), 440.0, 165.0, hill_far],
		[Vector2(area.x + 140.0, area.y + 255.0), 380.0, 150.0, hill_mid],
	]

	for grp: Array in [north_far, side_hills, south_hills]:
		for h: Array in grp:
			var c: Vector2 = h[0]
			var rx: float = h[1]
			var ry: float = h[2]
			var col: Color = h[3]
			draw_set_transform(c, 0.0, Vector2(1.0, ry / rx))
			draw_circle(Vector2.ZERO, rx, col)
			draw_arc(Vector2(0.0, -rx * 0.04), rx * 0.96, PI * 1.12, PI * 1.88, 28, crest_hi, 6.0, true)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	var clean_2d: bool = get_parent() != null and (get_parent().get("zelda_2d_mode") == true)
	if clean_2d:
		_draw_valley_hills_2d()
	else:
		_draw_water_and_gates_2d()
		_draw_track()
	for flower: Array in _flowers:
		_draw_flowers(flower[0], flower[1])
	for bush: Array in _bushes:
		_draw_bush(bush[0], bush[1])
	for bale: Array in _bales:
		_draw_bale(bale[0], bale[1])
	for tree: Array in _trees:
		_draw_tree(tree[0], tree[1], tree[2])
	_draw_gate()


func _draw_water_and_gates_2d() -> void:
	var ink := Color(0.16, 0.12, 0.10, 0.94)
	var shore_sand := Color(0.86, 0.78, 0.56, 0.92)
	var bank_moss := Color(0.28, 0.52, 0.24, 0.85)
	var cliff_top := Color(0.36, 0.62, 0.30, 0.96)
	var cliff_face := Color(0.56, 0.44, 0.34, 0.98)
	var cliff_shadow := Color(0.38, 0.28, 0.22, 0.98)
	var water_deep := Color(0.14, 0.58, 0.82, 0.96)
	var water_mid := Color(0.26, 0.74, 0.92, 0.94)
	var foam_col := Color(0.95, 0.99, 1.0, 0.92)
	var t: float = _water_anim

	# 0. Playful Sun-Dappled Meadow Patches, Wildflowers, Toadstools & Stepping-Stone Trails
	for mp_i in 16:
		var mp_pos := Vector2(sin(float(mp_i) * 1.9) * 780.0 + area.x * 0.5, cos(float(mp_i) * 2.3) * 560.0 + area.y * 0.5)
		draw_circle(mp_pos, 115.0 + float((mp_i * 37) % 70), Color(0.50, 0.78, 0.38, 0.28))
		draw_circle(mp_pos + Vector2(36.0, -24.0), 68.0, Color(0.64, 0.86, 0.44, 0.25))
		# Cute flower tuft & polka-dot toadstool
		var fl_p: Vector2 = mp_pos + Vector2(-42.0, 28.0)
		var fl_col: Color = [Color(1.0, 0.72, 0.82), Color(1.0, 0.90, 0.42), Color(0.78, 0.84, 1.0)][mp_i % 3]
		for pet_i in 5:
			var ang_p: float = float(pet_i) * TAU / 5.0
			draw_circle(fl_p + Vector2(cos(ang_p), sin(ang_p)) * 5.0, 4.0, fl_col)
		draw_circle(fl_p, 3.2, Color(1.0, 0.84, 0.24))
		if mp_i % 2 == 0:
			var sh_p: Vector2 = mp_pos + Vector2(48.0, 32.0)
			draw_rect(Rect2(sh_p + Vector2(-3.0, 0.0), Vector2(6.0, 8.0)), Color(0.98, 0.94, 0.86))
			draw_circle(sh_p, 8.0, ink)
			draw_circle(sh_p, 6.5, Color(0.96, 0.34, 0.38))
			draw_circle(sh_p + Vector2(-2.2, -1.5), 1.8, foam_col)
			draw_circle(sh_p + Vector2(2.4, -0.5), 1.5, foam_col)

	# Stepping-stone paths (Barn -> Bridge, Yard -> West Pass)
	for st_i in 14:
		var sy: float = lerpf(area.y + 52.0, area.y + 492.0, float(st_i) / 13.0)
		var sx: float = 32.0 + sin(float(st_i) * 1.4) * 10.0
		draw_circle(Vector2(sx, sy), 17.0, ink)
		draw_circle(Vector2(sx, sy), 14.5, Color(0.76, 0.70, 0.56))
		draw_circle(Vector2(sx - 3.0, sy - 3.0), 6.0, Color(0.86, 0.80, 0.66))
	for wx_i in 10:
		var wx: float = lerpf(-64.0, -446.0, float(wx_i) / 9.0)
		var wy: float = -104.0 + sin(float(wx_i) * 1.3) * 9.0
		draw_circle(Vector2(wx, wy), 16.0, ink)
		draw_circle(Vector2(wx, wy), 13.5, Color(0.76, 0.70, 0.56))

	# 1. Mini Waterfall & Meandering Stream NE of Barn
	var mini_x: float = area.x * 0.35 + 160.0
	var mw_c := Vector2(mini_x, -544.0)
	draw_circle(mw_c + Vector2(0.0, 12.0), 66.0, ink)
	draw_circle(mw_c + Vector2(0.0, 12.0), 62.0, cliff_face)
	draw_circle(mw_c, 52.0, ink)
	draw_circle(mw_c, 48.0, cliff_top)
	var mini_pts := PackedVector2Array()
	for m_i in 12:
		var mu: float = float(m_i) / 11.0
		var my: float = lerpf(-522.0, -224.0, mu)
		var mx: float = mini_x + sin(mu * PI * 2.2) * 18.0
		mini_pts.append(Vector2(mx, my))
	draw_polyline(mini_pts, ink, 54.0, true)
	draw_polyline(mini_pts, shore_sand, 48.0, true)
	draw_polyline(mini_pts, water_deep, 36.0, true)
	draw_polyline(mini_pts, water_mid, 18.0, true)
	draw_circle(Vector2(mini_x, -490.0), 34.0, water_mid)
	for b_i in 5:
		var mu_b: float = fposmod(t * 0.32 + float(b_i) * 0.2, 1.0)
		var by: float = lerpf(-488.0, -230.0, mu_b)
		var bx: float = mini_x + sin(mu_b * PI * 2.2) * 18.0 + sin(t * 3.0 + float(b_i) * 2.1) * 5.0
		draw_circle(Vector2(bx, by), 5.0 + float(b_i % 2) * 2.0, foam_col)
	draw_circle(Vector2(mini_x, -492.0), 16.0 + sin(t * 6.0) * 3.0, foam_col)

	# 2. Big Waterfall & Meandering Stream West of Barn
	var bw_c := Vector2(-1088.0, -672.0)
	draw_circle(bw_c + Vector2(0.0, 18.0), 112.0, ink)
	draw_circle(bw_c + Vector2(0.0, 18.0), 106.0, cliff_shadow)
	draw_circle(bw_c + Vector2(0.0, 8.0), 98.0, cliff_face)
	draw_circle(bw_c, 84.0, cliff_top)
	var big_pts := PackedVector2Array()
	for bg_i in 14:
		var bu: float = float(bg_i) / 13.0
		var by_s: float = lerpf(-650.0, -256.0, bu)
		var bx_s: float = lerpf(-1088.0, -1040.0, bu) + sin(bu * PI * 2.4) * 28.0
		big_pts.append(Vector2(bx_s, by_s))
	draw_polyline(big_pts, ink, 96.0, true)
	draw_polyline(big_pts, shore_sand, 88.0, true)
	draw_polyline(big_pts, water_deep, 70.0, true)
	draw_polyline(big_pts, water_mid, 36.0, true)
	for b_i in 7:
		var bu_b: float = fposmod(t * 0.28 + float(b_i) * 0.14, 1.0)
		var by2: float = lerpf(-610.0, -264.0, bu_b)
		var bx2: float = lerpf(-1088.0, -1040.0, bu_b) + sin(bu_b * PI * 2.4) * 28.0 + sin(t * 3.5 + float(b_i)) * 9.0
		draw_circle(Vector2(bx2, by2), 7.5, foam_col)
	draw_circle(Vector2(-1084.0, -598.0), 32.0 + sin(t * 5.5) * 4.5, foam_col)

	# 3. Meandering Wide River South/SW + Storybook Bridge
	var riv_pts := PackedVector2Array()
	for r_s in 25:
		var ru: float = float(r_s) / 24.0
		var rx: float = lerpf(-1280.0, area.x + 800.0, ru)
		var ry: float = area.y + 448.0 + ru * 224.0 + sin(ru * PI * 3.2) * 34.0
		riv_pts.append(Vector2(rx, ry))
	draw_polyline(riv_pts, bank_moss, 146.0, true)
	draw_polyline(riv_pts, ink, 122.0, true)
	draw_polyline(riv_pts, shore_sand, 114.0, true)
	draw_polyline(riv_pts, water_deep, 94.0, true)
	draw_polyline(riv_pts, water_mid, 52.0, true)
	for r_i in 14:
		var u_r: float = fposmod(float(r_i) / 14.0 + t * 0.035, 1.0)
		var rx_f: float = lerpf(-1280.0, area.x + 800.0, u_r)
		var ry_f: float = area.y + 448.0 + u_r * 224.0 + sin(u_r * PI * 3.2) * 34.0
		var rp := Vector2(rx_f, ry_f)
		draw_line(rp + Vector2(-18.0, -6.0), rp + Vector2(18.0, 4.0), foam_col, 4.0, true)
	# Cute lily pads & pink lotus blossoms along the meandering riverbanks
	for lp_i in 8:
		var u_l: float = 0.14 + float(lp_i) * 0.10
		if absf(u_l - 0.63) < 0.06:
			continue
		var lx: float = lerpf(-1280.0, area.x + 800.0, u_l)
		var ly: float = area.y + 448.0 + u_l * 224.0 + sin(u_l * PI * 3.2) * 34.0
		var lp := Vector2(lx, ly + (26.0 if lp_i % 2 == 0 else -26.0))
		draw_circle(lp, 12.0, ink)
		draw_circle(lp, 10.0, Color(0.36, 0.76, 0.38))
		if lp_i % 2 == 0:
			draw_circle(lp + Vector2(2.0, -2.0), 5.0, Color(1.0, 0.72, 0.86))
			draw_circle(lp + Vector2(2.0, -2.0), 2.2, Color(1.0, 0.92, 0.44))

	var br_u: float = clampf((32.0 + 1280.0) / (area.x + 2080.0), 0.0, 1.0)
	var br_c := Vector2(32.0, area.y + 448.0 + br_u * 224.0 + sin(br_u * PI * 3.2) * 34.0)
	# Warm glowing lanterns on the bridge posts & barn path
	var lant_glow: float = 0.32 + 0.10 * sin(t * 3.2)
	for lp_off: Vector2 in [br_c + Vector2(-34.0, -56.0), br_c + Vector2(34.0, -56.0), Vector2(-42.0, -54.0)]:
		draw_circle(lp_off, 24.0, Color(1.0, 0.84, 0.42, lant_glow))
		draw_circle(lp_off, 5.5, ink)
		draw_circle(lp_off, 3.8, Color(1.0, 0.92, 0.54))
	if Game.bridge_built:
		draw_rect(Rect2(br_c - Vector2(40.0, 62.0), Vector2(80.0, 124.0)), ink)
		draw_rect(Rect2(br_c - Vector2(35.0, 57.0), Vector2(70.0, 114.0)), WOOD_DARK)
		draw_rect(Rect2(br_c - Vector2(28.0, 52.0), Vector2(56.0, 104.0)), WOOD)
		for p_y in range(-44, 48, 16):
			draw_line(br_c + Vector2(-28.0, float(p_y)), br_c + Vector2(28.0, float(p_y)), ink, 2.5)
	else:
		draw_rect(Rect2(br_c - Vector2(38.0, 60.0), Vector2(76.0, 30.0)), ink)
		draw_rect(Rect2(br_c - Vector2(34.0, 56.0), Vector2(68.0, 22.0)), WOOD)
		draw_rect(Rect2(br_c + Vector2(-38.0, 30.0), Vector2(76.0, 30.0)), ink)
		draw_rect(Rect2(br_c + Vector2(-34.0, 34.0), Vector2(68.0, 22.0)), WOOD)
		draw_line(br_c + Vector2(-20.0, -28.0), br_c + Vector2(-8.0, -10.0), WOOD, 7.0)
		draw_line(br_c + Vector2(16.0, 28.0), br_c + Vector2(4.0, 12.0), WOOD, 7.0)

	# Playful Inky Crane next to Bridge
	var cr_p := br_c + Vector2(56.0, -80.0)
	draw_rect(Rect2(cr_p - Vector2(18.0, 16.0), Vector2(36.0, 32.0)), ink)
	draw_rect(Rect2(cr_p - Vector2(14.0, 12.0), Vector2(28.0, 24.0)), Color(0.96, 0.74, 0.18))
	draw_line(cr_p, cr_p + Vector2(-34.0, 44.0), ink, 9.0, true)
	draw_line(cr_p, cr_p + Vector2(-34.0, 44.0), Color(0.96, 0.74, 0.18), 5.0, true)
	draw_circle(cr_p + Vector2(-34.0, 44.0), 6.0, Color(0.92, 0.28, 0.22))

	# New Field across the river (Organic Curved Clover Clearing)
	var nf_c := Vector2(-128.0, area.y + 912.0)
	var nf_pts := PackedVector2Array()
	for n_i in 24:
		var na: float = float(n_i) * TAU / 24.0
		var wobble: float = 1.0 + 0.08 * sin(na * 3.0 + 0.7) + 0.05 * cos(na * 5.0)
		nf_pts.append(nf_c + Vector2(cos(na) * 195.0 * wobble, sin(na) * 145.0 * wobble))
	draw_colored_polygon(nf_pts, Color(0.32, 0.66, 0.28) if Game.annex_field_unlocked else Color(0.36, 0.54, 0.28, 0.78))
	nf_pts.append(nf_pts[0])
	draw_polyline(nf_pts, ink, 10.0, true)
	draw_polyline(nf_pts, WOOD_DARK, 6.0, true)
	for fp_i in 12:
		var pt_f: Vector2 = nf_pts[fp_i * 2]
		draw_circle(pt_f, 7.0, ink)
		draw_circle(pt_f, 4.5, WOOD)

	# 4. Chunky Dirt Piles + Illustrated Bulldozers
	var dp_w := Vector2(-512.0, -128.0)
	if not Game.rockslide_cleared:
		for d_off: Array in [[Vector2.ZERO, 58.0, Color(0.56, 0.34, 0.20)], [Vector2(-20.0, 14.0), 36.0, Color(0.68, 0.42, 0.24)], [Vector2(20.0, -14.0), 32.0, Color(0.48, 0.28, 0.16)]]:
			draw_circle(dp_w + (d_off[0] as Vector2), float(d_off[1]) + 4.0, ink)
			draw_circle(dp_w + (d_off[0] as Vector2), float(d_off[1]), d_off[2] as Color)
	_draw_dozer_2d(dp_w + Vector2(82.0, 0.0), -1.0, ink)

	var dp_se := Vector2(area.x + 544.0, area.y + 352.0)
	if not Game.dirt_se_cleared:
		for d_off2: Array in [[Vector2.ZERO, 56.0, Color(0.56, 0.34, 0.20)], [Vector2(18.0, 12.0), 34.0, Color(0.68, 0.42, 0.24)]]:
			draw_circle(dp_se + (d_off2[0] as Vector2), float(d_off2[1]) + 4.0, ink)
			draw_circle(dp_se + (d_off2[0] as Vector2), float(d_off2[1]), d_off2[2] as Color)
	_draw_dozer_2d(dp_se + Vector2(-82.0, 0.0), 1.0, ink)


func _draw_dozer_2d(pos: Vector2, dir_x: float, ink: Color) -> void:
	# Treads, yellow body, cab window, and curved steel blade
	draw_rect(Rect2(pos + Vector2(-22.0, -19.0), Vector2(44.0, 38.0)), ink)
	draw_rect(Rect2(pos + Vector2(-19.0, -16.0), Vector2(38.0, 8.0)), Color(0.24, 0.24, 0.28))
	draw_rect(Rect2(pos + Vector2(-19.0, 8.0), Vector2(38.0, 8.0)), Color(0.24, 0.24, 0.28))
	draw_rect(Rect2(pos + Vector2(-16.0, -11.0), Vector2(32.0, 22.0)), Color(0.98, 0.76, 0.16))
	draw_rect(Rect2(pos + Vector2(-8.0, -7.0), Vector2(14.0, 14.0)), Color(0.66, 0.88, 0.96))
	var bx: float = dir_x * 23.0
	draw_rect(Rect2(pos + Vector2(bx - 5.0, -21.0), Vector2(10.0, 42.0)), ink)
	draw_rect(Rect2(pos + Vector2(bx - 3.0, -18.0), Vector2(6.0, 36.0)), Color(0.74, 0.78, 0.82))


func _draw_track() -> void:
	var t: float = TRACK_OUT
	var ctr: Vector2 = area * 0.5
	var rx: float = area.x * 0.5 + t
	var ry: float = area.y * 0.5 + t
	# Organic rounded-oval country lane with gentle meander instead of a rigid rectangle
	for pass_index in 4:
		var width: float = [TRACK_WIDTH + 10.0, TRACK_WIDTH + 4.0, TRACK_WIDTH - 2.0, 4.5][pass_index]
		var color: Color = [
			Color(0.22, 0.34, 0.18, 0.38),
			DIRT_DARK,
			DIRT,
			Color(0.50, 0.39, 0.27, 0.65),
		][pass_index]
		var offsets: Array = [0.0] if pass_index < 3 else [-7.5, 7.5]
		for offset: float in offsets:
			var pts := PackedVector2Array()
			for i in 65:
				var ang: float = float(i % 64) * TAU / 64.0
				# Superellipse (squircle) + gentle organic wobble
				var ca: float = cos(ang)
				var sa: float = sin(ang)
				var sx: float = signf(ca) * pow(absf(ca), 0.58)
				var sy: float = signf(sa) * pow(absf(sa), 0.58)
				var wob: float = sin(ang * 5.0 + 0.6) * 10.0 + cos(ang * 3.0) * 8.0
				pts.append(ctr + Vector2(sx * (rx + offset + wob), sy * (ry + offset + wob)))
			draw_polyline(pts, color, width, true)


func _draw_road() -> void:
	# A dirt path from the gate, across the track, to the next field.
	if next_name == "":
		return
	var y: float = area.y * GATE_AT
	var from := Vector2(area.x + FENCE_OUT, y)
	var to := Vector2(_next_plot.position.x + 10.0, y)
	draw_line(from, to, DIRT_DARK, 40.0)
	draw_line(from, to, DIRT, 34.0)


func _draw_plot(rect: Rect2, lush: bool) -> void:
	var view: Rect2 = Rect2(Vector2.ZERO, area).grow(760.0)
	var shown: Rect2 = rect.intersection(view)
	if shown.size.x <= 0.0 or shown.size.y <= 0.0:
		return
	var name_text: String = next_name if lush else prev_name
	if name_text == "":
		return
	draw_rect(shown, LUSH if lush else STUBBLE)
	# Tufts of tall grass next door, or neat mowing lines on the field you cleared.
	var step: float = 26.0 if lush else 44.0
	var y: float = shown.position.y + step * 0.5
	var row: int = 0
	while y < shown.end.y:
		var x: float = shown.position.x + (step * 0.5 if row % 2 == 0 else step)
		while x < shown.end.x:
			if lush:
				draw_line(Vector2(x - 4.0, y + 4.0), Vector2(x - 1.0, y - 6.0), LUSH_DARK, 2.0)
				draw_line(Vector2(x + 3.0, y + 4.0), Vector2(x + 2.0, y - 5.0), LUSH_DARK, 2.0)
			x += step
		if not lush:
			draw_line(Vector2(shown.position.x, y), Vector2(shown.end.x, y), STUBBLE_DARK, 10.0)
		y += step
		row += 1
	# Its fence, on the sides that face us.
	var top_left: Vector2 = rect.position
	var bottom_right: Vector2 = rect.end
	if lush:
		_draw_fence_line(Vector2(top_left.x, maxf(top_left.y, shown.position.y)), Vector2(top_left.x, shown.end.y), area.y * GATE_AT)
		_draw_fence_line(Vector2(top_left.x, top_left.y), Vector2(shown.end.x, top_left.y), INF)
	else:
		_draw_fence_line(Vector2(bottom_right.x, shown.position.y), Vector2(bottom_right.x, bottom_right.y), INF)
		_draw_fence_line(Vector2(shown.position.x, bottom_right.y), Vector2(bottom_right.x, bottom_right.y), INF)
	# A sign with the field's name.
	var sign_at: Vector2
	if lush:
		sign_at = Vector2(top_left.x + 120.0, top_left.y + 48.0)
	else:
		sign_at = Vector2(bottom_right.x - 140.0, bottom_right.y - 40.0)
	_draw_sign(sign_at, name_text if not lush else "Next: " + name_text, lush and not gate_open)


## A simple fence along a straight line, with an opening at `gap_y` (for
## vertical lines) when it isn't INF.
func _draw_fence_line(from: Vector2, to: Vector2, gap_y: float) -> void:
	var direction: Vector2 = (to - from).normalized()
	var length: float = from.distance_to(to)
	var across := Vector2(-direction.y, direction.x)
	var pieces: Array = [Vector2(0.0, length)]
	if gap_y != INF and absf(direction.x) < 0.1:
		var s: float = (gap_y - from.y) / direction.y
		pieces = [Vector2(0.0, s - 26.0), Vector2(s + 26.0, length)]
	for piece: Vector2 in pieces:
		if piece.y <= piece.x:
			continue
		for offset: float in [-4.0, 4.0]:
			var a: Vector2 = from + direction * piece.x + across * offset
			var b: Vector2 = from + direction * piece.y + across * offset
			draw_line(a + Vector2(1.5, 2.5), b + Vector2(1.5, 2.5), Color(0.16, 0.28, 0.12, 0.22), 4.0, true)
			draw_line(a, b, Color(0.76, 0.56, 0.36), 3.6, true)
		var posts: int = maxi(1, roundi((piece.y - piece.x) / 50.0))
		for k in posts + 1:
			var at: Vector2 = from + direction * lerpf(piece.x, piece.y, float(k) / posts)
			var pr := Rect2(at - Vector2(5.5, 6.5), Vector2(11.0, 13.0))
			draw_rect(Rect2(pr.position + Vector2(2.0, 3.0), pr.size), Color(0.16, 0.28, 0.12, 0.22))
			draw_rect(pr, Color(0.64, 0.45, 0.28))
			draw_rect(Rect2(pr.position, Vector2(pr.size.x, 5.0)), Color(0.82, 0.62, 0.42))


func _draw_sign(at: Vector2, text: String, locked: bool) -> void:
	var ink := Color(0.18, 0.13, 0.10, 0.92)
	var font: Font = UiStyle.BOLD_FONT
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 28.0
	var post := Rect2(at + Vector2(-3.5, 0.0), Vector2(7.0, 34.0))
	draw_rect(post, WOOD_DARK)
	draw_rect(post, ink, false, 1.8)
	var board := Rect2(at + Vector2(-width / 2.0, -30.0), Vector2(width, 32.0))
	draw_rect(Rect2(board.position + Vector2(3.0, 4.0), board.size), SHADOW)
	draw_rect(board, WOOD_DARK)
	draw_rect(board.grow(-3.0), WOOD_LIGHT)
	draw_rect(board, ink, false, 2.0)
	draw_string(font, board.position + Vector2(14.0, 22.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, SIGN_TEXT)
	if locked:
		var lock: Vector2 = board.end + Vector2(-2.0, -4.0)
		draw_arc(lock + Vector2(0.0, -8.0), 6.0, PI, TAU, 12, ink, 4.4, true)
		draw_arc(lock + Vector2(0.0, -8.0), 6.0, PI, TAU, 12, Color(0.45, 0.46, 0.50), 2.6, true)
		var lrect := Rect2(lock + Vector2(-8.0, -8.0), Vector2(16.0, 13.0))
		draw_rect(lrect, Color(0.90, 0.72, 0.26))
		draw_rect(lrect, ink, false, 1.8)


func _draw_gate() -> void:
	var ink := Color(0.18, 0.13, 0.10, 0.92)
	var hinge := Vector2(area.x + FENCE_OUT, area.y * GATE_AT - GATE_HALF_GAP)
	var length: float = GATE_HALF_GAP * 2.0
	var angle: float = PI / 2.0 - _gate_swing * PI * 0.42
	var direction: Vector2 = Vector2.from_angle(angle)
	var end: Vector2 = hinge + direction * length
	var across := Vector2(-direction.y, direction.x) * 5.0
	for offset: float in [-1.0, 1.0]:
		draw_line(hinge + across * offset, end + across * offset, ink, 7.0, true)
		draw_line(hinge + across * offset, end + across * offset, WOOD_LIGHT, 4.0, true)
	draw_line(hinge - across, end + across, ink, 6.0, true)
	draw_line(hinge - across, end + across, WOOD, 3.5, true)


func _draw_tree(at: Vector2, radius: float, tint: float) -> void:
	var base_y: float = radius * 0.68
	draw_set_transform(at + Vector2(6.0, base_y - 2.0), 0.0, Vector2(1.05, 0.42))
	draw_circle(Vector2.ZERO, radius * 1.05, SHADOW)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	var tex: Texture2D = TREE_1_TEX if tint >= 0.0 else TREE_2_TEX
	var w: float = radius * 2.75
	var h: float = w * (float(tex.get_height()) / float(tex.get_width()))
	var mod := Color(1.0 + tint * 0.6, 1.0 + tint * 0.5, 1.0 - tint * 0.3, 1.0)
	var sway: float = sin(_water_anim * 2.0 + at.x * 0.02 + at.y * 0.015) * 2.8
	draw_set_transform(at + Vector2(0.0, base_y), sway * 0.012, Vector2.ONE)
	draw_texture_rect(tex, Rect2(Vector2(-w * 0.5, -h * 0.94), Vector2(w, h)), false, mod)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_bush(at: Vector2, radius: float) -> void:
	draw_set_transform(at + Vector2(4.0, radius * 0.45), 0.0, Vector2(1.05, 0.42))
	draw_circle(Vector2.ZERO, radius * 1.12, SHADOW)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var w: float = radius * 2.55
	var h: float = w * (float(BUSH_TEX.get_height()) / float(BUSH_TEX.get_width()))
	var b_sway: float = sin(_water_anim * 2.4 + at.x * 0.03) * 0.04
	draw_set_transform(at, 0.0, Vector2(1.0 + b_sway, 1.0 - b_sway * 0.6))
	draw_texture_rect(BUSH_TEX, Rect2(Vector2(-w * 0.5, -h * 0.65), Vector2(w, h)), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_bale(at: Vector2, _upright: bool) -> void:
	draw_set_transform(at + Vector2(3.0, 8.0), 0.0, Vector2(1.0, 0.48))
	draw_circle(Vector2.ZERO, 25.0, SHADOW)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var w: float = 54.0
	var h: float = w * (float(BALE_TEX.get_height()) / float(BALE_TEX.get_width()))
	draw_texture_rect(BALE_TEX, Rect2(at + Vector2(-w * 0.5, -h * 0.62), Vector2(w, h)), false)


func _draw_flowers(at: Vector2, color: Color) -> void:
	for offset: Vector2 in [Vector2(-6.0, 0.0), Vector2(5.0, -4.0), Vector2(2.0, 6.0), Vector2(-2.0, -7.0)]:
		var p: Vector2 = at + offset
		draw_circle(p + Vector2(0.5, 1.0), 3.0, Color(0.16, 0.28, 0.14, 0.45))
		draw_circle(p, 2.6, color)
		draw_circle(p, 1.1, Color(0.98, 0.78, 0.24))


func _draw_house() -> void:
	var ink := Color(0.18, 0.13, 0.10, 0.92)
	var walls: Rect2 = _house
	var roof_height: float = 66.0
	# Shadow, walls with clapboard lines & stone foundation, roof, chimney.
	draw_rect(Rect2(walls.position + Vector2(10.0, 12.0), walls.size), SHADOW)
	draw_rect(walls, WALL)
	var cy: float = walls.position.y + 10.0
	while cy < walls.end.y - 12.0:
		draw_line(Vector2(walls.position.x + 2.0, cy), Vector2(walls.end.x - 2.0, cy), WALL_SHADE, 1.2)
		cy += 9.0
	draw_rect(Rect2(walls.position + Vector2(0.0, walls.size.y - 12.0), Vector2(walls.size.x, 12.0)), Color(0.58, 0.54, 0.49))
	draw_rect(walls, ink, false, 2.4)

	var chim := Rect2(walls.position + Vector2(walls.size.x * 0.7, -roof_height - 8.0), Vector2(20.0, 42.0))
	draw_rect(chim, ROOF_DARK)
	draw_rect(Rect2(chim.position - Vector2(2.0, 0.0), Vector2(24.0, 5.0)), ROOF)
	draw_rect(chim, ink, false, 2.0)

	var eave: float = 14.0
	var roof := PackedVector2Array([
		walls.position + Vector2(-eave, 2.0),
		walls.position + Vector2(walls.size.x * 0.16, -roof_height),
		walls.position + Vector2(walls.size.x * 0.84, -roof_height),
		walls.position + Vector2(walls.size.x + eave, 2.0),
	])
	draw_colored_polygon(roof, ROOF)
	for k in range(1, 5):
		var y: float = -roof_height * k / 5.0
		var inset: float = walls.size.x * 0.16 * k / 5.0
		draw_line(walls.position + Vector2(-eave + (eave + inset) * 0.92, y), walls.position + Vector2(walls.size.x + eave - (eave + inset) * 0.92, y), ROOF_DARK, 2.0)
	var roof_out := roof.duplicate()
	roof_out.append(roof[0])
	draw_polyline(roof_out, ink, 2.4, true)

	# Front door with step & brass knob, plus shuttered windows.
	var door := Rect2(walls.position + Vector2(walls.size.x * 0.43, walls.size.y - 52.0), Vector2(28.0, 52.0))
	draw_rect(door.grow(3.0), Color(0.98, 0.95, 0.89))
	draw_rect(door.grow(3.0), ink, false, 1.8)
	draw_rect(door, Color(0.48, 0.32, 0.21))
	draw_rect(door, ink, false, 1.8)
	draw_circle(door.position + Vector2(21.0, 27.0), 2.2, HAY)
	for x: float in [walls.size.x * 0.12, walls.size.x * 0.68]:
		var pane := Rect2(walls.position + Vector2(x, 18.0), Vector2(34.0, 30.0))
		# Green cottage shutters either side of the window.
		for sx: float in [pane.position.x - 9.0, pane.end.x + 2.0]:
			var sh := Rect2(Vector2(sx, pane.position.y - 1.0), Vector2(7.0, 32.0))
			draw_rect(sh, Color(0.28, 0.48, 0.32))
			draw_rect(sh, ink, false, 1.5)
		draw_rect(pane.grow(3.0), Color(0.99, 0.97, 0.92))
		draw_rect(pane.grow(3.0), ink, false, 1.8)
		draw_rect(pane, WINDOW)
		draw_line(pane.position + Vector2(4.0, 6.0), pane.position + Vector2(12.0, 14.0), Color(1.0, 1.0, 1.0, 0.45), 2.5, true)
		draw_line(pane.position + Vector2(17.0, 0.0), pane.position + Vector2(17.0, 30.0), Color(0.99, 0.97, 0.92), 2.2)
		draw_line(pane.position + Vector2(0.0, 15.0), pane.position + Vector2(34.0, 15.0), Color(0.99, 0.97, 0.92), 2.2)
		draw_rect(pane, ink, false, 1.6)
	# Rounded mailbox by the track.
	var box_at := Vector2(walls.position.x - 30.0, walls.end.y + 8.0)
	var post_r := Rect2(box_at + Vector2(-2.5, -6.0), Vector2(5.0, 24.0))
	draw_rect(post_r, WOOD_DARK)
	draw_rect(post_r, ink, false, 1.6)
	var mbox := Rect2(box_at + Vector2(-12.0, -18.0), Vector2(24.0, 14.0))
	draw_rect(mbox, Color(0.66, 0.70, 0.75))
	draw_rect(mbox, ink, false, 1.8)
	draw_rect(Rect2(box_at + Vector2(9.0, -25.0), Vector2(4.0, 11.0)), Color(0.88, 0.28, 0.24))
