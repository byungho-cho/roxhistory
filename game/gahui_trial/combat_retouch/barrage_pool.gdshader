shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float clock = 0.0;
uniform float amount = 0.0;
uniform float radius = 0.8;

void fragment(){
 vec2 p=(UV*2.0-1.0)/radius;
 float r=length(p);
 float a=atan(p.y,p.x+0.000001);
 float drift=a-clock*2.3;
 float ripple=0.017*sin(3.0*drift)+0.009*sin(5.0*a+clock*2.2);
 float rim=r-0.81-ripple;
 float body=smoothstep(0.16,0.58,r)*(1.0-smoothstep(0.79,0.96,r));
 float edging=exp(-pow(rim/0.058,2.0));
 float glint=exp(-pow(rim/0.019,2.0))*(0.40+0.60*pow(0.5+0.5*cos(2.0*drift),2.0));
 float spiral=2.0*a-9.5*r-clock*4.3+0.22*sin(a*3.0-clock*1.5);
 float curl=pow(max(0.0,cos(spiral)),13.0)*body;
 float inner=exp(-pow((r-0.54+0.025*sin(drift*2.0))/0.022,2.0))*pow(0.5+0.5*cos(drift+2.0),2.0);
 vec3 base=mix(vec3(0.012,0.27,0.40),vec3(0.07,0.67,0.87),edging);
 ALBEDO=mix(base,vec3(0.69,0.98,1.0),clamp(glint+0.80*curl+0.85*inner,0.0,1.0));
 ALPHA=amount*clamp(0.41*body+0.58*edging+0.69*glint+0.74*curl+0.60*inner,0.0,0.95);
}
