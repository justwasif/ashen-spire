shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rune_color : source_color = vec4(1.0, 0.36, 0.06, 1.0);
float ring(float r, float centre, float width) {
	return 1.0 - smoothstep(0.0, width, abs(r - centre));
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float outer = ring(r, 0.93, 0.045);
	float inner = ring(r, progress * 0.9, 0.05) * step(0.02, progress);
	float runes = ring(r, 0.8, 0.05) * step(0.5, fract(a * 6.0 + TIME * 0.6));
	float wedge = step(0.25, fract(a * 12.0)) * ring(r, 0.66, 0.03);
	float disc = smoothstep(1.0, 0.2, r) * progress * 0.35;
	float glow = (outer * 1.4 + runes * 0.9 + wedge * 0.7 + inner * 1.6 + disc) * step(r, 1.0);
	float pulse = 0.8 + 0.2 * sin(TIME * 14.0);
	ALBEDO = rune_color.rgb * glow * pulse * 1.8;
	ALPHA = clamp(glow, 0.0, 1.0);
}
