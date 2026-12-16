shader_type canvas_item;
render_mode unshaded;
uniform bool interior=false;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
	vec2 q=UV-.5;
	float vignette=smoothstep(.13,.705,length(q));
	vec3 rgb=textureLod(TEXTURE,UV,interior?1.2:2.9).rgb;
	float ink=dot(rgb,vec3(.36,.48,.16));
	if(interior){
		float shadow=1.-smoothstep(.16,.83,UV.y);
		rgb=mix(vec3(.032,.076,.105),vec3(.09,.207,.232),.16+shadow*.56+ink*.35);
		rgb+=vec3(.14,.083,.025)*smoothstep(.44,1.,UV.x)*shadow*.33;
	}else{
		rgb=mix(rgb*.39,vec3(.03,.078,.121),.32+.42*vignette);
	}
	COLOR=vec4(rgb,1.)*tint;
}
