shader_type spatial;
render_mode unshaded, cull_front;
void vertex(){float width=(COLOR.b>.2 && COLOR.g<.1)?0.0:.005;VERTEX+=NORMAL*width;}
void fragment(){ALBEDO=vec3(.08,.043,.026);}
