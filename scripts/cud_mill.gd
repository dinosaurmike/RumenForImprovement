## The visible Cud Processing Mill wrapping around the Top and Right perimeter of the field:
##
##   [Troughs] --(Galvanized Suction Pipe)--> [Giant Silo Hopper (Top-Center)]
##     --(Cleated Conveyor Belt)--> [Heavy Steam Baler (Top-Right)]
##     --(Corner Roller Chute)--> [Timber Loading Dock (Right-Upper)]
##     --(Hoist Toss)--> [Vintage Farm Lorry (Right-Center)] <--> [$ Town Market]
##
## Features:
## - Cozy Studio Ghibli gouache palette and handcrafted architectural details.
## - Every piece of equipment is upgradable (either in the Barn Tech Tree or by clicking
##   its plaque on the field when affordable) and physically expands with new wings,
##   boilers, canopies, awnings, and trailers as its level increases.
## - Unhurried, discrete physical cud lumps ride slowly up the Conveyor Belt from the
##   Hopper into the Baler so you can watch every step of the machinery in action.
class_name CudMill
extends Node2D

signal sale_completed(amount: float, world_pos: Vector2, by_helper: bool)
signal equipment_upgraded(upgrade_name: String, level: int, world_pos: Vector2)

const INK := Color(0.21, 0.16, 0.12, 0.95)
const STEEL_DARK := Color(0.35, 0.39, 0.43)
const STEEL := Color(0.56, 0.61, 0.65)
const STEEL_LIGHT := Color(0.78, 0.82, 0.84)
const COPPER := Color(0.72, 0.45, 0.31)
const COPPER_LIGHT := Color(0.84, 0.57, 0.41)
const COPPER_DARK := Color(0.50, 0.30, 0.20)
const BRASS := Color(0.84, 0.68, 0.35)
const BRASS_DARK := Color(0.60, 0.46, 0.20)
const CUD := Color(0.46, 0.62, 0.36)
const CUD_LIGHT := Color(0.68, 0.78, 0.50)
const CUD_DARK := Color(0.32, 0.46, 0.25)
const BALER_GREEN := Color(0.34, 0.49, 0.38)
const BALER_LIGHT := Color(0.46, 0.61, 0.49)
const BALER_DARK := Color(0.24, 0.36, 0.28)
const BALER_YELLOW := Color(0.86, 0.70, 0.34)
const TRUCK_RED := Color(0.74, 0.34, 0.28)
const TRUCK_LIGHT := Color(0.84, 0.45, 0.37)
const TRUCK_DARK := Color(0.54, 0.23, 0.19)
const CREAM := Color(0.95, 0.91, 0.81)
const WOOD := Color(0.65, 0.48, 0.33)
const WOOD_LIGHT := Color(0.78, 0.62, 0.45)
const WOOD_DARK := Color(0.44, 0.31, 0.21)
const SLATE := Color(0.34, 0.40, 0.45)
const SLATE_DARK := Color(0.24, 0.29, 0.34)
const GRAVEL_BORDER := Color(0.68, 0.56, 0.42)
const GRAVEL_FILL := Color(0.81, 0.70, 0.55)
const WARNING := Color(0.80, 0.35, 0.27)
const GOLD_GLOW := Color(0.94, 0.78, 0.36)

const HOPPER_TEX: Texture2D = preload("res://assets/world/hopper.svg")
const BALER_TEX: Texture2D = preload("res://assets/world/baler.svg")
const DOCK_TEX: Texture2D = preload("res://assets/world/dock.svg")
const TRUCK_TEX: Texture2D = preload("res://assets/world/truck.svg")
const BALE_TEX: Texture2D = preload("res://assets/world/hay_bale.svg")

enum TruckState { AT_DOCK, DRIVING_OUT, AT_MARKET, RETURNING }

const TRIP_DISTANCE: float = 780.0
const DOCK_WAIT_SECONDS: float = 4.5
const MARKET_WAIT_SECONDS: float = 3.2

var field: Field
var troughs: Array = []

# Stage 1: Giant Silo Hopper & Starter Packing Table / Bottler state
var hopper_slop: float = 0.0
var hopper_value: float = 0.0
var hopper_from_helper: bool = false
var hopper_bottlenecked: bool = false

var table_slop: float = 0.0
var table_value: float = 0.0
var table_from_helper: bool = false
var bottler_progress: float = 0.0
var packing_boxes_ready: Array = []  # Array of {"value": float, "helper": bool, "kind": String, "sealed": bool}

# Stage 2 Split: Liquid Stream (Scrubber -> Still -> Bottler -> Sealer) vs Solid Stream (Scrubber -> Baler -> Holding Hopper -> Sealer)
var liquid_slop: float = 0.0
var liquid_value: float = 0.0
var liquid_from_helper: bool = false
var solid_slop: float = 0.0
var solid_value: float = 0.0
var solid_from_helper: bool = false

var total_boxes_shipped: int = 0
var total_bottles_shipped: int = 0
var total_bales_shipped: int = 0

# Stage 1.5: Slow Cleated Conveyor Belt state (discrete physical cud lumps!)
var _belt_lumps: Array = []  # Array of {"t": float, "slop": float, "value": float, "helper": bool}
var _belt_spawn_timer: float = 0.0

# Stage 2 & 3: Heavy Steam Baler & Timber Loading Dock state
var baler_progress: float = 0.0
var baler_value: float = 0.0
var baler_from_helper: bool = false
var dock_bales: Array = []  # Array of {"value": float, "helper": bool}
var held_bales: Array = []  # Array of {"value": float, "helper": bool} stored in the Dispatch Bale Holding Hopper while Truck is away!
var baler_bottlenecked: bool = false
var overdrive_timer: float = 0.0

# Stage 4: Vintage Flatbed Truck state
var truck_state: int = TruckState.AT_DOCK
var truck_bales: Array = []  # Array of {"value": float, "helper": bool}
var truck_offset_x: float = 0.0
var _load_timer: float = 0.0
var _idle_dispatch_timer: float = 0.0
var _market_timer: float = 0.0
var _has_supply_crate: bool = false

# Physical in-flight animations between stages
var _sliding_bales: Array = []  # Baler chute -> Dock: {"t": float, "value": float, "helper": bool}
var _flying_bales: Array = []   # Dock -> Truck bed: {"t": float, "from": Vector2, "to": Vector2, "value": float, "helper": bool}
var _flying_crates: Array = []  # Truck bed -> Baler (Supply drop-off): {"t": float, "from": Vector2, "to": Vector2}
var _steam_puffs: Array = []    # {"pos": Vector2, "vel": Vector2, "life": float, "max_life": float, "r": float}

# Squash, stretch & mechanical animation state
var _time: float = 0.0
var _belt_phase: float = 0.0
var _flywheel_angle: float = 0.0
var _ram_extend: float = 0.0
var _pipe_flow: float = 0.0
var _hopper_jiggle: float = 0.0
var _baler_jiggle: float = 0.0
var _truck_bounce: float = 0.0
var _exhaust_timer: float = 0.0
var _moonshine_dividend_timer: float = 0.0
var station_boost_timers: Dictionary = {}  # station_id -> remaining overdrive seconds
var diet_bonus_timer: float = 0.0
var diet_bonus_kind: String = ""

# Town Market Rush Contract state
var active_contract: Dictionary = {}
var _contract_index: int = 0
var _contract_banner_flash: float = 0.0

# Cached rounded StyleBoxes for storybook rendering
var _pad_style: StyleBoxFlat
var _pad_inner_style: StyleBoxFlat
var _hopper_style: StyleBoxFlat
var _hopper_rim_style: StyleBoxFlat
var _glass_style: StyleBoxFlat
var _baler_style: StyleBoxFlat
var _baler_top_style: StyleBoxFlat
var _chamber_style: StyleBoxFlat
var _cab_style: StyleBoxFlat
var _hood_style: StyleBoxFlat
var _bed_style: StyleBoxFlat
var _bale_style: StyleBoxFlat
var _crate_style: StyleBoxFlat
var _sign_style: StyleBoxFlat
var _warn_style: StyleBoxFlat
var _route_style: StyleBoxFlat


func _ready() -> void:
	_pad_style = _rounded(GRAVEL_BORDER, 20, INK, 2)
	_pad_inner_style = _rounded(GRAVEL_FILL, 17, Color(0, 0, 0, 0), 0)
	_hopper_style = _rounded(STEEL, 16, INK, 3)
	_hopper_rim_style = _rounded(STEEL_LIGHT, 8, INK, 2)
	_glass_style = _rounded(Color(0.16, 0.20, 0.22), 10, INK, 2)
	_baler_style = _rounded(BALER_GREEN, 16, INK, 3)
	_baler_top_style = _rounded(BALER_YELLOW, 10, INK, 2)
	_chamber_style = _rounded(Color(0.14, 0.18, 0.15), 8, INK, 2)
	_cab_style = _rounded(TRUCK_RED, 13, INK, 2)
	_hood_style = _rounded(TRUCK_RED, 11, INK, 2)
	_bed_style = _rounded(WOOD, 7, INK, 2)
	_bale_style = _rounded(CUD, 6, INK, 2)
	_crate_style = _rounded(BALER_YELLOW, 6, INK, 2)
	_sign_style = _rounded(CREAM, 8, INK, 2)
	_warn_style = _rounded(WARNING, 8, INK, 2)
	_route_style = _rounded(Color(0.94, 0.89, 0.78, 0.98), 11, INK, 2)
	_roll_next_contract()


func _roll_next_contract() -> void:
	var templates: Array = [
		{"title": "Town Bakery Rush", "target": 3, "base_bonus": 45.0, "tp": 2.0, "req_kind": "any"},
		{"title": "County Fair Quota", "target": 5, "base_bonus": 95.0, "tp": 3.0, "req_kind": "bottle"},
		{"title": "Artisan Cheese Co-op", "target": 6, "base_bonus": 160.0, "tp": 4.0, "req_kind": "bale"},
		{"title": "Grand Harvest Export", "target": 8, "base_bonus": 260.0, "tp": 5.0, "req_kind": "any"},
	]
	var tpl: Dictionary = templates[_contract_index % templates.size()]
	_contract_index += 1
	var field_scale: float = 1.0 + float(Game.field_index) * 0.65
	var pipe_scale: float = maxf(1.0, connected_value_mult() * 0.75)
	var bonus_cash: float = roundf(float(tpl["base_bonus"]) * field_scale * pipe_scale)
	active_contract = {
		"title": str(tpl["title"]),
		"target": int(tpl["target"]),
		"delivered": 0,
		"progress": 0,
		"bonus": bonus_cash,
		"reward": bonus_cash,
		"tp_reward": float(tpl.get("tp", 2.0)),
		"req_kind": str(tpl.get("req_kind", "any")),
	}


func _on_bale_loaded_for_contract() -> void:
	if active_contract.is_empty():
		_roll_next_contract()
	var delivered: int = int(active_contract.get("delivered", 0)) + 1
	active_contract["delivered"] = delivered
	active_contract["progress"] = delivered
	var target: int = maxi(1, int(active_contract.get("target", 3)))
	if delivered >= target:
		var bonus_cash: float = float(active_contract.get("bonus", 50.0))
		var tp_gain: float = float(active_contract.get("tp_reward", 2.0))
		Game.add_cud(bonus_cash, false)
		Game.add_tech_points(tp_gain, "Contract Completed")
		sale_completed.emit(bonus_cash, global_position + _truck_home() + Vector2(0.0, -54.0), false)
		_contract_banner_flash = 1.0
		Sfx.play("fanfare", -8.0, 0.04)
		_roll_next_contract()


