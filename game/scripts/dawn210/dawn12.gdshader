shader_type canvas_item;
render_mode unshaded;
uniform sampler2D field:hint_screen_texture,filter_linear_mipmap,repeat_disable;
uniform float t;
uniform vec2 extent;
uniform vec2 src;
uniform float pulse;
uniform float radius;
uniform float reach;
uniform float dim;
uniform float burst;
uniform float wake;
float hash(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.0997,.1153));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float lf(float x){return exp(-x*x);}
uniform sampler2D painting : source_color, filter_linear, repeat_disable;

// Camera x/y in the painted view converge on the low valley.
// Foreground spurs, flanking ridges and horizon are separated in camera space.
float inverse_depth(vec2 q) {
 float left=1.-smoothstep(.01,.43,q.x);
 float right=smoothstep(.68,.99,q.x);
 float distance_from_gap=abs(q.x-.50)*2.;
 float ridges=smoothstep(.62-.38*distance_from_gap,.84-.29*distance_from_gap,q.y);
 float mass= .09+.34*ridges+.23*smoothstep(.78,1.08,q.y);
 float spurs=left*smoothstep(.33,.51,q.y)+right*smoothstep(.61,.83,q.y);
 return min(1.,mass+.62*spurs);
}
vec2 project_view(vec2 q,float ride) {
 vec2 vanish=vec2(.502,.755);
 vec2 ray=(q-vanish)*.988;
 vec2 hit=ray+vanish;
 for(int i=0;i<3;i++){
   float iz=inverse_depth(hit);
   hit=vanish+ray*(1.-.084*ride*iz)+vec2(.005,-.011)*ride*iz;
 }
 return hit;
}
float vapour(vec2 pos,float now){
 // Sheared strata of mist. Separate air currents carry fine and coarse billows.
 vec2 x=pos+vec2(now*.73,.13*now);
 x+=.67*vec2(noise(x*.62),noise(x*.73+11.9));
 float n=.54*noise(x);
 x=mat2(vec2(1.85,1.08),vec2(-1.08,1.85))*x;
 n+=.27*noise(x-vec2(.13*now,1.));
 n+=.13*noise(x*2.19+51.+.26*now);
 n+=.06*noise(x*4.23+.195*now);
 return smoothstep(.25,.78,n);
}
vec3 cloudsea(vec3 base, vec2 q,float now,float shine, float bloom) {
 float side=abs(q.x-.50)*2.;
 float low=q.y+.215*side*side;
 float bands=lf((low-.93)/.139);
 float pass=smoothstep(.11,.54,base.r+.27*base.g);
 // Finite optical depth through three low-lying layers in the passes.
 float tau=1.;
 vec3 light=vec3(0.);
 vec3 amber=mix(vec3(.69,.733,.91),vec3(1.0,.866,.708),.30+.66*shine);
 for (int i=0; i<3; i++){
   float z=float(i);
   vec2 p=q*vec2(10.+2.*z,35.+7.*z)+vec2(18.*z,5.*z);
   p.y+=sin(q.x*12.+z*3.)*1.5;
   float f=vapour(p,now*(.23+z*.108));
   float shape=lf((low-.865-z*.082+.037*sin(q.x*17.+z*2.))/.067);
   float trans=exp(-(.75-z*.14)*shape*f*bands*pass);
   light+=tau*(1.-trans)*(amber*(.78+.245*f)+bloom*vec3(.25,.15,.02));
   tau*=trans;
 }
 return base*tau+light;
}
vec3 dawn_view(vec2 uv,float clock) {
 float now=clock-4.9;
 float ride=1.-pow(max(0.,1.-now/5.4),1.52);
 float lit=smoothstep(5.53,7.43,clock);
 float rise=smoothstep(5.40,8.60,clock);
 float spark=smoothstep(6.16,6.31,clock)*(1.-smoothstep(6.32,7.25,clock));
 float day=clamp(.82*lit+.56*spark+.18*rise,0.,1.);
 vec2 q=project_view(uv,ride);
 vec2 d=(q-vec2(.502,.755))*vec2(960.,540.);
 vec2 disk=d+vec2(0.,-10.+rise*24.);
 float range=length(disk);
 float horizon=lf(d.y/80.);
 float gap=lf(d.x/184.);
 vec3 art=texture(painting,q).rgb;
 vec3 dawn=art*mix(vec3(.51,.61,.77),vec3(1.05,.98,.938),day);

 float sunmask=smoothstep(.74,.959,art.r)*smoothstep(.43,.74,art.g);
 float shadow=1.-.83*smoothstep(-.5,6.,d.y);
 // Pools of light form in the gullies, followed by the longer rays.
 if(q.y>.46){dawn=cloudsea(dawn,q,now,day,spark*gap);}
 float phase=atan(disk.x,-disk.y+.0001);
 float shaft=pow(noise(vec2(phase*11.+.14*now,2.8)),2.)+.4*pow(noise(vec2(phase*39.-.15*now,7.1)),3.);
 float litair=exp(-range/166.)*smoothstep(6.18,6.47,clock)*(1.-smoothstep(7.,9.5,clock)*.42);
 float spread=1.-smoothstep(12.+430.*max(clock-6.2,0.),116.+430.*max(clock-6.2,0.),range);
 float veil=smoothstep(-.12,.36,cos(phase))+.22;
 float shine=(.075+.245*day+.059*spark)*lf(range/103.)+.35*lf(range/32.)*day;
 shine+=litair*shaft*veil*(.50+spark*.67)*spread;
 shine+=lf((disk.y-3.)/2.5)*lf(d.x/154.)*(.19*day+.26*spark);
 shine+=lf(disk.y/19.)*lf(d.x/201.)*(.21*day+.26*spark);
 float pearl=(1.-smoothstep(12.5,13.6,range))*sunmask*shadow;
 float pickup=smoothstep(6.1,6.46,clock);
 dawn+=vec3(1.,.561,.23)*shine*(1.-dawn*.79)*mix(.53,1.,sunmask+.03);
 dawn=mix(dawn,vec3(1.,.985,.824),pearl*pickup);
 dawn+=vec3(.10,.09,.17)*lf(range/26.)*pickup;
 dawn+=vec3(.18,.096,.013)*lit*smoothstep(.54,.90,art.r)*horizon*(1.-gap);
 return min(dawn,vec3(1.));
}

