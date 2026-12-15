shader_type canvas_item;
render_mode unshaded;
uniform int animal=1;
uniform float moon=0.;
uniform float rows=7.;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec4 s=texture(TEXTURE,UV);
 if(TEXTURE_PIXEL_SIZE.x<.0024){
  vec2 p=TEXTURE_PIXEL_SIZE*1.38;
  vec4 a=texture(TEXTURE,UV+p),b=texture(TEXTURE,UV-p);
  vec4 d=texture(TEXTURE,UV+p*vec2(1.,-1.)),e=texture(TEXTURE,UV-p*vec2(1.,-1.));
  vec3 avg=(a.rgb+b.rgb+d.rgb+e.rgb)*.25;
  float inner=smoothstep(.45,.99,min(min(a.a,b.a),min(d.a,e.a)));
  vec3 c=s.rgb;
  float v=dot(c,vec3(.3,.58,.12));
  float soft=1.-smoothstep(.035,.14,length(c-avg));
  c=mix(c,avg,soft*.4*inner);
  float feet=smoothstep(.64,.89,fract(UV.y*rows));
  float sun=inner*(1.-smoothstep(.29,.68,fract(UV.y*rows)))*smoothstep(.17,.55,v);
  if(animal==1){
   float ivory=smoothstep(.50,.79,c.g);
   vec3 fur=mix(vec3(.135,.078,.065),vec3(.54,.29,.135),smoothstep(.07,.39,v));
   fur=mix(fur,vec3(.94,.612,.275),smoothstep(.365,.66,v));
   c=mix(c,fur,.67*(1.-ivory));
   c+=vec3(.098,.076,.025)*sun;
   c=mix(c,vec3(.37,.312,.136),.19*feet);
  }else if(animal==2){
   float light=smoothstep(.25,.71,v);
   c=mix(c,vec3(v*.86,v*.98+.024,v*1.12+.055),.52*(1.-light));
   c+=vec3(.055,.068,.073)*sun+vec3(.012,.062,.108)*moon*inner*(1.-feet)*smoothstep(.09,.38,v);
   c=mix(c,vec3(.24,.262,.113),.16*feet);
  }else{
   c=mix(c,vec3(v*1.1,v*.94,v*.72),.10);
   c*=vec3(1.035,1.03,.953)*(1.-.20*feet);
   c+=vec3(.045,.043,.018)*sun+vec3(.044,.054,.046)*(1.-smoothstep(.10,.28,v));
   c=mix(c,vec3(.39,.345,.208),.13*feet);
  }
  s.rgb=c+(s.rgb-avg)*inner*.125;
 }
 COLOR=s*tint;
}
