shader_type canvas_item;
render_mode unshaded;
uniform float clock;
uniform float opacity = 1.0;
uniform float dissolve;

float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float grain(vec2 p){
	vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 uv=UV;
	float wake=1.-smoothstep(.1,.70,uv.x);
	uv.y+=wake*(.012+.026*dissolve)*sin(uv.x*17.-clock*19.);
	float n=grain(uv*15.+vec2(-clock*3.,0.));
	vec4 c=texture(TEXTURE,clamp(uv,vec2(0.),vec2(1.)));
	float l=dot(c.rgb,vec3(.24,.59,.17));
	vec3 ice=mix(vec3(.055,.19,.45),vec3(.45,.89,1.),smoothstep(.06,.72,l));
	c.rgb=mix(c.rgb,ice,.54)+vec3(.08,.10,.10)*smoothstep(.55,.9,l);
	float burn=smoothstep(-.15,.22,n*.55+uv.x*.65-dissolve*.96+.12);
	c.a*=opacity*burn;
	COLOR=c;
}
