shader_type canvas_item;
render_mode unshaded;
uniform float seed_v;
uniform float time_s;
uniform float power;
float h(vec2 p){return fract(sin(dot(p,vec2(44.73,291.36)))*18427.381);}
float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1)),f.x),f.y);}
void fragment(){
 vec2 q=(UV-.5)*2.;
 vec2 w=UV*3.6+vec2(seed_v,time_s*.82);
 float d=.54*n(w)+.30*n(w*2.35+.62)+.16*n(w*5.42);
 float volume=1.-length(q*vec2(.96,1.))+.62*(d-.53);
 float opacity=smoothstep(.0,.71,volume)*(.29+.62*d)*power;
 COLOR=vec4(mix(vec3(.48,.32,.19),vec3(.9,.72,.49),d*.84+.14*(1.-UV.y)),opacity);
}
