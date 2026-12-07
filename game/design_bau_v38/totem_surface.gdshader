shader_type spatial;
render_mode cull_back;
uniform sampler2D albedo_tex:source_color;
uniform bool textured=true;
uniform bool clip_floor=true;
uniform float flame_emission=1.;
uniform bool stone_surface=false;
uniform bool wood_surface=false;
uniform bool has_normal=false;
uniform sampler2D normal_tex:hint_normal;
uniform mat4 wood_to_local=mat4(1.);
uniform vec4 tint:source_color=vec4(1.);
varying vec3 world_pos;
varying vec3 rock_pos;
varying vec3 stone_normal;
varying vec3 wood_pos;
varying vec3 wood_n;
void vertex(){world_pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;rock_pos=VERTEX;stone_normal=MODEL_NORMAL_MATRIX*NORMAL;wood_pos=(wood_to_local*vec4(VERTEX,1.)).xyz;wood_n=mat3(wood_to_local)*NORMAL;}
float hash3(vec3 p){p=fract(p*.1031);p+=dot(p,p.yzx+33.33);return fract((p.x+p.y)*p.z);}
float rock_noise(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(hash3(i),hash3(i+vec3(1,0,0)),f.x),mix(hash3(i+vec3(0,1,0)),hash3(i+vec3(1,1,0)),f.x),f.y),mix(mix(hash3(i+vec3(0,0,1)),hash3(i+vec3(1,0,1)),f.x),mix(hash3(i+vec3(0,1,1)),hash3(i+vec3(1)),f.x),f.y),f.z);}
void fragment(){
 if(clip_floor && world_pos.y<.018){discard;}
 vec4 tex=textured?texture(albedo_tex,UV):vec4(1.);
 ALBEDO=tex.rgb*tint.rgb;ROUGHNESS=.82;
 if(wood_surface){
  float a=atan(wood_pos.z,wood_pos.x+.00001);
  float drift=rock_noise(vec3(a*2.,wood_pos.y*1.7,0.));
  float fibre=sin(a*41.+drift*6.+wood_pos.y*.7)*.5+.5;
  float grain=rock_noise(vec3(wood_pos.x*95.,wood_pos.y*6.,wood_pos.z*95.));
  float paint=smoothstep(.43,.67,(tex.r-tex.g)/max(.08,tex.r));
  float cap=smoothstep(.65,.95,abs(normalize(wood_n).y));
  float subtle=mix(fibre,.5,cap*.9);
  vec3 timber=tex.rgb*tint.rgb*mix(.94,1.04,subtle)*mix(.95,1.03,grain);
  vec3 pigment=vec3(.24,.072,.028)*mix(.83,1.14,grain);
  ALBEDO=mix(timber,pigment,paint*.78);
  ROUGHNESS=mix(.75,.91,paint)+grain*.04;
  SPECULAR=.26;
  vec3 detail=vec3((subtle-.5)*.035,(grain-.5)*.018,1.);
  NORMAL_MAP=has_normal?mix(texture(normal_tex,UV).rgb,detail*.5+.5,.23):detail*.5+.5;
  NORMAL_MAP_DEPTH=.65;
 }
 if(stone_surface){
  float coarse=rock_noise(rock_pos*3.2);
  float grain=rock_noise(rock_pos*43.);
  float bed=sin(rock_pos.y*19.+coarse*1.8)*.5+.5;
  vec3 sandstone=tint.rgb*mix(.91,1.08,coarse)*mix(.975,1.025,grain);
  float top=smoothstep(.65,.82,rock_pos.y);
  sandstone=mix(sandstone,vec3(.91,.75,.49),top*.27);
  float facet=clamp(dot(normalize(stone_normal),normalize(vec3(-.6,1.,.4)))*.5+.5,0.,1.);
  float foot=smoothstep(.0,.24,rock_pos.y);
  ALBEDO=sandstone*mix(.73,1.12,facet)*mix(.84,1.,foot)*mix(.975,1.025,bed);ROUGHNESS=.82;SPECULAR=.22;
 }

 EMISSION=stone_surface?ALBEDO*.045:vec3(.8,.10,.005)*(.13+exp(-max(world_pos.y,0.)*8.)*.4)*flame_emission;
}
