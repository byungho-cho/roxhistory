shader_type canvas_item;
uniform float progress=0.;
void fragment(){
	vec4 obj=texture(TEXTURE,UV);
	float x=UV.x+.37*UV.y+0.26-1.9*progress;
	float shine=.26*exp(-x*x*104.)+.09*exp(-x*x*1500.);
	COLOR=vec4(obj.rgb+shine*vec3(1.,.97,.86),obj.a);
}
