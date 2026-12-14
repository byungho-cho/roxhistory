shader_type canvas_item;
uniform vec2 belt_at;
uniform vec2 tile=vec2(-1.);
uniform float unit = 1.;
varying vec2 stage;
varying float cloth;
uniform vec2 waist;
uniform vec2 tail;
uniform vec2 anchor;
uniform vec2 hilt;
uniform vec2 tip;
uniform vec2 elbow;
uniform vec2 blade;
uniform float thickness;
uniform float phase;

float segment_distance(vec2 p,vec2 a,vec2 b){
	vec2 axis=b-a;
	return length(p-a-axis*clamp(dot(p-a,axis)/dot(axis,axis),0.,1.));
}
vec2 perpendicular(vec2 v){return vec2(v.y,-v.x);}

void vertex(){
	vec2 p=VERTEX+vec2(328.,300.);
	vec2 v=p-waist;
	float h=smoothstep(waist.y-137.,tail.y,p.y);
	float mid=mix(waist.x,tail.x,h);
	float dx=p.x-mid;
	float mask=1.-smoothstep(128.,222.,abs(dx));
	float shoulder=(v.y+161.)/73.;
	v.x+=mask*exp(-shoulder*shoulder)*dx*.24;
	float taper=smoothstep(waist.y-114.,tail.y-15.,p.y);
	float wave=sin(PI*h)*sin(phase*3.+h*4.)*12.;
	float slim=(mid-waist.x)*(1.-h)+dx*(1.-.72*taper)+wave;
	float toward=smoothstep(waist.y-58.,tail.y,p.y);
	v.x=mix(v.x,slim+toward*anchor.x,mask*(h+(1.-h)*.28*taper));
	v.y+=mask*toward*(anchor.y-(tail.y-waist.y));

	vec2 axis=normalize(tip-hilt);
	float along=dot(p-hilt,axis);
	float side=dot(p-hilt,perpendicular(axis));
	if(dot(blade,blade)>0.){
		float stretch=smoothstep(-4.,20.,along)*(1.-smoothstep(83.,129.,abs(side)));
		vec2 pos=hilt-waist+blade*(along/length(tip-hilt))+perpendicular(normalize(blade))*side*thickness;
		v=mix(v,pos,stretch);
	}
	vec2 grip=hilt-axis*17.;
	float hand=1.-smoothstep(52.,78.,segment_distance(p,elbow,grip));
	float weapon=smoothstep(-15.,12.,along)*(1.-smoothstep(62.,88.,abs(side)));
	weapon=max(weapon,1.-smoothstep(58.,84.,segment_distance(p,grip,tip)));
	cloth=smoothstep(waist.y-103.,waist.y+16.,p.y)*(1.-max(weapon,hand));
	v.x=mix(v.x,anchor.x+dx*.19,.76*smoothstep(waist.y-85.,waist.y+105.,p.y)*cloth);
	VERTEX=v;
	if(tile.x>=0.) UV=(clamp(UV,vec2(.001),vec2(.999))+tile)*.5;
	stage=(MODEL_MATRIX*vec4(VERTEX,0.,1.)).xy;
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
