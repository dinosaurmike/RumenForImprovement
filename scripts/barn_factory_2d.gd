## Cozy Mad-Science Barn Factory pipeline for 2D mode:
## - Side Profile Trough on the left fence where goats blarf in profile
## - Vertical elevator + horizontal conveyor carrying glowing cud up and into the Barn
## - Chugging Mad-Science Barn with chimney steam puffs
## - Output packager & pastel Farm Pickup Truck hauling packaged crates away for $
class_name BarnFactory2D
extends Node2D

var main: Node2D = null

var _belt_phase: float = 0.0
var _gear_angle: float = 0.0
var _chug_phase: float = 0.0
var _stamper_anim: float = 0.0

var _in_blobs: Array = []      # [{"t": float, "val": float, "helper": bool, "sz": float}]
var _processing: Array = []    # [{"timer": float, "val": float, "helper": bool}]
var _out_crates: Array = []    # [{"t": float, "val": float, "helper": bool, "stamped": bool}]
var _steam_puffs: Array = []   # [{"pos": Vector2, "vel": Vector2, "r": float, "life": float}]
var _popups: Array = []        # [{"pos": Vector2, "text": String, "life": float}]

var _truck_state: String = "parked"  # "parked", "leaving", "returning"
var _truck_offset_x: float = 0.0
var _truck_crates: Array = []        # [{"val": float, "helper": bool}]
var _truck_wait: float = 0.0
var _trough_splash: float = 0.0
var _trough_level: float = 0.0
var _overdrive_timer: float = 0.0
var _back_layer: Node2D = null


func _factory_tier() -> int:
	var lvls: int = 0
	for u: UpgradeData in Upgrades.ALL:
		lvls += Game.level_of(u.id)
	lvls += Game.total_stars()
	if lvls >= 12:
		return 3
	if lvls >= 7:
		return 2
	if lvls >= 3:
		return 1
	return 0


func trigger_overdrive() -> void:
	_overdrive_timer = 6.0
	var bp: Vector2 = main.barn.position if (main != null and main.barn != null) else Vector2(448.0, 12.0)
	_popups.append({
		"pos": bp + Vector2(0.0, -72.0),
		"text": "2x OVERDRIVE!",
		"life": 1.0,
	})


class BackMachineryLayer extends Node2D:
	var owner_factory: BarnFactory2D = null

	func _draw() -> void:
		if owner_factory != null:
			owner_factory._draw_back_machinery(self)


func setup(p_main: Node2D) -> void:
	main = p_main
	z_index = 22
	if main != null and main.barn != null:
		main.barn.z_index = 20
	_back_layer = BackMachineryLayer.new()
	_back_layer.owner_factory = self
	_back_layer.z_index = 18
	if main != null:
		main.add_child(_back_layer)


func trough_world_pos() -> Vector2:
	if main == null or main.field == null:
		return Vector2(-12.0, 250.0)
	var a: Vector2 = main.field.field_size()
	return Vector2(-12.0, a.y * 0.44)


func trough_perimeter_pos() -> float:
	if main == null or main.field == null:
		return 0.0
	var a: Vector2 = main.field.field_size()
	# Left edge runs bottom-to-top at end of perimeter: 2*a.x + a.y .. 2*a.x + 2*a.y
	return 2.0 * a.x + a.y + (a.y * (1.0 - 0.44))


func on_cud_landed(value: float, by_helper: bool) -> void:
	_trough_splash = 1.0
	_trough_level = minf(1.0, _trough_level + 0.55)
	_in_blobs.append({
		"t": 0.0,
		"val": maxf(1.0, value),
		"helper": by_helper,
		"sz": randf_range(6.0, 8.2),
	})


func flush_pending() -> void:
	var total: float = 0.0
	for b: Dictionary in _in_blobs:
		total += float(b["val"])
	for p: Dictionary in _processing:
		total += float(p["val"])
	for c: Dictionary in _out_crates:
		total += float(c["val"])
	for tc: Dictionary in _truck_crates:
		total += float(tc["val"])
	_in_blobs.clear()
	_processing.clear()
	_out_crates.clear()
	_truck_crates.clear()
	if total > 0.01:
		Game.add_cud(total, false)


func _belt_speed() -> float:
	var od: float = 2.0 if _overdrive_timer > 0.0 else 1.0
	return (0.42 + Game.stat("trough_drain") * 0.06) * od


