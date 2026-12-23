shader_type canvas_item;
// Neutral, warm stone. Keep the saturated blue ore and amber wood intact.
void fragment(){
 vec4 c=texture(TEXTURE,UV);
 float hi=max(c.r,max(c.g,c.b));
 float sat=(hi-min(c.r,min(c.g,c.b)))/max(hi,.001);
 float luma=dot(c.rgb,vec3(.27,.60,.13));
 float m=(1.-smoothstep(.39,.65,sat))*smoothstep(.06,.25,luma);
 vec3 stone=(luma*.86+.245)*vec3(1.07,.99,.85);
 COLOR=vec4(mix(c.rgb,stone,.86*m),c.a);
}
