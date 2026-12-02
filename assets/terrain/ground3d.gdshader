shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 grass_a : source_color = vec3(0.20, 0.36, 0.18);
uniform vec3 grass_b : source_color = vec3(0.33, 0.48, 0.22);
uniform vec3 patch : source_color = vec3(0.48, 0.54, 0.26);
uniform float grid_alpha : hint_range(0.0, 1.0) = 0.0;
uniform float grid_cell = 1.6;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = world_pos.xz;
	float n = noise(uv * 0.55) * 0.62 + noise(uv * 1.8 + 7.0) * 0.38;
	vec3 col = mix(grass_a, grass_b, smoothstep(0.22, 0.86, n));
	float blobs = smoothstep(0.56, 0.82, noise(uv * 0.19 + 31.0));
	col = mix(col, patch, blobs * 0.30);
	float edge = smoothstep(0.0, 2.4, min(13.4 - abs(uv.x), 8.2 - abs(uv.y)));
	col *= mix(0.68, 1.0, clamp(edge, 0.0, 1.0));

	vec2 grid = uv / grid_cell;
	vec2 width = fwidth(grid);
	vec2 cell = abs(fract(grid + 0.5) - 0.5) / max(width, vec2(0.0001));
	float line = 1.0 - min(min(cell.x, cell.y), 1.0);
	col = mix(col, col * 1.18 + vec3(0.035), line * grid_alpha * 0.5);

	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
}
