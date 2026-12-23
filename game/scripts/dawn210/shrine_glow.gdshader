shader_type canvas_item;
#include "res://shaders/earth_contact92.gdshaderinc"
varying vec4 tint92;
void vertex() { tint92=COLOR; }

void fragment(){
 COLOR=earth_contact(texture(TEXTURE,UV),UV)*tint92;
 vec3 ink = COLOR.rgb;
 float gold = smoothstep(0.09,0.35,ink.r-ink.b)*smoothstep(0.26,0.62,ink.g);
 float pulse = 0.5+0.5*sin(TIME*1.66);
 float emblem = 1.0-smoothstep(0.14,0.32,length((UV-vec2(0.45,0.43))*vec2(1.,1.4)));
 float fire = 1.0-smoothstep(0.0,0.13,length(UV-vec2(0.49,0.77)));
 COLOR.rgb += vec3(1.,0.78,0.32)*(gold*(emblem+fire)*(.12+.32*pulse)+.075*fire*pulse);
}
