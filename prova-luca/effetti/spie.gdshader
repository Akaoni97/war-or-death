shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// Lucine dei server: ognuna lampeggia con il suo ritmo.
varying vec3 c;
void vertex() { float k = fract(sin(floor(TIME * INSTANCE_CUSTOM.z) * 12.99 + INSTANCE_CUSTOM.w * 78.2) * 4375.5); c = COLOR.rgb * mix(0.08, 2.6, step(INSTANCE_CUSTOM.x, k)); }
void fragment() { ALBEDO = c; }
