// The meadow around the field: soft darker grass with a gentle vignette.
shader_type canvas_item;

uniform vec4 light_color : source_color = vec4(0.30, 0.45, 0.26, 1.0);
uniform vec4 dark_color : source_color = vec4(0.19, 0.31, 0.18, 1.0);
uniform vec2 noise_scale = vec2(64.0, 36.0);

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

void fragment() {
	vec2 p = UV * noise_scale;
	float n = noise(p * 0.4) * 0.6 + noise(p * 1.7) * 0.25 + noise(vec2(p.x * 6.0, p.y * 2.0)) * 0.15;
	vec3 color = mix(dark_color.rgb, light_color.rgb, n);
	float vignette = smoothstep(0.35, 0.85, distance(UV, vec2(0.5)));
	color *= 1.0 - vignette * 0.35;
	COLOR = vec4(color, 1.0);
}
