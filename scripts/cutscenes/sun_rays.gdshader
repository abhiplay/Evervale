shader_type canvas_item;
render_mode blend_add;
// Beams that fan out of the sun and turn slowly.

uniform vec2 sun = vec2(0.8, 0.3);
uniform float strength = 0.3;
uniform vec3 tint = vec3(1.0, 0.62, 0.28);

void fragment() {
	vec2 from = (UV - sun) * vec2(16.0 / 9.0, 1.0);
	float angle = atan(from.y, from.x);
	float beams = sin(angle * 7.0 + TIME * 0.17) * 0.4 + sin(angle * 13.0 - TIME * 0.23) * 0.35 + sin(angle * 29.0 + TIME * 0.11) * 0.25;
	float far = length(from);
	COLOR = vec4(tint * (smoothstep(-0.5, 1.1, beams) * smoothstep(0.02, 0.22, far) * exp(-far * 1.5) + exp(-far * 5.0) * 0.8) * strength, 1.0);
}
