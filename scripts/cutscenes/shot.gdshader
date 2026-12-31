shader_type canvas_item;
// One painting of the opening film (scripts/cutscenes/opening_story.gd). Its map (tools/make_story_maps.gd) says how near each thing is, so that the
// near things move more than the far ones when the camera moves, and where the car's windows are.

uniform sampler2D map : filter_linear, repeat_disable, hint_default_black;
// How far the nearest things move against the farthest, as a share of the picture.
uniform vec2 shift = vec2(0.0);
// Trees going by outside: light and shade run over the windows, and fainter over the people. 0: the car stands.
uniform float passing = 0.0;
uniform float along = 0.0;
// Clouds above this height wander.
uniform float clouds = 0.0;
uniform float drift = 0.0;
// Up to four soft spots that move a little by themselves, such as hair in the wind: centre and half size; then the way they go, and how far.
uniform vec4 spot[4];
uniform vec2 swing[4];

// A face that speaks, moved in the painting itself. All in the painting's pixels. The mouth goes from one corner to the other (x, y, x, y); the line
// between the lips hangs `sag` below the straight way.
uniform vec4 mouth = vec4(0.0);
uniform float sag = 0.0;
uniform float open = 0.0; // how far the lips are apart
uniform float round_lips = 0.0; // 0 to 1: as for "oh"
// Two eyes, from corner to corner; and how far the upper and the lower edge are from the straight way at a quarter, a half and three quarters of it.
uniform vec4 eye[2];
uniform vec3 lid_above[2];
uniform vec3 lid_below[2];
uniform float closed = 0.0;

const float LID = 20.0; // so much skin above the eye is drawn down over it
const float LASHES = 8.0;
const float CHIN = 105.0; // so far below the lips the jaw still moves

// Where a point is from a line: the share along it, and how far below it.
vec2 on_line(vec2 at, vec4 line) {
	vec2 way = line.zw - line.xy;
	float len = length(way);
	way /= len;
	return vec2(dot(at - line.xy, way) / len, dot(at - line.xy, vec2(-way.y, way.x)));
}

vec2 off_line(vec2 place, vec4 line) {
	vec2 way = line.zw - line.xy;
	vec2 down = normalize(vec2(-way.y, way.x));
	return line.xy + way * place.x + down * place.y;
}

// A smooth curve that is 0 at both ends and goes through three values between.
float curve(vec3 v, float t) {
	return t * (t - 1.0) * (v.x * (t - 0.5) * (t - 0.75) / -0.0234375 + v.y * (t - 0.25) * (t - 0.75) / 0.015625 + v.z * (t - 0.25) * (t - 0.5) / -0.0234375);
}

// Gives the point of the painting to show at `at`; `inside`: rgb and how much of the open mouth's own colour lies over it.
vec2 speak(vec2 at, out vec4 inside) {
	inside = vec4(0.0);
	if (mouth.x > 0.0) {
		vec2 p = on_line(at, mouth);
		float long = length(mouth.zw - mouth.xy);
		float near = 1.0 - smoothstep(0.0, 1.0, length(vec2((p.x - 0.5) / 0.95, (p.y - 5.0) / 75.0)));
		p.x = 0.5 + (p.x - 0.5) * (1.0 + 0.42 * round_lips * near);
		float t = clamp((p.x - 0.05) / 0.9, 0.0, 1.0);
		float gap = open * pow(4.0 * t * (1.0 - t), 0.75);
		float middle = sag * smoothstep(0.0, 0.12, p.x) * (1.0 - smoothstep(0.88, 1.0, p.x));
		float top = middle - gap * 0.22;
		float end = middle + gap * 0.78;
		if (p.y <= top) {
			p.y += gap * 0.22 * (1.0 - smoothstep(0.0, 34.0, top - p.y));
		} else if (p.y >= end) {
			// The lip goes with the gap; below it the whole jaw goes, also beside the mouth.
			float under = p.y - end;
			p.y -= gap * 0.78 * (1.0 - smoothstep(0.0, CHIN, under));
		} else {
			float down = p.y - top;
			float shade = 0.55 + 0.45 * smoothstep(0.0, 5.0, down);
			float side = smoothstep(0.04, 0.35, t) * (1.0 - smoothstep(0.65, 0.96, t));
			vec3 dark = vec3(0.17, 0.045, 0.035);
			vec3 tongue = mix(dark, vec3(0.55, 0.2, 0.15), smoothstep(9.0, 0.0, end - p.y) * smoothstep(9.0, 18.0, gap) * side);
			float row = min(8.5, gap * 0.62) * (0.75 + 0.25 * side);
			float teeth = (1.0 - smoothstep(row - 1.5, row + 0.5, down)) * mix(0.35, 1.0, side) * (1.0 - 0.75 * round_lips);
			vec3 white = vec3(0.74, 0.59, 0.47) * (1.0 - 0.07 * smoothstep(0.75, 1.0, abs(sin(p.x * long / 9.5 * 3.14159))));
			inside = vec4(mix(tongue, white, teeth) * shade, smoothstep(0.0, 1.2, down) * smoothstep(0.0, 1.2, end - p.y));
			p.y = down < end - p.y ? middle - 0.5 : middle + 0.5;
		}
		at = off_line(p, mouth);
	}
	if (closed > 0.0) {
		for (int i = 0; i < 2; i++) {
			vec2 p = on_line(at, eye[i]);
			if (p.x > 0.0 && p.x < 1.0) {
				float above = curve(lid_above[i], p.x);
				float edge = mix(above, curve(lid_below[i], p.x) + 2.5 * smoothstep(0.0, 0.12, p.x) * smoothstep(1.0, 0.88, p.x), closed);
				float from = above - LID;
				if (p.y > from && p.y < edge) {
					// The lashes go down as they are; the skin above them is drawn out.
					p.y = p.y > edge - LASHES ? above - (edge - p.y) : from + (p.y - from) * (LID - LASHES) / (edge - LASHES - from);
					at = off_line(p, eye[i]);
				}
			}
		}
	}
	return at;
}

float bands(float x) {
	return sin(x) * 0.5 + sin(x * 2.3 + 1.7) * 0.3 + sin(x * 4.1 + 0.6) * 0.2;
}

void fragment() {
	vec2 uv = UV;
	uv.x += drift * (1.0 - smoothstep(0.0, max(clouds, 0.001), uv.y)) * step(0.001, clouds);
	for (int i = 0; i < 4; i++) {
		vec2 off = (UV - spot[i].xy) / max(spot[i].zw, vec2(0.001));
		uv -= swing[i] * (1.0 - smoothstep(0.0, 1.0, length(off)));
	}
	uv -= shift * (texture(map, uv).r - 0.4);
	vec4 throat;
	uv = speak(uv / TEXTURE_PIXEL_SIZE, throat) * TEXTURE_PIXEL_SIZE;
	COLOR = texture(TEXTURE, uv);
	COLOR.rgb = mix(COLOR.rgb, throat.rgb, throat.a);
	vec2 here = texture(map, uv).rg;
	float outside = bands(uv.x * 9.0 + uv.y * 2.0 + along * 7.0);
	float inside = bands(uv.x * 3.0 - uv.y * 2.2 + along * 3.1);
	vec3 light = mix(vec3(0.74, 0.7, 0.72), vec3(1.22, 1.16, 1.02), outside * 0.5 + 0.5);
	vec3 faint = mix(vec3(0.86, 0.82, 0.82), vec3(1.13, 1.08, 1.0), inside * 0.5 + 0.5);
	COLOR.rgb *= mix(vec3(1.0), mix(faint, light, here.g), passing);
}
