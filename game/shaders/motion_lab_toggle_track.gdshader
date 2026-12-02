shader_type canvas_item;

uniform vec4 edge_color : source_color;

void fragment() {
	vec2 edge = abs((UV - vec2(0.5)) * vec2(170.0, 50.0)) - vec2(60.0, 0.0);
	float distance = length(max(edge, vec2(0.0))) + min(max(edge.x, edge.y), 0.0) - 25.0;
	COLOR.rgb = mix(edge_color.rgb, COLOR.rgb, 1.0 - smoothstep(-2.0, -1.0, distance));
	COLOR.a *= 1.0 - smoothstep(-0.5, 0.5, distance);
}
