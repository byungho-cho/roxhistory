shader_type canvas_item;
render_mode unshaded;
uniform bool victory;
uniform float sec;
uniform bool primary;
void fragment(){
 vec4 ink=COLOR;
 float age=sec-(victory?3.22:2.85);
 float distance=UV.x+.13*UV.y+.24-1.71*smoothstep(.05,.89,age);
 float gloss=exp(-distance*distance*63.)+.38*exp(-distance*distance*370.);
 ink.rgb=mix(ink.rgb,vec3(1.,.967,.788),gloss*(primary?.25:.065));
 ink.rgb+=vec3(.062,.047,.031)*exp(-abs(UV.y-.114)*27.);
 ink.rgb*=1.-.10*smoothstep(.68,1.,UV.y);
 COLOR=ink;
}