func _rounded(bg: Color, radius: int, border: Color, border_w: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.set_corner_radius_all(radius)
	box.border_color = border
	box.set_border_width_all(border_w)
	box.anti_aliasing = true
	return box


func setup_for_field(new_field: Field, field_troughs: Array) -> void:
	field = new_field
	troughs = field_troughs
	if field != null:
		position = field.position
	queue_redraw()


func _area() -> Vector2:
	return field.field_size() if field != null else Vector2(800.0, 560.0)


func _hopper_pos() -> Vector2:
	var a: Vector2 = _area()
	return Game.get_machine_pos("hopper", Vector2(a.x * 0.48, -118.0))


func _scrubber_pos() -> Vector2:
	var a: Vector2 = _area()
	return Game.get_machine_pos("scrubber", Vector2(a.x * 0.62, -138.0))


func _fermenter_pos() -> Vector2:
	var a: Vector2 = _area()
	return Game.get_machine_pos("fermenter", Vector2(a.x * 0.74, -96.0))


func _baler_pos() -> Vector2:
	var a: Vector2 = _area()
	return Game.get_machine_pos("baler", Vector2(a.x * 0.85, -118.0))


func _sealer_pos() -> Vector2:
	var a: Vector2 = _area()
	return Game.get_machine_pos("sealer", Vector2(a.x + 95.0, a.y * 0.04))


func _bale_hopper_pos() -> Vector2:
	var a: Vector2 = _area()
	return Game.get_machine_pos("bale_hopper", Vector2(a.x + 96.0, a.y * 0.34))


func _conveyor_pos() -> Vector2:
	return _hopper_pos().lerp(_baler_pos(), 0.5) + Vector2(0.0, -14.0)


func _dock_pos() -> Vector2:
	var a: Vector2 = _area()
	return Game.get_machine_pos("dock", Vector2(a.x + 158.0, a.y * 0.22))


func _waterwheel_pos() -> Vector2:
	var a: Vector2 = _area()
	return Game.get_machine_pos("waterwheel", Vector2(a.x * 0.35 + 160.0, -280.0))


func _bottler_pos() -> Vector2:
	var a: Vector2 = _area()
	return Game.get_machine_pos("bottler", Vector2(a.x * 0.44, -95.0))


func _packing_table_pos() -> Vector2:
	return _bottler_pos()


func _gen_pos() -> Vector2:
	var a: Vector2 = _area()
	return Game.get_machine_pos("gen", Vector2(a.x * 0.56, -182.0))


func _moonshine_pos() -> Vector2:
	# Upper right Barn Hayloft opening right next to Grandpa's Moonshine Still
	return Vector2(-13.6, -126.0)


func station_pos(st_id: String) -> Vector2:
	match st_id:
		"hopper":
			return _hopper_pos()
		"scrubber":
			return _scrubber_pos()
		"fermenter":
			return _fermenter_pos()
		"baler":
			return _baler_pos()
		"bottler", "packing_table":
			return _bottler_pos()
		"gen":
			return _gen_pos()
		"sealer":
			return _sealer_pos()
		"bale_hopper":
			return _bale_hopper_pos()
		"dock":
			return _dock_pos()
		"truck":
			return _truck_home()
		"waterwheel":
			return _waterwheel_pos()
		"moonshine":
			return _moonshine_pos()
	return _hopper_pos()


func _nearest_trough_local_pos(ref_local: Vector2) -> Vector2:
	var best_p: Vector2 = ref_local
	var best_d: float = INF
	for tr: Trough in troughs:
		if not is_instance_valid(tr) or tr.ghost:
			continue
		var lp: Vector2 = tr.global_position - global_position
		var d: float = ref_local.distance_to(lp)
		if d < best_d:
			best_d = d
			best_p = lp
	return best_p


## Evaluates each placed conveyor on the current field:
## Returns Array of Dictionaries (one per conveyor in Game.get_field_conveyors()):
## {"fed_from_hopper": bool, "has_output_target": bool, "from_2d": Vector2, "to_2d": Vector2, "from_station": String, "to_station": String}
func compute_conveyor_flow_states() -> Array:
	var convs: Array = Game.get_field_conveyors()
	var n: int = convs.size()
	var states: Array = []
	if n == 0:
		return states

	var snap_r: float = 125.0
	var trk_home: Vector2 = _truck_home()
	var trk_bed: Vector2 = _truck_bed_pos()
	var dock_p: Vector2 = _dock_pos()

	var from_pts: Array = []
	var to_pts: Array = []
	var any_starts_from_hopper: bool = false
	var any_starts_from_baler: bool = false
	for i in n:
		var cv: Dictionary = convs[i]
		var f_st: String = str(cv.get("from_station", ""))
		var t_st: String = str(cv.get("to_station", ""))
		var f_pt: Vector2 = cv.get("from", cv.get("pos", Vector2.ZERO))
		var t_pt: Vector2 = cv.get("to", cv.get("pos", Vector2.ZERO))

		# Auto-detect when a conveyor's output ("to") was aimed at the Truck or the rear of the Truck's open bed
		if t_st == "" or (t_st == "dock" and (f_st == "dock" or t_pt.x >= dock_p.x + 14.0)):
			if t_pt.distance_to(trk_bed) <= 96.0 or t_pt.distance_to(trk_home) <= 118.0:
				t_st = "truck"
		if f_st == "" and f_pt.distance_to(dock_p) <= 72.0 and t_st == "truck":
			f_st = "dock"

		if f_st == "hopper" or (f_st == "" and Game.is_building_placed("hopper") and f_pt.distance_to(_hopper_pos()) <= snap_r):
			any_starts_from_hopper = true
		if f_st == "baler" or (f_st == "" and Game.is_building_placed("baler") and f_pt.distance_to(_baler_pos()) <= snap_r):
			any_starts_from_baler = true

		if f_st == "trough":
			var sp_tr_f: Vector2 = _nearest_trough_local_pos(f_pt)
			var dir_tr_f: Vector2 = (t_pt - sp_tr_f).normalized() if t_pt.distance_to(sp_tr_f) > 1.0 else Vector2.RIGHT
			f_pt = sp_tr_f + dir_tr_f * 32.0
		elif f_st == "truck":
			var dir_trk_f: Vector2 = (t_pt - trk_bed).normalized() if t_pt.distance_to(trk_bed) > 1.0 else Vector2.LEFT
			f_pt = trk_bed + dir_trk_f * 20.0
		elif f_st == "moonshine":
			f_pt = _moonshine_pos()
		elif f_st != "" and Game.is_building_placed(f_st):
			var sp_f: Vector2 = station_pos(f_st)
			var dir_f: Vector2 = (t_pt - sp_f).normalized() if t_pt.distance_to(sp_f) > 1.0 else Vector2.RIGHT
			f_pt = sp_f + dir_f * 36.0
		if t_st == "trough":
			var sp_tr_t: Vector2 = _nearest_trough_local_pos(t_pt)
			var dir_tr_t: Vector2 = (f_pt - sp_tr_t).normalized() if f_pt.distance_to(sp_tr_t) > 1.0 else Vector2.LEFT
			t_pt = sp_tr_t + dir_tr_t * 32.0
		elif t_st == "truck":
			# Terminate right over the rear lip of the open truck bed so the conveyor ramps into the open cargo bed
			var dir_trk_t: Vector2 = (f_pt - trk_bed).normalized() if f_pt.distance_to(trk_bed) > 1.0 else Vector2.LEFT
			t_pt = trk_bed + Vector2(clampf(dir_trk_t.x * 18.0, -20.0, 12.0), clampf(dir_trk_t.y * 16.0, -14.0, 14.0))
		elif t_st == "moonshine":
			t_pt = _moonshine_pos()
		elif t_st != "" and Game.is_building_placed(t_st):
			var sp_t: Vector2 = station_pos(t_st)
			var dir_t: Vector2 = (f_pt - sp_t).normalized() if f_pt.distance_to(sp_t) > 1.0 else Vector2.LEFT
			t_pt = sp_t + dir_t * 36.0
		from_pts.append(f_pt)
		to_pts.append(t_pt)
		var init_stage: String = "hopper"
		if f_st == "trough":
			init_stage = "raw"
		elif f_st in ["hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "moonshine"]:
			init_stage = f_st
		elif f_st == "dock":
			init_stage = "sealer" if Game.is_building_placed("sealer") else "baler"
		states.append({
			"fed_from_hopper": false,
			"has_output_target": false,
			"from_2d": f_pt,
			"to_2d": t_pt,
			"from_station": f_st,
			"to_station": t_st,
			"product_stage": init_stage,
		})

	var active_stations: Dictionary = {"trough": true}
	if Game.is_building_placed("hopper"):
		active_stations["hopper"] = true
		if not any_starts_from_hopper and Game.is_building_placed("baler"):
			active_stations["baler"] = true
	if active_stations.has("baler") and not any_starts_from_baler and Game.is_building_placed("dock"):
		active_stations["dock"] = true

	# Propagate flow iteratively from starting equipment across connected conveyors and intermediate buildings
	var all_station_ids: Array = ["hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "moonshine", "dock", "truck"]
	var changed: bool = true
	var guard: int = 0
	while changed and guard < 16:
		changed = false
		guard += 1
		for i in n:
			if bool(states[i]["fed_from_hopper"]):
				continue
			var f_pt: Vector2 = from_pts[i]
			var f_st: String = str(states[i]["from_station"])
			var is_fed: bool = false
			var resolved_stage: String = str(states[i].get("product_stage", "hopper"))
			if f_st != "" and active_stations.has(f_st):
				is_fed = true
				if f_st == "trough":
					resolved_stage = "raw"
				elif f_st == "dock":
					resolved_stage = "sealer" if active_stations.has("sealer") else "baler"
				else:
					resolved_stage = f_st
			if not is_fed:
				for tr: Trough in troughs:
					if is_instance_valid(tr) and not tr.ghost:
						var tr_lp: Vector2 = tr.global_position - global_position
						if f_pt.distance_to(tr_lp) <= snap_r:
							is_fed = true
							resolved_stage = "raw"
							break
			if not is_fed:
				for st_id: String in active_stations.keys():
					if st_id == "trough":
						continue
					if (st_id == "moonshine" or Game.is_building_placed(st_id)) and f_pt.distance_to(station_pos(st_id)) <= snap_r:
						is_fed = true
						resolved_stage = ("sealer" if active_stations.has("sealer") else "baler") if st_id == "dock" else st_id
						break
			if not is_fed:
				for j in n:
					if i != j and bool(states[j]["fed_from_hopper"]):
						if f_pt.distance_to(to_pts[j]) <= snap_r * 0.85:
							is_fed = true
							var j_to_st: String = str(states[j].get("to_station", ""))
							resolved_stage = "moonshine" if j_to_st == "moonshine" else str(states[j].get("product_stage", "hopper"))
							break
			if is_fed:
				states[i]["fed_from_hopper"] = true
				states[i]["product_stage"] = resolved_stage
				changed = true
				# Check if this conveyor's output ("to") feeds a downstream building
				var t_pt: Vector2 = to_pts[i]
				var t_st: String = str(states[i]["to_station"])
				if t_st != "" and t_st != "trough" and (t_st == "moonshine" or Game.is_building_placed(t_st)) and not active_stations.has(t_st):
					active_stations[t_st] = true
				else:
					for st_id2: String in all_station_ids:
						var st_ref: Vector2 = trk_bed if st_id2 == "truck" else station_pos(st_id2)
						if (st_id2 == "moonshine" or Game.is_building_placed(st_id2)) and (t_pt.distance_to(st_ref) <= snap_r or t_pt.distance_to(station_pos(st_id2)) <= snap_r):
							active_stations[st_id2] = true
				if active_stations.has("hopper") and not any_starts_from_hopper and Game.is_building_placed("baler"):
					active_stations["baler"] = true
				if active_stations.has("baler") and not any_starts_from_baler and Game.is_building_placed("dock"):
					active_stations["dock"] = true

	# Determine for each conveyor whether its output ("to") has somewhere to go (a building, parked truck, or another conveyor's input)
	for i in n:
		var t_pt: Vector2 = to_pts[i]
		var t_st: String = str(states[i]["to_station"])
		var has_dest: bool = false
		if t_st == "truck":
			has_dest = true
		elif t_st == "moonshine":
			has_dest = true
		elif t_st != "" and t_st != "trough" and Game.is_building_placed(t_st):
			has_dest = true
		else:
			for st_id3: String in ["hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "moonshine", "dock", "truck"]:
				var st_ref3: Vector2 = trk_bed if st_id3 == "truck" else station_pos(st_id3)
				if (st_id3 == "moonshine" or Game.is_building_placed(st_id3)) and (t_pt.distance_to(st_ref3) <= snap_r or t_pt.distance_to(station_pos(st_id3)) <= snap_r):
					if st_id3 != str(states[i]["from_station"]):
						has_dest = true
						break
		if not has_dest:
			for j in n:
				if i != j and t_pt.distance_to(from_pts[j]) <= snap_r * 0.85:
					has_dest = true
					break
		states[i]["has_output_target"] = has_dest

	return states


func has_conveyor_out_of_hopper() -> bool:
	if Game.get_field_conveyors().is_empty():
		return Game.is_building_placed("hopper") and Game.is_building_placed("baler")
	var snap_r: float = 125.0
	var any_starts_from_hopper: bool = false
	for st: Dictionary in compute_conveyor_flow_states():
		var f_st: String = str(st.get("from_station", ""))
		var f_pt: Vector2 = st.get("from_2d", Vector2.ZERO)
		if f_st == "hopper" or (Game.is_building_placed("hopper") and f_pt.distance_to(_hopper_pos()) <= snap_r):
			any_starts_from_hopper = true
		if bool(st["fed_from_hopper"]):
			return true
	if not any_starts_from_hopper:
		return Game.is_building_placed("hopper") and Game.is_building_placed("baler")
	return false


func is_hopper_connected_to_baler() -> bool:
	if not Game.is_building_placed("hopper") and not Game.is_building_placed("baler"):
		return false
	if Game.get_field_conveyors().is_empty():
		return Game.is_building_placed("hopper") and Game.is_building_placed("baler")
	var snap_r: float = 125.0
	var b_pos: Vector2 = _baler_pos()
	var d_pos: Vector2 = _dock_pos()
	var t_pos: Vector2 = _truck_home()
	var tb_pos: Vector2 = _truck_bed_pos()
	var any_starts_from_hopper: bool = false
	for st: Dictionary in compute_conveyor_flow_states():
		var f_st: String = str(st.get("from_station", ""))
		var f_pt: Vector2 = st.get("from_2d", Vector2.ZERO)
		if f_st == "hopper" or (Game.is_building_placed("hopper") and f_pt.distance_to(_hopper_pos()) <= snap_r):
			any_starts_from_hopper = true
		if bool(st["fed_from_hopper"]):
			var tst: String = str(st["to_station"])
			var to_pt: Vector2 = st["to_2d"] as Vector2
			if tst in ["baler", "dock", "truck"] or to_pt.distance_to(b_pos) <= snap_r or to_pt.distance_to(d_pos) <= snap_r or to_pt.distance_to(t_pos) <= snap_r or to_pt.distance_to(tb_pos) <= snap_r:
				return true
	if not any_starts_from_hopper:
		return Game.is_building_placed("hopper") and Game.is_building_placed("baler")
	return false


## Returns the active conveyor flow state dictionary that feeds the Truck, or an empty Dictionary if none.
func get_active_truck_conveyor_state() -> Dictionary:
	var snap_r: float = 125.0
	var t_pos: Vector2 = _truck_home()
	var tb_pos: Vector2 = _truck_bed_pos()
	for st: Dictionary in compute_conveyor_flow_states():
		if bool(st.get("fed_from_hopper", false)):
			var tst: String = str(st.get("to_station", ""))
			var to_pt: Vector2 = st.get("to_2d", Vector2.ZERO)
			if tst == "truck" or to_pt.distance_to(tb_pos) <= snap_r or to_pt.distance_to(t_pos) <= snap_r:
				return st
	return {}


## Returns true when any active conveyor from the Hopper pipeline reaches or exits Grandpa's Hayloft Moonshine Still.
func is_moonshine_still_fed() -> bool:
	var states: Array = compute_conveyor_flow_states()
	for st: Dictionary in states:
		if bool(st.get("fed_from_hopper", false)):
			var f_st: String = str(st.get("from_station", ""))
			var t_st: String = str(st.get("to_station", ""))
			if f_st == "moonshine" or t_st == "moonshine":
				return true
			if (st.get("to_2d", Vector2.ZERO) as Vector2).distance_to(_moonshine_pos()) <= 96.0:
				return true
	return false


## Evaluates which stations are actively wired into the conveyor pipeline and computes live value/speed multipliers.
func get_connected_pipeline_summary() -> Dictionary:
	var convs: Array = Game.get_field_conveyors()
	var flow_states: Array = compute_conveyor_flow_states()
	var wired: Dictionary = {"trough": true}
	if Game.is_building_placed("hopper"):
		wired["hopper"] = true
	if convs.is_empty():
		for st_id: String in ["scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock"]:
			if Game.is_building_placed(st_id):
				wired[st_id] = true
		wired["truck"] = true
	else:
		var snap_r: float = 125.0
		var any_from_hopper: bool = false
		var any_from_baler: bool = false
		for st: Dictionary in flow_states:
			var f_st: String = str(st.get("from_station", ""))
			var f_pt: Vector2 = st.get("from_2d", Vector2.ZERO)
			if f_st == "hopper" or (Game.is_building_placed("hopper") and f_pt.distance_to(_hopper_pos()) <= snap_r):
				any_from_hopper = true
			if f_st == "baler" or (Game.is_building_placed("baler") and f_pt.distance_to(_baler_pos()) <= snap_r):
				any_from_baler = true
			if bool(st.get("fed_from_hopper", false)):
				if f_st != "":
					wired[f_st] = true
				var t_st: String = str(st.get("to_station", ""))
				var t_pt: Vector2 = st.get("to_2d", Vector2.ZERO)
				if t_st != "":
					wired[t_st] = true
				for cand: String in ["hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "moonshine", "dock", "truck"]:
					var ref_p: Vector2 = _truck_bed_pos() if cand == "truck" else station_pos(cand)
					if (cand in ["truck", "moonshine"] or Game.is_building_placed(cand)) and (t_pt.distance_to(ref_p) <= snap_r or t_pt.distance_to(station_pos(cand)) <= snap_r or f_pt.distance_to(station_pos(cand)) <= snap_r):
						wired[cand] = true
		if wired.has("hopper") and not any_from_hopper and Game.is_building_placed("baler"):
			wired["baler"] = true
		if wired.has("baler") and not any_from_baler and Game.is_building_placed("dock"):
			wired["dock"] = true
		if wired.has("dock"):
			wired["truck"] = true

	var bypassed_baler: bool = (not convs.is_empty()) and wired.has("truck") and not wired.has("baler")
	var val_mult: float = 0.75 if bypassed_baler else 1.0
	var spd_mult: float = 1.0
	for m_id: String in ["scrubber", "fermenter", "sealer", "bale_hopper"]:
		if wired.has(m_id) and Game.is_building_placed(m_id):
			var lv: int = Game.yard_machine_level(m_id)
			var def: Dictionary = Game.get_yard_machine_def(m_id)
			if lv > 0 and not def.is_empty():
				val_mult *= 1.0 + float(def.get("value_bonus", 0.30)) * float(lv)
				spd_mult *= 1.0 + float(def.get("speed_bonus", 0.15)) * float(lv)

	var moonshine_fed: bool = wired.has("moonshine") or is_moonshine_still_fed()
	if moonshine_fed:
		wired["moonshine"] = true
		val_mult *= 1.75
		spd_mult *= 1.25

	var names_map: Dictionary = {
		"trough": "Trough",
		"hopper": "Hopper",
		"scrubber": "Washer",
		"fermenter": "Spice Vat",
		"baler": "Baler",
		"sealer": "Sealer",
		"bale_hopper": "Bale Hopper",
		"moonshine": "Moonshine Still",
		"dock": "Dock",
		"truck": "Truck",
	}
	var chain_parts: Array = []
	for step_id: String in ["trough", "hopper", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "moonshine", "dock", "truck"]:
		if wired.has(step_id) and (step_id in ["trough", "truck", "moonshine"] or Game.is_building_placed(step_id)):
			chain_parts.append(str(names_map.get(step_id, step_id)))
	if Game.hayloft_secret_claimed:
		val_mult *= 1.25
	if diet_bonus_timer > 0.0:
		val_mult *= 1.35
	for boost_id: String in ["waterwheel", "scrubber", "fermenter", "sealer", "bale_hopper", "dock"]:
		if float(station_boost_timers.get(boost_id, 0.0)) > 0.0:
			spd_mult *= 1.25
			val_mult *= 1.08
	return {
		"wired": wired,
		"value_mult": val_mult,
		"speed_mult": spd_mult,
		"chain_text": " > ".join(chain_parts),
		"bypassed_baler": bypassed_baler,
	}


func boost_station(st_id: String, duration: float = 15.0) -> void:
	station_boost_timers[st_id] = maxf(float(station_boost_timers.get(st_id, 0.0)), duration)
	if st_id == "hopper":
		_hopper_jiggle = 1.0
	elif st_id == "baler":
		_baler_jiggle = 1.0


func get_station_boost_mult(st_id: String) -> float:
	return 1.5 if float(station_boost_timers.get(st_id, 0.0)) > 0.0 else 1.0


func get_station_cnc_status(st_id: String) -> Dictionary:
	var eff: float = clampf(Game.mill_power_efficiency(), 0.0, 1.0)
	var state: String = "green"
	var reason: String = "Operating Normally"
	if st_id in ["waterwheel", "gen"]:
		var sup_i: int = int(roundf(Game.total_power_supply()))
		var dem_i: int = int(roundf(Game.mill_power_demand()))
		var pct_i: int = int(roundf(eff * 100.0))
		if eff < 0.50:
			state = "red"
			reason = "Overloaded! %d kW Out / %d kW Demand (%d%%)" % [sup_i, dem_i, pct_i]
		elif eff < 0.98:
			state = "yellow"
			reason = "Low Reserve: %d kW Out / %d kW Demand (%d%%)" % [sup_i, dem_i, pct_i]
		elif st_id == "gen":
			reason = "Bio-Gas Fuel: %d%% | %d kW Grid Out" % [int(roundf(Game.biogas_fuel)), sup_i]
		else:
			reason = "Powering Mill: %d kW Out / %d kW Demand (%d%%)" % [sup_i, dem_i, pct_i]
		return {"state": state, "reason": reason}
	if st_id in ["bottler", "packing_table"]:
		if Game.yard_machine_level("bottler") <= 0:
			return {"state": "green", "reason": "Manual Packing Table (Carry Blarf -> Pack Box -> Load Truck)"}
		if packing_boxes_ready.size() >= 6:
			return {"state": "yellow", "reason": "Output Full (%d Boxes Ready -> Carry to Truck or Buy Dock)" % packing_boxes_ready.size()}
		return {"state": "green", "reason": "Bottler Lv.%d (%d Ready)" % [Game.yard_machine_level("bottler"), packing_boxes_ready.size()]}
	if st_id == "hopper":
		var cap_h_s: float = maxf(1.0, hopper_capacity())
		if not has_conveyor_out_of_hopper():
			state = "red"
			reason = "Needs Outbound Conveyor [C]"
		elif hopper_bottlenecked and baler_bottlenecked:
			state = "red"
			reason = "Backed Up: Downstream Clog at Baler"
		elif hopper_bottlenecked:
			state = "red"
			reason = "Output Blocked / Overflowing"
		elif baler_bottlenecked and hopper_slop >= cap_h_s * 0.40:
			state = "yellow"
			reason = "Backing Up (Baler Clogged Downstream)"
		elif not is_station_powered(st_id):
			state = "yellow"
			reason = "Needs Power Line [C][C] from Waterwheel"
		elif eff < 0.98:
			state = "yellow"
			reason = "Running Slow: Low Hydro Power (%d%%)" % int(roundf(eff * 100.0))
		elif hopper_slop >= cap_h_s * 0.80:
			state = "yellow"
			reason = "Nearly Full"
		return {"state": state, "reason": reason}
	if st_id in ["scrubber", "fermenter", "sealer", "bale_hopper"]:
		if not is_station_wired(st_id):
			state = "red"
			reason = "Connect Conveyor [C] into Pipeline"
		elif st_id == "bale_hopper" and held_bales.size() >= bale_hopper_capacity():
			state = "red"
			reason = "Holding Hopper Full (Backing Up Baler)"
		elif st_id in ["scrubber", "fermenter", "sealer"] and baler_bottlenecked:
			state = "red"
			reason = "Backed Up: Downstream Clog at %s" % ("Dock/Hopper" if st_id == "sealer" else "Baler")
		elif not is_station_powered(st_id):
			state = "yellow"
			reason = "Needs Power Line [C][C] from Waterwheel"
		elif eff < 0.98:
			state = "yellow"
			reason = "Running Slow: Low Hydro Power (%d%%)" % int(roundf(eff * 100.0))
		elif st_id == "bale_hopper" and not held_bales.is_empty() and truck_state != TruckState.AT_DOCK:
			state = "green"
			reason = "Holding %d / %d Bales (Truck Away)" % [held_bales.size(), bale_hopper_capacity()]
		return {"state": state, "reason": reason}
	if st_id == "baler":
		if not is_station_wired("baler"):
			state = "red"
			reason = "Connect Conveyor [C] from Hopper"
		elif baler_bottlenecked:
			state = "red"
			reason = "Backed Up: Dock & Holding Hopper Full" if Game.is_building_placed("bale_hopper") else "Backed Up: Dock Full (Build Bale Hopper)"
		elif not is_station_powered(st_id):
			state = "yellow"
			reason = "Needs Power Line [C][C] from Waterwheel"
		elif eff < 0.98:
			state = "yellow"
			reason = "Running Slow: Low Hydro Power (%d%%)" % int(roundf(eff * 100.0))
		elif hopper_slop <= 0.1 and baler_progress <= 0.01:
			state = "yellow"
			reason = "Waiting for Blarf from Hopper"
		return {"state": state, "reason": reason}
	if st_id == "dock":
		if not is_station_wired("dock"):
			state = "red"
			reason = "Connect Conveyor [C] from Baler"
		elif dock_bales.size() >= dock_capacity():
			state = "red"
			reason = "Dock Full (Backing Up Upstream)" if truck_state != TruckState.AT_DOCK else "Dock Full (Ring Bell / Press [L] to Dispatch)"
		elif not is_station_powered(st_id):
			state = "yellow"
			reason = "Needs Power Line [C][C] from Waterwheel"
		elif eff < 0.98:
			state = "yellow"
			reason = "Running Slow: Low Hydro Power (%d%%)" % int(roundf(eff * 100.0))
		elif not dock_bales.is_empty() and truck_state != TruckState.AT_DOCK:
			state = "yellow"
			reason = "Awaiting Truck Return"
		return {"state": state, "reason": reason}
	return {"state": state, "reason": reason}


func connected_value_mult() -> float:
	return float(get_connected_pipeline_summary().get("value_mult", 1.0))


func connected_speed_mult() -> float:
	return float(get_connected_pipeline_summary().get("speed_mult", 1.0))


func is_station_wired(st_id: String) -> bool:
	var wired: Dictionary = get_connected_pipeline_summary().get("wired", {})
	return wired.has(st_id)


func get_power_line_states() -> Array:
	var lines: Array = Game.get_field_power_lines()
	var powered_set: Dictionary = {}
	if Game.is_building_placed("waterwheel"):
		powered_set["waterwheel"] = true
	if Game.is_building_placed("gen"):
		powered_set["gen"] = true
	var snap_r: float = 72.0
	var adj: Dictionary = {}
	var powerable: Array = ["waterwheel", "gen", "hopper", "bottler", "scrubber", "fermenter", "baler", "sealer", "bale_hopper", "dock"]
	var out: Array = []
	for pl: Dictionary in lines:
		var f_pt: Vector2 = Vector2(pl.get("from", Vector2.ZERO))
		var t_pt: Vector2 = Vector2(pl.get("to", Vector2.ZERO))
		var f_st: String = str(pl.get("from_station", ""))
		var t_st: String = str(pl.get("to_station", ""))
		if f_st == "":
			for cand: String in powerable:
				if Game.is_building_placed(cand) and f_pt.distance_to(station_pos(cand)) <= snap_r:
					f_st = cand
					break
		if t_st == "":
			for cand: String in powerable:
				if Game.is_building_placed(cand) and t_pt.distance_to(station_pos(cand)) <= snap_r:
					t_st = cand
					break
		var f_pos: Vector2 = station_pos(f_st) if (f_st != "" and Game.is_building_placed(f_st)) else f_pt
		var t_pos: Vector2 = station_pos(t_st) if (t_st != "" and Game.is_building_placed(t_st)) else t_pt
		if f_st != "" and t_st != "" and f_st != t_st:
			if not adj.has(f_st):
				adj[f_st] = []
			if not adj.has(t_st):
				adj[t_st] = []
			(adj[f_st] as Array).append(t_st)
			(adj[t_st] as Array).append(f_st)
		out.append({
			"from_2d": f_pos,
			"to_2d": t_pos,
			"from_station": f_st,
			"to_station": t_st,
			"energized": false,
		})
	var queue: Array = []
	if powered_set.has("waterwheel"):
		queue.append("waterwheel")
	if powered_set.has("gen"):
		queue.append("gen")
	while not queue.is_empty():
		var cur: String = str(queue.pop_front())
		for nxt: String in adj.get(cur, []):
			if not powered_set.has(nxt):
				powered_set[nxt] = true
				queue.append(nxt)
	for entry: Dictionary in out:
		var fs: String = str(entry["from_station"])
		var ts: String = str(entry["to_station"])
		entry["energized"] = (fs != "" and powered_set.has(fs)) or (ts != "" and powered_set.has(ts))
	return out


func is_station_powered(st_id: String) -> bool:
	if st_id in ["waterwheel", "gen", "packing_table"]:
		return true
	if st_id == "bottler" and Game.yard_machine_level("bottler") <= 1:
		return true
	if st_id == "dock" and Game.yard_machine_level("dock") <= 1:
		return true
	if st_id in ["hopper", "baler"]:
		return Game.is_building_placed(st_id)
	return is_station_grid_boosted(st_id)


func is_station_grid_boosted(st_id: String) -> bool:
	if not Game.is_building_placed("waterwheel") and not Game.is_building_placed("gen"):
		return false
	if st_id in ["waterwheel", "gen"]:
		return true
	var pl_states: Array = get_power_line_states()
	for entry: Dictionary in pl_states:
		if bool(entry.get("energized", false)) and (str(entry.get("from_station", "")) == st_id or str(entry.get("to_station", "")) == st_id):
			return true
	return false


func station_power_mult(st_id: String) -> float:
	var eff: float = Game.mill_power_efficiency()
	if is_station_grid_boosted(st_id):
		return eff * 1.25
	return eff


## Returns the local 2D position of a station's Input (left/teal) or Output (right/gold) connection port node.
func get_station_port_pos(st_id: String, is_output: bool, trough_ref: Vector2 = Vector2.ZERO) -> Vector2:
	match st_id:
		"trough":
			var tp: Vector2 = _nearest_trough_local_pos(trough_ref)
			return tp + (Vector2(34.0, -4.0) if is_output else Vector2(-34.0, -4.0))
		"hopper":
			return _hopper_pos() + (Vector2(56.0, -12.0) if is_output else Vector2(-56.0, -12.0))
		"scrubber":
			return _scrubber_pos() + (Vector2(48.0, -10.0) if is_output else Vector2(-48.0, -10.0))
		"fermenter":
			return _fermenter_pos() + (Vector2(48.0, -10.0) if is_output else Vector2(-48.0, -10.0))
		"baler":
			return _baler_pos() + (Vector2(58.0, -12.0) if is_output else Vector2(-58.0, -12.0))
		"bottler", "packing_table":
			return _bottler_pos() + (Vector2(48.0, -8.0) if is_output else Vector2(-48.0, -8.0))
		"gen":
			return _gen_pos() + (Vector2(48.0, -10.0) if is_output else Vector2(-48.0, -10.0))
		"sealer":
			return _sealer_pos() + (Vector2(48.0, -10.0) if is_output else Vector2(-48.0, -10.0))
		"bale_hopper":
			return _bale_hopper_pos() + (Vector2(44.0, -10.0) if is_output else Vector2(-44.0, -10.0))
		"moonshine":
			return _moonshine_pos() + (Vector2(26.0, 12.0) if is_output else Vector2(26.0, -12.0))
		"dock":
			return _dock_pos() + (Vector2(54.0, -8.0) if is_output else Vector2(-54.0, -8.0))
		"truck":
			return _truck_bed_pos() + (Vector2(28.0, 0.0) if is_output else Vector2(-24.0, 0.0))
	return station_pos(st_id)


## Finds the nearest station IN or OUT port node within hit_r in local 2D coordinates.
func find_port_at_local(local_pt: Vector2, hit_r: float = 28.0) -> Dictionary:
	var best: Dictionary = {}
	var best_d: float = hit_r
	for tr: Trough in troughs:
		if is_instance_valid(tr) and not tr.ghost:
			var tr_lp: Vector2 = tr.global_position - global_position
			var out_p: Vector2 = tr_lp + Vector2(34.0, -4.0)
			var d_tr: float = local_pt.distance_to(out_p)
			if d_tr <= best_d:
				best_d = d_tr
				best = {"station": "trough", "is_output": true, "pos": out_p}
	for st_id: String in ["hopper", "scrubber", "fermenter", "baler", "bottler", "packing_table", "sealer", "bale_hopper", "gen", "moonshine", "dock", "truck"]:
		if st_id != "truck" and st_id != "moonshine" and not Game.is_building_placed(st_id):
			continue
		for is_out: bool in [true, false]:
			if st_id == "truck" and is_out:
				continue
			var p_pos: Vector2 = get_station_port_pos(st_id, is_out)
			var d: float = local_pt.distance_to(p_pos)
			if d <= best_d:
				best_d = d
				best = {"station": st_id, "is_output": is_out, "pos": p_pos}
	return best


## True when there is actual blarf/cud/bales moving through the mill pipeline so conveyors only display lumps when active.
func has_pipeline_product_flowing() -> bool:
	if hopper_slop > 0.005 or not _belt_lumps.is_empty() or baler_progress > 0.005 or not _sliding_bales.is_empty() or not dock_bales.is_empty():
		return true
	for tr: Trough in troughs:
		if is_instance_valid(tr) and not tr.ghost and tr.slop > 0.005:
			return true
	return false


func load_and_dispatch_truck_now() -> bool:
	if truck_state != TruckState.AT_DOCK:
		return false
	var cap_truck: int = truck_capacity()
	# Move any sliding bales immediately onto the dock
	while not _sliding_bales.is_empty():
		var sb: Dictionary = _sliding_bales.pop_front()
		dock_bales.append({"value": sb["value"], "helper": sb["helper"]})
	# If dock is empty but Baler or Hopper has enough cud, press an instant bale so manual load feels responsive
	if dock_bales.is_empty() and truck_bales.is_empty() and _flying_bales.is_empty():
		if baler_progress >= 0.20:
			dock_bales.append({
				"value": maxf(1.0, baler_value * connected_value_mult()),
				"helper": baler_from_helper,
			})
			baler_progress = 0.0
			baler_value = 0.0
			baler_from_helper = false
			_baler_jiggle = 1.0
		elif hopper_slop >= 0.45:
			var take_slop: float = minf(hopper_slop, 1.0)
			var frac: float = take_slop / maxf(0.001, hopper_slop)
			var take_val: float = hopper_value * frac
			hopper_slop = maxf(0.0, hopper_slop - take_slop)
			hopper_value = maxf(0.0, hopper_value - take_val)
			dock_bales.append({
				"value": maxf(1.0, take_val * connected_value_mult()),
				"helper": hopper_from_helper,
			})
			_hopper_jiggle = 0.75
			_baler_jiggle = 1.0
	# Load as many dock bales onto the truck as fit
	var loaded_any: bool = false
	while not dock_bales.is_empty() and (truck_bales.size() + _flying_bales.size()) < cap_truck:
		var bale: Dictionary = dock_bales.pop_front()
		var slot_idx: int = truck_bales.size() + _flying_bales.size()
		_flying_bales.append({
			"t": 0.0,
			"from": _dock_slot_pos(0),
			"to": _truck_slot_pos(slot_idx, 0.0),
			"value": bale["value"],
			"helper": bale["helper"],
		})
		loaded_any = true
	# If truck already has bales on the flatbed and nothing is mid-air, dispatch immediately!
	if not truck_bales.is_empty() and _flying_bales.is_empty():
		_idle_dispatch_timer = DOCK_WAIT_SECONDS + 0.1
		return true
	elif loaded_any:
		# Shorten dispatch wait so the truck departs right after these flying bales land
		_idle_dispatch_timer = DOCK_WAIT_SECONDS - 0.5
		return true
	return false


## Ordered list of active processing nodes along the free auto-conveyor chain:
## Hopper -> (Scrubber) -> (Fermenter) -> Baler -> (Sealer) -> Dock
func active_chain_positions() -> Array:
	var pts: Array = [_hopper_pos()]
	if Game.yard_machine_level("scrubber") > 0 and is_station_wired("scrubber"):
		pts.append(_scrubber_pos())
	if Game.yard_machine_level("fermenter") > 0 and is_station_wired("fermenter"):
		pts.append(_fermenter_pos())
	pts.append(_baler_pos())
	if Game.yard_machine_level("sealer") > 0 and is_station_wired("sealer"):
		pts.append(_sealer_pos())
	pts.append(_dock_pos())
	return pts


## Evaluates how compactly the player has arranged their yard machinery:
## shorter conveyor runs between connected stages grant up to +35% flow speed!
func layout_efficiency_mult() -> float:
	var pts: Array = active_chain_positions()
	if pts.size() < 2:
		return 1.0
	var total_dist: float = 0.0
	for i in range(pts.size() - 1):
		total_dist += (pts[i] as Vector2).distance_to(pts[i + 1] as Vector2)
	var avg_span: float = total_dist / float(pts.size() - 1)
	# Ideal compact span is ~140-260 px (~8m-15m in 3D); tighter layout = up to 1.35x speed!
	var bonus: float = clampf(1.0 - (avg_span - 140.0) / 520.0, 0.0, 1.0) * 0.35
	return 1.0 + bonus


func _truck_home() -> Vector2:
	var a: Vector2 = _area()
	return Vector2(a.x + 158.0, a.y * 0.56)


func _truck_bed_pos() -> Vector2:
	var a: Vector2 = _area()
	return Vector2(a.x + 158.0, a.y * 0.56)


func _board_pos() -> Vector2:
	var a: Vector2 = _area()
	return Vector2(a.x + 158.0, a.y * 0.82)


func pipe_level() -> int:
	return Game.level_of("drain_pipe")


func hopper_level() -> int:
	return Game.level_of("silo_hopper")


func belt_level() -> int:
	return Game.level_of("auger_screw") + Game.level_of("greased_wheels")


func baler_level() -> int:
	return Game.level_of("hydraulic_baler")


func dock_level() -> int:
	return maxi(Game.yard_machine_level("dock"), Game.level_of("cud_cart") + Game.level_of("caddie_cart"))


func truck_level() -> int:
	return Game.level_of("flatbed_truck") + Game.level_of("turbo_diesel")


func hopper_capacity() -> float:
	return Game.stat("hopper_capacity")


func hopper_conveyance() -> float:
	var mult: float = 1.65 if overdrive_timer > 0.0 else 1.0
	return Game.stat("hopper_conveyance") * mult * get_station_boost_mult("hopper") * connected_speed_mult() * layout_efficiency_mult()


func baler_speed() -> float:
	var mult: float = 1.65 if overdrive_timer > 0.0 else 1.0
	return Game.stat("baler_speed") * mult * get_station_boost_mult("baler") * connected_speed_mult() * layout_efficiency_mult()


func dock_capacity() -> int:
	return maxi(2, int(roundf(Game.stat("dock_capacity"))))


func bale_hopper_capacity() -> int:
	if not Game.is_building_placed("bale_hopper"):
		return 0
	return 8 * maxi(1, Game.yard_machine_level("bale_hopper"))


func truck_capacity() -> int:
	return maxi(1, int(roundf(Game.stat("truck_capacity"))))


func truck_speed() -> float:
	return Game.stat("truck_speed")


## Finds the next available upgrade for a given station ("hopper", "belt", "baler", "dock", "truck")
## so players can see and buy equipment upgrades directly on the playing field!
func _station_upgrade(station: String) -> UpgradeData:
	var ids: Array = []
	match station:
		"hopper":
			ids = ["silo_hopper", "drain_pipe"]
		"belt":
			ids = ["auger_screw", "greased_wheels"]
		"baler":
			ids = ["hydraulic_baler"]
		"dock":
			ids = ["cud_cart", "caddie_cart"]
		"truck":
			ids = ["flatbed_truck", "turbo_diesel"]
		"trough":
			ids = ["deeper_troughs", "more_troughs"]
	var best: UpgradeData = null
	var best_cost: float = INF
	for u: UpgradeData in Upgrades.ALL:
		if u.id in ids and Game.is_unlocked(u) and not Game.is_maxed(u):
			var c: float = Game.cost_of(u)
			if c < best_cost:
				best_cost = c
				best = u
	return best


## Clicking any of the perimeter mill stations manually cranks/boosts the machinery and dispatches the truck.
func hit_and_boost(world_point: Vector2) -> bool:
	var local: Vector2 = world_point - global_position
	var a: Vector2 = _area()
	var top_bounds := Rect2(Vector2(a.x * 0.28, -280.0), Vector2(a.x * 0.72 + 240.0, 240.0))
	var right_bounds := Rect2(Vector2(a.x + 30.0, -60.0), Vector2(310.0, a.y * 0.94 + 80.0))
	if not top_bounds.has_point(local) and not right_bounds.has_point(local):
		return false

	_advance_pipeline(0.35)
	if truck_state == TruckState.AT_DOCK and not truck_bales.is_empty() and _flying_bales.is_empty():
		truck_state = TruckState.DRIVING_OUT
		_has_supply_crate = truck_bales.size() >= truck_capacity()
		_spawn_steam(_truck_home() + Vector2(-62.0, 4.0), Vector2(-38.0, -18.0), 9.0)
		Sfx.play("place", -8.0, 0.08)
	else:
		Sfx.play("thud", -12.0, 0.12)
	_baler_jiggle = 1.0
	_hopper_jiggle = 0.7
	return true


func deposit_from_cart(slop_amount: float, value_amount: float) -> void:
	hopper_slop += slop_amount
	hopper_value += value_amount
	hopper_from_helper = true
	_hopper_jiggle = 1.0


## Gently nudges just enough slop out of a full trough so the goat can barf
## without ever getting blocked, while leaving the rest in the trough to visibly pump!
func force_pump_trough(trough: Trough) -> void:
	if trough != null and is_instance_valid(trough) and trough.is_full():
		var shift: float = minf(trough.slop, 0.85)
		var frac: float = shift / maxf(0.001, trough.slop)
		var val_shift: float = trough.stored_value * frac
		trough.slop = maxf(0.0, trough.slop - shift)
		trough.stored_value = maxf(0.0, trough.stored_value - val_shift)
		hopper_slop += shift
		hopper_value += val_shift
		trough.pipe_blocked = false
		_hopper_jiggle = 0.65
		_pipe_flow = fposmod(_pipe_flow + 0.08, 1.0)
	_advance_pipeline(0.20)


func _process(delta: float) -> void:
	_time += delta
	overdrive_timer = maxf(0.0, overdrive_timer - delta)
	if diet_bonus_timer > 0.0:
		diet_bonus_timer = maxf(0.0, diet_bonus_timer - delta)
		if diet_bonus_timer <= 0.0:
			diet_bonus_kind = ""
	for k in station_boost_timers.keys():
		var rem: float = float(station_boost_timers.get(k, 0.0)) - delta
		if rem <= 0.0:
			station_boost_timers.erase(k)
		else:
			station_boost_timers[k] = rem
	_hopper_jiggle = maxf(0.0, _hopper_jiggle - delta * 3.2)
	_baler_jiggle = maxf(0.0, _baler_jiggle - delta * 3.2)
	_truck_bounce = maxf(0.0, _truck_bounce - delta * 3.8)
	_contract_banner_flash = maxf(0.0, _contract_banner_flash - delta * 1.4)
	if is_moonshine_still_fed() and has_pipeline_product_flowing():
		overdrive_timer = maxf(overdrive_timer, 2.0)
		Game.frenzy_timer = maxf(Game.frenzy_timer, 2.0)
		_moonshine_dividend_timer += delta
		if _moonshine_dividend_timer >= 4.0:
			_moonshine_dividend_timer -= 4.0
			var div_cash: float = roundf((25.0 + float(Game.field_index) * 35.0) * connected_value_mult())
			Game.deliver(div_cash, true)
			sale_completed.emit(div_cash, global_position + _moonshine_pos(), true)
	else:
		_moonshine_dividend_timer = 0.0
	_advance_pipeline(delta)
	_update_particles(delta)
	queue_redraw()


func scoop_raw_blarf_from_trough(tr: Trough, max_slop: float = 2.0) -> Dictionary:
	if tr == null or not is_instance_valid(tr) or tr.ghost or tr.slop <= 0.01:
		return {"slop": 0.0, "value": 0.0}
	var take_s: float = minf(tr.slop, max_slop)
	var frac: float = take_s / maxf(0.0001, tr.slop)
	var take_v: float = tr.stored_value * frac
	tr.slop = maxf(0.0, tr.slop - take_s)
	tr.stored_value = maxf(0.0, tr.stored_value - take_v)
	if tr.slop <= 0.001:
		tr.slop = 0.0
		tr.stored_value = 0.0
	return {"slop": take_s, "value": take_v}


func deposit_raw_blarf_at_table(slop_amt: float, val_amt: float) -> Dictionary:
	if slop_amt <= 0.005:
		return {"packed": false}
	if Game.yard_machine_level("bottler") <= 0:
		# Manual Minute 0-2 Packing Table: immediately packs into a Blarf Box for hand delivery to Pickup Truck
		var base_pay: float = maxf(35.0, val_amt * 2.6)
		if Game.total_truck_loads == 0:
			base_pay = maxf(68.0, base_pay)  # Guarantees first truck trip pays for Packager ($35) + 1 Conveyor ($20)
		return {
			"packed": true,
			"kind": "box",
			"value": base_pay * connected_value_mult(),
			"helper": false,
			"sealed": false,
		}
	# Automated Bottler T1+: deposit raw blarf directly into the Bottler hopper buffer
	table_slop += slop_amt
	table_value += maxf(16.0 * slop_amt, val_amt * 2.4)
	_baler_jiggle = 0.75
	return {"packed": false, "fed_machine": true}


func take_ready_box_from_table() -> Dictionary:
	if packing_boxes_ready.is_empty():
		return {}
	return packing_boxes_ready.pop_front()


func load_box_onto_truck(box_dict: Dictionary) -> bool:
	if truck_state != TruckState.AT_DOCK:
		return false
	if (truck_bales.size() + _flying_bales.size()) >= truck_capacity():
		return false
	truck_bales.append({
		"value": float(box_dict.get("value", 35.0)),
		"helper": bool(box_dict.get("helper", false)),
		"kind": str(box_dict.get("kind", "box")),
		"sealed": bool(box_dict.get("sealed", false)),
	})
	_truck_bounce = 1.0
	_idle_dispatch_timer = 0.0
	_on_bale_loaded_for_contract()
	Sfx.play("place", -8.0, 0.12)
	return true


func has_trough_to_bottler_conveyor() -> bool:
	for cv: Dictionary in Game.get_field_conveyors():
		var f_st: String = str(cv.get("from_station", ""))
		var t_st: String = str(cv.get("to_station", ""))
		if f_st == "trough" and t_st in ["bottler", "packing_table", "hopper"]:
			return true
	return false


func has_bottler_outbound_conveyor() -> bool:
	for cv: Dictionary in Game.get_field_conveyors():
		var f_st: String = str(cv.get("from_station", ""))
		var t_st: String = str(cv.get("to_station", ""))
		if f_st in ["bottler", "packing_table"] and t_st in ["dock", "truck", "sealer", "bale_hopper"]:
			return true
	return false


func _advance_pipeline(delta: float) -> void:
	var cap_h: float = hopper_capacity()
	var cap_dock: int = dock_capacity()
	var cap_truck: int = truck_capacity()
	var b_pos: Vector2 = _baler_pos()
	var t_home: Vector2 = _truck_home()
	var power_eff: float = Game.mill_power_efficiency()
	var bottler_lv: int = Game.yard_machine_level("bottler")
	var dock_lv: int = Game.yard_machine_level("dock")
	var hopper_lv: int = Game.yard_machine_level("hopper")
	var scrubber_lv: int = Game.yard_machine_level("scrubber")
	var fermenter_lv: int = Game.yard_machine_level("fermenter")
	var baler_lv: int = Game.yard_machine_level("baler")
	var sealer_lv: int = Game.yard_machine_level("sealer")
	var gen_lv: int = Game.yard_machine_level("gen")

	# Bio-Gas Turbine fuel burn (Fermenter Still replenishes fuel below!)
	if gen_lv > 0 and Game.biogas_fuel > 0.0:
		Game.biogas_fuel = maxf(0.0, Game.biogas_fuel - delta * 1.15 * float(gen_lv))

	# 1. Troughs -> Hopper or Direct Conveyor (Manual Minute 0-2 keeps blarf in Troughs until Hopper or Trough-Conveyor exists!)
	var has_hopper: bool = hopper_lv > 0 and Game.is_building_placed("hopper")
	var has_tr_conv: bool = has_trough_to_bottler_conveyor()
	var pipe_rate: float = Game.stat("trough_drain") * (station_power_mult("hopper") if has_hopper else power_eff)
	var any_pumping: bool = false
	hopper_bottlenecked = has_hopper and (hopper_slop >= cap_h - 0.02)
	if has_hopper or has_tr_conv:
		for trough: Trough in troughs:
			if not is_instance_valid(trough) or trough.ghost or trough.slop <= 0.0001:
				if is_instance_valid(trough):
					trough.pipe_blocked = false
				continue
			if has_hopper:
				var room_in_hopper: float = maxf(0.0, cap_h - hopper_slop)
				if room_in_hopper <= 0.001:
					trough.pipe_blocked = true
					hopper_bottlenecked = true
					continue
				trough.pipe_blocked = false
				var moved: float = minf(trough.slop, minf(pipe_rate * delta, room_in_hopper))
				if moved > 0.0:
					var frac: float = moved / trough.slop
					var val_moved: float = trough.stored_value * frac
					var prev_flow: float = _pipe_flow
					trough.slop = maxf(0.0, trough.slop - moved)
					trough.stored_value = maxf(0.0, trough.stored_value - val_moved)
					if trough.slop <= 0.001:
						trough.slop = 0.0
						trough.stored_value = 0.0
					hopper_slop += moved
					hopper_value += val_moved
					if trough.last_from_helper:
						hopper_from_helper = true
					any_pumping = true
					if floori((prev_flow + delta * 0.28) * 3.0) > floori(prev_flow * 3.0):
						_hopper_jiggle = maxf(_hopper_jiggle, 0.42)
			elif has_tr_conv and table_slop < 6.0:
				var moved_c: float = minf(trough.slop, delta * 0.35 * power_eff)
				if moved_c > 0.0:
					var frac_c: float = moved_c / trough.slop
					var val_c: float = trough.stored_value * frac_c
					trough.slop = maxf(0.0, trough.slop - moved_c)
					trough.stored_value = maxf(0.0, trough.stored_value - val_c)
					table_slop += moved_c
					table_value += val_c
					if trough.last_from_helper:
						table_from_helper = true
					any_pumping = true
	if any_pumping:
		_pipe_flow = fposmod(_pipe_flow + delta * 0.28, 1.0)

	# 1.5. Wet/Dry Separation (Cud Scrubber splits raw blarf into Liquid Extract + Solid Fiber!)
	if has_hopper and scrubber_lv > 0 and Game.is_building_placed("scrubber") and hopper_slop > 0.01:
		var split_rate: float = (0.35 + 0.15 * float(scrubber_lv)) * power_eff
		var sep_amt: float = minf(hopper_slop, split_rate * delta)
		if sep_amt > 0.0001 and (liquid_slop + solid_slop) < 12.0:
			var frac_s: float = sep_amt / maxf(0.0001, hopper_slop)
			var val_s: float = hopper_value * frac_s
			hopper_slop = maxf(0.0, hopper_slop - sep_amt)
			hopper_value = maxf(0.0, hopper_value - val_s)
			var purity_mult: float = 1.0 + 0.30 * float(scrubber_lv)
			# 55% Liquid Extract -> Fermenter Still -> Bottler; 45% Solid Fiber -> Shredder & Baler
			liquid_slop += sep_amt * 0.55
			liquid_value += val_s * 0.58 * purity_mult
			liquid_from_helper = liquid_from_helper or hopper_from_helper
			solid_slop += sep_amt * 0.45
			solid_value += val_s * 0.46 * purity_mult
			solid_from_helper = solid_from_helper or hopper_from_helper

	# Liquid Stream (Fermenter Still -> Bottler -> Sealer -> Dock/Truck)
	if fermenter_lv > 0 and Game.is_building_placed("fermenter") and liquid_slop > 0.005:
		# Aging generates Bio-Gas for the Bio-Gas Turbine Generator!
		var brew_rate: float = minf(liquid_slop, (0.28 + 0.12 * float(fermenter_lv)) * delta * power_eff)
		Game.biogas_fuel = clampf(Game.biogas_fuel + brew_rate * 16.0 * float(fermenter_lv), 0.0, 100.0)
	if bottler_lv > 0 and Game.is_building_placed("bottler"):
		var auto_out: bool = (dock_lv > 0 and Game.is_building_placed("dock")) or has_bottler_outbound_conveyor()
		var can_stage_box: bool = auto_out or (packing_boxes_ready.size() < 6)
		var bottle_source_amt: float = 0.0
		var bottle_source_val: float = 0.0
		var bottle_helper: bool = false
		if can_stage_box:
			if liquid_slop >= 0.02:
				var take_liq: float = minf(liquid_slop, (0.36 + 0.22 * float(bottler_lv)) * delta * power_eff)
				var lf: float = take_liq / maxf(0.0001, liquid_slop)
				bottle_source_amt = take_liq
				bottle_source_val = liquid_value * lf
				liquid_slop = maxf(0.0, liquid_slop - take_liq)
				liquid_value = maxf(0.0, liquid_value - bottle_source_val)
				if fermenter_lv > 0 and Game.is_building_placed("fermenter"):
					bottle_source_val *= (1.0 + 0.45 * float(fermenter_lv))
				bottle_helper = liquid_from_helper
			elif table_slop >= 0.02:
				var take_tab: float = minf(table_slop, (0.34 + 0.20 * float(bottler_lv)) * delta * power_eff)
				var tf: float = take_tab / maxf(0.0001, table_slop)
				bottle_source_amt = take_tab
				bottle_source_val = table_value * tf
				table_slop = maxf(0.0, table_slop - take_tab)
				table_value = maxf(0.0, table_value - bottle_source_val)
				bottle_helper = table_from_helper
			elif scrubber_lv == 0 and has_hopper and hopper_slop >= 0.02:
				# Pre-Scrubber early automation: Hopper feeds Bottler directly
				var take_hp: float = minf(hopper_slop, (0.30 + 0.16 * float(bottler_lv)) * delta * power_eff)
				var hf: float = take_hp / maxf(0.0001, hopper_slop)
				bottle_source_amt = take_hp
				bottle_source_val = hopper_value * hf
				hopper_slop = maxf(0.0, hopper_slop - take_hp)
				hopper_value = maxf(0.0, hopper_value - bottle_source_val)
				bottle_helper = hopper_from_helper
		if bottle_source_amt > 0.0001:
			bottler_progress += bottle_source_amt * 1.15
			var bottle_mult: float = (1.0 + 0.25 * float(bottler_lv)) * (1.0 + 0.60 * float(sealer_lv) if sealer_lv > 0 and Game.is_building_placed("sealer") else 1.0)
			if bottler_progress >= 1.0:
				bottler_progress -= 1.0
				var box_out: Dictionary = {
					"value": maxf(18.0, (bottle_source_val * 2.4 + 12.0) * bottle_mult),
					"helper": bottle_helper,
					"kind": "bottle",
					"sealed": sealer_lv > 0 and Game.is_building_placed("sealer"),
				}
				if auto_out:
					if (dock_bales.size() + _sliding_bales.size()) < cap_dock:
						dock_bales.append(box_out)
					elif held_bales.size() < bale_hopper_capacity():
						held_bales.append(box_out)
					elif truck_state == TruckState.AT_DOCK and (truck_bales.size() + _flying_bales.size()) < cap_truck:
						var slot_idx_btl: int = truck_bales.size() + _flying_bales.size()
						_flying_bales.append({
							"t": 0.0,
							"from": _bottler_pos(),
							"to": _truck_slot_pos(slot_idx_btl, 0.0),
							"value": box_out["value"],
							"helper": box_out["helper"],
							"kind": "bottle",
							"sealed": box_out["sealed"],
							"from_conveyor": true,
						})
				else:
					packing_boxes_ready.append(box_out)

	# Solid Stream (Scrubber -> Shredder & Baler -> Holding Hopper -> Sealer -> Dock)
	if solid_slop > 0.02 and baler_lv > 0 and Game.is_building_placed("baler"):
		var take_sol: float = minf(solid_slop, (0.35 + 0.18 * float(baler_lv)) * delta * power_eff)
		var sf: float = take_sol / maxf(0.0001, solid_slop)
		var sval: float = solid_value * sf
		solid_slop = maxf(0.0, solid_slop - take_sol)
		solid_value = maxf(0.0, solid_value - sval)
		baler_progress += take_sol * 0.72
		baler_value += sval
		baler_from_helper = baler_from_helper or solid_from_helper

	# 2. Hopper -> Cleated Conveyor Belt -> Baler / Truck (discrete cud lumps riding across the belt!)
	var total_dock_reserved: int = dock_bales.size() + _sliding_bales.size()
	var cap_hold: int = bale_hopper_capacity()
	var can_buffer_hold: bool = held_bales.size() < cap_hold
	var truck_conv: Dictionary = get_active_truck_conveyor_state()
	var has_truck_conv: bool = not truck_conv.is_empty()
	var truck_can_accept: bool = (truck_state == TruckState.AT_DOCK) and ((truck_bales.size() + _flying_bales.size()) < cap_truck)
	baler_bottlenecked = (total_dock_reserved >= cap_dock) and not can_buffer_hold and not (has_truck_conv and truck_can_accept)
	var belt_ratio: float = clampf(hopper_conveyance() / 0.14, 0.85, 2.35) * (1.25 if is_station_grid_boosted("hopper") else 1.0)
	var belt_travel_speed: float = 0.22 * belt_ratio
	var max_lumps_on_belt: int = 3 + mini(belt_level(), 4)
	var in_flight_slop: float = 0.0
	for bl: Dictionary in _belt_lumps:
		in_flight_slop += float(bl["slop"])

	var has_belt_from_hopper: bool = has_conveyor_out_of_hopper()
	var reaches_baler: bool = is_hopper_connected_to_baler()
	if has_belt_from_hopper and not baler_bottlenecked:
		_belt_phase = fposmod(_belt_phase + delta * belt_travel_speed * 1.45, 1.0)
	if not baler_bottlenecked and has_belt_from_hopper:
		if hopper_slop > 0.02 and _belt_lumps.size() < max_lumps_on_belt and (baler_progress + in_flight_slop * 0.48) < 1.25:
			_belt_spawn_timer += delta * belt_ratio
			if _belt_spawn_timer >= 0.95:
				_belt_spawn_timer = 0.0
				var lump_slop: float = minf(hopper_slop, 0.48 + 0.06 * float(belt_level()))
				var frac: float = lump_slop / maxf(0.0001, hopper_slop)
				var lump_val: float = hopper_value * frac
				hopper_slop = maxf(0.0, hopper_slop - lump_slop)
				hopper_value = maxf(0.0, hopper_value - lump_val)
				if hopper_slop <= 0.001:
					hopper_slop = 0.0
					hopper_value = 0.0
				_belt_lumps.append({
					"t": 0.0,
					"slop": lump_slop,
					"value": lump_val,
					"helper": hopper_from_helper,
				})
				_hopper_jiggle = maxf(_hopper_jiggle, 0.38)

		# Advance discrete cud lumps along the conveyor belt:
		# If the belt connects to the Baler or Truck, feed downstream; otherwise the lump falls off the open end!
		var li: int = _belt_lumps.size() - 1
		while li >= 0:
			var lump: Dictionary = _belt_lumps[li]
			lump["t"] = float(lump["t"]) + delta * belt_travel_speed
			if float(lump["t"]) >= 1.0:
				var direct_to_truck: bool = has_truck_conv and str(truck_conv.get("from_station", "")) in ["trough", "hopper"]
				if direct_to_truck and truck_can_accept:
					var slot_idx_d: int = truck_bales.size() + _flying_bales.size()
					_flying_bales.append({
						"t": 0.0,
						"from": truck_conv.get("to_2d", _truck_bed_pos()),
						"to": _truck_slot_pos(slot_idx_d, 0.0),
						"value": maxf(1.0, float(lump["value"]) * connected_value_mult()),
						"helper": bool(lump["helper"]),
						"from_conveyor": true,
					})
					_idle_dispatch_timer = 0.0
					truck_can_accept = (truck_state == TruckState.AT_DOCK) and ((truck_bales.size() + _flying_bales.size()) < cap_truck)
				elif direct_to_truck and not truck_can_accept and held_bales.size() < cap_hold:
					held_bales.append({
						"value": maxf(1.0, float(lump["value"]) * connected_value_mult()),
						"helper": bool(lump["helper"]),
					})
				elif reaches_baler:
					baler_progress += float(lump["slop"]) * 0.65
					baler_value += float(lump["value"])
					baler_from_helper = baler_from_helper or bool(lump["helper"])
					_baler_jiggle = maxf(_baler_jiggle, 0.48)
				_belt_lumps.remove_at(li)
			li -= 1
	elif not has_belt_from_hopper:
		_belt_lumps.clear()

	# 3. Heavy Steam Baler compresses cud -> ejects physical bale down the corner roller chute (or directly onto a Truck conveyor!)
	var press_ratio: float = clampf(baler_speed() / 0.18, 0.85, 2.35) * (1.25 if is_station_grid_boosted("baler") else 1.0)
	if baler_progress > 0.01 and not baler_bottlenecked:
		_flywheel_angle = fposmod(_flywheel_angle + delta * 2.1 * press_ratio, TAU)
		_ram_extend = clampf(baler_progress * 0.85 + 0.15 * (0.5 + 0.5 * sin(_flywheel_angle * 2.0)), 0.0, 1.0)
		baler_progress = minf(1.0, baler_progress + delta * 0.15 * press_ratio)
		if baler_progress >= 0.999:
			var bale_val_out: float = maxf(1.0, baler_value * connected_value_mult())
			var bale_hlp_out: bool = baler_from_helper
			if has_truck_conv and truck_can_accept and str(truck_conv.get("from_station", "")) == "baler":
				var slot_idx_b: int = truck_bales.size() + _flying_bales.size()
				_flying_bales.append({
					"t": 0.0,
					"from": truck_conv.get("to_2d", _truck_bed_pos()),
					"to": _truck_slot_pos(slot_idx_b, 0.0),
					"value": bale_val_out,
					"helper": bale_hlp_out,
					"from_conveyor": true,
				})
				_idle_dispatch_timer = 0.0
				baler_progress = 0.0
				baler_value = 0.0
				baler_from_helper = false
				_baler_jiggle = 1.0
				Sfx.play("thud", -14.0, 0.14)
			elif total_dock_reserved < cap_dock and (truck_state == TruckState.AT_DOCK or held_bales.size() >= cap_hold):
				_sliding_bales.append({
					"t": 0.0,
					"value": bale_val_out,
					"helper": bale_hlp_out,
				})
				baler_progress = 0.0
				baler_value = 0.0
				baler_from_helper = false
				_baler_jiggle = 1.0
				_spawn_steam(b_pos + Vector2(0.0, -82.0), Vector2(randf_range(-16.0, 16.0), -42.0), 9.0)
				_spawn_steam(b_pos + Vector2(14.0, -80.0), Vector2(randf_range(6.0, 24.0), -34.0), 7.0)
				Sfx.play("thud", -14.0, 0.14)
			elif held_bales.size() < cap_hold:
				held_bales.append({
					"value": bale_val_out,
					"helper": bale_hlp_out,
				})
				baler_progress = 0.0
				baler_value = 0.0
				baler_from_helper = false
				_baler_jiggle = 1.0
				_spawn_steam(b_pos + Vector2(0.0, -82.0), Vector2(randf_range(-16.0, 16.0), -42.0), 9.0)
				Sfx.play("place", -15.0, 0.10)
			elif total_dock_reserved < cap_dock:
				_sliding_bales.append({
					"t": 0.0,
					"value": bale_val_out,
					"helper": bale_hlp_out,
				})
				baler_progress = 0.0
				baler_value = 0.0
				baler_from_helper = false
				_baler_jiggle = 1.0
				_spawn_steam(b_pos + Vector2(0.0, -82.0), Vector2(randf_range(-16.0, 16.0), -42.0), 9.0)
				_spawn_steam(b_pos + Vector2(14.0, -80.0), Vector2(randf_range(6.0, 24.0), -34.0), 7.0)
				Sfx.play("thud", -14.0, 0.14)
	else:
		_ram_extend = move_toward(_ram_extend, clampf(baler_progress * 0.75, 0.0, 1.0), delta * 2.2)

	# Advance bales rolling down the corner roller chute onto the Right-Perimeter Loading Dock
	var slide_spd: float = 0.75 if has_truck_conv else 0.48
	var i: int = _sliding_bales.size() - 1
	while i >= 0:
		var sb: Dictionary = _sliding_bales[i]
		sb["t"] = float(sb["t"]) + delta * slide_spd
		if float(sb["t"]) >= 1.0:
			dock_bales.append({"value": sb["value"], "helper": sb["helper"]})
			_sliding_bales.remove_at(i)
		i -= 1

	# Auto-feed packaged bales from the Dispatch Bale Holding Hopper back onto the Dock whenever space opens!
	while not held_bales.is_empty() and (dock_bales.size() + _sliding_bales.size()) < cap_dock:
		var hb: Dictionary = held_bales.pop_front()
		dock_bales.append({"value": hb["value"], "helper": hb["helper"]})

	# 4. Loading Dock / Conveyor -> Flatbed Truck -> Off-Screen Market Trip & Payout
	if truck_state == TruckState.AT_DOCK:
		var reserved_on_truck: int = truck_bales.size() + _flying_bales.size()
		var load_interval: float = 0.42 if has_truck_conv else 0.85
		if not dock_bales.is_empty() and reserved_on_truck < cap_truck:
			_load_timer += delta
			if _load_timer >= load_interval:
				_load_timer = 0.0
				var bale: Dictionary = dock_bales.pop_front()
				var slot_idx: int = truck_bales.size() + _flying_bales.size()
				var start_2d: Vector2 = truck_conv.get("to_2d", _truck_bed_pos()) if has_truck_conv else _dock_slot_pos(0)
				_flying_bales.append({
					"t": 0.0,
					"from": start_2d,
					"to": _truck_slot_pos(slot_idx, 0.0),
					"value": bale["value"],
					"helper": bale["helper"],
					"from_conveyor": has_truck_conv,
				})
				_idle_dispatch_timer = 0.0
		else:
			_load_timer = 0.0

		var fb_idx: int = _flying_bales.size() - 1
		while fb_idx >= 0:
			var fb: Dictionary = _flying_bales[fb_idx]
			fb["t"] = float(fb["t"]) + delta * 0.95
			if float(fb["t"]) >= 1.0:
				truck_bales.append({"value": fb["value"], "helper": fb["helper"]})
				_flying_bales.remove_at(fb_idx)
				_truck_bounce = 1.0
				_spawn_steam(t_home + Vector2(-64.0, 4.0), Vector2(-28.0, -14.0), 6.5)
				Sfx.play("place", -15.0, 0.12)
				_on_bale_loaded_for_contract()
			fb_idx -= 1

		var pipeline_incoming: bool = (
			hopper_slop > 0.05
			or not _belt_lumps.is_empty()
			or baler_progress > 0.02
			or not _sliding_bales.is_empty()
			or not dock_bales.is_empty()
			or not held_bales.is_empty()
		)
		if not truck_bales.is_empty() and _flying_bales.is_empty():
			var truck_full: bool = truck_bales.size() >= cap_truck
			if not pipeline_incoming:
				_idle_dispatch_timer += delta
			else:
				_idle_dispatch_timer = 0.0
			if truck_full or _idle_dispatch_timer >= DOCK_WAIT_SECONDS:
				truck_state = TruckState.DRIVING_OUT
				_has_supply_crate = truck_full
				_idle_dispatch_timer = 0.0
				_spawn_steam(t_home + Vector2(-64.0, 4.0), Vector2(-42.0, -18.0), 8.5)
		else:
			_idle_dispatch_timer = 0.0

	elif truck_state == TruckState.DRIVING_OUT:
		var spd: float = 82.0 * (1.0 + (truck_speed() - 1.0) * 0.45)
		truck_offset_x += spd * delta
		_exhaust_timer += delta
		if _exhaust_timer >= 0.10:
			_exhaust_timer = 0.0
			_spawn_steam(t_home + Vector2(truck_offset_x - 64.0, 4.0), Vector2(-34.0, randf_range(-18.0, -6.0)), randf_range(5.5, 9.0))
		if truck_offset_x >= TRIP_DISTANCE:
			truck_offset_x = TRIP_DISTANCE
			truck_state = TruckState.AT_MARKET
			_market_timer = 0.0

	elif truck_state == TruckState.AT_MARKET:
		_market_timer += delta * truck_speed()
		if _market_timer >= MARKET_WAIT_SECONDS:
			_market_timer = 0.0
			var payout: float = 0.0
			var by_helper: bool = false
			for b: Dictionary in truck_bales:
				payout += float(b["value"])
				var k_str: String = str(b.get("kind", "bale"))
				if k_str == "box":
					total_boxes_shipped += 1
				elif k_str == "bottle":
					total_bottles_shipped += 1
				else:
					total_bales_shipped += 1
				if bool(b["helper"]):
					by_helper = true
			truck_bales.clear()
			if payout > 0.0:
				Game.total_truck_loads += 1
				Game.total_truck_revenue += payout
				if Game.yard_machine_level("bottler") == 0:
					Game.manual_deliveries_done += 1
				if Game.total_truck_loads == 1:
					Game.add_tech_points(3.0, "First Delivery")
				elif Game.total_truck_loads % 3 == 0:
					Game.add_tech_points(1.0, "Shipment Milestone")
				sale_completed.emit(payout, global_position + _board_pos() + Vector2(0.0, -38.0), by_helper)
			truck_state = TruckState.RETURNING

	elif truck_state == TruckState.RETURNING:
		var move_mult: float = 1.0 + (truck_speed() - 1.0) * 0.35
		var spd: float = 64.0 * move_mult
		if truck_offset_x < 45.0:
			spd = 14.5 * move_mult
		elif truck_offset_x < 165.0:
			spd = 22.0 * move_mult
		truck_offset_x = maxf(0.0, truck_offset_x - spd * delta)
		if truck_offset_x <= 0.001:
			truck_offset_x = 0.0
			truck_state = TruckState.AT_DOCK
			_truck_bounce = 0.75
			if _has_supply_crate:
				_has_supply_crate = false
				_flying_crates.append({
					"t": 0.0,
					"from": t_home + Vector2(-36.0, -28.0),
					"to": b_pos + Vector2(0.0, -52.0),
				})

	var fc_idx: int = _flying_crates.size() - 1
	while fc_idx >= 0:
		var fc: Dictionary = _flying_crates[fc_idx]
		fc["t"] = float(fc["t"]) + delta * 1.65
		if float(fc["t"]) >= 1.0:
			_flying_crates.remove_at(fc_idx)
			overdrive_timer = 6.0
			_baler_jiggle = 1.0
			_spawn_steam(b_pos + Vector2(0.0, -62.0), Vector2(-22.0, -34.0), 8.5)
			_spawn_steam(b_pos + Vector2(0.0, -62.0), Vector2(22.0, -34.0), 8.5)
			Sfx.play("unlock", -10.0, 0.08)
		fc_idx -= 1


func truck_eta_seconds() -> float:
	var spd_out: float = 82.0 * (1.0 + (truck_speed() - 1.0) * 0.45)
	var move_mult: float = 1.0 + (truck_speed() - 1.0) * 0.35
	var ret_time: float = (TRIP_DISTANCE - 165.0) / maxf(1.0, 64.0 * move_mult) + (120.0 / maxf(1.0, 22.0 * move_mult)) + (45.0 / maxf(1.0, 14.5 * move_mult))
	if truck_state == TruckState.DRIVING_OUT:
		return maxf(0.0, (TRIP_DISTANCE - truck_offset_x) / maxf(1.0, spd_out)) + MARKET_WAIT_SECONDS / maxf(0.5, truck_speed()) + ret_time
	if truck_state == TruckState.AT_MARKET:
		return maxf(0.0, (MARKET_WAIT_SECONDS - _market_timer) / maxf(0.5, truck_speed())) + ret_time
	if truck_state == TruckState.RETURNING:
		var rem: float = 0.0
		if truck_offset_x >= 165.0:
			rem += (truck_offset_x - 165.0) / maxf(1.0, 64.0 * move_mult) + (120.0 / maxf(1.0, 22.0 * move_mult)) + (45.0 / maxf(1.0, 14.5 * move_mult))
		elif truck_offset_x >= 45.0:
			rem += (truck_offset_x - 45.0) / maxf(1.0, 22.0 * move_mult) + (45.0 / maxf(1.0, 14.5 * move_mult))
		else:
			rem += truck_offset_x / maxf(1.0, 14.5 * move_mult)
		return maxf(0.0, rem)
	return 0.0


func _spawn_steam(pos: Vector2, vel: Vector2, radius: float) -> void:
	_steam_puffs.append({
		"pos": pos,
		"vel": vel,
		"life": 0.0,
		"max_life": 0.65,
		"r": radius,
	})


func _update_particles(delta: float) -> void:
	var i: int = _steam_puffs.size() - 1
	while i >= 0:
		var p: Dictionary = _steam_puffs[i]
		p["life"] = float(p["life"]) + delta
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
		if float(p["life"]) >= float(p["max_life"]):
			_steam_puffs.remove_at(i)
		i -= 1


func _dock_slot_pos(idx: int) -> Vector2:
	var d_pos: Vector2 = _dock_pos()
	var col: int = idx % 3
	var row: int = idx / 3
	return d_pos + Vector2(-42.0 + float(col) * 42.0, -6.0 - float(row) * 20.0)


func _truck_slot_pos(idx: int, body_sink: float) -> Vector2:
	var t_home: Vector2 = _truck_home()
	var col: int = idx % 2
	var row: int = idx / 2
	return t_home + Vector2(truck_offset_x - 46.0 + float(col) * 34.0, -20.0 + body_sink - float(row) * 19.0)


func _draw() -> void:
	if field == null:
		return
	_draw_mill_yard()
	_draw_conveyor_belt()
	if Game.is_building_placed("waterwheel"):
		_draw_waterwheel_2d()
	if Game.is_building_placed("scrubber"):
		_draw_yard_processor_2d("scrubber", _scrubber_pos(), "", Color(0.28, 0.62, 0.64))
	if Game.is_building_placed("fermenter"):
		_draw_yard_processor_2d("fermenter", _fermenter_pos(), "", COPPER)
	if Game.is_building_placed("sealer"):
		_draw_yard_processor_2d("sealer", _sealer_pos(), "", TRUCK_RED)
	if Game.is_building_placed("bale_hopper"):
		_draw_yard_processor_2d("bale_hopper", _bale_hopper_pos(), "", Color(0.28, 0.44, 0.58))
	if Game.is_building_placed("hopper"):
		_draw_hopper()
	if Game.is_building_placed("baler"):
		_draw_baler()
	if Game.is_building_placed("dock"):
		_draw_loading_dock()
	_draw_placed_contraptions_2d()
	_draw_truck()
	_draw_station_ports_2d()
	_draw_route_or_departure_gauge()
	_draw_pipeline_and_contract_banner_2d()
	_draw_in_flight_bales()
	_draw_steam()


func _draw_mill_yard() -> void:
	var h_pos: Vector2 = _hopper_pos()
	var b_pos: Vector2 = _baler_pos()
	var d_pos: Vector2 = _dock_pos()
	var t_home: Vector2 = _truck_home()
	var b_board: Vector2 = _board_pos()
	var h_lv: int = hopper_level()
	var b_lv: int = baler_level()
	var d_lv: int = dock_level()

	# 1. Hand-laid cobblestone & flagstone foundations under each placed machine
	var h_grow: float = float(mini(h_lv, 5)) * 15.0
	var b_grow: float = float(mini(b_lv, 5)) * 15.0
	var d_grow: float = float(mini(d_lv, 5)) * 16.0
	if Game.is_building_placed("hopper"):
		_draw_stone_foundation(Rect2(h_pos + Vector2(-86.0 - h_grow, -26.0 - h_grow * 0.35), Vector2(172.0 + h_grow * 2.0, 92.0 + h_grow * 0.85)))
	if Game.is_building_placed("baler"):
		_draw_stone_foundation(Rect2(b_pos + Vector2(-92.0 - b_grow, -26.0 - b_grow * 0.35), Vector2(184.0 + b_grow * 2.0, 92.0 + b_grow * 0.85)))
	if Game.is_building_placed("dock"):
		_draw_stone_foundation(Rect2(d_pos + Vector2(-102.0 - d_grow, -42.0 - d_grow * 0.35), Vector2(204.0 + d_grow * 2.0, 98.0 + d_grow * 0.8)))
	_draw_stone_foundation(Rect2(b_board + Vector2(-96.0, -32.0), Vector2(192.0, 70.0)))

	# 2. Gravel & Cobble Truck Loading Apron + Outbound Country Highway
	var road_y: float = t_home.y + 4.0
	var road_start_x: float = t_home.x - 94.0 - float(mini(truck_level(), 5)) * 10.0
	var road_end_x: float = t_home.x + TRIP_DISTANCE + 90.0
	draw_line(Vector2(road_start_x, road_y), Vector2(road_end_x, road_y), Color(0.18, 0.28, 0.16, 0.38), 58.0, true)
	draw_line(Vector2(road_start_x, road_y), Vector2(road_end_x, road_y), GRAVEL_BORDER, 46.0, true)
	draw_line(Vector2(road_start_x, road_y), Vector2(road_end_x, road_y), GRAVEL_FILL, 38.0, true)
	for k in 7:
		var sx: float = road_start_x + 12.0 + float(k) * 24.0
		draw_line(Vector2(sx, road_y - 17.0), Vector2(sx, road_y + 17.0), Color(WOOD_DARK, 0.32), 4.0)
	for r_off: float in [-10.0, 10.0]:
		draw_line(Vector2(road_start_x + 8.0, road_y + r_off), Vector2(road_end_x, road_y + r_off), Color(WOOD_DARK, 0.46), 4.2, true)


func _draw_waterwheel_2d() -> void:
	var c: Vector2 = _waterwheel_pos()
	var ww_lv: int = Game.waterwheel_level
	_draw_stone_foundation(Rect2(c + Vector2(-78.0, -38.0), Vector2(156.0, 84.0)))
	# Waterfall pool & stream channel
	draw_circle(c + Vector2(-18.0, 6.0), 36.0, Color(0.24, 0.62, 0.82, 0.85))
	draw_circle(c + Vector2(-18.0, 6.0), 26.0, Color(0.56, 0.86, 0.96, 0.75))
	# Rotating timber waterwheel(s) -> Twin wheels, aqueduct & Tesla dynamo at higher tiers!
	var wheel_centers: Array = [c + Vector2(12.0, -6.0)]
	if ww_lv >= 3:
		wheel_centers = [c + Vector2(-10.0, -6.0), c + Vector2(28.0, -6.0)]
	if ww_lv >= 4:
		draw_rect(Rect2(c + Vector2(-46.0, -48.0), Vector2(92.0, 12.0)), INK)
		draw_rect(Rect2(c + Vector2(-43.0, -45.0), Vector2(86.0, 6.0)), COPPER)
	for wi in wheel_centers.size():
		var wheel_c: Vector2 = wheel_centers[wi] as Vector2
		var dir_w: float = 1.0 if wi == 0 else -1.0
		draw_circle(wheel_c, 30.0, INK)
		draw_circle(wheel_c, 26.0, STEEL_DARK if ww_lv >= 2 else WOOD_DARK)
		draw_circle(wheel_c, 20.0, BRASS if ww_lv >= 4 else WOOD_LIGHT)
		for k in 6:
			var ang: float = _time * (1.8 + float(ww_lv) * 0.35) * dir_w + float(k) * PI / 3.0
			var d := Vector2.from_angle(ang) * 24.0
			draw_line(wheel_c - d, wheel_c + d, INK, 3.2)
		draw_circle(wheel_c, 7.5, GOLD_GLOW if ww_lv >= 5 else BRASS)
	if ww_lv >= 5:
		for tx: float in [-28.0, 38.0]:
			draw_line(c + Vector2(tx, -28.0), c + Vector2(tx, -58.0), INK, 6.0)
			draw_line(c + Vector2(tx, -28.0), c + Vector2(tx, -58.0), COPPER, 3.2)
			draw_circle(c + Vector2(tx, -60.0), 6.0 + sin(_time * 8.0) * 1.5, Color(0.36, 0.96, 1.0))
		draw_line(c + Vector2(-28.0, -60.0), c + Vector2(38.0, -60.0 + sin(_time * 19.0) * 4.0), Color(0.55, 0.98, 1.0), 2.5)
	var main_wc: Vector2 = wheel_centers[0] as Vector2
	for sp_i in 4:
		var sp_u: float = fposmod(_time * 1.4 + float(sp_i) * 0.25, 1.0)
		var sp_p := main_wc + Vector2(-18.0 - sp_u * 14.0, 14.0 + sp_u * 12.0 - sin(sp_u * PI) * 8.0)
		draw_circle(sp_p, 3.2 * (1.0 - sp_u * 0.5), Color(0.88, 0.97, 1.0, (1.0 - sp_u) * 0.85))
	_draw_cnc_mast_2d(c + Vector2(46.0, -26.0), "waterwheel")
	var eff: float = clampf(Game.mill_power_efficiency(), 0.0, 1.0)
	_draw_plaque(c + Vector2(0.0, 48.0), "WATERWHEEL Lv.%d (%d%% PWR)" % [ww_lv, int(roundf(eff * 100.0))], eff, eff < 0.95, "waterwheel")


func _draw_cnc_mast_2d(base_anchor: Vector2, st_id: String) -> void:
	var cnc: Dictionary = get_station_cnc_status(st_id)
	var state: String = str(cnc.get("state", "green"))
	var boosted: bool = get_station_boost_mult(st_id) > 1.0
	var pole_top: Vector2 = base_anchor + Vector2(0.0, -10.0)
	draw_line(base_anchor, pole_top, INK, 5.0)
	draw_line(base_anchor, pole_top, STEEL, 2.6)
	draw_circle(base_anchor, 4.0, INK)
	draw_circle(base_anchor, 2.6, BRASS)
	var stack_h: float = 24.0
	var stack_w: float = 11.0
	var box_r := Rect2(pole_top + Vector2(-stack_w * 0.5, -stack_h), Vector2(stack_w, stack_h))
	draw_rect(box_r.grow(1.4), INK)
	draw_rect(box_r, STEEL_DARK)
	var lens_ys: Array[float] = [-stack_h + 4.5, -stack_h * 0.5, -4.5]
	var states: Array[String] = ["red", "yellow", "green"]
	var lit_cols: Array[Color] = [Color(1.0, 0.22, 0.18), Color(1.0, 0.84, 0.18), Color(0.24, 0.96, 0.44)]
	var dim_cols: Array[Color] = [Color(0.32, 0.12, 0.12), Color(0.32, 0.26, 0.10), Color(0.12, 0.26, 0.16)]
	for li in 3:
		var lp: Vector2 = pole_top + Vector2(0.0, lens_ys[li])
		var active: bool = (state == states[li])
		if active:
			var pulse: float = 0.28 + 0.18 * sin(_time * (9.5 if state == "red" else (6.0 if state == "yellow" else (11.0 if boosted else 3.5))))
			draw_circle(lp, 9.0, Color(lit_cols[li], pulse))
		draw_circle(lp, 3.3, lit_cols[li] if active else dim_cols[li])
	if boosted:
		draw_circle(pole_top + Vector2(0.0, -stack_h - 4.0), 4.0, GOLD_GLOW)


func _draw_yard_processor_2d(st_id: String, c: Vector2, _title_txt: String, accent_col: Color) -> void:
	_draw_stone_foundation(Rect2(c + Vector2(-64.0, -28.0), Vector2(128.0, 68.0)))
	var wired: bool = is_station_wired(st_id)
	var working: bool = wired and has_pipeline_product_flowing()
	var st_lv: int = maxi(1, Game.yard_machine_level(st_id))
	var lv_scale: float = 1.0 + minf(float(st_lv - 1), 4.0) * 0.08
	var pulse: float = sin(_time * 6.5) * 0.036 if working else sin(_time * 2.6 + c.x * 0.01) * 0.014
	draw_set_transform(c, 0.0, Vector2((1.0 + pulse) * lv_scale, (1.0 - pulse) * lv_scale))
	var body_r := Rect2(Vector2(-42.0, -36.0), Vector2(84.0, 52.0))
	draw_style_box(_rounded(accent_col if wired else accent_col.darkened(0.28), 12, INK, 3), body_r)
	# Bonkers 2D Upgrade Stack (Lv.2+ copper exhaust, Lv.3+ flywheel, Lv.4+ Tesla spire, Lv.5+ plasma orbs)
	if st_lv >= 2:
		draw_rect(Rect2(Vector2(-30.0, -52.0), Vector2(12.0, 18.0)), INK)
		draw_rect(Rect2(Vector2(-28.0, -50.0), Vector2(8.0, 14.0)), COPPER)
		var smk_u: float = fposmod(_time * 0.85, 1.0)
		draw_circle(Vector2(-24.0, -56.0 - smk_u * 18.0), 4.5 + smk_u * 4.0, Color(0.95, 0.95, 0.98, (1.0 - smk_u) * 0.55))
	if st_lv >= 3:
		draw_circle(Vector2(44.0, -8.0), 13.0, INK)
		draw_circle(Vector2(44.0, -8.0), 10.0, BRASS)
		var fw_d := Vector2.from_angle(_time * 4.5) * 8.0
		draw_line(Vector2(44.0, -8.0) - fw_d, Vector2(44.0, -8.0) + fw_d, INK, 2.2)
	if st_lv >= 4:
		draw_line(Vector2(0.0, -36.0), Vector2(0.0, -64.0), INK, 6.0)
		draw_line(Vector2(0.0, -36.0), Vector2(0.0, -64.0), COPPER, 3.0)
		draw_circle(Vector2(0.0, -66.0), 6.5 + sin(_time * 9.0) * 1.4, Color(0.36, 0.96, 1.0))
	if st_lv >= 5:
		for oi in 2:
			var oa: float = _time * 3.8 + float(oi) * PI
			var op := Vector2(cos(oa) * 24.0, -62.0 + sin(oa) * 6.0)
			draw_circle(op, 5.0, INK)
			draw_circle(op, 3.5, GOLD_GLOW)
	var spd_mult: float = 1.0 if working else 0.45
	if st_id == "scrubber":
		# Counter-rotating bristle brushes + spray droplets
		for bx: float in [-14.0, 14.0]:
			draw_circle(Vector2(bx, -10.0), 12.0, INK)
			draw_circle(Vector2(bx, -10.0), 9.0, Color(0.42, 0.86, 0.84))
			var b_ang: float = _time * 4.5 * spd_mult * (-1.0 if bx > 0.0 else 1.0)
			for sp in 3:
				var d := Vector2.from_angle(b_ang + float(sp) * PI / 3.0) * 7.5
				draw_line(Vector2(bx, -10.0) - d, Vector2(bx, -10.0) + d, INK, 2.0)
		var drop_y: float = -22.0 + fposmod(_time * 22.0 * spd_mult, 14.0)
		draw_circle(Vector2(0.0, drop_y), 2.8, Color(0.76, 0.96, 1.0))
	elif st_id == "fermenter":
		# Swirling copper spice brew + stirring paddle
		draw_circle(Vector2(0.0, -10.0), 17.0, INK)
		draw_circle(Vector2(0.0, -10.0), 13.5, Color(0.86, 0.66, 0.24))
		var fang: float = _time * 3.2 * spd_mult
		var pad_v := Vector2.from_angle(fang) * 10.0
		draw_line(Vector2(0.0, -10.0) - pad_v, Vector2(0.0, -10.0) + pad_v, INK, 3.0)
		draw_circle(Vector2(-4.0, -14.0), 3.0 + sin(_time * 5.0) * 1.0, Color(0.98, 0.88, 0.46))
	elif st_id == "sealer":
		# Conveyor bed + moving brown parcel + descending crimson wax stamp
		draw_rect(Rect2(Vector2(-32.0, -6.0), Vector2(64.0, 8.0)), STEEL_DARK)
		var pu: float = fposmod(_time * 0.72 * spd_mult, 1.0)
		var px: float = lerpf(-20.0, 20.0, clampf((pu - 0.1) * 1.15, 0.0, 1.0))
		draw_rect(Rect2(Vector2(px - 9.0, -16.0), Vector2(18.0, 10.0)), WOOD_LIGHT if pu > 0.35 else CUD)
		draw_rect(Rect2(Vector2(px - 9.0, -16.0), Vector2(18.0, 10.0)), INK, false, 2.0)
		var stamp_y: float = -28.0 + (sin(clampf((pu - 0.55) / 0.22, 0.0, 1.0) * PI) * 10.0 if (pu > 0.55 and pu < 0.77) else 0.0)
		draw_rect(Rect2(Vector2(-6.0, stamp_y), Vector2(12.0, 7.0)), BRASS)
		if pu > 0.66:
			draw_circle(Vector2(px, -11.0), 3.2, TRUCK_RED)
	elif st_id == "bale_hopper":
		# Stacked mini bales inside glass slot + moving lift bar
		draw_rect(Rect2(Vector2(-18.0, -28.0), Vector2(36.0, 34.0)), Color(0.18, 0.26, 0.34))
		var shown: int = mini(3, maxi(1 if not held_bales.is_empty() else 0, int(ceil(float(held_bales.size()) / maxf(1.0, float(bale_hopper_capacity())) * 3.0))))
		for bi in shown:
			draw_rect(Rect2(Vector2(-11.0, -4.0 - float(bi) * 9.0), Vector2(22.0, 7.0)), BRASS)
			draw_rect(Rect2(Vector2(-11.0, -4.0 - float(bi) * 9.0), Vector2(22.0, 7.0)), INK, false, 1.6)
		var fork_y: float = -4.0 - (0.5 + 0.5 * sin(_time * 2.4)) * 18.0
		draw_line(Vector2(-24.0, fork_y), Vector2(-13.0, fork_y), BRASS, 3.0)
	else:
		draw_circle(Vector2(0.0, -10.0), 16.0, INK)
		draw_circle(Vector2(0.0, -10.0), 12.5, BRASS if wired else STEEL)
		var ang: float = _time * (4.2 if working else (1.4 if wired else 0.0))
		draw_line(Vector2(0.0, -10.0) - Vector2.from_angle(ang) * 10.0, Vector2(0.0, -10.0) + Vector2.from_angle(ang) * 10.0, INK, 2.4)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# Industrial 3-light CNC signal mast (Red / Yellow / Green)
	_draw_cnc_mast_2d(c + Vector2(30.0, -34.0), st_id)


func _draw_placed_contraptions_2d() -> void:
	var tramps: Array = Game.get_field_contraptions("trampoline")
	for ti in tramps.size():
		var p3: Vector3 = tramps[ti]
		var p2: Vector2 = Vector2(p3.x * 16.0, p3.z * 16.0)
		draw_circle(p2 + Vector2(2.0, 4.0), 26.0, Color(0.06, 0.11, 0.04, 0.25))
		draw_circle(p2, 26.0, INK)
		draw_circle(p2, 22.0, STEEL_LIGHT)
		draw_circle(p2, 16.5, Color(0.22, 0.36, 0.68))
		draw_circle(p2, 7.0, Color(0.95, 0.82, 0.28))
	var posts: Array = Game.get_field_contraptions("scratch_post")
	for si in posts.size():
		var sp3: Vector3 = posts[si]
		var sp2: Vector2 = Vector2(sp3.x * 16.0, sp3.z * 16.0)
		draw_circle(sp2 + Vector2(2.0, 4.0), 22.0, Color(0.06, 0.11, 0.04, 0.25))
		draw_circle(sp2, 22.0, INK)
		draw_circle(sp2, 18.0, WOOD)
		draw_circle(sp2, 13.0, Color(0.92, 0.74, 0.26))
		draw_circle(sp2, 5.5, WOOD_DARK)


func _draw_stone_foundation(rect: Rect2) -> void:
	# Organic overlapping cobble & earth pad instead of a rigid rectangle
	var ctr: Vector2 = rect.get_center()
	var rx: float = rect.size.x * 0.46
	var ry: float = rect.size.y * 0.46
	var pad_pts := PackedVector2Array()
	for i in 16:
		var ang: float = float(i) * TAU / 16.0
		var wob: float = 1.0 + 0.09 * sin(ang * 3.0 + ctr.x * 0.05) + 0.06 * cos(ang * 5.0)
		pad_pts.append(ctr + Vector2(cos(ang) * rx * wob, sin(ang) * ry * wob))
	draw_colored_polygon(pad_pts, Color(0.28, 0.44, 0.22, 0.28))
	for s_i in 9:
		var ang_s: float = float(s_i) * TAU / 9.0 + ctr.x * 0.01
		var rad_f: float = 0.55 if s_i > 0 else 0.0
		var sp: Vector2 = ctr + Vector2(cos(ang_s) * rx * rad_f, sin(ang_s) * ry * rad_f)
		var sr: float = minf(rx, ry) * (0.58 if s_i == 0 else 0.36 + float(s_i % 3) * 0.06)
		draw_circle(sp + Vector2(2.0, 3.0), sr, Color(0.08, 0.13, 0.06, 0.20))
		draw_circle(sp, sr, INK)
		draw_circle(sp, sr - 2.2, Color(0.76, 0.70, 0.58) if s_i % 2 == 0 else Color(0.84, 0.78, 0.66))


func _draw_suction_pipes() -> void:
	if troughs.is_empty():
		return
	var h_pos: Vector2 = _hopper_pos()
	var manifold := h_pos + Vector2(-64.0, 52.0)
	var pipe_inset: float = 90.0
	var a: Vector2 = _area()
	var rect := Rect2(Vector2(-pipe_inset, -pipe_inset), a + Vector2(pipe_inset * 2.0, pipe_inset * 2.0))
	var tl := rect.position
	var tr := Vector2(rect.end.x, rect.position.y)
	var bl := Vector2(rect.position.x, rect.end.y)
	var tl_barn := Vector2(-248.0, -220.0)

	for trough: Trough in troughs:
		if not is_instance_valid(trough) or trough.ghost:
			continue
		var start: Vector2 = trough.global_position - global_position
		var pts := PackedVector2Array([start])
		var n: Vector2 = trough.normal
		if n == Vector2.LEFT:
			pts.append(Vector2(tl_barn.x, start.y))
			pts.append(tl_barn)
			pts.append(Vector2(140.0, tl_barn.y))
			pts.append(Vector2(140.0, tl.y))
		elif n == Vector2.DOWN:
			pts.append(Vector2(start.x, bl.y))
			pts.append(Vector2(tl_barn.x, bl.y))
			pts.append(tl_barn)
			pts.append(Vector2(140.0, tl_barn.y))
			pts.append(Vector2(140.0, tl.y))
		elif n == Vector2.RIGHT:
			pts.append(Vector2(tr.x, start.y))
			pts.append(tr)
		elif n == Vector2.UP:
			pts.append(Vector2(start.x, tl.y))
		pts.append(Vector2(manifold.x, tl.y))
		pts.append(manifold)

		var active: bool = trough.slop > 0.01 and not trough.pipe_blocked
		var blocked: bool = trough.pipe_blocked and trough.slop > 0.01
		_draw_pipe_run(pts, active, blocked)


func _draw_hopper_spout() -> void:
	var h_pos: Vector2 = _hopper_pos()
	var h_scale: float = 1.0 + minf(float(hopper_level()), 5.0) * 0.065
	var manifold := h_pos + Vector2(-64.0, 52.0)
	var top_y: float = -104.0 * h_scale
	var spout_pts := PackedVector2Array([
		manifold,
		h_pos + Vector2(-64.0, top_y),
		h_pos + Vector2(-14.0, top_y),
		h_pos + Vector2(-14.0, top_y + 14.0),
	])
	var any_active: bool = false
	var any_blocked: bool = false
	for trough: Trough in troughs:
		if is_instance_valid(trough) and not trough.ghost and trough.slop > 0.01:
			if trough.pipe_blocked:
				any_blocked = true
			else:
				any_active = true
	_draw_pipe_run(spout_pts, any_active, any_blocked)

	var noz := h_pos + Vector2(-14.0, top_y + 14.0)
	draw_rect(Rect2(noz + Vector2(-9.0, -4.0), Vector2(18.0, 8.0)), INK)
	draw_rect(Rect2(noz + Vector2(-7.0, -2.5), Vector2(14.0, 5.0)), BRASS)
	if any_active:
		var drop_y: float = fposmod(_pipe_flow * 2.0, 1.0)
		var dp: Vector2 = noz + Vector2(0.0, 5.0 + drop_y * 12.0)
		draw_circle(dp, 6.2, INK)
		draw_circle(dp, 4.6, CUD_LIGHT)


func _draw_pipe_run(pts: PackedVector2Array, active: bool, blocked: bool) -> void:
	if pts.size() < 2:
		return
	var p_lv: int = pipe_level()
	var w_bonus: float = minf(float(p_lv), 4.0) * 1.4
	var shadow_pts := PackedVector2Array()
	for p: Vector2 in pts:
		shadow_pts.append(p + Vector2(4.0, 9.0))
		var post := Rect2(p + Vector2(-5.0, 2.0), Vector2(10.0, 11.0))
		draw_rect(post, WOOD_DARK)
		draw_rect(post, INK, false, 1.6)
	draw_polyline(shadow_pts, Color(0.06, 0.11, 0.04, 0.22), 15.0 + w_bonus, true)

	# Lv.2+: Secondary parallel copper return/booster pipeline alongside the main manifold!
	if p_lv >= 2:
		var aux_pts := PackedVector2Array()
		for p: Vector2 in pts:
			aux_pts.append(p + Vector2(7.0, -7.0))
		draw_polyline(aux_pts, INK, 9.5, true)
		draw_polyline(aux_pts, COPPER_DARK, 6.4, true)
		draw_polyline(aux_pts, COPPER, 4.2, true)

	var core_col: Color = Color(0.80, 0.42, 0.34) if blocked else (COPPER if p_lv >= 3 else STEEL)
	draw_polyline(pts, INK, 15.5 + w_bonus, true)
	draw_polyline(pts, STEEL_DARK, 11.0 + w_bonus, true)
	draw_polyline(pts, core_col, 8.4 + w_bonus * 0.8, true)
	draw_polyline(pts, STEEL_LIGHT, 3.0, true)
	for idx in pts.size():
		var p: Vector2 = pts[idx]
		draw_circle(p, 7.8 + w_bonus * 0.35, INK)
		draw_circle(p, 5.8 + w_bonus * 0.3, BRASS if (active or p_lv >= 1) else STEEL_LIGHT)
		draw_circle(p + Vector2(-1.4, -1.4), 2.0, CREAM)
		# Lv.1+: Rotary brass booster gauge dial on elbow joints
		if p_lv >= 1 and idx > 0 and idx < pts.size() - 1:
			var g_pos := p + Vector2(0.0, -10.5)
			draw_circle(g_pos, 5.5, INK)
			draw_circle(g_pos, 4.0, CREAM)
			var ang: float = _time * (4.0 if active else 0.3) + float(idx)
			draw_line(g_pos, g_pos + Vector2.from_angle(ang) * 3.0, INK, 1.4)
	if active:
		for i in range(pts.size() - 1):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var seg_len: float = a.distance_to(b)
			if seg_len < 16.0:
				continue
			var blobs: int = maxi(1, int(seg_len / 130.0))
			for k in blobs:
				var u: float = fposmod(_pipe_flow + float(k) / float(blobs), 1.0)
				var pos: Vector2 = a.lerp(b, u)
				draw_circle(pos + Vector2(1.5, 2.5), 7.8, Color(0.06, 0.11, 0.04, 0.22))
				draw_circle(pos, 8.2, INK)
				draw_circle(pos, 6.4, CUD_DARK)
				draw_circle(pos + Vector2(-0.6, -0.8), 5.2, CUD)
				draw_circle(pos + Vector2(-1.8, -1.8), 2.6, CUD_LIGHT)


func _draw_conveyor_belt() -> void:
	var c_lv: int = belt_level()
	var w_scale: float = 1.0 + minf(float(c_lv), 5.0) * 0.12
	var flow_states: Array = compute_conveyor_flow_states()
	for st: Dictionary in flow_states:
		var p1: Vector2 = st["from_2d"]
		var p2: Vector2 = st["to_2d"]
		var delta_p: Vector2 = p2 - p1
		var dir: Vector2 = delta_p.normalized() if delta_p.length() > 1.0 else Vector2.RIGHT
		var n := Vector2(-dir.y, dir.x)
		var fed: bool = bool(st.get("fed_from_hopper", false))

		draw_line(p1 + Vector2(5.0, 20.0), p2 + Vector2(5.0, 20.0), Color(0.06, 0.11, 0.04, 0.24), 24.0 * w_scale, true)
		draw_line(p1 + Vector2(0.0, 8.0), p2 + Vector2(0.0, 8.0), INK, 24.0 * w_scale, true)
		draw_line(p1 + Vector2(0.0, 8.0), p2 + Vector2(0.0, 8.0), WOOD_DARK, 18.5 * w_scale, true)
		draw_line(p1 + Vector2(0.0, 4.5), p2 + Vector2(0.0, 4.5), WOOD, 16.5 * w_scale, true)
		draw_line(p1, p2, INK, 18.5 * w_scale, true)
		draw_line(p1, p2, SLATE_DARK, 13.0 * w_scale, true)

		for rpos: Vector2 in [p1, p2]:
			var r_rad: float = 10.2 + minf(float(c_lv), 4.0) * 1.0
			draw_circle(rpos + Vector2(0.0, 4.0), r_rad, INK)
			draw_circle(rpos, r_rad, INK)
			draw_circle(rpos, r_rad - 2.4, STEEL_LIGHT)
			draw_circle(rpos, r_rad * 0.45, BRASS)

		var cleats: int = maxi(4, int(delta_p.length() / 22.0))
		var prod_flowing: bool = fed and has_pipeline_product_flowing()
		var prod_stage: String = str(st.get("product_stage", "hopper"))
		for k in cleats:
			var ct: float = fposmod(float(k) / float(cleats) + (_belt_phase if prod_flowing else 0.0), 1.0)
			var pt: Vector2 = p1.lerp(p2, ct)
			draw_line(pt - n * (6.2 * w_scale), pt + n * (6.2 * w_scale), BRASS if c_lv >= 2 else STEEL_LIGHT, 2.6)

		# Directional flow chevrons (>) along the belt so flow direction is unmistakable on the Field Map
		var chev_count: int = maxi(2, int(delta_p.length() / 56.0))
		var chev_col: Color = GOLD_GLOW if fed else Color(STEEL_LIGHT, 0.55)
		for ck in chev_count:
			var cht: float = fposmod((float(ck) + 0.5) / float(chev_count) + (_belt_phase * 0.5 if prod_flowing else 0.0), 1.0)
			if cht < 0.14 or cht > 0.86:
				continue
			var chp: Vector2 = p1.lerp(p2, cht)
			var tip: Vector2 = chp + dir * 4.5
			var wing1: Vector2 = chp - dir * 3.5 + n * 4.2
			var wing2: Vector2 = chp - dir * 3.5 - n * 4.2
			draw_line(wing1, tip, chev_col, 2.2, true)
			draw_line(wing2, tip, chev_col, 2.2, true)

		# Warning beacon at the open end of any fed belt that has no downstream target (spilling onto ground!)
		var has_dest: bool = bool(st.get("has_output_target", true))
		if fed and not has_dest:
			var warn_pulse: float = 0.65 + 0.35 * absf(sin(_time * 8.0))
			draw_circle(p2, 16.0, Color(WARNING, 0.36 * warn_pulse))
			draw_circle(p2, 9.5, INK)
			draw_circle(p2, 7.2, WARNING)
			draw_string(UiStyle.BOLD_FONT, p2 + Vector2(-3.0, 4.5), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, CREAM)

		if prod_flowing:
			for lump: Dictionary in _belt_lumps:
				var lt: float = clampf(float(lump["t"]), 0.0, 1.0)
				var edge_scale: float = clampf(minf(lt * 7.2, (1.0 - lt) * 7.2), 0.28, 1.0)
				var pt: Vector2 = p1.lerp(p2, lt)
				var bob: float = absf(sin(lt * PI * 5.0)) * 2.4
				var lp: Vector2 = pt + n * -7.5 + Vector2(0.0, -bob)
				draw_set_transform(lp, 0.0, Vector2(edge_scale, edge_scale))
				var z := Vector2.ZERO
				draw_circle(z + Vector2(1.5, 3.0), 8.8, Color(0.06, 0.11, 0.04, 0.24))
				if prod_stage == "raw":
					# Raw wet lumpy green blarf blob with curds
					draw_circle(z, 9.4, INK)
					draw_circle(z, 7.6, Color(0.32, 0.58, 0.16))
					draw_circle(z + Vector2(-1.2, -1.0), 5.8, Color(0.56, 0.88, 0.24))
					draw_circle(z + Vector2(2.4, 1.5), 3.6, Color(0.76, 0.96, 0.40))
					draw_circle(z + Vector2(-2.2, -2.2), 2.4, Color(0.92, 1.0, 0.72))
				elif prod_stage == "scrubber":
					# Washed sparkling aqua-mint disc with white soap suds
					draw_circle(z, 9.6, INK)
					draw_circle(z, 7.8, Color(0.24, 0.68, 0.56))
					draw_circle(z + Vector2(-0.8, -0.8), 6.2, Color(0.42, 0.88, 0.74))
					draw_circle(z + Vector2(-2.5, -2.2), 2.8, Color(0.94, 0.99, 1.0))
					draw_circle(z + Vector2(2.6, -1.2), 2.2, Color(0.90, 0.98, 0.98))
				elif prod_stage == "fermenter":
					# Spiced golden-amber clover wheel with magenta clover blossom dots
					draw_circle(z, 9.6, INK)
					draw_circle(z, 7.8, Color(0.68, 0.44, 0.18))
					draw_circle(z + Vector2(-0.6, -0.8), 6.2, Color(0.90, 0.68, 0.28))
					draw_circle(z + Vector2(-2.0, -1.6), 2.5, Color(0.88, 0.36, 0.64))
					draw_circle(z + Vector2(2.2, 1.4), 2.2, Color(0.96, 0.84, 0.42))
				elif prod_stage == "baler":
					# Compressed golden-sage rectangular bale with twin gold twine bands
					var bale_r := Rect2(z - Vector2(9.5, 7.0), Vector2(19.0, 14.0))
					draw_rect(bale_r.grow(2.0), INK)
					draw_rect(bale_r, Color(0.76, 0.78, 0.36))
					draw_rect(Rect2(bale_r.position, Vector2(bale_r.size.x, 5.0)), Color(0.88, 0.88, 0.48))
					draw_line(bale_r.position + Vector2(5.5, 0.0), bale_r.position + Vector2(5.5, bale_r.size.y), Color(0.92, 0.74, 0.26), 2.2)
					draw_line(bale_r.position + Vector2(13.5, 0.0), bale_r.position + Vector2(13.5, bale_r.size.y), Color(0.92, 0.74, 0.26), 2.2)
				elif prod_stage == "moonshine":
					# Glowing emerald-gold Caprine Shine Mason Jar crate from Grandpa's Hayloft Still
					var jar_r := Rect2(z - Vector2(9.5, 7.5), Vector2(19.0, 15.0))
					draw_rect(jar_r.grow(2.0), INK)
					draw_rect(jar_r, WOOD)
					for jx: float in [-4.5, 4.5]:
						draw_circle(z + Vector2(jx, 0.0), 4.2, INK)
						draw_circle(z + Vector2(jx, 0.0), 3.0, Color(0.42, 0.96, 0.48))
						draw_circle(z + Vector2(jx, -1.0), 1.4, GOLD_GLOW)
				elif prod_stage == "sealer":
					# Crisp parchment-wrapped luxury market parcel with cedar ends & crimson wax seal
					var pkg_r := Rect2(z - Vector2(10.0, 7.5), Vector2(20.0, 15.0))
					draw_rect(pkg_r.grow(2.0), INK)
					draw_rect(pkg_r, CREAM)
					draw_rect(Rect2(pkg_r.position, Vector2(3.5, pkg_r.size.y)), WOOD)
					draw_rect(Rect2(Vector2(pkg_r.end.x - 3.5, pkg_r.position.y), Vector2(3.5, pkg_r.size.y)), WOOD)
					draw_line(Vector2(z.x, pkg_r.position.y), Vector2(z.x, pkg_r.end.y), BRASS, 2.0)
					draw_circle(z, 3.6, Color(0.82, 0.20, 0.18))
				else:
					# Stage 2 ("hopper"): Extruded olive-sage pressed cud filter-cake loaf with 3 ridges
					var cake_r := Rect2(z - Vector2(8.5, 6.2), Vector2(17.0, 12.4))
					draw_rect(cake_r.grow(1.8), INK)
					draw_rect(cake_r, CUD)
					for rx_off: float in [-4.0, 0.0, 4.0]:
						draw_line(Vector2(z.x + rx_off, cake_r.position.y + 1.5), Vector2(z.x + rx_off, cake_r.end.y - 1.5), CUD_DARK, 2.0)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for pl_st: Dictionary in get_power_line_states():
		var p_a: Vector2 = pl_st["from_2d"]
		var p_b: Vector2 = pl_st["to_2d"]
		var energized: bool = bool(pl_st.get("energized", false))
		var mid_p: Vector2 = (p_a + p_b) * 0.5 + Vector2(0.0, 14.0)
		draw_line(p_a, mid_p, INK, 6.0, true)
		draw_line(mid_p, p_b, INK, 6.0, true)
		var wire_col: Color = Color(0.32, 0.94, 1.0) if energized else Color(0.68, 0.44, 0.24)
		draw_line(p_a, mid_p, wire_col, 3.0, true)
		draw_line(mid_p, p_b, wire_col, 3.0, true)
		for ep: Vector2 in [p_a, p_b]:
			draw_circle(ep, 6.5, INK)
			draw_circle(ep, 4.2, Color(0.98, 0.86, 0.30) if energized else Color(0.55, 0.38, 0.22))


## Draws Input (Teal IN) and Output (Gold OUT) port nodes on placed stations so players can drag conveyors between them on the Field Map.
func _draw_station_ports_2d() -> void:
	var in_col := Color(0.24, 0.82, 0.76)
	var out_col := Color(0.96, 0.78, 0.24)
	for tr: Trough in troughs:
		if is_instance_valid(tr) and not tr.ghost:
			var tr_lp: Vector2 = tr.global_position - global_position
			var out_p: Vector2 = tr_lp + Vector2(34.0, -4.0)
			_draw_port_node_2d(out_p, out_col, true)
	for st_id: String in ["hopper", "scrubber", "fermenter", "baler", "bottler", "packing_table", "sealer", "bale_hopper", "gen", "moonshine", "dock", "truck"]:
		if st_id != "truck" and st_id != "moonshine" and not Game.is_building_placed(st_id):
			continue
		var in_p: Vector2 = get_station_port_pos(st_id, false)
		_draw_port_node_2d(in_p, in_col, false)
		if st_id != "truck":
			var out_p2: Vector2 = get_station_port_pos(st_id, true)
			_draw_port_node_2d(out_p2, out_col, true)


func _draw_port_node_2d(p: Vector2, fill_col: Color, is_output: bool) -> void:
	draw_circle(p, 9.5, INK)
	draw_circle(p, 7.2, fill_col)
	draw_circle(p + Vector2(-1.5, -1.5), 2.2, CREAM)
	# Small directional arrow inside the port node (> for OUT, + for IN)
	if is_output:
		draw_line(p + Vector2(-2.2, -3.0), p + Vector2(2.6, 0.0), INK, 2.0, true)
		draw_line(p + Vector2(-2.2, 3.0), p + Vector2(2.6, 0.0), INK, 2.0, true)
	else:
		draw_line(p + Vector2(-2.8, 0.0), p + Vector2(2.8, 0.0), INK, 1.8, true)
		draw_line(p + Vector2(0.0, -2.8), p + Vector2(0.0, 2.8), INK, 1.8, true)


## Draws the live Pipeline Value/Speed Multiplier & Active Town Market Rush Contract banner at the top of the mill yard on the 2D iPad Map.
func _draw_pipeline_and_contract_banner_2d() -> void:
	var a: Vector2 = _area()
	var summary: Dictionary = get_connected_pipeline_summary()
	var val_m: float = float(summary.get("value_mult", 1.0))
	var spd_m: float = float(summary.get("speed_mult", 1.0)) * layout_efficiency_mult()
	var chain_str: String = str(summary.get("chain_text", "Trough > Hopper > Baler > Dock > Truck"))
	var banner_r := Rect2(Vector2(a.x * 0.24, -228.0), Vector2(540.0, 36.0))
	var bg_col: Color = Color(0.14, 0.20, 0.16, 0.92).lerp(GOLD_GLOW, _contract_banner_flash * 0.55)
	draw_style_box(_rounded(bg_col, 9, BRASS, 2), banner_r)
	var pipe_txt: String = "FLOW: %.2fx Val | %.2fx Spd  (%s)" % [val_m, spd_m, chain_str]
	draw_string(UiStyle.BOLD_FONT, banner_r.position + Vector2(12.0, 15.0), pipe_txt, HORIZONTAL_ALIGNMENT_LEFT, 516.0, 11, CREAM)
	if not active_contract.is_empty():
		var c_title: String = str(active_contract.get("title", "Market Rush"))
		var c_deliv: int = int(active_contract.get("delivered", 0))
		var c_targ: int = maxi(1, int(active_contract.get("target", 3)))
		var c_bonus: int = int(roundf(float(active_contract.get("bonus", 50.0))))
		var contract_txt: String = "CONTRACT: %s [%d/%d Truck Loads] -> Bonus +$%d" % [c_title, c_deliv, c_targ, c_bonus]
		draw_string(UiStyle.BOLD_FONT, banner_r.position + Vector2(12.0, 30.0), contract_txt, HORIZONTAL_ALIGNMENT_LEFT, 516.0, 11, GOLD_GLOW)


func _draw_roller_chute() -> void:
	var b_pos: Vector2 = _baler_pos()
	var d_pos: Vector2 = _dock_pos()
	var c1: Vector2 = b_pos + Vector2(48.0, -6.0)
	var corner: Vector2 = Vector2(d_pos.x, c1.y)
	var c2: Vector2 = d_pos + Vector2(0.0, -38.0)
	var chute_pts := PackedVector2Array([c1, corner, c2])
	var shadow_pts := PackedVector2Array([c1 + Vector2(5.0, 14.0), corner + Vector2(5.0, 14.0), c2 + Vector2(5.0, 14.0)])
	var side_pts := PackedVector2Array([c1 + Vector2(0.0, 6.0), corner + Vector2(0.0, 6.0), c2 + Vector2(0.0, 6.0)])

	draw_polyline(shadow_pts, Color(0.06, 0.11, 0.04, 0.24), 30.0, true)

	for t_pos: Vector2 in [c1.lerp(corner, 0.5), corner, corner.lerp(c2, 0.55)]:
		var leg := Rect2(t_pos + Vector2(-7.5, 4.0), Vector2(15.0, 20.0))
		draw_rect(leg, WOOD_DARK)
		draw_rect(Rect2(leg.position + Vector2(2.0, 2.0), Vector2(5.0, leg.size.y - 4.0)), WOOD)
		draw_rect(leg, INK, false, 2.0)

	draw_polyline(side_pts, INK, 30.0, true)
	draw_polyline(side_pts, WOOD_DARK, 25.0, true)
	draw_polyline(chute_pts, INK, 30.0, true)
	draw_polyline(chute_pts, WOOD, 25.0, true)
	draw_polyline(chute_pts, STEEL_DARK, 19.0, true)

	var h_rollers: int = 8
	for r in h_rollers:
		var rx: float = lerpf(c1.x + 8.0, corner.x - 8.0, float(r) / float(h_rollers - 1))
		draw_line(Vector2(rx, c1.y - 8.5), Vector2(rx, c1.y + 8.5), INK, 4.8)
		draw_line(Vector2(rx, c1.y - 8.0), Vector2(rx, c1.y + 8.0), STEEL_LIGHT, 2.6)
	var v_rollers: int = 7
	for r in v_rollers:
		var ry: float = lerpf(corner.y + 8.0, c2.y - 6.0, float(r) / float(v_rollers - 1))
		draw_line(Vector2(corner.x - 8.5, ry), Vector2(corner.x + 8.5, ry), INK, 4.8)
		draw_line(Vector2(corner.x - 8.0, ry), Vector2(corner.x + 8.0, ry), STEEL_LIGHT, 2.6)
	draw_circle(corner, 10.5, INK)
	draw_circle(corner, 8.0, BRASS)
	draw_circle(corner + Vector2(-2.0, -2.0), 3.0, CREAM)


func _draw_hopper() -> void:
	var c: Vector2 = _hopper_pos()
	var h_lv: int = hopper_level()
	var h_scale: float = 1.0 + minf(float(h_lv), 5.0) * 0.068
	var cap: float = maxf(1.0, hopper_capacity())
	var fill: float = clampf(hopper_slop / cap, 0.0, 1.0)
	var chug: float = sin(_time * 5.0) * 0.022 if (hopper_slop > 0.02 and not baler_bottlenecked) else 0.0
	var jiggle: float = sin(_hopper_jiggle * PI * 3.0) * _hopper_jiggle * 0.055 + chug

	draw_set_transform(c, 0.0, Vector2((1.0 + jiggle) * h_scale, (1.0 - jiggle) * h_scale))

	# Lv.1+: Left Auxiliary Cedar Reserve Barrel strapped with brass hoops!
	if h_lv >= 1:
		var vat_r := Rect2(Vector2(-86.0, -48.0), Vector2(34.0, 68.0))
		draw_line(Vector2(-52.0, -18.0), Vector2(-36.0, -18.0), INK, 8.0)
		draw_line(Vector2(-52.0, -18.0), Vector2(-36.0, -18.0), BRASS, 4.5)
		draw_style_box(_bed_style, vat_r)
		for hy: float in [-34.0, -14.0, 6.0]:
			draw_line(Vector2(vat_r.position.x + 2.0, hy), Vector2(vat_r.end.x - 2.0, hy), BRASS, 3.0)
		draw_circle(Vector2(-69.0, -48.0), 14.0, INK)
		draw_circle(Vector2(-69.0, -48.0), 11.5, WOOD_LIGHT)

	# Lv.2+: Right Riveted Copper Settling Tank with sight-glass!
	if h_lv >= 2:
		var tank_r := Rect2(Vector2(52.0, -52.0), Vector2(34.0, 72.0))
		draw_line(Vector2(36.0, -22.0), Vector2(52.0, -22.0), INK, 8.0)
		draw_line(Vector2(36.0, -22.0), Vector2(52.0, -22.0), COPPER, 4.5)
		var cop_box: StyleBoxFlat = _rounded(COPPER, 10, INK, 2)
		draw_style_box(cop_box, tank_r)
		draw_circle(Vector2(69.0, -20.0), 7.5, INK)
		draw_circle(Vector2(69.0, -20.0), 5.5, CUD if fill > 0.1 else SLATE_DARK)
	# Lv.3+: Glowing Green Plasma Dome & Spinning Brass Agitator on top!
	if h_lv >= 3:
		draw_circle(Vector2(-16.0, -96.0), 14.0, INK)
		draw_circle(Vector2(-16.0, -96.0), 10.5, Color(0.46, 0.94, 0.34))
		var ag_d := Vector2.from_angle(_time * 5.2) * 12.0
		draw_line(Vector2(-16.0, -96.0) - ag_d, Vector2(-16.0, -96.0) + ag_d, GOLD_GLOW, 2.5)

	# Rising Brass Float-Rod & Terracotta Indicator Ball on top of the Hopper vat
	var rod_lift: float = fill * 18.0
	var rod_top := Vector2(14.0, -102.0 - rod_lift)
	draw_line(Vector2(14.0, -82.0), rod_top, INK, 5.0, true)
	draw_line(Vector2(14.0, -82.0), rod_top, BRASS, 2.8, true)
	draw_circle(rod_top, 6.8, INK)
	draw_circle(rod_top, 5.0, WARNING if hopper_bottlenecked else TRUCK_LIGHT)
	draw_circle(rod_top + Vector2(-1.5, -1.5), 1.8, CREAM)

	# Crisp Vector 3D Silo Hopper (hopper.svg) - larger base footprint that grows with upgrades
	var hw: float = 166.0
	var hh: float = hw * (float(HOPPER_TEX.get_height()) / float(HOPPER_TEX.get_width()))
	draw_texture_rect(HOPPER_TEX, Rect2(Vector2(-hw * 0.5, 46.0 - hh), Vector2(hw, hh)), false)

	# Lv.3+: Cozy Shingled Ghibli Cupola Hat-Roof & Spinning Brass Wind-Turbine atop the Silo Hopper!
	if h_lv >= 3:
		var roof_poly := PackedVector2Array([
			Vector2(-56.0, -86.0),
			Vector2(0.0, -124.0),
			Vector2(56.0, -86.0),
		])
		draw_colored_polygon(roof_poly, SLATE)
		var roof_out := roof_poly.duplicate()
		roof_out.append(roof_poly[0])
		draw_polyline(roof_out, INK, 2.8, true)
		var vane_c := Vector2(0.0, -132.0)
		draw_circle(vane_c, 8.0, INK)
		draw_circle(vane_c, 6.0, BRASS)
		var v_ang: float = _time * 3.0
		draw_line(vane_c - Vector2.from_angle(v_ang) * 9.0, vane_c + Vector2.from_angle(v_ang) * 9.0, INK, 2.2)

	# Round Brass Porthole Sight-Glass indicator aligned with hopper.svg's center porthole
	var port_c := Vector2(0.0, -36.0)
	if fill > 0.01:
		draw_circle(port_c, 8.0, WARNING if hopper_bottlenecked else CUD_DARK.lerp(CUD, 0.35 + 0.65 * fill))
		draw_circle(port_c + Vector2(-2.2, -2.0 + sin(_time * 4.0) * 1.2), 3.4, CUD_LIGHT if not hopper_bottlenecked else Color(1.0, 0.65, 0.45))

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_cnc_mast_2d(c + Vector2(46.0, -78.0 * h_scale), "hopper")
	var p_off: float = 52.0 + float(mini(h_lv, 5)) * 5.0
	_draw_plaque(c + Vector2(0.0, p_off), "HOPPER Lv.%d (%d/%d)" % [h_lv + 1, int(roundf(hopper_slop)), int(roundf(cap))], fill, hopper_bottlenecked, "hopper")


func _draw_baler() -> void:
	var c: Vector2 = _baler_pos()
	var b_lv: int = baler_level()
	var b_scale: float = 1.0 + minf(float(b_lv), 5.0) * 0.068
	var fill: float = clampf(baler_progress, 0.0, 1.0)
	var chug: float = sin(_time * 6.0) * 0.028 if (fill > 0.01 and not baler_bottlenecked) else 0.0
	var jiggle: float = sin(_baler_jiggle * PI * 3.0) * _baler_jiggle * 0.065 + chug

	draw_set_transform(c, 0.0, Vector2((1.0 + jiggle) * b_scale, (1.0 - jiggle) * b_scale))

	if overdrive_timer > 0.0:
		draw_circle(Vector2(0.0, -32.0), 70.0, Color(GOLD_GLOW, 0.28 + 0.14 * sin(_time * 10.0)))

	# Lv.1+: Left External Copper Potbelly Steam Boiler with glowing amber firebox!
	if b_lv >= 1:
		var boil_r := Rect2(Vector2(-94.0, -54.0), Vector2(38.0, 76.0))
		draw_line(Vector2(-56.0, -28.0), Vector2(-38.0, -28.0), INK, 8.5)
		draw_line(Vector2(-56.0, -28.0), Vector2(-38.0, -28.0), BRASS, 4.8)
		var boil_box: StyleBoxFlat = _rounded(COPPER, 14, INK, 2)
		draw_style_box(boil_box, boil_r)
		# Glowing coal firebox grate at the base of the side boiler
		var grate := Rect2(Vector2(-85.0, -2.0), Vector2(20.0, 12.0))
		draw_rect(grate, INK)
		draw_rect(grate.grow(-2.0), Color(0.95, 0.55, 0.22, 0.75 + 0.25 * sin(_time * 7.0)))

	# Lv.2+: Twin Counter-Rotating Upper Flywheel & Tall Brick-and-Brass Smokestack!
	if b_lv >= 2:
		var stack_r := Rect2(Vector2(24.0, -122.0), Vector2(16.0, 52.0))
		draw_rect(stack_r, TRUCK_DARK)
		draw_rect(stack_r, INK, false, 2.2)
		draw_rect(Rect2(Vector2(21.0, -126.0), Vector2(22.0, 6.0)), BRASS)
		draw_rect(Rect2(Vector2(21.0, -126.0), Vector2(22.0, 6.0)), INK, false, 2.0)

	# Crisp Vector 3D Steam Baler (baler.svg)
	var bw: float = 178.0
	var bh: float = bw * (float(BALER_TEX.get_height()) / float(BALER_TEX.get_width()))
	draw_texture_rect(BALER_TEX, Rect2(Vector2(-bw * 0.5, 46.0 - bh), Vector2(bw, bh)), false)

	# Lv.3+: Overhead Riveted Brass Steam Accumulator Dome with dual whistles!
	if b_lv >= 3:
		var dome_c := Vector2(-18.0, -88.0)
		draw_circle(dome_c, 16.0, INK)
		draw_circle(dome_c, 13.5, BRASS)
		draw_circle(dome_c + Vector2(-3.0, -3.0), 5.0, CREAM)

	# Live Compression Overlay inside the Baler's press window
	var inner := Rect2(Vector2(-25.0, -25.0), Vector2(32.5, 21.5))
	if fill > 0.01:
		var ram_drop: float = inner.size.y * 0.44 * _ram_extend
		var ram_y: float = inner.position.y + ram_drop
		var cud_top: float = maxf(ram_y + 4.0, inner.end.y - maxf(5.0, inner.size.y * (0.28 + 0.54 * fill)))
		var cud_h: float = maxf(4.0, inner.end.y - cud_top)
		var comp_rect := Rect2(Vector2(inner.position.x + 2.0, inner.end.y - cud_h), Vector2(inner.size.x - 4.0, cud_h))
		draw_rect(comp_rect.grow(1.5), INK)
		draw_rect(comp_rect, CUD_DARK.lerp(CUD, fill))
		draw_line(comp_rect.position, Vector2(comp_rect.end.x, comp_rect.position.y), CUD_LIGHT, 2.0)
		var ram_plate := Rect2(Vector2(inner.position.x, ram_y), Vector2(inner.size.x, 5.0))
		draw_rect(ram_plate, BRASS)
		draw_rect(ram_plate, INK, false, 1.6)

	# Spinning 3D Spoked Flywheel aligned with baler.svg's 3D hub
	var wheel_c := Vector2(-42.0, -8.5)
	draw_circle(wheel_c, 20.0, INK)
	draw_circle(wheel_c, 16.8, TRUCK_RED)
	draw_circle(wheel_c, 12.2, BALER_DARK)
	for k in 4:
		var a: float = _flywheel_angle + float(k) * PI * 0.25
		var d := Vector2.from_angle(a) * 14.5
		draw_line(wheel_c - d, wheel_c + d, STEEL_LIGHT, 2.6, true)
	draw_circle(wheel_c, 5.5, INK)
	draw_circle(wheel_c, 3.6, BRASS)

	# Live Bourdon Pressure Gauge needle on the top dial
	var dial_c := Vector2(2.0, -72.0)
	var needle_ang: float = lerpf(-PI * 0.80, PI * 0.20, fill)
	draw_line(dial_c, dial_c + Vector2.from_angle(needle_ang) * 7.0, WARNING if baler_bottlenecked else INK, 2.2, true)
	draw_circle(dial_c, 2.2, BRASS_DARK)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	_draw_cnc_mast_2d(c + Vector2(42.0, -66.0 * b_scale), "baler")
	var p_off: float = 52.0 + float(mini(b_lv, 5)) * 5.0
	var label_txt: String = "2x BOOST!" if (overdrive_timer > 0.0 or get_station_boost_mult("baler") > 1.0) else ("BALER Lv.%d (%d%%)" % [b_lv + 1, int(roundf(fill * 100.0))])
	_draw_plaque(c + Vector2(0.0, p_off), label_txt, fill, baler_bottlenecked, "baler")


func _draw_loading_dock() -> void:
	var c: Vector2 = _dock_pos()
	var d_lv: int = dock_level()
	var d_scale: float = 1.0 + minf(float(d_lv), 5.0) * 0.06
	var cap: int = dock_capacity()
	var count: int = dock_bales.size()
	var full: bool = count >= cap

	# Crisp Vector Storybook Timber Loading Dock (dock.svg)
	var dw: float = 194.0 * d_scale
	var dh: float = dw * (float(DOCK_TEX.get_height()) / float(DOCK_TEX.get_width()))
	draw_texture_rect(DOCK_TEX, Rect2(c + Vector2(-dw * 0.5, 42.0 - dh), Vector2(dw, dh)), false)

	# Lv.1+: Swinging Timber Jib Crane & Brass Pulley Hoist on the left side of the dock!
	if d_lv >= 1:
		var mast_base: Vector2 = c + Vector2(-dw * 0.44, 10.0)
		var mast_top: Vector2 = mast_base + Vector2(0.0, -68.0)
		var arm_end: Vector2 = mast_top + Vector2(44.0 + sin(_time * 1.6) * 6.0, 8.0)
		draw_line(mast_base, mast_top, INK, 8.0)
		draw_line(mast_base, mast_top, WOOD_DARK, 4.6)
		draw_line(mast_top, arm_end, INK, 6.5)
		draw_line(mast_top, arm_end, WOOD_LIGHT, 3.6)
		draw_line(arm_end, arm_end + Vector2(0.0, 18.0), INK, 2.2)
		draw_circle(arm_end + Vector2(0.0, 20.0), 4.5, BRASS)
		draw_circle(arm_end + Vector2(0.0, 20.0), 4.5, INK, false, 1.6)

	# Lv.3+: Timber Weigh-Master's Booth & Wicker Apple Basket on the right side of the dock!
	if d_lv >= 3:
		var booth := Rect2(c + Vector2(dw * 0.34, -46.0), Vector2(36.0, 48.0))
		draw_style_box(_bed_style, booth)
		var b_roof := PackedVector2Array([
			booth.position + Vector2(-5.0, 2.0),
			booth.position + Vector2(18.0, -16.0),
			booth.position + Vector2(41.0, 2.0),
		])
		draw_colored_polygon(b_roof, TRUCK_RED)
		draw_polyline(b_roof, INK, 2.4, true)
		draw_rect(Rect2(booth.position + Vector2(7.0, 8.0), Vector2(22.0, 16.0)), GOLD_GLOW)
		draw_rect(Rect2(booth.position + Vector2(7.0, 8.0), Vector2(22.0, 16.0)), INK, false, 1.8)

	# Outlined bale bay slots on the timber deck
	var bay_slots: int = mini(cap, 3)
	for s_i in bay_slots:
		var slot_p: Vector2 = _dock_slot_pos(s_i)
		var ghost_rect := Rect2(slot_p + Vector2(-15.0, -18.0), Vector2(30.0, 18.0))
		draw_rect(ghost_rect, Color(0.18, 0.14, 0.10, 0.14))
		draw_rect(ghost_rect, Color(INK, 0.28), false, 1.4)

	# Stacked 3D-shaded Cud Bales sitting on the dock
	for i in count:
		_draw_cud_bale(_dock_slot_pos(i), 0.0)

	# Lv.2+: Cozy Ghibli Striped Sage-and-Cream Market Pavilion Awning over the Loading Dock with warm lanterns!
	if d_lv >= 2:
		var aw_w: float = dw * 0.88
		var aw_top: float = c.y - dh - 14.0
		for post_x: float in [-aw_w * 0.46, aw_w * 0.46]:
			draw_line(Vector2(c.x + post_x, c.y - 6.0), Vector2(c.x + post_x, aw_top + 12.0), INK, 5.5)
			draw_line(Vector2(c.x + post_x, c.y - 6.0), Vector2(c.x + post_x, aw_top + 12.0), WOOD_DARK, 3.0)
		var stripes: int = 7
		var sw: float = aw_w / float(stripes)
		for st_i in stripes:
			var sx: float = c.x - aw_w * 0.5 + float(st_i) * sw
			var s_rect := Rect2(Vector2(sx, aw_top), Vector2(sw + 1.0, 18.0))
			draw_rect(s_rect, BALER_GREEN if st_i % 2 == 0 else CREAM)
			draw_circle(Vector2(sx + sw * 0.5, aw_top + 18.0), sw * 0.5, BALER_GREEN if st_i % 2 == 0 else CREAM)
		draw_rect(Rect2(Vector2(c.x - aw_w * 0.5, aw_top), Vector2(aw_w, 18.0)), INK, false, 2.4)
		for lx: float in [-aw_w * 0.28, aw_w * 0.28]:
			var lp := Vector2(c.x + lx, aw_top + 25.0)
			draw_circle(lp, 5.8, INK)
			draw_circle(lp, 4.2, GOLD_GLOW)

	# Industrial 3-light CNC signal mast on the right edge of the dock
	_draw_cnc_mast_2d(c + Vector2(dw * 0.42, -16.0), "dock")

	var fill: float = clampf(float(count) / maxf(1.0, float(cap)), 0.0, 1.0)
	_draw_plaque(c + Vector2(0.0, 48.0), "DOCK Lv.%d (%d/%d)" % [d_lv + 1, count, cap], fill, full, "dock")


func _draw_truck() -> void:
	var c: Vector2 = _truck_home() + Vector2(truck_offset_x, 0.0)
	var t_lv: int = truck_level()
	var t_scale: float = 1.0 + minf(float(t_lv), 6.0) * 0.045
	var moving: bool = truck_state != TruckState.AT_DOCK
	var cap: int = truck_capacity()
	var load_sink: float = float(truck_bales.size()) * 2.6
	var bounce: float = (sin(_time * 20.0) * 1.8 if moving else sin(_time * 13.0) * 1.1) + sin(_truck_bounce * PI) * 4.5
	var body_y: float = bounce + load_sink

	# Crisp Vector 1930s Ghibli Farm Lorry (truck.svg) with single open rear bed
	var tw: float = 198.0 * t_scale
	var th: float = tw * (float(TRUCK_TEX.get_height()) / float(TRUCK_TEX.get_width()))
	draw_texture_rect(TRUCK_TEX, Rect2(c + Vector2(-tw * 0.5, 32.0 + body_y - th), Vector2(tw, th)), false)
	# Cute puffing exhaust smoke circles (+ twin chrome stacks & beacon at Lv.3+)
	if t_lv >= 3:
		draw_rect(Rect2(c + Vector2(18.0 * t_scale, -52.0 + body_y), Vector2(8.0, 26.0)), INK)
		draw_rect(Rect2(c + Vector2(20.0 * t_scale, -50.0 + body_y), Vector2(4.0, 22.0)), STEEL_LIGHT)
		draw_circle(c + Vector2(38.0 * t_scale, -50.0 + body_y), 5.5, GOLD_GLOW if int(_time * 4.0) % 2 == 0 else WARNING)
	for ex_i in 3:
		var ex_u: float = fposmod(_time * 0.9 + float(ex_i) * 0.33, 1.0)
		var ex_p := c + Vector2(-84.0 * t_scale - ex_u * 26.0, 12.0 + body_y - ex_u * 22.0)
		draw_circle(ex_p, 4.5 + ex_u * 6.0, Color(0.94, 0.94, 0.96, (1.0 - ex_u) * 0.55))
	if t_lv >= 2:
		var b_start: Vector2 = c + Vector2(-58.0 * t_scale, -44.0 + body_y)
		var b_end: Vector2 = c + Vector2(18.0 * t_scale, -56.0 + body_y)
		draw_line(b_start, b_end, INK, 1.8)
		for f_i in 4:
			var fp: Vector2 = b_start.lerp(b_end, (float(f_i) + 0.5) / 4.0)
			var tri := PackedVector2Array([fp + Vector2(-4.0, 0.0), fp + Vector2(4.0, 0.0), fp + Vector2(0.0, 8.0)])
			draw_colored_polygon(tri, GOLD_GLOW if f_i % 2 == 0 else TRUCK_LIGHT)

	if truck_state == TruckState.RETURNING and _has_supply_crate:
		_draw_supply_crate(c + Vector2(-34.0, -34.0 + body_y), 0.0)
	else:
		for i in truck_bales.size():
			_draw_cud_bale(_truck_slot_pos(i, body_y - 12.0), 0.0)

	if truck_state == TruckState.AT_DOCK:
		var truck_fill: float = clampf(float(truck_bales.size()) / maxf(1.0, float(cap)), 0.0, 1.0)
		_draw_plaque(c + Vector2(8.0, 42.0), "TRUCK Lv.%d (%d/%d)" % [t_lv + 1, truck_bales.size(), cap], truck_fill, false, "truck")


## Dedicated Market Dispatch & Route Signboard below the Truck Dock on the Right Perimeter:
## Combines the Brass Departure Pocket-Watch Dial (left) and the [DOCK <===> $ MARKET] Live Route Map (right)!
func _draw_route_or_departure_gauge() -> void:
	var font: Font = UiStyle.BOLD_FONT
	var center: Vector2 = _board_pos()
	var board := Rect2(center + Vector2(-84.0, -24.0), Vector2(168.0, 50.0))
	draw_style_box(_route_style, board)

	var watch_pos: Vector2 = board.position + Vector2(26.0, 25.0)
	var prog: float = 0.0
	if truck_state == TruckState.AT_DOCK and not truck_bales.is_empty():
		prog = clampf(_idle_dispatch_timer / DOCK_WAIT_SECONDS, 0.0, 1.0)
	elif truck_state == TruckState.AT_MARKET:
		prog = clampf(_market_timer / MARKET_WAIT_SECONDS, 0.0, 1.0)
	elif truck_state != TruckState.AT_DOCK:
		prog = 1.0
	draw_circle(watch_pos + Vector2(0.0, -16.0), 4.0, INK)
	draw_circle(watch_pos + Vector2(0.0, -16.0), 2.5, BRASS)
	draw_circle(watch_pos, 15.5, INK)
	draw_circle(watch_pos, 13.5, BRASS)
	draw_circle(watch_pos, 11.0, CREAM)
	for tick_i in 4:
		var ta: float = float(tick_i) * PI * 0.5
		draw_line(watch_pos + Vector2.from_angle(ta) * 8.0, watch_pos + Vector2.from_angle(ta) * 10.5, Color(INK, 0.45), 1.4)
	if prog > 0.01:
		var pts := PackedVector2Array([watch_pos])
		var steps: int = 18
		for i in range(steps + 1):
			var a: float = -PI * 0.5 + (float(i) / float(steps)) * prog * TAU
			pts.append(watch_pos + Vector2.from_angle(a) * 10.0)
		if pts.size() >= 3:
			draw_colored_polygon(pts, Color(0.36, 0.56, 0.34, 0.78) if truck_state == TruckState.AT_DOCK else Color(0.84, 0.66, 0.28, 0.65))
	var hand_ang: float = -PI * 0.5 + prog * TAU
	draw_line(watch_pos, watch_pos + Vector2.from_angle(hand_ang) * 9.0, INK, 2.0, true)
	draw_circle(watch_pos, 2.2, INK)

	var left_pt: Vector2 = board.position + Vector2(62.0, 20.0)
	var right_pt: Vector2 = board.position + Vector2(board.size.x - 20.0, 20.0)
	draw_line(left_pt, right_pt, Color(0.55, 0.45, 0.34), 4.2, true)
	draw_circle(left_pt, 8.0, INK)
	draw_circle(left_pt, 6.2, WOOD)
	var m_pulse: float = 2.0 * absf(sin(_time * 8.0)) if truck_state == TruckState.AT_MARKET else 0.0
	draw_circle(right_pt, 9.5 + m_pulse, INK)
	draw_circle(right_pt, 7.8 + m_pulse, GOLD_GLOW if truck_state == TruckState.AT_MARKET else BALER_GREEN)
	draw_string(font, right_pt + Vector2(-4.0, 4.5), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, INK if truck_state == TruckState.AT_MARKET else GOLD_GLOW)

	var leg_t: float = 1.0 if truck_state == TruckState.AT_MARKET else clampf(truck_offset_x / TRIP_DISTANCE, 0.0, 1.0)
	var mini_pos: Vector2 = left_pt.lerp(right_pt, leg_t)
	var m_rect := Rect2(mini_pos + Vector2(-8.0, -7.0), Vector2(16.0, 11.0))
	draw_rect(m_rect, TRUCK_RED)
	draw_rect(m_rect, INK, false, 1.6)
	if truck_state == TruckState.DRIVING_OUT or truck_state == TruckState.AT_MARKET or not truck_bales.is_empty():
		draw_rect(Rect2(mini_pos + Vector2(-6.0, -10.0), Vector2(7.0, 4.0)), CUD_LIGHT)
	elif truck_state == TruckState.RETURNING and _has_supply_crate:
		draw_rect(Rect2(mini_pos + Vector2(-4.0, -10.0), Vector2(7.0, 4.0)), GOLD_GLOW)
	draw_circle(mini_pos + Vector2(-4.5, 4.5), 2.8, INK)
	draw_circle(mini_pos + Vector2(4.5, 4.5), 2.8, INK)

	var round_trip_t: float = 0.0
	if truck_state == TruckState.DRIVING_OUT:
		round_trip_t = leg_t * 0.40
	elif truck_state == TruckState.AT_MARKET:
		round_trip_t = 0.40 + clampf(_market_timer / MARKET_WAIT_SECONDS, 0.0, 1.0) * 0.25
	elif truck_state == TruckState.RETURNING:
		round_trip_t = 0.65 + (1.0 - leg_t) * 0.35
	else:
		round_trip_t = clampf(float(truck_bales.size()) / maxf(1.0, float(truck_capacity())), 0.0, 1.0)
	var bar_bg := Rect2(board.position + Vector2(54.0, 36.0), Vector2(board.size.x - 66.0, 6.0))
	draw_rect(bar_bg, Color(0.20, 0.16, 0.12, 0.32))
	var bar_col: Color = GOLD_GLOW if truck_state == TruckState.AT_MARKET else (BALER_GREEN if truck_state == TruckState.RETURNING else (BALER_YELLOW if truck_state == TruckState.DRIVING_OUT else CUD_LIGHT))
	draw_rect(Rect2(bar_bg.position, Vector2(bar_bg.size.x * round_trip_t, bar_bg.size.y)), bar_col)
	draw_rect(bar_bg, INK, false, 1.4)


func _draw_in_flight_bales() -> void:
	var b_pos: Vector2 = _baler_pos()
	var d_pos: Vector2 = _dock_pos()
	var c1: Vector2 = b_pos + Vector2(48.0, -6.0)
	var corner: Vector2 = Vector2(d_pos.x, c1.y)
	for sb: Dictionary in _sliding_bales:
		var t: float = clampf(float(sb["t"]), 0.0, 1.0)
		var end_dock: Vector2 = _dock_slot_pos(dock_bales.size())
		var pos: Vector2 = c1.lerp(corner, t * 2.0) if t <= 0.5 else corner.lerp(end_dock, (t - 0.5) * 2.0)
		_draw_cud_bale(pos, sin(t * PI * 2.0) * 0.12)

	for fb: Dictionary in _flying_bales:
		var t: float = clampf(float(fb["t"]), 0.0, 1.0)
		var from: Vector2 = fb["from"]
		var to: Vector2 = fb["to"]
		var pos: Vector2 = from.lerp(to, t) + Vector2(sin(t * PI) * 22.0, -sin(t * PI) * 28.0)
		_draw_cud_bale(pos, sin(t * PI) * 0.25)

	for fc: Dictionary in _flying_crates:
		var t: float = clampf(float(fc["t"]), 0.0, 1.0)
		var from: Vector2 = fc["from"]
		var to: Vector2 = fc["to"]
		var pos: Vector2 = from.lerp(to, t) + Vector2(0.0, -sin(t * PI) * 64.0)
		_draw_supply_crate(pos, sin(t * PI * 2.0) * 0.22)


func _draw_cud_bale(pos: Vector2, rot: float) -> void:
	draw_set_transform(pos, rot, Vector2.ONE)
	var r := Rect2(Vector2(-15.0, -10.5), Vector2(30.0, 21.0))
	draw_style_box(_bale_style, r)
	draw_rect(Rect2(r.position + Vector2(3.0, 2.5), Vector2(r.size.x - 6.0, 5.5)), CUD_LIGHT)
	draw_rect(Rect2(r.position + Vector2(3.0, r.size.y - 6.0), Vector2(r.size.x - 6.0, 3.5)), CUD_DARK)
	for sx: float in [-6.5, 6.5]:
		draw_line(Vector2(sx, r.position.y + 1.0), Vector2(sx, r.end.y - 1.0), INK, 3.4)
		draw_line(Vector2(sx, r.position.y + 1.0), Vector2(sx, r.end.y - 1.0), BALER_YELLOW, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_supply_crate(pos: Vector2, rot: float) -> void:
	draw_set_transform(pos, rot, Vector2.ONE)
	var r := Rect2(Vector2(-15.0, -12.0), Vector2(30.0, 24.0))
	draw_style_box(_crate_style, r)
	draw_line(r.position + Vector2(3.0, 3.0), r.end - Vector2(3.0, 3.0), WOOD_DARK, 2.6)
	draw_line(Vector2(r.end.x - 3.0, r.position.y + 3.0), Vector2(r.position.x + 3.0, r.end.y - 3.0), WOOD_DARK, 2.6)
	draw_rect(r.grow(-2.0), GOLD_GLOW, false, 2.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_steam() -> void:
	for p: Dictionary in _steam_puffs:
		var u: float = clampf(float(p["life"]) / float(p["max_life"]), 0.0, 1.0)
		var r: float = float(p["r"]) * (0.7 + 0.9 * u)
		var alpha: float = (1.0 - u) * 0.78
		var pos: Vector2 = p["pos"]
		draw_circle(pos, r + 1.8, Color(INK, alpha * 0.55))
		draw_circle(pos, r, Color(0.95, 0.94, 0.89, alpha))


func _draw_plaque(_center: Vector2, _text: String, _fill: float, _bottlenecked: bool, _station: String = "") -> void:
	# Building HUD plaques are disabled; all building upgrades and management live in the Farm Journal.
	return