void fragment(){
 vec2 p=UV*extent;
 vec2 uv=p/extent;
 vec2 c=p-.5*extent;
 vec2 v=p-src;
 float grain=hash(floor(p*1.75));
 vec3 raw=textureLod(field,SCREEN_UV,0.).rgb;
 vec3 b=textureLod(field,SCREEN_UV,3.1).rgb;
 vec3 scene=mix(raw,b,.59*dim);
 float edge=dot(uv-.5,uv-.5);
 float luma=dot(scene,vec3(.3,.57,.13));
 scene*=1.-edge*(.54+wake*.73);
 scene*=mix(vec3(1.),vec3(.91,.87,.77),wake);
 vec2 ground=v*vec2(1.,1.76);
 float r=length(ground);
 float dist=length(v);
 float a=atan(v.y,v.x+.001);
 float haze=noise(ground*.029-t*1.3);
 float rays=pow(noise(vec2(a*31.,t*.42)),3.)*.78+pow(noise(vec2(a*66.,.5+t*.38)),3.)*.52;
 float r0=r-radius+(haze-.5)*5.;
 float bloom=(lf(r0/42.)*.37+lf(r0/12.)*.31+lf(r0/2.2)*.57+lf((r0+12.)/1.1)*.19);
 float blast=burst*(.085+.52*lf(dist/67.)+rays*1.22*lf(dist/301.)+.35*lf(v.y/3.4)*lf(v.x/300.));
 float front=(bloom*(.7+.61*haze)+rays*lf((r0+75.)/132.)*.7+lf((r0+80.)/112.)*.11)*reach;
 float shine=pulse*(lf(dist/90.)*.95+lf(v.x/10.)*lf(v.y/157.)*.42+rays*lf(dist/181.)*.58);
 float power=.38*shine+blast+.76*front;
 power=1.75*(1.-exp(-power*.60));
 power+=.12*lf((r0+30.)/50.)*reach;
 vec3 hot=vec3(1.,.574,.16)*power+vec3(.37,.52,.68)*max(0.,power-.61);
 scene+=hot*(1.0-.69*scene);
 if (dim>.0001) {
 c.y+=61.;
 float rad=length(c);
 float ang=atan(c.y,c.x+.001);
 vec3 dusk=dawn_view(uv,t);
 // Falloff on the sky only, gold text stays independent of the moving landscape.
 float safe=exp(-pow(abs(c.x)/243.,2.)-pow(abs(c.y-28.)/124.,4.));
 dusk*=1.-.60*edge;
 dusk=mix(dusk,vec3(.009,.023,.074),.59*safe);
 dusk*=1.-.43*lf((c.y-101.)/19.)*lf(c.x/217.);
 float aura=lf(rad/184.)*.38+lf((rad-160.)/33.)*.33;
 float halo=(.15+.41*pow(noise(vec2(ang*33.,t*.087)),3.))*aura;
 float boom=lf((t-6.29)/.24);
 float goldRing=length(c*vec2(1.,1.));
 float pulseR=75.+235.*(1.-exp(-max(0.,t-6.2)*3.7));
 float flareR=(.5*lf((goldRing-pulseR)/26.)+.21*lf((goldRing-pulseR)/2.))*smoothstep(6.18,6.25,t)*(1.-smoothstep(6.32,6.88,t));
 dusk+=vec3(.37,.189,.057)*(halo+.16*lf(c.y/38.)*lf(c.x/305.)+flareR+boom*.41*lf(rad/211.))*smoothstep(5.13,6.,t);
 for(int i=0;i<3;i++){
  float f=float(i);
  float age=t-(5.60+f*.30);
  vec2 d=c-vec2((f-1.)*128.,-13.);
  float light=smoothstep(-.08,.002,age)*(1.-smoothstep(.0,.37,age));
  dusk+=vec3(.54,.32,.09)*light*(.71*lf(length(d)/57.)+.69*lf(d.y/3.0)*lf(d.x/108.)+.21*lf(d.y/12.)*lf(d.x/142.));
 }
 float village=1.-smoothstep(.015,.79,dim);
 float reveal=smoothstep(.22,1.,dim);
 vec3 twilight=mix(scene,vec3(.012,.033,.072),1.-village);
 scene=mix(twilight,dusk,reveal);
 }
 COLOR=vec4(scene,1.);
}
