shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_test_disabled, depth_draw_never;
// The dark outlines of the drawn style: found where the distance or the direction of a surface jumps from one pixel to the next.

uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform sampler2D depths : hint_depth_texture, filter_nearest;
uniform float thick = 1.3;
uniform vec3 ink : source_color = vec3(0.13, 0.05, 0.05);

void vertex() { POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }

vec3 at(vec2 uv, mat4 inv) {
	float d = texture(depths, uv).r;
	vec4 p = inv * vec4(vec3(uv, d) * 2.0 - 1.0, 1.0);
	return p.xyz / p.w;
}

void fragment() {
	vec2 px = thick * VIEWPORT_SIZE.y / 720.0 / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	vec3 c = at(uv, INV_PROJECTION_MATRIX);
	vec3 l = at(uv - vec2(px.x, 0), INV_PROJECTION_MATRIX), r = at(uv + vec2(px.x, 0), INV_PROJECTION_MATRIX);
	vec3 u = at(uv + vec2(0, px.y), INV_PROJECTION_MATRIX), d = at(uv - vec2(0, px.y), INV_PROJECTION_MATRIX);
	// On a flat surface 1/distance runs straight across the screen; where it bends, an edge is.
	float bend = abs(1.0 / l.z + 1.0 / r.z - 2.0 / c.z) + abs(1.0 / u.z + 1.0 / d.z - 2.0 / c.z);
	float line = smoothstep(0.006, 0.03, bend * -c.z);
	line *= 1.0 - smoothstep(35.0, 80.0, -c.z);
	ALBEDO = mix(texture(screen, uv).rgb, ink, line * 0.8);
}
