## One goat: either yours (keyboard, gamepad, mouse or touch) or a helper
## that works on its own.
##
## Every goat grazes until its belly is full, walks to a trough and barfs the
## cud into it, which is where Cud comes from. Your goat can also sprint,
## chomp, build a munch streak, tip full troughs and headbutt rocks. Helpers
## find good grass and reachable troughs by themselves, have a name, a breed
## (their coat) and a quirk.
##
## Drawn from SVG parts in goat.tscn and animated here.
class_name Goat
extends Node2D

## Emitted when a barf lands in a trough. main.gd flies the cud over and pays.
signal barfed(goat: Node2D, trough: Node2D, value: float, fullness: float)
## Emitted when your goat smashes a rock.
signal smashed_rock(at: Vector2)

enum State { GRAZE, TO_TROUGH, WAIT, BARF, STARE }

const VISUAL_SCALE: float = 0.42
## Where the head pivots (the neck), in the Visual node's space.
const HEAD_REST := Vector2(44.0, -64.0)
## Where the mouth touches the grass, relative to the feet (facing right).
const MOUTH_OFFSET := Vector2(36.0, -2.0)
const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.14)
const SHADOW_POINTS: Array = [Vector2(-52, 0), Vector2(60, 0), Vector2(90, 8), Vector2(-30, 8)]
const RING_COLOR := Color(1.0, 0.95, 0.72, 0.8)
const ARROW_COLOR := Color(1.0, 0.88, 0.45)
const NOSE_COLOR := Color(1.0, 1.0, 1.0)
## Above this much grass under the mouth, a helper slows down to munch.
const MUNCH_DENSITY: float = 0.12
const PERSONAL_SPACE: float = 34.0
## Pixels covered by one full stride at walking pace (longer when faster).
const STRIDE_BASE: float = 46.0
## Where each leg is in its stride: far back, far front, near back, near front.
## Walking and trotting move diagonal pairs together; galloping bounds.
const WALK_OFFSETS: Array = [0.0, PI, PI, 0.0]
const GALLOP_OFFSETS: Array = [0.0, 3.7, 0.6, 4.3]
## Above this speed (pixels a second) goats start to gallop.
const GALLOP_SPEED: float = 125.0

var field: Field
## Shared with main.gd: every trough, and the herd's spatial grid.
var troughs: Array = []
var grid: HerdGrid
var is_player: bool = false
var autonomous_lead_goat: bool = true
var being_carried: bool = false
var coat: String = ""
var goat_name: String = ""
var quirk: String = ""
var hat_id: String = ""
var barf_count: int = 0
var evo_tier: int = 0

const EVO_TIERS: Array = [
	{
		"name": "Pasture Goat",
		"eat_mult": 1.0, "speed_mult": 1.0, "belly_mult": 1.0, "radius_mult": 1.0, "value_mult": 1.0, "cud_mult": 1.0,
		"scale_mult": 1.0, "scale": 1.0, "tint": Color(1.0, 1.0, 1.0),
		"desc": "Standard unbothered pasture grazer.",
	},
	{
		"name": "Twin-Chomp Goat",
		"eat_mult": 2.6, "speed_mult": 1.06, "belly_mult": 1.6, "radius_mult": 1.25, "value_mult": 1.5, "cud_mult": 1.5,
		"scale_mult": 1.03, "scale": 1.03, "tint": Color(1.0, 1.0, 1.0),
		"desc": "Tier 1 Fusion: 2.6x Munch, 1.6x Belly, +50% Cud Value!",
	},
	{
		"name": "Golden Cashmere Goat",
		"eat_mult": 6.0, "speed_mult": 1.12, "belly_mult": 2.4, "radius_mult": 1.5, "value_mult": 2.5, "cud_mult": 2.5,
		"scale_mult": 1.06, "scale": 1.06, "tint": Color(1.0, 1.0, 1.0),
		"desc": "Tier 2 Fusion: 6x Munch, 2.5x Value & Golden Fleece!",
	},
	{
		"name": "Steam Mecha-Goat",
		"eat_mult": 14.0, "speed_mult": 1.18, "belly_mult": 3.8, "radius_mult": 1.85, "value_mult": 4.0, "cud_mult": 4.0,
		"scale_mult": 1.09, "scale": 1.09, "tint": Color(1.0, 1.0, 1.0),
		"desc": "Tier 3 Fusion: 14x Munch, 4x Value & Steam-Piston Jaw!",
	},
	{
		"name": "Titan Behemoth Goat",
		"eat_mult": 35.0, "speed_mult": 1.24, "belly_mult": 6.5, "radius_mult": 2.4, "value_mult": 7.5, "cud_mult": 7.5,
		"scale_mult": 1.12, "scale": 1.12, "tint": Color(1.0, 1.0, 1.0),
		"desc": "Tier 4 MAX Fusion: 35x Munch, Giant 2.4x Swath & 7.5x Value!",
	},
]
## Set by main.gd from touch or mouse-drag input.
var touch_direction: Vector2 = Vector2.ZERO
var touch_chomp: bool = false
var free_roam_2d: bool = false
## One-shot presses from the on-screen touch buttons.
var touch_sprint: bool = false
var touch_interact: bool = false
## True while a window (like the barn) is open: your goat waits.
var input_locked: bool = false
## True for helpers when the herd is very large: skips small effects.
var low_detail: bool = false

var velocity: Vector2 = Vector2.ZERO
var facing: float = 1.0
var is_eating: bool = false
var belly: float = 0.0
var belly_value: float = 0.0
var state: State = State.GRAZE
var target: Vector2 = Vector2.ZERO
## Your goat: sprint timers and the munch streak (seconds of non-stop eating).
var sprint_timer: float = 0.0
var sprint_cooldown: float = 0.0
var streak_time: float = 0.0
## True when your goat is at a trough that's full (the UI explains what to do).
var at_full_trough: bool = false

var _speed_mult: float = 1.0
var _belly_mult: float = 1.0
var _eats_weeds_early: bool = false
var _weed_bonus: float = 1.0
var _picky: float = 0.0
var _dense_bonus: float = 1.0
var _inspired_timer: float = 0.0
var _headbutt_cooldown: float = 0.0
var _chomp_lunge_cooldown: float = 0.0
var _target_chunk: int = -1
var _path := PackedVector2Array()
var _path_index: int = 0
var _walk_phase: float = 0.0
var _chew_phase: float = 0.0
var _retarget_timer: float = 0.0
var _blink_timer: float = 0.0
var _ambient_bleat_timer: float = 6.0
var _barf_timer: float = 0.0
var _barf_total_time: float = 0.5
var _barf_emitted: bool = false
var _barf_cooldown: float = 0.0
var _post_barf_walk_timer: float = 0.0
var _barf_trough: Trough
var _wait_timer: float = 0.0
var _stare_timer: float = 0.0
var _stuck_timer: float = 0.0
var _stuck_from: Vector2 = Vector2.ZERO
var _streak_gap: float = 0.0
var _chomping: bool = false
var _bubble: String = ""
var _bubble_timer: float = 0.0
var _heart_timer: float = 0.0
var _grass_tally: float = 0.0
var _steps_tally: float = 0.0
var _legs: Array = []
var _leg_base: Array = []  # Where each leg's hip sits at rest.
# Animation state (see _animate).
var _turn: float = 1.0  # Eases from -1 to 1 when the goat turns round.
var _move: float = 0.0  # 0 standing still, 1 on the move (smoothed).
var _gallop: float = 0.0  # 0 walking, 1 galloping (smoothed).
var _lean: float = 0.0
var _last_velocity: Vector2 = Vector2.ZERO
var _head_angle: float = 0.0
var _head_spin: float = 0.0
var _head_drop: float = 0.0
var _head_drop_speed: float = 0.0
var _jump: float = 0.0  # Height off the ground, in pixels.
var _jump_speed: float = 0.0
var _squash: float = 0.0  # Positive stretches tall, negative squashes flat.
var _idle_time: float = 0.0
var _look: float = 0.0
var _look_timer: float = 3.0
var _last_facing: float = 1.0
var _turn_hop_wait: float = 0.0
var _dust: CPUParticles2D
var _belly_overlay: Node2D

