shader_type canvas_item;
render_mode unshaded,blend_premul_alpha;
uniform float phase;
varying vec4 tint;
void vertex(){tint=COLOR;}
// Two curved jets from the actual eye openings, in units of the source sprite.
vec3 jet(vec2 p,float side,float t){
 float delay=t-.05*(1.+side);
 float flare=smoothstep(.12,.59,delay)*(1.-smoothstep(1.09,2.08,delay));
 float heat=smoothstep(.01,.4,delay)*(1.-smoothstep(1.25,2.31,delay));
 vec2 a=p*vec2(side,-1.);
 float l=max(0.,a.y);
 float h=l/(9.+56.*flare);
 float bend=sin(l*.115-8.4*t+side)+.49*sin(l*.21-12.9*t);
 float line=l*.60+smoothstep(.0,26.,l)*bend*4.2;
 float rip=.75+.17*sin(11.*t-5.3*h+side)+.085*cos(9.*h-t*17.);
 float w=(9.+3.9*sin(3.9*h))*(1.-smoothstep(.13,1.,h))*rip+.45;
 float dist=abs(a.x-line);
 float f=(1.-smoothstep(.42,1.22,dist/w))*smoothstep(-4.,2.8,a.y)*(1.-smoothstep(.52,1.,h))*flare;
 float core=(1.-smoothstep(.12,.61,dist/w))*(1.-smoothstep(.04,.71,h))*f;
 vec2 g=vec2(a.x-line,a.y*.54);
 vec3 amber=vec3(1.,.20,.018);
 vec3 light=amber*(exp(-dot(g,g)*.0064)*.34*heat+f*.62);
 light+=vec3(1.,.60,.14)*core*.78+vec3(1.,.69,.26)*exp(-dot(p,p)*.023)*heat*.94;
 for(int i=0;i<5;i++){
  float k=float(i);
  float age=(delay-.35-.217*k)*.95;
  float opacity=smoothstep(.0,.15,age)*(1.-smoothstep(.47,1.,age));
  vec2 q=a-vec2((24.+20.*sin(k*3.75+side))*age+6.*sin(5.*age+k),9.+(57.+17.*cos(k))*age);
  light+=vec3(1.,.54,.107)*opacity*exp(-.24*q.x*q.x-.086*q.y*q.y);
 }
 return light;
}
void fragment(){
 vec2 p=(UV-.5)*vec2(166.,145.);
 vec3 a=jet(p-vec2(-10.,37.),-1.,phase);
 vec3 b=jet(p-vec2(10.,35.),1.,phase);
 vec3 light=a+b;
 float power=max(max(light.r,light.g),light.b);
 COLOR=vec4((light+vec3(.19,.024,.0)*power)*tint.rgb*tint.a,clamp(.47*power,0.,.72)*tint.a);
}
