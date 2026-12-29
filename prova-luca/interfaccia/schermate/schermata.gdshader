shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Il pannello di metallo di una modalita. Le immagini arrivano da strumenti/schermate_menu.py gia separate per lampada: qui si accendono, si sommano e si inclina tutto
// in prospettiva, con le altezze vere. Una luce segue il mouse. Misure in pixel di 1920x1080, contati dal centro del quadro.
uniform sampler2D base : filter_linear_mipmap, repeat_disable;       // colore gia moltiplicato per la copertura
uniform sampler2D rilievo : filter_linear, repeat_disable;           // direzione x, y e altezza
uniform sampler2D luci1 : filter_linear_mipmap, repeat_disable;
uniform sampler2D luci2 : filter_linear_mipmap, repeat_disable;
uniform sampler2D scritte : filter_linear, repeat_disable;
uniform sampler2D finestra : filter_linear, repeat_disable;
uniform vec2 quadro = vec2(1215.0, 1000.0);
uniform vec2 tela = vec2(1295.0, 1080.0);       // quanto e grande il rettangolo disegnato: c'e aria per l'inclinazione
uniform mat3 gira = mat3(1.0);
uniform vec4 vano = vec4(0.0);                  // la finestra: x, y, larga, alta
uniform float fondo_vano = 55.0;                // quanto sta indietro
uniform float lampada[8];
uniform vec3 colore[8];
uniform vec4 tasti[8];
uniform float premuto[8];
uniform float settima = 0.0;                    // GIOCA a sei: da questa altezza in giu il primo canale e INDIETRO, la lampada 7
uniform float ottava = 0.0;                     // GIOCA a sette: sotto questa altezza, nella meta destra, il primo canale e il settimo riquadro, la lampada 8
uniform vec2 lume = vec2(0.0);                  // dove punta la luce del mouse
uniform float lume_forza = 1.0;
uniform float lama = -2000.0;                   // riflesso che attraversa il metallo quando si apre
uniform vec4 dischi = vec4(0.0);                // cooperativa: x del primo, passo, y, raggio
uniform int tocca = 0;
uniform vec4 fila[2];                          // opzioni: file di spie del volume (x, y, larga, alta), una per luce della scena
uniform vec2 livello = vec2(1.0);
uniform float presenza = 1.0;
const float LONTANO = 2600.0;
const float ALTO = 130.0;

