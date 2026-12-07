shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float time_s;
uniform float seed_v;
uniform float power;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){
 vec2 i=floor(p), f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1)),f.x),f.y);
}
void vertex(){
 vec3 wp=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
 vec3 offset=INV_VIEW_MATRIX[0].xyz*VERTEX.x+vec3(0.,VERTEX.y,0.);
 POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(wp+offset,1.);
}
void fragment(){
 float y=1.-UV.y;
 vec2 p=vec2((UV.x-.5)*2.,y);
 float phase=time_s*2.8+seed_v;
 float broad=noise2(vec2(p.x*2.3+seed_v,y*3.2-phase));
 float curl=noise2(vec2(p.x*5.3+broad*2.8+seed_v,y*7.4-phase*1.6));
 float flow=.57*broad+.43*curl;
 float spine=p.x+y*(.36*sin(6.5*y-phase)+.85*(broad-.5));
 float shape=(1.-pow(y,.72))*(.72+.36*flow)-abs(spine);
 shape+=.32*(curl-.47)+.14*sin(15.*y-6.*spine-phase)*y;
 float envelope=smoothstep(-.14,.12,shape)*smoothstep(0.,.075,y)*(1.-smoothstep(.79,1.,y));
 float stripe=.5+.5*cos(11.*spine+6.*y+9.*flow-1.6*phase);
 float veins=smoothstep(.45,.94,stripe)*smoothstep(.13,.58,curl)*(1.-.47*y);
 vec3 col=mix(vec3(.48,.22,.145),vec3(.91,.46,.27),smoothstep(.12,.69,flow+.17*shape));
 col=mix(col,vec3(1.,.68,.44),veins);
 col=mix(col,vec3(1.,.79,.53),smoothstep(.38,.77,shape)*smoothstep(.40,.69,flow)*(.34+.66*veins));
 float halo=.20*smoothstep(-.45,.06,shape)*(1.-smoothstep(.66,1.,y))*smoothstep(0.,.06,y);
 ALBEDO=mix(vec3(.88,.16,.065),col,envelope);
 ALPHA=power*max(halo,envelope*(.76+.22*flow));
}
