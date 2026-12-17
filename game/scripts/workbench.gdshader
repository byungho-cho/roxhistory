shader_type canvas_item;
void fragment(){
	vec2 p=UV;
	float line=.589-(p.x-.34)*.43;
	float v=p.y-line;
	float w=(1.-smoothstep(.061,.074,abs(v)))*smoothstep(.303,.326,p.x)*(1.-smoothstep(.64,.653,p.x));
	float x=.411+abs(p.x-.48)*.86;
	vec2 sample_uv=vec2(x,.663-(x-.34)*.43+v*.48);
	COLOR=mix(texture(TEXTURE,p),texture(TEXTURE,sample_uv),w);
}
