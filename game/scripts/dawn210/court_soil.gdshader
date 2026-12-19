shader_type canvas_item;
render_mode unshaded;
uniform sampler2D earth : source_color, filter_linear_mipmap;
uniform vec2 field_size;
uniform vec2 field_origin;
float hash(vec2 x){
 vec3 a=fract(x.xyx*vec3(.1031,.1030,.0973));
 a+=dot(a,a.yzx+33.33);
 return fract((a.x+a.y)*a.z);
}
float n(vec2 x){
 vec2 i=floor(x), f=fract(x);f=f*f*(3.-2.*f);
 return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
 float opacity_in=COLOR.a;
 float mask=texture(TEXTURE,UV).r;
 if(mask<.025){ discard; }
 vec2 p=field_origin+UV*field_size;
 vec2 g=p*vec2(1.,1.84);
 float low=n(g*.043);
 float med=n(g*.117);
 float fine=n(g*.31);
 float tooth=n(g*vec2(.59,.81));
 float d=mask+(low-.5)*.29+(med-.5)*.22+(fine-.5)*.16+(tooth-.5)*.11;
 float opacity=smoothstep(.12,.72,d)*smoothstep(0.,.18,mask);
 float worn=smoothstep(.49,.95,d);
 vec2 st=p+vec2(low,med)*7.;
 vec2 tile=1.-abs(fract(st/vec2(260.,126.))*2.-1.);
 vec3 soil=texture(earth,vec2(.316,.331)+tile*vec2(.365,.302)).rgb;
 float dust=n(g*.021);
 soil=mix(soil,vec3(.91,.685,.424),.17);
 soil*=vec3(.96,.96,.93)*(.92+.105*dust+.045*med+.035*fine);
 soil=mix(soil*vec3(.83,.82,.72),soil,smoothstep(.25,.75,d));
 soil+=vec3(.021,.03,.016)*worn;
 float moss=(1.-smoothstep(.28,.53,d))*smoothstep(.32,.72,fine+.14*(med-.5));
 soil=mix(soil,vec3(.535,.546,.133),moss*.8);
 // Irregular gravel at the shoulders. Track details in world space.
 vec2 field=g/vec2(14.,12.);
 vec2 cell=floor(field);
 float stone=hash(cell+47.);
 vec2 drift=vec2(hash(cell+7.),hash(cell+9.))-.5;
 vec2 u=(fract(field)-.5-drift*.42)*vec2(.90,1.18);
 float radius=.045+.136*hash(cell-5.);
 float edge=length(u)*(1.+.13*(fine-.5));
 float pick=smoothstep(.66,.75,stone)*(1.-smoothstep(.58,.97,d)) * smoothstep(.12,.49,d);
 vec3 pebble=mix(vec3(.56,.35,.15),vec3(1.,.834,.568),smoothstep(-.07,.1,-u.y-u.x*.33));
 soil=mix(soil,soil*.66,pick*(1.-smoothstep(radius,radius+.095,length(u-vec2(.008,.067)))));
 soil=mix(soil,pebble,pick*(1.-smoothstep(radius-.044,radius+.04,edge)));
 COLOR=vec4(soil,opacity*opacity_in);
}
