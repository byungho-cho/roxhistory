shader_type canvas_item;
render_mode unshaded;
uniform vec2 focus = vec2(640.0,360.0);
uniform float radius = 180.0;
void fragment(){
	float distance_to_focus=length(UV/SCREEN_PIXEL_SIZE-focus);
	COLOR=vec4(0.0,0.0,0.0,0.17*smoothstep(radius,radius*1.65,distance_to_focus));
}
