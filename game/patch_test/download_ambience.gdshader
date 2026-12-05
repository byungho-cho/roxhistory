shader_type canvas_item;

uniform float animation_time = 0.0;
uniform bool animating = false;

float oval(vec2 point, vec2 center, vec2 radius) {
	return 1.0 - smoothstep(0.4, 1.0, length((point - center) / radius));
}

void fragment() {
	vec4 source = texture(TEXTURE, UV);
	vec3 color = source.rgb;
	if (animating) {
		vec2 point = UV * vec2(1280.0, 720.0);
		float time = animation_time;
		float fire = oval(point, vec2(356.0, 418.0), vec2(26.0, 29.0));
		fire *= smoothstep(0.1, 0.35, source.r - source.b);
		float smoke = oval(point, vec2(545.0, 304.0), vec2(27.0, 43.0));
		smoke *= 1.0 - smoothstep(0.08, 0.25, abs(source.r - source.b));
		vec2 drift = vec2(sin(point.y * 0.06 + time * 1.1) * 3.0,
			sin(point.y * 0.045 + time * 0.9) * 2.0) * smoke;
		drift += vec2(sin(time * 7.0 + point.y * 0.2) * 0.6,
			sin(time * 8.7 + point.x * 0.3) * 1.4) * fire;

		float water = smoothstep(620.0, 720.0, point.x) * smoothstep(315.0, 360.0, point.y);
		water *= 1.0 - smoothstep(540.0, 585.0, point.y);
		water *= smoothstep(0.04, 0.16, source.b - source.r);
		drift.x += water * (sin(point.y * 0.09 - time * 2.0) * 1.0
			+ sin(point.x * 0.025 + time * 1.2) * 0.5);
		color = texture(TEXTURE, UV + drift / vec2(1280.0, 720.0)).rgb;
		color *= 1.0 + fire * (sin(time * 7.3) * 0.15 + sin(time * 11.7 + 1.0) * 0.08);
		float glint = pow(max(0.0, sin(point.x * 0.065 - point.y * 0.14 + time * 1.8)), 12.0);
		color += vec3(0.035, 0.07, 0.085) * water * glint;
		float warmth = oval(point, vec2(356.0, 430.0), vec2(65.0, 43.0));
		color += vec3(0.04, 0.018, 0.002) * warmth * (0.6 + 0.4 * sin(time * 5.3));
	}
	COLOR = vec4(color, source.a);
}
