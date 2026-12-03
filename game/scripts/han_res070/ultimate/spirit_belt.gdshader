shader_type canvas_item;
uniform vec2 belt_at;
uniform float unit = 1.;
varying vec2 stage;
varying float cloth;
void vertex(){
	stage=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;
	cloth=COLOR.r;
	COLOR.r=1.;
}
void fragment(){
	vec2 at=(stage-belt_at)/unit;
	float v=smoothstep(-84.,3.,at.y);
	float radius=mix(62.,10.,v);
	float side=1.-smoothstep(radius-3.,radius+13.,abs(at.x));
	float melt=1.-smoothstep(-52.,5.,at.y);
	COLOR.a*=mix(1.,side*melt,cloth);
}