@onready var _visual: Node2D = $Visual
@onready var _body: Sprite2D = $Visual/Body
@onready var _head: Sprite2D = $Visual/Head
@onready var _jaw: Sprite2D = $Visual/Head/Jaw
@onready var _blink: Sprite2D = $Visual/Head/Blink
@onready var _hat: Sprite2D = $Visual/Head/Hat
@onready var _crumbs: CPUParticles2D = $Crumbs


func _ready() -> void:
	_legs = [$Visual/LegFarBack, $Visual/LegFarFront, $Visual/LegNearBack, $Visual/LegNearFront]
	for leg: Sprite2D in _legs:
		_leg_base.append(leg.position)
	_make_dust()
	_belly_overlay = Node2D.new()
	_belly_overlay.z_index = 4
	_belly_overlay.draw.connect(_draw_belly_and_name)
	add_child(_belly_overlay)
	if coat == "":
		coat = GoatCoats.pick_random()
	_apply_coat(coat)
	if not is_player:
		var breed: Dictionary = HerdData.BREEDS.get(coat, {})
		_speed_mult = float(breed.get("speed", 1.0))
		_belly_mult = float(breed.get("belly", 1.0))
		_eats_weeds_early = bool(breed.get("eats_weeds", false))
		_weed_bonus = float(breed.get("weed_value", 1.0))
		match quirk:
			"speedy":
				_speed_mult *= 1.1
			"bottomless":
				_belly_mult *= 1.15
			"picky":
				_picky = 0.8
				_dense_bonus = 1.15
			"restless":
				_speed_mult *= 1.08
	set_hat(hat_id)
	_walk_phase = randf() * TAU
	_chew_phase = randf() * TAU
	_blink_timer = randf_range(1.0, 6.0)
	_ambient_bleat_timer = randf_range(4.0, 12.0)
	_look_timer = randf_range(2.0, 6.0)
	_turn = facing
	_last_facing = facing
	_stare_timer = randf_range(15.0, 30.0)
	if not is_player or autonomous_lead_goat:
		_pick_new_target()
	# Pop in with a little bounce.
	scale = Vector2(0.3, 0.3)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_post_barf_walk_timer = maxf(0.0, _post_barf_walk_timer - delta)
	if being_carried:
		velocity = Vector2.ZERO
		is_eating = false
		_walk_phase = fposmod(_walk_phase + delta * 14.0, TAU)
		_animate(delta)
		queue_redraw()
		return
	if state == State.BARF:
		_process_barf(delta)
	elif is_player and not autonomous_lead_goat:
		_process_player(delta)
	else:
		_process_helper(delta)
	_bubble_timer = maxf(0.0, _bubble_timer - delta)
	_heart_timer = maxf(0.0, _heart_timer - delta)
	_ambient_bleat_timer -= delta
	if _ambient_bleat_timer <= 0.0:
		_ambient_bleat_timer = randf_range(6.5, 15.0)
		if state != State.BARF and randf() < 0.42:
			Sfx.play_bleat(is_player, -2.0)
	_flush_counters(delta)
	_animate(delta)
	queue_redraw()
	if _belly_overlay != null:
		_belly_overlay.queue_redraw()


# --- Shared helpers -----------------------------------------------------------------

func evo_stat(key: String, default_val: float = 1.0) -> float:
	var idx: int = clampi(evo_tier, 0, EVO_TIERS.size() - 1)
	return float(EVO_TIERS[idx].get(key, default_val))


func evo_title() -> String:
	var idx: int = clampi(evo_tier, 0, EVO_TIERS.size() - 1)
	return str(EVO_TIERS[idx]["name"])


func hat_stat(key: String, default_val: float = 1.0) -> float:
	if hat_id == "":
		return default_val
	var h: Dictionary = Hats.find(hat_id)
	return float(h.get(key, default_val))


func my_belly_size() -> float:
	var star_mult: float = 1.3 if is_player and Game.total_stars() >= 12 else 1.0
	return Game.stat("belly_size") * _belly_mult * star_mult * hat_stat("belly_mult", 1.0) * evo_stat("belly_mult", 1.0)


func _farmer_near_boost() -> float:
	if get_tree() == null or get_tree().current_scene == null:
		return 1.0
	var sc_root := get_tree().current_scene
	if sc_root.get("zelda_2d_mode") != true:
		return 1.0
	var z2d = sc_root.get("zelda_2d")
	if z2d != null and global_position.distance_to(z2d.farmer_pos) < 135.0:
		return 1.45
	return 1.0


func my_speed() -> float:
	var star_mult: float = 1.12 if is_player and Game.total_stars() >= 12 else 1.0
	var raw_spd: float = Game.stat("goat_speed") * _speed_mult * _farmer_near_boost() * Game.frenzy_speed_mult() * star_mult * hat_stat("speed_mult", 1.0) * evo_stat("speed_mult", 1.0)
	# Soft-cap walking speed so goats always keep an unhurried, cozy pasture stroll even with high leg upgrades!
	if raw_spd > 68.0:
		raw_spd = 68.0 + (raw_spd - 68.0) * 0.32
	return minf(raw_spd, 108.0)


func can_eat_weeds() -> bool:
	return Game.stat("eat_weeds") > 0.0 or _eats_weeds_early


func is_belly_full() -> bool:
	return belly >= my_belly_size() - 0.01


## True when the goat has enough grass in its belly to barf, ignoring microscopic
## regrow ticks (0.002) while standing idle on an empty stomach.
func can_barf() -> bool:
	return belly >= 0.5 and _barf_cooldown <= 0.0


func mouth_position() -> Vector2:
	return global_position + Vector2(facing * MOUTH_OFFSET.x, MOUTH_OFFSET.y)


func barf_mouth_position() -> Vector2:
	if _head != null:
		return _head.to_global(Vector2(38.0, -7.0))
	return mouth_position()


func breed_name() -> String:
	var breed: Dictionary = HerdData.BREEDS.get(coat, {})
	return str(breed.get("name", coat.capitalize()))


func coat_description() -> String:
	var breed: Dictionary = HerdData.BREEDS.get(coat, {})
	return str(breed.get("coat_desc", "Distinct pasture markings"))


func set_coat(new_coat: String) -> void:
	coat = GoatCoats._normalize_coat_name(new_coat)
	if _body != null:
		_apply_coat(coat)
	var breed: Dictionary = HerdData.BREEDS.get(coat, {})
	if not is_player:
		_speed_mult = float(breed.get("speed", 1.0))
		_belly_mult = float(breed.get("belly", 1.0))
		_eats_weeds_early = bool(breed.get("eats_weeds", false))
		_weed_bonus = float(breed.get("weed_value", 1.0))
		match quirk:
			"speedy":
				_speed_mult *= 1.1
			"bottomless":
				_belly_mult *= 1.15
			"picky":
				_picky = 0.8
				_dense_bonus = 1.15
			"restless":
				_speed_mult *= 1.08


func set_hat(new_hat: String) -> void:
	hat_id = new_hat
	if _hat == null:
		return
	var hat: Dictionary = Hats.find(hat_id)
	_hat.visible = not hat.is_empty()
	if not hat.is_empty():
		_hat.texture = hat["texture"]


## Someone clicked/petted this goat: gives a 6s Turbo Munch & Speed boost!
func pet() -> void:
	var dur_mult: float = hat_stat("pet_dur_mult", 1.0)
	_heart_timer = 2.2 * dur_mult
	_inspired_timer = maxf(_inspired_timer, 6.0 * dur_mult)
	_hop(180.0)
	var bored_quips: Array = ["meh. <3", "...fine, 2x munch.", "*chews slowly*", "baa, I suppose.", "unbothered. <3"]
	_say(bored_quips.pick_random(), 1.9)
	Sfx.play_bleat(is_player, 0.5)
	Game.add_counter("pets", 1.0)
	if (is_player or (hat_id != "" and Hats.find(hat_id).get("party_aura", false))) and grid != null:
		for other: Node2D in grid.near(global_position):
			if other != self and other is Goat:
				var og: Goat = other as Goat
				if global_position.distance_to(og.global_position) <= 195.0:
					og._heart_timer = maxf(og._heart_timer, 2.0)
					og._inspired_timer = maxf(og._inspired_timer, 5.0)
					og._hop(130.0)


