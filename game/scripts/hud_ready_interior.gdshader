shader_type canvas_item;
render_mode unshaded;
uniform vec4 energy_color : source_color = vec4(.33,.82,1.,1.);
uniform float clock = 0.;
uniform float burst_age = 1.;
uniform bool shield_wave = false;
float wave(float seconds, float r) {
 float t=mod(max(seconds,0.),1.46)/.72;
 if(seconds<0. || t>1.) return 0.;
 float at=.14+.84*(1.-pow(1.-t,1.24));
 float band=exp(-pow((r-at)/.22,2.))*.22+exp(-pow((r-at)/.05,2.))*.35;
 return band*sin(PI*t)*(1.-.35*t);
}
void fragment(){
 vec2 p=(UV-vec2(.5))*2.;
 float r=length(p);
 float clip=1.-smoothstep(.97,1.,r);
 float angle=atan(p.y,p.x)+PI*.5;
 float phase=clock*4.19;
 float echo=pow(.5+.5*cos(2.*(angle-phase+.76)),5.);
 float burst_t=clamp(burst_age/.55,0.,1.);
 float flash=burst_age<.11?burst_age/.11:1.-smoothstep(.11,.55,burst_age);
 float settling=mix(1.,.24,smoothstep(.25,.65,burst_age));
 float inner=echo*(.07+.15*smoothstep(.25,.95,r))*settling;
 if(shield_wave)inner=(wave(clock,r)+.42*wave(clock-.25,r))*.31;
 float radius=1.-pow(1.-burst_t,3.);
 float expansion=exp(-pow((r-radius)/.20,2.))*flash*.62;
 COLOR=vec4(energy_color.rgb,clip*(inner+expansion));
}
