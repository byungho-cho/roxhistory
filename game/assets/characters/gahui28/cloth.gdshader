shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D cloth:source_color,filter_linear_mipmap_anisotropic;
void fragment(){vec3 c=texture(cloth,UV).rgb;
float white=smoothstep(.54,.84,c.b)*smoothstep(.58,.85,c.r);
c=mix(c,c*vec3(1.,1.015,1.045),white*.8);
float sash=smoothstep(.16,.39,c.r-c.b)*(1.-smoothstep(.15,.30,c.b))*smoothstep(.37,.64,c.r);
c=mix(c,vec3(.98,.53,.105),sash*.74);
c=mix(c,c*vec3(.62,1.25,1.19),smoothstep(.025,.12,c.g-c.r));
c=mix(c,vec3(.93,.67,.51),UV2.x);
ALBEDO=c*(.91+.14*max(dot(NORMAL,normalize(vec3(-.35,.65,.68))),0.));
}
