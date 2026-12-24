shader_type canvas_item;
render_mode unshaded;
uniform vec4 base: source_color;
uniform vec4 accent: source_color;
uniform sampler2D person : source_color, filter_linear_mipmap;
uniform vec2 head;
uniform float tall;
uniform vec2 card_anchor=vec2(249.,89.);
uniform float face_span=.208;
uniform bool small=false;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec2 box=vec2(380.,274.);
 vec2 pt=UV*box;
 vec2 q=(pt-card_anchor)/tall;
 if(small)q=(UV-vec2(.5,face_span<.20?.46:.50))*face_span;
 q.x*=float(textureSize(person,0).y)/float(textureSize(person,0).x);
 q+=head;
 vec4 fg=texture(person,clamp(q,vec2(.0001),vec2(.9999)));
 if(max(abs(q.x-.5),abs(q.y-.5))>.5)fg.a=0.;
 vec3 c;
 float a;
 if(small){
  c=mix(base.rgb,accent.rgb*.65,.8);
  c=mix(c,fg.rgb,fg.a);
  a=1.-smoothstep(.474,.5,length(UV-.5));
 }else{
  vec3 art=texture(TEXTURE,vec2(UV.x,.055+.47*UV.y)).rgb;
  float l=dot(art,vec3(.29,.6,.11));
  c=mix(base.rgb,mix(art,l*accent.rgb,.56),.82*smoothstep(0.,.5,UV.x)+.12);
  float r=length(pt-vec2(246.,94.));
  c+=accent.rgb*(.29*exp(-r*.009)+.36*(1.-smoothstep(.2,1.35,abs(r-80.))));
  c=mix(c,fg.rgb,fg.a*smoothstep(78.,168.,pt.x));
  c=mix(c,base.rgb,.84*(1.-smoothstep(102.,214.,pt.x))*smoothstep(65.,212.,pt.y));
  if(face_span<.20)c=mix(c,base.rgb,.60*(1.-smoothstep(130.,215.,pt.x))*smoothstep(146.,199.,pt.y));
  c=mix(c,base.rgb,smoothstep(201.,274.,pt.y));
  a=1.-smoothstep(14.,16.,length(max(vec2(abs(pt.x-190.)-174.,16.-pt.y),vec2(0.))));
 }
 COLOR=vec4(c,a)*tint;
}
