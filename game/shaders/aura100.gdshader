shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float phase;
uniform vec2 radius;
uniform float gain;
varying vec4 tint;
void vertex(){tint=COLOR;}
vec3 spark(vec2 d,float t,float peak,float size){
 float a=t-peak;
 float w=exp(-a*a*26.);
 vec2 v=abs(d)/size;
 float l=dot(v,v);
 float star=exp(-v.x*1.14-v.y*.18)+exp(-v.y*1.12-v.x*.145);
 return w*(vec3(1.,.92,.54)*(star+.95*exp(-.21*l))+vec3(.76,.415,.063)*exp(-.03*l));
}
void fragment(){
 vec2 p=(UV-.5)*vec2(208.,192.);
 float t=phase;
 float flash=smoothstep(.12,.89,t)*(1.-smoothstep(.93,1.96,t));
 vec2 q=p/(radius+vec2(21.));
 vec3 light=vec3(1.,.56,.104)*.26*exp(-dot(q,q)*1.33)*flash;
 float r=max(radius.x,radius.y)+6.;
 light+=spark(p-vec2(-r*.95,-r*.62),t,.67,1.56);
 light+=spark(p-vec2(r*1.19,r*.17),t,1.13,1.78);
 light+=spark(p-vec2(-r*.37,r*1.12),t,1.45,1.09);
 for(int i=0;i<9;i++){
  float k=float(i);
  float age=t-.26-.099*k;
  float angle=2.4*k+.36;
  vec2 v=p-vec2(cos(angle),sin(angle))*(r*.71+age*32.)-vec2(3.,-21.)*age;
  float opacity=smoothstep(0.,.19,age)*(1.-smoothstep(.28,1.17,age));
  light+=opacity*vec3(1.,.716,.233)*(exp(-dot(v,v)*.134)+.23*exp(-dot(v,v)*.038));
 }
 COLOR=vec4(light*tint.rgb*gain,tint.a);
}
