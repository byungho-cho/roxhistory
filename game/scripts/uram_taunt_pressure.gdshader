shader_type canvas_item;
render_mode unshaded;
uniform float age=0.;
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float n=0.;float a=.5;for(int i=0;i<3;i++){n+=a*noise(p);p=p*2.03+3.2;a*=.5;}return n;}
float square_value(float v){return v*v;}
void fragment(){
	vec2 p=UV*vec2(2400.,1400.)-vec2(1200.,700.);
	vec2 ground=vec2(p.x,p.y/.46);
	float r=length(ground);
	// Bound both fronts, including the delayed ash. Beyond three Gaussian
	// widths the contribution is below one 8-bit alpha step.
	float lead=clamp(age/.94,0.,1.);
	float rear=clamp((age-.075)/.94,0.,1.);
	float margin=104.+164.*lead;
	if ((r>12.+1160.*lead+margin || r<12.+1160.*rear-margin-30.)
			&& (age>.32 || dot(p,p)>115600.)) discard;
	float angle=atan(ground.y,ground.x);
	float n=fbm(ground*.025+vec2(age*2.,-age));
	float band=0.;float hot=0.;float ash=0.;
	for(int i=0;i<2;i++){
		float t=age-float(i)*.075;
		if(t<=0. || t>=.94) continue;
		float u=t/.94;
		float radius=12.+1160.*u;
		float breakup=(n-.42)*(10.+u*33.)+sin(angle*11.+t*4.)*(3.+u*8.);
		float d=r-radius-breakup;
		float life=smoothstep(0.,.025,t)*(1.-smoothstep(.66,.94,t))*(1.-.48*float(i));
		float texture=.35+.65*n;
		band+=exp(-square_value(d/(21.+u*31.)))*life*texture;
		hot+=exp(-square_value((d-9.)/(2.4+u*4.)))*life*smoothstep(.26,.7,n);
		ash+=exp(-square_value((d+30.)/(28.+u*42.)))*life*(.35+.65*n);
	}
	float glint=exp(-age*22.)*smoothstep(0.,.014,age)*exp(-dot(p/vec2(95.,110.)+vec2(0,.45),p/vec2(95.,110.)+vec2(0,.45)));
	float energy=clamp(band*.44+hot*.48+glint*.68,0.,.80);
	float dust=ash*.18;
	vec3 gold=mix(vec3(.97,.37,.065),vec3(1.,.89,.51),clamp(hot+glint,0.,1.));
	vec3 col=mix(vec3(.39,.29,.19),gold,energy/max(.001,energy+dust));
	float flash=exp(-age*5.8);
	COLOR=vec4(col+vec3(.52,.14,.012)*flash,clamp(energy*(1.+.66*flash)+dust,0.,.96));
}
