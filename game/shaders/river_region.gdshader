shader_type canvas_item;
uniform sampler2D art: source_color,filter_linear;
uniform bool open=false;
void fragment(){
 vec2 p=UV;
 float n=sin(p.y*31.+sin(p.x*27.))*.021+sin(p.x*54.+sin(p.y*33.))*.014;
 float d=length((p-vec2(.44,.5))*vec2(1.1,.94));
 if(open){d=min(d,length((p-vec2(.72,.5))*vec2(1.,1.4))+.1);}
 float fog=smoothstep(.25,.45,d+n);
 vec3 c=texture(art,UV).rgb;
 COLOR=vec4(mix(c,vec3(.24,.34,.34)+c*.28,fog*.94),1.);
}
