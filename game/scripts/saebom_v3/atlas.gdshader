shader_type spatial;
render_mode unshaded,cull_back;
uniform sampler2D color_map:source_color,filter_linear_mipmap_anisotropic;
varying vec3 surface_normal;
void vertex(){surface_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 vec3 c=texture(color_map,UV).rgb;
 float l=dot(c,vec3(.2126,.7152,.0722));c=mix(vec3(l),c,1.07);
 float skin=smoothstep(.56,.74,c.r)*smoothstep(.14,.24,c.r-c.g)*(1.-smoothstep(.28,.41,c.g-c.b));
 float leather=smoothstep(.16,.30,c.r)*(1.-smoothstep(.58,.74,c.r))*smoothstep(.10,.20,c.r-c.g);
 float ivory=smoothstep(.66,.84,min(c.r,c.g))*(1.-smoothstep(.13,.24,c.r-c.g));
 c=mix(c,c*vec3(.96,.93,.91),leather*.45);
 c=mix(c,c*vec3(1.025,1.035,1.035),skin*.4);
 c=mix(c,c*vec3(1.,1.015,1.025),ivory*.35);
 float face_light=.90+.10*smoothstep(-.4,.6,dot(normalize(surface_normal),normalize(vec3(-.4,.8,.6))));
 ALBEDO=max(c*face_light,vec3(0.0));ROUGHNESS=1.;
}
