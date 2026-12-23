shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
void fragment(){
 vec4 tip=texture(TEXTURE,UV,-.67);
 tip.rgb*=vec3(1.02,1.055,1.);
 COLOR=tip*smoothstep(.016,.16,tip.a);
}
