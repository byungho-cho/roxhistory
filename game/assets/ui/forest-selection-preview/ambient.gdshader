shader_type canvas_item;
render_mode unshaded;
uniform sampler2D carving : source_color, filter_linear_mipmap, repeat_disable;
uniform int chapter = 1;
void fragment(){
	vec2 p = UV * vec2(2000.,720.);
	float canopy = (1.-smoothstep(0.,175.,p.y))*smoothstep(240.,740.,abs(p.x-1000.));
	float grass = smoothstep(535.,720.,p.y);
	float breeze = sin(p.x*.018+TIME*1.25)*sin(TIME*.87+p.y*.032);
	vec2 uv = UV;
	uv.x += (canopy*1.65+grass*.85)*breeze/2000.;
	if(chapter!=1){
		vec2 lake = chapter==2 ? vec2(860.,411.) : vec2(848.,468.);
		vec2 radius = chapter==2 ? vec2(154.,44.) : vec2(94.,20.);
		float mask = 1.-smoothstep(.45,1.,length((p-lake)/radius));
		uv.y += mask*sin(p.y*.67+p.x*.03+TIME*2.)*1.15/720.;
	}
	vec4 art = texture(TEXTURE,uv);
	if(chapter==1){
		float ray = sin(.048*(p.x+p.y*.48)+TIME*.38);
		art.rgb += vec3(1.,.96,.65)*.05*pow(.5+.5*ray,5.)*(1.-smoothstep(60.,460.,length(p-vec2(585.,180.))));
	}
	// Across the river only the pale incisions catch a passing shaft of sun.
	if(chapter==2 && p.x>1270. && p.x<1480. && p.y>216. && p.y<324.){
		vec2 q = p-vec2(1374.,271.);
		float face = 1.-smoothstep(.56,1.,length(vec2(q.x/99.,(q.y+.16*q.x)/39.)));
		float t = mod(TIME,12.);
		float travel = (t-6.)*34.;
		float axis = q.x+.23*(q.y+.205*q.x);
		float d = axis-travel;
		float core = exp(-d*d/18.);
		float soft_beam = exp(-d*d/155.);
		float trail = exp(-(d+7.)*(d+7.)/225.);
		float sun = face*(.55*core+.30*soft_beam+.15*trail);
		vec2 local = vec2(q.x,q.y+.205*q.x);
		vec2 glyph = (local/vec2(.315,.30)+vec2(127.,46.))/vec2(260.,100.);
		vec4 whale = texture(carving,clamp(glyph,vec2(0.),vec2(1.)));
		// Subdue the smaller markings under the distant stone's cool haze.
		float veil = 1.-smoothstep(.56,1.,length(local/vec2(99.,40.)));
		vec3 base = art.rgb;
		vec3 soft = (texture(TEXTURE,uv+vec2(.003,.007)).rgb+texture(TEXTURE,uv-vec2(.003,.007)).rgb+
			texture(TEXTURE,uv+vec2(.002,-.006)).rgb+texture(TEXTURE,uv-vec2(.002,-.006)).rgb)*.25;
		art.rgb = mix(base,soft,.72*veil);
		float lip = smoothstep(.25,.73,whale.g);
		vec3 stone = art.rgb*vec3(.65,.63,.61)+vec3(.04,.036,.035);
		vec3 gold = mix(art.rgb,vec3(.99,.865,.605),.68);
		vec3 figure = mix(stone,gold,lip);
		figure += vec3(1.,.88,.59)*sun*(.30+.29*lip);
		art.rgb = mix(art.rgb,figure,whale.a*.92);
		art.rgb += vec3(1.,.85,.58)*soft_beam*face*.032;
	}
	// Warm grazing sunlight on the rock face, in original painting coordinates.
	if(chapter==3 && p.x>425. && p.x<1100. && p.y>70. && p.y<450.){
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
	COLOR = art;
}
