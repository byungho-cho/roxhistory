shader_type canvas_item;
render_mode unshaded;
uniform float age;
uniform vec2 extent;
float h(vec2 v){return fract(sin(dot(v,vec2(11.87,23.77)))*44251.37);}
void fragment(){
 vec4 mask=texture(TEXTURE,UV);
 vec2 p=(SCREEN_UV-.5)*extent+vec2(0.,61.);
 float grad=clamp((p.y+67.)/112.,0.,1.);
 vec3 gold=mix(vec3(1.0,.984,.804),vec3(1.,.796,.398),smoothstep(.0,.59,grad));
 gold=mix(gold,vec3(.88,.482,.143),smoothstep(.60,.93,grad));
 gold+=vec3(.23,.28,.27)*exp(-pow(abs(grad-.95)*14.,2.));
 gold+=vec3(.27,.43,.50)*exp(-pow(abs(p.x+.43*p.y+254.-(age-6.26)*460.)*.034,2.));
 gold+=.16*exp(-pow(abs(grad-.52)*30.,2.));
 float impact=age-(5.6+.3*clamp(floor((p.x+64.)/128.)+1.,0.,2.));
 gold+=vec3(.1,.31,.58)*exp(-pow(abs(impact)*7.,2.));
 gold+=.101*(h(floor(p*1.5))-.5);
 COLOR=vec4(gold,mask.a*COLOR.a);
}
