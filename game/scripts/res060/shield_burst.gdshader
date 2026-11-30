shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform float phase;
uniform float seed;
float hash(float v){return fract(sin(v*12.9898+7.41)*43758.5453);}
void fragment(){
	vec2 p=(UV-.5)*2.;
	float r=length(p);
	float a=atan(p.y,p.x);
	float t=clamp(phase,0.,1.);
	float open=1.-pow(1.-t,2.7);
	float pulse=1.-smoothstep(.025,.34,t);
	float radius=.15+.52*open;
	float curl=.033*sin(a*5.+seed+.7*t)+.023*sin(a*9.-seed-2.*t)+.016*sin(a*14.+seed);
	float distance_to_rim=abs(r-radius-curl*open);
	float ridge=exp(-pow(distance_to_rim/(.046+.022*open),2.));
	float halo=exp(-pow(distance_to_rim/(.15+.03*open),2.));
	float pieces=.48+.52*smoothstep(-.40,.62,sin(a*5.-seed)+.56*sin(9.*a+seed+2.*t));
	float fade=(1.-smoothstep(.33,.97,t));
	float sparks=0.;
	for(int i=0;i<14;i++){
		float n=float(i);
		float ang=6.2831*(n+hash(n+seed)*.7)/14.;
		vec2 dir=vec2(cos(ang),sin(ang));
		float speed=.50+.34*hash(n+seed+29.);
		vec2 offset=p-dir*(.13+speed*open);
		float tangent=dot(offset,dir);
		float crosswise=dot(offset,vec2(-dir.y,dir.x));
		sparks=max(sparks,exp(-pow(tangent/(.043+.021*(1.-t)),2.)-pow(crosswise/.012,2.)));
	}
	float core=exp(-r*r/.034)*pulse;
	float glow=(.59*halo+.30*ridge)*pieces*fade;
	float hot=clamp(core+ridge*pieces*.82*fade+sparks*fade*.8,0.,1.);
	float cloud=exp(-r*r/.23)*(1.-smoothstep(.08,.57,t));
	ALBEDO=mix(vec3(1.,.26,.027),vec3(1.,.92,.65),hot);
	ALPHA=clamp(glow+core*.98+sparks*fade+.33*cloud,0.,1.);
}
