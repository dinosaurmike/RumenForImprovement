shader_type spatial;
render_mode diffuse_toon, specular_toon;

uniform vec4 albedo_color : source_color = vec4(0.8, 0.7, 0.5, 1.0);
uniform vec4 rim_color : source_color = vec4(0.98, 0.92, 0.76, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.28;
uniform float roughness_val : hint_range(0.0, 1.0) = 0.85;
uniform float stroke_strength : hint_range(0.0, 1.0) = 0.28;

varying vec3 v_world_pos;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Subtle hand-painted brush grain + warm ground-bounce AO
	float grain = (hash31(floor(v_world_pos * 14.0)) - 0.5) * 0.045;
	float height_ao = clamp(0.88 + v_world_pos.y * 0.04, 0.86, 1.05);
	ALBEDO = clamp(albedo_color.rgb * height_ao + vec3(grain), vec3(0.0), vec3(1.0));
	ROUGHNESS = roughness_val;
	// Subtle warm rim-light & hand-inked edge contour on grazing angles
	float ndotv = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float edge_ink = smoothstep(0.18, 0.03, ndotv) * stroke_strength;
	ALBEDO = mix(ALBEDO, vec3(0.16, 0.11, 0.08), edge_ink);
	float rim = pow(1.0 - ndotv, 3.0) * rim_strength;
	EMISSION = rim_color.rgb * rim * 0.30;
}

void light() {
	// Tactile 3-band illustrated cel-shading (cool slate shadow -> rich midtone -> warm highlight)
	float ndotl = dot(NORMAL, LIGHT);
	float cel_mid = smoothstep(-0.14, 0.10, ndotl);
	float cel_hi = smoothstep(0.58, 0.72, ndotl) * 0.16;
	vec3 shadow_tint = vec3(0.54, 0.56, 0.66);
	vec3 lit_tint = vec3(1.02, 0.97, 0.88);
	vec3 shade = mix(shadow_tint, lit_tint, cel_mid) + vec3(cel_hi);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * shade * 0.46;
}
