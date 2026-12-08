shader_type spatial;
render_mode unshaded,cull_back;
uniform vec4 flat_color:source_color=vec4(.65,.46,.30,1.);
uniform bool wrap_seam=false;
varying vec3 world_normal;
varying vec3 bind_position;
void vertex(){world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);bind_position=VERTEX;}
void fragment(){
 float nd=dot(normalize(world_normal),normalize(vec3(-.4,.8,.6)));
 float p=.80+.14*smoothstep(-.3,.05,nd)+.06*smoothstep(.2,.45,nd);
 vec3 c=flat_color.rgb;
 if(wrap_seam){
  float face=smoothstep(.10,.18,bind_position.z)*smoothstep(.94,.99,bind_position.y)*(1.-smoothstep(1.37,1.41,bind_position.y));
  float path=-.12+(1.40-bind_position.y)*.60;
  float line=1.-smoothstep(.004,.009,abs(bind_position.x-path));
  c=mix(c,c*.65,line*face*.65);
  float fold=sin(bind_position.x*20.+bind_position.y*3.)*.018;
  c*=1.+fold;
 }
 ALBEDO=c*p;ROUGHNESS=1.;
}