shader_type canvas_item;
render_mode unshaded;
uniform float t;
uniform vec4 tint:source_color;
uniform bool ring;
uniform bool thrust=false;
uniform bool underfoot;
uniform bool ice;
uniform bool heavy;
uniform float power;
uniform float phase;
#include "res://scripts/wildlife164/noise.gdshaderinc"
void fragment(){
 vec2 p=UV*2.-1.;
 float w=noise2(p*9.+vec2(t*2.,0.))*.62+noise2(p*23.-t)*.38;
 if(thrust){
  float width=.02+.35*smoothstep(0.,.78,UV.x)*(1.-smoothstep(.78,1.,UV.x));
  float k=abs(p.y)/width;
  float a=exp(-k*k)*.82+exp(-k*k*.1)*.34;
  COLOR=vec4(mix(tint.rgb,vec3(1.,.98,.84),exp(-k*k*4.)),min(1.,a*power*smoothstep(0.,.55,UV.x)));
 }else if(ring){
  float d=length(p)-.69+(w-.5)*.052;
  float fall=.7+.3*sin(atan(p.y,p.x)*3.-t*6.);
  if(underfoot){fall*=.06+.94*smoothstep(-.53,.13,p.y);}
  float rim=exp(-abs(d)/.032);
  float halo=exp(-abs(d)/.135);
  float mask=1.-smoothstep(0.,.28,t*1.37+.35*abs(d)-.75*w-.26*rim);
  COLOR=vec4(mix(tint.rgb,vec3(1.,.94,.69),rim),clamp((rim*1.4+halo*.76)*fall*mask*power*(1.-smoothstep(.78,1.,length(p))),0.,1.));
 }else{
  float y=p.y/.86;
  float taper=1.-smoothstep(.26,1.,abs(y));
  float d=p.x+.61*y*y-.27;
  float streak=noise2(vec2(d*4.-phase*4.,y*17.))*.68+noise2(vec2(d*12.-phase*6.,y*45.))*.32;
  d+=(w-.5)*(.016+.18*t);
  float width=(heavy?.225:.17)*(.34+.66*taper);
  float ridge=exp(-abs(d)/(.016+.035*taper));
  float blade=smoothstep(-width*(.88+.57*streak),-.015,d)*(1.-smoothstep(.0,.047,d));
  float glow=exp(-abs(d)/.243);
  float steam=exp(-abs(d)/.45)*smoothstep(.23,.78,streak)*(1.-smoothstep(-.12,.02,d));
  float dust=1.-smoothstep(.04,.33,t*1.39+.39*abs(d)-.73*w-.24*ridge-.18*blade);
  float fall=(1.-smoothstep(.78,1.,length(p)))*taper*dust;
  vec3 dark=ice?vec3(.10,.22,.85):vec3(.86,.12,.015);
  vec3 light=ice?vec3(.81,1.,1.):vec3(1.,.97,.67);
  vec3 c=mix(dark,tint.rgb,clamp(.27*glow+.7*blade+.13*streak,0.,1.));
  c=mix(c,light,min(1.,ridge*1.5+.32*blade));
  float a=clamp(.78*blade+.51*glow+.61*steam+ridge,0.,1.);
  COLOR=vec4(c,clamp(a*fall*power,0.,1.));
 }
}
