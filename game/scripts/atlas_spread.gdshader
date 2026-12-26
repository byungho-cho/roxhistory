shader_type canvas_item;
render_mode unshaded;
uniform sampler2D terrain:source_color, filter_linear;
uniform sampler2D landscape_art:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D life_art:source_color,filter_linear_mipmap,repeat_disable;
uniform float progress=0.;
uniform float exhibit=0.;
uniform float change=0.;
uniform float area=0.;
uniform bool opening=false;
uniform vec2 logical_size=vec2(1280.,720.);
float grain(vec2 xy){return fract(52.982*fract(dot(floor(xy),vec2(.06711,.005837))));}
// Fill the screen from a single painting per shot. Use mip levels of that same
// painting for the soft overlay, preserving the face and hands in the focal area.
vec3 full_art(sampler2D sheet,vec2 uv,float blur){
 vec2 ratio=logical_size/vec2(textureSize(sheet,0));
 vec2 span=ratio/max(ratio.x,ratio.y);
 vec2 pos=uv*span+(1.-span)*vec2(.24,area==1.?.10:.30);
 return textureLod(sheet,pos,blur*4.4).rgb;
}
void fragment(){
 vec2 p=(UV-.5)*logical_size+vec2(640.,360.);
 vec2 v=p/vec2(1280.,720.);
 float g=grain(p);
 vec3 c=vec3(.021,.048,.092);
 if(opening){
   vec2 uv=(UV-.5)*min(vec2(logical_size.x/logical_size.y*.5625,logical_size.y/logical_size.x*1.77778),vec2(1.))+.5;
   vec3 art=texture(TEXTURE,uv).rgb;
   vec2 sun=(uv-vec2(.662,.295))*vec2(1.778,1.);
   float r=length(sun);
   float shine=exp(-r*6.)*(.4+.45*smoothstep(.15,.9,progress));
   c=art*(.73+.27*smoothstep(0.,.65,progress))+vec3(1.,.59,.17)*shine*.32;
   c=mix(c,vec3(.016,.06,.089),(.76-.23*v.y)*(1.-smoothstep(.04,.61,v.x)));
   c*=1.-.45*smoothstep(.74,1.07,v.y);
 }else{
   vec2 anchor=vec2(1240.,90.);
   vec2 chart=(anchor+(p-anchor)/1.15-vec2(649.,101.))/vec2(816.,459.);
   vec3 land=texture(terrain,clamp(chart,vec2(0.),vec2(.999))).rgb;
   float h=dot(land,vec3(.356,.532,.112));
   float coast=smoothstep(-.145,.047,land.r-land.b);
   vec3 rock=mix(vec3(.085,.102,.122),vec3(.918,.755,.465),smoothstep(.06,.98,h));
   vec3 sea=mix(vec3(.026,.071,.136),vec3(.14,.26,.36),smoothstep(.16,.65,h));
   vec3 relief=mix(sea,rock,coast)+vec3(.23,.17,.072)*4.*coast*(1.-coast);
   float edge=(1.-smoothstep(.30,.51,abs(chart.y-.50)))*smoothstep(.31,.8,v.x);
   float side=smoothstep(.40,.76,v.x);
   float base=1.-smoothstep(20.,280.,(1.-UV.y)*logical_size.y);
   float blur=max(side,base*.88);
   vec3 scene;
   if(change<=0.)scene=full_art(landscape_art,UV,blur);
   else if(change>=1.)scene=full_art(life_art,UV,blur);
   else scene=mix(full_art(landscape_art,UV,blur),full_art(life_art,UV,blur),change);
   vec3 ink=vec3(.019,.052,.082);
   scene=mix(scene,ink,side*.76);
   float mask=smoothstep(.49,.69,v.x)*edge*(1.-exhibit);
   c=mix(scene,relief,mask*.93);
   c=mix(c,ink,base*.90);
   c+=vec3(.09,.08,.056)*exhibit*exp(-length((p-vec2(1046.,280.))/vec2(178.,221.)));
 }
 c+=vec3((g-.5)*.014);
 COLOR=vec4(c,1.);
}
