shader_type canvas_item;
render_mode unshaded;
uniform bool mountain = false;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec4 src=texture(TEXTURE,UV);
 if(TEXTURE_PIXEL_SIZE.x < .001){
  vec2 px=(mountain ? .425 : .5)*TEXTURE_PIXEL_SIZE;
  float local_y=fract(UV.y*7.);
  float up=texture(TEXTURE, UV-vec2(2.,4.)*px).a;
  float down=texture(TEXTURE, UV+vec2(0.,2.4)*px).a;
  float back=texture(TEXTURE, UV+vec2(2.6,-2.)*px).a;
  float edge=texture(TEXTURE, UV-vec2(2.6,0.)*px).a;
  float outline=max(max(up,down),max(edge,back));
  float top=1.-smoothstep(.46,.81,local_y);
  float foot=smoothstep(.65,.83,local_y);
  src.rgb=mix(vec3(.095,.042,.021),src.rgb,src.a);
  src.rgb*=(mountain ? vec3(1.085,1.08,1.034) : vec3(1.055,1.06,1.015))*(1.-.28*foot);
  src.rgb+=vec3(1.,.85,.48)*((mountain ? .67 : .46)*(1.-up)+.24*(1.-back))*top*src.a;
  src.rgb+=vec3(1.,.65,.24)*.2*smoothstep(.35,.68,src.r)*(1.-smoothstep(.14,.52,src.g));
  src.a=max(src.a,outline*.58);
 }
 COLOR=src*tint;
}
