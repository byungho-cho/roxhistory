shader_type canvas_item;
render_mode unshaded;
uniform vec4 tone:source_color;
uniform float age;
void fragment(){
 vec2 p=UV*2.-1.;
 float r=length(p);
 float h=exp(-r*4.1);
 float spike=exp(-abs(p.y)*48.)*exp(-abs(p.x)*3.1)+exp(-abs(p.x)*59.)*exp(-abs(p.y)*4.);
 float core=exp(-r*r*69.);
 float a=(1.-age)*(core+spike+h*.85)*(1.-smoothstep(.65,1.,r));
 COLOR=vec4(mix(tone.rgb,vec3(1.),min(1.,core+spike)),min(1.,a));
}
