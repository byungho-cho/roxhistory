shader_type canvas_item;
render_mode unshaded;
uniform float gain;
uniform float phase;
float gauss(float x){return exp(-x*x);}
void fragment(){
 vec2 q = UV*2.-1.;
 float h = 1.-UV.y;
 float side = sign(q.x);
 float sy = h*8. + side*1.33;
 float flow = sin(sy-phase*4.1);
 float f = sin(2.6*sy-phase*6.5);
 float x = q.x + .055*h;
 float edge = abs(x - .045*h*flow) - (.245 + .20*sin(h*3.84)+.025*flow);
 float lift = smoothstep(.06,.22,h)*(1.-smoothstep(.60,.98,h+.045*f));
 float inner = gauss(edge/.265);
 float rim = gauss((edge+.046*flow+.035*f)/.087);
 float ribbon = gauss((edge-.12+.058*flow)/.024)*(.52+.48*sin(sy+phase*3.));
 float core = gauss((edge-.019*flow)/.025)*(.6+.4*f);
 float mist = inner*(.79+.21*flow);
 float mask = lift*clamp(.54*mist+.40*rim+.65*ribbon+.66*core,0.,.87);
 vec3 tone = mix(vec3(.27,.10,.70),vec3(.70,.44,1.),rim);
 tone += vec3(.48,.64,.33)*(ribbon+core);
 COLOR = vec4(tone,mask*gain);
}