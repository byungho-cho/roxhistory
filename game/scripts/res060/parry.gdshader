shader_type canvas_item;
render_mode unshaded;
uniform float age = 0.;
uniform float tilt = 0.;
// Local coordinates follow the shield normal in the battle camera.
void fragment(){
    vec2 p=(UV-vec2(.43,.5))*vec2(600.,400.);
    float c=cos(tilt),s=sin(tilt);
    p=mat2(vec2(c,-s),vec2(s,c))*p;
    float t=max(0.,age);
    float open=1.-exp(-13.*t);
    float fade=(1.-smoothstep(.23,1.13,t))*smoothstep(-.025,.055,t);
    float height=26.+77.*open;
    vec2 q=(p-vec2(11.*open,0.))/vec2(height*.46,height);
    float rad=length(q);
    float a=atan(q.y,q.x);
    float rim=(rad-1.)*height*.63;
    float front=.25+.75*smoothstep(-.87,.7,cos(a));
    float edge=exp(-abs(rim)*.61)*front;
    float halo=exp(-abs(rim)*.094)*front;
    float engraving=exp(-abs(rad-.845)*61.)*(.58+.42*cos(18.*a-.7));
    float veils=(.09+.12*pow(max(cos(a),0.),2.))*smoothstep(.56,.97,rad)*(1.-smoothstep(.96,1.02,rad));
    float tooth=abs(fract((a+3.14159)*1.91)-.5);
    float darts=(1.-smoothstep(.018,.048,tooth))*(1.-smoothstep(.01,.053,abs(rad-.9)));
    float wave=0., lip=0.;
    vec2 v=(p+vec2(23.,0.))/vec2(1.,.78);
    float ang=atan(v.y,v.x);
    float dist=length(v);
    if (abs(ang)<1.35 && t<1.135) {
    for(int k=0;k<2;k++){
        float u=t-float(k)*.105;
        float reach=26.+225.*(1.-exp(-2.75*max(u,0.)));
        float env=(1.-smoothstep(.64,1.35,abs(ang)))*smoothstep(.005,.085,u)*(1.-smoothstep(.24,1.03,u));
        float oscillate=2.2*sin(ang*12.-u*15.)+3.*sin(ang*5.+u*7.);
        float delta=dist-reach-oscillate;
        wave+=env*(exp(-abs(delta)*.135)*.83+exp(-abs(delta+9.)*.12)*.24);
        lip+=env*exp(-abs(delta)*.7);
    }
    }
    vec3 dark=vec3(.98,.30,.055), gold=vec3(1.,.72,.23), pearl=vec3(1.,.975,.79);
    float body=fade*(halo*.88+veils+engraving*.53+darts*.76);
    float core=fade*(edge+engraving*.3+darts*.35)+lip*.95;
    float alpha=clamp(body+core+wave*.80,0.,1.);
    vec3 tint=mix(dark,gold,clamp((body*.45+wave*.46+core)*1.12,0.,1.));
    tint=mix(tint,pearl,clamp(core*.99,0.,1.));
    COLOR=vec4(tint,alpha);
}
