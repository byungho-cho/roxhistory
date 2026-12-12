shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform float age=0.;
uniform float seed=0.;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
float gauss(float x){return exp(-x*x);}
void fragment(){
 float heavy=step(1.,seed);
 float t=age;
 float front=.18+.67*smoothstep(-.018,.073,t);
 float v=UV.y-.5;
 float x=UV.x;
 float n=noise(vec2(15.*x-t*12.,16.*v+seed));
 float grain=noise(vec2(53.*x,37.*v+seed));
 float y=v/(.82+.18*heavy)+.014*(grain-.5);
 float u=x-front;
 float r=length(vec2(u*1.88,y))+.033*(n-.5);
 float life=(1.-smoothstep(.105,.31+heavy*.05,t))*smoothstep(-.01,.024,t);
 float p=clamp((t-.043)*6.,0.,1.);
 float core=gauss(r/(.105+.025*heavy))*(1.-smoothstep(.09,.19,t));
 float edge=gauss((r-.085-p*.29)/.028)*smoothstep(-.09,.04,u)*smoothstep(.03,.08,t);
 float wake=u+y*y*.97;
 float wave=gauss((wake+.055)/.064)*gauss(y/.228);
 float body=gauss((wake+.14)/.164)*gauss(y/.24)*(.54+.59*n);
 float tail=gauss((wake+.24)/.249)*gauss(y/.162)*(.23+.68*n);
 float dissolve=smoothstep(.01,.24,grain*.27+x-.93*smoothstep(.10,.32,t));
 float bloom=gauss(r/.34);
 float mass=body*.83+tail*.68+wave*.65;
 vec3 orange=mix(vec3(.88,.19,.019),vec3(1.,.47,.063),min(1.,mass));
 vec3 color=mix(orange,vec3(1.,.916,.62),clamp(core*1.4+wave*.58+edge*.82,0.,1.));
 float mask=mass*dissolve+core+edge*.7+bloom*.29;
 COLOR=vec4(color+vec3(.33,.07,.01)*bloom,life*clamp(mask*(.86+.25*heavy),0.,.99)*smoothstep(0.,.07,x)*(1.-smoothstep(.94,1.,x)));
}
