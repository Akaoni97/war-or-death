shader_type spatial;
// Pavimento in un pezzo solo: 4 materiali scelti per cella, ombre di contatto, nebbia, celle evidenziate.
uniform sampler2DArray albedo_layers : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray normal_layers : filter_linear_mipmap, repeat_enable;
// Per cella: r = strato (0 cemento, 1 parquet, 2 asfalto, 3 terra), g = in vista.
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D marks : source_color, filter_nearest, repeat_disable;
uniform sampler2D contact : filter_linear, repeat_disable;
uniform vec2 grid;

void fragment() {
	vec2 at = UV * grid;
	vec4 info = texture(cells, UV);
	float layer = floor(info.r * 255.0 + 0.5);
	vec3 uv = vec3(at / 4.0, layer);
	vec4 surface = texture(albedo_layers, uv);
	float shade = texture(contact, UV).r;
	vec3 color = surface.rgb * mix(0.30, 1.0, shade);
	// Nebbia: scura e fredda, ma il materiale si intuisce.
	float grey = dot(color, vec3(0.3, 0.6, 0.1));
	color = mix(vec3(grey) * vec3(0.30, 0.36, 0.50), color, info.g);
	// Cella evidenziata: velo dentro, bordo pieno. Sotto si vede ancora il pavimento.
	vec4 mark = texture(marks, UV);
	vec2 centered = abs(fract(at) - 0.5);
	vec2 corner = max(centered - 0.34, 0.0);
	float distance_in = length(corner) + min(max(centered.x, centered.y) - 0.34, 0.0);
	float soft = fwidth(at.x) + 0.004;
	float inside = 1.0 - smoothstep(0.12 - soft, 0.12, distance_in);
	float border = inside * smoothstep(0.075 - soft, 0.075, distance_in);
	float cover = mark.a * (inside * 0.26 + border * 0.64);
	ALBEDO = mix(color, mark.rgb, cover);
	EMISSION = mark.rgb * cover * 0.16;
	NORMAL_MAP = texture(normal_layers, uv).rgb;
	NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = mix(surface.a, 0.8, mark.a * inside);
	SPECULAR = 0.3;
}
