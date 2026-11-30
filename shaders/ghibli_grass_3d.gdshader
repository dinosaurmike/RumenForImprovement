shader_type spatial;
render_mode cull_disabled, unshaded;

// Instance custom data:
// INSTANCE_CUSTOM.r = grass height ratio (0.0 = eaten down to stubble, 1.0 = tall lush grass)
// INSTANCE_CUSTOM.g = type (0.0 = normal sage grass, 0.5 = dense clover, 1.0 = weed bramble)
// INSTANCE_CUSTOM.b = random phase / flower tint
varying float v_height_ratio;
varying float v_kind;
varying float v_seed;
varying float v_blade_y;

void vertex() {
	v_height_ratio = INSTANCE_CUSTOM.r;
	v_kind = INSTANCE_CUSTOM.g;
	v_seed = INSTANCE_CUSTOM.b;
	v_blade_y = clamp(VERTEX.y / 1.06, 0.0, 1.0);

	// Crisp, unmistakable before/after mowed contrast:
	// Uncut meadow grass stands tall (~1.06m); grazed/mowed cells drop to flat golden stubble!
	float mowed_curve = smoothstep(0.14, 0.42, v_height_ratio);
	float h_scale = mix(0.035, 1.0 + 0.22 * step(0.35, v_kind), mowed_curve);
	VERTEX.y *= h_scale;
	VERTEX.xz *= mix(0.45, 1.0, smoothstep(0.05, 0.30, v_height_ratio));

	// Gentle Ghibli rolling wind wave across the tall thin meadow blades
	vec3 world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(world_p.x * 0.38 + world_p.z * 0.24 - TIME * 1.85 + v_seed * 6.28) * 0.22;
	float gust = pow(max(0.0, sin(world_p.x * 0.19 - TIME * 1.25 + v_seed * 3.14)), 2.0) * 0.18;
	float sway = (wind + gust) * v_blade_y * v_blade_y * mowed_curve;
	VERTEX.x += sway;
	VERTEX.z += sway * 0.45;
}

void fragment() {
	// Cozy Studio Ghibli gouache meadow palette with rich root-to-tip shading
	vec3 root_col = vec3(0.24, 0.39, 0.22);
	vec3 mid_col = vec3(0.38, 0.56, 0.32);
	vec3 tip_col = vec3(0.60, 0.75, 0.44);

	if (v_kind > 0.75) {
		// Weed bramble: muted teal-eucalyptus with dusty lavender thistle tip
		root_col = vec3(0.20, 0.35, 0.28);
		mid_col = vec3(0.32, 0.49, 0.38);
		tip_col = mix(vec3(0.42, 0.58, 0.45), vec3(0.80, 0.58, 0.80), smoothstep(0.68, 0.92, v_blade_y));
	} else if (v_kind > 0.25) {
		// Dense clover-jade patch
		root_col = vec3(0.20, 0.36, 0.22);
		mid_col = vec3(0.34, 0.52, 0.31);
		tip_col = vec3(0.52, 0.70, 0.42);
	}

	vec3 col = mix(root_col, mid_col, smoothstep(0.0, 0.50, v_blade_y));
	col = mix(col, tip_col, smoothstep(0.45, 0.96, v_blade_y));

	// Occasional wildflower crown at the top of uncut blades
	if (v_height_ratio > 0.50 && v_seed > 0.82 && v_blade_y > 0.78) {
		vec3 flower_col = v_seed > 0.94 ? vec3(0.96, 0.86, 0.44) : (v_seed > 0.88 ? vec3(0.98, 0.96, 0.89) : vec3(0.91, 0.67, 0.71));
		col = mix(col, flower_col, smoothstep(0.78, 0.88, v_blade_y));
	}

	// When mowed or eaten by goats, contrast sharply to warm golden-earth stubble
	col = mix(vec3(0.74, 0.68, 0.45), col, smoothstep(0.12, 0.38, v_height_ratio));
	ALBEDO = col;
}
