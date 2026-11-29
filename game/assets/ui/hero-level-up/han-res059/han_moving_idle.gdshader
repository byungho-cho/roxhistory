shader_type canvas_item;

uniform sampler2D blade_atlas : source_color, filter_linear, repeat_disable;
uniform int idle_frame : hint_range(0, 95) = 0;
uniform float pulse_amount : hint_range(0.0, 1.0) = 0.0;
varying vec4 tint;

void vertex() {
    tint = COLOR;
}

void fragment() {
    vec2 pixel = TEXTURE_PIXEL_SIZE;
    vec2 top = vec2(mix(0.5*pixel.x, 1.0-0.5*pixel.x, UV.x),
                    mix(0.5*pixel.y, 0.5-0.5*pixel.y, UV.y));
    vec3 rgb = texture(TEXTURE, top).rgb;
    float opacity = texture(TEXTURE, top+vec2(0.0, 0.5)).r;
    vec2 local = UV*vec2(1280.0,1008.0)-vec2(407.0,106.0);
    vec2 cell_size = vec2(128.0,224.0);
    if (pulse_amount > 0.0 && all(greaterThanEqual(local, vec2(0.0))) && all(lessThan(local, cell_size))) {
        int f = clamp(idle_frame, 0, 95);
        vec2 cell = vec2(float(f % 12),float(f / 12));
        vec2 atlas_uv = (cell*cell_size+clamp(local,vec2(0.5),cell_size-0.5))/(cell_size*vec2(12.0,8.0));
        vec4 blue = texture(blade_atlas,atlas_uv);
        rgb = mix(rgb,blue.rgb,blue.a*pulse_amount);
    }
    COLOR = tint*vec4(rgb,opacity);
}
