shader_type canvas_item;
uniform float completion = 0.;
void fragment(){
	float edge = UV.y + .037*sin(UV.x*17.0) + .021*sin(UV.x*53.) + .012*sin(UV.x*126.);
	float t = edge - mix(1.12,-.13,completion);
	COLOR.a *= smoothstep(-.045,.036,t);
	COLOR.rgb += vec3(.24,.13,.028)*(1.-smoothstep(0.,.08,abs(t)));
}
