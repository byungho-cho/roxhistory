shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D front_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D back_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D left_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D right_map : source_color, filter_linear_mipmap_anisotropic;
varying vec3 surface_normal;
vec2 map_uv(vec2 uv,vec4 box){return vec2((box.x+uv.x*(box.z-box.x))/1080.0,(box.y+uv.y*(box.w-box.y))/1536.0);}
void vertex(){surface_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 vec4 w=COLOR/max(dot(COLOR,vec4(1.0)),0.0001);
 vec3 c=texture(front_map,map_uv(UV,vec4(91.,62.,988.,1457.))).rgb*w.r;
 c+=texture(back_map,map_uv(vec2(1.-UV.x,UV.y),vec4(81.,72.,988.,1463.))).rgb*w.g;
 c+=texture(left_map,map_uv(UV2,vec4(379.,72.,829.,1465.))).rgb*w.b;
 c+=texture(right_map,map_uv(vec2(1.-UV2.x,UV2.y),vec4(246.,73.,695.,1465.))).rgb*w.a;
 float l=dot(c,vec3(.2126,.7152,.0722));c=mix(vec3(l),c,1.07);
 float face_light=.88+.12*smoothstep(-.4,.6,dot(normalize(surface_normal),normalize(vec3(-.4,.8,.6))));
 ALBEDO=max(c*face_light,vec3(0.0));ROUGHNESS=1.;
}
