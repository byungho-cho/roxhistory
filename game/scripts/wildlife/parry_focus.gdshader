shader_type canvas_item;
 uniform vec2 hero;
 uniform vec2 foe;
 uniform float amount;
 void fragment(){
 vec2 pt=UV*2800.-1400.;
 vec2 size=vec2(83.,43.);
 vec2 a=(pt-hero)/size;
 vec2 b=(pt-foe)/size;
 float r2=min(dot(a,a),dot(b,b));
 // Outside both spotlights the entire dim is a constant color.
 if(r2>=1.57*1.57){
  COLOR=vec4(.017,.025,.06,amount*.44);
 }else{
  float r=sqrt(r2);
  float field=1.-smoothstep(.83,1.10,r);
  float haze=1.-smoothstep(.72,1.57,r);
  float lit=field*.84+haze*.16;
  float shadow=.44*(1.-lit);
  float warm=.17*lit*(1.-.36*smoothstep(.0,1.,r));
  vec3 glow=vec3(1.,.87,.52)*warm+vec3(.017,.025,.06)*shadow;
  COLOR=vec4(glow/max(.001,warm+shadow),amount*(warm+shadow));
 }
 }
