shader_type canvas_item;
render_mode unshaded;
uniform bool victory;
uniform float sec;
uniform float axis;
uniform float height=540.;
uniform float width=960.;
float grain(vec2 p){
 vec3 f=fract(p.xyx*vec3(.1031,.103,.0973));f+=dot(f,f.yzx+33.33);
 return fract((f.x+f.y)*f.z);
}
float n(vec2 p){
 vec2 a=floor(p);vec2 u=fract(p);u=u*u*(3.-2.*u);
 return mix(mix(grain(a),grain(a+vec2(1.,0.)),u.x),mix(grain(a+vec2(0.,1.)),grain(a+1.),u.x),u.y);
}
float bell(float v){return exp(-v*v);}
float mountain(float x,float y,float seed){
 float h=n(vec2(x,seed))*.55+n(vec2(x*3.,seed+2.))*.25+n(vec2(x*9.,seed+4.))*.12+n(vec2(x*30.,seed+6.))*.055+n(vec2(x*90.,seed+8.))*.025;
 return smoothstep(.0,.012,h-y);
}
void fragment(){
 vec2 uv=UV;
 vec2 p=(uv-vec2(axis,.5))*vec2(width/height,1.);
 float dust=grain(floor(uv*vec2(width,height)*1.8));
 float wash=n(p*vec2(7.,6.))*.63+n(p*vec2(19.,28.))*.29+n(p*vec2(93.,56.))*.08;
 float brush=uv.x+.036*(wash-.5)+.011*(n(uv*vec2(13.,74.))-.5);
 float sheet=smoothstep(.275,.641,brush-.028*uv.y);
 vec3 base=victory?vec3(.025,.082,.107):vec3(.03,.048,.084);
 vec3 high=victory?vec3(.13,.235,.23):vec3(.16,.218,.298);
 vec3 rim=victory?vec3(1.,.61,.18):vec3(.34,.62,.93);
 float focus=length((uv-vec2(.304,.468))*vec2(1.77,1.));
 float shade=1.-bell(focus/.52);
 float t=min(12.,sec);
 float haze=n(vec2(p.x*5.-t*.11,p.y*11.));
 float halo=bell(length((p-vec2(0.,-.235))*vec2(1.,1.26))/.26);
 float sun=bell(length((p-vec2(0.,-.235))*vec2(1.,1.12))/.162);
 float density=smoothstep(.41,.97,uv.y+(haze-.5)*.12-p.x*.33);
 vec3 col=base+high*(.13+.37*wash+halo*.44);
 col+=rim*(sun*.14+halo*.068)*(.65+.35*wash);
 float fog=bell((p.y-.25-.038*haze-.12*p.x)/.14);
 float x=p.x*2.9;
 float h=-p.y*3.+1.36-abs(p.x)*1.26;
 float far=mountain(x,h,36.);
 float mid=mountain(x+.5,h+.31,74.);
 float near=mountain(x+.1,h+.46,9.);
 col=mix(col,high*1.06,far*.6);
 col+=vec3(.061,.073,.069)*fog*(.3+haze);
 col=mix(col,high*.53,mid*.83);
 col=mix(col,base*.63,near*.84);
 float valley=bell((p.y-.333+.047*haze-.063*abs(p.x))/.057);
 col+=vec3(.051,.084,.114)*valley*haze;
 col*=1.-.42*smoothstep(.33,.55,abs(p.y));
 col+=(dust-.5)*.023+(wash-.5)*.04;
 float ray=uv.x+uv.y*.226+.014*sin(t*.61);
 float beams=bell((ray-.342)/.061)+.46*bell((ray-.228)/.018)+.27*bell((ray-.407)/.015)+.29*bell((ray-.475)/.043);
 vec3 dark=victory?vec3(.105,.049,.021):vec3(.023,.064,.124);
 float pulse=victory?.15*bell((sec-2.93)/.27):.0;
 vec3 left=dark+rim*(1.-shade)*((victory?.52:.32)+.24*haze+pulse);
 left+=rim*beams*(1.-uv.y)*(victory?.66:.22);
 float a=mix((victory?.32:.53)+.45*shade,.985,sheet);
 a+=.18*smoothstep(.84,1.,uv.y)*(1.-sheet);
 float sit=smoothstep(2.35,2.81,t);
 float breath=bell((t-2.74)/.32);
 left*=1.-.135*sit;
 left+=vec3(.117,.128,.14)*bell(length((uv-vec2(.307,.552+.115*sit))*vec2(1.75,1.))/.234)*(.67+.3*breath);
 col+=vec3(.044,.072,.094)*bell((t-2.79)/.53)*bell((p.y-.072)/.14);
 vec3 paint=mix(left,col,sheet);
 COLOR=vec4(paint,clamp(a,0.,1.));
}
