// Pezzi comuni ai pavimenti e ai muri delle mappe (non Magazzino, Ospedale e Avamposto). Li prepara Superfici (mappe/superfici.gd).
// Regola dei pavimenti: un colore per zona, giunti netti, poche macchie grandi. Lo sporco sta contro i muri, non sparso a caso: li sotto si devono leggere soldati e oggetti.
uniform sampler2D grana : filter_linear, repeat_enable;
uniform sampler2D piede : filter_linear, repeat_disable, hint_default_white;   // 0 contro un muro, 1 da mezza casella in la
float h21(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = p - i; f = f * f * (3.0 - 2.0 * f); return textureLod(grana, (i + f + 0.5) / 256.0, 0.0).r; }
float fbm(vec2 p) { return vn(p) * 0.5 + vn(p * 2.1 + 7.0) * 0.28 + vn(p * 4.7 + 3.0) * 0.14 + vn(p * 11.0) * 0.08; }
// 1 sulla mattonella, 0 nella fuga. Da lontano la fuga svanisce invece di sfarfallare
float fuga(vec2 q, float largo) { vec2 j = abs(fract(q) - 0.5); vec2 w = fwidth(q); float s = max(w.x, w.y); return mix(1.0 - smoothstep(0.5 - largo - s, 0.5 - largo + s * 0.5, max(j.x, j.y)), 1.0, clamp(s * 2.0 - 0.4, 0.0, 1.0)); }
// il bordo smussato: chiaro da una parte e scuro dall'altra, come se la luce venisse sempre da li
float smusso(vec2 q, float largo) { vec2 f = fract(q); float su = smoothstep(largo * 2.6, largo, min(f.x, f.y)); float giu = smoothstep(largo * 2.6, largo, min(1.0 - f.x, 1.0 - f.y)); return 1.0 + 0.16 * su - 0.18 * giu; }
// crepe sottili, solo in qualche punto: 1 dove e intero
float crepe(vec2 p, float quante) { float dove = smoothstep(1.0 - quante, 1.06 - quante, vn(p * 0.45 + 61.0)); return 1.0 - 0.55 * dove * smoothstep(0.016, 0.0, abs(fbm(p * 1.25 + 44.0) - 0.5)); }
