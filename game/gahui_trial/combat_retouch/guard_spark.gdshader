shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform float power;
void vertex(){
 vec3 center=(VIEW_MATRIX*MODEL_MATRIX[3]).xyz;
 POSITION=PROJECTION_MATRIX*vec4(center+vec3(VERTEX.xy,.025),1.);
}
void fragment(){
 vec2 p=UV*2.-1.;
 float d=dot(p,p);
 float halo=exp(-6.*d)*(1.-smoothstep(.62,1.,length(p)));
 float rays=exp(-80.*abs(p.x)-3.6*abs(p.y))+exp(-80.*abs(p.y)-3.6*abs(p.x));
 float core=exp(-82.*d);
 ALBEDO=mix(vec3(.16,.90,1.),vec3(1.),clamp(core+rays*.75,0.,1.));
 ALPHA=clamp(power*(halo*.41+core*.95+rays*1.5),0.,1.);
}
