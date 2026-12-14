shader_type canvas_item;
render_mode unshaded;
uniform vec2 camp_center;
uniform float camp_scale = 1.;
uniform float age = 0.;
uniform float arrival = 0.;

void fragment(){
	vec2 p = UV * vec2(2000.,720.);
	// Keep the painted tent and pottery rigid, taper the correction across open grass.
	vec2 local = (p-camp_center)/camp_scale;
	vec2 camp = vec2(355.,449.)+local;
	float edge = camp_center.x + 147.*camp_scale;
	float blend = 1.-smoothstep(edge,1160.,p.x);
	float slope = 1.-smoothstep(485.,688.,p.y);
	vec2 src = mix(p,camp,blend*slope);
	float left_limit = camp_center.x-182.*camp_scale;
	if (p.x<left_limit) {
		float u=p.x/left_limit;
		src.x=mix(p.x,173.*u*(.20+.80*u),slope);
	}
	src.y = mix(p.y,src.y,smoothstep(80.,295.,p.y));
	float lawn = smoothstep(465.,610.,p.y);
	float breeze = sin(p.x*.024+age*.84+p.y*.013);
	float flutter = sin(p.x*.078-age*1.65+sin(p.y*.15));
	src.x += (breeze+.52*flutter)*lawn*1.45;
	src.x += arrival*(smoothstep(455.,715.,p.y)*6.-3.*(1.-smoothstep(10.,208.,p.y)));
	vec3 color = texture(TEXTURE,src/vec2(2000.,720.)).rgb;
	float cloud=sin(p.x*.007+p.y*.011+age*.28)+.42*sin(p.y*.027+p.x*.004+age*.21);
	color *= 1.-.055*smoothstep(.05,1.38,cloud)*smoothstep(310.,500.,p.y);
	COLOR=vec4(color,1.);
}
