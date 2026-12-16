shader_type canvas_item;
render_mode unshaded;
uniform float energy;
uniform vec2 origin;
uniform vec2 aspect;
void fragment(){
	vec2 p=(UV-origin)*aspect;
	float lift=exp(-dot(p,p)*3.4);
	float edge=smoothstep(.48,1.12,length((UV-vec2(.50))*aspect));
	float light=energy*(.15*lift+.07*(1.-UV.y));
	float depth=.16*energy*edge;
	COLOR=vec4(mix(vec3(1.,.821,.43),vec3(.13,.062,.022),depth/max(.001,depth+light)),light+depth);
}
