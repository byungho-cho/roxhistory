shader_type canvas_item;

uniform float radius = 0.5;
varying vec2 unit_position;

void vertex() {
	unit_position = (VERTEX - vec2(44.2)) / 88.4;
}

void fragment() {
	vec2 edge = abs(unit_position) - vec2(0.5 - radius);
	float distance = length(max(edge, vec2(0.0))) + min(max(edge.x, edge.y), 0.0) - radius;
	COLOR.a *= 1.0 - smoothstep(-0.014, 0.0, distance);
}
