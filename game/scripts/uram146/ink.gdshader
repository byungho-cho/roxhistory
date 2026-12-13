shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D cloth:source_color,filter_linear_mipmap_anisotropic;
void fragment(){
vec3 c=texture(cloth,UV).rgb;
float shadow=1.-smoothstep(.11,.49,c.g);
c=mix(c,pow(c,vec3(.76,.79,.8)),shadow*.86);
ALBEDO=c*(.91+.14*max(dot(NORMAL,normalize(vec3(-.35,.65,.68))),0.));
}
