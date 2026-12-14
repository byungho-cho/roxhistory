shader_type canvas_item;
render_mode unshaded;
uniform float t;
#include "res://scripts/wildlife164/noise.gdshaderinc"
void fragment(){
 vec2 d=TEXTURE_PIXEL_SIZE*(1.+t*5.);
 vec4 c=texture(TEXTURE,UV);
 vec4 b=(texture(TEXTURE,UV+d)+texture(TEXTURE,UV-d)+texture(TEXTURE,UV+vec2(-d.x,d.y))+texture(TEXTURE,UV+vec2(d.x,-d.y)))*.25;
 float n=.62*noise2(UV*68.+vec2(0.,t*1.6))+.38*noise2(UV*146.);
 float r=n*.76+.24*b.a-t*1.36+.10;
 float fade=smoothstep(0.,.29,r)*(1.-smoothstep(.31,.93,t));
 vec3 col=mix(c.rgb,b.rgb/max(.001,b.a),.36*t);
 col=mix(col,vec3(1.,.78,.44),.76*(1.-smoothstep(.08,.34,r))*smoothstep(.0,.24,t));
 COLOR=vec4(col,fade*mix(c.a,b.a,.55*t));
}

uniform vec2 foot_origin;
uniform float visual_scale = 1.0;
uniform float ally_presentation_scale = 1.0;
uniform float focus_scale = 1.0;

void vertex() {
	VERTEX = foot_origin + (VERTEX - foot_origin) * (visual_scale * ally_presentation_scale * focus_scale);
}
