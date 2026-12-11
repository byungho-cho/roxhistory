shader_type spatial;
render_mode unshaded,cull_back;
uniform sampler2D color_map:source_color,filter_linear_mipmap_anisotropic;
varying vec3 surface_normal;
varying vec3 bind_pos;
varying float body_weight;
void vertex(){bind_pos=VERTEX;body_weight=COLOR.r;surface_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
vec3 simplified_color(vec2 uv){
 vec2 px=2.0/vec2(textureSize(color_map,0));
 vec3 raw=texture(color_map,uv).rgb;
 vec3 c=raw*.4;
 c+=(texture(color_map,uv+vec2(px.x,0.)).rgb+texture(color_map,uv-vec2(px.x,0.)).rgb+texture(color_map,uv+vec2(0.,px.y)).rgb+texture(color_map,uv-vec2(0.,px.y)).rgb)*.15;
 float l=dot(c,vec3(.2126,.7152,.0722));
 float skin=smoothstep(.49,.65,c.r)*smoothstep(.105,.20,c.r-c.g)*(1.-smoothstep(.29,.43,c.g-c.b));
 float ivory=smoothstep(.58,.76,min(c.r,c.g))*(1.-smoothstep(.14,.23,c.r-c.g));
 vec3 leather=vec3(.40,.205,.105);
 vec3 flesh=vec3(1.,.71,.49);
 vec3 fur=vec3(.98,.90,.73);
 vec3 hair=vec3(.17,.075,.037);
 // Broad color blocks; retain only one restrained form-shadow level.
 float plane=mix(.94,1.,smoothstep(-.12,.15,dot(normalize(surface_normal),normalize(vec3(-.4,.8,.6)))));
 vec3 result=mix(leather,hair,1.-smoothstep(.13,.24,l));
 result=mix(result,flesh,skin);
 result=mix(result,fur,ivory);
 // The garment is a continuous brown surface, including the old hand-shaped stain.
 float skirt=smoothstep(.55,.90,body_weight)*smoothstep(.60,.66,bind_pos.y)*(1.-smoothstep(1.08,1.12,bind_pos.y));
 result=mix(result,leather,skirt);
 // Preserve facial landmarks while simplifying hair and facial shading.
 float head=smoothstep(1.43,1.51,bind_pos.y);
 float darkhair=(1.-smoothstep(.20,.31,l))*head;
 result=mix(result,hair,darkhair);
 float face_detail=head*(1.-smoothstep(.12,.19,l))*skin;
 result=mix(result,raw,face_detail*.65);
 // Leg wraps remain light; dark crevices become warm leather rather than black noise.
 float leg=1.-smoothstep(.61,.66,bind_pos.y);
 result=mix(result,mix(vec3(.26,.125,.065),fur,smoothstep(.37,.64,l)),leg*(1.-skin));
 float wraps=smoothstep(.19,.24,bind_pos.y)*(1.-smoothstep(.59,.65,bind_pos.y))*smoothstep(.6,.9,body_weight);
 result=mix(result,mix(vec3(.78,.65,.47),fur,smoothstep(.27,.48,l)),wraps);
 return clamp(result*plane,vec3(0.),vec3(1.));
}


void fragment(){
 vec2 px=1.2/vec2(textureSize(color_map,0));
 vec3 c=texture(color_map,UV).rgb*.6;
 c+=(texture(color_map,UV+vec2(px.x,0.)).rgb+texture(color_map,UV-vec2(px.x,0.)).rgb+texture(color_map,UV+vec2(0.,px.y)).rgb+texture(color_map,UV-vec2(0.,px.y)).rgb)*.1;
 float l=dot(c,vec3(.2126,.7152,.0722));
 float skin=smoothstep(.55,.72,c.r)*smoothstep(.13,.23,c.r-c.g)*(1.-smoothstep(.28,.40,c.g-c.b));
 float ivory=smoothstep(.63,.80,min(c.r,c.g))*(1.-smoothstep(.13,.25,c.r-c.g));
 float brown=smoothstep(.13,.27,c.r)*(1.-smoothstep(.55,.73,c.r))*smoothstep(.055,.17,c.r-c.g)*(1.-skin)*(1.-ivory);
 c=mix(c,vec3(1.,.69,.46)*clamp(.97+(l-.6)*.15,.92,1.03),skin*.82);
 c=mix(c,vec3(.37,.19,.105)*clamp(.95+(l-.3)*.30,.88,1.08),brown*.80);
 c=mix(c,vec3(.98,.90,.74)*clamp(.99+(l-.7)*.1,.95,1.02),ivory*.88);
 float skirt=smoothstep(.55,.90,body_weight)*smoothstep(.60,.65,bind_pos.y)*(1.-smoothstep(1.08,1.12,bind_pos.y));
 c=mix(c,vec3(.28,.13,.075),skirt*skin);
 float plane=.95+.05*smoothstep(-.25,.22,dot(normalize(surface_normal),normalize(vec3(-.4,.8,.6))));
 vec3 prior_color=clamp(c*plane,vec3(0.),vec3(1.));
 vec3 selected_color=simplified_color(UV);
 float pants_mask=smoothstep(.55,.90,body_weight)*smoothstep(.60,.66,bind_pos.y)*(1.-smoothstep(1.08,1.12,bind_pos.y));
 float hair_mask=smoothstep(1.43,1.51,bind_pos.y)*(1.-smoothstep(.20,.31,l));
 ALBEDO=mix(prior_color,selected_color,max(pants_mask,hair_mask));ROUGHNESS=1.;
}

