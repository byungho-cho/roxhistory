shader_type canvas_item;
uniform sampler2D figure : filter_linear;
uniform vec3 hue:source_color;
uniform float phase;
uniform float reveal;
uniform float bias;
uniform float seed;
float hash(vec2 x){return fract(sin(dot(x,vec2(127.1,311.7)))*4375.545);}
float noise2(vec2 x){
 vec2 i=floor(x),f=fract(x); f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
 vec2 p=UV; float x=p.x+(p.y-.5)*.21; float y=p.y;
 float dist=abs(x-.5);
 float cut=(reveal-.5)*1.40+0.52-dist;
 float w=min(min(y,1.-y),.392-dist);
 if(w<0.||cut<0.)discard;
 vec2 u=p+vec2(seed,phase*.04);
 float a=noise2(vec2(u.x*3.,u.y*7.));
 float ray=p.y+.29*p.x+.08*a;
 float streak=noise2(vec2(p.x*2.-phase*1.8,ray*39.+seed));
 float dust=noise2(vec2(p.x*3.-phase*3.,ray*146.+seed));
 float aura=1.-smoothstep(.13,.63,length((p-vec2(.54,.42))*vec2(1.3,1.)));
 float theta=atan(y-.48,(x-.5)*1.55);
 float rad=length(vec2((x-.5)*1.55,y-.48));
 float trim=(1.-smoothstep(.001,.004,abs(rad-.38)))+step(.5,sin(54.*theta))*step(.346,rad)*step(rad,.36);
 vec3 bg=vec3(.03,.042,.068)+hue*(.04+.49*aura+.16*a+.22*pow(streak,3.)+.20*pow(dust,5.)+.48*trim);
 float sparks=noise2(vec2(p.x*27.-phase*4.+seed,ray*72.));
 bg+=smoothstep(.84,.97,sparks)*vec3(1.,.94,.74);
 vec4 ch=texture(figure,p);
 float edge=texture(figure,p+vec2(-.006,.003)).a;
 bg+=hue*.9*edge;
 vec3 col=mix(bg,ch.rgb*1.06,ch.a);
 col*=1.-.84*smoothstep(.77,1.,y);
 col+=hue*(.12*pow(dust,6.)+.13*pow(streak,8.));
 col=mix(col,vec3(1.,.84,.51),1.-smoothstep(.003,.007,w));
 col+=vec3(1.,.88,.5)*exp(-max(cut,0.)*58.);
 COLOR=vec4(col,smoothstep(0.,.006,w)*smoothstep(0.,.02,cut));
}
