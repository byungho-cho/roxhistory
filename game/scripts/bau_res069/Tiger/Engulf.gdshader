shader_type canvas_item;
render_mode unshaded;
varying vec2 loc;
uniform float sec;
float hash(vec2 p){return fract(sin(dot(p,vec2(27.619,57.413)))*4375.54);}
float noise(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void vertex(){loc=VERTEX;}
void fragment(){
 float rise=smoothstep(.0,.115,sec);
 float t=sec/.48;
 float y=-loc.y;
 vec2 uv=vec2(loc.x*.047,(y-sec*170.)*.060);
 float n=noise(uv+noise(uv*.5))+noise(uv*2.+vec2(sec*4.,0.))*.40;
 float center=4.*sin(y*.078-sec*12.)+2.*sin(.12*y+2.3);
 float x=(loc.x-center)/43.;
 float envelope=1.-smoothstep(.30,1.06,abs(x));
 float top=rise*(21.+envelope*29.+(n-.40)*32.)+sec*42.;
 float base=smoothstep(-2.+t*35.,7.+t*42.,y);
 float edge=1.-smoothstep(top-12.,top+3.,y);
 float filament=exp(-5.0*abs(n-.70));
 float live=rise*(1.-smoothstep(.16,.475,sec));
 float density=clamp((.21+.81*filament)*base*edge*envelope*live,0.,.88);
 vec3 color=mix(vec3(.89,.12,.032),vec3(1.,.79,.30),filament*.84);
 COLOR=vec4(color,density);
}
