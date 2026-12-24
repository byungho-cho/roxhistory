shader_type canvas_item;
render_mode unshaded;
uniform sampler2D local_map : source_color,filter_linear;
uniform sampler2D influence : source_color,filter_linear_mipmap,repeat_disable;
uniform int period;
uniform int scene_mode;
uniform float aspect = 1.7778;
uniform int chosen=-1;
uniform float sweep=2.;
float area_mask(vec4 src){
 if(chosen==0)return smoothstep(.025,.38,src.a);
 float power=src.r-src.b;
 if(chosen==1)power=min(src.r-src.g,src.r-src.b);
 if(chosen==2)power=min(src.b-src.r,src.g-src.r);
 if(chosen==3)power=min(src.g-src.b,src.r-src.b);
 return smoothstep(.07,.26,power)*smoothstep(.02,.37,src.a);
}
vec3 frontier(vec3 base_color, vec2 st, vec2 z,vec4 here){
 float center=area_mask(here);
 if(center<.04)return base_color;
 // Reject narrow interior cuts. A border must separate the same two sides at two radii.
 vec2 d=vec2(2.7)/vec2(textureSize(influence,0));
 float lod=chosen==0?0.:1.5;
 vec2 x=vec2(d.x,0.),y=vec2(0.,d.y);
 vec2 near1=vec2(area_mask(textureLod(influence,st+x,lod))-area_mask(textureLod(influence,st-x,lod)),
                 area_mask(textureLod(influence,st+y,lod))-area_mask(textureLod(influence,st-y,lod)));
 vec2 far1=vec2(area_mask(textureLod(influence,st+4.*x,lod))-area_mask(textureLod(influence,st-4.*x,lod)),
                area_mask(textureLod(influence,st+4.*y,lod))-area_mask(textureLod(influence,st-4.*y,lod)));
 float edge=smoothstep(.13,.9,dot(near1,far1))*center;
 float u=(z.x+.43*z.y-(chosen==0?700.:chosen==1?940.:chosen==2?1250.:1410.))/(chosen==0?850.:chosen==1?710.:380.);
 float k=1.-smoothstep(.02,.27,abs(u-(1.63*sweep-.26)));
 float intensity=smoothstep(0.,.15,sweep)*(1.-smoothstep(.68,1.,sweep));
 return base_color+vec3(1.,.78,.35)*intensity*(min(edge,1.)*(.18+.59*k)+.09*k*center);
}

varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec2 p=UV;
 if(scene_mode==2)p=(p-.5)*2.+.5;
 if(scene_mode==1)p.y=(p.y-.5)*max(1.,1.7778/aspect)+.5;
 p.x=(p.x-.5)*max(1.,aspect*.5625)+.5;
 vec2 m=(p-vec2(.5,.5))*vec2(.70,.931)+vec2(.61,.5);
 if(scene_mode==1)m=(p-vec2(.63,.43))*.665+vec2(.63,.61);
 vec3 base=texture(TEXTURE,clamp(m,vec2(.0),vec2(.999))).rgb;
 float shore=smoothstep(-.08,.22,base.g-base.b);
 vec2 loc=(m-vec2(.526,.53))*vec2(3.1,2.44);
 vec3 detail=texture(local_map,fract(loc)).rgb;
 float grain=dot(detail,vec3(.23,.62,.15))-dot(texture(local_map,fract(loc+vec2(.003,.004))).rgb,vec3(.23,.62,.15));
 vec3 sand=mix(vec3(.085,.32,.185),vec3(.78,.87,.357),smoothstep(.28,.97,base.g));
 vec3 sea=mix(vec3(.012,.124,.249),vec3(.025,.558,.71),smoothstep(.27,.88,base.g));
 vec3 c=mix(sea,sand,shore);
 c+=vec3(.11,.115,.071)*grain*(.2+shore);
 c+=vec3(.42,.35,.15)*4.*shore*(1.-shore);
 vec2 z=m*vec2(1920.,1080.);
 vec4 ink=texture(influence,period==2?(z-vec2(718.,0.))/vec2(918.,964.):m);
 if(period==2&&(z.x<718.||z.x>1635.||z.y>963.))ink.a=0.;
 if(period>=3){
   float edge=0.;
   vec3 tone=vec3(.92,.47,.16);
   float peninsula=smoothstep(951.,1060.,z.x)*(1.-smoothstep(1380.,1420.,z.x))*smoothstep(282.,391.,z.y)*(1.-smoothstep(903.,990.,z.y));
   if(period==3){
    edge=max(smoothstep(474.,547.,z.y)*peninsula,(1.-smoothstep(322.,489.,z.y))*smoothstep(1030.,1230.,z.x)*(1.-smoothstep(1540.,1690.,z.x)));
    tone=mix(vec3(.12,.7,.73),vec3(.95,.6,.12),smoothstep(435.,532.,z.y));
   }else if(period==4){edge=peninsula*smoothstep(375.,465.,z.y);tone=vec3(.1,.65,.58);}
   else if(period==5){edge=peninsula;tone=vec3(.89,.24,.16);}
   else{edge=peninsula*smoothstep(525.,579.,z.y+21.*sin(z.x*.018));tone=vec3(.22,.52,.93);}
   ink=vec4(tone,edge*shore*.8);
 }
 if(period<=2)ink.a*=smoothstep(.18,.9,shore);
 if(period>0)c=mix(c,ink.rgb*(.62+.59*c.g),min(1.,1.2*ink.a));
 if(chosen>=0 && sweep<1. && (period==1 || (z.x>718. && z.x<1635. && z.y<963.))){
   vec2 st=period==2?(z-vec2(718.,0.))/vec2(918.,964.):m;
   c=frontier(c,st,z,ink);
 }
 float side=smoothstep(.18,.57,abs(p.x-.5));
 c*=1.-.52*side;
 if(scene_mode==3)c=mix(c,vec3(.021,.077,.109),.91*(1.-smoothstep(.24,.57,p.x)));
 if(scene_mode==1){
   c=mix(c,vec3(.026,.101,.14),.93*(1.-smoothstep(.28,.565,p.x)));
   c=mix(c,vec3(.018,.069,.097),.95*smoothstep(.59,.855,p.y));
   c*=1.-.35*(1.-smoothstep(.0,.22,p.y));
 }else c*=1.-.37*smoothstep(.3,.54,abs(p.y-.5));
 if(scene_mode==2)c*=1.-.89*smoothstep(.46,.535,abs(p.y-.5));
 if(scene_mode==2||scene_mode==1)c=mix(c,vec3(.018,.069,.097),smoothstep(.5,.539,abs(p.y-.5)));
 COLOR=vec4(c,1.)*tint;
}
