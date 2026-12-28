// Le caselle dove un soldato puo camminare, come le vuole chi gioca (Impostazioni). I valori li mette Caselle (effetti/caselle.gd).
// casella_stile -1: la Base di sempre, disegnata dal pavimento come prima. Vale solo per il movimento: bersagli e gadget non cambiano.
// Le segnature sul pavimento sono per chi gioca: la camera della Modalita video (video/modo_video.gd) non le vede.
#define CASELLE_VISTE ((CAMERA_VISIBLE_LAYERS & 524288u) != 0u ? 1.0 : 0.0)
uniform int casella_stile = -1;   // 0 Base con altro colore o forza, 1 contorno, 2 angoli, 3 punti, 4 velo, 5 tratteggio
uniform vec3 casella_tinta = vec3(0.05, 0.42, 1.0);
uniform float casella_forza = 1.0;
uniform vec2 casella_qui = vec2(-9.0);   // dove sta chi si muove: conta come dentro, se no il contorno gli fa un riquadro attorno

float casella_fuori(sampler2D celle, vec2 grande, vec2 c) { if (distance(c, casella_qui) < 0.5) return 0.0; return any(lessThan(c, vec2(0.0))) || any(greaterThanEqual(c, grande)) ? 1.0 : (int(texelFetch(celle, ivec2(c), 0).g * 255.0 + 0.5) == 1 ? 0.0 : 1.0); }

// una riga larga `mezza` per parte attorno a `centro`, che da lontano non sfarfalla
float casella_riga(float d, float centro, float mezza, float px) { float m = max(mezza, px * 0.6); return (1.0 - smoothstep(m - px * 0.5, m + px * 0.8, abs(d - centro))) * min(1.0, mezza / m + 0.25); }

// c: colore del pavimento, em: luce sua. p: dove siamo, in caselle.
void casella(inout vec3 c, inout vec3 em, vec2 p, float px, float quanto, vec2 grande, sampler2D celle) {
	vec2 f = fract(p); vec2 q = floor(p); vec2 e = min(f, 1.0 - f); float ed = min(e.x, e.y);
	float riga = 0.0; float pieno = 0.0;
	if (casella_stile == 0) { riga = casella_riga(ed, 0.065, 0.015, px); pieno = step(0.05, ed); }
	else if (casella_stile == 4) { pieno = 0.85; }
	else if (casella_stile == 2) {
		float b = casella_riga(ed, 0.10, 0.020, px); vec2 l = 0.5 - abs(f - 0.5);
		riga = b * step(0.09, min(l.x, l.y)) * (1.0 - smoothstep(0.27, 0.29 + px, max(l.x, l.y))); pieno = 0.10;
	} else if (casella_stile == 3) {
		float d = length(f - 0.5); float g = max(0.085, px * 1.3); riga = 1.0 - smoothstep(g - px, g + px * 0.6, d); pieno = 0.10;
	} else {   // solo dove finisce la zona: i lati e gli angoli che danno su una casella dove non si arriva
		vec2 v = sign(f - 0.5); float fx = casella_fuori(celle, grande, q + vec2(v.x, 0.0)); float fy = casella_fuori(celle, grande, q + vec2(0.0, v.y)); float fa = casella_fuori(celle, grande, q + v);
		float d = min(fx > 0.5 ? e.x : 1.0, fy > 0.5 ? e.y : 1.0);
		if (fx < 0.5 && fy < 0.5 && fa > 0.5) d = min(d, length(e));
		else if (fx > 0.5 && fy > 0.5) { vec2 k = max(0.22 - e, vec2(0.0)); d = min(max(e.x, 0.22) < 0.2201 && max(e.y, 0.22) < 0.2201 ? 0.22 - length(k) : d, d); }
		float taglio = casella_stile == 5 ? smoothstep(0.30 - px, 0.30 + px, abs(fract((fx > 0.5 && e.x < e.y || fy < 0.5 ? p.y : p.x) * 2.0) - 0.5) + 0.05) : 1.0;
		riga = casella_riga(d, 0.075, 0.026, px) * (casella_stile == 5 ? 1.0 - taglio : 1.0); pieno = (casella_stile == 5 ? 0.10 : 0.12) + 0.38 * exp(-max(d - 0.08, 0.0) * 7.0) * step(0.05, d) * (casella_stile == 5 ? 0.5 : 1.0);
	}
	riga = clamp(riga, 0.0, 1.0); float chiaro = 0.03 + dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, chiaro * casella_tinta * 1.25, clamp(max(riga * 0.9, pieno * 0.82) * min(casella_forza, 1.2), 0.0, 1.0) * quanto);
	em = casella_tinta * (riga * (casella_stile == 0 ? 0.95 : 0.80) + pieno * 0.11) * casella_forza * quanto;
}
