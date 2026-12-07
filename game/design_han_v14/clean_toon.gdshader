shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic;
uniform bool use_map = true;
uniform vec4 base_color : source_color = vec4(1.0);
uniform bool hero_palette=false;
uniform float mesh_bottom=0.0;
uniform float mesh_height=1.0;
varying float body_height;
varying vec3 world_normal;
vec3 painted_color(vec2 uv) {
 vec2 step_uv=2.5/vec2(textureSize(color_map,0));
 vec3 center=texture(color_map,uv,1.8).rgb;
 vec3 blur=texture(color_map,uv+step_uv,1.8).rgb;
 blur+=texture(color_map,uv-step_uv,1.8).rgb;
 blur+=texture(color_map,uv+vec2(step_uv.x,-step_uv.y),1.8).rgb;
 blur+=texture(color_map,uv+vec2(-step_uv.x,step_uv.y),1.8).rgb;
 return mix(center,blur*.25,.7);
}
void vertex() { world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);body_height=(VERTEX.y-mesh_bottom)/max(mesh_height,.001); }
void fragment() {
 vec3 paint=(use_map?painted_color(UV):vec3(1.0))*base_color.rgb;
 float grey=dot(paint,vec3(.2126,.7152,.0722));
 paint=max(mix(vec3(grey),paint,1.25),vec3(0.0));
 if(hero_palette){
  vec3 raw=painted_color(UV)*base_color.rgb;
  float arms=clamp(COLOR.r,0.,1.);
  float head=clamp(COLOR.g,0.,1.);
  float brightness=max(max(raw.r,raw.g),raw.b);
  float ratio_b=raw.b/max(raw.r,.001);
  float ratio_g=raw.g/max(raw.r,.001);
  float fur=clamp(COLOR.a,0.,1.);
  float bare=clamp(COLOR.b,0.,1.);
  vec3 leather=vec3(.28,.115,.047);
  vec3 flesh=vec3(.80,.43,.29);
  vec3 hair_color=vec3(.025,.015,.011);
  vec3 fur_color=vec3(.73,.61,.43);
  float detail=clamp(dot(raw,vec3(.2126,.7152,.0722))/.28,.88,1.10);
  float skin=arms*(1.-fur);
  vec3 material_color=mix(leather,flesh,smoothstep(.22,.75,skin));
  paint=mix(raw,material_color*detail,.88);
  vec3 face_source=texture(color_map,UV,.15).rgb*base_color.rgb;
  vec3 head_paint=mix(face_source,hair_color,.67*(1.-smoothstep(.10,.54,bare)));
  head_paint=mix(head_paint,flesh,smoothstep(.10,.54,bare)*.22);
  float hair_only=1.-smoothstep(.10,.54,bare);
  head_paint=mix(head_paint,head_paint*vec3(.40,.48,.55),hair_only*.72);
  paint=mix(paint,head_paint,smoothstep(.22,.72,head));
  paint=mix(paint,mix(raw,fur_color*detail,.62),fur);
 }
 // Compress texture grain into broad pigment values before adding cel shadows.
 float value=max(max(paint.r,paint.g),paint.b);
 float pigment=.05+.10*smoothstep(.035,.075,value)+.18*smoothstep(.11,.18,value)+.23*smoothstep(.25,.38,value)+.30*smoothstep(.48,.66,value);
 if(!hero_palette)paint*=mix(1.0,pigment/max(value,.001),.70);
 float facing=dot(normalize(world_normal),normalize(vec3(-.45,.82,.48)));
 float shade=.78+.22*smoothstep(.08,.17,facing);
 if(hero_palette){
  float sleeve=1.-smoothstep(.012,.04,abs(COLOR.g-.125));
  shade=mix(shade,.82+.18*smoothstep(-.35,.65,facing),sleeve);
 }
 if(hero_palette)shade=mix(shade,.72+.28*clamp(facing*.5+.5,0.,1.),smoothstep(.22,.72,COLOR.g));
 vec3 shadow_tint=mix(vec3(.83,.81,.94),vec3(1.0),smoothstep(.08,.17,facing));
 ALBEDO=clamp(paint*shade*shadow_tint*1.08,vec3(0.0),vec3(.97));
}
