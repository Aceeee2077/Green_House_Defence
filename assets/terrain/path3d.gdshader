shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 soil : source_color = vec3(0.30, 0.22, 0.15);
uniform vec3 rim : source_color = vec3(0.55, 0.42, 0.28);
uniform vec3 glow : source_color = vec3(0.85, 0.62, 0.34);

varying vec2 path_uv;

void vertex() {
	path_uv = UV;
}

void fragment() {
	float across = abs(path_uv.y * 2.0 - 1.0);
	float edge = smoothstep(0.76, 1.0, across);
	float dash = step(0.56, fract(path_uv.x * 1.25 - TIME * 0.045));
	float grain = fract(sin(dot(floor(path_uv * vec2(18.0, 6.0)), vec2(12.9898, 78.233))) * 43758.5453);
	vec3 col = mix(soil, rim, edge * 0.55 + grain * 0.08);
	col *= mix(0.82, 1.0, edge);
	ALBEDO = col;
	ROUGHNESS = 0.9;
	SPECULAR = 0.08;
	EMISSION = glow * (edge * 0.16 + (1.0 - edge) * (1.0 - dash) * 0.045);
}
