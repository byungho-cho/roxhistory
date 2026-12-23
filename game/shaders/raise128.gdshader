shader_type canvas_item;
#include "res://shaders/earth_contact92.gdshaderinc"
uniform float level = 0.0;
uniform vec4 box;
uniform bool frame_only = false;
varying vec2 local;
varying vec4 tint;
void vertex(){
    local = (VERTEX-box.xy)/box.zw;
    tint=COLOR;
}
void fragment(){
    vec4 albedo=texture(TEXTURE, UV);
    if(!frame_only){albedo=earth_contact(albedo,UV);}
    float height=1.-local.y+.09*abs(local.x-.5)+.023*sin(15.*local.x)+.013*sin(61.*local.x);
    float front=mix(-.10,1.13,level)-height;
    float edge=1.-smoothstep(.012,.115,abs(front));
    float light=1.-smoothstep(.0,.036,abs(front));
    albedo.rgb+=vec3(.24,.135,.045)*edge+vec3(.26,.19,.095)*light;
    albedo.a*=smoothstep(-.028,.021,front);
    COLOR=albedo*tint;
}
