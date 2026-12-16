shader_type canvas_item;
render_mode unshaded;
uniform float seam=.34;
uniform float aspect=4.9;
uniform float clock=0.;
uniform float height_px=164.;
// The field, rim and inset all follow this same contour. Units are UI pixels.
float round_edge(vec2 edge, float r) {
	vec2 q=vec2(r)-edge;
	return r-length(max(q,vec2(0.)))-min(max(q.x,q.y),0.);
}
float stroke(float x,float half_width,float aa) {
	return 1.-smoothstep(half_width-aa,half_width+aa,abs(x));
}
// Tapered, curved engraving on either side of a small central leaf.
float frond(vec2 p, float reach,float aa){
	float u=clamp((p.x-12.)/reach,0.,1.);
	float arc=6.4+6.8*(1.-u)*(1.-u)-1.45*sin(u*3.14159);
	float bell=4.*u*(1.-u);
	float width=bell*(1.8-1.05*u);
	return stroke(p.y-arc,width,aa)*smoothstep(0.,.12,bell);
}
void fragment(){
	vec2 uv=UV;
	float x=uv.x/seam;
	vec3 sky=texture(TEXTURE,vec2(clamp(.09+x*.83,0.,1.),uv.y*.49+.21)).rgb;
	vec3 hills=texture(TEXTURE,vec2(.11+uv.x*.86,.12+.67*uv.y)).rgb;
	float lume=dot(hills,vec3(.27,.56,.17));
	vec3 jade=mix(vec3(.025,.072,.11),vec3(.025,.172,.187),1.-uv.y);
	jade+=vec3(.044,.102,.103)*lume;
	jade+=.105*vec3(.09,.46,.42)*smoothstep(.51,.92,uv.x);
	jade+=vec3(.2,.18,.08)*pow(1.-uv.y,12.)*.29;
	vec3 ink=mix(jade,sky*(1.-.55*uv.y),1.-smoothstep(.36,1.05,x));
	ink+=vec3(.46,.24,.04)*exp(-5.*length(vec2((uv.x-seam*.82)*aspect,uv.y+.14)));
	float sweep=abs(uv.x+.15*uv.y-clock*.72+.27);
	ink+=vec3(.42,.28,.08)*(1.-smoothstep(0.,.27,sweep))*exp(-20.*uv.y);
	vec2 sz=height_px*vec2(aspect,1.);
	vec2 p=min(uv,1.-uv)*sz;
	float edge=round_edge(p,18.);
	float aa=clamp(fwidth(edge)*.59,.28,1.16);
	float corner=1.-smoothstep(14.,60.,length(p));
	float angle=.5+.5*cos(11.*uv.x-2.95*uv.y);
	float shine=exp(-11.*sweep);
	float reflect=clamp(.22+.25*angle+.18*(1.-uv.y)+.21*corner+.30*shine,0.,1.);
	vec3 light=mix(vec3(.72,.445,.174),vec3(1.,.938,.68),reflect);
	vec3 antique=vec3(.34,.174,.062);
	vec3 inset=mix(vec3(.018,.061,.070),vec3(.072,.168,.151),reflect);
	ink=mix(ink,inset,(1.-smoothstep(2.7,11.,edge))*.82);
	ink=mix(ink,inset,corner*.46);
	// Soft warm light just inside the edge.
	ink+=vec3(.21,.112,.025)*exp(-abs(edge-3.)*.18)*(.58+corner);
	float inkline=stroke(edge-5.35,.38,aa);
	ink=mix(ink,light,inkline*(.32+.32*corner+.12*angle));
	float breadth=1.21+.50*corner;
	float cross_section=clamp((edge-.23)/(2.*breadth),0.,1.);
	float spec=1.-smoothstep(.03,.58,abs(cross_section-.41));
	vec3 brass=mix(antique,light,.28+.72*spec);
	brass+=vec3(.14,.107,.083)*exp(-13.*abs(cross_section-.39));
	ink=mix(ink,brass,stroke(edge-breadth-.23,breadth,aa));
	if(max(p.x,p.y)<55.){
		float stalk=max(frond(p,36.,aa), frond(p.yx,25.,aa));
		vec2 axis=vec2(p.x+p.y-25.0,p.x-p.y)*.7071068;
		float almond=abs(axis.y)+.075*axis.x*axis.x;
		float bud=1.-smoothstep(2.15-aa,2.15+aa,almond);
		float vein=stroke(axis.y,.32,aa)*smoothstep(-1.,3.,axis.x);
		vec3 gleam=mix(light,vec3(1.,.957,.72),.28+.22*cos(.38*axis.x));
		ink=mix(ink,gleam,stalk);
		ink=mix(ink,gleam*(1.-.55*vein),bud);
	}
	COLOR=vec4(ink,COLOR.a*smoothstep(0.,aa*1.7,edge));
}
