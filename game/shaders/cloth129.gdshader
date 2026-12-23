shader_type canvas_item;
uniform float clarity=0.;
uniform float lift=0.;
void fragment(){
	vec4 tex=texture(TEXTURE,UV);
	float weave=sin(UV.x*733.)*sin(UV.y*646.)*.027;
	float lint=fract(sin(dot(floor(UV*vec2(355.,306.)),vec2(37.32,53.42)))*16749.)-.5;
	tex.rgb*=1.+weave+.063*lint;
	float hem=1.12-lift*1.30+0.065*cos(UV.x*6.283185);
	tex.a*=(1.-clarity)*(1.-smoothstep(hem-.055,hem+.045,UV.y));
	COLOR=tex;
}
