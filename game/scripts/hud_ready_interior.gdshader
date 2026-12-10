shader_type canvas_item;
render_mode unshaded;
uniform vec4 energy_color : source_color = vec4(.33,.82,1.,1.);
uniform vec4 head_color : source_color = vec4(.65,.93,1.,1.);
uniform float clock=0.;
uniform float burst_age=1.;
uniform int kind=0;
uniform bool shield_wave=false;
uniform float energy_gain=1.;
float wave(float seconds,float r,float angle){
 float q=mod(seconds+.035,1.46);
 float t=q/.72;
 if(seconds<0. || t<=0. || t>=1.)return 0.;
 float e=t*t*(3.-2.*t);
 float at=.14+.84*(1.-pow(1.-t,1.24));
 float perturb=(sin(angle*6.+clock*4.)+.52*sin(angle*13.-clock*6.))*.029*t;
 float f=clamp((clock-.06)/.18,0.,1.)*(1.-.82*e)*min(1.,t/.15);
 return (exp(-pow((r-at-perturb)/.13,2.))*.69+exp(-pow((r-at-perturb)/.04,2.))*.83)*f;
}
void fragment(){
 vec2 p=(UV-vec2(.5))*2.;float r=length(p);
 float clip=1.-smoothstep(.98,1.,r);
 float angle=atan(p.y,p.x+.000001);
 float dt=clock;float index=float(kind);
 float phase=dt*4.19+index*1.08-.76;
 float burst=exp(-pow(burst_age-.11,2.)/.021);
 float pct=min(1.,burst_age/.15);
 // The reference reduces steady afterglow by 24%, leaving 76%.
 float afterglow=1.-.24*smoothstep(.25,.65,burst_age);
 float haze=(.60+.35*burst)*pct*afterglow*(.92+.08*sin(dt*6.+index));
 float ribbons=0.;float tint_mix=0.;
 for(int k=0;k<2;k++){
  float span=k==0?2.22:1.93;
  float a0=phase+(k==0?0.:PI+.15);
  float f=(mod(angle-a0+PI,TAU)-PI)/span+.5;
  if(f>0. && f<1.){
   float t=dt+index*.37;
   float rise=pow(sin(PI*f),.78);
   float centre=.81+.074*sin(f*5.1+t*2.2+float(k+1))+.028*sin(f*13.-t*4.2)+.052*f;
   float outer=centre+.034*rise;
   float inner=centre-(.145+.07*sin(f*9.+t*2.))*rise;
   float band=smoothstep(inner-.065,inner+.065,r)*(1.-smoothstep(outer-.065,outer+.065,r));
   float tail=mix(.02,1.,smoothstep(.06,.9,f));
   ribbons+=band*tail*haze*1.25;
   tint_mix=max(tint_mix,smoothstep(.44,1.,f)*band);
  }
 }
 float halo=(.36+.38*burst)*pct*afterglow*mix(.33,.64,smoothstep(0.,.82,r))*(1.-smoothstep(.82,1.,r));
 float ray_edge=.30+.16*burst+pow(.5+.5*cos(angle*16.),4.)*(.25+.25*burst);
 float rays=(1.-smoothstep(ray_edge-.10,ray_edge+.10,r))*.45*burst;
 float alpha=halo+ribbons+rays;
 if(shield_wave)alpha=alpha*.31+wave(dt,r,angle)+.42*wave(dt-.25,r,angle);
 COLOR=vec4(mix(energy_color.rgb,head_color.rgb,tint_mix*.40),clip*alpha*energy_gain);
}
