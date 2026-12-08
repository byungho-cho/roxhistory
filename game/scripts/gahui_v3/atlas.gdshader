shader_type spatial;
render_mode unshaded,cull_back;
uniform sampler2D color_map:source_color,filter_linear_mipmap_anisotropic;
varying vec3 surface_normal;
void vertex(){surface_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 vec3 c=texture(color_map,UV).rgb;
 float l=dot(c,vec3(.2126,.7152,.0722));c=mix(vec3(l),c,1.07);
 float face_light=.88+.12*smoothstep(-.4,.6,dot(normalize(surface_normal),normalize(vec3(-.4,.8,.6))));
 ALBEDO=max(c*face_light,vec3(0.0));ROUGHNESS=1.;
}
