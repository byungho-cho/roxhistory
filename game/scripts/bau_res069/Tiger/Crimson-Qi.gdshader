shader_type canvas_item;
render_mode unshaded;
uniform float time_s;
uniform float form = 1.;
uniform bool rear_pass = false;
uniform vec3 trail[17];
varying float trail_depth;
uniform float assemble;
uniform float dissipate;
uniform float grip;
uniform float head_lift;
uniform float sight_slope = -0.085;
uniform float opacity;
uniform float fire_flash;

float hash21(vec2 p){p=fract(p*vec2(.1031,.11369));p+=dot(p,p.yx+19.19);return fract((p.x+p.y)*p.x);}
float noise2(vec2 p){
 vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);
}
float jaw_mask(vec2 p){
 // Rear fire and throat fade smoothly into the independent mandible.
 return smoothstep(.54,.83,p.x)*smoothstep(.48,.64,p.y);
}
uniform vec2 source_px;
uniform vec2 bite_px;
uniform float facing;
uniform float width_px;
uniform float pixel_scale;
// Keep everything from the tiger's ear to its nose at the source art's aspect
// ratio. Only the rear fire follows a cubic stream from the crystal.
void vertex(){
 float x=UV.x;
 float seam=.58;
 float width=width_px;
 float h=width*(2./3.);
 vec2 across=vec2(facing,sight_slope-.36*head_lift);
 across=normalize(across);
 vec2 down=vec2(-across.y,across.x)*facing;
 vec2 face=bite_px+across*((x-.863)*width)+down*((UV.y-.64)*h);
 if(x>=seam){
  VERTEX=face;
 }else{
  float u=x/seam, v=1.-u;
  vec2 end=bite_px+across*((seam-.863)*width)-down*.14*h;
  vec2 delta=end-source_px;
  float reach=length(delta);
  float bend=min(22.*pixel_scale,.24*reach);
  vec2 p1=source_px+delta*.33+vec2(0.,bend*(.42+.36*sin(time_s*4.3)));
  vec2 p2=end-across*min(seam*width/3.,reach*.52)-down*bend*.67;
  vec2 axis=v*v*v*source_px+3.*v*v*u*p1+3.*v*u*u*p2+u*u*u*end;
  float swell=smoothstep(.14,.96,u);
  float span=mix(min(h,4.*pixel_scale),h,swell*(.62+.38*swell));
  VERTEX=axis+down*((UV.y-.5)*span);
 }
 trail_depth=1.;
 if(form<1.){
  // The ember tip and the eventual muzzle share one UV anchor. Every
  // cross-section widens and turns from the same moving path into the pelt.
  float cursor=clamp(x/.863,0.,1.)*16.;
  int i=min(int(floor(cursor)),15);
  vec3 node=mix(trail[i],trail[i+1],cursor-float(i));
  vec2 heading=trail[min(i+2,16)].xy-trail[max(i-1,0)].xy;
  heading=length(heading)>.001 ? normalize(heading) : across;
  vec2 normal=vec2(-heading.y,heading.x)*facing;
  float beam=(3.+23.*smoothstep(.01,.63,x)+12.*exp(-pow((x-.83)/.11,2.)))*pixel_scale;
  vec2 path=node.xy+normal*(UV.y-.64)*beam+heading*max(0.,x-.863)*33.*pixel_scale;
  VERTEX=mix(path,VERTEX,form);
  trail_depth=mix(node.z,1.,form);
 }
}
void fragment(){
 if((trail_depth<0.)!=rear_pass){discard;}
 vec2 uv=UV;
 float tail=pow(1.-uv.x,1.3);
 float wave=noise2(uv*vec2(7.,4.)+vec2(time_s*2.9,-time_s*.8));
 float curl=noise2(uv*vec2(12.,7.)+vec2(time_s*4.8,time_s));
 float stream=(wave-.5)*.085+(curl-.5)*.030;
 uv.y+=stream*(.24+tail*1.9)+sin(uv.x*14.+time_s*8.)*tail*.021;
 uv.x+=(curl-.5)*(.014+tail*.043)+dissipate*(.016+.046*wave);
 uv.y+=dissipate*dissipate*(.045+.080*curl);
 vec2 pivot=vec2(.665,.525);
 vec2 v=(uv-pivot)*vec2(1.5,1.);
 float angle=grip*.53;
 mat2 rot=mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle)));
 vec2 jaw_uv=rot*v/vec2(1.5,1.)+pivot;
 vec4 top=texture(TEXTURE,clamp(uv,vec2(.001),vec2(.999)));
 vec4 jaw=texture(TEXTURE,clamp(jaw_uv,vec2(.001),vec2(.999)));
 top.a*=1.-jaw_mask(uv);
 jaw.a*=jaw_mask(jaw_uv);
 float alpha=top.a+jaw.a*(1.-top.a);
 vec3 rgb=(top.rgb*top.a+jaw.rgb*jaw.a*(1.-top.a))/max(.001,alpha);
 float noise_val=.62*wave+.38*curl;
 float reveal=smoothstep(.5+uv.x*.40-assemble-.10,.5+uv.x*.40-assemble+.10,noise_val*.74);
 float heatfield=.37*wave+.25*curl+.24*uv.x+.11*rgb.g;
 float torn=smoothstep(dissipate-.14,dissipate+.07,heatfield);
 float heat=clamp(rgb.r*.57+rgb.g*.45,0.,1.);
 rgb=mix(vec3(.42,.037,.025),rgb,.80+.20*heat);
 rgb+=vec3(.27,.105,.015)*smoothstep(.50,.81,heat)*(.45+.55*curl);
 rgb+=vec3(.17,.043,.01)*(1.-torn)*heat;


 rgb=mix(rgb,vec3(1.,.65,.20),fire_flash*(.23+.73*heat));
 rgb+=fire_flash*pow(heat,2.)*vec3(.45,.34,.14);
 float cool=smoothstep(.06,.96,dissipate);
 rgb=mix(rgb,vec3(.48,.058,.021)+vec3(.40,.15,.022)*heat,cool*.91);
 float back=(1.-smoothstep(.36,.67,uv.x));
 float sweep=noise2(uv*vec2(9.,14.)+vec2(-time_s*2.,time_s));
 float licks=smoothstep(.19,.82,sweep+.65*heat);
 float pelt=alpha*reveal*torn*mix(1.,.15+.85*licks,back);
 float width_profile=smoothstep(.0,.25,UV.x)*(1.-smoothstep(.86,1.,UV.x));
 float center=.64+.048*sin(12.*UV.x+time_s*9.)*(1.-UV.x);
 float cross_section=abs(UV.y-center)/max(.008,width_profile);
 float ember=(.72*exp(-26.*cross_section*cross_section)+.28*exp(-6.*cross_section*cross_section))*width_profile;
 vec3 filament=mix(vec3(.89,.12,.025),vec3(1.,.69,.29),exp(-110.*cross_section*cross_section));
 filament=mix(filament,vec3(1.,.9,.62),.70*exp(-pow((UV.x-.84)/.085,2.)));
 float coverage=mix(ember,pelt,form);
 vec3 color=mix(filament*ember,rgb*pelt,form)/max(.0001,coverage);
 COLOR=vec4(color,coverage*opacity*mix(1.35,1.,form));
}
