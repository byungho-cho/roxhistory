shader_type canvas_item;
render_mode unshaded;
uniform vec2 dimensions;
uniform vec2 focus;
uniform vec2 spread;
uniform float intensity;
uniform float clock;
void fragment(){
	vec2 p=UV*dimensions;
	float d=length((p-focus)/spread);
	float mask=smoothstep(.88,2.18,d)*smoothstep(90.,165.,p.y);
	float rim=exp(-4.0*(d-.74)*(d-.74));
	float warm=(.12+.016*sin(clock*4.2))*rim;
	float a=.32*mask;
	COLOR=vec4(mix(vec3(.028,.073,.085),vec3(1.,.79,.28),warm/max(a+warm,.0001)),intensity*(a+warm));
}
