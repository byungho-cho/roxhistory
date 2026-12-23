shader_type canvas_item;
#include "res://shaders/earth_contact92.gdshaderinc"
varying vec4 tint92;
void vertex() { tint92=COLOR; }
void fragment() { COLOR=earth_contact(texture(TEXTURE,UV),UV)*tint92; }
