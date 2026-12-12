shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform float t;
void fragment(){
 vec3 m=texture(TEXTURE,UV).rgb;
 float d=length((UV-.5)*vec2(720.,1000.));
 float a=t-d/1190.;
 float fade=(1.-smoothstep(.56,1.00,t+d*.00051))*smoothstep(-.016,.028,a);
 float ridge=exp(-pow((a-.028)/.048,2.));
 float plume=exp(-pow((a-.105)/.158,2.));
 float glint=clamp(ridge*(m.r*.68+m.b*.32)+.23*plume*m.g,0.,1.);
 float chip=m.b*(1.-m.r*.76);
 vec3 soil=mix(vec3(.245,.117,.048),vec3(.116,.048,.017),m.r);
 soil=mix(soil,vec3(.88,.54,.25),chip*.94);
 soil=mix(soil,vec3(1.,.29,.018),min(1.,glint*1.20));
 soil+=vec3(.63,.22,.016)*pow(glint,2.);
 COLOR=vec4(soil,fade*clamp(m.r*.48+m.g*.28+chip*.55+glint*.38,0.,.94));
}
