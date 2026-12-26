shader_type canvas_item;
render_mode unshaded;
uniform sampler2D terrain:source_color, filter_linear;
uniform sampler2D village:source_color,filter_linear;
uniform sampler2D people:source_color,filter_linear;
uniform float progress=0.;
uniform float exhibit=0.;
uniform float change=0.;
uniform float area=0.;
uniform bool opening=false;
uniform vec2 logical_size=vec2(1280.,720.);
float grain(vec2 xy){return fract(52.982*fract(dot(floor(xy),vec2(.06711,.005837))));}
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
   c=mix(c,relief,edge*.97);
   c=mix(c,vec3(.016,.045,.082),exhibit*.91);
   float scenic_width=1110.+max(62.,.5*(logical_size.x-1280.)+8.);
   vec2 q=(p-vec2(-max(62.,.5*(logical_size.x-1280.)+8.),-6.))/vec2(scenic_width,scenic_width*.552);
   vec2 f=clamp(q,vec2(.001),vec2(.999));
   vec3 a=texture(village,(vec2(0.,540.*area+2.)+f*vec2(970.,535.))/vec2(textureSize(village,0))).rgb;
   vec3 b=texture(people,(vec2(0.,557.*area+7.)+f*vec2(940.,542.))/vec2(textureSize(people,0))).rgb;
   float x=p.x+70.*abs(q.y-.4)+21.*sin(q.y*6.4)+5.*sin(q.y*31.)+g*5.;
   float w=smoothstep(.0,.043,q.x)*(1.-smoothstep(549.,905.+62.*exhibit,x))*(1.-smoothstep(.62,1.,q.y))*smoothstep(-.025,.025,q.y+.01);
   c=mix(c,mix(a,b,change),w);
   c=mix(c,vec3(.013,.031,.056),.34*(1.-smoothstep(-.04,.21,v.y))*(1.-smoothstep(.22,.71,v.x)));
   c=mix(c,vec3(.012,.034,.06),.72*smoothstep(.53,.89,v.y));
   c+=vec3(.09,.08,.056)*exhibit*exp(-length((p-vec2(1046.,280.))/vec2(178.,221.)));
 }
 c+=vec3((g-.5)*.014);
 COLOR=vec4(c,1.);
}
