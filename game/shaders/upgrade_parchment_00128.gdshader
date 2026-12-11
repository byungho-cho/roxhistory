shader_type canvas_item;
uniform vec2 extent=vec2(724.0,440.0);
varying vec2 local_pos;
void vertex(){local_pos=VERTEX;}
void fragment(){
 vec2 q=abs(local_pos-extent*.5)-(extent*.5-vec2(6.0));
 float d=length(max(q,vec2(0.0)))+min(max(q.x,q.y),0.0)-6.0;
 COLOR.a*=1.0-smoothstep(-.5,.5,d);
}
