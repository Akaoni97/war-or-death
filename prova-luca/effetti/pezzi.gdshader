shader_type spatial;
render_mode shadows_disabled;
// Assi e calcinacci rimasti a terra. COLOR: colore del pezzo.
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() { ALBEDO = COLOR.rgb * mix(0.28, 1.0, texture(fog_map, wp.xz / map_size).r); ROUGHNESS = 0.9; }
