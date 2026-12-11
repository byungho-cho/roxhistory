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
 float cream=smoothstep(.48,.70,hi)*(1.-smoothstep(.42,.67,sat));
 float upper_coat=torso*smoothstep(.32,.43,rest_region.g);
 cream*=1.-upper_coat;
 float antler=clamp(rest_region.a,0.,1.);
 float hoof=1.-smoothstep(.045,.075,rest_region.g);
 float facial_detail=(1.-torso)*(1.-antler)*(1.-hoof)*smoothstep(.36,.45,rest_region.g);
 float eye_nose=(1.-smoothstep(.22,.42,hi))*facial_detail;
 vec3 golden_orange=vec3(.89,.535,.155);
 vec3 pale_cream=vec3(1.,.91,.71);
 vec3 horn=horn_color;
 vec3 dark_brown=vec3(.25,.145,.085);
 vec3 pigment=mix(golden_orange,pale_cream,cream);
 pigment=mix(pigment,horn,antler);
 pigment=mix(pigment,dark_brown,hoof*.97);
 pigment=mix(pigment,vec3(.12,.075,.045),eye_nose*.98);
 // One broad cartoon shadow. No noisy normal map, specular, or inherited texture tone.
 float facing=dot(normalize(world_normal),normalize(vec3(-.4,.8,.6)));
 float shade=mix(.86,1.,smoothstep(-.10,.13,facing));
 shade=mix(shade,.94+.06*smoothstep(-.1,.13,facing),cream);
 ALBEDO=pigment*shade;ROUGHNESS=1.;
}





