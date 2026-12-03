shader_type canvas_item;
render_mode unshaded;

uniform float age;
uniform float facing = 1.0;
varying vec2 field_offset;

void vertex() {
	field_offset = VERTEX - vec2(880.0, 420.0);
}

void fragment() {
	vec2 local = vec2(field_offset.x * facing, field_offset.y);
	vec2 ground = vec2(local.x, local.y / 0.405);
	float radius_at_pixel = length(ground);
	float angle = atan(ground.y, ground.x);
	float strength = 0.0;
	float core = 0.0;
	for (int i = 0; i < 3; i++) {
		float delay = i == 0 ? 0.0 : (i == 1 ? 0.105 : 0.23);
		float amplitude = i == 0 ? 1.0 : (i == 1 ? 0.66 : 0.38);
		float speed = 1.0 - float(i) * 0.14;
		float u = clamp((age - delay) / 0.97, 0.0, 1.0);
		if (u > 0.0 && u < 1.0) {
			float radius = 12.0 + speed * 820.0 * (1.0 - pow(1.0 - u, 1.6));
			float ripple = (2.0 + 0.023 * radius) * (sin(7.0 * angle + 1.1 * u) + 0.43 * sin(13.0 * angle - 2.0 * u));
			float distance_from_edge = radius_at_pixel - radius - ripple;
			float texture_strength = 0.73 + 0.20 * sin(14.0 * angle + u * 3.0) + 0.07 * sin(37.0 * angle - u * 4.0);
			float gain = amplitude * (1.0 - pow(u, 1.5)) * texture_strength * (0.77 + 0.23 * cos(angle));
			float core_width = distance_from_edge / (3.2 + 5.0 * u);
			float glow_width = distance_from_edge / (12.0 + 10.0 * u);
			float tail_width = (distance_from_edge + 24.0) / (28.0 + 18.0 * u);
			core += gain * exp(-core_width * core_width);
			strength += gain * (0.83 * exp(-glow_width * glow_width) + 0.22 * exp(-tail_width * tail_width));
		}
	}
	vec2 center_glow = vec2(local.x / 42.0, (local.y + 36.0) / 34.0);
	float contact = exp(-dot(center_glow, center_glow) - age * 11.0);
	float alpha = clamp(0.80 * strength + 0.60 * core + 0.8 * contact, 0.0, 0.94);
	float bright = clamp(0.86 * core + contact, 0.0, 1.0);
	COLOR = vec4(255.0, 109.0 + 132.0 * bright, 32.0 + 157.0 * bright, 255.0 * alpha) / 255.0;
}