## The whistle: goats with anything in their belly go and barf now.
func whistle() -> void:
	if (is_player and not autonomous_lead_goat) or belly <= 0.0 or state == State.BARF:
		return
	_release_chunk()
	state = State.TO_TROUGH
	_path = PackedVector2Array()
	_say("!", 1.0)
	if randf() < 0.55:
		Sfx.play_bleat(is_player, -1.0)


## Resets navigation state when the herd moves to a new or replanted field.
func reset_for_field() -> void:
	_target_chunk = -1
	_path = PackedVector2Array()
	_path_index = 0
	_wait_timer = 0.0
	if state == State.BARF:
		state = State.GRAZE
		_barf_trough = null
	if not is_player:
		if is_belly_full():
			state = State.TO_TROUGH
		else:
			state = State.GRAZE
			_pick_new_target()


func _exit_tree() -> void:
	_release_chunk()


func _release_chunk() -> void:
	if _target_chunk >= 0 and is_instance_valid(field):
		field.release_chunk(_target_chunk)
	_target_chunk = -1


## The nearest trough this goat can reach. With `need_space`, full troughs
## are skipped when there's another choice.
func nearest_trough(need_space: bool = false) -> Trough:
	var region: int = field.region_at(global_position)
	var best: Trough = null
	var best_score: float = INF
	for trough: Trough in troughs:
		if trough.ghost:
			continue
		var score: float = global_position.distance_to(trough.drop_point)
		if region >= 0 and field.region_at(trough.drop_point) != region:
			score += 100000.0  # Unreachable without a bridge.
		if need_space and trough.is_full():
			score += 50000.0
		if score < best_score:
			best_score = score
			best = trough
	return best


func is_on_trough_apron(trough: Trough) -> bool:
	if trough == null or not is_instance_valid(trough) or trough.ghost:
		return false
	var apron_center: Vector2 = trough.drop_point
	var along: Vector2 = Vector2(0.0, 1.0) if trough.vertical else Vector2(1.0, 0.0)
	var across: Vector2 = -trough.normal if trough.normal.length_squared() > 0.01 else (Vector2(-1.0, 0.0) if trough.vertical else Vector2(0.0, 1.0))
	var rel: Vector2 = global_position - apron_center
	var d_along: float = absf(rel.dot(along))
	var d_across: float = absf(rel.dot(across))
	return (d_along <= 36.0 and d_across <= 18.0) or global_position.distance_to(apron_center) <= 20.0


func _trough_in_reach() -> Trough:
	var best: Trough = null
	var best_dist: float = INF
	for trough: Trough in troughs:
		if trough.ghost:
			continue
		if is_on_trough_apron(trough):
			var d: float = global_position.distance_to(trough.drop_point)
			if best == null or (best.is_full() and not trough.is_full()) or (best.is_full() == trough.is_full() and d < best_dist):
				best = trough
				best_dist = d
	return best


func _say(text: String, seconds: float) -> void:
	_bubble = text
	_bubble_timer = seconds


# --- Your goat ------------------------------------------------------------------

func _process_player(delta: float) -> void:
	var input: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if touch_direction.length() > 0.05:
		input = touch_direction.limit_length(1.0)
	if input_locked:
		input = Vector2.ZERO
		touch_sprint = false
		touch_interact = false
	if absf(input.x) > 0.1:
		facing = signf(input.x)

	# Sprint: a short burst of speed, then a cooldown.
	sprint_cooldown = maxf(0.0, sprint_cooldown - delta)
	sprint_timer = maxf(0.0, sprint_timer - delta)
	_headbutt_cooldown = maxf(0.0, _headbutt_cooldown - delta)
	_barf_cooldown = maxf(0.0, _barf_cooldown - delta)
	_chomp_lunge_cooldown = maxf(0.0, _chomp_lunge_cooldown - delta)
	var sprint_pressed: bool = (Input.is_action_just_pressed("sprint") or touch_sprint) and not input_locked
	touch_sprint = false
	if sprint_pressed and sprint_cooldown <= 0.0:
		sprint_timer = Game.stat("sprint_time")
		sprint_cooldown = Game.stat("sprint_cooldown")
	var chomp_just_pressed: bool = Input.is_action_just_pressed("chomp") and not input_locked
	_chomping = (Input.is_action_pressed("chomp") or touch_chomp) and not input_locked
	if chomp_just_pressed and _chomp_lunge_cooldown <= 0.0 and not is_belly_full():
		_chomp_lunge_cooldown = 1.0
		_hop(145.0)
		var lunge_dir: Vector2 = input.normalized() if input.length() > 0.1 else Vector2(facing, 0.0)
		velocity += lunge_dir * 195.0
		var room: float = my_belly_size() - belly
		var burst_budget: float = minf(Game.stat("eat_rate") * 0.58 * Game.frenzy_eat_mult(), room)
		var burst_eaten: Vector2 = field.eat(mouth_position() + lunge_dir * 10.0, Game.stat("bite_radius") * 1.75, burst_budget, can_eat_weeds(), _weed_bonus)
		if burst_eaten.x > 0.0:
			belly += burst_eaten.x
			belly_value += burst_eaten.y * Game.stat("cud_per_grass") * streak_multiplier() * 1.15
			_grass_tally += burst_eaten.x
			is_eating = true
			Sfx.play("munch_2", -7.0, 0.14)
		else:
			Sfx.munch()

	# Sprinting into a rock with Headbutt unlocked automatically smashes it.
	if sprint_timer > 0.0 and _headbutt_cooldown <= 0.0 and int(Game.stat("headbutt")) > 0:
		var sprint_rock: Obstacle = field.rock_near(mouth_position(), 28.0)
		if sprint_rock != null:
			var rock_pos: Vector2 = sprint_rock.global_position
			_headbutt_cooldown = 0.35
			Sfx.play("thud", -6.0, 0.1)
			_say("BAM!", 0.8)
			if field.hit_rock(sprint_rock, int(Game.stat("headbutt"))):
				smashed_rock.emit(rock_pos)
			velocity = (global_position - rock_pos).normalized() * 140.0

	var density: float = field.density_at(mouth_position(), Game.stat("bite_radius"), can_eat_weeds())
	var slow_down: float = 0.0 if (is_belly_full() or sprint_timer > 0.0) else smoothstep(0.05, 0.6, density)
	var speed: float = my_speed() * lerpf(1.0, 0.55, slow_down)
	if sprint_timer > 0.0:
		speed *= Game.stat("sprint_power")
	if _chomping:
		speed *= 0.5
	velocity = velocity.lerp(input * speed, 1.0 - exp(-10.0 * delta))
	_walk(delta)
	target = mouth_position()  # Helpers with Spread out leave your patch to you.

	var trough: Trough = _trough_in_reach()
	# Don't nibble microscopic regrowing grass while standing idle at a trough right after barfing.
	if trough == null or _barf_cooldown <= 0.0 or input.length() > 0.1 or _chomping:
		_graze(delta, Game.stat("chomp_mult") if _chomping else 1.0)
	else:
		is_eating = false
	_update_streak(delta)

	at_full_trough = false
	var interact_pressed: bool = (Input.is_action_just_pressed("interact") or touch_interact) and not input_locked
	touch_interact = false
	if interact_pressed:
		_interact(trough)
	elif trough != null and can_barf() and not Settings.manual_barf:
		if trough.is_full() and trough.mill != null and is_instance_valid(trough.mill):
			trough.mill.force_pump_trough(trough)
		if not trough.is_full():
			_start_barf(trough)


