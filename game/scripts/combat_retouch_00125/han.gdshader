shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D front_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D back_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D left_map : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D right_map : source_color, filter_linear_mipmap_anisotropic;
varying vec3 surface_normal;
uniform float mesh_bottom=0.;
uniform float mesh_height=1.9;
varying float rest_y;
vec2 map_uv(vec2 uv,vec4 box){return vec2((box.x+uv.x*(box.z-box.x))/1080.0,(box.y+uv.y*(box.w-box.y))/1536.0);}
void vertex(){surface_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);rest_y=CUSTOM0.r;}
vec3 flat_color(vec3 c){
 c=max(c,vec3(0.0));
 float hi=max(c.r,max(c.g,c.b));float lo=min(c.r,min(c.g,c.b));float sat=(hi-lo)/max(hi,.001);
 float lum=dot(c,vec3(.2126,.7152,.0722));
 // Each painted material keeps one clear base color. Source tonal detail contributes only 12%.
 float purple=smoothstep(.008,.055,c.b-c.g)*(1.-smoothstep(.08,.20,c.r-c.b));
 float fur=smoothstep(.38,.57,lo)*(1.-smoothstep(.22,.38,sat))*smoothstep(.61,.70,rest_y);
 float warm=smoothstep(.035,.09,c.r-c.g)*smoothstep(.015,.065,c.g-c.b);
 float skin=warm*smoothstep(.47,.66,c.r)*(1.-smoothstep(.53,.72,sat));
 float leather=warm*(1.-skin);
 float hair=smoothstep(.82,.89,rest_y)*(1.-skin)*(1.-fur);
 float rope=smoothstep(.52,.67,c.g)*(1.-smoothstep(.36,.53,sat))*(1.-fur)*smoothstep(.10,.20,c.r-c.b);
 vec3 target=c;
 target=mix(target,vec3(.36,.31,.40),purple*.91);
 target=mix(target,vec3(.58,.36,.17),leather*.90);
 target=mix(target,vec3(.29,.15,.085),hair*.90);
 target=mix(target,vec3(.97,.71,.50),skin*.91);
 target=mix(target,vec3(.83,.70,.49),rope*.85);
 target=mix(target,vec3(.96,.91,.81),fur*.94);
 target=mix(target,vec3(.35,.29,.39),purple*.98);
 target=mix(target,vec3(.29,.15,.085),hair*.94);
 target=mix(target,vec3(.53,.34,.21),(1.-smoothstep(.055,.10,rest_y))*.82);
 // Keep only the darkest structural ink; suppress intermediate muscle, fur and fold shading.
 float ink=1.-smoothstep(.08,.20,hi);
 target=mix(target,vec3(.13,.085,.065),ink*.62);
 return clamp(target,vec3(0.),vec3(1.));
}
void fragment(){
 vec4 w=COLOR/max(dot(COLOR,vec4(1.0)),0.0001);
 vec3 c=texture(front_map,map_uv(UV,vec4(91.,62.,988.,1457.))).rgb*w.r;
 c+=texture(back_map,map_uv(vec2(1.-UV.x,UV.y),vec4(81.,72.,988.,1463.))).rgb*w.g;
 c+=texture(left_map,map_uv(UV2,vec4(379.,72.,829.,1465.))).rgb*w.b;
 c+=texture(right_map,map_uv(vec2(1.-UV2.x,UV2.y),vec4(246.,73.,695.,1465.))).rgb*w.a;
 // Broad, low-contrast two-tone form only. Lighting does not restore baked noise.
 float n=dot(normalize(surface_normal),normalize(vec3(-.4,.8,.6)));
 float form=mix(.965,1.,smoothstep(-.12,.12,n));
 ALBEDO=flat_color(c)*form;ROUGHNESS=1.;
}




