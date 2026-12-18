shader_type canvas_item;
render_mode unshaded,blend_premul_alpha;
uniform float time_left;
uniform bool failed = false;
uniform vec2 origin;
uniform vec2 extent;
float hash(float x){return fract(sin(x*45.813)*7681.57);}
void fragment(){
 vec2 offset=(UV-origin)*extent;
 float r=length(offset);

 float t=time_left;
 float pre=(1.-smoothstep(.18,1.12,t))*smoothstep(-.19,.04,t);
 float rush=(1.-smoothstep(.05,.34,t))*smoothstep(-.35,-.015,t);
 float pulse=exp(-abs(t)*16.);
 float edge=smoothstep(.12,.63,length(UV-.5));
 float streak=0.;
 // The impact ring outlives the radial streaks.
 if(t>-.35 && r>66.){
  float theta=atan(offset.y,offset.x+.001);
  for(int k=0;k<2;k++){
   float a=(theta/6.2831853+.5)*(k==0?104.:173.);
   float n=hash(floor(a));
   float x=max(0.,1.-abs(fract(a)-.5)*2.);
   float x2=x*x;
   float x4=x2*x2;
   float line=x4*x4*x2;
   float d=fract(r/(410.+n*240.)-t*(1.2+n)+n);
   streak+=line*smoothstep(.0,.5,d)*(1.-smoothstep(.54,.6,d))*(.25+n);
  }
 }
 vec2 aspect=failed?vec2(1.,1.65):vec2(1.,1.18);
 float speed=failed?670.:1680.;
 float wave=length(offset*aspect)-(15.+max(0.,-t)*speed);
 float ring=(exp(-abs(wave)*.14)+.42*exp(-abs(wave+24.)*.038))*smoothstep(-.59,-.11,t)*step(t,0.);
 float intensity=streak*(pre*.035+rush*.34)*smoothstep(66.,310.,r);
 if(failed) {
  ring*=.50*smoothstep(-.265,-.058,t);
  intensity*=.70*smoothstep(-.155,0.,t);
 }
 if(!failed){
  intensity*=.35;
  pulse*=.32;
  ring*=.68;
 }
 float shade=edge*pre*.26;
 vec3 tint=failed?vec3(1.,.47,.16):vec3(.47,.97,.81);
 vec3 c=vec3(.014,.052,.071)*shade+tint*(intensity+ring*.75+edge*.04*pre);
 c+=(failed?vec3(1.,.58,.27):vec3(.84,1.,.94))*pulse*.11;
 // Let the edge flare frame the timer and skill controls without washing them out.
 float safe=mix(.25,1.,smoothstep(.02,.19,min(UV.y,1.-UV.y)));
 COLOR=vec4(c,clamp(shade+intensity*.55+ring*.24,0.,.9))*safe;
}
