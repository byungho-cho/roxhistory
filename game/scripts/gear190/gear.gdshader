shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform vec4 path;
uniform int who;
uniform bool act;
uniform float sec;
uniform float gain=1.;
float bell(float x){return exp(-x*x);}
float ramp(float x,float a,float b){return smoothstep(a,b,x);}
float sat(float x){return clamp(x,0.,1.);}
float timed(float k,float m,float w){return bell((k-m)/w);}
float gleam(vec2 q,float ang){
 vec2 v=mat2(vec2(cos(ang),sin(ang)),vec2(-sin(ang),cos(ang)))*q;
 return bell(length(q)/5.)+.92*bell(v.x/1.28)*bell(v.y/18.)+.8*bell(v.y/1.02)*bell(v.x/13.);
}
float hash(vec2 v){vec3 p=fract(vec3(v.xyx)*vec3(.1031,.103,.0973));p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float noise(vec2 v){
 vec2 i=floor(v),q=fract(v);q=q*q*(3.-2.*q);
 return mix(mix(hash(i),hash(i+vec2(1,0)),q.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),q.x),q.y);
}
float band(float d,float w){return .59*bell(d/w)+.3*bell(d/(4.*w))+.11*bell(d/(11.*w));}
float rail(vec2 p,vec2 a,vec2 b){
 vec2 v=b-a;return length(p-a-v*sat(dot(p-a,v)/dot(v,v)));
}
float sweep(vec2 p, float k,float origin,bool second){
 float u=(p.x-208.)/499.;if(second)u=1.-u;
 float y=second?mix(389.,621.,u)+122.*sin(3.14159*u):mix(590.,461.,u)+82.*sin(3.14159*u);
 float phase=k-origin-2.4*u;
 float b=ramp(u,.0,.12)*(1.-ramp(u,.86,1.))*ramp(phase,-.45,.55)*(1.-ramp(phase,1.,10.));
 if(b<.001)return 0.;
 float v=p.y-y;float j=noise(p/vec2(22.,8.)+phase*.23);
 float fade=1.-ramp(phase+j*4.+abs(v)*.06,5.,10.);
 float w=sin(3.14*u);
 return fade*b*(band(v+3.*j,1.55)+.39*bell((v-9.)/(10.+14.*w))*(.4+.6*j));
}
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec2 p=UV*959.+.5;
 vec2 uv=p/vec2(960.,1920.);
 vec3 c=texture(TEXTURE,uv).rgb;
 float a=texture(TEXTURE,uv+vec2(0.,.5)).r;
 vec2 h=path.xy,q=p-h;
 float r=length(q);
 float k=sec*24.;
 float on=act?ramp(k,0.,4.)*(1.-ramp(k,who==2?40.:69.,who==2?50.:78.)):ramp(k,4.,16.)*(1.-ramp(k,96.,107.));
 float hot=0.,core=0.,halo=0.,under=0.,top=0.;
 vec3 hue=vec3(1.,.275,.028),light=vec3(1.,.82,.39);
 if(who==0){
  vec2 z=q/vec2(106.,163.);float d=length(z);
  float amber=ramp(c.r-c.b,.25,.46)*ramp(c.g-c.b,.09,.23)*a;
  float charge=act?.8*timed(k,38.,9.)+.94*timed(k,48.5,3.1):timed(k,64.,29.);
  float burst=act?timed(k,48.5,2.3)+.6*timed(k,32.,2.):timed(k,33.,4.)+.48*timed(k,90.,5.);
  float u=act?(k-22.)/21.:(k-28.)/57.;
  float ring=d-u*1.03+.018*sin(atan(z.y,z.x)*6.);
  float sweep1=bell((z.y-z.x*.35+2.*u-1.)/.2);
  float shield=(1.-ramp(d,.75,1.))*amber;
  hot=shield*(.44*bell(ring/.19)+.4*charge*sweep1+.15*charge)+.24*charge*bell(r/22.);
  core=shield*(.43*band(ring,.019)+.17*sweep1)+burst*.77*gleam(q+vec2(4.,6.),-.23);
  halo=.32*charge*bell(r/43.);
  float arc=.5+.5*cos(2.*atan(z.y,z.x)+u*6.283);
  if(q.y>-124.)under=ramp(q.y,-124.,-100.)*charge*(.23+.65*arc*arc)*band(d-1.024,.024);
  if(act && k>=47. && p.y>782.){
    float t=sat((k-47.)/13.);vec2 g=(p-vec2(530.,859.))/vec2(264.,46.);
    float ds=length(g)-1.+pow(1.-t,3.);
    under+=1.4*band(ds,.036)*(1.-ramp(t,.13,1.))*ramp(t,.0,.12)*(.65+.35*noise(p*.11));
  }
 }else if(who==1){
  hue=vec3(1.,.53,.046);light=vec3(1.,.958,.71);
  vec2 v=path.zw-h;float l=max(length(v),1.);vec2 b=v/l;
  float u=dot(q,b)/l;float x=dot(q,vec2(b.y,-b.x));
  float width=3.+16.*pow(sat(u),.55)+4.*bell((u-.42)/.26);
  float inside=ramp(u,-.01,.09)*(1.-ramp(u,.87,1.))*(1.-ramp(abs(x),width-3.,width+2.))*a;
  float shine=act?timed(k,36.,8.)+timed(k,50.,3.)+.95*timed(k,59.,4.):timed(k,46.,25.);
  float front=act?fract((k+2.)/13.):(k-24.)/38.;
  float gliss=bell((u+front-1.+x*.009)/.16);
  hot=inside*(.13+.44*shine+.38*gliss);
  core=inside*(.85*gliss+.62*bell((x+.59*width)/2.3)*shine);
  halo=.32*shine*bell(rail(p,h,path.zw)/24.);
  float flash=act?timed(k,35.,2.)+timed(k,52.,2.)+timed(k,59.,2.5):timed(k,58.,4.);
  core+=gleam(q-b*8.,.42)*flash;
  if(act){
    under=1.16*(sweep(p,k,46.4,false)+sweep(p,k,56.5,true));
    if(k>30.&&k<46.){
      vec2 d=p-vec2(371.,275.+max(0.,k-38.)*6.);float th=atan(d.y,d.x);
      float wing=pow(.5+.5*cos(th+(k-35.)*.82),2.);
      under+=.73*ramp(k,30.,34.)*(1.-ramp(k,40.,45.))*wing*band(length(d)-89.+6.*sin(th*2.),2.6);
    }
  }else{
    vec2 pin=vec2(388.,611.);
    core+=.83*gleam(p-pin,.25)*timed(k,21.,4.)*ramp(c.r-c.g,.15,.37);
  }
 }else if(who==2){
  hue=vec3(.03,.70,1.);light=vec3(.73,.985,1.);
  float end=act?20.:86.;float begin=act?2.:17.;
  float front=(k-begin)/(end-begin);
  vec2 b=path.zw;
  float rod=min(rail(p,h,vec2(373.,490.)),min(rail(p,vec2(373.,490.),vec2(357.,462.)),rail(p,vec2(357.,462.),vec2(380.,430.))));
  float t=bell((p.y-714.+front*287.)/44.);
  float g=timed(k,begin+4.,act?3.:6.);float ball=timed(k,end,act?8.:16.);
  float allow=1.-ramp(p.y,487.,497.)*(1.-ramp(p.y,547.,552.));
  hot=allow*bell(rod/6.2)*(.26+1.24*t+.34*ramp(front,.05,.9))+.55*g*bell(r/19.)+ball*.55*bell(length(p-b)/22.);
  core=allow*(t*1.2+.26*ramp(front,.3,.93))*bell(rod/2.25)+g*gleam(q+vec2(6.,3.),.12)+.84*ball*gleam(p-b+vec2(2.,1.),-.23);
  halo=.53*ball*bell(length(p-b)/35.)+.31*g*bell(r/31.);
  if(act && p.x>565. && p.y<570.){
   vec2 pool=p-vec2(646.,429.);
   float f=timed(k,22.,11.);
   float d=length(pool/vec2(77.,24.));
   float ring=band(d-.62-.18*sin(k*.39),.042);
   under+=f*.64*ring +.22*f*bell(length(pool)/75.);
   float water=ramp(c.b-c.r,.06,.39)*ramp(c.b,.66,.92)*a;
   float caustic=noise(p*.11-vec2(k*.052,-k*.18));
   hot+=water*(.13+.68*caustic);
   core+=water*(.28+.79*bell((caustic-.6)/.089));
  }
 }else{
  hue=vec3(1.,.092,.015);light=vec3(1.,.704,.24);
  float spin=act?ramp(k,17.,22.)*(1.-ramp(k,44.,50.)):0.;
  float fire=act?.72*timed(k,28.,13.)+.91*timed(k,57.,8.):timed(k,58.,31.);
  float pulse=act?timed(k,21.,3.)+.65*timed(k,44.,4.)+timed(k,61.7,2.):timed(k,28.,4.)+.56*timed(k,84.,5.);
  float red=ramp(c.r-c.g,.24,.52)*(1.-ramp(c.g,.36,.56))*a;
  float reach=act&&k>17.&&k<60.?1.-ramp(r,55.,116.):(1.-ramp(abs(q.x),48.,65.))*(1.-ramp(abs(q.y),200.,250.));
  float v=act?bell((r-(k-52.)*23.)/45.):bell((q.y-215.+(k-19.)*5.4)/50.);
  hot=red*reach*(.43*fire+.76*v)+.23*fire*bell(r/24.);
  core=red*reach*.51*v+.78*gleam(q+vec2(4.,4.),-.32)*pulse;
  halo=.33*fire*bell(r/42.);
  if(spin>0.){
    vec2 z=(p-vec2(537.,232.))/vec2(232.,108.);float th=atan(z.y,z.x);float d=length(z);
    float streak=pow(.5+.5*cos(2.*th+.654*k),2.);
    under=spin*streak*band(d-1.04+.025*sin(th*4.+k*.42),.036)*1.16;
  }
  if(act&&k>60.&&p.y>764.){
    float t=sat((k-60.)/14.);vec2 g=(p-vec2(342.,862.))/vec2(220.,39.);
    float dist=length(g)-.92+.88*pow(1.-t,3.);
    under+=ramp(t,0.,.15)*(1.-ramp(t,.33,1.))*band(dist+noise(p*.055)*.07,.042);
  }
 }
 // Distance-shaped fragments. Each one carries its own lifetime and depth.
 float start=who==0?48.:(who==1?57.:(who==2?22.:61.));
 if(act && (who==0||who==3) && k>=start && p.y>620.){
    vec2 centre=who==0?vec2(529.,861.):vec2(341.,865.);
    float age=k-start;
    vec2 g=p-centre;
    float outwards=1.-pow(1.-sat(age/13.),2.);
    float haze=bell((abs(g.x)-58.-117.*outwards)/53.)*bell((g.y+7.+outwards*38.)/27.);
    under+=haze*.42*timed(age,5.,4.)*noise(g*.083-vec2(0.,age*.29));
    for(int i=0;i<16;i++){
      float j=float(i),n=hash(vec2(j,12.));float tt=sat((age-2.9*hash(vec2(j,3.)))/(8.+8.*n));
      float dir=mod(j,2.)==0.?1.:-1.;
      vec2 pos=vec2(dir*(35.+(210.*n+61.)*tt),-tt*(80.+n*185.)+135.*tt*tt);
      vec2 v=g-pos;
      vec2 a1=normalize(vec2(dir,tt*2.-1.3));
      float height=dot(v,a1),width=dot(v,vec2(a1.y,-a1.x));
      float spark=bell(width/1.48)*bell(height/(2.+n*6.))+.25*bell(length(v)/9.);
      under+=spark*sin(3.14159*tt)*1.36;
    }
 }
 if(who==2 && act && p.x>565. && p.y<550.){
   for(int i=0;i<10;i++){
     float j=float(i),seed=hash(vec2(j,2.));
     float t=sat((k-17.-j*1.2)/15.);
     vec2 pos=vec2(636.+(seed-.5)*72.+144.*t*t,420.-(49.+seed*130.)*t+75.*t*t+20.*sin(j*9.));
     vec2 v=(p-pos)/(2.1+2.3*seed);
     under+=sin(t*3.14159)*(.83*band(length(v)-.84,.21)+.46*bell(length(v-vec2(-.4,-.5))/.43));
   }
 }
 if(who==1 && act && k>32. && k<48. && p.y<407.){
   for(int i=0;i<8;i++){
     float j=float(i),t=sat((k-31.-j*.93)/9.);
     float ang=j*2.4+.85*t;
     vec2 pt=p-vec2(372.,274.)-(82.+t*48.)*vec2(cos(ang),sin(ang));
     under+=.72*sin(t*3.14159)*gleam(pt*2.5,ang);
   }
 }
 if(!act){
   float crest=who==0?84.:(who==1?56.:(who==2?86.:78.));
   vec2 focus=who==2?path.zw:h;
   vec2 rel=p-focus;
   if(abs(rel.x)<190. && rel.y> -180. && rel.y<142.){
    for(int i=0;i<7;i++){
      float j=float(i),seed=hash(vec2(j,7.));
      float t=sat((k-crest+14.-1.7*j)/24.);
      float dir=mod(j,2.)==0.?1.:-1.;
      vec2 fly=vec2(dir*(12.+32.*seed+t*22.),18.-(55.+51.*seed)*t);
      if(who==3)fly+=vec2(dir*41.,18.);
      if(who==0)fly+=vec2(dir*79.,34.);
      vec2 d=rel-fly;
      under+=sin(3.14159*t)*(.88*gleam(d*3.1,seed)+.12*bell(length(d)/9.));
    }
   }
 }
 // Avoid any particle edge reaching the UI when the weapon is near the viewport edge.
 float amt=gain*on*ramp(p.y,who==1?111.:35.,who==1?138.:75.)*(1.-ramp(p.y,902.,927.));
 // Darker facet opposite the reading edge keeps the jewel legible.
 if(who==0||who==3){
   float facet=bell((r-11.)/4.)*ramp(q.y-q.x,-5.,4.);
   c*=1.-facet*amt*vec3(.10,.25,.26);
   core+=band(r-13.,.92)*.31*sat(.65+.4*sin(k*.19+q.y*.1));
 }
 if(who==2){
   float d=length(p-path.zw);
   core+=.47*band(d-9.,.8)*ramp(path.z-p.x,-2.,6.);
 }

 vec3 lit=c+(1.-c)*(hue*hot+light*core+halo*hue*.31)*amt;
 float f=sat((under+halo)*amt);
 float opacity=a+f*(1.-a);
 vec3 color=(min(lit,vec3(1.))*a+mix(hue,light,sat(under))*f*(1.-a))/max(.0001,opacity);
 COLOR=tint*vec4(color,opacity);
}