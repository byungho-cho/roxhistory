shader_type canvas_item;
render_mode unshaded,blend_premul_alpha;
uniform float frame;
uniform bool frost;
float hash(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
 vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
 float x=UV.x; float y=(UV.y-.5)*160.;
 float head=smoothstep(66.,74.,frame);
 float cut=(1.-smoothstep(head-.003,head+.001,x))*smoothstep(0.,.022,x);
 float edge=abs(y);
 float v=clamp((frame-79.)/18.,0.,1.);
 float mask=1.-smoothstep(0.,1.,v);
 if(true){
  vec2 p=vec2(x*33.,y*.32);
  float n=.58*noise(p)+.27*noise(p*2.6)+.15*noise(p*6.);
  float death=.12+.56*x+.18*(1.-smoothstep(.55,4.8,edge))+.36*(n-.5);
  death=clamp(death,.028,.95);
  mask=1.-smoothstep(death-.025,death+.047,v);
 }
 float ridge=1.-smoothstep(.46,1.25,edge);
 vec3 rgb=vec3(.62,.93,1.)*ridge+vec3(.04,.46,.87)*exp(-.18*y*y)+vec3(.015,.18,.47)*exp(-.013*y*y)+vec3(.01,.045,.115)*exp(-.003*y*y);
 rgb*=mask*cut;
 if(frost) rgb*=1.-smoothstep(.964,1.,x)*smoothstep(73.,74.,frame);
 if(frost && frame>66. && frame<104.){
  float age=frame-66.-8.*(.5-sin(asin(1.-2.*x)/3.));
  float travel=max(age,0.);
  float span=sin(3.14159*x);
  float turbulence=noise(vec2(x*12.-travel*.076,y*.061+travel*.045));
  float h=y+(turbulence-.5)*(.8+travel*.86)-travel*.32;
  vec2 p=vec2(x*8.-travel*.11,h*.16);
  float fog=.51*noise(p)+.31*noise(p*2.4)+.18*noise(p*5.);
  float width=5.+(13.+16.*span)*smoothstep(0.,13.,travel);
  float z=h/width;
  float envelope=smoothstep(0.,.04,x)*(1.-smoothstep(.9,1.,x))*smoothstep(0.,2.,age);
  float life=(1.-smoothstep(78.+x*9.,91.+x*9.,frame+(turbulence-.5)*9.))*envelope;
  float veil=exp(-z*z*1.7)*(.17+.93*smoothstep(.26,.81,fog));
  rgb+=life*(vec3(.028,.25,.61)*veil+vec3(.22,.64,.81)*pow(veil,3.)*.67+vec3(.02,.11,.26)*exp(-z*z*.37));
  float sweep=exp(-pow(abs((x-(frame-67.)*.083)*9.),2.));
  rgb+=vec3(.32,.75,1.)*exp(-y*y*.035)*sweep*cut*mask*(1.-smoothstep(.93,1.,x));
  rgb+=vec3(.24,.83,1.)*exp(-pow(abs((x-head)*25.),2.)-y*y*.022)*(1.-smoothstep(73.,77.,frame))*(1.-smoothstep(.95,1.,x));
 }
 COLOR=vec4(rgb*1.16,clamp(rgb.b*.84,0.,.9));
}
