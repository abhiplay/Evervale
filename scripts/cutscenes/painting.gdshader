shader_type canvas_item;
// One painted layer of a film (scripts/cutscenes/opening_film.gd). Every effect is off until it is given a value.

// How soft the picture is, in its own pixels: the camera's focus.
uniform float blur = 0.0;
// The ground of a painting lies flat: from this height down it moves more, the nearer it is, by `shift`.
uniform float ground = 1.0;
uniform vec2 shift = vec2(0.0);
// Clouds above this height wander, the highest most.
uniform float clouds = 0.0;
uniform float drift = 0.0;
// Water in this box (left, top, right, bottom) shimmers where it is bright, less toward the sides of the box.
uniform vec4 water = vec4(0.0);
// The road and what stands beside it come toward us out of `vanish`; `travel` is how far we have come. `verge`: how steep the road's edge runs.
uniform float moving = 0.0;
uniform float travel = 0.0;
uniform vec2 vanish = vec2(0.5);
uniform float verge = 0.62;
// Loose hair: left of this part of the picture it moves in the wind.
uniform float hair = 0.0;

const float ROUND = 0.7; // how far the road runs before its picture starts again (two of them take turns)

vec4 look(sampler2D tex, vec2 uv, vec2 pixel) {
	if (blur < 0.5) {
		return texture(tex, uv);
	}
	float lod = max(log2(blur) - 1.0, 0.0);
	vec4 sum = textureLod(tex, uv, lod) * 2.0;
	float alpha = sum.a;
	sum.rgb *= textureLod(tex, uv, lod).a;
	for (int i = 0; i < 12; i++) {
		float angle = float(i) * 2.39996;
		float far = sqrt((float(i) + 0.5) / 12.0) * blur;
		vec4 one = textureLod(tex, uv + vec2(cos(angle), sin(angle)) * far * pixel, lod);
		sum.rgb += one.rgb * one.a;
		sum.a += one.a;
	}
	return vec4(sum.rgb / max(sum.a, 0.001), sum.a / 14.0);
}

void fragment() {
	vec2 uv = UV;
	float near = clamp((uv.y - ground) / max(1.0 - ground, 0.001), 0.0, 1.0);
	uv += shift * near * near;
	uv.x += drift * (1.0 - smoothstep(0.0, max(clouds, 0.001), uv.y)) * step(0.001, clouds);
	uv.x += sin(TIME * 2.1 + uv.y * 22.0) * 0.004 * (1.0 - smoothstep(hair * 0.35, max(hair, 0.001), uv.x)) * step(0.001, hair);
	bool wet = uv.x > water.x && uv.x < water.z && uv.y > water.y && uv.y < water.w;
	if (moving > 0.0) {
		vec2 from = uv - vanish;
		float depth = 1.0 / max(max(from.y, abs(from.x) * verge), 0.02);
		float solid = smoothstep(0.03, 0.12, from.y) * moving;
		vec4 mixed = vec4(0.0);
		for (int i = 0; i < 2; i++) {
			float phase = fract(travel / ROUND + float(i) * 0.5);
			float ahead = (phase - 0.5) * ROUND * solid;
			mixed += look(TEXTURE, vanish + from * depth / (depth + ahead), TEXTURE_PIXEL_SIZE) * (1.0 - abs(phase * 2.0 - 1.0));
		}
		COLOR = mixed;
	} else {
		COLOR = look(TEXTURE, uv, TEXTURE_PIXEL_SIZE);
	}
	if (wet) {
		float bright = smoothstep(0.45, 0.95, COLOR.r) * smoothstep(0.35, 0.65, (uv.x - water.x) / (water.z - water.x)) * (1.0 - smoothstep(0.8, 1.0, (uv.y - water.y) / (water.w - water.y)));
		float wave = sin(uv.y * 760.0 + TIME * 3.4 + sin(uv.x * 210.0 + TIME) * 2.2) * sin(uv.x * 330.0 - TIME * 2.3 + uv.y * 190.0);
		COLOR.rgb += vec3(0.75, 0.5, 0.2) * bright * max(wave, 0.0) * 0.8;
	}
}
