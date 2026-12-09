shader_type canvas_item;
uniform float letter=2.;
uniform float crop=0.;
uniform float flash=0.;
uniform float rim_energy=0.;
uniform vec4 tint : source_color=vec4(.25,.7,1.,1.);
void fragment(){
 vec2 p=vec2(UV.x,mix(UV.y,UV.y*.8871+.05645,crop));
 vec4 c=texture(TEXTURE,p);
 float split=.815-.51*UV.y;
 float mask=1.;
 if(letter<.5){mask=1.-smoothstep(split-.009,split+.009,UV.x);}
 else if(letter<1.5){mask=smoothstep(split-.009,split+.009,UV.x);}
 float edge=0.;
 for(int i=0;i<8;i++){
  float a=float(i)*.785398;
  edge=max(edge,texture(TEXTURE,p+vec2(cos(a),sin(a))*TEXTURE_PIXEL_SIZE*3.).a);
 }
 float rim=max(0.,edge-c.a);
 vec3 body=mix(c.rgb,vec3(1.),flash);
 body+=tint.rgb*rim_energy*.14;
 COLOR=vec4(body,c.a*mask)*COLOR;
 COLOR.rgb+=tint.rgb*rim*rim_energy;
 COLOR.a=max(COLOR.a,rim*rim_energy*.8*mask);
}
