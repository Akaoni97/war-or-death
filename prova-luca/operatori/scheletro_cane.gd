class_name ScheletroCane
extends Scheletro
## Le stesse ossa di un uomo messe a quattro zampe (strumenti/morti.py): le braccia sono le zampe davanti, i "piedi" i metatarsi dietro.
## Nella Posa, mano e destra sono le zampe davanti, in metri del modello e non viste dal busto.

const GOMITO := Vector3(0, 0, -1)
const GARRETTO := Vector3(0, 0, 1)


func prepara(giunti: PackedVector3Array) -> void:
	super(giunti); _arto0.clear()
	for a in [[J_SPL, GOMITO], [J_SPR, GOMITO], [J_ANL, GARRETTO], [J_ANR, GARRETTO]]:
		var i: int = a[0]; var n: Vector3 = (g[i + 2] - g[i]).cross(a[1]).normalized(); _arto0.append(_asse(g[i + 1] - g[i], n)); _arto0.append(_asse(g[i + 2] - g[i + 1], n))


func applica(p: Posa) -> void:
	var pb := Basis(p.pel_q); var cb := Basis(p.chs_q); _metti(PEL, p.pel, pb)
	var c := p.pel + pb * (g[J_VITA] - g[J_PEL]); _metti(CHS, c, cb); _metti(HEAD, c + cb * (g[J_COLLO] - g[J_VITA]), Basis(p.head_q)); _metti(ARMA, c + cb * (g[J_ARMA] - g[J_VITA]), cb)
	for i in 2:
		var s: int = [J_SPL, J_SPR][i]; var h: int = [J_ANL, J_ANR][i]
		_arto(i * 2, AL + i * 2, c + cb * (g[s] - g[J_VITA]), p.mano if i == 0 else p.destra, g[s].distance_to(g[s + 1]), g[s + 1].distance_to(g[s + 2]), cb * GOMITO)
		var e := _arto(4 + i * 2, TL + i * 3, p.pel + pb * (g[h] - g[J_PEL]), p.pie[i], g[h].distance_to(g[h + 1]), g[h + 1].distance_to(g[h + 2]), pb * GARRETTO)
		_metti(FTL + i * 3, e, Basis(p.pie_q[i]))


# --- pose

static func fermo() -> Posa:
	var p := Posa.new(); p.pel = Vector3(0, 0.58, -0.26); p.chs_q = giro(2); p.head_q = giro(8, 0, 0); p.mano = Vector3(0.10, 0.09, 0.17); p.destra = Vector3(-0.10, 0.09, 0.11); p.libera = 1.0; p.libera_d = 1.0
	p.pie = [Vector3(0.10, 0.19, -0.40), Vector3(-0.10, 0.19, -0.33)]; return p


## Al galoppo: davanti e dietro si aprono e si chiudono, la schiena fa la molla.
static func galoppo(f: float) -> Posa:
	var w := f * TAU; var p := fermo(); p.pel = Vector3(0, 0.60 + 0.05 * sin(w), -0.26); p.pel_q = giro(-13 * cos(w)); p.chs_q = giro(11 * cos(w) - 3); p.head_q = giro(4 - 7 * cos(w))
	for i in 2:
		var a := w - 0.55 * i; var b := w + PI * 0.92 - 0.5 * i; var x := 0.09 if i == 0 else -0.09; var v := Vector3(x, 0.09 + 0.20 * maxf(0.0, sin(a)), 0.17 + 0.36 * cos(a))
		if i == 0: p.mano = v
		else: p.destra = v
		p.pie[i] = Vector3(x, 0.19 + 0.18 * maxf(0.0, sin(b)), -0.30 + 0.34 * cos(b)); p.pie_q[i] = giro(-38 * cos(b))
	return p


## 0 si schiaccia a terra, 1 vola addosso con la bocca aperta. scuoti: tira di lato quello che ha preso.
static func azzanna(k: float, scuoti := 0.0) -> Posa:
	var p := fermo(); p.pel = Vector3(0, lerpf(0.46, 0.60, k), lerpf(-0.36, 0.02, k)); p.pel_q = giro(lerpf(6, -20, k)); p.chs_q = giro(lerpf(8, -30, k), 14 * scuoti); p.head_q = giro(lerpf(12, -14, k), 26 * scuoti, 14 * scuoti)
	p.mano = Vector3(0.10, lerpf(0.09, 0.42, k), lerpf(0.16, 0.62, k)); p.destra = Vector3(-0.10, lerpf(0.09, 0.46, k), lerpf(0.10, 0.56, k)); p.pie = [Vector3(0.11, 0.19, lerpf(-0.42, -0.24, k)), Vector3(-0.11, 0.19, lerpf(-0.36, -0.18, k))]; return p


## Steso su un fianco, con le zampe da una parte.
static func a_terra(seme: int) -> Posa:
	var l := 1.0 if seme % 2 == 0 else -1.0; var p := fermo(); p.pel = Vector3(-0.05 * l, 0.115, -0.26); p.pel_q = giro(0, 0, 88 * l); p.chs_q = giro(0, 6 * l, 92 * l); p.head_q = giro(0, 16 * l, 104 * l)
	var su := Vector3(0.40 * l, 0.14, 0.34); var giu := Vector3(0.43 * l, 0.05, 0.16); p.mano = su if l > 0 else giu; p.destra = giu if l > 0 else su
	var dsu := Vector3(0.30 * l, 0.15, -0.52); var dgiu := Vector3(0.33 * l, 0.06, -0.36); p.pie = [dsu if l > 0 else dgiu, dgiu if l > 0 else dsu]; p.pie_q = [giro(0, 0, 88 * l), giro(0, 0, 88 * l)]; return p
