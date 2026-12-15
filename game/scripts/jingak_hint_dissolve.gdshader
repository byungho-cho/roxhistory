shader_type canvas_item;
render_mode unshaded;
uniform sampler2D atlas:filter_linear;
uniform vec4 region=vec4(0.,0.,1.,1.);
uniform float opacity=.26;
uniform float dissolve=0.;
uniform float age=0.;
uniform float facing=1.;
float hash21(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash21(i),hash21(i+vec2(1,0)),f.x),mix(hash21(i+vec2(0,1)),hash21(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float n=0.;float a=.5;for(int i=0;i<4;i++){n+=a*noise(p);p=mat2(vec2(1.6,1.2),vec2(-1.2,1.6))*p+2.17;a*=.5;}return n;}
void fragment(){
	vec2 uv=UV;
	if(facing<0.)uv.x=1.-uv.x;
	vec2 drift=vec2(sin(uv.y*12.+age*4.)*.035,dissolve*.095)*dissolve;
	vec2 sample_uv=uv+drift;
	float inside=step(0.,sample_uv.x)*step(sample_uv.x,1.)*step(0.,sample_uv.y)*step(sample_uv.y,1.);
	vec4 art=texture(atlas,region.xy+clamp(sample_uv,vec2(.001),vec2(.999))*region.zw);
	if (inside==0. || art.a*opacity<.001) discard;
	float n=fbm(uv*vec2(11.,14.)+vec2(age*.15,-age*.23));
	float erosion=smoothstep(dissolve*.98-.12,dissolve*.98+.15,n);
	float alpha=art.a*opacity*erosion*(1.-dissolve*.75)*inside;
	vec3 tint=mix(art.rgb,vec3(.69,.58,.41),dissolve*.65);
	COLOR=vec4(tint,alpha);
}
