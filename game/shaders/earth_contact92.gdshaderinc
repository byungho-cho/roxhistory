uniform float bounce=0.;
uniform sampler2D tied_roof : source_color, filter_linear_mipmap, repeat_disable;
uniform bool bone_mount=false;
uniform sampler2D silhouette : filter_linear_mipmap,repeat_disable;
uniform int workshop_id=-1;
uniform vec3 veil=vec3(0.0);
vec4 earth_contact(vec4 c,vec2 coord){
 vec2 p=coord*vec2(512.,560.);
 if(bone_mount && p.y<364.){
  // Lv.4 keeps its tassels, hide and lower roof. The tied rafters
  // cover only the former antlers and round metal badge.
  if(p.y<302.){
   vec2 uv_roof=(p-vec2(9.,-3.))/vec2(512.,560.);
   vec4 rafters=texture(tied_roof,uv_roof);
   float join=1.-smoothstep(293.,302.,p.y);
   c=mix(c,rafters,join);
  }
  // Retain the stitched hide underneath the trophy.
  if(p.x>264. && p.x<min(317.,299.+(p.y-310.)*.64) && p.y>311. && p.y<361. && p.y<354.+(p.x-264.)*.31){
   float leather=smoothstep(0.,2.,min(min(p.x-264.,min(317.,299.+(p.y-310.)*.64)-p.x),min(p.y-311.,min(361.,354.+(p.x-264.)*.31)-p.y)));
   c.rgb=mix(c.rgb,vec3(.960,.789,.607)+.013*cos(p.x*.28+p.y*.57)+.008*sin(.4*p.x-.05*p.y)-.05*smoothstep(284.,320.,p.x),leather);
  }
 }
 if(veil.x>0.){
  vec2 delta=abs(p-vec2(256.,427.5))/veil.xy;
  float edge=veil.z>0.?length(delta):delta.x+delta.y;
  float weight=1.0-smoothstep(.89,1.11,edge);
  float amount=.36*weight*smoothstep(.52,.89,c.a);
  vec3 clean=(c.rgb-vec3(.165,.052,.0)*amount)/(1.-amount);
  c.rgb=mix(c.rgb,clamp(clean,vec3(0.),vec3(.995)),smoothstep(.12,.52,c.r)*.94);
 }
 if(bounce>0.){
  float value=dot(c.rgb,vec3(.28,.58,.14));
  float soft=smoothstep(348.,424.,p.y)*(1.-smoothstep(.18,.62,value));
  c.rgb+=bounce*soft*vec3(.079,.059,.036)*smoothstep(.015,.134,value);
 }
 float ground=smoothstep(335.,382.,p.y);
 c.a*=1.-ground*(1.-smoothstep(.405,.78,c.a))*(1.-smoothstep(.115,.275,c.r));
 if(workshop_id>=0){
  vec2 local=p-vec2(126.,342.);
  if(local.y>0.){
   vec2 origin=vec2(float(workshop_id%4),float(workshop_id/4))*vec2(260.,160.);
   float keep=texture(silhouette,(origin+clamp(local,vec2(1.),vec2(259.,159.)))/vec2(1040.,640.)).r;
   c.a*=keep;
  }
 }
 return c;
}
