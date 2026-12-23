shader_type canvas_item;
render_mode blend_add;
uniform vec4 box;
uniform float age;
varying vec2 xy;
void vertex(){ xy=(VERTEX-box.xy)/box.zw; }
void fragment(){
    float f=1.0-xy.y+.22*(xy.x-.5);
    float d=abs(f-(age*1.95-.13));
    float power=.32*(1.0-smoothstep(.0,.165,d))+.35*(1.0-smoothstep(.0,.035,d));
    power*=smoothstep(.0,.08,age)*(1.-smoothstep(.48,.71,age));
    COLOR=vec4(1.,.73,.32,texture(TEXTURE,UV).a*power);
}
