shader_type canvas_item;
render_mode unshaded;
uniform vec4 ink : source_color;
uniform float phase;
uniform float fade;
uniform float side;
uniform bool claw;
void fragment(){
 float x=UV.x;
 float y=UV.y-.5;
 float arch=4.*x*(1.-x);
 float curve=side*arch*(claw?.21:.125);
 float gap=abs(y-curve);
 float edge=smoothstep(.03,.43,x)*(1.-smoothstep(.76,.98,x));
 float sweep=smoothstep(phase-.65,phase-.12,x)*(1.-smoothstep(phase-.12,phase+.09,x));
 float thickness=.006+.038*edge;
 float line=exp(-gap/thickness)*1.26+.34*exp(-gap/.10);
 if(claw){
   float twin=abs(y-curve+side*(.074+.063*arch));
   line+=exp(-twin/(thickness*.74))*.78*(1.-smoothstep(.72,.95,x));
 }
 float alpha=clamp(line*fade*edge*(.27+.93*sweep),0.,1.);
 COLOR=vec4(mix(ink.rgb,vec3(1.,.99,.9),min(1.,line*.65)),alpha*.91);
}
