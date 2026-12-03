shader_type canvas_item;
render_mode unshaded;
uniform float sec;
uniform vec2 center;
uniform vec2 field_size;
uniform float speed;
uniform float depth;
float segment(vec2 p,vec2 a,vec2 b){vec2 v=b-a;return length(p-a-v*clamp(dot(p-a,v)/dot(v,v),0.,1.));}
// A split flame surrounding the amber seed, echoed on each outward row.
float seal(vec2 p){
 vec2 a=vec2(abs(p.x),p.y);
 float d=segment(a,vec2(0.,-.84),vec2(.51,-.26));
 d=min(d,segment(a,vec2(.51,-.26),vec2(.63,.31)));
 d=min(d,segment(a,vec2(.63,.31),vec2(.32,.16)));
 d=min(d,segment(a,vec2(.32,.16),vec2(.10,.84)));
 return min(d,abs(length(p*vec2(1.,.84))-.18)*.95);
}
void fragment(){
 vec2 p=(UV*field_size-center)/vec2(1.,depth);
 float r=length(p), a=atan(p.y,p.x), t=sec-r/speed;
 float row=max(0.,floor((r-9.)/79.));
 float ring=48.+row*79.;
 float count=6.+row*4.;
 float angle=(fract((a/6.2831853+.5)*count+row*.38197)-.5)*6.2831853/count;
 float stamp_life=sec-ring/speed;
 float sz=min(23.,13.+row*1.38);
 vec2 local=vec2(sin(angle)*r,r*cos(angle)-ring)/sz;
 float d=seal(local);
 float rough=.76+.24*sin(3.*local.y-19.*sec+a*17.);
 float ink=smoothstep(.175,.015,d)*rough;
 float halo=exp(-6.*d);
 float stamp=smoothstep(-.024,.052,stamp_life)*(1.-smoothstep(.16,.54,stamp_life));
 float ripple=(sin(a*11.+.7)+.6*sin(a*27.))*.007;
 float front=exp(-abs(t-ripple)*58.)*(.42+.38*sin(6.*a+sin(12.*a)))*smoothstep(0.,.09,sec);
 float alpha=clamp(stamp*(.83*ink+.23*halo)+front*.60,0.,.91);
 vec3 col=mix(vec3(.94,.22,.095),vec3(1.,.76,.43),clamp(ink*.78+front,0.,1.));
 COLOR=vec4(col,alpha);
}
