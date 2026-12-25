shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://interfaccia/schermate/fumo.gdshaderinc"
void fragment() { ALBEDO = pow(clamp(fondo(UV), 0.0, 1.0), vec3(2.0)); }
