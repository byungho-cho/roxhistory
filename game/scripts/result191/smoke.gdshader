shader_type canvas_item;
render_mode unshaded;
uniform float sec;
uniform bool victory;
vec4 tap(sampler2D tex,vec2 uv,float idx){
 vec2 tile=vec2(mod(idx,8.),floor(idx/8.));
 vec2 border=.55/vec2(176.,185.);
 vec4 c=texture(tex,(tile+clamp(uv,border,1.-border))/vec2(8.,7.));
 return vec4(c.rgb*c.a,c.a);
}
void fragment(){
 float time=clamp(sec*10.,0.,53.);
 vec4 m=mix(tap(TEXTURE,UV,floor(time)),tap(TEXTURE,UV,min(floor(time)+1.,53.)),fract(time));
 vec3 ink=mix(m.rgb/max(m.a,.001),vec3(.15,.228,.308),.29);
 float edge=smoothstep(0.,.108,min(UV.x,1.-UV.x))*smoothstep(0.,.076,1.-UV.y);
 float lower=1.-.23*smoothstep(2.33,3.12,sec)*smoothstep(.32,.88,UV.y);
 COLOR=vec4(ink,m.a*edge*lower*.83);
}
