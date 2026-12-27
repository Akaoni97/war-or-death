shader_type spatial;
// Un solo materiale per tutto: colore, usura e tipo di superficie stanno nei vertici.
// COLOR.rgb colore, COLOR.a occlusione | UV = ruvidita, metallo | UV2 = tipo, usura
uniform vec3 team : source_color = vec3(0.1, 0.35, 0.9);
uniform vec3 camo_a : source_color = vec3(0.36, 0.37, 0.26);
uniform vec3 camo_b : source_color = vec3(0.23, 0.26, 0.17);
uniform vec3 camo_c : source_color = vec3(0.45, 0.39, 0.28);
uniform vec3 camo_d : source_color = vec3(0.13, 0.12, 0.09);
uniform float detail = 1.0;
instance uniform vec4 carbonizzato = vec4(0.0);
instance uniform float materia_cotta = 0.0;
instance uniform float calore_residuo = 0.0;
uniform float rim = 0.0;
uniform float fog_on = 0.0;
uniform sampler2D fog_map : filter_linear, repeat_disable, hint_default_white;
uniform vec2 map_size = vec2(24.0, 18.0);
uniform sampler2D stoffa : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;   // da strumenti/tessuti_texture.py, solo per i soldati
uniform sampler2D attacchi : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform bool deposito = false;
uniform sampler2D grana : filter_linear_mipmap, repeat_enable;
uniform float ossa = 0.0; // 1 per i modelli con lo scheletro: CUSTOM0 e la posizione a riposo
varying vec3 op; varying float su;   // su: quanto la superficie guarda in alto
varying vec3 wp;
float h31(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h31(i), h31(i + vec3(1,0,0)), f.x), mix(h31(i + vec3(0,1,0)), h31(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(h31(i + vec3(0,0,1)), h31(i + vec3(1,0,1)), f.x), mix(h31(i + vec3(0,1,1)), h31(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { op = mix(VERTEX, CUSTOM0.xyz, ossa); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; su = normalize(MODEL_NORMAL_MATRIX * NORMAL).y; }
#include "res://mappe/officina.gdshaderinc"
void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(1.45)); float ao = COLOR.a; float kind = floor(UV2.x + 0.5); float r = UV.x;
	float px = length(fwidth(op));
	if (kind == 1.0) {
		vec3 q = op * vec3(9.0, 13.0, 9.0) * mix(1.0, 0.62, ossa);   // sui soldati macchie larghe: da lontano quelle fitte diventano rumore
		float n1 = vn(q) * 0.65 + vn(q * 2.7) * 0.35;
		float n2 = vn(q * 1.25 + 17.0) * 0.6 + vn(q * 3.1 + 5.0) * 0.4;
		float n3 = vn(q * 1.7 + 41.0) * 0.55 + vn(q * 4.3 + 9.0) * 0.45;
		c = camo_a;
		c = mix(c, camo_b, smoothstep(0.50, 0.53, n1));
		c = mix(c, camo_c, smoothstep(0.56, 0.59, n2));
		c = mix(c, camo_d, smoothstep(0.64, 0.66, n3));
	}
	if (kind == 3.0) c = team;
	if (kind == 6.0) c = mix(vec3(dot(team, vec3(0.3, 0.55, 0.15))), team, 0.80) * 0.46 * (c.r / 0.4767);   // tela consumata, non plastica
	if (kind == 7.0) c = team * 0.15;   // luce tattica della squadra
	if (kind == 4.0) c *= 0.9 + 0.2 * vn(op * 60.0);
	float grime = vn(op * 7.0) * 0.6 + vn(op * 23.0) * 0.4;
	if (kind < 4.0 || kind == 6.0 || kind == 8.0) c *= 0.82 + 0.36 * grime;
	c = mix(c, c * 1.8 + 0.035, clamp(UV2.y * (0.15 + grime) * 0.8, 0.0, 1.0));
	if (kind == 1.0 || kind == 2.0 || kind == 3.0) {
		// trama del tessuto: svanisce da lontano per non sfarfallare
		float w = sin((op.x + op.z) * 2100.0) * sin(op.y * 2100.0);
		c *= 1.0 + 0.16 * w * detail * clamp(1.0 - px * 700.0, 0.0, 1.0);
	}
	// soldati: trama vera (tela, cordura, fettucce, graffi) presa dalla posizione a riposo, cosi resta ferma sul corpo che si muove
	if (ossa > 0.5 && kind != 7.0) {
		vec3 ax = dFdx(op); vec3 ay = dFdy(op); vec3 nr = abs(cross(ax, ay)); vec3 eu; vec3 ev;
		if (nr.y > nr.x && nr.y > nr.z) { eu = vec3(1.0, 0.0, 0.0); ev = vec3(0.0, 0.0, 1.0); }
		else if (nr.x > nr.z) { eu = vec3(0.0, 0.0, 1.0); ev = vec3(0.0, 1.0, 0.0); }
		else { eu = vec3(1.0, 0.0, 0.0); ev = vec3(0.0, 1.0, 0.0); }
		vec2 uv = vec2(dot(op, eu), dot(op, ev)); vec2 ux = vec2(dot(ax, eu), dot(ax, ev)); vec2 uy = vec2(dot(ay, eu), dot(ay, ev));
		vec2 p = vec2(0.0); vec4 at = textureGrad(attacchi, uv * 3.1, ux * 3.1, uy * 3.1);
		if (kind == 1.0 || kind == 6.0) { p = (textureGrad(stoffa, uv * 3.6, ux * 3.6, uy * 3.6).rg * 2.0 - 1.0) * (kind == 1.0 ? 0.62 : 0.34); }
		else if (kind == 2.0 || kind == 8.0) {
			p = (textureGrad(stoffa, uv * 5.0, ux * 5.0, uy * 5.0).ba * 2.0 - 1.0) * 0.55;
			if (kind == 8.0) { vec4 m = textureGrad(attacchi, uv * 3.3, ux * 3.3, uy * 3.3); p += (m.rg * 2.0 - 1.0) * 1.0; }
		}
		// dalla pendenza sulla stoffa alla normale: le derivate sullo schermo fanno da ponte
		vec3 g = eu * p.x + ev * p.y; vec3 dx = dFdx(VERTEX); vec3 dy = dFdy(VERTEX); vec3 r1 = cross(dy, NORMAL); vec3 r2 = cross(NORMAL, dx); float det = dot(dx, r1);
		NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dot(g, ax) * r1 + dot(g, ay) * r2) + NORMAL * 1e-9);
		c *= 0.80 + 0.40 * at.a;   // polvere e sbiadito
		if (kind == 0.0) { c = mix(c, c * 2.2 + 0.05, at.b * (0.35 + 0.65 * step(0.05, UV2.y))); r += (at.a - 0.5) * 0.35; }
		c += vec3(0.030, 0.027, 0.022) * smoothstep(0.45, 0.0, op.y) * at.a;   // polvere sugli stivali
		c *= mix(0.86, 1.10, smoothstep(0.1, 1.5, op.y)) * mix(0.88, 1.30, smoothstep(0.0, 0.9, su));
	}
	c *= mix(mix(0.35, 0.22, ossa), 1.0, ao);
	if((deposito || officina>0.0) && ossa<0.5 && kind!=5.0 && kind!=7.0){
		if(officina>0.0){
			vec3 faccia=cross(dFdx(op),dFdy(op));
			finiture(c,r,op,px,grime,UV.y,UV2.y,faccia);
		}
	}
	if(deposito && ossa<0.5 && kind!=5.0 && kind!=7.0){
		vec2 uv_oggetto=vec2(op.x+op.z*0.77,op.y+op.z*0.59-op.x*0.23);
		vec3 t=texture(grana,uv_oggetto*1.35).rgb;
		float polvere=smoothstep(0.54,0.82,t.b+grime*0.17)*max(0.0,su);
		float bordo=smoothstep(0.35,0.88,UV2.y);
		float scuro=1.0-smoothstep(0.0,0.21,op.y);
		c*=0.94+(t.b-0.5)*0.82-0.23*scuro;
		c=mix(c,vec3(0.39,0.31,0.21),polvere*0.24);
		c=mix(c,vec3(0.23,0.126,0.065),bordo*UV.y*smoothstep(0.55,0.79,t.b)*0.65);
		r+=0.24*polvere+0.18*(t.b-0.5);
	}
	float seen = mix(1.0, texture(fog_map, wp.xz / map_size).r, fog_on);
	seen = smoothstep(0.15, 0.85, seen);
	// fuori dalla vista: scuro, spento e un po' freddo. L'inizio della riga serve a effetti/danni.gd, che ci mette prima i buchi.
	ALBEDO = c * mix(vec3(0.05, 0.06, 0.074), vec3(mix(1.0, 1.15, fog_on)), seen) + dot(c, vec3(0.3, 0.59, 0.11)) * vec3(0.094, 0.11, 0.136) * (1.0 - seen);
	float brace = 0.0;
	if (carbonizzato.w > 0.0 && ossa < 0.5) {
		vec3 v = op-carbonizzato.xyz;
		float cenere=vn(op*vec3(19.0,41.0,23.0));
		float vena=vn(op*vec3(12.0,88.0,17.0));
		float grumo=vn(op*7.0+vec3(4.5));
		float bordo=carbonizzato.w-length(v*vec3(1.,.88,1.))-.16*(cenere-.5)-.12*(grumo-.5);
		float strato=smoothstep(-.073,.14,bordo);
		float bordo_vivo=1.-smoothstep(.0,.056,abs(bordo));
		float crepa=1.-smoothstep(.013,.072,abs(vena-.5));
		vec3 patina=vec3(.14,.11,.09)+.26*cenere;
		float rugoso=.96;
		float vivo=crepa*.53+bordo_vivo*.45;
		if(materia_cotta==1.0){
			// Cartone sfaldato e cenere sul fronte caldo.
			patina=vec3(.095,.062,.032)+.34*smoothstep(.4,.82,cenere);
			patina+=vec3(.42,.33,.23)*bordo_vivo;
			vivo=crepa*.34+bordo_vivo;
		}else if(materia_cotta==2.0){
			float banda=sin(bordo*44.+cenere*3.)*.5+.5;
			patina=mix(vec3(.34,.24,.14),vec3(.14,.20,.27),banda)*(.61+grumo*.67);
			rugoso=.47+.31*cenere;
			vivo=0.;
		}else if(materia_cotta==3.0){
			patina=vec3(.23,.22,.21)+.36*cenere;
			vivo=0.;
		}else if(materia_cotta==4.0){
			patina=vec3(.085)+.21*vena+.12*cenere;
			vivo=crepa*.28+bordo_vivo*.3;
		}else if(materia_cotta==5.0){
			patina=vec3(.095,.083,.073)+.22*grumo;
			rugoso=.28+.38*vena;
			vivo=0.;
		}else{
			patina*=1.0-.54*crepa;
		}
		// Cenere opaca nelle cavità. Conserva la lettura delle assi anche a freddo.
		float cenere_fredda=smoothstep(.32,.72,cenere+.16*vena)*(1.-.78*crepa);
		vec3 polvere=vec3(.165,.156,.148)*cenere_fredda*mix(.11,1.,seen);
		if(materia_cotta==2. || materia_cotta==5.) polvere*=.35;
		ALBEDO=mix(ALBEDO,ALBEDO*patina+polvere,strato);
		r=mix(r,rugoso,strato);
		brace=calore_residuo*vivo*strato*smoothstep(.55,.79,grumo+.14*cenere);
	}
	AO = ao; AO_LIGHT_AFFECT = 0.55;
	if (ossa > 0.5 && (kind == 1.0 || kind == 2.0 || kind == 6.0 || kind == 8.0)) { r = 1.0; SPECULAR = 0.12 * mix(0.15, 1.0, seen); } else SPECULAR = 0.45 * mix(0.15, 1.0, seen);
	METALLIC = UV.y; ROUGHNESS = clamp(r + (grime - 0.5) * 0.25, 0.04, 1.0);
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	// contorno: poco colore di squadra e un filo di luce fredda dall'alto, non un neon
	EMISSION = mix(team * fr * rim, (team * 0.5 * rim + vec3(0.17, 0.20, 0.25) * smoothstep(-0.3, 0.7, su)) * fr, ossa) * seen;
	EMISSION += vec3(1.0,0.21,0.024)*brace*seen;
	if (kind == 5.0) EMISSION += c * 0.25;
	if (kind == 7.0) { SPECULAR = 0.0; EMISSION = (team + 0.02) * 1.0 * seen; }
}
