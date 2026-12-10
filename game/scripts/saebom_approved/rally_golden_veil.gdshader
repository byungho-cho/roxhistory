shader_type canvas_item;
render_mode unshaded, blend_add;

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float flow_clock = 0.0;
uniform float phase = 0.0;
uniform float arrival : hint_range(0.0, 1.0) = 1.0;
uniform bool group_cast = false;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float light = 0.0;
	vec3 gold = vec3(1.0, 0.72, 0.26);
	if (group_cast) {
		float expand = mix(0.23, 0.87, smoothstep(0.0, 0.62, arrival));
		vec2 q = vec2(p.x, (p.y - 0.17) * 1.43);
		float r = length(q);
		float a = atan(q.y, q.x);
		float d = abs(r - expand);
		float disc = (1.0 - smoothstep(expand * 0.15, expand, r)) * 0.035;
		float rim = exp(-pow(d / 0.016, 2.0)) * 0.64;
		float halo = exp(-pow(d / 0.067, 2.0)) * 0.23;
		float x = p.x / max(expand, 0.001);
		if (abs(x) < 1.0) {
			float b = sqrt(max(0.0, 1.0 - x*x));
			for (int i = 0; i < 2; i++) {
				float sign_y = float(i) * 2.0 - 1.0;
				float arc = acos(clamp(x, -1.0, 1.0)) * sign_y;
				float y = 0.17 + sign_y * b * expand / 1.43;
				float wave_h = (0.095 + 0.060 * sin(arc * 6.0 - flow_clock * 5.5) + 0.035 * sin(arc * 11.0 + flow_clock * 4.0)) * smoothstep(.13, .46, arrival);
				float h = y - p.y;
				float wall = smoothstep(-.012, .022, h) * (1.0 - smoothstep(wave_h * .52, max(.014, wave_h), h));
				float crest = exp(-pow((h - wave_h) / 0.015, 2.0));
				light += (wall * .13 + crest * .18) * smoothstep(0.0, .22, b) * smoothstep(.17,.4,arrival);
			}
		}
		light += disc + (rim + halo) * (.83 + .13 * sin(a * 4.0 - flow_clock * 4.0));
		gold = mix(gold, vec3(1.0, .92, .63), smoothstep(.27,.76,light));
	} else {
		float a = atan(p.y, p.x);
		float angle = a - flow_clock * 1.45 + phase;
		float r = length(p);
		r += (.007 * sin(a*7.0-flow_clock*2.0) + .008 * sin(a*12.0+flow_clock*2.6)) * smoothstep(.55, .94, r);
		float outside = 1.0 - smoothstep(.99, 1.07, r);
		float rim = exp(-pow((r - .975) / .021, 2.0)) * .43;
		float edge = smoothstep(.51,.97,r)*outside;
		float sweep = .48 + .36 * pow(max(0.0, cos(angle)), 3.0) + .16 * pow(max(0.0, cos(angle*2.0+.7)), 8.0);
		float face = (1.0 - smoothstep(.36, .90, r)) * .022;
		float glint = exp(-pow((r-.92)/.033,2.0)) * pow(max(0.0, cos(angle+.7)), 13.0) * .33;
		light = face + outside * rim * (.78+.24*sweep) + edge * edge * sweep *.36 + glint;
		gold = mix(gold, vec3(1.0, .94, .72), smoothstep(.24,.73,light));
	}
	COLOR = vec4(gold, clamp(light * strength, 0.0, .94));
}
