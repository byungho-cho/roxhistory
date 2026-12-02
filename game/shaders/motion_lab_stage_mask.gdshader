shader_type canvas_item;

uniform vec2 extent;
varying vec2 point;

void vertex() {
	point = VERTEX;
}

void fragment() {
	vec2 d = abs(point - extent * 0.5) - (extent * 0.5 - vec2(18.0));
	float boundary = length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - 18.0;
	COLOR.a *= 1.0 - smoothstep(-0.7, 0.0, boundary);
}
