shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
uniform float clock;
uniform float spread;
uniform float power;
varying vec3 q;
void vertex(){q=VERTEX;}
void fragment(){
 float h=q.y/1.43+.5;
 float a=atan(q.x,q.z+.00001);
 float swirl=sin(3.*a-h*9.+clock*11.+1.15*sin(5.*a+h*7.-clock*16.));
 float noise=.5+.5*sin(8.*a+clock*15.-h*21.+1.3*swirl);
 float crest=.73+.14*swirl+.095*noise;
 float distance_from_gem=abs(h-.35);
 float ignited=1.-smoothstep(spread*.86,spread*.86+.12,distance_from_gem);
 float tips=1.-smoothstep(crest-.06,crest+.035,h);
 float tongues=.5+.5*sin(4.*a-h*11.+clock*12.+1.6*noise);
 float core=pow(tongues,2.)*(.55+.45*noise);
 vec3 col=mix(vec3(.95,.17,.025),vec3(1.,.91,.45),core);
 ALBEDO=col;
 ALPHA=power*ignited*tips*(.32+.62*core);
}
