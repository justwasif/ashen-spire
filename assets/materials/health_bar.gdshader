shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, skip_vertex_transform;
uniform float ratio : hint_range(0.0, 1.0) = 1.0;
uniform vec4 fill_color : source_color = vec4(0.72, 0.2, 0.32, 1.0);
void vertex() {
	vec3 centre = MODEL_MATRIX[3].xyz;
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 up = normalize(INV_VIEW_MATRIX[1].xyz);
	vec3 world = centre + right * VERTEX.x + up * VERTEX.y;
	VERTEX = (VIEW_MATRIX * vec4(world, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz;
}
void fragment() {
	vec2 uv = UV;
	float edge = min(min(uv.x, 1.0 - uv.x) * 14.0, min(uv.y, 1.0 - uv.y) * 4.0);
	float frame = 1.0 - smoothstep(0.0, 0.6, edge);
	float filled = step(uv.x, ratio);
	vec3 base = mix(vec3(0.03, 0.02, 0.05), fill_color.rgb, filled);
	base += vec3(0.25, 0.1, 0.35) * frame;
	base += fill_color.rgb * 0.35 * filled * (1.0 - uv.y);
	ALBEDO = base;
	ALPHA = 0.92;
}
