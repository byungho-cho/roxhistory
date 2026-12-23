shader_type canvas_item;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 float a=texture(TEXTURE,UV).r;
 // Offset a soft skirt on the ground only. Clamp reads inside the current atlas frame.
 vec2 frame=vec2(256.,112.)*TEXTURE_PIXEL_SIZE;
 vec2 base=floor(UV/frame)*frame;
 vec2 offset=clamp(UV-TEXTURE_PIXEL_SIZE*vec2(2.7,1.6),base+TEXTURE_PIXEL_SIZE,base+frame-TEXTURE_PIXEL_SIZE);
 float penumbra=texture(TEXTURE,offset).r;
 float contact=smoothstep(.05,.66,a);
 float weight=a*(.80+.22*contact)+penumbra*.36*(1.-a);
 vec3 earth=mix(vec3(.382,.223,.105),vec3(.216,.117,.059),contact);
 COLOR=vec4(earth,min(weight,.88))*tint;
}
