shader_type canvas_item;
render_mode unshaded;
uniform sampler2D old_lands:source_color,filter_linear;
uniform sampler2D new_lands:source_color,filter_linear;
uniform vec2 weight;
uniform float era_time:hint_range(0.,1.);
uniform float blend:hint_range(0.,1.);
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 vec4 stone=texture(TEXTURE,UV);
 vec3 c=stone.rgb;
 // Exclude deep blue seas, light surf, rock and snow from the forest grade.
 float chlorophyll=smoothstep(.025,.27,c.g-c.b)*smoothstep(-.14,.07,c.g-c.r);
 float plain=smoothstep(.46,.87,c.g);
 float jade=era_time*(1.0-.32*plain);
 c+=chlorophyll*jade*vec3(-.165,.006,.162);
 c+=chlorophyll*era_time*(1.-plain)*vec3(-.03,-.014,.018);
 vec4 a=texture(old_lands,UV);
 vec4 b=texture(new_lands,UV);
 // Cross-blend two territory pigments without darkening shared areas twice.
 vec2 k=weight*vec2(a.a,b.a)*vec2(1.-blend,blend)*.91;
 vec3 pigment=a.rgb*k.x+b.rgb*k.y;
 float total=k.x+k.y;
 vec3 mapped=c*(1.-total)+pigment;
 mapped+=total*.18*(c-dot(c,vec3(.25,.62,.13)));
 COLOR=vec4(mix(mapped,vec3(.047,.157,.149),.055),stone.a)*tint;
}
