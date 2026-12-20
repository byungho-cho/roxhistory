shader_type canvas_item;
uniform sampler2D scene:hint_screen_texture,repeat_disable,filter_linear;
uniform vec2 field;
uniform float age;
uniform float charge;
uniform float gather = 0.;
uniform float span_seed = 0.;
uniform vec2 origin;
uniform vec2 head;
uniform float block;
float hash(vec2 p){return fract(sin(dot(p,vec2(43.71,91.93)))*3747.12);}
float noise(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+vec2(1.)),f.x),f.y);
}
float bell(float a){return exp(-a*a);}
void fragment(){
 vec2 p=SCREEN_UV*field;
 vec2 d=p-origin;
 float t=max(age,0.);
 float pulse=step(0.,age);
 float shock=pulse*exp(-t*.123);
 float blast=(1.-block)*pulse;
 float radius=length(field)*1.24*(1.-exp(-t*.048));
 vec2 g=d*vec2(1.,1.98);
 float dist=length(g);
 float angle=atan(g.y,g.x+.0001);
 float n=noise(p*.014+vec2(0.,t*.067))*.68+noise(p*.037)*.32;
 float wave=dist-radius+(n-.5)*53.+10.*sin(angle*13.);
 float roll=bell(wave/68.)*blast*(1.-smoothstep(22.,51.,t));
 vec2 dir=d/max(length(d),1.);
 vec2 shake=vec2(sin(t*1.13)*4.,cos(t*.94)*9.)*shock*(1.-block*.56);
 vec2 uv=(p-(field*.5)+shake)/(1.+shock*.036)+(field*.5);
 uv-=dir*roll*16.;
 vec3 col=texture(scene,uv/field).rgb;
 if(shock>.015)for(int i=1;i<4;i++)col=mix(col,texture(scene,(uv-d*shock*.004*float(i))/field).rgb,.14*shock);
 float rim=smoothstep(.23,.78,length((SCREEN_UV-.5)*vec2(1.24,1.)));
 float focus=charge*(.06+.51*rim);
 col*=1.-vec3(.77,.95,.98)*focus;
 float halo=length(p-head);
 col+=charge*charge*vec3(1.,.35,.035)*(.86*bell(halo/36.)+.28*bell(halo/81.)+.57*bell(halo/66.)*bell((p.y-head.y)/3.));
 if(gather>.001 && halo<75.){
  vec2 v=p-head;
  float r=halo;
  float spin=atan(v.y,v.x+.0001);
  float k=.78+.22*smoothstep(.09,1.28,span_seed);
  float edge=bell((r-20.)/11.);
  vec3 tint=mix(vec3(.34,.12,.77),vec3(.83,.58,1.),edge);
  float a=bell((r-23.)/17.)*smoothstep(13.,22.,r);
  col=mix(col,tint,.64*gather*a*k);
  float flare=bell(r/27.)*(.33*bell(v.y/1.5)+.2*bell(v.x/2.));
  float sparkle=bell((r-(21.+sin(4.*spin-5.*span_seed)*1.55))/1.1)*smoothstep(-.15,.8,sin(2.*spin-4.*span_seed));
  col+=gather*k*(vec3(.55,.27,.9)*(.26*bell(r/34.)*smoothstep(12.,23.,r)+.38*sparkle)+vec3(.97,.87,.67)*(.12*bell(r/15.)+.46*flare));
 }
 float ray=pow(noise(vec2(angle*41.,1.)),6.)*smoothstep(115.,530.,length(d));
 col+=vec3(1.,.64,.22)*ray*shock*.76*(1.-block)*(.34+.66*n);
 col+=shock*mix(vec3(1.,.42,.06),vec3(.41,.79,1.),block)*(1.18*bell(length(d)/110.)+.64*bell(d.y/8.)+.08)*(1.-block*.57);
 col+=roll*vec3(1.,.43,.065)*(1.23*bell(wave/17.)+.68*n);
 float hot=bell(d.x/(130.+abs(d.y)*.26))*bell(d.y/320.);
 float fire=hot*blast*(1.-smoothstep(4.,23.,t))*smoothstep(.17,.71,n+.29-abs(d.y)/900.);
 col+=vec3(0.77,.24,.03)*fire;
 float dust=bell((wave+105.)/155.)*blast*smoothstep(1.,15.,t)*(1.-smoothstep(19.,57.,t))*smoothstep(.23,.76,n);
 col=mix(col,vec3(.96,.67,.32),dust*.58);
 COLOR=vec4(col,1.);
}
