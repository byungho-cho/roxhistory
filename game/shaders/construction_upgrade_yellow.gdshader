shader_type canvas_item;
void fragment(){
	vec4 c=texture(TEXTURE,UV)*COLOR;
	float gold=step(.55,c.r)*step(.38,c.g)*step(c.g,c.r*.96)*step(c.b,c.g*.8);
	float arrow=1.0-smoothstep(.57,.64,UV.y);
	c.rgb=mix(c.rgb,c.rgb*vec3(.92,.81,.58),gold*arrow);
	COLOR=c;
}
