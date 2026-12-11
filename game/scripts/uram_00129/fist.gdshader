shader_type canvas_item;
render_mode unshaded, blend_add;
uniform float age=0.;
uniform float seed=0.;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
void fragment(){
 vec2 p=UV;float x=p.x;float y=p.y-.5;
 float arc=sin(x*3.14159)*.10;
 float line=exp(-pow((y-arc)/.025,2.))*smoothstep(0.,.08,x)*(1.-smoothstep(.86,1.,x));
 float first=(1.-smoothstep(.10,.26,age))*smoothstep(-.01,.025,age);
 float a=age-.105;
 float n=noise(vec2(x*11.-a*4.,p.y*6.+seed));
 float width=(.075+.19*pow(max(0.,sin(x*3.14159)),.6))*(.65+.6*n);
 float body=exp(-pow((y-arc-a*.025)/max(.02,width),2.)*2.5);
 float mist=exp(-pow((y-arc)/max(.03,width*1.65),2.)*1.3)*(.45+.55*noise(vec2(x*20.-a*5.,p.y*12.)));
 float tail=smoothstep(0.,.12,x)*(1.-smoothstep(.83,1.,x));
 float life=smoothstep(0.,.06,a)*(1.-smoothstep(.14,.55,a));
 float tip=exp(-pow((x-.84)/.12,2.)-pow(y/.22,2.))*life;
 vec3 c=vec3(1.,.78,.31)*line*first*.92;
 c+=(vec3(1.,.26,.035)*body*.85+vec3(1.,.41,.055)*mist*.50)*tail*life;
 c+=vec3(1.,.74,.27)*tip*.55;
 COLOR=vec4(c,clamp(line*first*.9+(body*.6+mist*.4)*tail*life+tip*.3,0.,1.));
}
