shader_type spatial;
render_mode diffuse_burley, specular_disabled, cull_disabled;
uniform sampler2D coat_texture : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 original_color : source_color = vec4(1.0);
uniform bool use_map = true;
vec3 to_srgb(vec3 c){return mix(c*12.92,1.055*pow(max(c,vec3(.00001)),vec3(1.0/2.4))-.055,step(vec3(.0031308),c));}
void fragment(){
 vec2 step_uv=vec2(1.5)/vec2(textureSize(coat_texture,0));
 vec3 center=texture(coat_texture,UV).rgb;
 vec3 soft=(texture(coat_texture,UV+step_uv).rgb+texture(coat_texture,UV-step_uv).rgb+texture(coat_texture,UV+vec2(step_uv.x,-step_uv.y)).rgb+texture(coat_texture,UV+vec2(-step_uv.x,step_uv.y)).rgb)*.25;
 float edge=length(center-soft);
 vec3 raw=(use_map?mix(center,soft,.65*(1.-smoothstep(.025,.11,edge))):vec3(1.))*original_color.rgb;
 vec3 rgb=to_srgb(raw);float hi=max(max(rgb.r,rgb.g),rgb.b);float lo=min(min(rgb.r,rgb.g),rgb.b);float sat=(hi-lo)/max(hi,.001);
 float warm=smoothstep(.015,.09,rgb.r-rgb.b)*smoothstep(.02,.10,rgb.g-rgb.b);
 float coat=warm*smoothstep(.35,.66,sat)*smoothstep(.16,.32,hi);
 float cream=smoothstep(.50,.78,hi)*(1.-smoothstep(.40,.65,sat));
 float detail=mix(.94,1.065,smoothstep(.30,.94,hi));
 vec3 chestnut=vec3(.285,.086,.030)*detail;
 vec3 ivory=vec3(.72,.56,.36)*mix(.9,1.04,smoothstep(.48,.95,hi));
 vec3 pigment=mix(raw,chestnut,coat*.96);
 pigment=mix(pigment,ivory,cream*.88);
 ALBEDO=clamp(pigment,vec3(0.),vec3(.95));ROUGHNESS=1.0;SPECULAR=0.0;
}
