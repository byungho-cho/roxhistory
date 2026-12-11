shader_type canvas_item;
render_mode unshaded;
uniform float age=0.;
uniform float seed=0.;
float n(vec2 p){return fract(sin(dot(floor(p),vec2(12.9898,78.233))+seed)*43758.5453);}
void fragment(){
 vec2 p=UV;float a=age-.20;
 float irregular=sin(p.x*22.+seed)*.05+sin(p.x*43.+seed)*.022;
 float y=(p.y-.5-irregular);
 float edge=exp(-y*y/(.018+a*.025));
 float tail=smoothstep(.01,.16,p.x)*(1.-smoothstep(.75,1.,p.x));
 float dust=edge*tail*(.55+.45*n(p*vec2(100,16)));
 float life=smoothstep(0.,.10,a)*(1.-smoothstep(.40,1.2,a));
 vec3 color=mix(vec3(.21,.12,.055),vec3(.78,.56,.30),smoothstep(.12,.4,abs(y)));
 COLOR=vec4(color,dust*life*.25);
}
