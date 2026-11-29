shader_type canvas_item;
render_mode unshaded;

// A half ellipsoid seen from the battlefield camera. Only its forward-facing
// half exists. The distant skin is deliberately much fainter than the near rim.
uniform vec3 heading = vec3(-1.0, 0.0, 0.0);
uniform float phase = 0.0;
uniform float power = 0.0;

float sq(float x) { return x*x; }

vec3 skin(vec3 pos, vec3 ahead, float stretch, float facing, float clock) {
	float nose = clamp(dot(pos, ahead) * 1.57, -1.0, 1.0);
	float open = smoothstep(-0.045, 0.19, nose);
	vec3 norm = normalize(pos + stretch * dot(pos,ahead)*ahead);
	float limb = pow(1.0-abs(norm.z), 2.7);
	vec3 bank = normalize(cross(ahead,vec3(0.0,-1.0,0.0)));
	vec3 upright = cross(bank,ahead);
	float angle = atan(dot(pos,bank),dot(pos,upright));
	float meridian = acos(clamp(nose,0.0,1.0));
	float ripple = sin(meridian*17.0-clock*14.0+1.4*sin(angle*2.0+clock*2.5));
	float wave = pow(max(0.0,ripple),8.0);
	float lane = pow(0.5+0.5*cos(6.0*angle-1.8*meridian+0.55*sin(meridian*5.0-clock*3.0)),6.0);
	float broken = 0.32+0.68*smoothstep(-0.55,0.65,sin(3.0*angle+8.0*meridian-clock*7.0));
	float rim = exp(-sq((nose-0.055)/0.052))*(0.32+0.68*broken);
	float strand = (0.58*lane*broken+0.30*wave*lane+0.18*wave*broken)*smoothstep(0.04,0.28,meridian);
	return vec3(open * (0.047+0.30*limb+strand+0.27*rim),open*(limb+strand+rim),open)*facing;
}

void fragment() {
	vec2 p = (UV*2.0-1.0)*1.16;
	vec3 f = normalize(heading);
	float s = 1.57*1.57-1.0;
	float a = 1.0+s*f.z*f.z;
	float b = s*dot(p,f.xy)*f.z;
	float rho = sqrt(max(0.0,dot(p,p)+s*sq(dot(p,f.xy))-b*b/a));
	float dz = sqrt(max(0.0,(1.0-rho*rho)/a));
	vec3 mid = vec3(p,-b/a);
	vec3 lit = skin(mid+vec3(0.0,0.0,dz),f,s,1.0,phase)
		+skin(mid-vec3(0.0,0.0,dz),f,s,0.19,phase);
	float end = smoothstep(-0.015,0.25,dot(mid,f)*1.57);
	float edge = exp(-sq((rho-0.982)/0.038))*end;
	float halo = exp(-sq((rho-1.0)/0.083))*end;
	float opacity = lit.x*(1.0-smoothstep(0.979,1.002,rho))+0.63*edge+0.14*halo;
	vec3 tint = mix(vec3(0.07,0.65,0.59),vec3(0.50,0.98,0.84),clamp(0.18+lit.y*0.68+halo*.25,0.0,1.0));
	tint = mix(tint,vec3(0.90,1.0,0.91),min(0.90,edge*.87+lit.y*.15));
	COLOR = vec4(tint,min(0.90,opacity)*power);
}
