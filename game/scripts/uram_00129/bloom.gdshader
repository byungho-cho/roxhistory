shader_type canvas_item;
render_mode unshaded,blend_add;
uniform float t;
void fragment(){
 float r=length((UV-.5)*vec2(720.,1000.));
 float a=t-r/1190.;
 float k=0.;
 for(int i=-2;i<=2;i++){
  for(int j=-2;j<=2;j++){
   vec2 v=vec2(float(i),float(j));
   k+=texture(TEXTURE,UV+v*vec2(.006,.007)).g*exp(-dot(v,v)*.36);
  }
 }
 float aura=k*.045*exp(-pow((a-.06)/.079,2.))*smoothstep(-.026,.012,a);
 COLOR=vec4(1.,.245,.018,aura);
}
