shader_type canvas_item;

uniform vec2 foot_origin;
uniform float visual_scale = 1.0;

void vertex() {
	VERTEX = foot_origin + (VERTEX - foot_origin) * visual_scale;
}
