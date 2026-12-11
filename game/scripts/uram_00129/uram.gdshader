shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D color_map : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 base_color : source_color = vec4(1.0);
uniform bool use_map = false;
uniform float grading = 1.0;
uniform bool body_mask = false;
varying float bind_height;
varying vec3 world_normal;
void vertex(){world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);bind_height=COLOR.r;}
void fragment(){
 vec3 tex=vec3(1.0);
 if(use_map){
  vec2 px=2.0/vec2(textureSize(color_map,0));
  tex=texture(color_map,UV).rgb*.40;
  tex+=(texture(color_map,UV+vec2(px.x,0.)).rgb+texture(color_map,UV-vec2(px.x,0.)).rgb+texture(color_map,UV+vec2(0.,px.y)).rgb+texture(color_map,UV-vec2(0.,px.y)).rgb)*.15;
 }
 vec3 raw=base_color.rgb*tex;
 vec3 c=OUTPUT_IS_SRGB?raw:pow(max(raw,vec3(0.0)),vec3(1.0/2.2));
 float l=dot(c,vec3(.2126,.7152,.0722));
 float skin=smoothstep(.46,.65,c.r)*smoothstep(.10,.19,c.r-c.g)*smoothstep(.045,.10,c.g-c.b)*smoothstep(.42,.55,c.g/max(c.r,.001));
 float fur_zone=body_mask?smoothstep(.65,.72,bind_height):1.0;
 float ivory=smoothstep(.44,.64,min(c.r,c.g))*(1.0-smoothstep(.40,.60,c.r-c.b))*fur_zone*(1.0-skin*.75);
 float brown=smoothstep(.20,.35,c.r)*smoothstep(.045,.11,c.r-c.g)*(1.0-skin)*(1.0-ivory);
 vec3 skin_color=vec3(.97,.69,.46)*clamp(1.0+(l-.6)*.045,.98,1.02);
 vec3 leather=vec3(.48,.285,.15)*clamp(1.0+(l-.36)*.06,.98,1.02);
 vec3 fur=vec3(.96,.91,.81)*clamp(1.0+(l-.55)*.035,.985,1.015);
 c=mix(c,skin_color,skin*.985*grading);
 c=mix(c,leather,brown*.98*grading);
 c=mix(c,fur,ivory*.99*grading);
 // Keep eyes, eyebrows, lips and texture strokes; broad light planes do not depend on scene lamps.
 vec3 n=normalize(world_normal);float nd=dot(n,normalize(vec3(-.4,.8,.6)));
 float plane=.99+.01*smoothstep(-.25,.22,nd);
 c=clamp(c*plane,vec3(0.0),vec3(1.0));
 ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));ROUGHNESS=1.0;
}
