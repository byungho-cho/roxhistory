shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform float flow_clock=0.;
varying vec4 tint;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*.61+noise(p*2.03+7.)*.27+noise(p*4.17+19.)*.12;}
float soft_fbm(vec2 p){return fbm(p)*.4+(fbm(p+vec2(.18,0))+fbm(p-vec2(.18,0))+fbm(p+vec2(0,.18))+fbm(p-vec2(0,.18)))*.15;}
void vertex(){tint=COLOR;}
void fragment(){
 float u=UV.x,v=UV.y;
 vec2 p=vec2(u*5.2-flow_clock*1.8,v*3.1+flow_clock*.35);
 float warp=soft_fbm(p*.6+9.);
 float cloud=soft_fbm(p+vec2(warp*1.7,warp*.9));
 float cross_fade=smoothstep(.0,.16,v)*(1.-smoothstep(.63,1.,v));
 float envelope=pow(max(0.,sin(3.14159265*u)),.38);
 float core=exp(-pow((v-(.32+(warp-.5)*.25))/.23,2.));
 float patches=smoothstep(.22,.76,cloud);
 float mist=exp(-pow((v-.64)/.39,2.))*(.30+.70*patches);
 float bright=core*(.55+.45*patches);
 float alpha=tint.a*envelope*cross_fade*(bright*.95+mist*.36);
 vec3 cold=mix(vec3(.20,.60,1.05),vec3(.64,.90,1.04),patches);
 vec3 color=mix(cold,vec3(.93,.98,1.),clamp(bright*.92,0.,1.));
 COLOR=vec4(color,clamp(alpha*1.8,0.,.93));
}
