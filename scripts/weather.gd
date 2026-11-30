## Time of day, weather, drifting cumulus cloud shadows across the world, and
## ambient meadow particles.
##
## A full day takes 8 minutes: morning, a long bright day, a warm dusk and a
## soft blue night (never too dark to play). Every so often it rains.
class_name Weather
extends Node

const DAY_LENGTH: float = 480.0

var raining: bool = false

var _world_tint: CanvasModulate
var _background_tint: CanvasModulate
var _clouds: CloudShadows
var _rain: CPUParticles2D
var _motes: CPUParticles2D
var _time: float = DAY_LENGTH * 0.25
var _rain_timer: float = 90.0
var _sky := Gradient.new()


## World-space drifting cumulus cloud shadows that glide across the pasture,
## trees, barn, and goats. Rendered via a fragment shader so each multi-puff
## cumulus cloud is a single unified silhouette with feather-soft edges and
## zero overlapping circle seams.
class CloudShadows extends Node2D:
	var shade_alpha: float = 1.0
	var _mat: ShaderMaterial

	func _ready() -> void:
		z_index = 25
		var rect := ColorRect.new()
		rect.position = Vector2(-2800.0, -2200.0)
		rect.size = Vector2(6800.0, 5400.0)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var shader := Shader.new()
		shader.code = """
shader_type canvas_item;

uniform float shade_alpha = 1.0;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

// Smooth minimum of two distances so cloud puffs merge into one seamless silhouette.
float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

// Evaluates a single fluffy cumulus cloud centered at `center` in cell space.
float cumulus_sdf(vec2 p, float seed) {
	// Gently tilted, wide cumulus aspect ratio.
	float ang = -0.10 + (seed - 0.5) * 0.12;
	float ca = cos(ang);
	float sa = sin(ang);
	vec2 q = vec2(ca * p.x - sa * p.y, sa * p.x + ca * p.y);
	q.y *= 1.32;

	// 5 classic cumulus puffs merged with smooth union (`smin`):
	// tall central dome, left/right shoulder domes, and wide flat-ish base puffs.
	float d = length(q - vec2(0.0, -0.05)) - 0.19;
	d = smin(d, length(q - vec2(-0.16, 0.02)) - 0.145, 0.08);
	d = smin(d, length(q - vec2(0.17, 0.01)) - 0.15, 0.08);
	d = smin(d, length(q - vec2(-0.27, 0.08)) - 0.11, 0.07);
	d = smin(d, length(q - vec2(0.28, 0.07)) - 0.115, 0.07);
	return d;
}

void fragment() {
	// Drift lazily across the pasture from upper-left to lower-right.
	vec2 drift = world_pos - vec2(26.0, 8.5) * TIME;
	// Subtle organic edge billow so cloud rims feel fluffy and alive.
	float fluff = (noise(drift * 0.018 + vec2(TIME * 0.08, 0.0)) - 0.5) * 0.032
		+ (noise(drift * 0.045) - 0.5) * 0.015;

	vec2 grid_scale = vec2(780.0, 560.0);
	vec2 uv = drift / grid_scale;
	vec2 base_cell = floor(uv);
	float min_d = 10.0;

	for (int dy = -1; dy <= 1; dy++) {
		for (int dx = -1; dx <= 1; dx++) {
			vec2 cid = base_cell + vec2(float(dx), float(dy));
			float rnd = hash(cid);
			// Spawn a cloud in ~72% of sky cells.
			if (rnd < 0.28) {
				continue;
			}
			float rnd2 = hash(cid + vec2(13.7, 29.1));
			vec2 center = cid + vec2(0.22 + rnd * 0.56, 0.22 + rnd2 * 0.56);
			float size_scale = 0.85 + rnd2 * 0.35;
			float d = cumulus_sdf((uv - center) / size_scale, rnd) * size_scale;
			min_d = min(min_d, d);
		}
	}

	float d_fluffed = min_d + fluff;
	// Velvety penumbra outer edge + slightly deeper umbra core, with zero internal seams.
	float outer = 1.0 - smoothstep(-0.02, 0.065, d_fluffed);
	float core = 1.0 - smoothstep(-0.14, -0.02, d_fluffed);
	float alpha = (outer * 0.22 + core * 0.11) * shade_alpha;
	COLOR = vec4(0.04, 0.10, 0.16, alpha);
}
"""
		_mat = ShaderMaterial.new()
		_mat.shader = shader
		rect.material = _mat
		add_child(rect)

	func _process(_delta: float) -> void:
		if _mat != null:
			_mat.set_shader_parameter("shade_alpha", shade_alpha)


