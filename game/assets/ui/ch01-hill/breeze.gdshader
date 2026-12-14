shader_type canvas_item;
render_mode unshaded;
uniform vec2 camp_center;
uniform float camp_scale = 1.;
uniform float age = 0.;
uniform float arrival = 0.;

uniform float plane_height=720.;
uniform int depth_band=0;
varying float level;
void vertex() {
	float a=depth_band==0 ? 0. : (depth_band==1 ? 202. : 489.);
	float b=depth_band==0 ? 244. : (depth_band==1 ? 551. : 720.);
	level=mix(a,b,UV.y);
	UV.y=level/720.;
	VERTEX.y*= (b-a)/720.;
	VERTEX.y+=a/720.*plane_height;
}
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
	float alpha=1.;
	if(depth_band==0) src.x-=arrival*3.;
	if(depth_band==1) alpha=smoothstep(202.,244.,level);
	if(depth_band==2) {
		alpha=smoothstep(489.,551.,level);
		src.x+=arrival*7.;
		src.y-=arrival*3.;
	}
	vec3 color = texture(TEXTURE,src/vec2(2000.,720.)).rgb;
	float cloud=sin(p.x*.007+p.y*.011+age*.28)+.42*sin(p.y*.027+p.x*.004+age*.21);
	color *= 1.-.055*smoothstep(.05,1.38,cloud)*smoothstep(310.,500.,p.y);
	vec2 coals=local-vec2(148.,0.);
	vec2 canvas=(local-vec2(16.,-42.))/vec2(56.,34.);
	float glow=exp(-dot(canvas,canvas))*.23 + exp(-dot(coals/vec2(48.,10.),coals/vec2(48.,10.)))*.31;
	color+=vec3(1.,.47,.09)*glow*(.87+.08*sin(age*7.)+.05*sin(age*12.7));
	COLOR=vec4(color,alpha);
}
