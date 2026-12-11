shader_type canvas_item;
uniform vec2 extent = vec2(286.0,47.0);
uniform float progress = 0.0;
uniform bool handle = false;
void fragment(){
 vec2 p=UV*extent;float radius=extent.y*.5;
 vec2 q=abs(p-extent*.5)-vec2(extent.x*.5-radius,0.0);
 float d=length(max(q,vec2(0.0)))+min(max(q.x,q.y),0.0)-radius;
 float edge=1.0-smoothstep(-.6,.6,d);
 vec4 ink;
 if(handle)ink=mix(vec4(.949,.839,.639,1.),vec4(.678,.490,.310,1.),UV.y);
 else {
  ink=vec4(.129,.114,.09,1.);
  if(progress>0.0 && p.x<=24.0+max(0.0,extent.x-48.0)*progress)ink=mix(vec4(.729,.329,.243,1.),vec4(.553,.200,.153,1.),UV.y);
  else if(d> -1.0)ink=vec4(.604,.471,.255,1.);
 }
 COLOR=vec4(ink.rgb,ink.a*edge);
}
