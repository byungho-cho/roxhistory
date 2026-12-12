shader_type canvas_item;
render_mode unshaded;
uniform sampler2D view_tex:hint_screen_texture,repeat_disable,filter_linear;
uniform vec2 point;uniform vec2 axis;
uniform float f;uniform float amount;
float hash(vec2 v){return fract(sin(dot(v,vec2(42.127,74.516)))*4375.61);}
float fracture(vec2 v){
 vec2 i=floor(v);vec2 u=fract(v);u=u*u*(3.-2.*u);
 return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),u.x),u.y);
}
float jag(float x,float seed){
 float q=floor(x);
 return mix(hash(vec2(q,seed)),hash(vec2(q+1.,seed)),fract(x))-.5;
}
void fragment(){
 vec2 dir=normalize(axis/SCREEN_PIXEL_SIZE);
 float dist=dot((SCREEN_UV-point)/SCREEN_PIXEL_SIZE,vec2(-dir.y,dir.x))*SCREEN_PIXEL_SIZE.x;
 float x=SCREEN_UV.x;
 float t=amount*smoothstep(210.,213.,f)*(1.-smoothstep(224.,231.,f));
 vec2 normal=vec2(-dir.y,dir.x);
 float radial=abs(x-.508)*2.;
 float taper=pow(max(0.,1.-radial*radial),1.45);
 float open=amount*smoothstep(210.+radial*1.6,213.+radial*1.6,f)*(1.-smoothstep(224.-radial*3.,231.-radial*3.,f));
 float bend=jag(x*16.,7.)*.013+jag(x*51.,12.)*.006+jag(x*155.,2.)*.002;
 float y=dist-bend*open*taper;
 float side=sign(y);
 float seed=side*8.+22.;
 float rip=jag(x*23.,seed)*.010+jag(x*74.,seed+1.)*.006+jag(x*235.,seed+2.)*.0026;
 float width=open*taper*(.021+ .004*cos(15.*(x-.508))+rip);
 vec2 shift=(dir*.044*t+normal*width)*side*SCREEN_PIXEL_SIZE/SCREEN_PIXEL_SIZE.x;
 vec2 uv=abs(1.-abs(1.-(SCREEN_UV-shift)));
 vec3 bg=texture(view_tex,uv).rgb;
 float d=abs(y);
 float rim=abs(d-width);
 float gate=1.-smoothstep(0.,.05,x-1.13*smoothstep(206.,211.,f)+.05);
 float n=fracture(vec2(x*115.,dist*620.))*.27+fracture(vec2(x*39.,dist*225.))*.24;
 float loss=1.-smoothstep(0.,.12,(f-231.)/14.-(1.-x)*.76-n+min(rim*48.,.27));
 float k=gate*loss*(.44+.56*sqrt(taper));
 float fleck=fracture(vec2(x*92.,y*245.));
 vec3 abyss=vec3(.002,.004,.024)+vec3(.018,.115,.26)*exp(-rim*194.)*(.6+fleck);
 if(open>.001 && d<width+.001){
  float dx=x-.512;
  vec2 q=vec2(dx,dist+.002);
  float r=length(q);
  float turn=.52*exp(-r*22.)+.022*(f-218.)*exp(-r*10.);
  q=mat2(vec2(cos(turn),sin(turn)),vec2(-sin(turn),cos(turn)))*q;
  float band=q.y-.006*sin(24.*q.x)-.002*sin(q.x*53.);
  float cloud=fracture(q*vec2(32.,105.))*.55+fracture(q*vec2(92.,260.))*.3+fracture(q*570.)*.15;
  float haze=exp(-abs(band+.007*(cloud-.5))*152.)*smoothstep(.19,.81,cloud);
  vec3 sky=mix(vec3(.13,.10,.42),vec3(.18,.43,.69),smoothstep(.25,.75,cloud))*haze;
  for(int j=0;j<2;j++){
   vec2 v=q*(j==0?97.:224.);
   vec2 cell=floor(v);
   float star=hash(cell);
   float radius=length(fract(v)-vec2(.25+.5*hash(cell+2.),.25+.5*hash(cell+5.)));
   float bright=(j==0?.72:.34)*smoothstep(.67,1.,star);
   sky+=vec3(.70,.86,1.)*bright*(exp(-radius*15.)+.24*exp(-radius*5.));
  }
  float throat=length(vec2(dx*.62,dist));
  sky+=vec3(.12,.22,.46)*exp(-abs(throat-.008)*790.)*(.5+cloud);
  abyss+=sky*smoothstep(.005,.009,throat)*smoothstep(.0,.005,rim)*open;
 }
 bg=mix(bg*(1.-.18*t),abyss,open* (1.-smoothstep(width-.0006,width+.0006,d)));
 float hot=exp(-rim*(1340.+open*490.))*(2.1+open*(fleck-.6)*2.);
 float bloom=exp(-rim*183.)*(.46+open*fleck);
 float snap=exp(-d*68.)*max(0.,1.-abs(f-231.)*.25);
 float teeth=0.;
 for(int i=0;i<8;i++){
  float start=.125+float(i)*.103;
  float u=(x-start)*19.;
  float s=mod(float(i),2.)*2.-1.;
  float drift=.018*u+ .005*jag(x*127.,start);
  float branch=abs(y*s-width-drift);
  teeth+=exp(-branch*1800.)*smoothstep(0.,.12,u)*(1.-smoothstep(.15,1.,u))*step(0.,s*y);
 }
 COLOR=vec4(bg+k*(vec3(.68,.98,1.)*hot+vec3(.07,.53,1.)*bloom+vec3(.42,.79,1.)*snap+vec3(.36,.8,1.)*teeth*open*taper),1.);
}
