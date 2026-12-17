shader_type canvas_item;
render_mode unshaded;
uniform float sec;
uniform bool victory;
uniform float axis;
uniform float height=540.;
uniform float width=960.;
float grain(vec2 p){
 vec3 f=fract(p.xyx*vec3(.1031,.103,.0973));f+=dot(f,f.yzx+33.33);
 return fract((f.x+f.y)*f.z);
}
float n(vec2 p){
 vec2 a=floor(p);vec2 u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(grain(a),grain(a+vec2(1.,0.)),u.x),mix(grain(a+vec2(0.,1.)),grain(a+1.),u.x),u.y);
}
float bell(float v){return exp(-v*v);}
float hill(float x,float seed){
 return n(vec2(x,seed))*.56+n(vec2(x*2.7,seed+2.))*.24+n(vec2(x*9.,seed+4.))*.10+n(vec2(x*29.,seed+6.))*.061+n(vec2(x*90.,seed+8.))*.025+n(vec2(x*240.,seed+5.))*.012;
}
void fragment(){
 vec2 uv=UV;
 vec2 p=(uv-vec2(axis,.5))*vec2(width/540.,height/540.);
 float dust=grain(floor(uv*vec2(width,height)*2.));
 float wash=n(p*vec2(7.,6.))*.62+n(p*vec2(19.,28.))*.28+n(p*vec2(93.,56.))*.10;
 float brush=uv.x+.051*(wash-.5)+.018*(n(uv*vec2(13.,74.))-.5);
 float sheet=smoothstep(.293,.642,brush-.018*uv.y);
 float t=sec;
 float pulse=bell((t-2.92)/.34)+.55*bell((t-.56)/.40);
 float haze=n(vec2(p.x*4.-t*.068,p.y*9.));
 vec2 cloud=p*vec2(3.9,16.0)-vec2(t*.039,0.);
 float vapor=n(cloud)*.62+n(cloud*2.1)*.24+n(cloud*5.)*.14;
 float rise=smoothstep(.26,3.13,t);
 float salute=smoothstep(2.38,2.89,t)*(1.-smoothstep(2.94,4.30,t));
 vec2 sun_pos=vec2(.393,.096-.147*rise);
 vec2 v=p-sun_pos;
 float d=length(v);
 float sky=p.y+.104*(wash-.5);
 vec3 col=mix(vec3(.22,.59,.72),vec3(.81,.89,.82),smoothstep(-.61,-.175,sky));
 col=mix(col,vec3(1.,.812,.575),smoothstep(-.28,.024,sky));
 col=mix(col,vec3(1.,.947,.751),.82*bell(p.x/.29)*bell((p.y+.012)/.32));
 float dawn=bell(d/.209);
 col=mix(col,vec3(1.,.617,.345),dawn*.74);
 col=mix(col,vec3(1.,.955,.677),bell(d/.125)*(.84+.08*salute));
 float curtain=p.y+.374+.076*sin(5.1*p.x+.41*t)+.039*sin(9.3*p.x+.27*t);
 float silk=smoothstep(-.18,.0,curtain)*exp(-max(curtain,0.)*106.);
 float streak=n(vec2(p.x*77.+p.y*14.-t*.36,5.));
 float aurora=salute*(silk*(.52+.30*streak)+.26*bell((curtain-.031)/.014));
 col=mix(col,vec3(.81,1.,.937),aurora*.6);
 float curl=smoothstep(.45,.78,vapor+.12*wash-.041);
 col=mix(col,vec3(1.,.964,.82),curl*(.35+.30*haze));
 float disc=1.-smoothstep(.059,.064,d);
 col=mix(col,vec3(1.,.99,.863),disc*.94);
 float stratus=n(p*vec2(7.,91.)+vec2(-.084*t,0.));
 float ribbon=smoothstep(.53,.83,.63*stratus+.37*n(cloud*2.));
 col=mix(col,vec3(1.,.794,.546),ribbon*.50*bell((p.y-.006)/.073));
 col=mix(col,vec3(1.,.949,.719),.32*bell(v.y/.011)*bell(v.x/.27)*rise);
 float tracery=.69*n(vec2(8.*p.x-t*.056,116.*p.y))+.31*n(vec2(41.*p.x-t*.107,233.*p.y));
 float strand=bell((v.y-.025)/.056)*bell(v.x/.254);
 col=mix(col,vec3(1.,.927,.742),.57*smoothstep(.585,.86,tracery)*strand);
 col=mix(col,vec3(1.,.968,.857),.54*bell((p.y-.022+.008*(wash-.5))/.005)*bell(v.x/.17)*rise);
 float x=p.x*2.88;
 float h=p.y+.365*abs(p.x);
 float yFog=p.y+.20*abs(p.x)+.045*vapor+.06*haze;
 float a1=h-.346+.25*hill(x,39.)+.043*bell(v.x/.131);
 float a2=h-.487+.27*hill(x+.9,75.);
 float a3=h-.583+.26*hill(x+.1,9.);
 float a4=h-.655+.245*hill(x,52.);
 vec3 mist=vec3(1.,.937,.753);
 float side=smoothstep(.08,.57,abs(p.x));
 vec3 ridge=mix(vec3(.74,.743,.567),vec3(.40,.686,.682),side);
 col=mix(col,ridge+(wash-.5)*.11,smoothstep(-.002,.002,a1)*.81);
 col=mix(col,mist,.66*smoothstep(.145,.264,yFog)*(.62+.6*vapor));
 col=mix(col,vec3(.305,.584,.574)+vec3(.16,.113,.073)*wash,smoothstep(-.002,.002,a2));
 col=mix(col,mist,.77*smoothstep(.232,.39,yFog)*(.46+.83*vapor));
 col=mix(col,vec3(.134,.406,.421)+vec3(.16,.12,.085)*wash,smoothstep(-.002,.002,a3));
 col+=vec3(.32,.34,.26)*smoothstep(.35,.475,yFog)*vapor;
 col=mix(col,vec3(.063,.215,.252)+vec3(.15,.19,.14)*wash,smoothstep(-.002,.002,a4));
 col+=vec3(.16,.22,.16)*smoothstep(.477,.652,yFog)*vapor;
 col=mix(col,vec3(.97,.954,.805),.26*bell((yFog-.47)/.043)*haze);
 col=mix(col,vec3(1.,.822,.565),smoothstep(-.003,.001,a1)*bell(v.x/.19)*bell((p.y-.046)/.087)*(.48+.10*salute));
 float bank=bell((p.y-.19)/.17)*bell(p.x/.34);
 col=mix(col,mist,.75*bank);
 col+=(dust-.5)*.029+(wash-.5)*.061;
 float ray=uv.x+uv.y*.226+.012*sin(t*.61);
 float beams=bell((ray-.342)/.061)+.46*bell((ray-.228)/.018)+.27*bell((ray-.407)/.015)+.29*bell((ray-.475)/.043);
 float focus=length((uv-vec2(.304,.468))*vec2(1.77,1.));
 float shade=1.-bell(focus/.52);
 vec3 left=vec3(.235,.146,.045)+vec3(1.,.69,.28)*(1.-shade)*(.45+.21*haze+.125*pulse+.057*salute);
 left+=vec3(1.,.77,.34)*beams*(1.-uv.y)*.69;
 float a=mix(.285+.25*shade,.985,sheet);
 a+=.13*smoothstep(.85,1.,uv.y)*(1.-sheet);
 COLOR=vec4(mix(left,col,sheet),clamp(a,0.,1.));
}
