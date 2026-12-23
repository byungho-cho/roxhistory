shader_type canvas_item;
render_mode unshaded;
uniform vec2 half_pad = vec2(808.,378.);
uniform float fade = 1.;
varying vec2 local;
varying vec2 ground;

void vertex(){
 local = VERTEX / half_pad;
 ground = (MODEL_MATRIX * vec4(VERTEX,0.,1.)).xy * vec2(1.,2.);
}

float noise_key(vec2 cell){
 vec3 n=fract(cell.xyx*vec3(.1031,.103,.0973));
 n+=dot(n,n.yxz+33.33);
 return fract((n.x+n.y)*n.z);
}
float mottling(vec2 at){
 vec2 f=fract(at);
 f=f*f*(3.-2.*f);
 vec2 m=floor(at);
 return mix(mix(noise_key(m),noise_key(m+vec2(1,0)),f.x),
            mix(noise_key(m+vec2(0,1)),noise_key(m+1.),f.x),f.y);
}
void fragment(){
 vec4 c=COLOR;
 float border=dot(abs(local),vec2(1.));
 if (border>.60 && c.a>.003){
  float dirt=mottling(ground*.054);
  float rim=border+.13*(dirt-.5)+.085*(mottling(ground*.18)-.5);
  // Keep tufts and stone faces visible while blending the soil between them.
  float green=smoothstep(-.085,.06,c.g-c.r)*smoothstep(.035,.24,c.g-c.b);
  float fringe=smoothstep(.70,1.,rim)*fade;
  float exposure=fringe*(1.-green*.8);
  c.rgb=mix(c.rgb,vec3(.844,.644,.405)+.068*(dirt-.5),exposure*.23);
  c.a*=1.-smoothstep(.79,1.057,rim)*(.92-.60*green)*fade;
 }
 COLOR=c;
}
