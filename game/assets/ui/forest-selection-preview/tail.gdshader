shader_type canvas_item;
render_mode unshaded;
void fragment(){
	vec2 p = UV*vec2(260.,100.)+vec2(560.,200.);
	vec2 uv = UV;
	if(p.x>527. && p.x<620. && p.y>166. && p.y<287.){
		vec2 tail = p-vec2(615.,230.);
		float weight = (1.-smoothstep(.48,1.,length((p-vec2(586.,226.))/vec2(56.,56.))))*(1.-smoothstep(597.,615.,p.x));
		float t = clamp((mod(TIME,10.)-3.02+.0025*tail.x)/2.24,0.,1.);
		float stroke = .163*smoothstep(0.,.34,t)-.235*smoothstep(.34,.64,t)+.072*smoothstep(.64,1.,t);
		float a = stroke*weight;
		uv += (mat2(vec2(cos(a),-sin(a)),vec2(sin(a),cos(a)))*tail-tail)/vec2(260.,100.);
	}
	vec4 art=texture(TEXTURE,uv);
	if(uv.x<=0. || uv.x>=1. || uv.y<=0. || uv.y>=1.) art.a=0.;
	float alpha=art.a;
	// Warm grazing sunlight on the rock face, in original painting coordinates.
	{
		vec2 q = p-vec2(746.,265.);
		float face = 1.-smoothstep(.55,1.,length(vec2(q.x/316.,(q.y+.12*q.x)/176.)));
		float phase = TIME*(TAU/10.);
		float sun = .5-.5*cos(phase);
		float axis = q.x+.48*q.y+11.*sin(.031*q.y);
		float distance_to_ray = (axis-310.*sin(phase-PI))*.006;
		float light = exp(-distance_to_ray*distance_to_ray)*sun;
		float luma = dot(art.rgb,vec3(.299,.587,.114));
		// Preserve dark recessed figures while catching the painted bevels.
		float lip = smoothstep(.61,.81,luma);
		float rock = smoothstep(.23,.58,luma);
		vec3 warmth = vec3(1.,.80,.46);
		art.rgb *= 1.-face*(.095*(1.-sun)+.18*(1.-rock));
		art.rgb += face*warmth*(.08*lip+light*(.115*rock+.23*lip));
	}
	COLOR = vec4(art.rgb,alpha);
}
