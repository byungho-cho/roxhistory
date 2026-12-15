shader_type canvas_item;
render_mode unshaded;
uniform float age=0.0;
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float n=0.;float a=.5;for(int i=0;i<4;i++){n+=a*noise(p);p=mat2(vec2(1.6,1.2),vec2(-1.2,1.6))*p+2.17;a*=.5;}return n;}
float square_value(float v){return v*v;}
void fragment(){
	vec2 q=UV*vec2(440.,330.)-vec2(220.,270.);
	if (abs(q.x)>162. || q.y < -178.) discard;
	float charge=smoothstep(0.,1.88,age);
	float fade=1.-smoothstep(2.22,2.97,age);
	float push=smoothstep(1.96,2.04,age)*(1.-smoothstep(2.11,2.37,age));
	vec2 aura=vec2(q.x/1.65,q.y/1.50);
	float height=-aura.y;
	float n=fbm(vec2(aura.x*.058,height*.045+age*1.6));
	float drift=(n-.5)*15.+sin(height*.065+age*2.)*4.;
	float width=28.+charge*13.+push*9.;
	float shape=exp(-square_value(square_value((aura.x+drift)/width)))*smoothstep(-4.,12.,height)*(1.-smoothstep(65.,115.,height));
	float hollow=1.-.84*exp(-square_value(aura.x/18.)-square_value(square_value((height-39.)/40.)));
	float texture=smoothstep(.29,.76,n);
	float simmer=shape*hollow*(.10+texture*.55)*charge*fade;
	float vein=0.;
	for(int i=0;i<4;i++){
		float s=float(i);float sign_x=mod(s,2.)*2.-1.;
		float x0=sign_x*(22.+floor(s*.5)*9.);
		float flow=sin(height*.065-age*3.3+s)*4.+(n-.5)*8.;
		float line=exp(-square_value((aura.x-x0-flow)/(1.8+charge*1.9)));
		vein+=line*smoothstep(0.,17.,height)*(1.-smoothstep(48.+s*7.,89.+s*5.,height));
	}
	float pulse=.86+.14*sin(age*10.);
	float glow=exp(-dot(q/vec2(55.,54.)+vec2(0,.64),q/vec2(55.,54.)+vec2(0,.64)))*charge*.08;
	float a=(simmer*1.5+vein*.28*charge*fade)*pulse+glow*fade;
	// One short pressure exhale, confined to Uram. No expanding fire ring.
	vec2 p=vec2(q.x,q.y/.46);
	float r=length(p);
	float t=clamp((age-1.98)/.35,0.,1.);
	float edge=33.+t*53.+(n-.5)*10.;
	float breath=exp(-square_value((r-edge)/10.))*push*.20;
	a+=breath;
	vec3 col=mix(vec3(.91,.15,.025),vec3(1.,.57,.12),clamp(vein*.7+texture*.42,0.,1.));
	COLOR=vec4(col,clamp(a*(.60+.40*smoothstep(1.91,1.99,age)+.57*exp(-square_value(abs(age-2.04)/.115))),0.,.83));
}
