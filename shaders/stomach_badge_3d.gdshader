shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled;

uniform float fill_ratio : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	// Keep world scale while billboarding toward camera
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(INV_VIEW_MATRIX[0].xyz) * s.x, 0.0),
		vec4(normalize(INV_VIEW_MATRIX[1].xyz) * s.y, 0.0),
		vec4(normalize(INV_VIEW_MATRIX[2].xyz) * s.z, 0.0),
		MODEL_MATRIX[3]
	);
}

float sd_capsule(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

void fragment() {
	// UV in [-1, 1], with y pointing up
	vec2 p = vec2(UV.x * 2.0 - 1.0, (1.0 - UV.y) * 2.0 - 1.0);

	// J-shaped goat stomach silhouette: upper rumen pouch + curved lower abomasum + top-left cardia tube
	float d_upper = length((p - vec2(0.08, 0.14)) * vec2(0.94, 1.06)) - 0.48;
	float d_lower = length((p - vec2(-0.08, -0.28)) * vec2(0.96, 1.16)) - 0.41;
	float d_pylorus = sd_capsule(p, vec2(-0.18, -0.32), vec2(-0.54, -0.09), 0.20);
	float d_cardia = sd_capsule(p, vec2(-0.11, 0.40), vec2(-0.32, 0.74), 0.15);

	float d = smin(d_upper, d_lower, 0.26);
	d = smin(d, d_pylorus, 0.16);
	d = smin(d, d_cardia, 0.13);

	// Outer cream contrast rim + bold dark stroke outline so it pops on any goat belly coat
	if (d > 0.13) {
		discard;
	}

	vec3 halo_col = vec3(0.98, 0.94, 0.84);
	vec3 outline_col = vec3(0.10, 0.06, 0.03);
	vec3 empty_col = vec3(0.95, 0.90, 0.80);

	// Liquid level from bottom (-0.70) to top (+0.68) with gentle slosh wave
	float wave = sin(p.x * 5.5 + TIME * 3.8) * 0.032 * step(0.02, fill_ratio) * step(fill_ratio, 0.98);
	float fill_y = mix(-0.70, 0.68, clamp(fill_ratio, 0.0, 1.0)) + wave;

	vec3 cud_low = vec3(0.38, 0.64, 0.24);
	vec3 cud_high = vec3(0.56, 0.82, 0.34);
	vec3 full_gold = vec3(0.95, 0.75, 0.24);
	vec3 liquid_col = mix(cud_low, cud_high, clamp((p.y + 0.70) / 1.35, 0.0, 1.0));
	liquid_col = mix(liquid_col, full_gold, smoothstep(0.92, 1.0, fill_ratio));

	// Foam meniscus line at top of liquid
	float in_liquid = smoothstep(fill_y + 0.025, fill_y - 0.025, p.y);
	float meniscus = smoothstep(0.055, 0.0, abs(p.y - fill_y)) * step(0.03, fill_ratio) * step(fill_ratio, 0.97);
	vec3 inner_col = mix(empty_col, liquid_col, in_liquid);
	inner_col = mix(inner_col, vec3(0.88, 0.97, 0.70), meniscus * 0.75);

	// Soft inner wall shading
	float wall_shade = smoothstep(-0.30, -0.08, d);
	inner_col *= mix(1.0, 0.85, wall_shade);

	// Bold dark stroke outline (-0.11 to +0.04) + crisp outer cream rim (+0.04 to +0.13)
	float stroke_mask = smoothstep(-0.12, -0.07, d);
	float halo_mask = smoothstep(0.03, 0.06, d);
	vec3 col = mix(inner_col, outline_col, stroke_mask);
	col = mix(col, halo_col, halo_mask);
	ALBEDO = col;
}
