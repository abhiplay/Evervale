shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Painted cartoon surfaces for the 3D film: two flat tones with a soft edge, a little brush unevenness, and a few patterns drawn by sums.

uniform vec3 paint : source_color = vec3(0.7);
uniform vec3 second : source_color = vec3(0.5);
// 0 plain, 1 roof tiles, 2 paving, 3 boards, 4 grass, 5 earth road, 6 stone wall
uniform int pattern = 0;
uniform float shine = 0.0; // gives off its own light (lamps, windows)
uniform float brush = 0.10;
varying vec3 place;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec2 uv = UV;
	float grain = noise(uv * 3.0) * 0.6 + noise(uv * vec2(17.0, 9.0)) * 0.4;
	vec3 c = paint;
	if (pattern == 1) {
		vec2 t = uv / vec2(0.32, 0.42);
		float row = floor(t.y);
		vec2 f = vec2(fract(t.x), fract(t.y));
		float round_ = sin(f.x * 3.14159);
		c = mix(second, paint, smoothstep(0.1, 0.75, round_)) * mix(0.62, 1.0, smoothstep(0.0, 0.16, f.y)) * (0.86 + 0.28 * hash(vec2(floor(t.x), row)));
	} else if (pattern == 2 || pattern == 6) {
		vec2 t = uv / (pattern == 2 ? vec2(0.75, 0.42) : vec2(0.6, 0.32));
		t.x += 0.5 * mod(floor(t.y), 2.0) + 0.13 * hash(vec2(floor(t.y), 3.0));
		vec2 f = abs(fract(t) - 0.5);
		float gap = smoothstep(0.43, 0.49, max(f.x, f.y));
		c = mix(paint * (0.82 + 0.34 * hash(floor(t))), second, gap);
	} else if (pattern == 3) {
		float t = uv.x / 0.22;
		c = mix(second, paint * (0.85 + 0.3 * hash(vec2(floor(t), 1.0))), smoothstep(0.0, 0.1, fract(t))) * (0.9 + 0.2 * noise(uv * vec2(30.0, 2.0)));
	} else if (pattern == 4) {
		float patch_ = noise(place.xz * 0.35) * 0.6 + noise(place.xz * 1.7) * 0.4;
		c = mix(second, paint, smoothstep(0.25, 0.75, patch_));
	} else if (pattern == 5) {
		float track = smoothstep(0.5, 0.15, abs(abs(place.z - 18.0) - 0.75));
		c = mix(paint, second, clamp(track * 0.55 + noise(place.xz * vec2(0.7, 2.6)) * 0.5, 0.0, 1.0));
	}
	c *= 1.0 - brush + 2.0 * brush * grain;
	ALBEDO = c;
	EMISSION = c * shine;
	ROUGHNESS = 1.0;
}

void light() {
	float lit = smoothstep(0.02, 0.16, dot(NORMAL, LIGHT)) * smoothstep(0.15, 0.55, ATTENUATION);
	if (!LIGHT_IS_DIRECTIONAL) { lit = clamp(dot(NORMAL, LIGHT) * 0.6 + 0.4, 0.0, 1.0) * ATTENUATION; }
	DIFFUSE_LIGHT += LIGHT_COLOR * lit / PI;
}
