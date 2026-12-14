shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform bool straight_alpha = false;
uniform float reveal : hint_range(0.,1.) = 1.;

float grain(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}

void fragment(){
	// The viewport texture contains premultiplied RGBA for the complete panel.
	vec4 panel=texture(TEXTURE,UV);
	if(straight_alpha){panel.rgb*=panel.a;}
	if(reveal<1.){
		vec2 p=UV*2.-1.;
		float edge=abs(p.x)*.78+.10*p.y*p.y;
		float curl=.035*sin(8.*p.y+p.x*4.)+.014*sin(19.*p.y-p.x*7.);
		float d=mix(-.24,1.16,reveal)-edge+curl;
		float mask=smoothstep(-.16,.16,d)*smoothstep(.09,.53,reveal);
		float rim=exp(-d*d*195.)*smoothstep(0.,.18,reveal)*(1.-smoothstep(.8,1.,reveal));
		float glints=smoothstep(.92,1.,grain(floor(UV*vec2(174.,72.))));
		panel.rgb+=vec3(1.,.69,.26)*panel.a*rim*(.33+.72*glints);
		panel*=mask;
	}
	COLOR=panel;
}
