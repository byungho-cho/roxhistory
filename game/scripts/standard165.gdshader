shader_type canvas_item;
render_mode unshaded;
uniform int nation=0;
uniform float phase=0.;
uniform float flutter=1.;
uniform bool banner=false;
varying vec4 tint;
varying vec2 local;
void vertex(){tint=COLOR;local=VERTEX;}
void fragment(){
 vec2 px=UV/TEXTURE_PIXEL_SIZE;
 vec2 corner=vec2(315.,170.-(nation==2?12.:nation==3?16.:0.));
 vec2 f=(px-corner)/vec2(73.,57.);
 float mask=smoothstep(0.,.93,f.x)*(1.-smoothstep(.89,1.18,f.y)) * (1.-smoothstep(1.04,1.3,f.x));
 if(nation==0)mask=0.;
 float wave=sin(phase*3.6+float(nation)*1.72-f.x*4.2);
 vec2 offset=vec2(-1.6*sin(phase*2.6+f.x*2.),5.4*wave)*mask*flutter;
 vec4 tex=texture(TEXTURE,UV+offset*TEXTURE_PIXEL_SIZE);
 if(f.x>.01 && f.y<.97 && nation>0){
   float high=max(tex.r,max(tex.g,tex.b));
   if(nation==2){
    float yellow=smoothstep(.09,.45,tex.r-tex.b);
    tex.rgb=mix(tex.rgb,mix(vec3(.028,.09,.26),vec3(.15,.56,.96),high*high),yellow);
   }else if(nation==3){
    float blue=smoothstep(.015,.17,tex.b-tex.r);
    tex.rgb=mix(tex.rgb,mix(vec3(.31,.12,.045),vec3(1.,.71,.12)*(.65+.62*high),blue),smoothstep(.14,.35,high));
   }
   tex.rgb*=1.+.15*wave*mask*flutter;
 }
 if(banner)tex.a*=1.-smoothstep(51.,77.,local.y);
 COLOR=tex*tint;
}
