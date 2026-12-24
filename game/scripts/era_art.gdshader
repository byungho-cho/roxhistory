shader_type canvas_item;
render_mode unshaded;
uniform int era = 0;
uniform float clock_s = 0.;
uniform float inspect = 0.;
uniform vec2 card_size;
uniform bool wide = false;
float flare(vec2 r, float s){
	vec2 a=abs(r);
	float k=length(r)*s;
	return .7*exp(-k*k*.05)+exp(-(min(a.x,a.y)*26.+length(a))*s*.34);
}
float seed2(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float field(vec2 p){
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 a=floor(p);
	return mix(mix(seed2(a),seed2(a+vec2(1,0)),f.x),mix(seed2(a+vec2(0,1)),seed2(a+1.),f.x),f.y);
}
float cloud(vec2 p){
	return .55*field(p)+.3*field(p*2.35+4.1)+.15*field(p*5.+.42);
}
float ridge(float d,float w){
	return 1.-smoothstep(0.,w,abs(d));
}
float ripple(vec2 p,float t){
	vec2 a=p*vec2(34.,264.);
	a.x+=.74*sin(18.*p.y+2.15*t);
	float grit=field(a+vec2(-t*1.17,.81*t));
	float wave=.5+.5*sin(a.y*2.6-5.1*t+grit*6.28);
	return smoothstep(.51,.85,grit*.78+wave*.22);
}
vec3 hearth(vec3 rgb,vec2 p,float t){
	// Daylight reflected between moving ripples within the riverbanks.
	if(p.x<.446 && p.y>.25 && p.y<.405){
		float shimmer=ripple(p,t);
		float channel=smoothstep(.254,.268,p.y+p.x*.088)*(1.-smoothstep(.382,.398,p.y+p.x*.177));
		channel*=1.-smoothstep(.24,.446,p.x);
		float shore=smoothstep(.0,.21,rgb.b-.72*rgb.r+.03);
		rgb+=vec3(1.,.96,.65)*shimmer*shore*channel*.66;
	}
	// Fire lives just above the logs. Each tongue has its own ascent and bend.
	vec2 q=(vec2(p.x-.493,.489-p.y))*vec2(23.,29.);
	if(abs(q.x)<1.7 && q.y>-.26 && q.y<2.7){
		float z=max(0.,q.y);
		float n=field(vec2(q.x*2.-t*.46,z*2.64-t*6.4));
		float heat=.88+.145*sin(11.7*t)+.14*sin(t*5.26)+.13*n;
		float height=z/heat;
		float dx=q.x+.19*z*sin(t*7.-z*5.)+.39*(n-.5);
		float core=1.-height*.65-abs(dx)*1.27;
		float side=.55-height*.48-abs(dx-.64+.33*z)*1.32;
		float inner=.65-height*.60-abs(dx+.52-.17*z+.11*sin(z*4.+t*6.))*1.63;
		float fire=max(max(core,side),inner)+.36*(n-.55);
		float alpha=smoothstep(.015,.25,fire)*smoothstep(-.13,.11,q.y);
		vec3 hot=mix(vec3(1.,.20,.012),vec3(1.17,1.02,.43),smoothstep(.04,.56,fire));
		rgb=mix(rgb,hot,alpha);
	}
	if(p.y>.23 && p.y<.467 && abs(p.x-.49)<.115){
		float h=(.466-p.y)*5.;
		float curl=.493+.044*h*sin(t*2.1-4.*h)+.024*h;
		float plume=ridge(p.x-curl,.009+.057*h)*ridge(h-.51,.51);
		float density=cloud(p*vec2(48.,23.)+vec2(-.51*t,1.22*t));
		rgb=mix(rgb,vec3(1.,.873,.67),plume*smoothstep(.25,.72,density)*.41);
	}
	if(p.y<.36){
		vec2 d=(p-vec2(.128,.119))*vec2(1.,1.5);
		float beams=pow(max(0.,sin(atan(d.y,d.x+.0001)*17.+.78*sin(.94*t))),6.);
		float sunlight=smoothstep(.01,.13,d.y)*(1.-smoothstep(.21,.44,length(d)));
		rgb+=vec3(1.,.81,.32)*sunlight*(.19*beams+.045);
	}
	return rgb;
}
vec3 bronze(vec3 rgb,vec2 p,float t){
	// Mist behind the posts; respect dark boughs and preserve the village foreground.
	if(p.y>.12 && p.y<.44){
		float veil=cloud(vec2(p.x*7.-t*.37,p.y*33.+.12*sin(t)));
		float distant=ridge(p.y+.062*p.x-.302,.059)+.85*ridge(p.y+.06*p.x-.38,.04);
		float behind=smoothstep(.70,.737,p.x)*smoothstep(-.05,.11,rgb.b-rgb.r);
		float mist=smoothstep(.26,.73,veil)*distant*behind;
		rgb=mix(rgb,vec3(.88,1.,.977),.44*mist);
	}
	if(p.x>.723 && p.y>.335 && p.y<.445){
		rgb+=vec3(.62,.97,1.)*.45*ripple(p,t)*smoothstep(.08,.23,rgb.b-rgb.r);
	}
	vec2 disk=(p-vec2(.418,.348))*vec2(1.,1.426);
	float r=length(disk);
	if(r<.249){
		float band=p.x+.54*p.y;
		float sweep=.12+fract(.102+t*.202)*1.54;
		float etched=smoothstep(.018,.31,rgb.r-rgb.b);
		float sheen=(.36*ridge(band-sweep,.113)+.34*ridge(band-sweep,.024)+.16*ridge(band-sweep+.064,.018));
		rgb+=vec3(1.,.87,.47)*sheen*(.14+.96*etched)*(1.-smoothstep(.209,.236,r));
		float relight=ridge(r-.219,.014)*pow(max(0.,cos(atan(disk.y,disk.x+.00001)-1.26*t+1.7)),19.);
		rgb+=vec3(.92,.76,.35)*relight;
	}
	return rgb;
}
vec3 sunset(vec3 rgb,vec2 p,float t){
	if(p.y<.415){
		float h=cloud(p*vec2(5.,24.)-vec2(t*.28,t*.03));
		float sky=1.-smoothstep(.11,.235,p.y);
		float ridge_fog=ridge(p.y+.096*p.x-.254,.044)*(1.-smoothstep(.37,.51,p.x));
		float amount=(sky*.21+ridge_fog*.34)*smoothstep(.33,.73,h);
		rgb=mix(rgb,vec3(.998,.787,.693),amount);
		vec2 ray=(p-vec2(.143,.084))*vec2(1.,1.5);
		float shaft=ridge(ray.x-.78*ray.y-.039*sin(.96*t),.044)+.54*ridge(ray.x-1.27*ray.y-.053*sin(.85*t),.071);
		rgb+=vec3(1.,.59,.279)*shaft*smoothstep(.02,.14,ray.y)*.204*(1.-smoothstep(.15,.37,p.y));
	}
	return rgb;
}
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
	vec2 ratio=card_size/vec2(2.,3.);
	vec2 visible=ratio/max(ratio.x,ratio.y);
	vec2 focus=vec2(.5,.28);
	if(wide){focus=vec2(.495,era==0?.385:.33);visible*=min(1.86,.55/visible.y);}
	vec2 p=focus+(UV-(wide?vec2(.228,.47):focus))*visible/(1.+.042*inspect);
	if(era>=3){
    p=(UV-vec2(.5,.32))*vec2(.987,.987*card_size.y/card_size.x)+vec2(.5,.46);
    p.y=clamp(p.y,.009,.99);
    p=(p+vec2(float((era-3)%2),floor(float(era-3)/2.)))*.5;
 }
 vec3 rgb=texture(TEXTURE,p).rgb;
	float t=clock_s;
	float saturation=era==0?1.04:.82+.16*inspect;
	rgb=mix(vec3(dot(rgb,vec3(.286,.6,.114))),rgb,saturation);
	if(era==0){
		rgb=hearth(rgb,p,t);
		vec2 d=(p-vec2(.493,.478))*vec2(1.,1.5);
		float f=.76+.15*sin(14.*t)+.07*sin(29.*t)+.12*cos(8.*t);
		rgb+=vec3(1.,.55,.075)*f*(.22*exp(-dot(d,d)*225.)+.22*exp(-dot(d,d)*36.));
		vec2 sun=(p-vec2(.128,.119))*vec2(1.,1.5);
		rgb+=vec3(1.,.81,.4)*exp(-dot(sun,sun)*22.)*(.19+.09*cos(2.*t));
	}else{
		rgb*=.88+.10*inspect;
		if(era==1){
			rgb=bronze(rgb,p,t);
			vec2 d=(p-vec2(.454,.325))*vec2(1.,1.5);
			float glint=pow(.5+.5*cos(t*1.8-2.9),8.);
			rgb+=vec3(1.,.83,.42)*(.19+.8*glint)*flare(d,59.);
					}else{
			if(era==2)rgb=sunset(rgb,p,t);
			float m=p.x+.38*p.y+.024*sin(t*.87);
			rgb+=vec3(1.,.59,.28)*(1.-smoothstep(.06,.52,p.y))*(.11+.11*pow(.5+.5*cos(31.*m),4.));
		}
	}
	vec3 base=era==0?vec3(.125,.059,.028):(era==1?vec3(.021,.096,.105):vec3(.103,.043,.073));
	if(era==4)base=vec3(.032,.107,.119);if(era==5)base=vec3(.143,.053,.032);if(era==6)base=vec3(.042,.057,.127);
	float shade=smoothstep(.435,.73,UV.y);
	if(wide)shade=smoothstep(.285,.53,UV.x);
	rgb*=1.-.27*smoothstep(.36,.55,abs(UV.x-.5));
	rgb=mix(rgb,base,shade*(wide?1.:.947));
	rgb*=1.-.25*smoothstep(.80,1.,UV.y);
	vec2 edge=min(UV,1.-UV)*card_size;
	rgb*=.69+.31*smoothstep(.0,9.,min(edge.x,edge.y));
	COLOR=vec4(rgb,1.)*tint;
}
