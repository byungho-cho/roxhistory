shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform float age;
uniform float bend = 0.0;
uniform vec3 edge_rgb;
uniform vec3 core_rgb;
float hash(vec2 p){
 vec3 a=fract(p.xyx*vec3(.1031,.103,.0973));
 a+=dot(a,a.yzx+33.33);
 return fract((a.x+a.y)*a.z);
}
float cloud(vec2 p){
 vec2 i=floor(p),f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}

void fragment(){
 float f=clamp((age+.212)/.212,0.,1.);
 float fly=f*(.74+.26*f);
 vec2 p=vec2((UV.x-.19)/.62,(UV.y-.5)*156.);
 float fade=smoothstep(.0,.163,age);
 float life=smoothstep(-.248,-.154,age);
 float tail=max(0.,fly-p.x);
 float x=clamp(p.x,0.,1.);
 float y=p.y-(bend==0. ? 4.*sin(f*3.14159) : bend*4.*x*(1.-x));
 float n=cloud(vec2(p.x*8.-age*13.,y*.098))*.63+cloud(vec2(p.x*21.-age*23.,y*.27))*.37;
 float rad=12.+tail*23.+fade*12.;
 float flow=abs(y-3.-sin(tail*9.+age*11.)*tail*7.-(n-.5)*13.);
 float density=exp(-flow/rad*1.6);
 float erosion=smoothstep(.005,.29,age+tail*.098);
 float mask=smoothstep(-.25,.18,1.-flow/(rad*1.34)-erosion*1.37+(n-.5)*1.44);
 float wake=smoothstep(-.08,.15,fly-p.x)*(1.-smoothstep(.29,.92,tail))*smoothstep(-.21,.19,p.x);
 float haze=exp(-y*y/940.)*wake*(1.-erosion);
 float wisps=0.;
 for(int i=0;i<4;i++){
  float k=float(i);
  float band=(k-1.5)*(5.+11.*tail)+sin(7.*tail+k+age*14.)*5.+(n-.5)*11.;
  wisps+=exp(-abs(y-band)/2.6)*.36;
 }
 float power=life*(1.-.34*fly);
 float vapor=(.62*density+wisps)*mask*wake*power;
 vec3 jade=mix(edge_rgb,core_rgb,.31);
 vec3 c=jade*(.82*vapor+.11*haze*power);
 float a=.79*vapor;
 float size_factor=.68+.32*smoothstep(0.,.45,f)+.30*fade;
 vec2 q=vec2((p.x-fly+.105)*104.,y)/size_factor;
 float w=1.+.32*smoothstep(0.,19.,-q.x);
 float r=length(vec2(q.x/(15.*w),q.y/11.));
 float swirl=cloud(q*.085+vec2(-age*5.,age*2.));
 float body=r+.26*(swirl-.5)+.12*(n-.5);
 float dissolve=smoothstep(-.17,.18,1.16-1.6*fade+.88*(n-.5)-.45*r);
 float solid=life*dissolve*(1.-.25*fly);
 float alpha=(1.-smoothstep(.52,1.22,body))*solid;
 float core=exp(-body*body*3.4);
 float rim=exp(-abs(body-.83)*12.)*smoothstep(-12.,9.,q.x);
 vec3 pigment=mix(edge_rgb*.82,core_rgb,clamp(core*1.18+rim*.86,0.,1.));
 float glow=exp(-.57*r*r)*life*(1.-fade)*(.94-.30*fly);
 c=mix(c,pigment,alpha)+edge_rgb*.23*glow+core_rgb*(.14*core+.18*rim)*solid;
 COLOR=vec4(c,clamp(alpha+(1.-alpha)*(a+.19*glow),0.,1.))*.86;
}
