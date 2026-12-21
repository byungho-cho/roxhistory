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
// Regional influence in land coordinates. Never run this layer on the peninsula or in the village.
uniform vec2 hold_a;
uniform vec2 hold_b;
uniform vec2 hold_c;
uniform vec2 reach;
uniform vec2 pact;
uniform float border_strength=0.;
uniform float river_enemy=0.;
float rim_blend(float a,float b){
 float h=max(0.,24.-abs(a-b));
 return min(a,b)-h*h/96.;
}
float valley(vec2 x,vec2 a,vec2 b,float front){
 vec2 ab=b-a;
 float t=clamp(dot(x-a,ab)/max(dot(ab,ab),1.),0.,1.);
 return length(x-a-ab*t)-mix(37.,68.,abs(2.*t-1.))+max(t-front,0.)*length(ab)*1.8+(1.-smoothstep(.0,.23,front))*95.;
}
vec3 marches(vec3 land,vec2 uv,float light){
 vec2 measure=vec2(960.,645.);
 vec2 q=uv*measure;
 // Coastline ripple remains fixed to map space.
 vec2 r=q+vec2(7.*sin(q.y*.064)+2.4*sin(q.y*.18)+.8*sin(q.y*.41),6.*sin(q.x*.086)+2.8*sin(q.x*.16+q.y*.14)+.92*sin(q.x*.39));
 vec2 a=hold_a*measure;
 vec2 b=hold_b*measure;
 vec2 c=hold_c*measure;
 vec2 core=home*land_scale+land_center-.5*land_scale;
 vec2 h=core*measure;
 float d0=length(r-h)-86.;
 float da=length(r-a)-76.;
 float db=length(r-b)-75.;
 float dc=length(r-c)-68.;
 float friend_d=d0;
 vec2 ally=pact.x>.5?a:b;
 if(open && reach.x>.001){
  float shell=length(r-ally)-79.*reach.x;
  friend_d=rim_blend(d0,rim_blend(shell,valley(r,h,ally,reach.x)));
  if(reach.y>.001){
   friend_d=rim_blend(friend_d,rim_blend(length(r-c)-72.*reach.y,valley(r,ally,c,reach.y)));
  }
 }
 float rival=min(da+pact.x*86.,db+pact.y*86.);
 if(open){rival=min(rival,dc+80.*(1.-river_enemy));}
 float d=friend_d;
 float foe=max(rival,7.-d);
 float px=clamp(land_scale.x*measure.x/view.x,.29,1.4);
 float edge_width=1.35*px;
 float glow=1.-smoothstep(0.,12.,abs(d));
 float fill=(1.-smoothstep(-22.,3.,d))*.087+glow*.145;
 vec3 paper=mix(land,vec3(.03,.41,.54),fill);
 paper=mix(paper,vec3(.016,.22,.28),.59*(1.-smoothstep(edge_width,edge_width+1.4*px,abs(d))));
 paper=mix(paper,vec3(.64,.98,.94),.68*(1.-smoothstep(.3*px,1.24*px,abs(d+.65*px))));
 paper=mix(paper,vec3(1.,.92,.59),light*.59*(1.-smoothstep(.0,5.,abs(d))));
 float danger=(1.-smoothstep(-12.,2.,foe))*.073+.115*(1.-smoothstep(.0,9.,abs(foe)));
 paper=mix(paper,vec3(.93,.24,.073),danger);
 paper=mix(paper,vec3(.49,.165,.085),.65*(1.-smoothstep(.45*px,1.72*px,abs(foe))));
 paper=mix(paper,vec3(1.,.72,.43),.66*(1.-smoothstep(.25*px,1.15*px,abs(foe+px))));
 return mix(land,paper,border_strength);
}
uniform float conquest_glint=0.;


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
 if(border_strength>.001){scene=marches(scene,p,conquest_glint);}
 COLOR=vec4(scene,blend);
}
