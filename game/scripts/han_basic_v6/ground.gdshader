shader_type canvas_item;
render_mode unshaded, blend_mix;
uniform float age=0.;
uniform float phase=0.;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*.62+noise(p*2.0+7.)*.26+noise(p*4.0+19.)*.12;}
void fragment(){
 vec2 p=UV*2.-1.;
 float n=fbm(p*3.+vec2(age*.22,phase*1.7));
 vec2 q=p+vec2(n-.5,fbm(p*2.-phase)-.5)*.30;
 float field=exp(-dot(q,q)*2.6)*(1.-smoothstep(.72,1.16,length(q)));
 float bloom=smoothstep(0.,.09,age)*(1.-smoothstep(.45,1.65,age));
 float frost=field*smoothstep(.26,.73,n);
 vec2 cell=floor((p+1.)*vec2(40.,18.));vec2 f=fract((p+1.)*vec2(40.,18.))-.5;
 float seed=hash(cell+phase*11.);
 float fleck=exp(-dot(f,f)*85.)*step(.978,seed)*field;
 float twinkle=.5+.5*sin(age*9.+seed*14.);
 float alpha=bloom*(field*.08+frost*.27+fleck*twinkle*.6);
 vec3 color=mix(vec3(.045,.12,.23),vec3(.43,.72,.94),smoothstep(.25,.75,n));
 color=mix(color,vec3(.86,.96,1.),clamp(fleck*2.,0.,1.));
 COLOR=vec4(color,alpha);
}
