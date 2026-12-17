shader_type canvas_item;
render_mode unshaded;
uniform bool victory;
uniform float frame;
float oval(vec2 p,vec2 c,vec2 s){vec2 d=(p-c)/s;return exp(-dot(d,d));}
void fragment(){
 vec2 p=UV*vec2(960.,540.);
 float airborne=smoothstep(31.,36.,frame)*(1.-smoothstep(46.,51.,frame));
 float land=victory?airborne:0.;
 float sit=victory?0.:smoothstep(59.,66.,frame);
 float a=.215*oval(p,vec2(482.,416.+sit*4.),vec2(83.+sit*14.,11.+sit*4.))*(1.-.71*land);
 a+=.26*(1.-land)*(1.-sit)*(oval(p,vec2(448.,416.),vec2(23.,5.))+oval(p,vec2(512.,416.),vec2(23.,5.)));
 if(!victory){
  a+=.33*smoothstep(50.,55.,frame)*oval(p,vec2(354.,430.),vec2(57.,5.2));
  a+=.12*exp(-pow(abs(frame-65.)/3.6,2.))*oval(p,vec2(481.,422.),vec2(98.,11.));
  a+=.22*sit*oval(p,vec2(499.,424.),vec2(74.,7.));
 }
 COLOR=vec4(.124,.048,.027,a);
}