vec2 uv_di(vec2 p) { return p / quadro + 0.5; }
vec3 neutro(vec3 c) {   // stessa curva con cui sono state rese le immagini
	float p = max(c.r, max(c.g, c.b)); if (p < 0.76) return c;
	float d = 0.24; float n = 1.0 - d * d / (p + d - 0.76); c *= n / p; return mix(c, vec3(n), 1.0 - 1.0 / (0.15 * (p - n) + 1.0));
}
void fragment() {
	vec2 s = (UV - 0.5) * tela; vec3 o = transpose(gira) * vec3(0.0, 0.0, LONTANO); vec3 d = transpose(gira) * vec3(s, -LONTANO);
	vec2 lato = d.xy / d.z; vec2 a_zero = o.xy - lato * o.z;    // punto sul piano, e quanto si sposta per ogni pixel di altezza
	float h = 0.0; vec2 p = a_zero;
	if (dot(lato, lato) > 0.00002) for (int i = 6; i >= 0; i--) { float prova = ALTO * float(i) / 6.0; vec2 q = a_zero + lato * prova; float vera = texture(rilievo, uv_di(q)).b * ALTO; if (vera >= prova - 11.0) { h = min(vera, prova + 11.0); p = a_zero + lato * h; break; } }
	float giu = 0.0;
	for (int i = 0; i < 8; i++) { vec4 r = tasti[i]; vec2 c = r.xy + r.zw * 0.5; vec2 m = abs(p - c) - r.zw * 0.5; if (premuto[i] > 0.0 && max(m.x, m.y) < 0.0) { p = c + (p - c) * (1.0 + 0.022 * premuto[i]); giu = premuto[i]; } }
	vec2 uv = uv_di(p); bool fuori = min(min(uv.x, uv.y), min(1.0 - uv.x, 1.0 - uv.y)) < 0.0;
	vec4 b = fuori ? vec4(0.0) : texture(base, uv); vec3 c = b.rgb; float a = b.a;
	vec2 w = (a_zero - lato * fondo_vano - vano.xy) / vano.zw; vec2 w0 = (p - vano.xy) / vano.zw;
	if (vano.z > 0.0 && min(min(w0.x, 1.0 - w0.x) * vano.z, min(w0.y, 1.0 - w0.y) * vano.w) > -20.0 && a < 0.999) {   // un poco oltre il bordo: inclinando, li si vedrebbe il menu dietro
		vec2 bordo = min(w0, 1.0 - w0) * vano.zw; float ombra = mix(0.35, 1.0, smoothstep(0.0, 26.0, min(bordo.x, bordo.y)));   // la scena sta dietro la cornice
		c += texture(finestra, (w - 0.5) * 0.965 + 0.5).rgb * ombra * (1.0 - a); a = 1.0;
	}
	// scritte in rilievo: ombra sotto, filo di luce sopra
	vec4 t = fuori ? vec4(0.0) : texture(scritte, uv); vec2 e = 1.0 / quadro; float sotto = texture(scritte, uv - e * vec2(1.6, 2.4)).a; float su = texture(scritte, uv - e * vec2(0.0, 1.0)).a;
	c *= 1.0 - 0.72 * sotto * (1.0 - t.a); if (t.a > 0.001) c = mix(c, t.rgb / t.a * (0.86 + 0.40 * clamp(t.a - su, 0.0, 1.0)), t.a);
	c = pow(max(c, vec3(0.0)), vec3(2.2)) * (1.0 - 0.22 * giu);
	// le lampade
	vec3 l1 = texture(luci1, uv).rgb; vec3 l2 = texture(luci2, uv).rgb; l1 *= l1 * 4.0; l2 *= l2 * 4.0;
	if (dischi.w > 0.0 && abs(p.y - dischi.z) < dischi.w && p.x > dischi.x - dischi.w && p.x < dischi.x + dischi.y * 4.0 + dischi.w) { int k = int(round((p.x - dischi.x) / dischi.y)); if (abs(p.x - dischi.x - float(k) * dischi.y) < dischi.w) l2.gb *= k == tocca ? 1.25 : 0.16; }
	for (int i = 0; i < 2; i++) { vec2 q = (p - fila[i].xy) / max(fila[i].zw, vec2(1.0)); if (fila[i].z > 0.0 && min(min(q.x, q.y), min(1.0 - q.x, 1.0 - q.y)) > 0.0 && q.x > livello[i]) { if (i == 0) l2.g *= 0.03; else l2.b *= 0.03; } }
	int uno = settima > 0.0 && p.y > settima && p.x < 0.0 ? 6 : (settima != 0.0 && ottava != 0.0 && p.y > ottava && p.x > 0.0 ? 7 : 0); vec3 l = l1.r * colore[uno] * lampada[uno] + l1.g * colore[1] * lampada[1] + l1.b * colore[2] * lampada[2] + l2.r * colore[3] * lampada[3] + l2.g * colore[4] * lampada[4] + l2.b * colore[5] * lampada[5];
	// la luce del mouse, e la lama che passa quando si apre
	vec3 r = texture(rilievo, uv).rgb; vec3 n = vec3(r.r * 2.0 - 1.0, 1.0 - r.g * 2.0, 0.0); n.z = sqrt(max(0.05, 1.0 - dot(n.xy, n.xy))); n = normalize(gira * n);
	vec3 v = vec3(lume - p, 210.0 - h); float quanto = lume_forza * exp(-dot(v.xy, v.xy) / 90000.0); vec3 vl = normalize(v); float lucido = smoothstep(0.02, 0.45, dot(c, vec3(0.33)));
	float sp = pow(max(dot(n, normalize(vl + vec3(0.0, 0.0, 1.0))), 0.0), 38.0); vec3 g = c * max(dot(n, vl), 0.0) * 0.50 + vec3(1.0, 0.88, 0.70) * sp * (0.018 + 0.42 * lucido);
	float la = exp(-pow((p.x + p.y * 0.45 - lama) / 46.0, 2.0)); g = g * quanto + c * la * 1.7 + vec3(1.0, 0.93, 0.82) * la * 0.10 * lucido;
	float metallo = vano.z > 0.0 && b.a < 0.5 ? 0.0 : 1.0; c += l + g * metallo;
	COLOR = vec4(pow(neutro(c), vec3(1.0 / 2.2)) * a, a) * presenza;
}
