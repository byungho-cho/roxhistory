shader_type canvas_item;
render_mode unshaded;
uniform float sec;
uniform bool victory;
vec2 atlas_uv(vec2 uv,float idx){
 vec2 tile=vec2(mod(idx,8.),floor(idx/8.));
 vec2 border=.55/vec2(176.,185.);
 return (tile+clamp(uv,border,1.-border))/vec2(8.,7.);
}
vec4 premultiply(vec4 c){
 return vec4(c.rgb*c.a,c.a);
}
void fragment(){
 float time=clamp(sec*10.,0.,53.);
 vec4 a=texture(TEXTURE,atlas_uv(UV,floor(time)));
 vec4 b=texture(TEXTURE,atlas_uv(UV,min(floor(time)+1.,53.)));
 vec4 m=mix(premultiply(a),premultiply(b),fract(time));
 vec3 ink=mix(m.rgb/max(m.a,.001),vec3(.15,.228,.308),.29);
 float edge=smoothstep(0.,.108,min(UV.x,1.-UV.x))*smoothstep(0.,.076,1.-UV.y);
 float lower=1.-.23*smoothstep(2.33,3.12,sec)*smoothstep(.32,.88,UV.y);
 COLOR=vec4(ink,m.a*edge*lower*.83);
}