## E (or the gamepad's B): barf into a trough (when manual barf is on), pulse the trough pipe, or headbutt a rock.
func _interact(trough_in_reach: Trough) -> void:
	if trough_in_reach != null:
		if trough_in_reach.is_full() and trough_in_reach.mill != null and is_instance_valid(trough_in_reach.mill):
			trough_in_reach.mill.force_pump_trough(trough_in_reach)
		if belly >= 0.5 and not trough_in_reach.is_full():
			_start_barf(trough_in_reach)
			return
		elif trough_in_reach.slop > 0.0 and trough_in_reach.mill != null and is_instance_valid(trough_in_reach.mill):
			trough_in_reach.mill.force_pump_trough(trough_in_reach)
			Sfx.play("place", -10.0, 0.1)
			return
	var power: int = int(Game.stat("headbutt"))
	if power > 0:
		var rock: Obstacle = field.rock_near(mouth_position(), 26.0)
		if rock != null:
			var rock_position: Vector2 = rock.global_position
			Sfx.play("thud", -6.0, 0.1)
			if field.hit_rock(rock, power):
				smashed_rock.emit(rock_position)
			velocity = (global_position - rock_position).normalized() * 120.0
			return
	elif field.rock_near(mouth_position(), 26.0) != null:
		_say("?", 1.0)


func _update_streak(delta: float) -> void:
	if is_eating:
		_streak_gap = 0.0
		streak_time += delta
		Game.record_best("best_streak", streak_time)
	else:
		_streak_gap += delta
		if _streak_gap > 0.6:
			streak_time = 0.0


func streak_multiplier() -> float:
	return 1.0 + clampf(streak_time / 10.0, 0.0, 1.0) * (Game.stat("streak_max") - 1.0)


# --- Helper goats ---------------------------------------------------------------

func _process_helper(delta: float) -> void:
	_inspired_timer = maxf(0.0, _inspired_timer - delta)
	match state:
		State.STARE:
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * delta))
			_stare_timer -= delta
			if _stare_timer <= 0.0:
				state = State.GRAZE
				_stare_timer = randf_range(15.0, 30.0)
				_inspired_timer = 5.0
				_say("!", 1.2)
			return
		State.TO_TROUGH, State.WAIT:
			_process_trip(delta)
			return
	# Grazing.
	if is_belly_full():
		_release_chunk()
		state = State.TO_TROUGH
		_path = PackedVector2Array()
		return
	if quirk == "stares":
		_stare_timer -= delta
		if _stare_timer <= 0.0:
			state = State.STARE
			_stare_timer = 2.0
			_say("...", 2.0)
			return
	# Grab a nearby apple if there is one (once clear of the trough).
	if _post_barf_walk_timer <= 0.0:
		var apple: Vector2 = field.nearest_apple(global_position, 140.0)
		if apple != Vector2.INF:
			target = apple
	var bite: float = Game.stat("bite_radius")
	var density: float = field.density_at(mouth_position(), bite, can_eat_weeds())
	_retarget_timer -= delta
	var arrived: bool = mouth_position().distance_to(target) < 12.0 or global_position.distance_to(target) < 16.0
	var stuck: bool = _is_stuck(delta)
	if stuck or _retarget_timer <= 0.0 or (arrived and density < MUNCH_DENSITY):
		_pick_new_target(_post_barf_walk_timer > 0.0 or _trough_in_reach() != null)
	var slow_down: float = 0.0 if _post_barf_walk_timer > 0.0 else smoothstep(0.05, 0.6, density)
	if quirk == "unbothered":
		slow_down *= 0.25
	_go_to(target, my_speed() * lerpf(1.0, 0.42, slow_down), delta)
	if _post_barf_walk_timer < 1.6:
		_graze(delta, 2.0 if _inspired_timer > 0.0 else 1.0)
	else:
		is_eating = false


func _process_trip(delta: float) -> void:
	is_eating = false
	var in_reach: Trough = _trough_in_reach()
	if in_reach != null:
		if in_reach.is_full() and in_reach.mill != null and is_instance_valid(in_reach.mill):
			in_reach.mill.force_pump_trough(in_reach)
		if not in_reach.is_full() or _wait_timer > 0.6:
			_wait_timer = 0.0
			_start_barf(in_reach)
			return
		state = State.WAIT
	var trough: Trough = nearest_trough(true)
	if trough == null:
		return
	if state == State.WAIT:
		velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-8.0 * delta))
		_wait_timer += delta
		if _wait_timer > 0.6:
			state = State.TO_TROUGH
		return
	if target != trough.drop_point:
		target = trough.drop_point
		_path = PackedVector2Array()
	if _path.is_empty() and global_position.distance_to(target) > 60.0:
		_path = field.find_path(global_position, target)
		_path_index = 0
	if _path_index < _path.size():
		var waypoint: Vector2 = _path[_path_index]
		if global_position.distance_to(waypoint) < 24.0:
			_path_index += 1
		else:
			_steer_feet_to(waypoint, my_speed(), delta)
			return
	_steer_feet_to(target, my_speed(), delta)
	if _is_stuck(delta):
		_path = PackedVector2Array()


func _pick_new_target(departing_trough: bool = false) -> void:
	if field == null:
		return
	_retarget_timer = 4.0 if quirk == "restless" else 7.0
	_release_chunk()
	var region: int = field.region_at(global_position)
	var search_pos: Vector2 = global_position
	if departing_trough or _trough_in_reach() != null:
		search_pos = global_position.lerp(field.center(), 0.55) + Vector2.from_angle(randf() * TAU) * 70.0
	elif not is_player and get_parent() != null:
		for sibling: Node in get_parent().get_children():
			if sibling != self and sibling is Goat and (sibling as Goat).is_player:
				var lead_g: Goat = sibling as Goat
				if global_position.distance_to(lead_g.global_position) <= 420.0:
					search_pos = search_pos.lerp(lead_g.global_position, 0.32)
				break
	_target_chunk = field.pick_chunk(search_pos, region, Game.stat("spread_out") > 0.0, _picky, can_eat_weeds())
	if _target_chunk >= 0:
		field.claim_chunk(_target_chunk)
		target = field.target_in_chunk(_target_chunk, can_eat_weeds())
		if departing_trough and target.distance_to(global_position) < 95.0:
			target = field.clamp_point(target.lerp(field.center(), 0.45) + Vector2.from_angle(randf() * TAU) * 45.0)
	else:
		var inward: Vector2 = (field.center() - global_position).normalized()
		if inward.length() < 0.1:
			inward = Vector2.DOWN
		target = field.clamp_point(global_position + inward * 120.0 + Vector2.from_angle(randf() * TAU) * 55.0)
	_path = PackedVector2Array()


## Walks towards `point` (with the mouth landing on it), following a path
## around obstacles when the straight line is blocked.
func _go_to(point: Vector2, speed: float, delta: float) -> void:
	if _path.is_empty() and global_position.distance_to(point) > 60.0:
		_path = field.find_path(global_position, point)
		_path_index = 0
	if _path_index < _path.size():
		var waypoint: Vector2 = _path[_path_index]
		if global_position.distance_to(waypoint) < 24.0:
			_path_index += 1
		else:
			_steer_feet_to(waypoint, speed, delta)
			return
	_steer_mouth_to(point, speed, delta)


func _steer_feet_to(point: Vector2, speed: float, delta: float) -> void:
	var to_goal: Vector2 = point - global_position
	if absf(to_goal.x) > 4.0:
		facing = signf(to_goal.x)
	var desired: Vector2 = to_goal.normalized() * speed + _separation() * Game.stat("goat_speed") * 0.6
	velocity = velocity.lerp(desired, 1.0 - exp(-6.0 * delta))
	_walk(delta)