func _process(delta: float) -> void:
	if main == null or not main.zelda_2d_mode or main.field == null:
		return

	_overdrive_timer = maxf(0.0, _overdrive_timer - delta)
	_trough_splash = maxf(0.0, _trough_splash - delta * 3.0)
	_trough_level = move_toward(_trough_level, 0.0, delta * 0.24)
	var active_work: bool = not _in_blobs.is_empty() or not _processing.is_empty() or not _out_crates.is_empty()
	var belt_spd: float = _belt_speed()
	_belt_phase = fposmod(_belt_phase + delta * (38.0 if active_work else 14.0), 16.0)
	_gear_angle += delta * (4.5 if active_work else 1.1)
	_stamper_anim = maxf(0.0, _stamper_anim - delta * 3.5)

	# 1. Advance input cud blobs up the left fence and horizontally into the Barn
	for i in range(_in_blobs.size() - 1, -1, -1):
		var b: Dictionary = _in_blobs[i]
		b["t"] = float(b["t"]) + delta * belt_spd
		if float(b["t"]) >= 1.0:
			_processing.append({
				"timer": 0.65,
				"val": float(b["val"]),
				"helper": bool(b["helper"]),
			})
			_in_blobs.remove_at(i)

	# 2. Chug the Barn while processing cud
	if not _processing.is_empty():
		_chug_phase += delta * 14.0
		if randf() < delta * 6.5:
			var bp: Vector2 = main.barn.position if main.barn != null else Vector2(448.0, 12.0)
			_steam_puffs.append({
				"pos": bp + Vector2(62.0, -152.0),
				"vel": Vector2(randf_range(12.0, 26.0), randf_range(-48.0, -30.0)),
				"r": randf_range(5.0, 8.5),
				"life": 0.85,
			})
		if main.barn != null:
			var sq: float = sin(_chug_phase) * 0.045
			main.barn.scale = Vector2(1.0 + sq, 1.0 - sq)
		for i in range(_processing.size() - 1, -1, -1):
			var p: Dictionary = _processing[i]
			p["timer"] = float(p["timer"]) - delta
			if float(p["timer"]) <= 0.0:
				_out_crates.append({
					"t": 0.0,
					"val": float(p["val"]),
					"helper": bool(p["helper"]),
					"stamped": false,
				})
				_processing.remove_at(i)
	else:
		if main.barn != null:
			main.barn.scale = main.barn.scale.lerp(Vector2.ONE, 1.0 - exp(-10.0 * delta))

	# 3. Advance packaged crates along right output belt through Stamper into Truck
	for i in range(_out_crates.size() - 1, -1, -1):
		var c: Dictionary = _out_crates[i]
		c["t"] = float(c["t"]) + delta * 0.72
		if float(c["t"]) >= 0.52 and not bool(c["stamped"]):
			c["stamped"] = true
			_stamper_anim = 1.0
		if float(c["t"]) >= 1.0:
			if _truck_state == "parked" and _truck_crates.size() < 4:
				_truck_crates.append({"val": float(c["val"]), "helper": bool(c["helper"])})
				_truck_wait = 0.0
			else:
				# Overflow crate auto-pays immediately if truck is out on a run
				Game.add_cud(float(c["val"]), bool(c["helper"]))
			_out_crates.remove_at(i)

	# 4. Farm Pickup Truck dispatch loop
	if _truck_state == "parked":
		_truck_offset_x = 0.0
		if not _truck_crates.is_empty():
			_truck_wait += delta
			if _truck_crates.size() >= 3 or _truck_wait >= 3.8:
				_truck_state = "leaving"
				Sfx.play("buy", -10.0, 0.25)
	elif _truck_state == "leaving":
		_truck_offset_x += delta * 260.0
		if _truck_offset_x > 460.0:
			var payout: float = 0.0
			var any_helper: bool = false
			for tc: Dictionary in _truck_crates:
				payout += float(tc["val"])
				any_helper = any_helper or bool(tc["helper"])
			_truck_crates.clear()
			if payout > 0.0:
				Game.add_cud(payout, any_helper)
				var bp: Vector2 = main.barn.position if main.barn != null else Vector2(448.0, 12.0)
				_popups.append({
					"pos": bp + Vector2(248.0, -56.0),
					"text": "+$%d" % maxi(1, roundi(payout)),
					"life": 1.1,
				})
				Sfx.play("payout", -8.0, 0.1)
			_truck_state = "returning"
	elif _truck_state == "returning":
		_truck_offset_x = move_toward(_truck_offset_x, 0.0, delta * 210.0)
		if _truck_offset_x <= 0.5:
			_truck_offset_x = 0.0
			_truck_state = "parked"
			_truck_wait = 0.0

	# 5. Update steam puffs & payout popups
	for i in range(_steam_puffs.size() - 1, -1, -1):
		var sp: Dictionary = _steam_puffs[i]
		sp["life"] = float(sp["life"]) - delta
		sp["pos"] = (sp["pos"] as Vector2) + (sp["vel"] as Vector2) * delta
		sp["r"] = float(sp["r"]) + delta * 9.0
		if float(sp["life"]) <= 0.0:
			_steam_puffs.remove_at(i)
	for i in range(_popups.size() - 1, -1, -1):
		var pop: Dictionary = _popups[i]
		pop["life"] = float(pop["life"]) - delta
		pop["pos"] = (pop["pos"] as Vector2) + Vector2(0.0, -34.0 * delta)
		if float(pop["life"]) <= 0.0:
			_popups.remove_at(i)

	queue_redraw()
	if _back_layer != null and is_instance_valid(_back_layer):
		_back_layer.queue_redraw()


func _draw_big_gear(canvas: CanvasItem, center: Vector2, radius: float, teeth: int, angle: float, rim_col: Color, hub_col: Color, dark_col: Color) -> void:
	canvas.draw_circle(center, radius + 3.0, dark_col)
	for ti in teeth:
		var ta: float = angle + float(ti) * TAU / float(teeth)
		var p0: Vector2 = center + Vector2.from_angle(ta) * (radius * 0.72)
		var p1: Vector2 = center + Vector2.from_angle(ta) * (radius + 9.0)
		canvas.draw_line(p0, p1, rim_col, 7.5, true)
	canvas.draw_circle(center, radius, rim_col)
	canvas.draw_circle(center, radius * 0.72, dark_col)
	for si in 4:
		var sa: float = angle + float(si) * PI * 0.5
		canvas.draw_line(center - Vector2.from_angle(sa) * (radius * 0.72), center + Vector2.from_angle(sa) * (radius * 0.72), rim_col, 5.0, true)
	canvas.draw_circle(center, radius * 0.30, hub_col)


