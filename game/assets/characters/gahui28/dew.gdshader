shader_type canvas_item;
uniform float erosion;
float h(vec2 p){return fract(sin(dot(mod(p,vec2(173.)),vec2(31.131,73.71)))*1483.71);}
float n(vec2 p){
 vec2 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+1.),f.x),f.y);
}
vec4 dissolve(vec4 c,vec2 p,float edge){
 float v=.51*n(p/18.)+.32*n(p/6.)+.17*n(p/2.)-.24*edge;
 float d=v-mix(-.36,1.1,erosion);
 c.rgb=mix(c.rgb,vec3(.73,1.,.98),.78*(1.-smoothstep(.0,.075,abs(d))));
 c.a*=smoothstep(-.045,.055,d);
 return c;
}
varying vec2 pos;
void vertex(){pos=VERTEX;}
void fragment(){COLOR=dissolve(COLOR,pos,0.);}