## Walks so that the mouth (not the feet) ends up on `point`, without ever backing up.
func _steer_mouth_to(point: Vector2, speed: float, delta: float) -> void:
	var dx: float = point.x - global_position.x
	if absf(dx) > 6.0:
		facing = signf(dx)
	elif not _can_reach(point, facing):
		facing = -facing
	var offset_x: float = minf(absf(dx), MOUTH_OFFSET.x) * signf(dx)
	var feet_goal: Vector2 = point - Vector2(offset_x, MOUTH_OFFSET.y)
	var to_goal: Vector2 = feet_goal - global_position
	var distance: float = to_goal.length()
	var desired: Vector2 = Vector2.ZERO
	if distance > 2.0:
		desired = to_goal / distance * speed * clampf(distance / 30.0, 0.2, 1.0)
	desired += _separation() * Game.stat("goat_speed") * 0.6
	velocity = velocity.lerp(desired, 1.0 - exp(-6.0 * delta))
	_walk(delta)


## Moves by the current velocity, sliding along obstacles.
func _walk(delta: float) -> void:
	if velocity.length() > 7.0 and absf(velocity.x) > 4.5 and state != State.BARF:
		facing = signf(velocity.x)
	var before: Vector2 = global_position
	if is_player and free_roam_2d:
		global_position = global_position + velocity * delta
	else:
		global_position = field.move(global_position, global_position + velocity * delta)
	if is_player:
		_steps_tally += before.distance_to(global_position) / 10.0


func _can_reach(point: Vector2, face: float) -> bool:
	var feet_x: float = point.x - face * MOUTH_OFFSET.x
	return is_equal_approx(field.clamp_point(Vector2(feet_x, field.center().y)).x, feet_x)


## True when the goat has barely moved for a while despite trying to.
func _is_stuck(delta: float) -> bool:
	_stuck_timer += delta
	if _stuck_timer < 1.5:
		return false
	var moved: float = global_position.distance_to(_stuck_from)
	_stuck_timer = 0.0
	_stuck_from = global_position
	return moved < 4.0 and not is_eating


func _separation() -> Vector2:
	var push: Vector2 = Vector2.ZERO
	if grid == null:
		return push
	for other: Node2D in grid.near(global_position):
		if other == self:
			continue
		var away: Vector2 = global_position - other.global_position
		var distance: float = away.length()
		if distance > 0.01 and distance < PERSONAL_SPACE:
			push += away / distance * (1.0 - distance / PERSONAL_SPACE)
	return push


# --- Eating and barfing ---------------------------------------------------------

func _graze(delta: float, speed_bonus: float) -> void:
	var room: float = my_belly_size() - belly
	if room <= 0.0:
		is_eating = false
		return
	var effective_speed: float = speed_bonus * Game.frenzy_eat_mult() * hat_stat("eat_mult", 1.0) * evo_stat("eat_mult", 1.0)
	var budget: float = minf(Game.stat("eat_rate") * effective_speed * delta, room)
	var effective_weed_bonus: float = _weed_bonus * (1.25 if is_player and Game.total_stars() >= 12 else 1.0)
	var eaten: Vector2 = field.eat(mouth_position(), Game.stat("bite_radius") * hat_stat("radius_mult", 1.0) * evo_stat("radius_mult", 1.0), budget, can_eat_weeds() or evo_tier >= 2, effective_weed_bonus)
	var value_bonus: float = (streak_multiplier() if is_player else _dense_bonus) * hat_stat("value_mult", 1.0) * evo_stat("value_mult", 1.0)
	belly += eaten.x
	belly_value += eaten.y * Game.stat("cud_per_grass") * value_bonus
	_grass_tally += eaten.x
	is_eating = eaten.x > 0.0
	if eaten.x > 0.0:
		Game.discover_flora("meadow_grass", 1.0)
		if can_eat_weeds():
			Game.discover_flora("tough_weed", 2.0)
	# Apples are a bonus snack.
	# Worth `apple_value` spots of this field's grass, so they matter in every field.
	if room > 2.0 * field.grass_height:
		var apple_kind: int = field.eat_apple_near(mouth_position(), 16.0)
		if apple_kind > 0:
			var apple_mult: float = 5.0 if apple_kind == 2 else 1.0
			belly += 2.0 * field.grass_height
			belly_value += Game.stat("apple_value") * apple_mult * field.grass_height * Game.stat("cud_per_grass")
			if apple_kind == 2:
				Game.discover_flora("golden_apple", 2.0)
				Game.trigger_frenzy()
				_say("GOLDEN!", 1.8)
				_hop(200.0)
				Sfx.play("unlock", -6.0, 0.05)
			else:
				Game.discover_flora("orchard_apple", 1.0)
				_say("crunch.", 1.0)
				Sfx.play("munch_1", -10.0, 0.2)
	if is_eating and is_player and randf() < delta * 0.15:
		Game.discover_flora("lucky_clover", 1.0)
		belly_value += Game.stat("eat_rate") * Game.stat("cud_per_grass") * 2.4
		_say("CLOVER! x3", 1.1)
		_hop(118.0)
		Sfx.play("payout", -12.0, 0.12)
	if is_eating and randf() < delta * (3.0 if _chomping else 1.5):
		Sfx.munch()


func _start_barf(trough: Trough) -> void:
	state = State.BARF
	_barf_trough = trough
	_barf_total_time = maxf(0.28, Game.stat("barf_time") / maxf(1.0, hat_stat("barf_speed", 1.0)))
	_barf_timer = _barf_total_time
	_barf_emitted = false
	is_eating = false
	# Ensure the goat is standing squarely on the trough apron!
	if is_instance_valid(trough) and field != null:
		var along: Vector2 = Vector2(0.0, 1.0) if trough.vertical else Vector2(1.0, 0.0)
		var slide_along: float = clampf((global_position - trough.drop_point).dot(along), -26.0, 26.0)
		var apron_spot: Vector2 = field.clamp_point(trough.drop_point + along * slide_along)
		global_position = global_position.lerp(apron_spot, 0.65)
	var dx_tr: float = trough.global_position.x - global_position.x
	if absf(dx_tr) > 1.5:
		facing = signf(dx_tr)
	elif absf(trough.drop_point.x - global_position.x) > 1.5:
		facing = signf(trough.drop_point.x - global_position.x)
	_turn = facing
	_last_facing = facing
	Sfx.play_barf_heave(is_player)


func _process_barf(delta: float) -> void:
	velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-12.0 * delta))
	if is_instance_valid(_barf_trough) and field != null:
		var along: Vector2 = Vector2(0.0, 1.0) if _barf_trough.vertical else Vector2(1.0, 0.0)
		var slide_along: float = clampf((global_position - _barf_trough.drop_point).dot(along), -26.0, 26.0)
		var apron_spot: Vector2 = field.clamp_point(_barf_trough.drop_point + along * slide_along)
		global_position = global_position.move_toward(apron_spot, delta * 65.0)
	_barf_timer -= delta
	var t_prog: float = 1.0 - clampf(_barf_timer / maxf(_barf_total_time, 0.01), 0.0, 1.0)
	if not _barf_emitted and (t_prog >= 0.36 or _barf_timer <= 0.0):
		_barf_emitted = true
		var value: float = belly_value
		var fullness: float = clampf(belly / maxf(my_belly_size(), 1.0), 0.0, 1.0)
		belly = 0.0
		belly_value = 0.0
		_barf_cooldown = 1.8
		_post_barf_walk_timer = 2.6
		barf_count += 1
		var trough: Trough = _barf_trough if is_instance_valid(_barf_trough) else null
		# Ensure visual rig and head pose are synced to the downward heave before emitting barfed!
		_turn = facing
		var pose_now: Dictionary = _barf_pose()
		_head_angle = float(pose_now["head"])
		if _head != null:
			_head.rotation = _head_angle
			_head.position = HEAD_REST + Vector2(0.0, _head_drop)
		if _visual != null:
			_visual.scale = Vector2(VISUAL_SCALE * facing, VISUAL_SCALE)
			_visual.rotation = float(pose_now["lean"]) * facing
		barfed.emit(self, trough, value, fullness)
	if _barf_timer > 0.0:
		return
	state = State.GRAZE
	if not is_player:
		var inward: Vector2 = (field.center() - global_position).normalized()
		velocity = inward * my_speed() * 0.9
		_pick_new_target(true)


