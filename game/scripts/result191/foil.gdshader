shader_type canvas_item;
render_mode unshaded;
uniform float sec;
uniform bool victory;
varying vec4 tint;
void vertex(){tint=COLOR;}
void fragment(){
 float a=texture(TEXTURE,UV).a;
 vec2 step_uv=TEXTURE_PIXEL_SIZE*vec2(.84,1.2);
 float hi=1.-texture(TEXTURE,UV-step_uv).a;
 float lo=1.-texture(TEXTURE,UV+step_uv).a;
 float k=UV.y-.078*sin(2.6*UV.x+.8);
 vec3 top=victory?vec3(1.,.81,.38):vec3(.65,.78,.92);
 vec3 bottom=victory?vec3(.93,.49,.12):vec3(.4,.54,.69);
 vec3 core=victory?vec3(1.,.99,.82):vec3(.96,1.,1.);
 vec3 col=mix(top,core,smoothstep(.0,.36,k));
 col=mix(col,bottom,smoothstep(.35,.86,k));
 float beam=(UV.x+UV.y*.32+ .085-1.95*smoothstep(.31,1.27,sec));
 col+=exp(-beam*beam*75.)*vec3(.24,.39,.53);
 float fine=UV.x+UV.y*.315-1.72*smoothstep(2.52,3.43,sec)+.145;
 float shine=exp(-fine*fine*128.)+.36*exp(-fine*fine*24.);
 col=mix(col,core,(victory?.5:.21)*shine*smoothstep(.32,.8,k));
 col=mix(col,col*.6,lo*.82);
 col=mix(col,core,hi*.93);
 float edge=smoothstep(-.23,.07,sec*1.98-UV.x*.54);
 if(victory){
    vec2 px=TEXTURE_PIXEL_SIZE;
    float rim=0.;
    float shade=0.;
    for(int i=0;i<12;i++){
      float theta=float(i)*.523599;
      vec2 o=vec2(cos(theta),sin(theta))*px;
      rim=max(rim,texture(TEXTURE,UV+o*2.13).a);
      shade=max(shade,texture(TEXTURE,UV+o*2.55-px*vec2(1.25,3.45)).a);
    }
    float b=max(rim,shade*.88);
    vec3 umber=mix(vec3(.255,.101,.022),vec3(.50,.195,.012),rim);
    col=mix(umber,col,a);
    a=max(a,b);
 }
 COLOR=vec4(col,a*tint.a*edge);
}
