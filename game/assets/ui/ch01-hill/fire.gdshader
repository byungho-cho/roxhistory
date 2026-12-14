shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

uniform float age = 0.0;

// Continuous value noise, in local painting pixels.
float rand_at(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(.1031,.1030,.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float field(vec2 p) {
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(rand_at(i),rand_at(i+vec2(1,0)),f.x),
		mix(rand_at(i+vec2(0,1)),rand_at(i+vec2(1,1)),f.x),f.y);
}
float soft_light(vec2 v) {
	return exp(-dot(v,v));
}

void fragment() {
	vec2 p=vec2(UV.x*174.0-68.0,181.0-UV.y*210.0);
	float h=max(0.0,p.y);
	float wind=sin(age*1.34-h*.044);
	float pulse=.87+.08*sin(age*7.0)+.05*sin(age*12.7);
	// Let wisps curl away from the updraft and erode in the breeze.
	float y=h/174.0;
	float drift=h*(.10+.27*y)+wind*(2.0+9.0*y);
	float width=6.5+h*.245;
	vec2 q=vec2((p.x-drift)/width,(h-age*32.0)*.034);
	float swirl=field(q*1.35+vec2(0.0,age*.24));
	q.x+=(swirl-.5)*1.28;
	float billow=field(q*1.76)*.67+field(q*3.71)*.33;
	float vapor=smoothstep(.22,.82,billow+.29-.37*y)*exp(-q.x*q.x*1.65);
	float a=vapor*smoothstep(18.0,56.0,h)*(1.0-smoothstep(.26,1.0,y))*.56;
	vec3 rgb=mix(vec3(.68,.62,.54),vec3(1.,.98,.91),smoothstep(15.,66.,h))*a;
	if (p.y<80.) {
		vec2 flow=vec2(p.x*.095,(h-age*54.)*.053);
		float turbulence=field(flow)*.68+field(flow*2.07)*.32;
		float x=p.x-h*(.06+.085*wind)-(turbulence-.5)*h*.45;
		float tongue=field(vec2(x*.18,(h-age*68.)*.049));
		float flame=1.0-length(vec2(x/17.,(h-3.)/39.))+.65*(turbulence-.5)+.52*(tongue-.5);
		flame-=h*.005+abs(x)*h*.0006;
		float alpha=smoothstep(-.14,.23,flame)*smoothstep(-2.,6.,p.y)*.93;
		vec3 ember=mix(vec3(1.,.31,.015),vec3(1.,.66,.048),smoothstep(.04,.37,flame));
		ember=mix(ember,vec3(1.,.99,.68),smoothstep(.50,.89,flame));
		rgb=mix(rgb,ember,alpha);
		a+=alpha*(1.-a);
		// Local bloom and reflected light, without a full-screen blur pass.
		float halo=soft_light((p-vec2(1.,14.))/vec2(26.,25.));
		float spill=soft_light(p/vec2(34.,9.));
		float coals=soft_light(vec2((abs(p.x)-12.)/4.,(p.y+2.)/2.));
		rgb+=vec3(.59,.078,.006)*coals*(.7+.3*sin(age*3.+p.x*.42));
		rgb+=vec3(1.,.38,.052)*(.41*halo+.33*spill)*pulse;
	}
	COLOR=vec4(rgb,a);
}
