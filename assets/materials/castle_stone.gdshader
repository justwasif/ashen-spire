shader_type spatial;
render_mode diffuse_lambert, specular_disabled, vertex_lighting;
uniform vec4 stone_color : source_color = vec4(0.24, 0.2, 0.18, 1.0);
uniform vec4 crack_color : source_color = vec4(1.0, 0.32, 0.05, 1.0);
uniform float brick_scale = 1.0;
uniform float crack_glow = 0.0;
uniform bool floor_surface = false;
varying vec3 world_position;
varying vec3 world_normal;
void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_NORMAL_MATRIX * NORMAL));
}
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
void fragment() {
	vec2 p = world_position.xy;
	if (abs(world_normal.x) > 0.5) { p = world_position.zy; }
	if (abs(world_normal.y) > 0.5) { p = world_position.xz; }
	p *= brick_scale;
	float row = floor(p.y / 0.65);
	p.x += mod(row, 2.0) * 0.7;
	vec2 cell = floor(p / vec2(1.4, 0.65));
	vec2 edge = min(fract(p / vec2(1.4, 0.65)), 1.0 - fract(p / vec2(1.4, 0.65)));
	float joint = smoothstep(0.012, 0.045, min(edge.x, edge.y));
	float grain = hash(floor(p * 95.0));
	float wear = hash(cell + 7.0);
	vec3 rock = stone_color.rgb * (0.55 + hash(cell) * 0.7 + grain * 0.2);
	rock = mix(rock, rock * vec3(0.9, 0.9, 1.08), step(0.82, wear));
	ALBEDO = mix(stone_color.rgb * 0.18, rock, joint);
	ROUGHNESS = 0.8;
	METALLIC = 0.0;
	if (crack_glow > 0.0) {
		float seam = 1.0 - joint;
		float vein = step(0.9, hash(cell + 3.0));
		float pulse = 0.75 + 0.25 * sin(TIME * 2.2 + hash(cell) * 6.28);
		float mask = seam * vein;
		if (abs(world_normal.y) > 0.5) { mask = seam * step(0.8, hash(cell + 11.0)); }
		EMISSION = crack_color.rgb * mask * crack_glow * pulse;
	}
}
