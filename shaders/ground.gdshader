// The farm surrounding the field: cozy, muted Studio Ghibli gouache meadow
// with soft diagonal mowing bands, warm sunlight dapple, and tiny cream clover dots.
shader_type canvas_item;

uniform vec4 light_color : source_color = vec4(0.76, 0.85, 0.62, 1.0);
uniform vec4 dark_color : source_color = vec4(0.72, 0.81, 0.58, 1.0);
uniform vec4 fleck_color : source_color = vec4(0.81, 0.89, 0.68, 1.0);
uniform float stripe_width = 76.0;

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
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void fragment() {
	vec2 p = world_pos;
	float n = noise(p / 320.0) * 0.65 + noise(p / 90.0) * 0.35;
	// Clean, uniform sunlit pastel sage-green meadow (Untitled Goose Game style)
	vec3 color = mix(vec3(0.74, 0.82, 0.54), vec3(0.78, 0.86, 0.58), n * 0.45);
	COLOR = vec4(color, 1.0);
}
