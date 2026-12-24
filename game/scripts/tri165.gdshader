shader_type canvas_item;
uniform sampler2D figure : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 eyes;
uniform vec3 hue:source_color;
uniform float phase;
uniform float enter;
uniform float leave;
uniform float index_id;
uniform float portrait_scale=1.;
uniform vec2 portrait_offset=vec2(0.);
float hash(vec2 x){return fract(sin(dot(x,vec2(127.1,311.7)))*4375.545);}
float noise2(vec2 x){
 vec2 i=floor(x),f=fract(x); f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
 vec2 p=UV;
 float x=p.x+(p.y-.5)*.203, y=p.y;
 float d=abs(x-.5);
 float w=min(min(y,1.-y),(.3918-d)*1.31);
 float cut=min(.065+enter*.89-x,x-.056-leave*.90);
 if(w<0.||cut<0.)discard;
 float id=index_id;
 float k=phase;
 float tag=id*13.;
 vec2 u=p+vec2(tag,k*.042);
 float a=noise2(vec2(u.x*3.,u.y*7.));
 float ray=p.y+.31*p.x+.043*a;
 float streak=noise2(vec2(p.x*1.7-k*1.9,ray*42.+tag));
 float dust=noise2(vec2(p.x*3.-k*3.,ray*133.+tag));
 float aura=1.-smoothstep(.16,.66,length((p-vec2(.54,.42))*vec2(1.32,1.)));
 vec2 wheel=vec2((p.x-.488)*1.325,y-.49);
 float theta=atan(wheel.y,wheel.x)+k*.28;
 float rad=length(wheel);
 float trim=(1.-smoothstep(.0005,.005,abs(rad-.431)))+step(.60,sin(54.*theta))*step(.403,rad)*step(rad,.418);
 vec3 bg=vec3(.034,.021,.061)+hue*(.04+.49*aura+.19*a+.33*pow(streak,3.)+.33*pow(dust,5.)+.55*trim);
 float mote=noise2(vec2(p.x*25.-k*4.+tag,ray*52.));
 bg+=smoothstep(.84,.98,mote)*vec3(1.,.94,.74);
 // All three portraits are sampled at a uniform scale, retaining their drawn proportions.
 float zoom=(id<.5?1.233:(id<1.5?1.145:1.24))*(.94+.10*k+.052*enter);
 vec2 anchor=vec2(.548+.037*k-.125*(1.-enter)+.072*leave,.459+id*.007);
 if(id>1.5){
   anchor=vec2(.486+.025*k-.125*(1.-enter)+.072*leave,.436);
   anchor+=portrait_offset;
   zoom=3.27*portrait_scale*(.94+.10*k+.052*enter);
 }
 vec2 uv=eyes+(p-anchor)*vec2(1.32584,1.)/zoom;
 if(id>1.5){uv.x=eyes.x+(uv.x-eyes.x)*float(textureSize(figure,0).y)/float(textureSize(figure,0).x);}
 vec4 ch=texture(figure,uv);
 float behind=texture(figure,uv+vec2(.007,-.003)).a;
 float below=texture(figure,uv+vec2(-.006,.005)).a;
 float side=texture(figure,uv+vec2(.031,-.013)).a;
 float inside=texture(figure,uv-vec2(.009,.007)).a;
 vec3 warmth=mix(hue,vec3(1.,.94,.77),.40);
 bg+=hue*(.61*behind+.11*side)+warmth*.51*below;
 vec3 art=ch.rgb;
 // Retain facial linework when sampling enlarged portraits from full-length art.
 if(portrait_scale>1.0 && ch.a>.98){
   vec2 texel=1.1/vec2(textureSize(figure,0));
   vec3 near4=(texture(figure,uv+texel.xy).rgb+texture(figure,uv-texel.xy).rgb+
               texture(figure,uv+vec2(texel.x,-texel.y)).rgb+texture(figure,uv+vec2(-texel.x,texel.y)).rgb)*.25;
   art+=clamp((art-near4)*.61,vec3(-.085),vec3(.085));
 }
 float kick=exp(-abs(k-.47)*22.);
 art+=warmth*.055*kick;
 art+=warmth*(1.-inside)*.36;
 art+=hue*pow(max(.0,1.-p.x*1.4),2.)*.32;
 float shine=exp(-pow(abs(p.x+.30*y-(k*3.4-.41)),2.)*69.);
 art+=warmth*(.17*shine+.24*pow(1.-enter,2.));
 vec3 col=mix(bg,art,ch.a);
 float side_light=smoothstep(.19,.42,d);
 float front=pow(dust,8.)*.41+pow(streak,7.)*.15;
 col+=hue*front*(side_light+.7*smoothstep(.68,.87,y));
 col*=1.-.82*smoothstep(.72,1.,y);
 col+=warmth*.12*exp(-w*35.);
 col=mix(col,vec3(1.,.84,.56),1.-smoothstep(.003,.008,w));
 col+=vec3(1.,.92,.67)*exp(-max(cut,0.)*40.);
 COLOR=vec4(col,COLOR.a*smoothstep(0.,.005,w)*smoothstep(0.,.015,cut));
}
