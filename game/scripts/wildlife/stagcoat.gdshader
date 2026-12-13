shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D coat_texture : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 original_color : source_color=vec4(1.);
uniform bool use_map=true;
uniform float spot_strength=0.;
uniform vec3 horn_color=vec3(.98,.94,.84);
varying vec4 rest_region;
varying vec3 world_normal;
void vertex(){rest_region=CUSTOM0;world_normal=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 // Texture is used for feature/colour boundaries only, never as baked fur shading.
 vec3 raw=(use_map?texture(coat_texture,UV).rgb:vec3(1.))*original_color.rgb;
 float hi=max(raw.r,max(raw.g,raw.b));float lo=min(raw.r,min(raw.g,raw.b));
 float sat=(hi-lo)/max(hi,.001);
 float torso=smoothstep(.08,.48,rest_region.r);
 float horn=clamp(rest_region.a,0.,1.);
 float feet=1.-smoothstep(.04,.085,rest_region.g);
 float pale=smoothstep(.40,.78,hi)*(1.-smoothstep(.29,.64,sat));
 float dark=1.-smoothstep(.13,.43,hi);
 float key=dot(normalize(world_normal),normalize(vec3(-.42,.84,.45)));
 float back=smoothstep(.27,.52,rest_region.g)*torso;
 vec3 chestnut=mix(vec3(.29,.083,.036),vec3(.68,.255,.079),smoothstep(.14,.83,hi));
 chestnut*=1.-.16*back;
 chestnut*=1.-.26*smoothstep(.37,.54,rest_region.g)*(1.-smoothstep(.56,.69,rest_region.g))*smoothstep(.22,.4,rest_region.b);
 pale*=1.-.32*back;
 vec3 fur=mix(chestnut,vec3(1.,.91,.715),pale);
 fur=mix(fur,vec3(.053,.023,.017),dark);
 fur=mix(fur,vec3(.15,.066,.039),feet);
 fur=mix(fur,mix(vec3(.205,.084,.036),vec3(.84,.54,.24),smoothstep(.78,1.04,rest_region.g)),horn);
 float shade=.70+.20*smoothstep(-.25,.10,key)+.10*smoothstep(.44,.96,key);
 float rim=pow(1.-max(0.,dot(NORMAL,VIEW)),3.)*smoothstep(.08,.75,key);
 ALBEDO=fur*shade+rim*vec3(.20,.128,.053);ROUGHNESS=1.;
}
