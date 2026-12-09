shader_type canvas_item;
render_mode blend_add;
uniform float age=0.;
uniform vec2 origin=vec2(480.,245.);
uniform vec2 viewport_size=vec2(960.,540.);
float hash(vec2 p){vec3 p3=fract(vec3(p.xyx)*.1031);p3+=dot(p3,p3.yzx+33.33);return fract((p3.x+p3.y)*p3.z);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){return noise(p)*.57+noise(p*2.03+11.)*.28+noise(p*4.1-7.)*.15;}
void fragment(){
 vec2 p=UV*viewport_size-origin;
 float q=age-.42;
 float alive=step(0.,q)*(1.-smoothstep(.55,1.02,q));
 float t=max(q,0.);
 float n=fbm(p*.018+vec2(-t*.65,t*.25));
 vec2 ep=p/vec2(1.,.77);float r=length(ep);
 float radius=55.+305.*(1.-exp(-t*4.5));
 float angular=fbm(normalize(ep+vec2(.001))*7.+t*.6);
 float wobble=(angular-.5)*54.+(n-.5)*31.;
 float width=14.+t*42.;
 float shell=exp(-pow((r-radius-wobble)/width,2.));
 float inner=exp(-pow((r-radius+33.-wobble)/(width*1.7),2.));
 float wisps=smoothstep(.24,.79,n)*shell;
 float core=exp(-dot(p,p)/5000.)*exp(-t*16.);
 float trailing=inner*.22+wisps*.9;
 vec2 gp=(p-vec2(0.,68.))/vec2(1.,.32);float gr=length(gp);
 float ground=exp(-pow((gr-radius*1.14-(n-.5)*80.)/(25.+t*47.),2.));
 ground*=smoothstep(.25,.71,fbm(gp*.023-vec2(t*2.,0.)))*.45;
 float scatter=exp(-pow((r-radius-30.)/85.,2.))*pow(n,4.)*.9;
 float gold=(trailing+ground+scatter)*alive*.66;
 float hot=core*step(0.,q);
 float electric=exp(-pow((r-radius+12.)/19.,2.))*smoothstep(.55,.86,n)*exp(-t*5.)*step(0.,q)*.32;
 vec3 color=vec3(1.,.52,.10)*gold+vec3(1.,.89,.61)*hot*1.5+vec3(.25,.66,1.)*electric;
 color+=vec3(1.,.73,.32)*shell*pow(n,5.)*.48*alive;
 COLOR=vec4(color,1.);
}
