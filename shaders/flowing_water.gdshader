shader_type canvas_item;
// Flowing water over a painted scene (scripts/water_flow.gd, data/water_areas.json). It is drawn straight over the picture,
// and every colour it shows is the picture's own. mask is where the water is; flow is which way and how fast it runs.
// Three things move: a small ripple everywhere, the painted foam and glints carried downstream (three copies that fade in and out
// in turn, so the picture never slides away and its sharpness never pulses), and faint light streaks along the current. Stones on the riverbed stay where they are.

uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D flow : filter_linear, repeat_disable; // rg: direction and speed (0.5 is still), b: how much it is a waterfall
uniform sampler2D noise : filter_linear, repeat_enable;
uniform vec2 area_origin;
uniform vec2 area_size;
uniform float max_speed = 128.0;   // picture pixels a second at full scale of the flow texture
uniform float ripple_px = 1.1;
uniform float streaks = 0.16;
uniform float carry = 0.9;         // how much of the foam is carried along
uniform vec2 foam_light = vec2(0.34, 0.55); // brightness where water starts to count as foam, and where it is all foam
uniform vec2 guard = vec2(0.52, 0.68);      // blue as a share of the stronger of red and green: below is leaf, moss or wood
uniform vec3 light = vec3(0.62, 0.74, 0.78);
// Open water (the lake, the sea). All of it is off unless the picture's "look" turns it on, so rivers are drawn as before.
uniform sampler2D shore : filter_linear, repeat_disable; // r: distance to the shore in picture pixels, below 0 on land; g: where waves may wash up
uniform float swell = 0.0;         // how far the surface sways, in picture pixels
uniform float glints = 0.0;        // light travelling over the surface
uniform float surf = 0.0;          // foam lines rolling to the shore
uniform float surf_width = 150.0;  // how far out they begin
uniform float surf_gap = 70.0;     // from one line to the next
uniform float surf_rate = 0.22;    // lines a second
uniform float wash = 0.0;          // how far they run up the sand

const float PERIOD = 0.9;

float wet(vec2 px) {
	return texture(mask, (px - area_origin) / area_size).r;
}

float is_water(vec3 c) {
	return smoothstep(guard.x, guard.y, c.b / max(max(c.r, c.g), 0.02));
}

float foam(vec3 c) {
	return smoothstep(foam_light.x, foam_light.y, dot(c, vec3(0.30, 0.59, 0.11)));
}

// Light drawn out along the current: noise read at a few places up and down the stream.
float streak(vec2 px, vec2 dir) {
	float s = 0.0;
	for (int i = -2; i <= 2; i++) {
		s += texture(noise, (px + dir * float(i) * 5.0) / 384.0).r;
	}
	return s / 5.0;
}

// Where a place is between one foam line (0) and the next (1). The lines come in: the same line is nearer the shore later on.
float wave(vec2 px, float off) {
	return fract(off / surf_gap + TIME * surf_rate + texture(noise, px / 38400.0).r * 0.5);
}

