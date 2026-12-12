shader_type canvas_item;
render_mode unshaded,blend_premul_alpha;
uniform float frame;
uniform bool frost;
float hash(vec2 p){
 vec3 q=fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
 q+=dot(q,q.yzx+33.33);
 return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
 vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}

void fragment(){
 vec2 p=UV*2.-1.;
 float d=length(p);
 vec2 a=p*6.+vec2(frame*.006,-frame*.007);
 float n=noise(a)*.48+noise(a*2.5)*.32+noise(a*5.8)*.2;
 float field=smoothstep(112.,166.,frame)*(1.-smoothstep(244.,302.,frame));
 float r=.67+sin(atan(p.y,p.x)*7.-frame*.048)*.023;
 float m=exp(-pow(abs((d-r)*5.6+(n-.5)*2.),2.))*smoothstep(.16,.86,n);
 float wave=exp(-pow(abs((d-.13-.8*smoothstep(229.,252.,frame))*17.),2.))*smoothstep(229.,235.,frame)*(1.-smoothstep(239.,259.,frame));
 float intensity=(.4*m+.28*(1.-smoothstep(.18,.94,d))*n+.75*wave)*field;
 COLOR=vec4(vec3(.31,.87,1.)*intensity,intensity*.65);
}
