shader_type canvas_item;
render_mode unshaded;

uniform float clock = 0.0;
uniform float lean = 1.0;
uniform float strength = 0.0;

float bell(float x) { return exp(-x*x); }

vec3 tongue(vec2 p,float height,float bend,float seed) {
	float t=clamp(p.y/height,0.0,1.0);
	float curl=sin(t*8.4-clock*9.0+seed)*(.040+.085*t)*t;
	float center=bend*t*(0.35+.65*t)+curl;
	float width=(.22-.19*t)*(.88+.17*sin(t*13.0-clock*11.0+seed));
	float gate=smoothstep(-.10,.045,p.y)*(1.0-smoothstep(height*.82,height,p.y));
	float dx=(p.x-center)/max(.025,width);
	return vec3(bell(dx*.55),bell(dx*1.05),bell(dx*2.15))*gate;
}

void fragment() {
	vec2 p=vec2((UV.x-.5)*2.0*lean,(.73-UV.y)*1.65);
	vec3 a=tongue(p,.93+.12*sin(clock*7.7),.58,.4);
	vec3 b=tongue(p+vec2(-.12,.018),.58+.13*sin(clock*9.2+.8),.72,2.5);
	vec3 c=tongue(p+vec2(.07,.008),.53+.12*cos(clock*6.9),.06,3.4);
	vec3 flame=max(a,max(b*.78,c*.80));
	float ember=exp(-dot(p*vec2(6.8,8.8),p*vec2(6.8,8.8)));
	float glow=exp(-dot(p*vec2(2.65,3.6),p*vec2(2.65,3.6)));
	vec3 tint=mix(vec3(.024,.76,.59),vec3(.37,1.,.77),flame.y*.83+ember*.14);
	tint=mix(tint,vec3(.91,1.,.85),clamp(.67*flame.z+ember*.87,0.,1.));
	float alpha=min(.97,.18*glow+.27*flame.x+.46*flame.y+.27*flame.z+ember*.78);
	COLOR=vec4(tint,alpha*strength);
}
