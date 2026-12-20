shader_type canvas_item;
render_mode unshaded;
uniform vec2 offset;
uniform vec2 span;
uniform int tier;
uniform int variant_id;
uniform int state;
float edge(sampler2D art,vec2 q,vec2 d) {
	return min(min(texture(art,q+d).a,texture(art,q-d).a),
			   min(texture(art,q+vec2(d.x,-d.y)).a,texture(art,q+vec2(-d.x,d.y)).a));
}
void fragment(){
	vec2 p=UV;
	if(tier==0 && variant_id==1){
		p.x=1.-p.x;
		p.y-=.062*sin(4.4*p.x)*(1.-smoothstep(.15,.8,p.y));
	} else if(tier==0 && variant_id==2){
		p.y-=.087*(1.-smoothstep(.1,.7,p.y))*(.56+.44*sin(11.*p.x));
		p.x+=(p.x-.5)*.09*(1.-p.y);
	}
	vec2 q=offset+span*p;
	vec4 src=texture(TEXTURE,q);
	float light=1.-p.y;
	float lum=dot(src.rgb,vec3(.26,.63,.11));
	vec3 rock;
	if(tier==0){
		// The existing stage number is covered by a shallow, shaded seat for live lettering.
		vec2 d=(p-vec2(.497,.525))/vec2(.14,.28);
		float seat=1.-smoothstep(.91,1.65,length(d));
		float l=mix((lum-.4)*1.24+.41,.41+.035*light,seat);
		rock=mix(vec3(.093,.111,.13),vec3(.70,.77,.80),l);
		rock+=vec3(.13,.10,.045)*smoothstep(.53,1.,light);
		rock-=vec3(.09,.072,.042)*seat;
		rock+=vec3(.039,.03,.015)*(1.-UV.x);
		rock+=vec3(.07,.054,.012)*(p.x-UV.x);
		rock+=vec3(.045,.065,.013)*(smoothstep(.77,.97,p.y));
		rock+=vec3(.12,.11,.075)*smoothstep(.54,.78,lum)*(1.-seat);
	}else{
		float red=smoothstep(.045,.49,src.r-src.g);
		vec2 delta=(p-vec2(.476,tier==1?.51:.505))/vec2(tier==1?.129:.17,tier==1?.22:.19);
		float seat=1.-smoothstep(.9,1.42,length(delta));
		float name=(1.-smoothstep(.275,.325,abs(p.x-.49)))*smoothstep(tier==1?.682:.759,tier==1?.727:.79,p.y);
		rock=mix(vec3(.16,.115,.122),vec3(.68,.55,.48),lum);
		rock=mix(rock,vec3(src.r*.74+.09,lum*.48+.035,lum*.3+.08),red);
		rock=mix(rock,vec3(.247,.162,.153)+.102*light,max(seat,name));
		rock+=vec3(.11,.06,.015)*red*light;
		rock+=vec3(.18,.14,.11)*red*smoothstep(.58,.94,lum);
	}
	rock*=.76+.24*smoothstep(.00,.27,light);
	if(state==2){
		float rim=1.-edge(TEXTURE,q,span*vec2(.024,.036));
		float soft=1.-edge(TEXTURE,q,span*vec2(.056,.086));
		rock=mix(rock,vec3(.78,.43,.10),.25*soft+.06);
		rock=mix(rock,vec3(1.,.765,.30)+vec3(.08,.16,.26)*light,.99*rim);
		rock+=vec3(.12,.07,.014)*light;
	}
	if(state==3){
		// Warm light through the upper seam. Keep the lower silhouette for the selection ring.
		float rim=1.-edge(TEXTURE,q,span*vec2(.019,.03));
		float haze=1.-edge(TEXTURE,q,span*vec2(.074,.084));
		float h=1.-smoothstep(.22,.68,UV.y);
		vec2 v=vec2(abs(UV.x-.5),UV.y);
		float seam=abs(v.x-.23-.065*sin(v.y*10.)-.016*sin(v.y*32.));
		float vein=(1.-smoothstep(.002,.016,seam))*(1.-smoothstep(.31,.53,v.y));
		float warmth=max(haze*h,.68*vein);
		rock=mix(rock,vec3(.99,.53,.115),.74*warmth);
		rock=mix(rock,vec3(1.,.92,.56),max(rim*h,vein*.98));
	}
	if(state==0)rock=vec3(dot(rock,vec3(.29,.6,.11))*.78);
	COLOR=vec4(rock,src.a);
}