shader_type spatial;
// Materiale unico di miniature, muri e arredi. Il colore e dipinto nei vertici (sRGB):
// alfa = lucidita (1 opaco, 0 metallo), UV.x = 1 dove va il colore di squadra.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 team : source_color = vec3(1.0);
uniform float rim = 0.0;
// 0 a colori, 1 spento: operatori che hanno finito le azioni.
uniform float faded : hint_range(0.0, 1.0) = 0.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;

varying vec3 local;
varying vec3 facing;

void vertex() {
	local = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec3 axis = abs(facing);
	vec2 uv = axis.y > max(axis.x, axis.z) ? local.xz : (axis.x > axis.z ? local.zy : local.xy);
	float detail = texture(grain, uv * 2.3).r;
	// Esponente sotto 2.2: schiarisce un poco i toni scuri, come una lumeggiatura.
	vec3 color = pow(COLOR.rgb, vec3(1.9)) * mix(vec3(1.0), team * 1.35, UV.x);
	color *= 0.84 + 0.32 * detail;
	color = mix(color, vec3(dot(color, vec3(0.3, 0.6, 0.1))) * 0.55, faded * 0.75);
	ALBEDO = color;
	float metal = 1.0 - smoothstep(0.2, 0.5, COLOR.a);
	METALLIC = metal * 0.55;
	ROUGHNESS = clamp(mix(0.30, 0.92, COLOR.a) + (0.5 - detail) * 0.15, 0.05, 1.0);
	SPECULAR = 0.35;
	// Filo di luce sul contorno: stacca la miniatura dal pavimento.
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = mix(color * 0.6 + vec3(0.10), team, 0.35) * edge * rim * (1.0 - faded) + vec3(1.0, 0.25, 0.15) * flash;
}
