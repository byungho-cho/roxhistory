shader_type canvas_item;
render_mode unshaded;
uniform float phase;
uniform float form;
uniform float bite;
uniform float disperse;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);}
void fragment(){
	vec2 uv=UV;
	float tail=1.-smoothstep(.12,.74,uv.x);
	float flame=sin(uv.x*17.-phase*19.+uv.y*4.)*.55+sin(uv.x*10.-phase*13.)*.45;
	uv.y+=flame*tail*(.028+.055*disperse);
	uv.y-=bite*.052*smoothstep(.48,.89,uv.y)*smoothstep(.45,.91,uv.x);
	float n=.64*noise2(uv*14.+vec2(-phase*3.,0.))+.36*noise2(uv*31.-phase);
	uv.x+=.065*disperse*(n-.35);
	vec4 tex=texture(TEXTURE,uv);
	float edge=smoothstep(-.04,.20,form*1.40-uv.x*.99+(n-.5)*.32);
	float burn=disperse*1.45-(n*.72+uv.x*.44);
	float alive=1.-smoothstep(-.08,.12,burn);
	float embers=disperse*(1.-smoothstep(.03,.19,abs(burn)));
	tex.rgb=mix(tex.rgb,vec3(.45,.95,1.),clamp(embers*1.8,0.,1.));
	tex.a*=edge*alive*.94;
	COLOR=tex;
}
