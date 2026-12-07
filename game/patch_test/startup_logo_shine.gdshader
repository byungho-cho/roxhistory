shader_type canvas_item;

uniform float shine_time = 0.0;
uniform float logo_opacity = 1.0;

void fragment() {
	vec4 source = texture(TEXTURE, UV);
	vec2 point = UV / TEXTURE_PIXEL_SIZE - vec2(2800.0, 990.0);
	float cycle = mod(shine_time, 7.5);
	float light = 0.0;
	for (int index = 0; index < 3; index++) {
		float start = 0.8 + float(index) * 0.65;
		float phase = (cycle - start) / 0.85;
		if (phase >= 0.0 && phase <= 1.0) {
			float left = index == 0 ? 25.0 : (index == 1 ? 145.0 : 256.0);
			float right = index == 0 ? 145.0 : (index == 1 ? 256.0 : 375.0);
			float glyph = smoothstep(left - 2.0, left + 2.0, point.x)
				* (1.0 - smoothstep(right - 2.0, right + 2.0, point.x));
			glyph *= 1.0 - smoothstep(135.0, 143.0, point.y);
			float sweep = (point.x - left) / (right - left) + point.y * 0.002;
			float band = exp(-pow((sweep - mix(-0.2, 1.5, phase)) / 0.22, 2.0));
			light += glyph * sin(phase * 3.14159265) * (0.12 + 0.65 * band);
		}
	}
	COLOR = vec4(mix(source.rgb, vec3(1.0, 0.98, 0.82), clamp(light, 0.0, 0.8)), source.a * logo_opacity);
}
