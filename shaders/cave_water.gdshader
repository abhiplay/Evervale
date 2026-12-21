shader_type canvas_item;
// Moving water for the Hollow Cave (scripts/cave_interior.gd, data/cave_interior_water.json). It is drawn over the cave
// picture on a polygon laid over the water; every pixel it covers is the picture's own, and only pixels that are
// really water (blue-green, not rock or crystal) are changed, so the shore and the cliffs never move.
// mode 0: the pool, a slow ripple wobble of one pixel or so, caustic light, rings from the fall and glints.
// mode 1: the waterfall, streaks of light running down it and foam at its foot.

uniform int mode = 0;
uniform float wobble_px = 1.2;
uniform float caustic_strength = 0.3;
uniform vec2 ring_centre = vec2(1445.0, 640.0);
uniform float ring_speed = 0.2;
uniform float ring_radius = 70.0;
uniform float ring_width = 2.4;
uniform float ring_squash = 0.45;
uniform float ring_strength = 0.3;
uniform float glint_cell = 9.0;
uniform float glint_strength = 0.8;
uniform float flow_speed = 2.4;
uniform float strength = 0.5;
uniform float foam_y = 598.0;
uniform float foam_strength = 0.35;
uniform vec2 fall_fade = vec2(614.0, 602.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// 1 for blue-green water, 0 for rock, dirt and crystal.
float waterness(vec3 c) {
	return smoothstep(0.03, 0.09, min(c.g - c.r, c.b - c.r)) * smoothstep(0.10, 0.18, c.b);
}

void fragment() {
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	vec3 base = texture(TEXTURE, UV).rgb;
	float w = waterness(base);
	vec3 col = base;
	if (mode == 0) {
		vec2 o = vec2(sin(px.y * 0.21 + TIME * 0.9) + sin(px.y * 0.07 - TIME * 0.6), cos(px.x * 0.17 + TIME * 0.7) + cos(px.x * 0.05 - TIME * 0.4)) * 0.5 * wobble_px;
		col = texture(TEXTURE, UV + o * TEXTURE_PIXEL_SIZE).rgb;
		w = min(w, waterness(col));
		float cx = sin(px.x * 0.09 + TIME * 0.5 + sin(px.y * 0.07 + TIME * 0.3) * 2.0) * sin(px.y * 0.12 - TIME * 0.4 + sin(px.x * 0.06 - TIME * 0.2) * 2.0);
		col += vec3(0.05, 0.28, 0.32) * pow(max(cx, 0.0), 3.0) * caustic_strength;
		vec2 q = (px - ring_centre) / vec2(1.0, ring_squash);
		float d = length(q);
		float rings = 0.0;
		for (int i = 0; i < 3; i++) {
			float ph = fract(TIME * ring_speed + float(i) / 3.0);
			float x = (d - ph * ring_radius) / ring_width;
			rings += exp(-x * x) * (1.0 - ph) * smoothstep(4.0, 12.0, d);
		}
		col += vec3(0.30, 0.62, 0.72) * rings * ring_strength;
		vec2 cell = floor(px / glint_cell);
		float h = hash(cell);
		vec2 at = (vec2(hash(cell + 1.7), hash(cell + 3.1)) * 0.6 + 0.2) * glint_cell;
		float glint = step(0.8, h) * pow(max(0.0, sin(TIME * (0.8 + h * 1.6) + h * 40.0)), 10.0) * smoothstep(1.6, 0.4, length(px - cell * glint_cell - at));
		col += vec3(0.55, 0.85, 0.9) * glint * glint_strength;
	} else {
		float amt = smoothstep(fall_fade.x, fall_fade.y, px.y);
		float f = px.y * 0.06 - TIME * flow_speed;
		float s = vnoise(vec2(px.x * 0.22, f)) * 0.65 + vnoise(vec2(px.x * 0.45, f * 1.6 + 7.0)) * 0.35;
		vec3 lit = base * (1.0 + strength * (s - 0.5) * 1.1) + vec3(0.30, 0.55, 0.65) * smoothstep(0.5, 0.85, s) * strength * 0.5;
		float foam = smoothstep(foam_y - 16.0, foam_y, px.y) * vnoise(px * vec2(0.3, 0.25) + vec2(0.0, -TIME * 3.0));
		lit += vec3(0.55, 0.8, 0.9) * foam * foam_strength;
		col = mix(base, lit, amt);
	}
	COLOR = vec4(col, w);
}
