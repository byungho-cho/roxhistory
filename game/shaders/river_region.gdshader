shader_type canvas_item;
uniform sampler2D art: source_color,filter_linear;
uniform sampler2D relief: source_color, filter_linear, repeat_disable;
uniform vec2 locality;
uniform vec2 destination;
uniform float focus=0.;
uniform bool coastal=false;
uniform float ratio;
uniform float regional;
uniform bool open=false;
uniform sampler2D grass: source_color, filter_linear;
uniform vec2 land_center;
uniform vec2 land_scale;
uniform vec2 origin;
uniform vec2 view;
uniform vec2 home;
uniform float unit;
uniform float bridge=1.;
void fragment(){
 vec2 p=land_center+(UV-.5)*land_scale;
 float n=sin(p.y*31.+sin(p.x*27.))*.021+sin(p.x*54.+sin(p.y*33.))*.014;
 float d=length((p-vec2(.44,.5))*vec2(1.1,.94));
 if(open){d=min(d,length((p-vec2(.72,.5))*vec2(1.,1.4))+.1);}
 float fog=smoothstep(.25,.45,d+n);
 // Turn the outer mountain fringe back into the mist instead of stretching edge pixels.
 vec2 rim=abs(p-.5)-.5;
 vec2 terrain_uv=p-sign(p-.5)*max(rim,vec2(0.))*(1.85+n*3.);
 vec3 c=texture(art,clamp(terrain_uv,vec2(.001),vec2(.999))).rgb;
 vec2 local=(UV-home)*view/unit;
 vec2 turf=(origin+local+vec2(2896.,1885.))/vec2(8192.,5120.);
 float radius=length(local*vec2(0.82,1.18));
 float patch=1.-smoothstep(510.,2150.,radius+n*2500.);
 vec3 outer=mix(c,vec3(.24,.34,.34)+c*.28,fog*.94);
 vec3 field=texture(grass,turf).rgb;
 // Match the surrounding meadow as the camera rises, retaining river and cliff tones.
 float green=smoothstep(-.02,.09,outer.g-outer.b)*(1.-fog);
 outer=mix(outer,outer*vec3(1.07,1.17,.86),green);
 field=mix(field,field*vec3(.89,.91,1.04),smoothstep(.35,1.,bridge));
 float edge=length((UV-home)*vec2(1.,.85));
 float blend=smoothstep(.14,.55,bridge+min(.22,edge*.31));
 // Let the real terrain show through the first part of the lift.
 float distance_weight=smoothstep(.52,.98,bridge)*smoothstep(.24,.85,regional);
 vec2 ground=(UV-home)*view/max(sqrt(unit/.085),.1);
 float yard=length(ground*vec2(.88,1.5));
 float lawn=1.-smoothstep(60.,158.,yard+n*340.);
 field=mix(field,field*vec3(.84,.93,.78),distance_weight*(1.-lawn));
 float earth=1.-smoothstep(32.,70.,yard+n*310.);
 field=mix(field,vec3(.78,.58,.28)*(.90+field.r*.24),earth*.87*distance_weight);
 vec3 scene=mix(outer,field,patch*mix(.96,.59,distance_weight*(1.-lawn)));
 // Low haze at the edge of the glade; the village footprint stays clear.
 float bank=smoothstep(.16,.44,bridge)*(1.-smoothstep(.55,.92,bridge));
 scene=mix(scene,vec3(.96,.94,.75),bank*smoothstep(.19,.65,edge+n)*.23);
 if(regional<1.){
  vec2 point=locality+(UV-home)*view/ratio;
  point=mix(point,destination+(UV-.5)*view*.36,focus);
  vec2 geo=point/vec2(1600.,900.);
  vec2 wrapped=1.-abs(mod(geo,2.)-1.);
  vec3 land=texture(relief,wrapped).rgb*vec3(.89,.915,.935);
  float fog_edge=smoothstep(.34,.505,max(abs(geo.x-.5),abs(geo.y-.5)));
  land=mix(land,vec3(.09,.20,.23),fog_edge*.98*smoothstep(.09,.24,unit/.085));
  float border=max(abs(p.x-.5),abs(p.y-.5));
  float mask=1.-smoothstep(.28,.50,border+n*.3);
  scene=mix(land,scene,smoothstep(.04,.78,regional)*mix(mask,1.,smoothstep(.82,1.,regional)));
 }
 if(focus>.22){
  vec2 area=(UV-.5)*view/max(view.x,view.y*2.);
  vec2 uv=.5+area*vec2(1.,2.)*(1.22-.22*focus);
  vec3 plain=texture(art,1.-abs(mod(uv,2.)-1.)).rgb;
  vec2 q=(UV-.5)*view*(1.22-.22*focus)/(.117+min(view.x/960.,view.y/540.));
  float grain=(plain.r-.51)*60.;
  if(coastal){
   float bank=q.y-57.+.25*q.x+14.*sin(q.x*.017)+8.*sin(q.x*.036)+grain;
   vec3 sand=vec3(.93,.77,.50)+grain*.014;
   vec3 sea=texture(relief,vec2(.84,.49)+q*vec2(.00013,.00048)).rgb;
   vec3 water=mix(vec3(.12,.60,.56)+sea*.33,sea*vec3(.87,1.42,1.06),smoothstep(0.,175.,bank));
   float foam=1.-smoothstep(0.,5.,abs(bank-8.+grain*.45));
   plain=mix(plain,sand,smoothstep(-46.,-7.,bank));
   plain=mix(plain,water,smoothstep(-4.,6.,bank));
   plain=mix(plain,vec3(.94,1.,.95),foam*.68);
  }else{
   float yard=length(q*vec2(.76,1.5))+grain*2.;
   plain=mix(plain,plain*vec3(1.43,1.01,.79),1.-smoothstep(58.,217.,yard));
  }
  scene=mix(scene,plain,smoothstep(.22,1.,focus));
 }
 COLOR=vec4(scene,blend);
}
