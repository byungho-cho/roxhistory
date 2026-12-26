shader_type canvas_item;
render_mode unshaded;
uniform bool coast=false;
uniform int task=0;
uniform float floor_y=124.;
varying vec2 pt;
void vertex(){pt=VERTEX;}
float leather(vec3 c){
 float chroma=(c.r-c.b)/max(.05,c.r);
 float hue=(c.g-c.b)/max(.005,c.r-c.b);
 return smoothstep(.59,.79,chroma)*smoothstep(.19,.34,hue)*(1.-smoothstep(.56,.75,hue))*smoothstep(.20,.41,c.r);
}
void fragment(){
 vec3 c=COLOR.rgb;
 float zone=leather(c);
 vec3 dye=coast?vec3(.12,.656,.625):vec3(.73,.323,.15);
 vec3 edge=coast?vec3(1.09,.95,.76):vec3(1.06,.735,.39);
 float thread=0.;
 if(zone>.18){
   float top=leather(texture(TEXTURE,UV-vec2(0.,2.6)*TEXTURE_PIXEL_SIZE).rgb);
   float bottom=leather(texture(TEXTURE,UV+vec2(0.,3.4)*TEXTURE_PIXEL_SIZE).rgb);
   thread=max((1.-top)*.86,1.-bottom);
 }
 vec3 fabric=mix(dye,edge,thread)*c.r+vec3(.24,.18,.10)*smoothstep(.88,1.,c.r);
 vec3 result=mix(c,fabric,zone);
 float foot=floor_y-pt.y;
 float hem=(1.-smoothstep(53.,67.,foot))*smoothstep(.33,.51,(c.r-c.g)/max(.03,c.r))*(1.-smoothstep(.18,.28,(c.g-c.b)/max(.04,c.r)));
  result=mix(result,c.r*(coast?vec3(.19,.44,.57):vec3(.51,.31,.264)),hem);
 float h=(c.g-c.b)/max(.01,c.r-c.b);
 if(task==1){
  float flint=(1.-smoothstep(.04,.19,abs(c.r-c.b)))*smoothstep(.25,.48,c.b);
  result=mix(result,(coast?vec3(.99,1.13,1.21):vec3(.62,.635,.72))*c.r,flint);
 }
 if(task==2){
  float weaving=smoothstep(.46,.57,h)*(1.-smoothstep(.68,.82,h))*smoothstep(.30,.46,c.r-c.b);
  result=mix(result,(coast?vec3(1.13,.98,.68):vec3(.77,.46,.27))*c.r,weaving*.62);
 }
 COLOR.rgb=result;
}
