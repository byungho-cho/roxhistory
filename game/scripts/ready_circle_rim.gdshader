shader_type canvas_item;
render_mode unshaded;

uniform vec4 tint : source_color;
uniform vec4 head : source_color;
uniform vec4 peak : source_color;
uniform float radius = 40.;
uniform float unit = 1.;
uniform float age = 0.;
uniform float pulse = 0.;
uniform float power = 0.;
uniform float kind = 0.;

vec4 gradient_at(float f) {
 vec4 a = vec4(mix(tint.rgb,vec3(.188,.125,.173),.35),.025);
 vec4 b = vec4(mix(tint.rgb,vec3(.208,.188,.216),.10),.32);
 vec4 c = vec4(tint.rgb,.74);
 if(f<.28) return mix(a,b,f/.28);
 if(f<.62) return mix(b,c,(f-.28)/.34);
 if(f<.84) return mix(c,head,(f-.62)/.22);
 return mix(head,peak,(f-.84)/.16);
}

// Each lane is one strip. UV.x is distance along the strip. UV.y
// encodes the lane and the four vertices across its feathered width.
void vertex(){
 float lane=floor(UV.y*.25);
 float edge=mod(UV.y,4.);
 float f=UV.x;
 float a=f*TAU;
 float r=radius;
 vec4 ink=vec4(tint.rgb,power*(.10+.50*pulse));
 float width=(1.1+1.8*pulse)*unit+.65;
 if(lane>0.){
  float k=floor((lane-1.)/6.);
  float part=mod(lane-1.,6.);
  float seed=k==0.?2.:5.;
  float amount=power*(k==0.?1.:.82);
  if(part==3.) f=mix(12.,46.,f)/58.;
  if(part>=4.){
   float g=part==4.? .70:.86;
   f=mix(g+.024*sin(age*12.+g*10.),g+(part==4.? .09:.114),f);
  }
  float span=k==0.?2.40+.25*pulse:2.28+.24*pulse;
  a=kind*1.08+k*PI+span*(f-1.);
  float taper=pow(max(0.,sin(PI*f)),.52);
  r+=unit*taper*(1.12*sin(f*22.-age*11.+seed)+.8*sin(f*58.+age*17.)+.36*sin(f*123.-age*22.));
  float ripple=sin(2.1+f*23.+age*12.);
  float w=taper*(.56+3.9*f*f+.88*ripple*ripple*f+.9*pulse)*unit;
  if(part==0.){
   ink=vec4(tint.rgb,.16*amount);
   width=11.*unit;
  }else if(part<=2.){
   ink=gradient_at(f);
   ink.a*=amount;
   width=2.4*unit+.5;
   if(part==1.){
    float s=sin(f*16.-age*10.+seed);
    float flare=1.1*taper*s*s*s*s*unit;
    r+=.15*w+.5*flare;
    width=1.70*w+flare;
   }
  }else if(part==3.){
   a+=.004;
   r+=w*.86+1.8*unit*taper*sin(f*10.+age*6.);
   ink=vec4(head.rgb,.64*amount);
   width=1.05*unit+.48;
  }else{
   ink=vec4(peak.rgb,.9*amount);
   width=1.7*unit+.45;
  }
 }
 float fringe=min(.65,width*.5);
 bool outside=edge==0. || edge==3.;
 r+=(edge<2.?-1.:1.)*(width*.5+(outside?fringe:-fringe));
 if(outside) ink.a=0.;
 VERTEX=vec2(cos(a),sin(a))*r;
 COLOR*=ink;
}
