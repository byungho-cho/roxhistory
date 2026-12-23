shader_type canvas_item;
render_mode unshaded,blend_add;
uniform vec2 focus;
uniform vec2 radius;
uniform float phase;
uniform int kind;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec4 base=texture(TEXTURE,UV);
 vec2 d=UV/TEXTURE_PIXEL_SIZE-focus;
 vec2 q=d/radius;
 if(kind==0) q.y+=q.x*.38;
 float r=length(q);
 float t=phase;
 float ramp=smoothstep(0.,.58,t)*(1.-smoothstep(1.18,2.13,t));
 float h=q.x+q.y*.36-mix(-1.58,1.58,smoothstep(.1,1.58,t));
 float shine=exp(-9.*h*h);
 float lum=dot(base.rgb,vec3(.3,.56,.14));
 float gold=smoothstep(.04,.26,base.r-base.b)*smoothstep(.28,.78,lum);
 float relief=kind==0?.2+lum*.74:(kind==1?max(gold,smoothstep(.45,.87,lum)*.72):max(gold,.6*smoothstep(.58,.91,lum)));
 float mask=(1.-smoothstep(.91,1.14,r))*base.a;
 float echo=exp(-3.*r*r);
 float ring=kind==0?exp(-300.*(r-.858)*(r-.858)):0.;
 vec3 glow=vec3(1.,.55,.135)*(echo*.31+mask*(relief*.37+ring*.52));
 glow+=vec3(1.,.79,.42)*mask*shine*(relief*.89+ring*.32);
 vec2 v=(d-radius*vec2(.46,-.59))/min(radius.x,radius.y);
 float pulse=exp(-39.*(t-.924)*(t-.924));
 vec2 a=abs(v);
 float star=exp(-a.x*35.-a.y*3.5)+exp(-a.y*39.-a.x*2.5)+exp(-dot(v,v)*15.)*.68;
 glow+=vec3(1.,.86,.52)*pulse*star;
 float edge=1.-smoothstep(1.5,1.94,max(abs(q.x),abs(q.y)));
 COLOR=vec4(glow*(kind==2?.69:.83)*tint.rgb,ramp*edge*tint.a);
}
