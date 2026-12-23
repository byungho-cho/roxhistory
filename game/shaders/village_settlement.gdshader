shader_type canvas_item;
render_mode unshaded;
uniform float age;
varying vec2 ground;
void vertex(){ground=VERTEX*vec2(1.0,2.0);}
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.1030,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.0),f.x),f.y);
}
void fragment(){
	float broad=noise(ground/77.0);
	float grain=hash(floor(ground/2.5));
	float r=length(UV*2.0-1.0)+(broad-.5)*.24+(grain-.5)*.05;
	float mask=1.0-smoothstep(.48,1.0,r);
	vec3 soil=mix(vec3(.71,.46,.21),vec3(.76,.66,.51),age);
	soil+=.16*(broad-.5)+.09*(grain-.5);
	if(age>.25){
		vec2 p=ground/15.0 + broad*1.75;
		float seed=hash(floor(p));
		vec2 q=fract(p)-.5;
		q+=.45*(fract(seed*vec2(71.3,58.4))-.5);
		float pebble=(1.0-smoothstep(.14,.33,length(q*vec2(.82,1.13))))*step(1.0-age*.4,seed);
		soil+=pebble*(.145-.28*smoothstep(-.14,.12,q.y));
	}
	COLOR=vec4(soil,mask*(.25+.61*age));
}
