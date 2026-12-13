shader_type spatial;render_mode unshaded,cull_disabled;void fragment(){ALBEDO=vec3(.994,.69,.53)*(.855+.19*max(dot(NORMAL,normalize(vec3(-.35,.65,.68))),0.));}
