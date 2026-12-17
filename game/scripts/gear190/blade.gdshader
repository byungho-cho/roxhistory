shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform sampler2D mask_map : filter_nearest, repeat_disable;
uniform vec4 blade_grip;
uniform vec2 gem;
uniform float gain;
uniform float seconds;
uniform bool effect;


float bell(float v){return exp(-v*v);}
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
    highp vec2 raw=UV*959.+.5;
    vec2 top=raw/vec2(960.,1920.);
    vec3 original=texture(TEXTURE,top).rgb;
    float a=texture(TEXTURE,top+vec2(0.,.5)).r;
    vec2 tracking=mix(blade_grip.xy,blade_grip.zw,smoothstep(425.,463.,raw.y));
    highp vec2 p=raw-mix(tracking,gem,smoothstep(580.,632.,raw.y));
    highp vec2 uv=(floor(p+vec2(.006)-vec2(334.,348.))+.5)/vec2(64.,320.);
    vec3 col=original;
    if(effect && all(greaterThanEqual(uv,vec2(0.))) && all(lessThan(uv,vec2(1.)))){
        vec3 m=texture(mask_map,uv).rgb;
        float t=seconds;
        float pulse=smoothstep(2.8,3.102,t)*(1.-smoothstep(3.115,3.685,t));
        float end=1.-smoothstep(3.21,3.962,t);
        vec3 azure=vec3(.018,.46,1.);
        vec3 ice=vec3(.16,.9,1.);
        vec3 white=vec3(.91,1.,1.);
        if(m.r>0.){
            vec2 d=p-vec2(368.5,646.5);
            float r=length(d);
            float seed=smoothstep(.60,.94,t)*(1.-smoothstep(1.00,1.56,t));
            float glint=bell((t-.94)/.144);
            float ray=(bell(d.x/1.22)*bell(d.y/6.)+bell(d.y/1.12)*bell(d.x/5.35));
            float ripple=bell((r-((t-.62)*23.))/1.55);
            float power=(.37*smoothstep(.62,.88,t)+seed*.57+.24*pulse);
            vec3 c=original+(1.-original)*(ice*(power*(.55+.54*bell(r/5.))+.24*ripple)+white*(glint*(ray*.81+.48*bell(r/3.8))+.25*pulse*bell(r/4.)));
            col=mix(col,min(vec3(1.),c),m.r*end);
        }
        if(m.g>0.){
            float u=clamp((641.-p.y)/203.,0.,1.);
            float x=(p.x-368.5+1.65*u)/7.;
            float wind=sin(p.y*.186+x*.83-t*2.);
            float front=(t-.92)*193.;
            float d=front-(641.-p.y)+x*2.7+wind*1.25;
            float trail=smoothstep(-8.,8.,d);
            float stripe=bell((x-.40*wind)/.31);
            float head=bell(d/8.5);
            float tail=bell((d-10.)/28.);
            float core=bell((x+.06)/.74);
            float grain=clamp(original.r*.77+original.g*.56,0.,1.);
            float energy=trail*(.23+.51*tail+.065*pulse)*(1.-smoothstep(2.13,3.52,t)*.77);
            vec3 c=mix(original,vec3(.014,.37,.78)*(.35+.75*grain),energy*(.24+.73*core)*(.99-.28*grain));
            c+=(1.-c)*(azure*(energy*(.32+.35*grain+.34*stripe)+tail*.41)+ice*(stripe*(.61*tail+.24*energy)+head*(.09+.55*core))+white*(.58*head*core+.17*head*grain));
            col=mix(col,min(vec3(1.),c),m.g*end*smoothstep(-25.,-3.,d));
        }
        if(m.b>0.){
            float y=clamp((441.-p.y)/82.,0.,1.);
            float x=(p.x-366.5)/max(6.,16.*(1.-y)+9.7*sin(3.14159*pow(y,.69)));
            float progress=(t-1.959)/.841;
            float d=progress*1.12-y-.032*x*x+.019*x+.015*sin(8.*x+9.*y+4.*progress);
            float trail=smoothstep(-.065,.06,d);
            float ridge=bell(d/.056);
            float diffusion=bell((d-.048)/.156);
            float facet=clamp(original.g*.85+(original.b-original.r)*.28,0.,1.);
            float left=bell((x+.68)/.18);
            float mid=bell((x-.07+.14*sin(y*7.))/.18);
            float glint=bell((d+.015)/.072)*bell((x+.25+.36*sin(17.*y))/.16);
            float thin=bell((x+.63-.34*sin(y*5.8))/0.075)*(.5+.5*cos(y*18.-t*5.));
            float rays=clamp(.16+.32*left+.31*mid+.21*thin+.38*facet,0.,1.);
            vec3 c=mix(original,original*vec3(.18,.65,1.12)+vec3(.0,.124,.32),trail*(.46+.10*left+.09*rays));
            c+=(1.-c)*azure*(.32*trail*rays+.61*diffusion+.46*pulse);
            c+=(1.-c)*ice*(.52*diffusion+.16*trail*rays+pulse*(.35+.32*facet));
            c+=(1.-c)*white*clamp(.88*ridge*(.48+.48*rays)+.51*glint+.12*trail*thin+pulse*(.055+.64*rays*rays),0.,1.);
            col=mix(col,min(vec3(1.),c),m.b*end*smoothstep(-.24,-.015,d));
        }
    }
    COLOR=tint*vec4(mix(original,col,gain),a);
}