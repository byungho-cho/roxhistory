shader_type canvas_item;
render_mode unshaded;
uniform float seconds=0.;
uniform bool tall=false;
varying vec4 tint;
void vertex(){tint=COLOR;}
float hash2(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float field(vec2 p){
	vec2 f=fract(p); f=f*f*(3.-2.*f);
	vec2 a=floor(p);
	return mix(mix(hash2(a),hash2(a+vec2(1,0)),f.x),mix(hash2(a+vec2(0,1)),hash2(a+1.),f.x),f.y);
}
uniform bool still=false;
float pulse(float s){
    return smoothstep(0.,.083,s)*(1.-smoothstep(.136,.265,s));
}
// The upper lid covers the iris. The lower lid rises to meet it in a smile.
vec3 wink(vec3 src, vec2 pos, float t){
    float phase=mod(t,10.81);
    float lid=pulse(phase-1.81)+pulse(phase-5.06)+pulse(phase-9.59);
    bool far_eye=pos.x>470.;
    vec2 q=pos-(far_eye?vec2(534.,583.):vec2(389.,593.));
    vec2 r=q/(far_eye?vec2(34.,42.):vec2(46.,45.));
    float x=r.x*(far_eye?1.:-1.);
    float y=r.y+x*.035;
    float catchlight=length(pos-(far_eye?vec2(529.,571.):vec2(404.,583.)));
    src+=vec3(.95,.68,.35)*.13*(1.-smoothstep(3.,11.,catchlight))*pow(max(0.,sin(3.6*t-.6)),4.);
    if(lid>.001){
        float cover=1.-smoothstep(1.01,1.19,length(vec2(x,y+.015)));
        cover=max(cover,(1.-smoothstep(.19,.245,abs(y+.065+.32*(x-1.))))*smoothstep(.8,.93,x)*(1.-smoothstep(1.21,1.28,x)));
        float arch=-.06+.34*x*x;
        float upper=mix(-1.06+.55*x*x,arch,lid);
        float lower=mix(1.05-.34*x*x,arch,pow(lid,1.8));
        vec3 flesh=mix(vec3(1.,.63,.39),vec3(1.,.789,.564),.42+.46*clamp(.45-y*.45-x*.56,0.,1.));
        flesh-=vec3(0.,.105,.092)*smoothstep(.36,1.,y);
        flesh-=vec3(.0,.08,.08)*exp(-pow(abs(y-upper+.16)*9.,2.));
        float border=1.-smoothstep(-.035,.035,min(y-upper,lower-y));
        float hide=max(border,smoothstep(.69,.92,lid))*smoothstep(.0,.22,lid);
        src=mix(src,flesh,cover*hide);
        float lash=1.-smoothstep(.078,.124,abs(y-upper)*(.82+.9*x*x));
        src=mix(src,vec3(.129,.043,.021),lash*(1.-smoothstep(.82,.94,abs(x)))*smoothstep(.01,.19,lid));
    }
    return src;
}
float ease_bell(float t,float a,float b,float c){
    return smoothstep(a,b,t)*(1.-smoothstep(b,c,t));
}
vec2 hinge(vec2 p,vec2 pivot,float a){
    float s=sin(a), c=cos(a);
    return pivot+mat2(vec2(c,s),vec2(-s,c))*(p-pivot);
}
// Silhouette of the raised forearm, in original plate coordinates.
float mask_arm(sampler2D tex, vec2 p){
 vec3 src=texture(tex,p/vec2(1122.,1402.)).rgb;
 // Background highlights are neutral or cool blue. Keep outline by geometric clipping.
 float h=smoothstep(675.,681.,p.x)*(1.-smoothstep(1081.,1085.,p.x));
 float top=878.-clamp((p.x-701.)*.89,0.,32.);
 top=mix(top,755.,clamp((p.x-737.)/95.,0.,1.));
 top=mix(top,718.,clamp((p.x-834.)/14.,0.,1.));
 top=mix(top,695.,clamp((p.x-848.)/56.,0.,1.));
 top=mix(top,662.,clamp((p.x-904.)/35.,0.,1.));
 top=mix(top,665.,clamp((p.x-940.)/10.,0.,1.));
 top=mix(top,680.,clamp((p.x-949.)/6.,0.,1.));
 if(p.x>955.)top=718.+4.*smoothstep(955.,985.,p.x)-7.*smoothstep(985.,1040.,p.x)+10.*smoothstep(1042.,1069.,p.x);
 if(p.x<701.)top=878.+.39*(p.x-701.);
 float bot=996.-.19*abs(726.-p.x);
 bot=mix(bot,926.,clamp((p.x-739.)/64.,0.,1.));
 bot=mix(bot,848.,clamp((p.x-811.)/55.,0.,1.));
 bot=mix(bot,813.,clamp((p.x-864.)/25.,0.,1.));
 bot=mix(bot,803.,clamp((p.x-890.)/65.,0.,1.));
 bot=mix(bot,795.,clamp((p.x-955.)/40.,0.,1.));
 bot=mix(bot,765.,clamp((p.x-995.)/49.,0.,1.));
 bot=mix(bot,747.,clamp((p.x-1045.)/32.,0.,1.));
 float warm=smoothstep(-.02,.07,src.r-src.b);
 float ink=1.-smoothstep(.15,.33,max(src.g,src.b));
 return h*max(warm,ink)*smoothstep(top-6.,top-2.,p.y)*(1.-smoothstep(bot+2.,bot+6.,p.y));
}

void fragment(){
	vec2 p=UV;
	if(tall)p.y=.037+p.y*.732;
		float t=seconds;
	vec2 dims=vec2(1122.,1402.);
	vec2 xy=p*dims;
	float inhaling=.5-.5*cos(1.87*t);
	float beat=mod(t,11.3);
	float welcome=ease_bell(beat,.26,.99,2.43)+.47*ease_bell(beat,4.30,5.23,6.78);
	vec2 sample_pos=xy;
	vec3 col=texture(TEXTURE,p).rgb;
	if(!still){
		// Breathing lift, held still at the waist. Keep the entire face rigid.
		float body=(1.-smoothstep(784.,1130.,xy.y))*(1.-smoothstep(515.,625.,xy.x));
		body*=smoothstep(207.,352.,xy.y)*smoothstep(-.015,.13,col.r-col.b);
		sample_pos.y+=4.15*inhaling*body;
		col=texture(TEXTURE,sample_pos/dims).rgb;
  if(xy.x>690. && xy.y>620. && xy.y<1002.){
    float a=.027*welcome*smoothstep(690.,812.,xy.x);
    vec2 q=hinge(xy,vec2(716.,962.),a);
    float old=mask_arm(TEXTURE,xy);
    float moved=mask_arm(TEXTURE,q);
    vec3 bank=col;
    if(old>.0 && moved<1.){
      // Only reveal the strip behind the arm. Uncovered scenery stays in world coordinates.
      vec2 uv_bg=xy+vec2(0.,16.);
      if(mask_arm(TEXTURE,uv_bg)>.25)uv_bg.y+=20.;
      bank=mix(col,texture(TEXTURE,uv_bg/dims).rgb,old);
    }
    col=mix(bank,texture(TEXTURE,q/dims).rgb,moved);
  }
	}
	if(!still && xy.x>315. && xy.x<584. && xy.y>525. && xy.y<657.)col=wink(col,sample_pos,t);
	vec2 sun=(p-vec2(.219,.08))*vec2(1.,1.25);
	float beam=pow(max(0.,cos(atan(sun.y,sun.x+.00001)*19.+sin(.91*t)*.82)),4.);
	col+=vec3(1.,.76,.39)*(.09+.069*sin(1.57*t)+.26*beam)*exp(-dot(sun,sun)*10.);
	if(p.y>.405 && p.y<.77 && p.x>.56){
		float wave=field(p*vec2(34.,245.)+vec2(-t*1.37,t*.93));
		float shine=pow(max(0.,sin(544.*p.y+wave*5.-3.7*t)),5.);
		col+=vec3(.65,.87,1.)*.64*shine*smoothstep(.55,.87,wave)*smoothstep(.055,.19,col.b-col.r);
	}
	vec2 d=(p-vec2(.78,.355))*vec2(1.,1.25);
	col+=vec3(1.,.49,.108)*(.39+.17*sin(14.*t)+.13*sin(22.*t))*exp(-dot(d,d)*719.);
	float edge=tall?UV.y-.046*sin(UV.x*3.141593):UV.x-.081*sin(UV.y*3.141593);
	float rim=1.-smoothstep(.002,.006,abs(edge-(tall?.943:.901)));
	float a=1.-smoothstep(tall?.943:.901,tall?.951:.909,edge);
	col*=1.-.32*smoothstep(.0,.10,.93-edge)*smoothstep(.775,.941,edge);
	col=mix(col,vec3(.96,.758,.38),rim);
	COLOR=vec4(col,max(a,rim))*tint;
}
