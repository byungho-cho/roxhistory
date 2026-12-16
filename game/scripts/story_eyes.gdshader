shader_type canvas_item;
render_mode unshaded;
uniform int expression=-1;
uniform float closed=0.;
uniform float glance=0.;

// A separate upper lid is swept across the open eye. The iris tracks the prompt
// within the eye white. Preserve the silhouette, eyebrows, and outer lashes.
vec3 eye(sampler2D atlas, vec2 uv, vec2 center, vec2 extent, vec2 iris, vec3 source) {
	vec2 delta=uv*1254.-center;
	vec2 p=delta/extent;
	float dist=length(p);
	if(dist>1.12) return source;
	float zone=1.-smoothstep(.89,1.04,dist);
	vec2 offset=glance*vec2(-.078,.134)*extent;
	vec2 a=(uv*1254.-iris)/extent;
	float track=1.-smoothstep(.47,.75,length(a));
	vec3 iriscolor=texture(atlas,uv-offset*track/1254.).rgb;
	vec3 ink=mix(source,iriscolor,zone);
	float lid=mix(-1.24,.08,closed)+(.38-.23*(1.-closed))*p.x*p.x;
	float cover=1.-smoothstep(lid-.058,lid+.058,p.y);
	cover=max(cover,smoothstep(.74,.99,closed));
	vec3 skin=mix(vec3(.96,.55,.30),vec3(1.,.73,.51),clamp(.52+.5*p.y,0.,1.));
	float lash=(1.-smoothstep(.05,.137,abs(p.y-lid)))*(1.-smoothstep(.60,.82,abs(p.x)));
	vec3 paint=mix(ink,skin,cover);
	paint=mix(paint,vec3(.17,.045,.021),lash*smoothstep(.18,.53,closed));
	return mix(ink,paint,zone);
}
void fragment(){
	vec3 col=COLOR.rgb;
	if(expression<0){
		col=eye(TEXTURE,UV,vec2(553.,466.),vec2(68.,57.),vec2(574.,464.),col);
		col=eye(TEXTURE,UV,vec2(705.,436.),vec2(42.,49.),vec2(713.,434.),col);
	}else if(expression==0){
		col=eye(TEXTURE,UV,vec2(313.,262.),vec2(35.,31.),vec2(326.,262.),col);
	}else if(expression==1){
		col=eye(TEXTURE,UV,vec2(950.,255.),vec2(35.,32.),vec2(964.,255.),col);
		col=eye(TEXTURE,UV,vec2(1030.,242.),vec2(21.,27.),vec2(1034.,242.),col);
	}
	COLOR.rgb=col;
}
