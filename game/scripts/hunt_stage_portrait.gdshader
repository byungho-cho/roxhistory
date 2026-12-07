shader_type canvas_item;
uniform vec4 crop;
uniform vec2 draw_size;
varying vec4 item_tint;
void vertex() { item_tint = COLOR; }
void fragment() {
	vec4 source = texture(TEXTURE, UV);
	vec2 local = (UV / TEXTURE_PIXEL_SIZE - crop.xy) / crop.zw;
	float fade = min(clamp((1.0-local.x)*draw_size.x/14.0,0.0,1.0),
		clamp((1.0-local.y)*draw_size.y/13.0,0.0,1.0));
	COLOR = vec4(source.rgb, source.a * fade) * item_tint;
}
