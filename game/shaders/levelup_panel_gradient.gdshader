shader_type canvas_item;
uniform sampler2D ramp;
uniform vec2 rect_size=vec2(100.);
uniform float radius=10.;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec2 q=abs(UV*rect_size-rect_size*.5)-(rect_size*.5-vec2(radius));
 float d=length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-radius;
 vec4 c=texture(ramp,vec2(.5,UV.y));
 COLOR=vec4(c.rgb,c.a*(1.-smoothstep(-.5,.5,d)))*tint;
}
