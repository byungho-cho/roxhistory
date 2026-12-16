shader_type canvas_item;
render_mode unshaded;
uniform vec2 screen;
uniform vec2 at=vec2(-900.);
uniform float pulse=0.;
void fragment(){
	float r=length((screen*UV-at)*vec2(1.,.88));
	float vignette=length(UV-vec2(.5,.45));
	float shadow=.29+.23*smoothstep(.22,.74,vignette)+.28*smoothstep(.46,.84,UV.y);
	float ring=exp(-pow(abs(r-45.)*.046,2.));
	float glow=ring*(.09+.035*pulse);
	float dark=shadow*smoothstep(40.,139.,r);
	float a=dark+glow;
	COLOR=vec4((vec3(.015,.057,.082)*dark+vec3(1.,.74,.18)*glow)/max(.001,a),a*COLOR.a);
}
