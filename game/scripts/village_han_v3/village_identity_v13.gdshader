shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D front_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D back_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D left_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D right_map : source_color, filter_linear_mipmap_anisotropic;
varying vec3 surface_normal;
varying vec3 bind_position;
varying float cloth_clean;
varying float cloth_rest_y;
varying float hand_tip_clean;
varying float muscle_skin;
vec2 map_uv(vec2 uv,vec4 box){return vec2((box.x+uv.x*(box.z-box.x))/1080.0,(box.y+uv.y*(box.w-box.y))/1536.0);}
void vertex(){bind_position=VERTEX;cloth_clean=CUSTOM0.r;cloth_rest_y=CUSTOM0.g;hand_tip_clean=CUSTOM0.b;muscle_skin=CUSTOM0.a;surface_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 vec4 w=COLOR/max(dot(COLOR,vec4(1.0)),0.0001);
 vec3 c=texture(front_map,map_uv(UV,vec4(91.,62.,988.,1457.))).rgb*w.r;
 c+=texture(back_map,map_uv(vec2(1.-UV.x,UV.y),vec4(81.,72.,988.,1463.))).rgb*w.g;
 c+=texture(left_map,map_uv(UV2,vec4(379.,72.,829.,1465.))).rgb*w.b;
 c+=texture(right_map,map_uv(vec2(1.-UV2.x,UV2.y),vec4(246.,73.,695.,1465.))).rgb*w.a;
 // Remove the reference hand printed over the side of the clothing; actual arm geometry is excluded.
 vec3 leather=vec3(.66,.46,.22);
 vec3 trousers=vec3(.38,.33,.43);
 vec3 clean_cloth=mix(trousers,leather,smoothstep(.69,.83,cloth_rest_y));
 clean_cloth*=.93+.12*smoothstep(.07,.45,dot(c,vec3(.2126,.7152,.0722)));
 c=mix(c,clean_cloth,cloth_clean);
 // Hand-tip mask excludes the wrist wrap and clothing.
 float tip_luma=dot(c,vec3(.2126,.7152,.0722));
 float dark_tip=1.-smoothstep(.32,.63,tip_luma);
 vec3 clean_tip=vec3(.97,.72,.53)*(.95+.05*smoothstep(.03,.40,tip_luma));
 c=mix(c,clean_tip,hand_tip_clean*dark_tip);
 // A flat skin-plane option; protect the purple wrap and pale fur.
 float wrap_guard=1.-smoothstep(0.,.045,c.b-c.r);
 float fur_guard=1.-smoothstep(.70,.86,min(c.r,min(c.g,c.b)));
 float skin_flat=muscle_skin*wrap_guard*fur_guard;
 c=mix(c,vec3(.90,.66,.47),skin_flat);
 float l=dot(c,vec3(.2126,.7152,.0722));c=mix(vec3(l),c,1.07);
 float face_light=.88+.12*smoothstep(-.4,.6,dot(normalize(surface_normal),normalize(vec3(-.4,.8,.6))));
 face_light=mix(face_light,1.,skin_flat);
 ALBEDO=max(c*face_light,vec3(0.0));ROUGHNESS=1.;
}
