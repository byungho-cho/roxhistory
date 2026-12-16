shader_type canvas_item;
render_mode unshaded;
// One reflected highlight after the route settles; stays off in reduced motion.
uniform float seconds=0.;
void fragment(){
	float t=clamp((seconds-.58)/1.19,0.,1.);
	float p=UV.x+.19*UV.y+.36-1.92*t;
	float gleam=.23*(1.-smoothstep(.0,.18,abs(p)))+.11*(1.-smoothstep(.0,.04,abs(p-.237)));
	COLOR.rgb+=vec3(1.,.84,.49)*gleam*COLOR.a;
}
