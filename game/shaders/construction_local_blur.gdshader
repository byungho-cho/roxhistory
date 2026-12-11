shader_type canvas_item;
uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear_mipmap;
void fragment() {
	float edge=1.0-smoothstep(0.48,1.0,length((UV-0.5)*2.0));
	COLOR=vec4(textureLod(screen_texture,SCREEN_UV,1.8).rgb,edge*0.55);
}
