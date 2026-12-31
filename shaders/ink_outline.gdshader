shader_type canvas_item;
// A dark line round a small figure, so it stands out from a floor of its own colours (Coco on the wood). Width in the picture's own pixels.

uniform vec4 ink : source_color = vec4(0.07, 0.03, 0.015, 1.0);
uniform float width = 10.0;

void fragment() {
	vec4 own = texture(TEXTURE, UV);
	float near = 0.0;
	for (int i = 0; i < 12; i++) {
		float turn = float(i) * TAU / 12.0;
		near = max(near, texture(TEXTURE, UV + vec2(cos(turn), sin(turn)) * width * TEXTURE_PIXEL_SIZE).a);
	}
	float line = near * ink.a * (1.0 - own.a);
	float a = own.a + line;
	COLOR = vec4((own.rgb * own.a + ink.rgb * line) / max(a, 0.001), a) * vec4(1.0, 1.0, 1.0, COLOR.a);
}
