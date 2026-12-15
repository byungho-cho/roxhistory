shader_type canvas_item;
 uniform vec3 dye;
 uniform float angle;
 uniform float erosion;
 uniform float gain;
 float hash(vec2 p){return fract(sin(dot(p,vec2(12.71,78.26)))*4375.57);}
 float noise(vec2 p){
  vec2 i=floor(p),u=fract(p);
  u=u*u*(3.-2.*u);
  return mix(mix(hash(i),hash(i+vec2(1,0)),u.x),mix(hash(i+vec2(0,1)),hash(i+1.),u.x),u.y);
 }
 void fragment(){
  vec2 p=(UV-.5)*156.;
  float r=length(p);
  float d=abs(r-53.);
  if(d>22.) discard;
  float phi=atan(p.y,p.x+.0001)-angle;
  float w=abs(mod(phi+.785398,1.570796)-.785398);
  float band=1.-smoothstep(.635,.655,w);
  float hot=1.-smoothstep(1.3,2.25,d);
  float edge=1.-smoothstep(3.,4.3,d);
  float glow=exp(-d*d*.014);
  float point=1.-smoothstep(6.8,8.,abs(r-60.)+w*48.);
  float shine=max(point,hot*band);
  float rim=1.-smoothstep(.45,1.6,abs(r-45.));
  float lum=max(shine,max(.62*rim,max(.52*glow,edge*mix(.26,1.,band))));
  vec3 col=mix(dye*.59,dye,glow);
  col=mix(col,vec3(1.,1.,.91),shine*.94);
  float mask=1.;
  // During the steady ring the noise threshold lies below the entire band.
  if(erosion>0. || d>14.){
   float field=noise(p*.19)*.63+noise(p*.57)*.37-d*.033;
   mask=smoothstep(-.07,.07,field-mix(-.55,1.1,erosion));
  }
  col+=vec3(.6,.47,.25)*(1.-mask)*1.7;
  COLOR=vec4(col,lum*mask*gain);
 }
