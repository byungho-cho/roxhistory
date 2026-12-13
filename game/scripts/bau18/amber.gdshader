shader_type canvas_item;
uniform float sec;
uniform float idx;
float hash(vec2 p){return fract(sin(dot(p,vec2(32.71,14.46)))*3177.6);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
void fragment(){
 vec2 p=vec2(UV.x*2.-1.,1.-UV.y);
 float t=sec;
 vec2 q=p*vec2(6.,4.)+vec2(23.*idx,-t*6.);
 float f=.54*n(q)+.3*n(q*2.7)+.16*n(q*6.1);
 float y=p.y-.105;
 float x=p.x+.18*(f-.5)+sin(y*9.-t*11.)*.28*y;
 float life=smoothstep(-.08,.1,t)*(1.-smoothstep(.24,.85,t));
 float h=y/(.15+.85*life);
 float wall=abs(abs(x)-(.21+.44*h))+.16*h;
 float fire=(.53*f+.19-wall-.25*h)*smoothstep(-.09,.055,y)*(1.-smoothstep(.57,.93,h));
 float heat=smoothstep(.04,.54,fire);
 vec3 rgb=mix(vec3(.87,.033,.004),vec3(1.,.38,.009),smoothstep(.07,.33,fire));
 rgb=mix(rgb,vec3(1.,.97,.52),smoothstep(.24,.49,fire));
 float center=smoothstep(.03,.19,abs(x))+.7*(1.-smoothstep(.0,.29,y));
 rgb=mix(rgb,vec3(dot(rgb,vec3(.3,.58,.12))),.18)*.95; COLOR=vec4(rgb,clamp(center,0.,1.)*smoothstep(.015,.2,fire)*life*.79);
}
