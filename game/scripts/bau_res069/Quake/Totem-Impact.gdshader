shader_type canvas_item;
render_mode unshaded;
uniform float sec;
float h(vec2 p) {return fract(sin(dot(p,vec2(41.3,231.7)))*17134.33);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);}
void fragment(){
 vec2 px=(UV-vec2(.5,.63))*vec2(360.,206.);
 vec2 g=px/vec2(1.,.55);
 float r=length(g),a=atan(g.y,g.x);
 float t=max(sec,0.);
 float burst=1.-exp(-14.*t);
 float rumble=n(vec2(cos(a),sin(a))*5.+1.7);
 float front=12.+113.*burst;
 float crown=front*(.82+.14*rumble+.09*cos(7.*a+.9)+.04*sin(13.*a));
 float edge=exp(-abs(r-crown)/(2.+4.*(1.-burst)))*smoothstep(.06,.49,rumble+.13*cos(5.*a));
 float shock=edge*(1.-smoothstep(.08,.35,t));
 float ray=pow(max(0.,cos(a*11.+2.*sin(3.*a)+rumble*4.)),4.);
 float split=1.-smoothstep((14.+58.*ray)*(.55+.45*burst),(23.+81.*ray)*(.55+.45*burst),r);
 float core=split*(1.-smoothstep(.018,.149,t));
 // Dense ochre billows are thrown sideways. The hot inner lip shows for a few frames.
 float dust=0.,light=0.;
 float e=1.-exp(-6.*t);
 for (int j=0;j<9;j++){
  float i=float(j),angle=i*2.39996+.22;
  vec2 v=vec2(cos(angle),.52*sin(angle));
  vec2 center=v*(11.+e*(56.+15.*sin(4.*i)))-vec2(0.,sin(min(1.,t/.75)*3.1416)*(8.+8.*fract(i*.67)));
  vec2 rad=vec2(10.+20.*e,7.+11.*e)*(.83+.25*cos(i*1.8));
  vec2 q=(px-center)/rad;
  float grain=.63*n(q*2.73+i*12.+vec2(0.,t*1.1))+.37*n(q*6.4+i);
  float d=(1.-length(q))+.66*(grain-.5);
  float alpha=smoothstep(.02,.53,d)*smoothstep(.008,.092,t)*(1.-smoothstep(.12,.69,t));
  dust=max(dust,alpha*(.67+.31*grain));
  light=max(light,alpha*(.54-.36*q.y)*grain);
 }
 vec3 soil=mix(vec3(.39,.235,.143),vec3(.93,.73,.47),clamp(light*1.98,0.,1.));
 // Two thick sheets of ejecta kick up on impact; their hot underside rolls into dust.
 float throwout=1.-exp(-15.*t);
 float eject=0.;
 for(int j=0;j<7;j++){
  float i=float(j), side=mod(i,2.)*2.-1.;
  float xhop=side*(19.+8.*i+51.*throwout);
  float yhop=-(6.+(16.+17.*fract(i*.618))*sin(min(1.,t/.42)*3.1416))+7.*sin(i*3.);
  vec2 epos=vec2(xhop,yhop)*throwout;
  vec2 rpos=px-epos;
  rpos.y+=side*rpos.x*.29;
  vec2 q=rpos/vec2((16.+8.*fract(i*.71))*(.39+.91*throwout), (11.+11.*fract(i*.41))*(.46+throwout));
  float grit=n(q*3.+i*2.1+vec2(0.,t*3.));
  float lobe=1.-length(q)+.64*(grit-.43);
  eject=max(eject,smoothstep(.0,.45,lobe)*smoothstep(.0,.045,t)*(1.-smoothstep(.12,.39,t))*(.70+.30*grit));
 }
 float hot=max(core,max(shock,eject*(1.-smoothstep(.055,.24,t))));
 soil=mix(soil,vec3(.84,.51,.29),eject*.71);
 dust=max(dust,eject);
 vec3 colour=mix(soil,mix(vec3(.98,.44,.17),vec3(1.,.91,.67),max(core,shock*.66)),hot);
 COLOR=vec4(colour,max(hot,.83*dust)*step(0.,sec));
}
