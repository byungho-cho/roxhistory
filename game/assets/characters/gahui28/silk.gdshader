shader_type canvas_item;
uniform float t;
uniform float bend;
uniform float radius;
uniform bool ground;
uniform vec2 up;
uniform bool bloom;
float hash(vec2 p){
 vec3 q=fract(p.xyx*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
 vec2 i=floor(p),s=fract(p);s=s*s*(3.-2.*s);
 return mix(mix(hash(i),hash(i+vec2(1,0)),s.x),mix(hash(i+vec2(0,1)),hash(i+1.),s.x),s.y);
}
void fragment(){
 vec2 p=(UV-.5)*vec2(1.4,1.)+vec2(.5,0.);
 float x=p.x;
 if(ground){
  p.y*=3.;float a=t-.42*clamp(x,0.,1.);
  float n=noise(p*vec2(10.,21.))*.65+noise(p*vec2(32.,58.))*.35;
  float y=p.y+.028*sin(10.*x+bend)+.016*cos(18.*x)+.072*(n-.5);
  float r=length(vec2((x-.51)*2.,y*9.1));
  float wet=1.-r+.87*(n-.46)+.09*sin(25.*x)-1.55*smoothstep(.49,1.38,a);
  float cover=smoothstep(-.29,.22,wet)*smoothstep(-.04,.09,a);
  float flow=noise(vec2(7.*x-3.*a,32.*y+sin(x*14.-4.*a)));
  float shine=smoothstep(.67,.92,flow+.19*(n-.4));
  float ring=abs(length(vec2((x-.87)*.65,y*1.35))-.17*smoothstep(.0,.56,a));
  vec3 c=mix(vec3(.54,.99,1.),vec3(.04,.81,1.),smoothstep(.01,.43,wet)*.87);
  c=mix(c,vec3(.67,1.,1.),flow*.6);
  c=mix(c,vec3(.84,1.,1.),min(1.,shine+(1.-smoothstep(.0,.012,ring))*.72)*(1.-smoothstep(.27,.9,a)));
  COLOR=vec4(c,cover*(.49+.31*shine)*(1.-smoothstep(.8,1.38,a)));
 }else{
  float u=clamp(x,0.,1.);
  for(int j=0;j<3;j++){
   u=clamp(x-up.x*sin(3.141593*u)*(bend+.033*sin(6.283185*u)),0.,1.);
  }
  float y=p.y-up.y*sin(3.141593*u)*(bend+.033*sin(6.283185*u));
  float age=t-u;
  float tail=clamp(age/.69,0.,1.);
  float rise=smoothstep(0.,.17,t)*smoothstep(-.002,.055,x);
  float exit_wave=smoothstep(1.,1.56,t);
  float wave=sin(u*13.-t*3.+bend*24.);
  float wr=radius*(.94-.58*tail)*(1.+.14*wave);
  float z=y/wr;
  float v=z-.39*wave*tail;
  float k=noise(vec2(16.*u-2.*t,v*2.5));
  float grain=noise(vec2(48.*u-6.*t,v*5.));
  float flicker=sin(u*20.-t*6.+v*2.);
  float choppy=.68*k+.32*grain-.5;
  float dist=abs(v+.21*choppy+.08*flicker);
  float breakup=tail+.52*exit_wave+.16*dist-.48*choppy;
  float mask=rise*smoothstep(.0,.06,age)*(1.-smoothstep(1.,1.015,x))*(1.-smoothstep(.7,1.09,breakup));
  float body=1.-smoothstep(.48,1.06,dist-.28*choppy);
  float ridge=abs(v+.31+.22*sin(u*13.-t*4.)+.10*choppy);
  float foam=(1.-smoothstep(.025,.17,ridge))*(.54+.46*k);
  float arc=abs(abs(v-.14*wave)-(.71+1.1*sin(tail*3.14)+.24*wave));
  float lace=(1.-smoothstep(.02,.19,arc))*(.58+.4*flicker);
  float curl=abs(v-.4-1.3*sin(7.*tail)*sin(3.14159*tail));
  float spray=(1.-smoothstep(.05,.28,curl))*.72;
  float glint=max(foam,max(lace,spray));
  vec3 liquid=mix(vec3(.015,.38,.72),vec3(.06,.85,.99),smoothstep(-.8,.44,v+.53*choppy));
  liquid=mix(liquid,vec3(.56,.97,1.),smoothstep(.39,.86,k)*.76);
  vec3 color=mix(liquid,vec3(.95,1.,1.),glint);
  float alpha=max(body*.92,max(spray,lace))*mask;
  if(bloom){
   float halo=.23*exp(-.32*dist*dist)+.28*exp(-4.*ridge*ridge)+.12*exp(-arc*arc*2.);
   COLOR=vec4(.27,.86,1.,halo*rise*smoothstep(.0,.07,age)*(1.-smoothstep(.35,.95,tail+exit_wave))*(1.-smoothstep(.99,1.02,x)));
  }else{COLOR=vec4(color,alpha);}
 }
}