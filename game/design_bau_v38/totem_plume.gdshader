shader_type canvas_item;render_mode unshaded;varying vec2 loc;
uniform float sec;uniform float span;uniform float thickness;uniform float opacity;
void vertex(){loc=VERTEX;}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);}
void fragment(){
 float y=clamp(loc.y/max(span,1.),0.,1.);
 float drift=(n(vec2(y*5.8,sec*6.))-.5)*thickness*1.05+sin(y*10.-sec*15.)*thickness*.12;
 float x=abs(loc.x-drift)/max(thickness*(.25+.65*sin(y*3.14159)),1.);
 float f=n(vec2(loc.x*.13,y*12.-sec*20.));
 float g=n(vec2(loc.x*.25,y*27.-sec*32.));
 float body=exp(-x*x*3.)*smoothstep(.18,.78,f*.7+g*.3);
 float edge=exp(-x*x*.7)*f*.22;
 float ends=smoothstep(0.,.08,y)*(1.-smoothstep(.77,1.,y));
 vec3 c=mix(vec3(.83,.07,.003),vec3(1.,.48,.035),f);
 c=mix(c,vec3(1.,.90,.38),pow(g,4.)*.7);
 COLOR=vec4(c,(body*.85+edge)*ends*opacity);
}
