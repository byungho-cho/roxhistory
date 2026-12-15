shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform sampler2D surface : source_color, filter_linear;
uniform vec2 origin;
uniform vec2 finish;
uniform vec4 tint : source_color;
uniform float age;
uniform bool dagger;
uniform bool warm_material;

void fragment(){
 vec2 p=UV*vec2(1280.,720.);
 vec2 axis=finish-origin;
 float u=clamp(dot(p-origin,axis)/dot(axis,axis),0.,1.);
 float d=distance(p,origin+axis*u);
 vec3 base=texture(surface,UV).rgb;
 float mask=texture(TEXTURE,UV).a;
 // The reference masks include soft margins over the anvil. Limit the core to
 // warm copper/wood and retain a thin halo along the actual contact edge.
 if(warm_material){
  float warmth=smoothstep(.16,.31,base.r-base.g);
  float highlight=smoothstep(.63,.87,base.r);
  mask*=max(warmth,highlight);
  if(tint.g<.65 && tint.g>.25){
   vec2 q=p-vec2(679.,377.);
   float rim=length(vec2(q.x/166.,(q.y+q.x*.108)/57.));
   mask=max(mask,.86*(1.-smoothstep(.07,.17,abs(rim-1.))));
  }
 }
 if(dagger){
  vec2 v=p-vec2(694.,367.);
  vec2 q=vec2(dot(v,vec2(.934,-.357)),dot(v,vec2(.357,.934)));
  float extent=mix(41.,4.,pow(clamp(q.x/170.,0.,1.),2.));
  mask=smoothstep(-9.,7.,q.x)*(1.-smoothstep(158.,175.,q.x))*(1.-smoothstep(extent-9.,extent,abs(q.y-4.)));
 }
 float spark=exp(-distance(origin,p)*.078)*(1.-smoothstep(.06,.42,age));
 float pulse=1.-smoothstep(0.,.18,abs(u-age*2.55));
 float track=exp(-d*d/150.)*pulse;
 float t=age-.32*min(distance(p,origin)/max(length(axis),95.),1.);
 float glow=smoothstep(.0,.22,t)*(1.-smoothstep(.62,1.04,t));
 float shimmer=pow(max(0.,cos(p.x*.094+p.y*.063-age*9.)),9.);
 float energy=mask*glow*(.59+.17*shimmer);
 vec3 hue=mix(tint.rgb,vec3(1.),.18*shimmer);
 float power=energy+spark*.88+track*.48;
 vec3 lit=mix(base,hue,power*.68)+(1.-base)*power*.48;
 COLOR=vec4(lit,step(.0001,power));
}
