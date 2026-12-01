shader_type canvas_item;
render_mode unshaded;
uniform float age = 0.;
uniform vec2 travel = vec2(-1., 0.);

float stroke(vec2 p, vec2 axis, float reach, float width, float bow, float t) {
	float open = 1. - pow(1. - t, 4.);
	float tip = mix(reach * .38, reach, open);
	float tail = mix(1.5, reach * .88, smoothstep(.20, 1., t));
	float x = dot(p, axis);
	float u = clamp((x - tail) / (tip - tail), 0., 1.);
	float along = clamp(x / reach, 0., 1.);
	float middle = bow * along * (1. - along) * 4.;
	float y = dot(p, vec2(-axis.y, axis.x)) - middle;
	float radius = width * pow(max(0.,sin(u * 3.14159)), .68) * mix(1.15,.58,u);
	float distance_from_edge = max(abs(y) - radius, max(tail - x, x - tip));
	return 1. - smoothstep(-.35, .65, distance_from_edge);
}
void fragment() {
	vec2 p = (UV - .5) * vec2(120.,90.);
	float t = clamp(age / .19, 0., 1.);
	vec2 side = vec2(-travel.y, travel.x);
	float spread = mix(.70, 1., smoothstep(0.,.4,t));
	float short_mark = stroke(p-side, normalize(travel + side*.38*spread), 22., 2.65, 2.0, t);
	float long_mark = stroke(p+side, normalize(travel - side*.23*spread), 32., 1.65,-1.8, t);
	float fade = 1.-smoothstep(.48,1.,t);
	vec3 chalk = mix(vec3(.75,.79,.80),vec3(.96,.96,.93),max(short_mark,long_mark));
	COLOR = vec4(chalk, max(short_mark,long_mark)*fade);
}
