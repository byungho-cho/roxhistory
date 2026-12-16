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
// Cel outlines along the underside. Use the exposed riverbank as the plate behind the elbow.
float underside(float x){
    float a=mix(994.,976.,smoothstep(706.,753.,x));
    a=mix(a,928.,clamp((x-753.)/49.,0.,1.));
    a=mix(a,884.,clamp((x-802.)/45.,0.,1.));
    a=mix(a,831.,clamp((x-847.)/38.,0.,1.));
    a=mix(a,813.,clamp((x-885.)/9.,0.,1.));
    a=mix(a,791.,clamp((x-894.)/105.,0.,1.));
    a=mix(a,768.,clamp((x-999.)/44.,0.,1.));
    return mix(a,743.,clamp((x-1043.)/34.,0.,1.));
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
		float body=(1.-smoothstep(784.,1130.,xy.y))*(1.-smoothstep(562.,705.,xy.x));
		body*=smoothstep(37.,129.,xy.y);
		sample_pos.y+=4.15*inhaling*body;
		col=texture(TEXTURE,sample_pos/dims).rgb;
		if(xy.x>669. && xy.y>574. && xy.y<1020.){
			vec2 q=hinge(xy,vec2(709.,932.),.052*welcome+.009*inhaling);
			q=hinge(q,vec2(857.,799.),.032*ease_bell(beat,.45,1.14,2.29)*smoothstep(823.,896.,q.x));
			float under=underside(q.x)+12.*(1.-smoothstep(749.,787.,q.x));
			// Do not stretch the water into the negative space above or below the hand.
			float clearance=underside(xy.x)-xy.y;
			float free_edge=1.-smoothstep(1080.,1092.,q.x);
			float top=mix(799.,701.,smoothstep(774.,889.,q.x));
			top=mix(top,656.,smoothstep(887.,938.,q.x));
			top=mix(top,707.,smoothstep(982.,1010.,q.x));
			free_edge*=smoothstep(top-28.,top-1.,q.y);

			float inside=smoothstep(685.,747.,xy.x)*smoothstep(581.,642.,q.y);
			float overlap=(1.-smoothstep(under+2.,under+8.,q.y))*free_edge;
			vec2 plate=vec2(xy.x,xy.y+43.);
			// Crossfade samples at the boundary, never interpolate remote UVs.
			float back=smoothstep(-18.,-9.,clearance)*smoothstep(683.,749.,xy.x);
			back*=1.-smoothstep(1082.,1099.,xy.x);
			back*=1.-smoothstep(34.,49.,clearance);
			vec3 water=texture(TEXTURE,plate/dims).rgb;
			vec3 arm=texture(TEXTURE,q/dims).rgb;
			vec3 bank=mix(col,water,back*smoothstep(.0,.017,.052*welcome+.009*inhaling));
			col=mix(col,mix(bank,arm,overlap),inside);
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
