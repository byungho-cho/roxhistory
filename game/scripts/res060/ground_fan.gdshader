shader_type canvas_item;
render_mode unshaded;
uniform vec2 center;
uniform vec2 extent;
uniform vec2 along;
uniform vec2 across;
uniform float reach;
uniform float age;

float hash(vec2 p){
	vec3 h=fract(vec3(p.xyx)*.1031);
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float noise(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
	           mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
float cloud(vec2 p){
	return .55*noise(p)+.29*noise(p*2.13+15.)+.16*noise(p*4.3-9.);
}
void fragment(){
	vec2 floor_pos=inverse(mat2(along,across))*(UV*extent-center);
	float radius=length(floor_pos);
	float theta=atan(floor_pos.y,max(.0001,floor_pos.x));
	float t=clamp(age/1.025,0.,1.);
	float travel=t+.22*t*(1.-t);
	float shape=1.-.16*smoothstep(0.,.88,abs(theta));
	float front=.12+reach*travel*shape;
	float width=.13+.23*front;
	float curl=cloud(floor_pos*1.7-vec2(age*1.7,age*.6));
	float fine=cloud(floor_pos*4.1+curl*1.7-vec2(age*3.,0.));
	float offset=(curl-.5)*min(.55,front*.20);
	float behind=front-radius+offset;
	float sector=(1.-smoothstep(.78,1.01,abs(theta)+(curl-.5)*.12))*smoothstep(-.12,.12,floor_pos.x);
	float thickness=smoothstep(-width*.13,width*.22,behind)*(1.-smoothstep(width*.48,width*1.82,behind));
	float veil=smoothstep(0.,width*.45,behind)*(1.-smoothstep(width*.75,width*2.50,behind));
	float density=sector*(.61*thickness+.20*veil)*(.55+.77*curl+.22*fine);
	float fade=1.-smoothstep(.80,1.50,age);
	float crest=(1.-smoothstep(.05,.85,abs(behind/width-.25)))*.25;
	vec3 brown=vec3(.57,.37,.22);
	vec3 sand=vec3(.96,.80,.58);
	vec3 tint=mix(brown,sand,clamp((curl-.17)*1.28+crest+(fine-.5)*.50,0.,1.));
	COLOR=vec4(tint,clamp(density*fade,0.,.86));
}
