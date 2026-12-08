shader_type spatial;
render_mode unshaded,cull_back;
uniform sampler2D color_map:source_color,filter_linear_mipmap_anisotropic;
uniform vec4 base_color:source_color=vec4(1.0);
uniform bool use_map=false;
uniform sampler2D normal_map:filter_linear_mipmap_anisotropic;
uniform bool use_normal=false;
varying vec3 world_tangent;
varying vec3 world_binormal;
varying float bind_height;
varying vec3 world_normal;
void vertex(){world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);world_tangent=normalize(MODEL_NORMAL_MATRIX*TANGENT);world_binormal=normalize(MODEL_NORMAL_MATRIX*BINORMAL);bind_height=VERTEX.y;}
void fragment(){
 vec3 tex=vec3(1.0);
 if(use_map){
  vec2 px=1.7/vec2(textureSize(color_map,0));
  tex=texture(color_map,UV).rgb*.72;
  tex+=(texture(color_map,UV+vec2(px.x,0.)).rgb+texture(color_map,UV-vec2(px.x,0.)).rgb+texture(color_map,UV+vec2(0.,px.y)).rgb+texture(color_map,UV-vec2(0.,px.y)).rgb)*.07;
 }
 vec3 raw=base_color.rgb*tex;
 vec3 c=OUTPUT_IS_SRGB?raw:pow(max(raw,vec3(0.0)),vec3(1.0/2.2));
 float l=dot(c,vec3(.2126,.7152,.0722));
 float skin=smoothstep(.48,.68,c.r)*smoothstep(.10,.19,c.r-c.g)*smoothstep(.43,.57,c.g/max(c.r,.001))*(1.-smoothstep(.86,.96,c.g));
 vec3 warm_skin=vec3(.94,.66,.44)*clamp(.88+.20*l/.62,.88,1.10);
 c=mix(c,warm_skin,skin*.38);
 // Keep Bau's original burgundy, ochre, hair and markings; simplify brightness only.
 float lum=dot(c,vec3(.2126,.7152,.0722));
 float broad=floor(lum*13.+.5)/13.;
 c=mix(c,c*clamp(broad/max(lum,.001),.88,1.08),smoothstep(.14,.30,lum)*.25);
 vec3 n=normalize(world_normal);float nd=dot(n,normalize(vec3(-.4,.8,.6)));
 float plane=.75+.17*smoothstep(-.28,.04,nd)+.08*smoothstep(.25,.43,nd);
 float face_detail=1.0;
 if(use_normal){
  vec3 tn=texture(normal_map,UV).rgb*2.0-1.0;
  vec3 mapped=normalize(world_tangent*tn.x+world_binormal*tn.y+world_normal*tn.z);
  vec3 light_dir=normalize(vec3(-.4,.8,.6));
  float face_mask=smoothstep(.43,.58,bind_height)*(1.0-smoothstep(.87,.96,bind_height))*skin;
  face_detail=mix(1.0,clamp(1.0+.50*(dot(mapped,light_dir)-dot(n,light_dir)),.76,1.12),face_mask);
 }
 c=clamp(c*plane*face_detail,vec3(0.0),vec3(1.0));
 ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));ROUGHNESS=1.;
}