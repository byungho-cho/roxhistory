shader_type canvas_item;
render_mode unshaded;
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
	COLOR = art;
}
