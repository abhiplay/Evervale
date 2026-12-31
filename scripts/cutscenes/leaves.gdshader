shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Leaves, blossom and grass: small cards that turn to the camera, lit as if they were the round crown they belong to.

uniform vec3 bright : source_color = vec3(0.75, 0.72, 0.2);
uniform vec3 dark : source_color = vec3(0.16, 0.3, 0.1);
uniform float wind = 0.06;
uniform bool upright = false; // grass only turns round, it does not lie back
varying float tone;
varying vec3 crown;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	crown = normalize(MODEL_MATRIX[1].xyz);
	tone = INSTANCE_CUSTOM.x;
	float spin = upright ? 0.0 : INSTANCE_CUSTOM.y * 6.283 + sin(TIME * 1.6 + centre.x * 0.7 + centre.z) * wind;
	vec2 at = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * VERTEX.xy;
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = upright ? vec3(0.0, 1.0, 0.0) : normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 world = centre + (right * at.x + up * at.y) * size;
	if (upright) { world.x += sin(TIME * 1.9 + centre.x * 0.9 + centre.z * 0.5) * wind * UV.y * size; }
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(crown, 0.0)).xyz);
}

void fragment() {
	float shape = 0.0;
	if (upright) {
		for (int i = 0; i < 5; i++) {
			float x = 0.15 + 0.175 * float(i);
			float lean = (hash(vec2(float(i), tone)) - 0.5) * 0.5 * UV.y;
			float tall = 0.55 + 0.45 * hash(vec2(tone, float(i)));
			shape = max(shape, step(abs(UV.x - x - lean), 0.055 * (1.0 - UV.y / tall)) * step(UV.y, tall));
		}
	} else {
		for (int i = 0; i < 7; i++) {
			float a = float(i) * 2.39996;
			vec2 from = UV - 0.5 - vec2(cos(a), sin(a)) * 0.27 * step(0.5, float(i));
			from = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * from;
			shape = max(shape, step(length(from * vec2(1.0, 1.9)), 0.2 - 0.03 * sin(from.x * 70.0)));
		}
	}
	if (shape < 0.5) { discard; }
	ALBEDO = mix(dark, bright, clamp(tone * 0.75 + UV.y * 0.3, 0.0, 1.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(crown, 0.0)).xyz);
	ROUGHNESS = 1.0;
}

void light() {
	float lit = smoothstep(-0.25, 0.45, dot(NORMAL, LIGHT)) * mix(0.35, 1.0, smoothstep(0.1, 0.6, ATTENUATION));
	if (!LIGHT_IS_DIRECTIONAL) { lit = ATTENUATION * 0.5; }
	DIFFUSE_LIGHT += LIGHT_COLOR * lit / PI;
}
