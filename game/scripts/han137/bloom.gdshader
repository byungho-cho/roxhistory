shader_type canvas_item;
render_mode unshaded;
uniform vec3 team;
uniform vec3 light_color;
void fragment(){
 vec3 mask=texture(TEXTURE,UV).rgb;
 float r=length(UV-vec2(0.5))*3.8;
 float base=.13*(1.-smoothstep(.45,1.26,r));
 float halo=.59*pow(mask.g,.62);
 float bloom=.54*pow(mask.b,.405)*(1.-smoothstep(1.62,1.88,r));
 float alpha=1.-(1.-base)*(1.-halo)*(1.-bloom);
 float line=pow(mask.r,.81)*.87;
 vec3 tint=team+vec3(.14,.15,.18)*mask.g + vec3(.036,.042,.064)*bloom;
 float a=line+alpha*(1.-line);
 vec3 col=(tint*alpha*(1.-line)+light_color*line)/max(.0001,a);
 COLOR=vec4(col,a*COLOR.a);
}