shader_type canvas_item;
render_mode unshaded;

varying float altitude;

void vertex() {
	altitude = VERTEX.y;
}

void fragment() {
	COLOR.a *= 1.0 - smoothstep(154.0, 253.0, altitude);
}
