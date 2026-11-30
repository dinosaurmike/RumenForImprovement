// Storybook cel-shaded pasture shader:
// - 9-tap Gaussian-smoothed grass contours so the 100x70 cell grid never shows
//   jagged 8px diamond/stair-step artifacts.
// - Warm, sunny Honey-Biscuit & Clover-Sprout grazed floor (bright, cozy, and
//   distinct from the uncut emerald meadow, with zero perimeter glow).
// - Vibrant, clean cel-shaded emerald turf with swaying 3-blade tufts, daisies,
//   and a crisp rounded 3D turf lip.
shader_type canvas_item;

uniform vec2 map_size = vec2(100.0, 70.0);
uniform sampler2D terrain_map : filter_linear;
uniform float highlight = 0.0;
uniform bool colorblind = false;
uniform vec4 grass_light : source_color = vec4(0.55, 0.76, 0.37, 1.0);
uniform vec4 grass_dark : source_color = vec4(0.49, 0.70, 0.32, 1.0);
uniform vec4 dense_light : source_color = vec4(0.48, 0.70, 0.34, 1.0);
uniform vec4 dense_dark : source_color = vec4(0.42, 0.64, 0.29, 1.0);
uniform vec4 stubble_color : source_color = vec4(0.74, 0.84, 0.61, 1.0);
uniform vec4 dirt_light : source_color = vec4(0.77, 0.86, 0.65, 1.0);
uniform vec4 dirt_dark : source_color = vec4(0.72, 0.82, 0.59, 1.0);
uniform vec4 weed_light : source_color = vec4(0.35, 0.54, 0.42, 1.0);
uniform vec4 weed_dark : source_color = vec4(0.23, 0.39, 0.31, 1.0);
uniform vec4 thistle_color : source_color = vec4(0.78, 0.55, 0.78, 1.0);
uniform vec4 water_light : source_color = vec4(0.48, 0.70, 0.78, 1.0);
uniform vec4 water_dark : source_color = vec4(0.30, 0.50, 0.62, 1.0);
uniform vec4 sand_color : source_color = vec4(0.90, 0.83, 0.66, 1.0);
uniform vec4 glow_color : source_color = vec4(0.95, 0.86, 0.44, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

// 9-tap Gaussian smoothing over the cell map so bite contours are rounded and
// organic rather than 8px bilinear diamonds.
vec4 sample_map_smooth(sampler2D tex, vec2 uv, vec2 inv_size) {
	vec2 r = inv_size * 0.72;
	vec4 c = texture(tex, uv) * 0.28;
	c += texture(tex, uv + vec2(r.x, 0.0)) * 0.11;
	c += texture(tex, uv - vec2(r.x, 0.0)) * 0.11;
	c += texture(tex, uv + vec2(0.0, r.y)) * 0.11;
	c += texture(tex, uv - vec2(0.0, r.y)) * 0.11;
	c += texture(tex, uv + vec2(r.x, r.y)) * 0.07;
	c += texture(tex, uv + vec2(-r.x, r.y)) * 0.07;
	c += texture(tex, uv + vec2(r.x, -r.y)) * 0.07;
	c += texture(tex, uv + vec2(-r.x, -r.y)) * 0.07;
	return c;
}

// Evaluates scattered, crisp 3-blade grass tufts across the uncut meadow.
vec3 eval_grass_tufts(vec2 cell, float time) {
	vec2 grid = cell * 0.28;
	vec2 base_id = floor(grid);
	float best_h = 0.0;
	float best_mask = 0.0;
	float root_shadow = 0.0;

	for (int dy = -1; dy <= 1; dy++) {
		for (int dx = -1; dx <= 1; dx++) {
			vec2 id = base_id + vec2(float(dx), float(dy));
			float rnd = hash(id);
			if (rnd < 0.34) {
				continue;
			}
			float rnd2 = hash(id + vec2(19.3, 7.1));
			vec2 root = id + vec2(0.20 + fract(rnd * 7.13) * 0.60, 0.25 + rnd2 * 0.55);
			vec2 rel = grid - root;

			float r_dist = length(vec2(rel.x * 1.3, (rel.y - 0.03) * 3.2));
			root_shadow = max(root_shadow, 1.0 - smoothstep(0.06, 0.22, r_dist));

			float tuft_h = 0.52 + rnd2 * 0.18;
			float h = -rel.y / tuft_h;
			if (h > 0.0 && h < 1.05) {
				float wave = sin(id.x * 0.24 + id.y * 0.11 - time * 1.55 + rnd * 1.4) * 0.5 + 0.5;
				float gust = pow(smoothstep(0.54, 0.96, wave), 1.7);
				float flutter = gust * (0.85 + 0.15 * sin(time * 5.0 + rnd * 6.28));
				float bend = flutter * 0.16 * h * h;

				for (int b = -1; b <= 1; b++) {
					float side = float(b);
					float blade_len = 1.0 - abs(side) * 0.18;
					float bh = h / blade_len;
					if (bh > 0.0 && bh < 1.0) {
						float splay = side * (0.14 + 0.04 * rnd2) * (0.15 + 0.85 * bh);
						float curve = side * 0.04 * bh * bh;
						float center_x = splay + curve + bend;
						float half_w = 0.075 * (1.0 - bh * 0.78);
						float dist_x = abs(rel.x - center_x);
						float mask = 1.0 - smoothstep(half_w * 0.35, half_w, dist_x);
						if (mask > 0.01) {
							float shade = clamp(bh * (0.88 + 0.12 * rnd) + gust * 0.10 * bh, 0.0, 1.0);
							if (mask > best_mask || shade > best_h) {
								best_h = mix(best_h, shade, mask);
								best_mask = max(best_mask, mask);
							}
						}
					}
				}
			}
		}
	}
	return vec3(best_h, best_mask, root_shadow);
}

void fragment() {
	vec2 inv_size = 1.0 / map_size;
	vec2 cell = UV * map_size;
	vec4 map = sample_map_smooth(TEXTURE, UV, inv_size);
	vec4 terrain = texture(terrain_map, UV);
	float g = map.r;
	float weedy = smoothstep(0.30, 0.70, map.g);
	float lush = smoothstep(0.18, 0.38, map.b) * (1.0 - smoothstep(0.7, 0.9, map.b));
	float bed = smoothstep(0.7, 0.9, map.b);
	float n = noise(cell * 0.22);
	float med = noise(cell * 0.65);
	float fine = noise(cell * 2.2);
	float cb = colorblind ? 1.0 : 0.0;

	// 1. GRAZED MEADOW FLOOR: Crisp sage-green manicured lawn with bold diagonal mower stripes
	//    plus a soft warm-tan dirt apron right outside the Barn doorway that fades smoothly into grass!
	float stripe_band = fract((cell.x - cell.y) * 0.065);
	float mow_stripe = smoothstep(0.48, 0.50, stripe_band) - smoothstep(0.98, 1.0, stripe_band);
	vec3 ground = mix(vec3(0.64, 0.75, 0.50), vec3(0.73, 0.82, 0.58), mow_stripe);
	vec2 door_uv = (UV - vec2(0.50, 0.03)) * vec2(1.0, 1.35);
	float apron = 1.0 - smoothstep(0.05, 0.16, length(door_uv));
	ground = mix(ground, vec3(0.89, 0.77, 0.52), apron * 0.92);

	// 2. SMOOTH, ORGANIC CEL-SHADED UNCUT GRASS CONTOUR & 2-TONE 3D TURF LIP
	vec3 tuft_info = eval_grass_tufts(cell, TIME);
	float blade_h = tuft_info.x;
	float blade_mask = tuft_info.y;
	float root_shadow = tuft_info.z;

	// Gentle low-frequency organic scallop along the grass edge (no pixelated high-freq noise!)
	float scallop = (noise(cell * 0.85) - 0.5) * 0.08;
	float shaped = g + scallop;
	float above_g = sample_map_smooth(TEXTURE, UV - vec2(0.0, 0.85 * inv_size.y), inv_size).r + scallop;
	float above_half = sample_map_smooth(TEXTURE, UV - vec2(0.0, 0.42 * inv_size.y), inv_size).r + scallop;

	float top_mask = smoothstep(0.44, 0.50, shaped);
	float cliff_mask = smoothstep(0.44, 0.50, above_g) * (1.0 - top_mask);
	float upper_cliff = smoothstep(0.44, 0.50, above_half) * (1.0 - top_mask);

	// Subtle, warm shadow right under the turf lip
	ground *= 1.0 - cliff_mask * 0.12;

	// 3. CLEAN SUNLIT SPRING-GREEN TURF + CRISP 3-BLADE TUFTS
	vec3 base_turf = vec3(0.57, 0.76, 0.36);
	vec3 blade_col = vec3(0.38, 0.58, 0.24);
	vec3 grass = mix(base_turf, blade_col, blade_mask * 0.82);

	// Dense grass: slightly richer spring clover green (no muddy blotches).
	vec3 lush_base = vec3(0.53, 0.73, 0.34);
	vec3 lush_blade = vec3(0.35, 0.55, 0.22);
	vec3 lush_color = mix(lush_base, lush_blade, blade_mask * 0.82);
	grass = mix(grass, lush_color, lush);

	// Twinkling golden dewdrops on dense clover patches
	vec2 spark_cell = floor(cell * 0.65);
	float spark_pick = step(0.90, hash(spark_cell + vec2(3.1, 1.7)));
	float twinkle = pow(max(0.0, sin(TIME * 2.0 + hash(spark_cell) * 6.28)), 10.0);
	float spark_dot = 1.0 - smoothstep(0.0, 0.20, length(fract(cell * 0.65) - 0.5));
	grass += vec3(0.98, 0.94, 0.72) * spark_pick * twinkle * spark_dot * lush * 0.65;
	float dots = 1.0 - smoothstep(0.12, 0.2, length(fract(cell * 1.5) - 0.5));
	grass = mix(grass, grass * 1.25, dots * lush * cb);

	// Weeds: lush Ghibli eucalyptus-teal bramble cushions with soft rim & dusty lavender thistles.
	float spikes = noise(vec2(cell.x * 1.4, cell.y * 0.9)) * 0.6 + noise(cell * 0.8) * 0.4;
	vec3 weed_color = mix(weed_dark.rgb, weed_light.rgb, smoothstep(0.22, 0.78, max(spikes, blade_h * blade_mask)));
	float weed_rim = smoothstep(0.28, 0.42, map.g) * (1.0 - smoothstep(0.42, 0.62, map.g));
	weed_color = mix(weed_color, vec3(0.46, 0.66, 0.50), weed_rim * 0.42);
	float stripes = step(0.5, fract((cell.x + cell.y) * 0.5));
	weed_color *= mix(1.0, 0.72, stripes * cb);
	grass = mix(grass, weed_color, weedy);

	// Crisp bright yellow dandelions & white clover (readable 2x size matching mockup)
	vec2 flower_cell = floor(cell * 0.28);
	float pick = hash(flower_cell + vec2(7.0, 3.0));
	float chance = mix(mix(mix(0.78, 0.65, lush), 0.50, weedy), 0.26, bed);
	if (pick > chance) {
		vec2 jitter = vec2(hash(flower_cell + vec2(1.3, 0.0)), hash(flower_cell + vec2(0.0, 2.7)));
		float fl_wave = sin(flower_cell.x * 0.25 + flower_cell.y * 0.12 - TIME * 1.55 + pick * 3.14) * 0.5 + 0.5;
		float nod = pow(smoothstep(0.56, 0.96, fl_wave), 1.8) * 0.05;
		vec2 center = (flower_cell + 0.24 + 0.52 * jitter) / 0.28 + vec2(nod, 0.0);
		vec2 d = cell - center;
		float dist = length(d);
		float angle = atan(d.y, d.x) + hash(flower_cell) * 6.28;
		float petal_radius = 0.42 + 0.12 * cos(angle * 5.0);
		float petal = 1.0 - smoothstep(petal_radius - 0.08, petal_radius + 0.05, dist);
		float heart = 1.0 - smoothstep(0.12, 0.20, dist);
		float hue = hash(flower_cell + vec2(9.0, 4.0));
		vec3 petal_color = hue > 0.42 ? vec3(0.98, 0.85, 0.20) : vec3(0.99, 0.99, 0.96);
		grass = mix(grass, petal_color, petal);
		grass = mix(grass, vec3(0.94, 0.72, 0.14), heart * step(0.42, hue));
	}

	// Clean lineless soft grass edge (no muddy brown cliff lip)
	vec3 cliff_col = mix(grass_dark.rgb, grass_light.rgb, 0.35);
	vec3 color = ground;
	color = mix(color, cliff_col, cliff_mask * 0.45);
	color = mix(color, grass, top_mask);

	// Sand bunkers.
	float sand = smoothstep(0.35, 0.62, terrain.g);
	float sand_inner = smoothstep(0.55, 0.82, terrain.g);
	vec3 sand_col = sand_color.rgb * (0.95 + fine * 0.06);
	sand_col = mix(sand_col * 0.92, sand_col * 1.03, sand_inner);
	color = mix(color, sand_col, sand);

	// Storybook water with shoreline foam and ripples.
	float water = smoothstep(0.44, 0.58, terrain.r);
	float deep_water = smoothstep(0.62, 0.88, terrain.r);
	float shore = smoothstep(0.18, 0.44, terrain.r) * (1.0 - water);
	float ripple_a = sin(cell.x * 0.65 + TIME * 1.3 + sin(cell.y * 0.45 + TIME * 0.7) * 1.8) * 0.5 + 0.5;
	float ripple_b = sin(cell.y * 0.8 - TIME * 1.1 + cos(cell.x * 0.5 + TIME * 0.5) * 1.5) * 0.5 + 0.5;
	float ripple = ripple_a * 0.6 + ripple_b * 0.4;
	vec3 shallow_col = vec3(0.42, 0.80, 0.86);
	vec3 water_col = mix(shallow_col, mix(water_dark.rgb, water_light.rgb, ripple * 0.65 + n * 0.35), deep_water);
	float foam_wave = terrain.r + 0.035 * sin(cell.x * 0.9 + cell.y * 0.7 + TIME * 2.4);
	float foam = smoothstep(0.45, 0.51, foam_wave) * (1.0 - smoothstep(0.52, 0.59, foam_wave));
	water_col = mix(water_col, vec3(0.96, 0.99, 1.0), foam * 0.75);
	water_col += vec3(0.95, 0.98, 1.0) * smoothstep(0.84, 0.93, ripple) * 0.24;
	color = mix(color, sand_color.rgb * 0.95, shore);
	color = mix(color, water_col, water);

	// Missed spots glow once the field is nearly cleared.
	float pulse = 0.5 + 0.5 * sin(TIME * 4.0);
	color = mix(color, glow_color.rgb, highlight * smoothstep(0.2, 0.6, map.a) * (0.32 + 0.35 * pulse));

	COLOR = vec4(color, 1.0);
}
