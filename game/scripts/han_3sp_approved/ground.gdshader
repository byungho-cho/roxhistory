shader_type canvas_item;
render_mode unshaded;
uniform float seconds;
float hash21(vec2 p){
	vec3 h=fract(vec3(p.xyx)*.1031);
	h+=dot(h,h.yzx+33.33);
	return fract((h.x+h.y)*h.z);
}
float noise(vec2 p){
	vec2 i=floor(p),u=fract(p);
	u=u*u*(3.-2.*u);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),u.x),mix(hash21(i+vec2(0.,1.)),hash21(i+1.),u.x),u.y);
}
float clouds(vec2 p){
	return .54*noise(p)+.28*noise(p*2.09+vec2(17.,3.))+.13*noise(p*4.21+vec2(8.,28.))+.05*noise(p*8.31);
}
void fragment(){
	float t=clamp(seconds/1.42,0.,1.);
	vec2 p=(UV-.5)*vec2(440.,242.);
	p.y/=.51;
	float radius=length(p);
	vec2 ray=p/max(radius,.02);
	float a=atan(p.y,p.x);
	float travel=1.-pow(1.-t,2.85);
	float front=12.+172.*travel;
	float drift=8.*travel;
	vec2 eddy=vec2(clouds(p*.033+vec2(t*.7,4.)),clouds(p*.032+vec2(14.,-t*.6)));
	float swirl=.32*travel;
	mat2 spin=mat2(vec2(cos(swirl),-sin(swirl)),vec2(sin(swirl),cos(swirl)));
	vec2 moving=spin*(p-ray*drift);
	float cloud=clouds(moving*.054+3.1*eddy+ray*.8-t*.97);
	float detail=clouds(moving*.11+eddy*5.-vec2(0.,t));
	float zones=clouds(ray*4.1+vec2(-.8,.34)+eddy*.8);
	float outer=front*(1.+.08*sin(3.*a+.2)+.05*cos(7.*a+.52))+18.*(eddy.x-.5);
	float depth=outer-radius;
	float width=mix(10.,47.,travel);
	float cloud_band=exp(-pow(abs((depth-width*.34+(cloud-.5)*26.)/(width*.61+2.)),2.));
	float trailing=exp(-pow(abs((depth-width*1.06+(detail-.5)*21.)/(width*.92+2.)),2.));
	float patch=smoothstep(.24,.66,.46*zones+.54*cloud);
	float opacity=(cloud_band*.89+trailing*.38)*patch*(.64+.46*zones);
	float fade=smoothstep(0.,.085,seconds)*(1.-smoothstep(.50,1.,t));
	float daylight=smoothstep(.05,.75,t);
	vec3 earth=mix(vec3(.39,.255,.17),vec3(.57,.39,.25),daylight);
	vec3 sand=mix(vec3(.83,.65,.45),vec3(.98,.82,.59),daylight);
	float light=clamp((cloud-.27)*1.62+(detail-.5)*.68+.13*cloud_band,0.,1.);
	vec3 tint=mix(earth,sand,light);
		// Brighter upper lips and shaded feet give the gust volume against the sunlit earth.
	float lobe=.5+.5*cos(13.*a-2.2*travel+2.7*noise(ray*3.5+7.));
	float bank=exp(-pow(abs((depth-width*.45)/(width*(.36+.39*lobe))),2.));
	float solid=smoothstep(.29,.68,.70*cloud+.30*detail+.18*lobe);
	float rolling=bank*(.62+.38*lobe)*(.29+.85*solid);
	float lit=smoothstep(.23,.74,cloud+.14*lobe+.12*depth/width);
	vec3 earth_shadow=mix(vec3(.30,.18,.105),vec3(.42,.26,.15),daylight);
	vec3 lit_dust=mix(vec3(.85,.69,.50),vec3(.99,.87,.68),daylight);
	tint=mix(tint,mix(earth_shadow,lit_dust,lit),smoothstep(.02,.55,rolling)*.91);
	COLOR=vec4(tint,clamp((opacity*.64+rolling*.90)*fade,0.,.90));
}
