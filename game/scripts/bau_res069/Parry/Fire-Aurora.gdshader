shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float phase = 0.0;
uniform float strength = 1.0;

void vertex() {
 vec2 p = (UV - 0.5) * 2.45;
 VERTEX.z += 0.16 * max(0.0, 1.0 - dot(p,p));
}

float glow(float distance_to_band, float width) {
 float x = distance_to_band / width;
 return exp(-x*x);
}

void fragment() {
 vec2 p = (UV - 0.5) * 2.45;
 float r = length(p);
 float angle = atan(p.y, p.x + 0.00001);
 float interior = 1.0 - smoothstep(0.87, 1.02, r);
 float rim = glow(r - 0.96, 0.038);
 float haze = glow(r - 0.95, 0.116);
 // Sloping folds drift through a translucent sheet; the silhouette stays smooth.
 float y = p.y + phase * 0.76;
 float fold = p.x * 0.85 + 0.26*sin(2.8*y + 0.6) + 0.18*y;
 float large = glow(fold + 0.31, 0.21);
 float small = glow(fold - 0.28 - 0.14*cos(2.6*y-0.4), 0.135);
 float curtain = (large + 0.67*small) * interior;
 float traveling = 0.5 + 0.5*cos(2.0*angle + phase*4.2 - 0.6);
 float impact = step(0.,phase)*exp(-max(0.,phase)*8.);
 float wave = step(0.,phase)*glow(r - max(0.,phase)*3.7,0.16)
              * exp(-max(0.,phase)*3.)*interior;
 float light = clamp(0.42*curtain + rim*(0.40+0.60*traveling) + 0.58*wave + 0.14*impact,0.,1.);
 vec3 copper = vec3(0.87,0.19,0.055);
 vec3 amber = vec3(1.,0.54,0.16);
 vec3 peach = vec3(1.,0.89,0.61);
 ALBEDO = mix(mix(copper,amber,smoothstep(0.,0.55,light)),peach,smoothstep(0.5,1.0,light));
 ALPHA = strength * clamp(0.10*interior + 0.43*curtain + 0.24*haze
                           + rim*(0.34+0.22*traveling) + 0.44*wave + 0.12*impact*interior,0.,0.95);
}
