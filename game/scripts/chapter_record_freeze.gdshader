shader_type canvas_item;
render_mode unshaded;

uniform sampler2D complete_caption : filter_linear, repeat_disable;
uniform bool center_caption = false;

void fragment() {
	vec2 start = center_caption ? vec2(256.0, 252.0) : vec2(128.0, 540.0);
	vec2 size = center_caption ? vec2(716.0, 166.0) : vec2(1024.0, 166.0);
	vec2 caption_uv = (UV * vec2(1280.0, 720.0) - start) / size;
	vec2 entry = smoothstep(vec2(0.0), vec2(0.015, 0.06), caption_uv);
	vec2 exit = 1.0 - smoothstep(vec2(0.985, 0.94), vec2(1.0), caption_uv);
	float caption = entry.x * entry.y * exit.x * exit.y;
	COLOR = mix(texture(TEXTURE, UV), texture(complete_caption, caption_uv), caption);
}
