shader_type canvas_item;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 float a=texture(TEXTURE,UV).r;
 float contact=smoothstep(.02,.72,a);
 vec3 earth=mix(vec3(.33,.174,.076),vec3(.177,.086,.045),contact);
 COLOR=vec4(earth,a*(.89+.19*contact))*tint;
}
