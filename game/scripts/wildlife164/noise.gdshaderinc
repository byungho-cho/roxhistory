float noise2(vec2 p){
 vec2 i=floor(p),u=fract(p);u=u*u*(3.-2.*u);
 vec4 h=fract(sin(dot(i,vec2(43.17,87.73))+vec4(0.,43.17,87.73,130.90))*2354.73);
 return mix(mix(h.x,h.y,u.x),mix(h.z,h.w,u.x),u.y);
}