func _flush_counters(delta: float) -> void:
	if _grass_tally > 5.0 or (_grass_tally > 0.0 and randf() < delta):
		Game.add_counter("grass", _grass_tally)
		_grass_tally = 0.0
	if _steps_tally > 10.0:
		Game.add_counter("steps", _steps_tally)
		_steps_tally = 0.0


# --- Looks ----------------------------------------------------------------------

func _is_clean_2d() -> bool:
	return get_tree() != null and get_tree().current_scene != null and (get_tree().current_scene.get("zelda_2d_mode") == true)


func _draw() -> void:
	var clean_2d: bool = _is_clean_2d()
	# Soft oval shadow under the goat's feet that shrinks when hopping.
	var flip: float = 1.0 if _turn >= 0.0 else -1.0
	var shrink: float = 1.0 - clampf(_jump / 60.0, 0.0, 0.35)
	draw_set_transform(Vector2(3.0 * flip, 3.0), 0.0, Vector2(1.0, 0.38) * shrink)
	draw_circle(Vector2.ZERO, 22.0 if clean_2d else 28.0, Color(0.14, 0.24, 0.10, 0.20))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if clean_2d:
		if _visual != null and _visual.visible:
			_visual.visible = false
		_draw_clean_vector_goat(flip)
	elif is_player:
		_draw_player_marks()
	if _heart_timer > 0.0:
		var rise: float = (1.4 - _heart_timer) * 20.0
		_draw_heart(Vector2(0.0, -58.0 - rise), Color(0.95, 0.42, 0.55, minf(1.0, _heart_timer)))
	if _bubble_timer > 0.0:
		var font: Font = UiStyle.BOLD_FONT
		var alpha: float = minf(1.0, _bubble_timer * 2.0)
		var size: Vector2 = font.get_string_size(_bubble, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		var box := Rect2(Vector2(-size.x / 2.0 - 8.0, -86.0), Vector2(size.x + 16.0, 22.0))
		draw_rect(Rect2(box.position + Vector2(1.0, 2.0), box.size), Color(0.0, 0.0, 0.0, 0.22 * alpha))
		draw_rect(box, Color(0.99, 0.97, 0.91, 0.96 * alpha))
		draw_rect(box, Color(0.24, 0.18, 0.14, 0.85 * alpha), false, 1.8)
		draw_colored_polygon(PackedVector2Array([Vector2(-4.0, -64.0), Vector2(4.0, -64.0), Vector2(0.0, -58.0)]), Color(0.99, 0.97, 0.91, 0.96 * alpha))
		draw_string(font, Vector2(-size.x / 2.0, -70.0), _bubble, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.22, 0.16, 0.12, alpha))


func _draw_belly_and_name() -> void:
	if _belly_overlay == null:
		return
	if _is_clean_2d():
		return
	var fullness: float = clampf(belly / maxf(my_belly_size(), 1.0), 0.0, 1.0)
	var flip: float = 1.0 if _turn >= 0.0 else -1.0
	var belly_pos := Vector2(-4.0 * flip, -26.0 - _jump + (_body.position.y * VISUAL_SCALE if _body != null else 0.0))
	UiStyle.draw_stomach_at(_belly_overlay, belly_pos, 9.5, fullness, 2.8)

	var disp_name: String = goat_name if goat_name != "" else "Barnaby"
	var font: Font = UiStyle.BOLD_FONT
	var f_sz: int = 12
	var str_w: float = font.get_string_size(disp_name, HORIZONTAL_ALIGNMENT_LEFT, -1, f_sz).x
	var txt_pos := Vector2(-str_w * 0.5, 17.0)
	_belly_overlay.draw_string_outline(font, txt_pos, disp_name, HORIZONTAL_ALIGNMENT_LEFT, -1, f_sz, 5, Color(0.14, 0.10, 0.07, 0.94))
	_belly_overlay.draw_string(font, txt_pos, disp_name, HORIZONTAL_ALIGNMENT_LEFT, -1, f_sz, Color(0.98, 0.95, 0.86))



const CLEAN_GOAT_WHITE_BODY: Texture2D = preload("res://assets/goat/clean_white_body.png")
const CLEAN_GOAT_WHITE_LEGS: Texture2D = preload("res://assets/goat/clean_white_legs.png")
const CLEAN_GOAT_CARAMEL_BODY: Texture2D = preload("res://assets/goat/clean_caramel_body.png")
const CLEAN_GOAT_CARAMEL_LEGS: Texture2D = preload("res://assets/goat/clean_caramel_legs.png")
const CLEAN_GOAT_SPOTTED_BODY: Texture2D = preload("res://assets/goat/clean_spotted_body.png")
const CLEAN_GOAT_SPOTTED_LEGS: Texture2D = preload("res://assets/goat/clean_spotted_legs.png")
const HAT_STRAW_TEX: Texture2D = preload("res://assets/goat/hat_straw.svg")
const HAT_PROPELLER_TEX: Texture2D = preload("res://assets/goat/hat_propeller.svg")

func _draw_rigged_goat_leg(legs_tex: Texture2D, idx: int, hip_x: float, swing: float, base_x: float, base_y: float, base_rot: float, sx: float, sy: float) -> void:
	var ang: float = swing * 0.34 * _move
	var lift: float = -maxf(0.0, swing) * 1.6 * _move
	var hip_local := Vector2(hip_x, -6.5 + lift)
	var world_hip := Vector2(base_x, base_y) + Vector2(hip_local.x * sx, hip_local.y * sy).rotated(base_rot)
	draw_set_transform(world_hip, base_rot + ang * signf(sx), Vector2(sx, sy))
	var src := Rect2(float(idx) * 48.0, 0.0, 48.0, 56.0)
	draw_texture_rect_region(legs_tex, Rect2(Vector2(-6.0, -3.0), Vector2(12.0, 14.0)), src)

