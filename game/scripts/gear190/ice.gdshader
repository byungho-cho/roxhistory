shader_type canvas_item;
render_mode unshaded,blend_mix;
uniform float sec;
uniform vec2 tip;
uniform vec2 socket;
uniform vec2 jewel;
uniform float half_span;
uniform bool show_fx;
float sq(float d){return exp(-d*d);}
float hash21(vec2 p){
    vec3 h=fract(p.xyx*vec3(.1031,.1030,.0973));
    h+=dot(h,h.yzx+33.33);
    return fract((h.x+h.y)*h.z);
}
float noise2(vec2 p){
    vec2 k=floor(p),f=fract(p);f=f*f*(3.-2.*f);
    return mix(mix(hash21(k),hash21(k+vec2(1.,0.)),f.x),mix(hash21(k+vec2(0.,1.)),hash21(k+vec2(1.)),f.x),f.y);
}
vec4 sweep(vec2 p,float t,float mode,float a){
    bool back=mode<.5;
    bool l=mode==1.;
    float x0=back?320.:(l?677.:224.);
    float x1=back?757.:(l?181.:773.);
    float u=(p.x-x0)/(x1-x0);
    float crown=sin(3.14159265*clamp(u,0.,1.));
    float arc=back?mix(396.,460.,u)+46.*crown:(l?mix(414.,470.,u)+62.*crown:mix(458.,459.,u)+46.*crown);
    float age=t-(back?.080:(l?.102:.094))*u;
    if(u<-.025 || u>1.025 || age<-.032 || age>.49 || abs(p.y-arc)>113.)return vec4(0.);
    float reach=smoothstep(-.008,.093,u)*(1.-smoothstep(.89,1.01,u));
    float tail=clamp(age/.395,0.,1.);
    float edge=(p.y-arc)*(l?-1.:1.)+1.6*sin(u*9.+.3);
    float alive=smoothstep(-.026,.016,age)*(1.-smoothstep(.045,.45,age));
    float width=(back?13.:(l?23.:29.))*(.31+.69*crown);
    float fb=noise2(vec2(p.x*.021-3.*t,edge*.065+u*1.7-t*2.8))*.65+noise2(vec2(p.x*.047,edge*.13+2.*t))*.35;
    float w=edge+tail*(fb-.5)*19.;
    float d=w/max(2.,width);
    float grain=noise2(p*.168+vec2(4.*t,3.*t));
    float breakage=smoothstep(.08,.42,fb*.73+grain*.27+.68-tail*1.12-.16*abs(d));
    float curl=sin(4.5*u+1.5*tail)+.42*sin(13.*u-tail);
    float body=sq(d-.60)*(.31+fb*.72);
    float spine=sq(w/(1.1+1.38*crown+.6*tail))*(1.-smoothstep(.018,.24,age));
    float veil=sq(d-.32)*sq((d-curl*.51-.17)/.36)*(.25+.7*fb);
    float shoulder=sq(w/(6.+5.*crown))*.59;
    float silk=sq((w-width*(1.28+.28*curl))/(1.4+tail*3.))*fb*crown;
    float mist=sq((w-6.)/(width*1.75+6.))*fb;
    float head=sq((age-.009)/.036)*sq(d*.9);
    float g=alive*reach*(back?.66:1.);
    float alpha=g*(breakage*(.52*body+.39*veil+.6*shoulder+.97*spine+.5*silk+.52*head)+mist*.37);
    // The lower body catches only a whisper of reflected light. The main arc stays behind the hand.
    float behind=smoothstep(.10,.82,a);
    float hand=1.-smoothstep(32.,85.,length(p-(socket+(socket-tip)*.39)));
    float mask=1.-behind*(.33+.67*hand);
    mask*=1.-behind*smoothstep(.086,.20,age);
    alpha=clamp(alpha,0.,.985)*mask;
    vec3 tint=mix(vec3(.035,.32,.92),vec3(.13,.82,1.),clamp(.62*body+.67*shoulder+veil*.43+.32*head,0.,1.));
    tint=mix(tint,vec3(.90,1.,1.),clamp(spine*1.26+silk*.65+.36*head+.20*veil,0.,1.));
    return vec4(tint,alpha);
}
vec4 hook(vec2 p, float time, bool right, float a){
    float v=(470.-p.y)/(right?165.:152.);
    if(v<-.08 || v>1.)return vec4(0.);
    float curve=sin(3.14159*max(0.,v));
    float wd=1.-v;
    float age=time-.057*v;
    float dist=(right?1.:-1.)*(p.x-mix(right?719.:211.,right?624.:321.,max(0.,v)))-72.*curve*(1.-.48*v);
    float brightness=smoothstep(-.021,.013,age)*(1.-smoothstep(.032,.221,age))*smoothstep(-.075,.056,v)*(1.-smoothstep(.67,1.,v));
    float width=2.+15.*curve;
    float ice=sq(dist/(1.+1.85*curve));
    float halo=sq((dist+5.)/width);
    float mist=sq((dist+7.)/(width*2.3));
    float vapor=noise2(p*vec2(.071,.039)+vec2(1.,time*3.4));
    return vec4(mix(vec3(.075,.52,1.),vec3(.91,1.,1.),ice+.18*halo),min(1.,(.45*ice+.47*halo+.37*mist*vapor)*brightness)*(1.-a));
}
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
    vec2 p=UV*959.+.5;
    vec2 uv=p/vec2(960.,1920.);
    vec3 c=texture(TEXTURE,uv).rgb;
    float a=texture(TEXTURE,uv+vec2(0.,.5)).r;
    if(show_fx && p.x>=112. && p.x<848. && p.y>=208. && sec<2.62 && p.y<690. && !(p.x>412. && p.x<568. && p.y<415.)){
        float t=sec;
        float charge=.48*sq((t-.21)/.11)+.58*sq((t-.565)/.112)+.68*sq((t-1.112)/.119);
        float beat=.65*sq((t-.24)/.102)+.86*sq((t-.827)/.126)+sq((t-1.414)/.147)+.41*sq((t-2.21)/.14);
        float calm=1.-smoothstep(2.22,2.61,t);
        vec2 shaft=socket-tip;
        float u=dot(p-tip,shaft)/dot(shaft,shaft);
        float side=dot(p-tip,normalize(vec2(-shaft.y,shaft.x)));
        float w=half_span*min(1.,max(.0,u)*1.96)*(1.-.36*smoothstep(.62,1.,u));
        float visibly_blue=smoothstep(.025,.19,c.b-c.r);
        float safe=1.-smoothstep(1.855,1.90,t)*(1.-smoothstep(2.025,2.10,t));
        float blade=(1.-smoothstep(w-2.,w+1.,abs(side)))*smoothstep(.0,.11,u)*(1.-smoothstep(.92,1.01,u))*visibly_blue*safe;
        float bevel=sq((side+.37*w)/2.65)+sq((side-.60*w)/2.9)*.66;
        float flash=sq((u-.24-.54*sin(16.*t)-.014*side)/.12);
        float energy=calm*(.31+.51*beat+.27*charge);
        vec3 color=c*(vec3(.41,.91,1.06))+vec3(.0,.17,.43);
        vec3 icy=mix(c,color,.64);
        icy+=(1.-icy)*(vec3(.10,.84,1.)*(.45+.37*bevel+.45*beat)+vec3(.92,1.,1.)*(.57*flash+.28*bevel+.09*beat));
        c=mix(c,min(icy,vec3(1.)),clamp(blade*energy,0.,1.));
        if(jewel.x>0. && t<2.45){
            vec2 q=p-jewel;
            float r=length(q);
            float pin=sq(q.x/1.6)*sq(q.y/7.)+sq(q.x/7.)*sq(q.y/1.55);
            c+=(1.-c)*visibly_blue*safe*(1.-smoothstep(6.4,10.,r))*vec3(.26,.81,1.)*(calm*.34+charge*1.02+beat*(.48+pin));
        }
        vec4 fx=vec4(0.);
        if(t>=.125 && t<.5)fx=sweep(p,t-.061,0.,a);
        if(t>.555 && t<1.157)fx=sweep(p,t-.665,1.,a);
        if(t>=1.157 && t<1.87)fx=sweep(p,t-1.215,2.,a);
        // Protect the face and the weapon while the old texture supplies the foreground.
        float skin=step(.08,c.r-c.b)*a;
        fx.a*=smoothstep(393.,426.,p.y)*(1.-blade)*(1.-.96*skin);
        if(t>.733 && t<1.07 || t>1.277 && t<1.62){
            bool right=t>1.2;
            vec4 curl=hook(p,t-(right?1.322:.773),right,a);
            if(curl.a>fx.a)fx=curl;
        }
        if(t>1.82 && t<2.09)fx.a=0.;
        float b=a+fx.a*(1.-a);
        if(fx.a>0.)c=(c*a*(1.-fx.a)+fx.rgb*fx.a)/max(.0001,b);
        a=b;
    }
    COLOR=tint*vec4(c,a);
}