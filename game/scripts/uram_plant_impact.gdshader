shader_type canvas_item;
render_mode unshaded;
uniform float age=0.;
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float n=0.;float a=.5;for(int i=0;i<4;i++){n+=a*noise(p);p=mat2(vec2(1.6,1.2),vec2(-1.2,1.6))*p+3.17;a*=.5;}return n;}
float square_value(float v){return v*v;}
void fragment(){
	vec2 q=UV*vec2(800.,420.)-vec2(400.,260.);
	vec2 g=vec2(q.x,q.y/.39);
	float r=length(g);
	// Stamp, dust and flash are confined to the inner ground ellipse.
	if (r>310.) discard;
	float theta=atan(g.y,g.x);
	float n=fbm(g*.043+vec2(age*1.9,-age*.5));
	float u=clamp(age/.58,0.,1.);
	float edge=10.+175.*(1.-square_value(1.-u))+(n-.45)*18.+sin(theta*9.+age*3.)*4.;
	float gain=smoothstep(0.,.018,age)*(1.-smoothstep(.14,.62,age));
	float band=exp(-square_value((r-edge)/14.))*gain*(.4+.6*n);
	float core=exp(-square_value((r-edge-3.)/2.8))*gain*smoothstep(.25,.73,n);
	float flash=exp(-age*28.)*smoothstep(0.,.014,age)*exp(-dot(q/vec2(40.,19.),q/vec2(40.,19.)));
	// Low, coarse earth clouds roll out behind the pressure front.
	vec2 cloud_ground=vec2(q.x,(q.y+12.*sin(clamp(age/1.1,0.,1.)*3.14159))/.39);
	float cloud_r=length(cloud_ground);
	float cloud_n=fbm(cloud_ground*.033+vec2(age*.7,-age));
	float cloud_edge=12.+124.*(1.-exp(-age*3.2))+(cloud_n-.45)*36.;
	float dust=exp(-square_value((cloud_r-cloud_edge)/(18.+age*30.)))*smoothstep(.24,.7,cloud_n)*smoothstep(0.,.06,age)*(1.-smoothstep(.62,1.24,age));
	float energy=band*.42+core*.52+flash*.83;
	float earth=dust*.75;
	vec3 light=mix(vec3(1.,.58,.13),vec3(1.,.95,.65),clamp(core+flash,0.,1.));
	vec3 dirt=mix(vec3(.29,.18,.075),vec3(.69,.51,.28),clamp(cloud_n*1.3,0.,1.));
	float alpha=clamp(energy+earth,0.,.86);
	COLOR=vec4(mix(dirt,light,energy/max(.001,energy+earth)),alpha);
}