func _draw_clean_vector_goat(flip: float) -> void:
	var hop: float = -_jump - absf(sin(_walk_phase)) * 3.0 * _move
	var waddle: float = sin(_walk_phase) * 0.065 * _move
	var walk_sq: float = (absf(sin(_walk_phase)) - 0.5) * 0.045 * _move
	var sc: float = evo_stat("scale") * 0.96
	var chew_w: float = sin(_chew_phase * 2.0) if is_eating else 0.0
	var graze_tilt: float = (0.075 + chew_w * 0.032) if is_eating else 0.0
	var graze_dip: float = (1.5 + chew_w * 0.8) if is_eating else 0.0
	var chew_sq: float = chew_w * 0.025 if is_eating else 0.0
	# Slightly slimmer silhouette (0.88 width, 1.02 height)
	var sx: float = flip * sc * 0.88 * (1.0 + chew_sq - walk_sq)
	var sy: float = sc * 1.02 * (1.0 - chew_sq + walk_sq)
	var base_y: float = hop + graze_dip
	var base_rot: float = (waddle + graze_tilt) * flip

	var body_tex: Texture2D = CLEAN_GOAT_SPOTTED_BODY
	var legs_tex: Texture2D = CLEAN_GOAT_SPOTTED_LEGS
	var hips: Array = [-17.5, -9.75, 2.5, 10.5]
	if coat in ["saanen", "angora", "white"]:
		body_tex = CLEAN_GOAT_WHITE_BODY
		legs_tex = CLEAN_GOAT_WHITE_LEGS
		hips = [-16.75, -10.0, 0.75, 7.75]
	elif coat in ["caramel", "kiko_gold", "alpine", "oberhasli", "golden"]:
		body_tex = CLEAN_GOAT_CARAMEL_BODY
		legs_tex = CLEAN_GOAT_CARAMEL_LEGS
		hips = [-18.75, -11.25, 3.0, 10.75]

	var s_a: float = sin(_walk_phase)
	var s_b: float = sin(_walk_phase + PI)

	# Far legs (indices 1 and 3) behind body
	_draw_rigged_goat_leg(legs_tex, 1, float(hips[1]), s_b, 0.0, base_y, base_rot, sx, sy)
	_draw_rigged_goat_leg(legs_tex, 3, float(hips[3]), s_a, 0.0, base_y, base_rot, sx, sy)

	# Main body & head
	draw_set_transform(Vector2(0.0, base_y), base_rot, Vector2(sx, sy))
	draw_texture_rect(body_tex, Rect2(Vector2(-32.0, -50.0), Vector2(64.0, 56.0)), false)

	var active_hat: String = hat_id if hat_id != "" else ("straw_hat" if coat in ["saanen", "toggenburg"] else ("propeller_cap" if coat == "black" else ""))
	if active_hat == "propeller_cap":
		draw_texture_rect(HAT_PROPELLER_TEX, Rect2(Vector2(-0.5, -46.5), Vector2(21.0, 15.0)), false)
	elif active_hat != "":
		draw_texture_rect(HAT_STRAW_TEX, Rect2(Vector2(-2.5, -45.5), Vector2(25.0, 16.0)), false)

	# Near legs (indices 0 and 2) in front of lower belly
	_draw_rigged_goat_leg(legs_tex, 0, float(hips[0]), s_a, 0.0, base_y, base_rot, sx, sy)
	_draw_rigged_goat_leg(legs_tex, 2, float(hips[2]), s_b, 0.0, base_y, base_rot, sx, sy)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_player_marks() -> void:
	# A warm glowing ring under your goat's feet.
	draw_set_transform(Vector2(4.0, 1.5), 0.0, Vector2(1.0, 0.38))
	draw_arc(Vector2.ZERO, 31.0, 0.0, TAU, 48, Color(0.18, 0.14, 0.08, 0.35), 4.5, true)
	draw_arc(Vector2.ZERO, 31.0, 0.0, TAU, 48, RING_COLOR, 2.4, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var pulse: float = 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.008)
	# Belly full: an arrow to the nearest trough with room.
	var trough: Trough = nearest_trough(true)
	if is_belly_full() and trough != null and state != State.BARF:
		_draw_arrow((trough.drop_point - global_position).normalized(), 48.0, 7.5, Color(ARROW_COLOR, pulse))
	# Keen nose: small arrows to grass you missed, once the field is nearly done.
	if Game.stat("keen_nose") >= 1.0 and field.cleared_fraction() >= 0.9 and not field.is_finished():
		for spot: Vector2 in field.remaining_spots(global_position, 3):
			if spot.distance_to(global_position) > 50.0:
				_draw_arrow((spot - global_position).normalized(), 36.0, 5.5, Color(NOSE_COLOR, pulse * 0.85))
	# Munch streak multiplier.
	if streak_multiplier() > 1.01:
		var text: String = "x%.2f" % streak_multiplier()
		draw_string(UiStyle.BOLD_FONT, Vector2(15.0, -39.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.18, 0.14, 0.10, 0.85))
		draw_string(UiStyle.BOLD_FONT, Vector2(14.0, -40.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1.0, 0.92, 0.55))
	# Floating keycap prompt when an interaction is right in front of you.
	if _bubble_timer <= 0.0 and state != State.BARF:
		var prompt: String = _context_prompt()
		if prompt != "":
			var font: Font = UiStyle.BOLD_FONT
			var p_size: Vector2 = font.get_string_size(prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
			var box := Rect2(Vector2(-p_size.x / 2.0 - 8.0, -86.0), Vector2(p_size.x + 16.0, 22.0))
			draw_rect(Rect2(box.position + Vector2(1.0, 2.0), box.size), Color(0.0, 0.0, 0.0, 0.35))
			draw_rect(box, Color(0.16, 0.24, 0.14, 0.92))
			draw_rect(box, Color(0.95, 0.85, 0.45, 0.9), false, 1.5)
			draw_string(font, Vector2(-p_size.x / 2.0, -70.0), prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.99, 0.96, 0.86))


func _context_prompt() -> String:
	var key: String = Settings.key_name("interact")
	for t: Trough in troughs:
		if not t.ghost and t.is_full() and mouth_position().distance_to(t.drop_point) < 60.0:
			return "[%s] Tip trough" % key
	var in_reach: Trough = _trough_in_reach()
	if in_reach != null and can_barf() and not in_reach.is_full() and Settings.manual_barf:
		return "[%s] Blarf" % key
	if is_instance_valid(field) and field.rock_near(mouth_position(), 28.0) != null:
		if int(Game.stat("headbutt")) > 0:
			return "[%s] Headbutt rock" % key
		return "Needs Headbutt upgrade"
	return ""


func _draw_arrow(direction: Vector2, distance: float, size: float, color: Color) -> void:
	var tip: Vector2 = Vector2(0.0, -22.0) + direction * distance
	var side: Vector2 = direction.orthogonal() * size
	var pts := PackedVector2Array([tip, tip - direction * size * 1.9 + side, tip - direction * size * 1.5, tip - direction * size * 1.9 - side])
	draw_colored_polygon(pts, color)
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(0.18, 0.14, 0.10, color.a * 0.7), 1.6, true)


func _draw_heart(at: Vector2, color: Color) -> void:
	draw_circle(at + Vector2(-3.5, 0.0), 4.2, color)
	draw_circle(at + Vector2(3.5, 0.0), 4.2, color)
	draw_colored_polygon(PackedVector2Array([at + Vector2(-7.5, 1.5), at + Vector2(7.5, 1.5), at + Vector2(0.0, 10.0)]), color)


func _apply_coat(coat_name: String) -> void:
	coat = GoatCoats._normalize_coat_name(coat_name)
	var parts: Dictionary = GoatCoats.get_coat_parts(coat)
	_body.texture = parts["body"]
	_head.texture = parts["head"]
	_jaw.texture = parts["jaw"]
	_blink.texture = parts["blink"]
	for k in _legs.size():
		var leg: Sprite2D = _legs[k]
		leg.texture = parts["leg_far"] if k < 2 else parts["leg_near"]


func _animate(delta: float) -> void:
	var speed: float = velocity.length()
	var barfing: bool = state == State.BARF
	_idle_time += delta
	_move = lerpf(_move, clampf(speed / 40.0, 0.0, 1.0), 1.0 - exp(-8.0 * delta))
	_gallop = lerpf(_gallop, clampf((speed - GALLOP_SPEED) / 120.0, 0.0, 1.0), 1.0 - exp(-4.0 * delta))

	# The stride follows the distance walked, so feet don't skate, with
	# longer strides at speed (and a calm, unhurried top rate for the eye).
	var stride_length: float = STRIDE_BASE + speed * 0.16
	var cycles: float = minf(speed / stride_length, 2.4)
	_walk_phase = fposmod(_walk_phase + cycles * TAU * delta, TAU)

	_animate_turn(delta)
	_animate_jump(delta)

	# Lean into speeding up and slowing down.
	var accel: Vector2 = (velocity - _last_velocity) / maxf(delta, 0.001)
	_last_velocity = velocity
	_lean = lerpf(_lean, clampf(accel.x * facing * 0.0003, -0.1, 0.1), 1.0 - exp(-6.0 * delta))

	# Body: bobs on each footfall when walking, rocks when galloping,
	# breathes when standing, and bulges as the belly fills.
	var walk_bob: float = -absf(sin(_walk_phase)) * 7.0
	var gallop_bob: float = -maxf(0.0, sin(_walk_phase + 1.2)) * 16.0
	var bob: float = lerpf(walk_bob, gallop_bob, _gallop) * _move
	var breathe: float = sin(_idle_time * 2.3) * (1.0 - _move)
	var pitch: float = lerpf(sin(_walk_phase * 2.0) * 0.015, sin(_walk_phase + 0.4) * 0.07, _gallop) * _move
	var fullness: float = clampf(belly / maxf(my_belly_size(), 1.0), 0.0, 1.0)
	var barf: Dictionary = _barf_pose() if barfing else {"head": 0.0, "stretch": 0.0, "lean": 0.0}
	_squash = lerpf(_squash, 0.0, 1.0 - exp(-9.0 * delta))
	var stretch: float = _squash + float(barf["stretch"]) + breathe * 0.012 - bob * 0.002
	_body.position.y = bob
	_body.scale = Vector2(1.0 + 0.14 * fullness - stretch * 0.6, 1.0 + 0.08 * fullness + stretch)
	var flip: float = 1.0 if _turn >= 0.0 else -1.0
	_visual.rotation = (pitch + _lean + float(barf["lean"])) * flip

	_animate_head(delta, bob, barfing, float(barf["head"]))
	_animate_legs(delta)
	_animate_jaw(delta, barfing)
	_animate_blink(delta)

	var turning: float = 1.0 - absf(_turn)
	_visual.scale = Vector2(VISUAL_SCALE * sin(_turn * PI / 2.0), VISUAL_SCALE * (1.0 + 0.07 * turning))
	_visual.position = Vector2(0.0, -_jump)
	_crumbs.emitting = is_eating and not low_detail
	_crumbs.position = Vector2(facing * 36.0, -4.0)
	_crumbs.direction = Vector2(facing, -1.0)
	_dust.emitting = not low_detail and _move > 0.6 and (_gallop > 0.4 or sprint_timer > 0.0) and _jump < 1.0
	_dust.direction = Vector2(-facing, -0.4)


