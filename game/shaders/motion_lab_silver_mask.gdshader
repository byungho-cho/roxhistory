shader_type canvas_item;

uniform sampler2D mask_tex : source_color, filter_linear, repeat_disable;

void fragment() {
	vec2 mask_uv = (vec2(1.542, 4.04) + UV * vec2(128.8, 63.26)) / vec2(130.75, 69.16);
	COLOR.a *= texture(mask_tex, mask_uv).a;
}