func _draw_back_machinery(canvas: CanvasItem) -> void:
	if main == null or not main.zelda_2d_mode or main.field == null:
		return
	var tier: int = _factory_tier()
	if tier < 2:
		return
	var bp: Vector2 = main.barn.position if main.barn != null else Vector2(main.field.field_size().x * 0.5, 12.0)
	var t_now: float = Time.get_ticks_msec() * 0.008
	var active_lab: bool = not _processing.is_empty() or not _in_blobs.is_empty()

	var iron := Color(0.28, 0.27, 0.26)
	var steel := Color(0.46, 0.48, 0.46)
	var copper := Color(0.82, 0.44, 0.27)
	var brass := Color(0.88, 0.68, 0.28)
	var wood_dark := Color(0.45, 0.30, 0.18)
	var lime_glow := Color(0.54, 0.98, 0.36)
	var cyan_arc := Color(0.46, 0.98, 0.96)

	# 1. HUGE GEARS SPINNING OUT BOTH SIDES OF THE BARN!
	_draw_big_gear(canvas, bp + Vector2(-92.0, -96.0), 38.0, 12, _gear_angle * 0.65, brass, copper, iron)
	_draw_big_gear(canvas, bp + Vector2(-118.0, -48.0), 24.0, 8, -_gear_angle * 1.05, copper, brass, iron)
	_draw_big_gear(canvas, bp + Vector2(96.0, -92.0), 40.0, 12, -_gear_angle * 0.60, brass, copper, iron)
	_draw_big_gear(canvas, bp + Vector2(124.0, -44.0), 25.0, 8, _gear_angle * 1.0, steel, brass, iron)

	# 2. LOADS OF INDUSTRIAL MACHINE NONSENSE COMING OUT THE BACK! (Tier 3+)
	if tier < 3:
		return
	# Giant Copper & Iron Boiler Tanks looming behind the Barn roof
	var tank_l: Vector2 = bp + Vector2(-58.0, -174.0)
	var tank_r: Vector2 = bp + Vector2(62.0, -172.0)
	canvas.draw_rect(Rect2(tank_l - Vector2(28.0, 28.0), Vector2(56.0, 66.0)), iron, true)
	canvas.draw_rect(Rect2(tank_l - Vector2(24.0, 24.0), Vector2(48.0, 58.0)), copper, true)
	canvas.draw_circle(tank_l + Vector2(0.0, -24.0), 24.0, copper)
	canvas.draw_rect(Rect2(tank_r - Vector2(30.0, 26.0), Vector2(60.0, 64.0)), iron, true)
	canvas.draw_rect(Rect2(tank_r - Vector2(26.0, 22.0), Vector2(52.0, 56.0)), steel, true)
	canvas.draw_circle(tank_r + Vector2(0.0, -22.0), 26.0, steel)

	# Tangled Pipe Spaghetti & Glass Arches erupting out the back
	var pipe_a := PackedVector2Array([bp + Vector2(-70.0, -125.0), bp + Vector2(-95.0, -188.0), bp + Vector2(-34.0, -206.0), bp + Vector2(0.0, -175.0)])
	canvas.draw_polyline(pipe_a, iron, 14.0, true)
	canvas.draw_polyline(pipe_a, copper, 9.0, true)
	var pipe_b := PackedVector2Array([bp + Vector2(22.0, -160.0), bp + Vector2(42.0, -210.0), bp + Vector2(98.0, -192.0), bp + Vector2(88.0, -125.0)])
	canvas.draw_polyline(pipe_b, iron, 14.0, true)
	canvas.draw_polyline(pipe_b, lime_glow, 6.0, true)
	var pipe_c := PackedVector2Array([bp + Vector2(-30.0, -165.0), bp + Vector2(-12.0, -218.0), bp + Vector2(24.0, -214.0), bp + Vector2(40.0, -168.0)])
	canvas.draw_polyline(pipe_c, iron, 11.0, true)
	canvas.draw_polyline(pipe_c, brass, 6.5, true)

	# Giant Whirring Exhaust Turbine Fan behind upper-right roof
	var fan_c: Vector2 = bp + Vector2(106.0, -142.0)
	canvas.draw_circle(fan_c, 22.0, iron)
	canvas.draw_circle(fan_c, 18.0, Color(0.18, 0.22, 0.20))
	for fi in 5:
		var fa: float = _gear_angle * 2.2 + float(fi) * TAU / 5.0
		canvas.draw_line(fan_c, fan_c + Vector2.from_angle(fa) * 16.0, steel, 5.0, true)
	canvas.draw_circle(fan_c, 5.5, brass)

	# 4 Tall Crooked Industrial Smokestacks behind Barn
	for st_d: Array in [[-76.0, -218.0, 14.0, 56.0, iron], [-42.0, -226.0, 16.0, 62.0, copper], [38.0, -222.0, 15.0, 58.0, iron], [78.0, -212.0, 13.0, 52.0, wood_dark]]:
		var sx: float = bp.x + float(st_d[0])
		var sy: float = bp.y + float(st_d[1])
		canvas.draw_rect(Rect2(Vector2(sx, sy), Vector2(float(st_d[2]), float(st_d[3]))), st_d[4] as Color, true)
		canvas.draw_rect(Rect2(Vector2(sx - 3.0, sy - 5.0), Vector2(float(st_d[2]) + 6.0, 7.0)), brass, true)

	# 3. UNDERGROUND SERVICE VAULTS, HAZARD GRATES & SUBTERRANEAN PIPES!
	for uv_x: float in [-136.0, 126.0]:
		var uv: Vector2 = bp + Vector2(uv_x, -12.0)
		# Sunken concrete/iron pit collar
		canvas.draw_rect(Rect2(uv - Vector2(24.0, 14.0), Vector2(48.0, 28.0)), iron, true)
		# Hazard yellow/black trim strip
		for hi in 4:
			canvas.draw_rect(Rect2(uv + Vector2(-22.0 + float(hi) * 12.0, -14.0), Vector2(7.0, 4.0)), Color(0.94, 0.76, 0.22), true)
		# Glowing green subterranean cud conduit visible under grate bars
		canvas.draw_rect(Rect2(uv - Vector2(18.0, 8.0), Vector2(36.0, 16.0)), Color(0.28, 0.72, 0.26, 0.92), true)
		for gi in 5:
			canvas.draw_line(uv + Vector2(-14.0 + float(gi) * 7.0, -8.0), uv + Vector2(-14.0 + float(gi) * 7.0, 8.0), iron, 2.5)
		# Thick copper/glass pipe plunging straight underground into the grate
		canvas.draw_polyline(PackedVector2Array([uv + Vector2(-24.0, -34.0), uv + Vector2(-4.0, -24.0), uv]), copper, 10.0, true)
		canvas.draw_polyline(PackedVector2Array([uv + Vector2(24.0, -32.0), uv + Vector2(6.0, -22.0), uv]), lime_glow if active_lab else steel, 5.5, true)
		# Pulsing steam ring rising from underground vent
		var sr: float = 6.0 + fposmod(t_now * 2.5 + uv_x, 10.0)
		var sa: float = clampf(1.0 - (sr - 6.0) / 10.0, 0.0, 0.45)
		canvas.draw_circle(uv + Vector2(0.0, -sr * 1.4), sr * 0.7, Color(0.92, 0.98, 0.88, sa))

	# Extra crackling arc from back turbine to dome
	if active_lab or sin(t_now * 2.1) > 0.2:
		var a0: Vector2 = tank_l + Vector2(0.0, -30.0)
		var a1: Vector2 = tank_r + Vector2(0.0, -28.0)
		var amid: Vector2 = a0.lerp(a1, 0.5) + Vector2(sin(t_now * 6.0) * 10.0, -18.0 + cos(t_now * 7.0) * 6.0)
		canvas.draw_polyline(PackedVector2Array([a0, amid, a1]), Color(0.52, 0.99, 0.95, 0.85), 2.4, true)


