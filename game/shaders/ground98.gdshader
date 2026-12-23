shader_type canvas_item;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 float a=texture(TEXTURE,UV).r;
 COLOR=vec4(vec3(.176,.082,.027),a)*tint;
}
