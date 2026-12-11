shader_type canvas_item;
uniform vec2 dimensions;
uniform vec2 radius;
uniform float sigma;
uniform float opacity;
void fragment() {
	vec2 p=abs((UV-0.5)*dimensions);
	float k0=length(p/radius);
	float k1=length(p/(radius*radius));
	float distance_to_edge=k1>0.00001?k0*(k0-1.0)/k1:-min(radius.x,radius.y);
	float a=1.0-smoothstep(-2.0*sigma,2.0*sigma,distance_to_edge);
	COLOR=vec4(vec3(15.0,23.0,17.0)/255.0,opacity*a);
}
