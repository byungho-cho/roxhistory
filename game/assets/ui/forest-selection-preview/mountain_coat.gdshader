shader_type canvas_item;
render_mode unshaded;
uniform int variant=0;
uniform bool full=false;
uniform float style = 1.;
uniform float rows=7.;
varying vec4 tint;
void vertex(){tint=COLOR;}
float value(vec3 c){return dot(c,vec3(.36,.54,.10));}
vec3 coat(float v){
 vec3 c=mix(vec3(.105,.064,.078),vec3(.365,.239,.198),smoothstep(.04,.225,v));
 c=mix(c,vec3(.61,.369,.231),smoothstep(.19,.38,v));
 c=mix(c,vec3(.866,.574,.314),smoothstep(.35,.56,v));
 c=mix(c,vec3(.953,.729,.434),smoothstep(.54,.745,v));
 return mix(c,vec3(1.,.912,.736),smoothstep(.745,.95,v));
}
void fragment(){
 vec4 s=texture(TEXTURE,UV);
 if(TEXTURE_PIXEL_SIZE.x<.002){
  vec2 p=TEXTURE_PIXEL_SIZE*1.75;
  vec2 a=vec2(.48,.19)*TEXTURE_PIXEL_SIZE;
  vec2 b=vec2(-a.y,a.x);
  s=mix(s,(texture(TEXTURE,UV+a)+texture(TEXTURE,UV-a)+texture(TEXTURE,UV+b)+texture(TEXTURE,UV-b))*.25,.74);
  vec4 u=texture(TEXTURE,UV-p*vec2(.7,1.1));
  vec4 d=texture(TEXTURE,UV+p*vec2(.7,1.1));
  vec4 l=texture(TEXTURE,UV-p*vec2(1.,-.4));
  vec4 r=texture(TEXTURE,UV+p*vec2(1.,-.4));
  vec4 mean=(l+r+u+d)*.25;
  float y=fract(UV.y*rows);
  float v=value(s.rgb);
  float mid=value(mean.rgb);
  float soft=1.-smoothstep(.04,.17,abs(mid-v));
  float z=mix(v,mid,soft*.35*style);
  vec3 paint=coat(z);
  float pale=smoothstep(.55,.83,s.g);
  paint=mix(paint,s.rgb*vec3(1.04,1.02,1.02),pale);
  vec3 c=mix(s.rgb,paint,style);
  float light=smoothstep(.19,.51,v)*(1.-pale);
  c+=vec3(.033,.028,.012)*light;
  c+=vec3(.001,.012,.034)*smoothstep(.56,.82,y);
  float rim=clamp((1.-u.a)*.7+(1.-l.a)*.26,0.,1.)*(1.-smoothstep(.62,.84,y));
  float inside=smoothstep(.8,.999,min(min(u.a,d.a),min(l.a,r.a)));
  if(variant>0){rim=0.;}
  c=mix(c,vec3(1.,.835,.46),rim*.78);
  float ink=clamp((mid-v)*.92,-.045,.10);
  c-=ink*.82*vec3(.68,.60,.44)*smoothstep(.58,.99,mean.a);
  float outline=max(max(u.a,d.a),max(l.a,r.a));
  c+=vec3(.079,.056,.014)*smoothstep(.73,.92,y)*smoothstep(.09,.25,v);
  c+=vec3(.975,.738,.339)*.18*(variant==0?1.:inside)*max(0.,d.r-u.r)*smoothstep(.6,1.,s.a);
  c+=vec3(.87,.47,.16)*.23*rim;
  if(variant==2){
   float base=smoothstep(.55,.88,y);
   float sun=light*inside*(1.-smoothstep(.26,.64,y));
   c+=sun*vec3(.046,.034,.018);
   c=mix(c,vec3(.47,.376,.252),base*.175*smoothstep(.06,.22,v));
   c+=base*vec3(.002,.014,.009);
  }
  s.rgb=mix(vec3(.21,.116,.096),c,s.a);
  s.a=max(s.a,.45*outline);
 }
 COLOR=s*tint;
}
