shader_type canvas_item;
uniform vec2 belt_at;
uniform vec2 tile=vec2(-1.);
uniform float unit = 1.;
varying vec2 stage;
varying float cloth;
void vertex(){
	if(tile.x>=0.) UV=(clamp(UV,vec2(.001),vec2(.999))+tile)*.5;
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
