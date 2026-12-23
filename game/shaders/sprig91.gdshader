shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
varying vec3 dye;
uniform float breeze=0.;
void vertex(){
 dye=COLOR.rgb;
 if(COLOR.a>0.01 && breeze>0.01){
  float phase=VERTEX.x*.008+VERTEX.y*.004;
  float gust=sin(TIME*1.73+phase)+.28*sin(TIME*3.3+phase*1.8);
  VERTEX.x+=4.4*gust*COLOR.a*breeze;
 }
}
void fragment(){
 vec4 tip=texture(TEXTURE,UV,-.67);
 tip.rgb*=dye*vec3(1.02,1.055,1.);
 COLOR=tip*smoothstep(.016,.16,tip.a);
}
