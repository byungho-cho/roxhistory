shader_type canvas_item;
render_mode blend_add;
uniform vec4 tint : source_color=vec4(.2,.65,1.,1.);
uniform float energy=1.;
void fragment(){
 float a=texture(TEXTURE,UV).a;
 float blur=0.;
 for(int i=0;i<16;i++){
  float angle=float(i)*.392699;vec2 v=vec2(cos(angle),sin(angle))*TEXTURE_PIXEL_SIZE;
  blur+=texture(TEXTURE,UV+v*5.).a*.04;
  blur+=texture(TEXTURE,UV+v*12.).a*.0225;
 }
 float glow=max(blur-a*.95,0.)*energy;
 COLOR=vec4(tint.rgb*1.35,glow*.8);
}
