shader_type canvas_item;
// Il colpo decisivo: a fuoco solo chi cade, il resto sfocato, freddo e scuro. Una passata sola, usa le copie ridotte dello schermo.
uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float forza = 0.0;
uniform float botta = 0.0;
uniform vec2 fuoco = vec2(0.5);
uniform float aspetto = 1.78;

void fragment() {
	vec2 d = (SCREEN_UV - fuoco) * vec2(aspetto, 1.0);
	float r = length(d);
	float lod = smoothstep(0.26, 0.85, r) * 2.6 * forza;
	vec2 verso = (SCREEN_UV - fuoco) * 0.045 * botta * smoothstep(0.08, 0.6, r);
	vec3 c = textureLod(schermo, SCREEN_UV, lod).rgb * 0.34;
	c += textureLod(schermo, SCREEN_UV - verso, lod).rgb * 0.26;
	c += textureLod(schermo, SCREEN_UV - verso * 2.0, lod).rgb * 0.22;
	c += textureLod(schermo, SCREEN_UV - verso * 3.0, lod).rgb * 0.18;
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 lavato = mix(c, vec3(g) * vec3(0.90, 1.0, 1.12), 0.62 * smoothstep(0.12, 0.55, r));
	lavato = mix(lavato, lavato * lavato * (3.0 - 2.0 * lavato), 0.35);
	lavato *= 1.12 - 0.72 * smoothstep(0.30, 1.05, r);
	COLOR = vec4(mix(c, lavato, forza), 1.0);
}