## Turning round: a quick paper-flip with a little hop.
func _animate_turn(delta: float) -> void:
	_turn_hop_wait = maxf(0.0, _turn_hop_wait - delta)
	if facing != _last_facing:
		_last_facing = facing
		if _jump <= 0.5 and not low_detail and _turn_hop_wait <= 0.0:
			_hop(90.0)
			_turn_hop_wait = 0.8
	_turn = move_toward(_turn, facing, delta * 7.0)


## A hop (petting, turning round): a little jump with a squash on landing.
func _hop(strength: float) -> void:
	if _jump > 0.5:
		return
	_jump_speed = strength
	_squash = 0.08


func _animate_jump(delta: float) -> void:
	if _jump <= 0.0 and _jump_speed <= 0.0:
		return
	_jump_speed -= 1100.0 * delta
	_jump += _jump_speed * delta
	if _jump <= 0.0:
		_jump = 0.0
		if _jump_speed < -60.0:
			_squash = -0.12  # Landing squash.
		_jump_speed = 0.0


## The barf, in three beats: rear back and wind up, visceral abdominal heave forward, recover.
func _barf_pose() -> Dictionary:
	var t: float = 1.0 - clampf(_barf_timer / maxf(Game.stat("barf_time"), 0.01), 0.0, 1.0)
	if t < 0.35:
		var a: float = _ease_out(t / 0.35)
		return {"head": -0.44 * a, "stretch": 0.14 * a, "lean": -0.10 * a}
	if t < 0.65:
		var h: float = _ease_out((t - 0.35) / 0.30)
		var shudder: float = sin(t * 115.0) * 0.045
		return {"head": lerpf(-0.44, 0.85, h) + shudder, "stretch": lerpf(0.14, -0.18, h) + shudder * 0.5, "lean": lerpf(-0.10, 0.14, h)}
	var r: float = _ease_out((t - 0.65) / 0.35)
	return {"head": lerpf(0.85, 0.15, r), "stretch": lerpf(-0.18, 0.0, r), "lean": lerpf(0.14, 0.0, r)}


## The head lags a touch behind the body and overshoots a little (a spring),
## dips to graze, nods while walking, and looks about when idle.
func _animate_head(delta: float, bob: float, barfing: bool, barf_head: float) -> void:
	var target: float
	var standing: bool = _move < 0.2 and not is_eating and not barfing
	if standing:
		_look_timer -= delta
		if _look_timer <= 0.0:
			_look_timer = randf_range(1.6, 4.5)
			_look = [-0.28, -0.12, 0.0, 0.12].pick_random()
	else:
		_look = 0.0
	if barfing:
		target = barf_head
		_head_angle = barf_head
		_head_spin = 0.0
	elif is_eating:
		var nibble: float = 8.0 if _chomping else 5.0
		target = 0.5 + sin(_chew_phase * nibble * 0.25) * 0.06
	else:
		target = _look + sin(_walk_phase * 2.0 + 0.6) * 0.05 * _move
	var stiffness: float = 260.0 if barfing else 150.0
	_head_spin += (target - _head_angle) * stiffness * delta
	_head_spin *= exp(-13.0 * delta)
	_head_angle += _head_spin * delta
	_head.rotation = _head_angle
	# The head follows the body's bob a moment late.
	_head_drop_speed += (bob * 0.9 - _head_drop) * 220.0 * delta
	_head_drop_speed *= exp(-16.0 * delta)
	_head_drop += _head_drop_speed * delta
	_head.position = HEAD_REST + Vector2(0.0, _head_drop)


## Legs swing from the hip and lift on the way forward. Walking moves
## diagonal pairs together; galloping bounds back legs, then front legs.
func _animate_legs(delta: float) -> void:
	var swing: float = lerpf(0.36, 0.62, _gallop) * _move
	var lift: float = lerpf(9.0, 15.0, _gallop) * _move
	for k in _legs.size():
		var leg: Sprite2D = _legs[k]
		var phase: float = _walk_phase + lerpf(float(WALK_OFFSETS[k]), float(GALLOP_OFFSETS[k]), _gallop)
		var goal: float = sin(phase) * swing
		leg.rotation = lerp_angle(leg.rotation, goal, 1.0 - exp(-24.0 * delta))
		var raise: float = maxf(0.0, -cos(phase)) * lift
		leg.position = (_leg_base[k] as Vector2) + Vector2(0.0, -raise + _body.position.y * 0.35)


## Chewing grinds side to side. Bored goats unhurriedly chew their cud even when strolling or standing about.
func _animate_jaw(delta: float, barfing: bool) -> void:
	if barfing:
		var jaw_quiver: float = sin(_idle_time * 38.0) * 1.2
		_jaw.position = _jaw.position.lerp(Vector2(2.2, 9.2 + jaw_quiver), 1.0 - exp(-18.0 * delta))
		return
	_chew_phase += delta * (15.0 if _chomping else (10.5 if is_eating else 4.2))
	var amp: float = 2.2 if is_eating else 1.35
	_jaw.position = Vector2(sin(_chew_phase) * amp, (0.5 + 0.5 * sin(_chew_phase * 2.0)) * (amp * 0.75))


func _animate_blink(delta: float) -> void:
	if low_detail:
		return
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink.visible = not _blink.visible
		if _blink.visible:
			_blink_timer = 0.12
		else:
			# Now and then, a slow double blink.
			_blink_timer = 0.16 if randf() < 0.18 else randf_range(2.5, 6.5)


func _make_dust() -> void:
	_dust = CPUParticles2D.new()
	_dust.emitting = false
	_dust.amount = 10
	_dust.lifetime = 0.55
	_dust.local_coords = false
	_dust.position = Vector2(0.0, -2.0)
	_dust.spread = 28.0
	_dust.gravity = Vector2(0.0, -24.0)
	_dust.initial_velocity_min = 18.0
	_dust.initial_velocity_max = 42.0
	_dust.scale_amount_min = 3.0
	_dust.scale_amount_max = 6.5
	var fade := Gradient.new()
	fade.set_color(0, Color(0.86, 0.76, 0.58, 0.55))
	fade.set_color(1, Color(0.86, 0.76, 0.58, 0.0))
	_dust.color_ramp = fade
	add_child(_dust)
	move_child(_dust, 0)


func _ease_out(t: float) -> float:
	var c: float = clampf(t, 0.0, 1.0)
	return 1.0 - (1.0 - c) * (1.0 - c)