## `world` is the main scene (its canvas holds the field and goats);
## `background_layer` is the meadow behind it.
func setup(world: Node, background_layer: CanvasLayer) -> void:
	_sky.offsets = PackedFloat32Array([0.0, 0.18, 0.28, 0.72, 0.82, 0.92, 1.0])
	_sky.colors = PackedColorArray([
		Color(0.76, 0.80, 0.95), Color(1.0, 0.90, 0.82), Color(1.0, 1.0, 0.98),
		Color(1.0, 1.0, 0.98), Color(1.0, 0.88, 0.76), Color(0.76, 0.80, 0.95), Color(0.76, 0.80, 0.95),
	])
	_world_tint = CanvasModulate.new()
	world.add_child(_world_tint)
	_background_tint = CanvasModulate.new()
	background_layer.add_child(_background_tint)

	_clouds = CloudShadows.new()
	world.add_child(_clouds)

	var fx_layer := CanvasLayer.new()
	fx_layer.layer = 5
	add_child(fx_layer)

	# Ambient floating dandelion seeds / golden fireflies.
	_motes = CPUParticles2D.new()
	var mote_img := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
	for y in 12:
		for x in 12:
			var d: float = Vector2(x - 5.5, y - 5.5).length() / 5.5
			var a: float = clampf(1.0 - d * d, 0.0, 1.0)
			mote_img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a * a))
	_motes.texture = ImageTexture.create_from_image(mote_img)
	_motes.position = Vector2(640.0, 360.0)
	_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_motes.emission_rect_extents = Vector2(680.0, 380.0)
	_motes.direction = Vector2(1.0, -0.3)
	_motes.spread = 65.0
	_motes.gravity = Vector2(3.0, -2.0)
	_motes.initial_velocity_min = 8.0
	_motes.initial_velocity_max = 22.0
	_motes.lifetime = 5.5
	_motes.amount = 24
	_motes.scale_amount_min = 0.45
	_motes.scale_amount_max = 0.95
	var mote_ramp := Gradient.new()
	mote_ramp.offsets = PackedFloat32Array([0.0, 0.25, 0.75, 1.0])
	mote_ramp.colors = PackedColorArray([
		Color(1.0, 0.98, 0.84, 0.0),
		Color(1.0, 0.98, 0.84, 0.55),
		Color(1.0, 0.96, 0.76, 0.55),
		Color(1.0, 0.96, 0.76, 0.0),
	])
	_motes.color_ramp = mote_ramp
	_motes.emitting = true
	fx_layer.add_child(_motes)

	_rain = CPUParticles2D.new()
	var drop := Image.create_empty(2, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		var a: float = sin(float(y) / 15.0 * PI)
		drop.set_pixel(0, y, Color(1.0, 1.0, 1.0, a))
		drop.set_pixel(1, y, Color(1.0, 1.0, 1.0, a))
	_rain.texture = ImageTexture.create_from_image(drop)
	_rain.position = Vector2(640.0, -30.0)
	_rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_rain.emission_rect_extents = Vector2(760.0, 10.0)
	_rain.direction = Vector2(0.18, 1.0)
	_rain.spread = 2.0
	_rain.gravity = Vector2.ZERO
	_rain.initial_velocity_min = 620.0
	_rain.initial_velocity_max = 760.0
	_rain.lifetime = 1.3
	_rain.amount = 220
	_rain.particle_flag_align_y = true
	_rain.color = Color(0.84, 0.90, 1.0, 0.42)
	_rain.emitting = false
	fx_layer.add_child(_rain)


func _process(delta: float) -> void:
	_time += delta
	var day_t: float = fposmod(_time, DAY_LENGTH) / DAY_LENGTH
	var tint: Color = _sky.sample(day_t)
	if raining:
		tint = tint * Color(0.86, 0.88, 0.94)
	_world_tint.color = _world_tint.color.lerp(tint, 1.0 - exp(-1.5 * delta))
	_background_tint.color = _world_tint.color
	var is_night: bool = day_t < 0.18 or day_t >= 0.88
	if _clouds != null:
		_clouds.shade_alpha = 0.35 if (raining or is_night) else 1.0
	if _motes != null:
		_motes.emitting = not raining
		_motes.color = Color(0.95, 1.0, 0.55, 0.85) if is_night else Color(1.0, 0.99, 0.90, 0.65)

	_rain_timer -= delta
	if _rain_timer <= 0.0:
		if raining:
			_set_rain(false)
			_rain_timer = randf_range(90.0, 200.0)
		elif randf() < 0.35:
			_set_rain(true)
			_rain_timer = randf_range(40.0, 80.0)
		else:
			_rain_timer = randf_range(60.0, 120.0)


## "Morning", "Day", "Evening" or "Night", for the HUD.
func time_of_day() -> String:
	var t: float = fposmod(_time, DAY_LENGTH) / DAY_LENGTH
	if t < 0.18 or t >= 0.9:
		return "Night"
	if t < 0.3:
		return "Morning"
	if t < 0.75:
		return "Day"
	return "Evening"


func _set_rain(on: bool) -> void:
	raining = on
	_rain.emitting = on
	Game.weather_regrow = 3.0 if on else 1.0
	Sfx.set_rain(on)
