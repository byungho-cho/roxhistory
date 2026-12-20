shader_type canvas_item;
render_mode unshaded;
uniform float gain;
uniform float phase;
float gauss(float x){return exp(-x*x);}
void fragment(){
 vec2 v=UV*2.-1.;
 float r=length(v);
 float a=atan(v.y,v.x+.0001);
 float sweep=.5+.5*sin(2.*a-4.6*phase);
 float ridge=gauss((r-.425-.034*sin(4.*a-5.*phase))/.035)*sweep;
 float pool=gauss((r-.46)/.27)*(1.-smoothstep(.74,1.,r));
 float shine=gauss(r/.38)*(.48+.52*gauss(v.y/.056));
 float shine2=gauss(r/.65)*gauss(v.y/.02);
 vec3 tone=mix(vec3(.42,.13,.86),vec3(.79,.51,1.),gauss((r-.39)/.16));
 tone=mix(tone,vec3(1.,.82,.35),1.-smoothstep(.15,.37,r));
 tone+=vec3(.44,.50,.39)*(ridge+shine2);
 float alpha=clamp(.64*pool+.50*shine+.18*shine2+.53*ridge,0.,.94);
 COLOR=vec4(tone,alpha*gain*(.8+.2*smoothstep(.2,1.2,phase)));
}