func _draw() -> void:
	if main == null or not main.zelda_2d_mode or main.field == null:
		return

	var bp: Vector2 = main.barn.position if main.barn != null else Vector2(main.field.field_size().x * 0.5, 12.0)
	var tp: Vector2 = trough_world_pos()
	var conv_x: float = -46.0
	var conv_y: float = -48.0
	var chute_start := Vector2(conv_x, tp.y)
	var corner := Vector2(conv_x, conv_y)
	var barn_in := Vector2(bp.x - 74.0, conv_y)
	var barn_out := Vector2(bp.x + 74.0, conv_y)
	var pack_end := Vector2(bp.x + 195.0, conv_y)

	var wood_dark := Color(0.55, 0.36, 0.21)
	var wood_mid := Color(0.71, 0.49, 0.30)
	var brass := Color(0.88, 0.68, 0.28)
	var belt_col := Color(0.32, 0.35, 0.32)
	var slat_col := Color(0.46, 0.49, 0.44)

	# 0. Gravel/Dirt Roadway & Timber Loading Dock outside top-right fence!
	var road_y: float = conv_y + 4.0
	draw_rect(Rect2(Vector2(bp.x + 190.0, road_y - 16.0), Vector2(720.0, 34.0)), Color(0.68, 0.56, 0.36, 0.72), true)
	draw_rect(Rect2(Vector2(bp.x + 194.0, road_y - 12.0), Vector2(716.0, 26.0)), Color(0.84, 0.71, 0.48), true)
	draw_line(Vector2(bp.x + 210.0, road_y - 5.0), Vector2(bp.x + 900.0, road_y - 5.0), Color(0.74, 0.60, 0.39, 0.65), 3.0)
	draw_line(Vector2(bp.x + 210.0, road_y + 7.0), Vector2(bp.x + 900.0, road_y + 7.0), Color(0.74, 0.60, 0.39, 0.65), 3.0)

	# Timber & Stone Loading Dock at end of Output Conveyor
	var dock_rect := Rect2(Vector2(bp.x + 186.0, conv_y - 15.0), Vector2(34.0, 32.0))
	draw_rect(dock_rect.grow(2.0), wood_dark, true)
	draw_rect(dock_rect, Color(0.76, 0.56, 0.36), true)
	for di in 3:
		draw_line(Vector2(dock_rect.position.x + 4.0, dock_rect.position.y + 8.0 + float(di) * 8.0), Vector2(dock_rect.end.x - 4.0, dock_rect.position.y + 8.0 + float(di) * 8.0), wood_dark, 1.8)
	# Yellow-black dock bumper strips
	draw_rect(Rect2(Vector2(dock_rect.end.x - 4.0, dock_rect.position.y + 3.0), Vector2(6.0, 10.0)), Color(0.94, 0.76, 0.22), true)
	draw_rect(Rect2(Vector2(dock_rect.end.x - 4.0, dock_rect.position.y + 18.0), Vector2(6.0, 10.0)), Color(0.94, 0.76, 0.22), true)

	# 1. Input Conveyor: Short Side Chute + Stepped-Out Vertical Tube + Horizontal Tube into Barn Lab
	var booster_pt: Vector2 = corner.lerp(barn_in, 0.52)
	draw_line(tp, chute_start, wood_dark, 20.0, true)
	draw_line(tp, chute_start, belt_col, 12.0, true)
	draw_line(chute_start, corner, wood_dark, 22.0, true)
	draw_line(chute_start, corner, belt_col, 14.0, true)
	draw_line(corner, barn_in, wood_dark, 22.0, true)
	draw_line(corner, barn_in, belt_col, 14.0, true)

	# Animated conveyor slats & brass pipe rings
	var v_len: float = chute_start.distance_to(corner)
	var s_v: float = _belt_phase
	while s_v < v_len:
		var sp_v: Vector2 = chute_start.lerp(corner, s_v / v_len)
		draw_line(sp_v + Vector2(-6.5, 0.0), sp_v + Vector2(6.5, 0.0), slat_col, 2.5)
		s_v += 16.0
	for r_i in 4:
		var rp_v: Vector2 = chute_start.lerp(corner, float(r_i + 1) / 5.0)
		draw_rect(Rect2(rp_v - Vector2(12.0, 3.0), Vector2(24.0, 6.0)), brass, true)

	var h_len: float = corner.distance_to(barn_in)
	var s_h: float = _belt_phase
	while s_h < h_len:
		var sp_h: Vector2 = corner.lerp(barn_in, s_h / h_len)
		draw_line(sp_h + Vector2(0.0, -6.5), sp_h + Vector2(0.0, 6.5), slat_col, 2.5)
		s_h += 16.0
	for r_i in 5:
		var rp_h: Vector2 = corner.lerp(barn_in, float(r_i + 1) / 6.0)
		draw_rect(Rect2(rp_h - Vector2(3.0, 12.0), Vector2(6.0, 24.0)), brass, true)

	# Glowing cud blobs riding up & across the conveyor
	var v_ratio: float = v_len / maxf(1.0, v_len + h_len)
	for b: Dictionary in _in_blobs:
		var bt: float = float(b["t"])
		var pos_b: Vector2 = chute_start.lerp(corner, bt / v_ratio) if bt < v_ratio else corner.lerp(barn_in, (bt - v_ratio) / maxf(0.01, 1.0 - v_ratio))
		var r_b: float = float(b["sz"])
		draw_circle(pos_b + Vector2(0.0, 1.5), r_b, Color(0.28, 0.56, 0.16))
		draw_circle(pos_b, r_b * 0.85, Color(0.54, 0.86, 0.28))
		draw_circle(pos_b + Vector2(-1.8, -1.8), r_b * 0.35, Color(0.82, 0.98, 0.62))

	# Translucent mad-science glass tube sheen
	draw_line(chute_start, corner, Color(0.70, 0.98, 0.88, 0.28), 16.0, true)
	draw_line(corner, barn_in, Color(0.70, 0.98, 0.88, 0.28), 16.0, true)

	# Mid-Span Tesla Booster Coil & Crackling Arcs
	draw_rect(Rect2(booster_pt - Vector2(14.0, 18.0), Vector2(28.0, 32.0)), wood_dark, true)
	draw_rect(Rect2(booster_pt - Vector2(11.0, 15.0), Vector2(22.0, 26.0)), brass, true)
	draw_circle(booster_pt + Vector2(0.0, -22.0), 7.5, Color(0.45, 0.94, 0.92))
	draw_circle(booster_pt + Vector2(0.0, -22.0), 4.0, Color(0.88, 1.0, 0.98))
	var t_now: float = Time.get_ticks_msec() * 0.008
	if not _in_blobs.is_empty() or not _processing.is_empty():
		var z1: Vector2 = booster_pt + Vector2(0.0, -22.0)
		var z2: Vector2 = z1 + Vector2(sin(t_now * 2.1) * 14.0, -12.0 + cos(t_now * 3.3) * 5.0)
		draw_polyline(PackedVector2Array([z1, z1.lerp(z2, 0.5) + Vector2(4.0, -3.0), z2]), Color(0.55, 0.98, 0.94, 0.92), 2.2, true)

	# Corner Mad-Science Bubbling Vat + Twin Gears + Pressure Gauge
	var vat_c: Vector2 = corner + Vector2(0.0, -18.0)
	draw_rect(Rect2(vat_c - Vector2(18.0, 22.0), Vector2(36.0, 40.0)), wood_dark, true)
	draw_rect(Rect2(vat_c - Vector2(14.0, 18.0), Vector2(28.0, 32.0)), Color(0.42, 0.92, 0.44, 0.88), true)
	draw_circle(vat_c + Vector2(-5.0, sin(t_now) * 6.0), 4.0, Color(0.82, 1.0, 0.66, 0.78))
	draw_circle(vat_c + Vector2(5.0, cos(t_now * 1.3) * 6.0), 3.0, Color(0.82, 1.0, 0.66, 0.78))
	draw_rect(Rect2(vat_c - Vector2(18.0, 24.0), Vector2(36.0, 6.0)), brass, true)
	draw_circle(corner + Vector2(16.0, 12.0), 11.0, wood_dark)
	draw_circle(corner + Vector2(16.0, 12.0), 8.5, brass)
	for g_i in 6:
		var ga: float = _gear_angle + float(g_i) * TAU / 6.0
		draw_line(corner + Vector2(16.0, 12.0) + Vector2.from_angle(ga) * 4.0, corner + Vector2(16.0, 12.0) + Vector2.from_angle(ga) * 10.5, Color(0.96, 0.82, 0.42), 2.6, true)

	# 2. LARGER Side Profile Trough (only shows blarf when _trough_level > 0.02!)
	draw_set_transform(tp + Vector2(4.0, 8.0), 0.0, Vector2(1.0, 0.48))
	draw_circle(Vector2.ZERO, 36.0, Color(0.10, 0.18, 0.08, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var tub := Rect2(tp - Vector2(20.0, 44.0), Vector2(40.0, 88.0))
	draw_rect(tub.grow(2.5), wood_dark, true)
	draw_rect(tub, wood_mid, true)
	for ry: float in [-40.0, 40.0]:
		draw_circle(tp + Vector2(-16.0, ry), 4.5, brass)
		draw_circle(tp + Vector2(16.0, ry), 4.5, brass)
	draw_rect(Rect2(tp - Vector2(14.0, 36.0), Vector2(28.0, 72.0)), Color(0.26, 0.19, 0.13), true)
	if _trough_level > 0.02:
		var cud_h: float = (64.0 * _trough_level) + _trough_splash * 5.0
		draw_rect(Rect2(tp - Vector2(11.5, cud_h * 0.5), Vector2(23.0, cud_h)), Color(0.48, 0.84, 0.26, clampf(_trough_level * 2.5, 0.0, 1.0)), true)
		if _trough_level > 0.25:
			draw_circle(tp + Vector2(-3.0, -10.0 * _trough_level + sin(t_now) * 2.5), 3.6 + _trough_splash * 2.2, Color(0.78, 0.98, 0.54, 0.85))
			draw_circle(tp + Vector2(4.0, 8.0 * _trough_level + cos(t_now * 1.4) * 2.5), 3.0 + _trough_splash * 1.8, Color(0.78, 0.98, 0.54, 0.85))

	# 3. Tiered Mad-Science Barn Lab (scales visually from humble Barn -> full lab as you upgrade!)
	var tier: int = _factory_tier()
	var active_lab: bool = not _processing.is_empty() or not _in_blobs.is_empty() or _overdrive_timer > 0.0
	var copper := Color(0.84, 0.45, 0.28)
	var lime_glow := Color(0.54, 0.98, 0.36)
	var cyan_arc := Color(0.46, 0.98, 0.96)

	if tier >= 1:
		# Glass Cud Reactor Silo (left of Barn) + Pressure Dial
		var silo := bp + Vector2(-96.0, -72.0)
		draw_rect(Rect2(silo - Vector2(22.0, 52.0), Vector2(44.0, 104.0)), wood_dark, true)
		draw_rect(Rect2(silo - Vector2(17.0, 46.0), Vector2(34.0, 92.0)), Color(0.36, 0.92, 0.42, 0.94), true)
		for sb_i in 4:
			var by_off: float = fposmod(t_now * 16.0 + float(sb_i) * 22.0, 80.0) - 40.0
			var bx_off: float = sin(t_now * 1.6 + float(sb_i) * 1.8) * 9.0
			draw_circle(silo + Vector2(bx_off, -by_off), 4.2 + float(sb_i % 2) * 1.8, Color(0.86, 1.0, 0.68, 0.85))
		if tier >= 2:
			for c_i in 5:
				var cy: float = silo.y - 34.0 + float(c_i) * 17.0
				draw_line(Vector2(silo.x - 21.0, cy - 3.0), Vector2(silo.x + 21.0, cy + 3.0), copper, 4.2, true)
		draw_rect(Rect2(silo - Vector2(24.0, 55.0), Vector2(48.0, 8.0)), brass, true)
		draw_rect(Rect2(silo + Vector2(-24.0, 47.0), Vector2(48.0, 8.0)), brass, true)
		if tier >= 2:
			draw_polyline(PackedVector2Array([silo + Vector2(0.0, -55.0), silo + Vector2(8.0, -76.0), bp + Vector2(-46.0, -138.0)]), copper, 9.0, true)
			draw_polyline(PackedVector2Array([silo + Vector2(0.0, -55.0), silo + Vector2(8.0, -76.0), bp + Vector2(-46.0, -138.0)]), lime_glow, 4.0, true)

		var dial_p: Vector2 = bp + Vector2(53.0, -82.0)
		draw_circle(dial_p, 11.0, brass)
		draw_circle(dial_p, 8.0, Color(0.98, 0.96, 0.88))
		var needle_a: float = -PI * 0.8 + (sin(t_now * 3.5) * 0.5 + 0.5) * PI * 1.35 if active_lab else -PI * 0.6
		draw_line(dial_p, dial_p + Vector2.from_angle(needle_a) * 6.5, Color(0.86, 0.22, 0.20), 2.2, true)

		# 1st Brass Chimney
		draw_rect(Rect2(bp + Vector2(54.0, -168.0), Vector2(15.0, 44.0)), brass, true)
		draw_rect(Rect2(bp + Vector2(51.0, -172.0), Vector2(21.0, 6.0)), copper, true)

	if tier >= 2:
		# 3-Gear Meshed Brass Flywheel Train + Pneumatic Piston
		var gears: Array = [
			[bp + Vector2(-56.0, -44.0), 15.0, 1.0, 8],
			[bp + Vector2(-34.0, -58.0), 10.5, -1.4, 6],
			[bp + Vector2(-52.0, -72.0), 9.0, 1.7, 6],
		]
		for g_d: Array in gears:
			var gc: Vector2 = g_d[0]
			var gr: float = float(g_d[1])
			var gdir: float = float(g_d[2])
			var gteeth: int = int(g_d[3])
			draw_circle(gc, gr, wood_dark)
			draw_circle(gc, gr * 0.78, brass)
			for ti in gteeth:
				var ta: float = _gear_angle * gdir + float(ti) * TAU / float(gteeth)
				draw_line(gc + Vector2.from_angle(ta) * (gr * 0.35), gc + Vector2.from_angle(ta) * (gr * 1.12), Color(0.98, 0.85, 0.45), 3.0, true)
			draw_circle(gc, gr * 0.28, copper)

		var pist_y: float = sin(t_now * (3.2 if active_lab else 0.9)) * 7.0
		draw_rect(Rect2(bp + Vector2(44.0, -68.0), Vector2(18.0, 32.0)), copper, true)
		draw_rect(Rect2(bp + Vector2(48.0, -42.0 + pist_y), Vector2(10.0, 22.0)), brass, true)

		for ch_d: Array in [[36.0, -158.0, 13.0, 34.0, copper], [74.0, -152.0, 12.0, 28.0, wood_dark]]:
			draw_rect(Rect2(bp + Vector2(float(ch_d[0]), float(ch_d[1])), Vector2(float(ch_d[2]), float(ch_d[3]))), ch_d[4] as Color, true)
			draw_rect(Rect2(bp + Vector2(float(ch_d[0]) - 3.0, float(ch_d[1]) - 4.0), Vector2(float(ch_d[2]) + 6.0, 6.0)), brass, true)

	if tier >= 3:
		# Glowing Radioactive-Lime Loft Window + Flashing Warning Beacon + Plasma Dome + Dual Tesla Towers!
		var win_a: float = (0.65 + 0.32 * sin(t_now * 3.5)) if active_lab else 0.25
		draw_rect(Rect2(bp + Vector2(-13.0, -107.0), Vector2(26.0, 24.0)), Color(0.52, 0.98, 0.40, win_a), true)
		var beacon_p: Vector2 = bp + Vector2(0.0, -135.0)
		draw_circle(beacon_p, 7.5, wood_dark)
		var beacon_col: Color = Color(1.0, 0.36, 0.26) if sin(t_now * 4.0) > 0.0 else Color(0.38, 0.96, 0.94)
		draw_circle(beacon_p, 5.2, beacon_col if active_lab else Color(0.96, 0.78, 0.32))

		var dome_c: Vector2 = bp + Vector2(0.0, -168.0)
		draw_rect(Rect2(dome_c + Vector2(-24.0, 8.0), Vector2(48.0, 14.0)), brass, true)
		draw_circle(dome_c, 22.0, Color(0.30, 0.88, 0.86, 0.48))
		draw_arc(dome_c, 22.0, 0.0, TAU, 32, Color(0.74, 0.98, 0.96, 0.85), 2.5, true)
		var core_r: float = 9.5 + (sin(t_now * 4.2) * 2.5 if active_lab else 0.5)
		draw_circle(dome_c, core_r, lime_glow)
		draw_circle(dome_c + Vector2(-3.0, -3.0), core_r * 0.45, Color(0.90, 1.0, 0.80))
		draw_set_transform(dome_c, t_now * 0.9, Vector2(1.4, 0.42))
		draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 28, cyan_arc, 2.2, true)
		draw_set_transform(dome_c, -t_now * 1.1, Vector2(1.4, 0.42))
		draw_arc(Vector2.ZERO, 20.0, 0.0, TAU, 28, Color(0.98, 0.86, 0.42), 2.2, true)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		for side: float in [-1.0, 1.0]:
			var tc: Vector2 = bp + Vector2(side * 66.0, -162.0)
			draw_rect(Rect2(tc - Vector2(6.0, 0.0), Vector2(12.0, 32.0)), copper, true)
			for ring_y: float in [6.0, 14.0, 22.0]:
				draw_rect(Rect2(tc + Vector2(-9.0, ring_y), Vector2(18.0, 3.5)), brass, true)
			draw_circle(tc + Vector2(0.0, -5.0), 9.0, cyan_arc)
			draw_circle(tc + Vector2(0.0, -5.0), 4.5, Color(0.92, 1.0, 1.0))
			if active_lab or sin(t_now * 1.7 + side) > 0.35:
				var p0: Vector2 = tc + Vector2(0.0, -5.0)
				var p3: Vector2 = dome_c + Vector2(side * 16.0, -4.0)
				var p1: Vector2 = p0.lerp(p3, 0.33) + Vector2(sin(t_now * 7.0 + side) * 6.0, -8.0 + cos(t_now * 6.0) * 5.0)
				var p2: Vector2 = p0.lerp(p3, 0.66) + Vector2(cos(t_now * 8.0) * 6.0, -6.0 + sin(t_now * 5.0) * 5.0)
				draw_polyline(PackedVector2Array([p0, p1, p2, p3]), Color(0.62, 1.0, 0.96, 0.95), 2.6, true)

	for sp: Dictionary in _steam_puffs:
		var sa: float = clampf(float(sp["life"]) / 0.85, 0.0, 1.0)
		draw_circle(sp["pos"] as Vector2, float(sp["r"]), Color(0.94, 0.99, 0.88, sa * 0.72))

	# 4. Output Conveyor, Spinning Centrifuge Wheel, Shrink-Ray Zap Arch & Hydraulic Stamper!
	draw_line(barn_out, pack_end, wood_dark, 20.0, true)
	draw_line(barn_out, pack_end, belt_col, 13.0, true)
	var s_o: float = _belt_phase
	var o_len: float = barn_out.distance_to(pack_end)
	while s_o < o_len:
		var sp_o: Vector2 = barn_out.lerp(pack_end, s_o / o_len)
		draw_line(sp_o + Vector2(0.0, -5.5), sp_o + Vector2(0.0, 5.5), slat_col, 2.4)
		s_o += 16.0

	# Spinning brass centrifuge wheel at Barn exit
	draw_circle(barn_out + Vector2(8.0, -18.0), 12.0, wood_dark)
	draw_circle(barn_out + Vector2(8.0, -18.0), 9.0, brass)
	for wg_i in 6:
		var wga: float = -_gear_angle + float(wg_i) * TAU / 6.0
		draw_line(barn_out + Vector2(8.0, -18.0) + Vector2.from_angle(wga) * 4.0, barn_out + Vector2(8.0, -18.0) + Vector2.from_angle(wga) * 11.5, Color(0.96, 0.82, 0.42), 2.6, true)

	# Output crates on belt
	for c: Dictionary in _out_crates:
		var cp: Vector2 = barn_out.lerp(pack_end, float(c["t"]))
		_draw_crate(cp, bool(c["stamped"]))

	# Hydraulic Packager Stamper + Cyan Zap Laser Arch
	var stamper_x: float = barn_out.x + o_len * 0.52
	draw_rect(Rect2(Vector2(stamper_x - 18.0, conv_y - 30.0), Vector2(36.0, 18.0)), wood_mid, true)
	draw_circle(Vector2(stamper_x, conv_y - 34.0), 6.5, cyan_arc)
	var stamp_y: float = conv_y - 12.0 + _stamper_anim * 10.0
	draw_rect(Rect2(Vector2(stamper_x - 9.0, stamp_y), Vector2(18.0, 9.0)), brass, true)
	if _stamper_anim > 0.25:
		draw_line(Vector2(stamper_x, stamp_y + 8.0), Vector2(stamper_x, conv_y), cyan_arc, 3.0, true)

	# 5. Pastel Farm Pickup Truck (on roadway at Loading Dock, outside top fence!)
	var truck_pos := Vector2(bp.x + 264.0 + _truck_offset_x, conv_y + 2.0)
	_draw_truck(truck_pos)

	# 6. Payout Popups
	for pop: Dictionary in _popups:
		var pa: float = clampf(float(pop["life"]) / 1.1, 0.0, 1.0)
		var pp: Vector2 = pop["pos"] as Vector2
		draw_string_outline(UiStyle.BOLD_FONT, pp, str(pop["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, 17, 4, Color(0.16, 0.12, 0.08, pa * 0.92))
		draw_string(UiStyle.BOLD_FONT, pp, str(pop["text"]), HORIZONTAL_ALIGNMENT_CENTER, -1, 17, Color(1.0, 0.92, 0.44, pa))


func _draw_crate(pos: Vector2, stamped: bool) -> void:
	draw_rect(Rect2(pos - Vector2(7.0, 7.0), Vector2(14.0, 14.0)), Color(0.86, 0.68, 0.34), true)
	draw_rect(Rect2(pos - Vector2(5.5, 5.5), Vector2(11.0, 11.0)), Color(0.95, 0.82, 0.48), true)
	if stamped:
		draw_line(pos + Vector2(-7.0, 0.0), pos + Vector2(7.0, 0.0), Color(0.76, 0.28, 0.24), 2.4)
		draw_circle(pos, 2.2, Color(0.46, 0.78, 0.30))


func _draw_truck(pos: Vector2) -> void:
	# Soft ground shadow
	draw_set_transform(pos + Vector2(0.0, 16.0), 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, 38.0, Color(0.10, 0.18, 0.08, 0.22))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Wooden cargo bed (back-left)
	draw_rect(Rect2(pos + Vector2(-42.0, -8.0), Vector2(44.0, 18.0)), Color(0.68, 0.47, 0.28), true)
	draw_rect(Rect2(pos + Vector2(-40.0, -5.0), Vector2(40.0, 12.0)), Color(0.52, 0.35, 0.20), true)

	# Stacked packaged crates inside truck bed
	for i in _truck_crates.size():
		var cx: float = pos.x - 31.0 + float(i % 2) * 15.0
		var cy: float = pos.y - 2.0 - float(i / 2) * 11.0
		_draw_crate(Vector2(cx, cy), true)

	# Pastel teal cab (front-right)
	draw_rect(Rect2(pos + Vector2(0.0, -18.0), Vector2(28.0, 28.0)), Color(0.36, 0.64, 0.68), true)
	draw_rect(Rect2(pos + Vector2(2.0, -21.0), Vector2(22.0, 6.0)), Color(0.96, 0.93, 0.84), true)
	# Cab window & headlight
	draw_rect(Rect2(pos + Vector2(12.0, -14.0), Vector2(12.0, 10.0)), Color(0.82, 0.93, 0.96), true)
	draw_circle(pos + Vector2(27.0, 2.0), 3.0, Color(1.0, 0.90, 0.48))

	# Wheels
	for wx: float in [-26.0, 14.0]:
		draw_circle(pos + Vector2(wx, 11.0), 7.5, Color(0.24, 0.22, 0.20))
		draw_circle(pos + Vector2(wx, 11.0), 3.4, Color(0.88, 0.84, 0.74))
