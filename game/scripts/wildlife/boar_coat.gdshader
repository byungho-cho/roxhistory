shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D coat:source_color,filter_linear_mipmap_anisotropic;
uniform bool young;
varying vec3 wn;
void vertex(){wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 vec3 c=texture(coat,UV).rgb;
 float v=max(c.r,max(c.g,c.b));
 float sat=1.-min(c.b,c.g)/max(v,.001);
 float light=dot(normalize(wn),normalize(vec3(-.45,.82,.36)));
 float tone=young?smoothstep(.26,.93,v):smoothstep(.073,.51,v);
 vec3 low=young?vec3(.25,.091,.047):vec3(.18,.108,.10);
 vec3 high=young?vec3(.98,.542,.195):vec3(.72,.37,.217);
 vec3 col=mix(low,high,tone);
 col=mix(col,c,.24);
 col=mix(col,c*.88,1.-smoothstep(.065,.246,v));
 col=mix(col,mix(c,vec3(1.,.92,.74),.52),smoothstep(.48,.8,v)*(1.-smoothstep(.25,.56,sat)));
 float rim=pow(1.-max(0.,dot(VIEW,NORMAL)),3.)*smoothstep(.0,.8,light);
 ALBEDO=col*(.69+.21*smoothstep(-.28,.18,light)+.145*smoothstep(.42,.93,light))+vec3(.24,.166,.091)*rim+vec3(.117,.078,.049)*smoothstep(.53,.99,light)*smoothstep(.07,.22,v);
}
