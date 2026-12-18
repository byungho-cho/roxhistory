shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float age = 0.0;
uniform float release = -1.0;
uniform vec2 aim = vec2(1.,0.);
uniform vec2 target;
uniform float intensity = 1.0;

float halo(float x) {
 return 1.0 / (1.0+x*x);
}
float hash(float p) {
 return fract(sin(p*21.169)*437.31);
}
float rough(vec2 unit,float t) {
 return sin(dot(unit,vec2(17.,-28.))+t*7.)*.46+sin(dot(unit,vec2(42.,79.))-t*8.)*.28+sin(dot(unit,vec2(-88.,152.))+t*14.)*.26;
}
void fragment() {
 vec2 p=(UV-.5)*vec2(920.,512.);
 vec2 n=p/max(1.,length(p));
 float r=length(p);
 float t=age;
 float a=dot(n,aim);
 vec2 h=vec2(dot(p,aim),dot(p,vec2(-aim.y,aim.x)));
 vec3 teal=vec3(.04,.69,.91);
 vec3 gold=vec3(1.,.59,.12);
 vec3 ice=vec3(.42,.88,1.);
 vec3 c=vec3(0.);
 float punch=1.-smoothstep(.025,.17,t);
 float pulse=1.-smoothstep(.065,.37,t);
 float grit=rough(n,t);
 // A concentrated shield flare, with a thin anamorphic streak.
 float pulse_r=13.+t*81.;
 c+=vec3(1.,.89,.52)*halo(r/pulse_r)*punch*.82;
 c+=teal*halo(r/(pulse_r*1.78))*pulse*.18;
 c+=vec3(1.,.97,.78)*halo((p.y+.095*p.x)/2.4)*halo(p.x/84.)*punch*.85;
 c+=gold*halo((p.y+.095*p.x)/10.)*halo(p.x/110.)*punch*.28;
 // Fractured shock front accelerates away from the shield.
 float q=1.-pow(max(0.,1.-t/.42),3.);
 float dx=r-(13.+q*127.+grit*(1.+8.*q));
 float wing=.26+.74*smoothstep(.02,.95,abs(a));
 float cut=smoothstep(-.83,.18,grit+.55-q*.61);
 c+=wing*pulse*(teal*(.69*halo(dx/10.)+.16*halo(dx/30.))+ice*halo(dx/1.65)*1.18)*cut;
 float angle=atan(n.y,n.x+.0001);
 float spike=pow(max(0.,sin(31.*angle+2.*sin(9.*angle))),12.);
 float ray=spike*pow(hash(floor(angle*5.)),2.)+.45*pow(max(0.,sin(52.*angle)),30.);
 c+=(ice*.44+gold*.6)*ray*halo(r/75.)*pulse*.49;
 // Counter travels from the shield to the actual target as the shove lands.
 if (release>=0.) {
  float u=release;
  vec2 v=p-target;
  float kick=1.-smoothstep(.008,.16,u);
  c+=vec3(1.,.84,.47)*kick*halo(length(v)/22.)*.59;
  float k=1.-pow(max(0.,1.-u/.56),3.);
  vec2 e=(p-target*.63-vec2(0.,21.))/vec2(1.,.48);
  float len=length(e);
  vec2 en=e/max(1.,len);
  float grain=rough(en,u);
  float rise=dot(en,aim);
  float radius=28.+k*298.+grain*(3.+k*13.);
  float d=len-radius;
  float edge=smoothstep(-.76,.02,grain+.41-u*.97);
  float fall=(1.-smoothstep(.025,.59,u))*(.51+.49*smoothstep(-.5,.9,rise));
  c+=fall*edge*(teal*(.85*halo(d/19.)+.27*halo(d/48.))+ice*1.07*halo(d/3.5)+gold*halo((d+16.)/5.)*.76);
  float fan=smoothstep(-.1,.92,rise);
  c+=teal*fan*fall*halo((d+32.)/56.)*(.45+.3*grain);
  vec2 w=h-vec2(dot(target,aim),0.);
  float beam=w.x+.003*w.y*w.y-197.*k;
  c+=(ice*halo(beam/3.2)+teal*halo(beam/24.))*fall*halo(w.y/102.)*max(0.,.78+grain);
 }
 float border=(1.-smoothstep(.40,.50,abs(UV.y-.5)))*(1.-smoothstep(.40,.50,abs(UV.x-.5)));
 float peak=max(c.r,max(c.g,c.b));
 c=mix(c,vec3(dot(c,vec3(.2126,.7152,.0722))),.13)*.63/(1.+peak*1.23);
 COLOR=vec4(c*border*intensity,1.);
}
