shader_type spatial;
render_mode unshaded,depth_draw_never;
uniform vec3 base;
uniform float age;
uniform float seed;
varying vec3 rel;
void vertex(){rel=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-base;}
float h(vec3 p){return fract(sin(dot(p,vec3(19.19,81.53,31.17)))*43758.54);}
float n(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}
void fragment(){
 float u=smoothstep(0.,.24,age);
 vec3 q=rel*vec3(5.,4.,5.)+vec3(seed,-4.*age,0.);
 float noise=.63*n(q)+.37*n(q*2.21);
 float front=u*(1.44)-.22;
 float lick=front-rel.y+.38*(noise-.5);
 float rim=1.-smoothstep(.035,.23,abs(lick));
 float coating=smoothstep(-.06,.09,lick)*smoothstep(.27,.70,noise)*(.52+.48*sin(13.*rel.y-3.*age+noise*7.)*.5);
 float strength=smoothstep(0.,.052,age)*(1.-smoothstep(.29,.96,age));
 ALBEDO=mix(vec3(.90,.155,.045),vec3(1.,.80,.39),clamp(.77*rim+.45*noise*noise,0.,1.));
 ALPHA=clamp((rim*.86+coating*.84)*strength,0.,.93);
}