void fragment() {
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	vec3 base = texture(TEXTURE, UV).rgb;
	float here = wet(px) * is_water(base);
	vec3 run = texture(flow, (px - area_origin) / area_size).rgb;
	vec2 speed = (run.rg * 2.0 - 1.0) * max_speed;
	float fall = run.b;
	vec2 dir = speed / max(length(speed), 0.5);

	bool open_water = swell + glints + surf > 0.0;
	float calm = open_water ? 1.0 - smoothstep(14.0, 34.0, length(speed)) : 0.0; // a stream running out of the lake is not open water
	vec2 bank = open_water ? texture(shore, (px - area_origin) / area_size).rg : vec2(0.0);

	// The ripple.
	vec2 o = vec2(sin(px.y * 0.23 + TIME * 1.7) + sin(px.y * 0.09 - px.x * 0.05 + TIME * 1.1),
			cos(px.x * 0.19 - TIME * 1.4) + cos(px.x * 0.07 + px.y * 0.06 + TIME * 0.9)) * 0.5 * ripple_px;
	if (open_water) {
		o += vec2(sin(px.y * 0.11 + TIME * 1.6 + sin(px.x * 0.021) * 2.0) + 0.6 * sin(px.x * 0.05 + px.y * 0.07 - TIME * 1.2),
				0.7 * cos(px.x * 0.045 + TIME * 1.3) + 0.7 * sin(px.y * 0.09 - px.x * 0.03 + TIME * 1.9)) * swell * calm * smoothstep(2.0, 22.0, bank.r);
	}
	vec3 moved = texture(TEXTURE, UV + o * TEXTURE_PIXEL_SIZE).rgb;
	vec3 col = mix(base, moved, wet(px + o) * is_water(moved));

	// The foam and the streaks, carried by the current.
	// Neighbouring stretches turn over at slightly different times. The change is spread very wide: any sharper and it would bend the foam into rings.
	float turn = TIME / PERIOD + texture(noise, px / 51200.0).r * 0.6;
	vec3 carried = vec3(0.0);
	float lines = 0.0;
	for (int i = 0; i < 3; i++) {
		float ph = fract(turn + float(i) / 3.0);
		float share = pow(sin(ph * PI), 4.0) / 1.125; // the three always add up to 1
		vec2 from = px - speed * (ph - 0.5) * PERIOD;
		vec3 c = texture(TEXTURE, from * TEXTURE_PIXEL_SIZE).rgb;
		carried += mix(col, c, step(0.5, wet(from)) * is_water(c)) * share;
		lines += streak(from + vec2(float(i) * 97.0, 0.0), dir) * share;
	}
	col = mix(col, carried, max(foam(base), foam(carried)) * carry);
	float s = smoothstep(0.52, 0.70, lines);
	float d = smoothstep(0.48, 0.30, lines);
	float power = streaks * (1.0 + fall * 1.2);
	col += light * s * power;
	col *= 1.0 - d * power * 0.9;
	float cover = here;
	if (open_water) {
		// Glints: thin crests that drift, and shine where two layers of them meet.
		float a = texture(noise, (px * vec2(1.0, 3.6) + TIME * vec2(17.0, 9.0)) / 3000.0).r;
		float b = texture(noise, (px * vec2(1.0, 3.2) - TIME * vec2(12.0, -14.0)) / 2300.0 + 0.37).r;
		float shine = smoothstep(0.30, 0.62, a * b);
		float dark = smoothstep(0.16, 0.02, a * b);
		col += (col * 1.5 + light * 0.25) * shine * glints * calm;
		col *= 1.0 - dark * glints * 0.45 * calm;

		// Foam lines: a sharp front with a soft tail behind it, broken up, stronger toward the shore.
		float at = wave(px, bank.r);
		float crest = smoothstep(0.0, 0.05, at) * (1.0 - smoothstep(0.05, 0.26, at));
		float broken = smoothstep(0.30, 0.62, texture(noise, (px + vec2(TIME * 3.0, 0.0)) / 1100.0).r * 0.6 + texture(noise, px / 420.0).r * 0.4);
		float near = 1.0 - smoothstep(0.2, 0.9, bank.r / surf_width);
		broken *= smoothstep(0.25, 0.6, texture(noise, (px + o * 3.0) / vec2(900.0, 620.0)).r + 0.25 * near);
		col = mix(col, vec3(0.90, 0.95, 0.94), crest * mix(0.12, 1.0, broken) * near * surf * calm);

		// The wash: each line that comes in runs up the sand and drains away again.
		if (wash > 0.0 && bank.r < 6.0) {
			float since = wave(px, 0.0);
			float reach = wash * smoothstep(0.0, 0.28, since) * (1.0 - smoothstep(0.30, 0.95, since));
			float up = max(-bank.r, 0.0);
			float film = bank.g * (1.0 - smoothstep(reach - 2.0, reach, up)) * step(0.5, reach);
			float edge = smoothstep(reach - 7.0, reach - 2.0, up) * mix(0.4, 1.0, broken);
			vec3 wet_sand = mix(mix(base * 0.76, light, 0.08), vec3(0.93, 0.96, 0.94), edge * 0.8);
			col = mix(wet_sand, col, here);
			cover = max(here, film);
		}
	}
	COLOR = vec4(col, cover);
}
