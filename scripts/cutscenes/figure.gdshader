shader_type spatial;
render_mode cull_disabled, specular_disabled, shadows_disabled, ambient_light_disabled;
// A painted figure standing in the 3D set: shown just as it was painted (its light is in the paint), only tinted.
// Not `unshaded`: that would add the picture once more for every lamp near it.

uniform sampler2D picture : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 part = vec4(0.0, 0.0, 1.0, 1.0); // which piece of the painting: corner and size, as shares
uniform vec3 tint : source_color = vec3(1.0);

void fragment() {
	vec4 c = texture(picture, part.xy + UV * part.zw);
	ALBEDO = vec3(0.0);
	EMISSION = c.rgb * tint;
	ALPHA = c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}

void light() { }
