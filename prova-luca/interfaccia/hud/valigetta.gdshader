shader_type spatial;
// Il guscio della valigetta (strumenti/valigetta.py): stesso formato di mappe/uber.gdshader, con la tinta della modalita e quanto e vissuta.
// COLOR.rgb colore, COLOR.a occlusione | UV = ruvidita, metallo | UV2 = tipo, usura
uniform vec3 tinta : source_color = vec3(0.3);
uniform vec3 sotto : source_color = vec3(0.5);   // quello che esce dove la vernice e saltata
uniform float vissuta = 0.3;
uniform vec3 macchia : source_color = vec3(0.2, 0.1, 0.05);
uniform float sporca = 0.0;
uniform sampler2D grana : filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying vec3 n;
void vertex() { p = VERTEX; n = abs(NORMAL); }
vec4 tre(float k) { vec3 w = n / (n.x + n.y + n.z); return texture(grana, p.yz * k) * w.x + texture(grana, p.xz * k) * w.y + texture(grana, p.xy * k) * w.z; }
void fragment() {
	float a = tre(1.3).r; float b = tre(6.0).r; float f = tre(24.0).r;
	vec3 c = COLOR.rgb / 0.62 * tinta * (0.80 + 0.40 * a);
	float bordo = smoothstep(0.62 - vissuta * 0.45, 0.95 - vissuta * 0.35, UV2.y * (0.55 + b * 0.9));
	float graffio = smoothstep(0.80, 0.86, tre(3.4).r) * vissuta * 0.55;
	c = mix(c, sotto, clamp(bordo + graffio, 0.0, 1.0) * 0.75);
	c = mix(c, macchia * (0.6 + b * 0.8), smoothstep(0.62 - sporca * 0.30, 0.90 - sporca * 0.25, a * 0.7 + b * 0.35) * sporca);
	ALBEDO = c * mix(0.35, 1.0, COLOR.a); AO = COLOR.a; ROUGHNESS = clamp(UV.x + (f - 0.5) * 0.35 - bordo * 0.2, 0.15, 1.0); METALLIC = clamp(bordo, 0.0, 1.0) * 0.5;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(dFdx(f), dFdy(f), 0.0, 0.0)).xyz * 0.25);
}
