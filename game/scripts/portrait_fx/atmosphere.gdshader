shader_type canvas_item;
render_mode unshaded;
uniform vec3 air : source_color;
uniform vec2 focus_uv;
uniform vec2 visible_uv;
void fragment(){
	vec2 pos=(UV-focus_uv)/max(visible_uv,vec2(0.001));
	float edge=smoothstep(0.13,0.55,abs(pos.x));
	float floor_shade=smoothstep(0.08,0.5,pos.y);
	vec2 d=pos*vec2(2.85,1.88)+vec2(0.,0.2);
	float center=max(0.,1.-dot(d,d));
	vec3 scene=COLOR.rgb;
	float lum=dot(scene,vec3(0.213,0.715,0.072));
	vec3 c=mix(scene,vec3(lum),0.14);
	c=mix(c,air,0.035+0.14*center*center);
	c*=1.-0.27*edge-0.13*floor_shade;
	COLOR.rgb=c;
}
