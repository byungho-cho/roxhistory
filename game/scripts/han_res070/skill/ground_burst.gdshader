shader_type canvas_item;
render_mode unshaded;
uniform float sec;
float hash21(vec2 p){
	vec3 h=fract(vec3(p.xyx)*.1031);
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float grain(vec2 p){
	vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+1.),f.x),f.y);
}
float cloud(vec2 p){return .55*grain(p)+.27*grain(p*2.06+3.1)+.13*grain(p*4.16-8.)+.05*grain(p*8.3+11.);}
float bell(float d,float w){float x=d/w;return exp(-x*x);}
void fragment(){
	vec2 screen=(UV-.5)*vec2(990.,446.);
	float t=sec;
	float shock=1.-exp(-6.8*t);
	float roll=1.-exp(-3.05*max(t-.025,0.));
	vec2 ground=vec2(screen.x,screen.y/.405);
	float r=length(ground);
	vec2 dir=ground/max(r,.1);
	float a=atan(dir.y,dir.x+.00001);
	float variation=1.+.07*cos(3.*a-.4)+.065*sin(5.*a+1.2)+.035*cos(8.*a);
	float lightRadius=(4.+302.*shock)*variation;
	float lightNoise=cloud(ground*.036-dir*t*3.);
	float distance=r-lightRadius-(lightNoise-.5)*17.*shock;
	float sparks=smoothstep(.25,.67,lightNoise+.11*sin(3.*a));
	float lightFade=1.-smoothstep(.09,.46,t);
	float sheet=bell(distance,5.+9.*shock)*smoothstep(.36,.78,lightNoise+.17*cos(5.*a))*lightFade;
	float rush=bell(distance+16.*shock,24.+8.*shock)*lightFade*(.22+.55*lightNoise);
	float flash=exp(-r/(9.+16.*shock))*(1.-smoothstep(.015,.26,t));
	// Advection rolls mineral dust up from the advancing front. The floor shadow stays low.
	vec2 wake=ground-dir*roll*103.;
	vec2 warp=vec2(cloud(wake*.018+7.),cloud(wake*.021-12.));
	float turb=cloud(wake*.032+warp*2.8+vec2(-t*.9,t*.72));
	float fine=cloud(wake*.067+warp*3.6-dir*t*1.6);
	float billows=.5+.5*sin(10.*a+3.4*grain(dir*3.+3.)-.8*roll);
	float front=(10.+251.*roll)*variation+(turb-.53)*32.*roll;
	float band=14.+34.*roll+11.*billows;
	float bulk=bell(r-front+13.*roll,band*(.72+.42*billows))+
		.46*bell(r-front+59.*roll,band*1.14)*fine;
	float density=smoothstep(.16,.86,turb*.70+fine*.30+.13*billows);
	float fade=smoothstep(.0,.11,t)*(1.-smoothstep(.41,1.49,t));
	float dust=clamp(bulk*(.26+.87*density)*fade,0.,.89);
	float shade=bell(r-front-7.*roll,band*1.14)*fade*(.12+.15*density);
	float upper=clamp(.34+.68*density+.22*bell(r-front,band*.44)+.22*(fine-.5),0.,1.);
	vec3 sand=mix(vec3(.34,.225,.145),vec3(.95,.79,.57),upper);
	sand=mix(sand,vec3(.57,.82,.87),.30*lightFade*sparks);
		// Wind rolls overlapping small banks of soil up from the first rebound.
	float clot=0., sun=0.;
	for(int i=0;i<12;i++){
		float k=float(i), h=fract(k*.618+.34), b=k*2.40+.29;
		float f=clamp((t-.012*mod(k,4.))/(.64+.35*h),0.,1.);
		float v=1.-pow(1.-f,2.6);
		vec2 center=vec2(cos(b),.38*sin(b))*(20.+123.*h)*v;
		center+=vec2(11.*v,-(13.+21.*h)*sin(3.14159*f));
		vec2 halfsize=vec2(8.+(19.+19.*h)*v,5.+(10.+14.*h)*v);
		vec2 z=(screen-center)/halfsize;
		float blob=1.-smoothstep(.39,1.18,length(z)+.74*(turb-.50)+.27*sin(3.*z.x-4.*z.y+k));
		float m=blob*smoothstep(0.,.09,f)*(1.-smoothstep(.31,1.,f))*(.56+.30*fine);
		sun+=m*clamp(.48-.32*z.y+.40*(fine-.5),0.,1.);
		clot+=m;
	}
	if(clot>.001){
		float cloudAlpha=min(.85,clot);
		vec3 tuft=mix(vec3(.46,.32,.22),vec3(.94,.79,.60),clamp(sun/clot+.30*(turb-.5),0.,1.));
		sand=mix(sand,tuft,cloudAlpha/max(.001,dust*(1.-cloudAlpha)+cloudAlpha));
		dust+=cloudAlpha*(1.-dust);
	}
	float light=clamp(.69*sheet+.42*rush+flash,0.,.92);
	vec3 col=mix(vec3(.34,.225,.14),sand,dust/max(.0001,dust+shade*(1.-dust)));
	float base=dust+shade*(1.-dust);
	vec3 shine=mix(vec3(.10,.59,.95),vec3(.86,.97,1.),clamp(.66*sheet+flash,0.,1.));
	float alpha=light+base*(1.-light);
	col=(shine*light+col*base*(1.-light))/max(.0001,alpha);
	COLOR=vec4(col,alpha);
}
