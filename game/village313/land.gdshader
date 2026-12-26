shader_type canvas_item;
render_mode unshaded;
uniform vec3 wash=vec3(1.);
uniform float coast=0.;
void fragment(){
 vec2 w=(UV-0.5)*vec2(5240.,3240.)+vec2(1200.,675.);
 vec2 t=(w-vec2(-1260.,-860.))/vec2(4870.,3040.);
 float v=mix(.236,.371,coast);
 float line=-408.;
 t.y = w.y<line ? v*pow(clamp((w.y+835.)/(line+835.),0.,1.),2.95) : v+(w.y-line)*(1.-v)/2670.;
 float d=max(max(-728.-w.x,w.x-3128.),max(-410.-w.y,w.y-1760.));
 vec4 painting=texture(TEXTURE,clamp(t,vec2(.001),vec2(.999)));
 float a=smoothstep(-265.,25.,d);
 float edges=min(min(t.x,1.-t.x)*4720.,min(w.y+850.,(1.-t.y)*1650.));
 float opacity=mix(.255,.99,a)*smoothstep(.0,128.,edges);
 COLOR=vec4(mix(wash,painting.rgb,mix(.40,1.,a)),opacity);
}
