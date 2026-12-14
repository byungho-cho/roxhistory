shader_type canvas_item;
render_mode unshaded;
// Both coordinates are local to the overlay, independent of viewport scaling.
uniform vec2 focus;
uniform vec2 radius;
varying vec2 local_point;
void vertex(){
	local_point = VERTEX;
}
void fragment(){
	float d = length((local_point-focus)/max(radius,vec2(1.0)));
	float shade = smoothstep(0.80,1.58,d);
	COLOR = vec4(0.035,0.061,0.064,0.23*shade);
}
