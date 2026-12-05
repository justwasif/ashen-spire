shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 shaft_color : source_color = vec4(0.6, 0.4, 1.0, 1.0);
uniform float strength = 0.16;
void fragment() {
	float rim = pow(clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0), 2.0);
	float fall = smoothstep(0.0, 0.9, UV.y) * (1.0 - smoothstep(0.92, 1.0, UV.y));
	ALBEDO = shaft_color.rgb;
	ALPHA = rim * fall * strength;
}
