shader_type canvas_item;
render_mode unshaded;
uniform sampler2D soil : source_color,filter_linear_mipmap;
varying vec2 land;
varying vec4 tint;
void vertex(){tint=COLOR;land=VERTEX*vec2(1.,1.8);}
vec2 mirror(vec2 p){return 1.-abs(fract(p)*2.-1.);}
float rand(vec2 p){
 vec3 x=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 x+=dot(x,x.yzx+33.33);return fract((x.x+x.y)*x.z);
}
void fragment(){
 vec3 art=texture(TEXTURE,UV).rgb;
 // Keep river, stones, and cliffs from the actual map registration.
 float mask=smoothstep(.005,.14,art.g-art.b)*smoothstep(-.46,-.28,art.g-art.r);
 vec2 shift=art.rg*43.+vec2(21.*sin(land.y*.0091+land.x*.005),20.*cos(land.x*.0081));
 vec2 u=mirror((land+shift)/vec2(566.,448.));
 vec2 v=mirror((mat2(vec2(.88,.475),vec2(-.475,.88))*land+vec2(67.,512.))/vec2(370.,326.));
 vec3 grain=texture(soil,vec2(.37,.397)+u*vec2(.242,.193)).rgb;
 vec3 dust=texture(soil,vec2(.392,.415)+v*vec2(.233,.165)).rgb;
 float variation=.5+.27*sin(land.x*.015+land.y*.009+shift.x*.037)+.19*cos(land.x*.007-land.y*.023+shift.y*.03);
 vec3 dirt=mix(grain,dust,variation);
 float h=dot(art,vec3(.44,.49,.07));
 vec3 base=vec3(.832,.668,.441)+vec3(.385,.38,.302)*(h-.54);
 vec3 c=base+.47*(dirt-vec3(.853,.616,.377))+.038*(variation-.5)+vec3(.012,.03,.017)*(dust.g-.55);
 float patch=smoothstep(.17,.86,variation*.5+dust.g*.5+(.56-grain.g)*.8);
 c+=vec3(.013,.038,.029)*(patch-.5)+vec3(.035,.023,.009)*(grain.r-dust.r);
 vec2 field=(land+shift*.44)/vec2(28.,26.);
 vec2 cell=floor(field);
 float k=rand(cell);
 vec2 q=fract(field)-.5-vec2(rand(cell+6.)-.5,k-.5)*.61;
 float radius=.039+.081*rand(cell-8.);
 float pick=smoothstep(.81,.932,rand(cell+35.))*smoothstep(.27,.58,rand(floor(cell/4.)));
 float nd=length(q*vec2(.83,1.1));
 c*=1.-.23*pick*(1.-smoothstep(radius,radius+.066,length(q-vec2(0.,.06))));
 c=mix(c,vec3(.744,.592,.412)+.20*(1.-smoothstep(-.092,.086,q.y+q.x*.2)),pick*(1.-smoothstep(radius-.032,radius+.037,nd)));
 COLOR=vec4(mix(art,c,mask),1.)*tint*vec4(1.,1.,1.,texture(TEXTURE,UV).a);
}
