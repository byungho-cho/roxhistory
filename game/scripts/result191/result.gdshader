shader_type canvas_item;
render_mode unshaded,blend_premul_alpha;
uniform float frame;
uniform vec2 gem;
uniform vec2 facet;
uniform bool victory;
float b(float d,float w){ float u=d/w;return exp(-u*u); }
float sat(float d){return clamp(d,0.,1.);}
float mist(float d){return b(d,1.1)*.69+b(d,4.)*.35+b(d,15.)*.18;}
float star(vec2 q,float spin){
 vec2 v=mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin)))*q;
 return b(length(q),3.)+.79*b(v.x,1.1)*b(v.y,12.)+.87*b(v.y,.76)*b(v.x,21.);
}
float grit(vec2 p){
 vec3 h=fract(p.xyx*vec3(.1031,.103,.0973));
 h+=dot(h,h.yzx+33.33);return fract((h.x+h.y)*h.z);
}
float noise(vec2 p){
 vec2 f=fract(p),i=floor(p);f=f*f*(3.-2.*f);
 return mix(mix(grit(i),grit(i+vec2(1.,0.)),f.x),mix(grit(i+vec2(0.,1.)),grit(i+1.),f.x),f.y);
}
float trace(vec2 p,vec2 a,vec2 c,float start,float end,float k){
 vec2 v=c-a;
 float t=sat(dot(p-a,v)/dot(v,v));
 float age=k-mix(start,end,t);
 float width=1.+max(0.,age)*.23;
 float d=length(p-mix(a,c,t))/width;
 return mist(d)*smoothstep(-.1,.16,age)*(1.-smoothstep(.28,5.6,age));
}
void fragment(){
 vec2 uv=UV*vec2(.5,1.);
 vec3 rgb=texture(TEXTURE,uv).rgb;
 float a=smoothstep(.025,.975,texture(TEXTURE,uv+vec2(.5,0.)).r);
 vec2 p=UV*vec2(960.,540.);
 float k=frame;
 vec3 ink=vec3(0.);
 vec3 frost=vec3(.13,.69,1.);
 vec3 white=vec3(.78,.98,1.);
 vec3 gold=vec3(1.,.65,.22);
 float shield=1.-a;
 float blue=smoothstep(.07,.23,rgb.b-rgb.r)*a;
 float n=noise(p*.108+vec2(.04*k,-k*.09));
 float back=0.;

 float dust=0.;
 float sparks=0.;
 if(victory){
   float charge=b(k-6.,4.)+.71*b(k-31.,4.)+.88*b(k-66.,5.);
   ink+=frost*b(distance(p,gem),14.)*charge*.48;
   ink+=white*star(p-gem,.32)*charge*.64;
   if(k<17.){
     float t=(k-3.)/10.;
     float h=p.y-mix(306.,152.,t);
     float bar=b(p.x-418.,2.3)*smoothstep(163.,172.,p.y)*(1.-smoothstep(299.,309.,p.y));
     ink+=frost*b(h,29.)*bar*(1.-smoothstep(232.,239.,p.y)* (1.-smoothstep(251.,260.,p.y)))*a*.79;
     ink+=white*blue*b(h,8.)*b(p.x-418.,13.)*b(p.y-181.,33.);
     ink+=frost*b(length(p-vec2(418.,181.)),27.)*b(k-11.,3.)*.39;
   }
   if(k>29.&&k<54.){
     vec2 q=(p-vec2(477.,239.))/vec2(122.,144.);
     float theta=atan(q.y,-q.x);
     float tip=1.38-(k-30.)*.238;
     float u=mod(theta-tip+.3,6.2831853)-.3;
     float life=smoothstep(30.,34.,k)*(1.-smoothstep(44.,51.,k));
     float tail=smoothstep(-.15,.16,u)*(1.-smoothstep(.26,2.86,u));
     float d=(length(q)-1.)*123.+10.*b(u,1.12)+1.7*(n-.5);
     float haze=b(d+6.,14.)*(.27+.22*n);
     back+=life*tail*(mist(d)*.68+haze*.84);
     back+=.22*max(trace(p,vec2(377.,280.),vec2(407.,288.),31.,32.,k),trace(p,vec2(407.,288.),vec2(416.,213.),32.,33.,k));
   }
   if(k>=50.&&k<70.){
     vec2 q=(p-vec2(480.,416.))/vec2(1.,.215);
     float t=sat((k-50.9)/16.);
     float r=27.+123.*(1.-pow(1.-t,3.));
     float alpha=smoothstep(0.,.085,t)*(1.-smoothstep(.17,.95,t));
     float d=length(q)-r+3.*n;
     back+=alpha*(mist(d*.42)*(.4+n)+.24*b(d+11.,19.));
     dust+=.45*b(k-53.,3.8)*b(q.y,60.)*b(q.x,109.);
   }
   if(k>60.&&k<76.){
     float trail=max(trace(p,vec2(401.,351.),vec2(412.,359.),61.,62.,k),trace(p,vec2(412.,359.),vec2(440.,343.),62.,63.,k));
     trail=max(trail,trace(p,vec2(440.,343.),vec2(479.,296.),63.,64.,k));
     trail=max(trail,trace(p,vec2(479.,296.),vec2(493.,193.),64.,65.,k));
     trail=max(trail,trace(p,vec2(493.,193.),vec2(475.,97.),65.,66.,k));
     trail=max(trail,trace(p,vec2(475.,97.),vec2(467.,76.),66.,67.,k));
     back+=trail*.99*smoothstep(61.25,63.9,k)*(1.-smoothstep(296.,364.,p.y));
   }
   if(k>=67.){
     vec2 tip=mix(vec2(467.,76.),vec2(463.,83.),smoothstep(68.,71.,k));
     vec2 q=p-tip;
     float load=b(k-73.,5.8);
     float scan=b(q.x-q.y+74.-(k-68.)*12.,10.);
     ink+=blue*b(length(q),57.)*(white*scan*.7+frost*.33)*load;
     ink+=white*star(q,.27+.038*(k-71.))*b(k-71.,2.05);
     back+=load*b(length(q-vec2(-12.,12.)),40.)*(.4+.23*n);
     float ang=atan(q.y,q.x);
     back+=load*b(length(q),59.)*.21*pow(abs(cos(ang*4.+k*.018)),12.);
   }
 }else{
   if(k<32.){
     vec2 q=p-vec2(401.,326.);
     ink+=blue*white*b(length(q),35.)*b(q.x-q.y-27.+k*2.7,9.)*.53*b(k-11.,8.);
     back+=.18*b(length(q),32.)*b(k-10.,9.);
   }
   if(k>33.&&k<47.){
     float s=b(k-42.,4.);
     ink+=frost*b(distance(p,gem),11.)*.38*s;
     ink+=white*star(p-gem,.26)*.32*s;
   }
   if(k>=45.&&k<80.){
     float tick=b(k-46.5,1.3);
     back+=tick*b(length(p-vec2(360.,430.)),22.)*.49;
     float wave=sat((k-52.)/17.);
     vec2 q=p-vec2(336.,431.);
     dust+=b(length(q/vec2(1.,.33))-mix(5.,91.,1.-pow(1.-wave,2.))+16.*n,15.)*smoothstep(.0,.09,wave)*(1.-smoothstep(.09,.8,wave))*(.015+.29*n)*smoothstep(6.,56.,abs(q.x))*smoothstep(.15,.72,n);
     dust+=b(length(q/vec2(1.,.28)),56.)*(.49*b(k-52.6,1.38)+.26*b(k-55.3,1.5));
   }
   if(k>=56.){
     vec2 q=p-vec2(335.,419.);
     float end=b(k-58.,3.6)+.32*b(k-66.,3.1);
     float retreat=1.-smoothstep(-6.,11.,q.x+q.y*.23-32.+(k-58.)*3.+n*13.);
     ink+=blue*(white*b(q.y+.28*q.x-3.,3.5)+frost*.44)*b(length(q),38.)*end*retreat;
     back+=b(length(q),39.)*end*.47;
     ink+=white*star(q+vec2(17.,-4.),.25)*b(k-59.,1.7)*.54;
   }
 }
 if(p.x>225.&&p.x<680.){
  for(int i=0;i<17;i++){
    float id=float(i);float h=fract(id*.618+.22);
    bool crown=victory&&k>=67.;
    float start=crown?67.4:(victory?51.:51.9);
    float t=(k-start-fract(id*.381)*5.)/(13.+h*9.);
    if(t<=0.||t>=1.)continue;
    vec2 xy;
    if(crown){
      float phi=2.4*id;
      xy=vec2(451.,101.)+vec2(cos(phi),sin(phi))*(18.+(1.-pow(1.-t,2.))*(24.+h*65.))+vec2(0.,-18.*t+27.*t*t);
    }else{
      float dir=mod(id,2.)<1.?-1.:1.;
      float dist=victory?49.:9.;
      xy=vec2(victory?480.:335.,417.+(victory?0.:13.))+vec2(dir*(dist+(1.-pow(1.-t,2.))*(15.+h*(victory?93.:56.))),-4.*t*(1.-t)*(11.+fract(id*.731)*(victory?57.:25.))+h*8.);
    }
    vec2 q=p-xy;
    float d=abs(q.x+.38*q.y)+abs(q.y)*.65;
    float blink=sin(t*3.14159)*(.65+.35*cos(id+k*.51));
    float v=blink*(b(d,.85+1.8*h)+.25*b(d,5.));
    if(victory&&!crown)v*=1.-smoothstep(61.,67.,k);
    if(victory&&mod(id,3.)>0.)sparks+=v;
    else dust+=v*(victory?.86:.39);
  }
 }
 if(facet.x>0.){
    float on=smoothstep(.15,.44,rgb.b)*smoothstep(.06,.17,rgb.g)*(1.-smoothstep(.15,.32,rgb.r-rgb.b));
    vec2 q=p-facet;
    float pulse=victory?.59+.27*b(k-36.,7.):.48-.26*smoothstep(42.,55.,k);
    float zone=b(length(q),15.);
    vec3 icy=vec3(.19,.69,.99)*(.29+rgb.g);
    rgb=mix(rgb,icy,pulse*on*zone);
    ink+=white*on*zone*b(q.x+.4*q.y-13.*sin(k*.45),3.2)*pulse*.47*a;
    back+=zone*pulse*.24;
 }
 ink+=shield*(back*frost+sparks*white+dust*gold);
 if(victory&&k>57.&&k<93.){
    vec2 side=uv+vec2(.0018,-.0044);
    float rim=a*(1.-smoothstep(.025,.975,texture(TEXTURE,side+vec2(.5,0.)).r));
    float sunbeam=b(k-71.,7.3)*(1.-smoothstep(165.,369.,p.y));
    rgb=mix(rgb,vec3(1.,.88,.56),rim*sunbeam*.49);
 }
 float gate=smoothstep(0.,3.,k)*(1.-smoothstep(87.,95.,k));
 COLOR=vec4(rgb*a+ink*gate,a);
}
