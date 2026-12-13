shader_type canvas_item;
uniform float t;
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
void fragment(){
 vec2 p=UV*2.-1.;
 float a=atan(p.y,p.x);
 float r=length(p);
 float w=sin(a*6.+t*2.)*.008+sin(a*17.-t*3.)*.004;
 float surge=smoothstep(1.54,2.49,t);
 float radius=.13+.26*smoothstep(0.,1.4,t)+.49*surge;
 float v=r+w;
 float show=smoothstep(.04,.59,t)*(1.-smoothstep(4.65,8.45,t));
 float caustic=sin(p.x*28.+sin(p.y*20.+t*2.)*2.+t)+cos(25.*p.y+sin(p.x*16.-t*2.)*3.);
 float line=pow(max(0.,1.-abs(caustic)*.8),5.);
 float light=pow(.5+.5*cos(45.*v-t*8.+caustic*.6),7.);
 float rim=exp(-130.*abs(v-radius))+.5*exp(-80.*abs(v-radius+.048));
 float disk=1.-smoothstep(.38,1.,v/radius);
 float wake=exp(-55.*abs(v-.95*smoothstep(1.7,2.94,t)))*smoothstep(1.72,1.95,t)*(1.-smoothstep(2.41,3.,t));
 vec3 hue=mix(vec3(.015,.23,.49),vec3(.01,.92,.83),.41+light*.42+line*.49);
 vec3 c=mix(hue,vec3(.77,1.,.99),min(1.,rim+wake+line*.23));
 COLOR=dissolve(vec4(c,show*min(.87,disk*(.58+.3*line)+.9*rim+wake)),UV*vec2(572.,210.),r);
}
