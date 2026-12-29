class_name PassoVista
## Come si legge il PASSO VERO (carte/andatura.gd) prima di muovere: i segni sulle caselle e le parole del cartellino. Solo disegno, i conti sono in Andatura.
##   Un tondo verde: ci si arriva cauti. Niente: passo normale. Due frecce arancio: ci si arriva di corsa.

const CAUTO := Color("8fe08a")
const CORSA := Color("ff9a4d")
const SFINITO := Color("ff6a55")
const TITOLI := {Andatura.Passo_.CAUTO: "VAI CAUTO", Andatura.Passo_.NORMALE: "VAI QUI", Andatura.Passo_.CORSA: "CORRI QUI"}


static func _u(g: Node3D) -> UnitaCarte:
	var u := g.battle.get_unit(g.selected) as UnitaCarte if g.battle is BattagliaPotenziata else null
	return u if u != null and Andatura.vale(u) and g.reach_da == u.cell else null   # si e appena mosso: le caselle sono ancora quelle di prima


static func tinta(andatura: int) -> Color: return CAUTO if andatura == Andatura.Passo_.CAUTO else (CORSA if andatura == Andatura.Passo_.CORSA else Color.WHITE)


## I segni su tutte le caselle dove puo andare. Quella sotto il puntatore ha gia la strada.
static func segni(g: Node3D) -> void:
	var u := _u(g)
	if u == null or g.reach.is_empty(): return
	var vie: Dictionary[Vector2i, Vector2i] = g.reach.duplicate(); vie[u.cell] = u.cell; var come: Dictionary = g.battle.andature(u, vie); var su: Control = g.over; var cam: Camera3D = g.rig.cam
	for c: Vector2i in come:
		if c == u.cell or c == g.hover or come[c] == Andatura.Passo_.NORMALE: continue
		var m := Mappa.at(c) + Vector3(0, 0.05, 0)
		if not Tratto.davanti(cam, m): continue
		if come[c] == Andatura.Passo_.CAUTO:
			var giro := PackedVector2Array()
			for i in 17: giro.append(cam.unproject_position(m + Vector3(cos(i * TAU / 16), 0, sin(i * TAU / 16)) * 0.13))
			su.draw_polyline(giro, Color(0, 0, 0, 0.45), 4.0, true); su.draw_polyline(giro, Color(CAUTO, 0.85), 2.0, true)
		else:
			var d := Vector3(c.x - vie[c].x, 0, c.y - vie[c].y); var l := Vector3(-d.z, 0, d.x)
			for k in 2:
				var punta := m + d * (0.02 + 0.17 * k); var f := PackedVector2Array([cam.unproject_position(punta - d * 0.14 + l * 0.17), cam.unproject_position(punta), cam.unproject_position(punta - d * 0.14 - l * 0.17)])
				su.draw_polyline(f, Color(0, 0, 0, 0.45), 5.0, true); su.draw_polyline(f, Color(CORSA, 0.9), 2.6, true)


## Cosa succede ad andare in quella casella: {andatura, titolo, tinta, mira, fiato, righe = [[testo, colore]], rumore}. Vuoto se le regole del passo non valgono.
static func arrivo(g: Node3D, c: Vector2i) -> Dictionary:
	var u := _u(g)
	if u == null or c == u.cell or not g.reach.has(c): return {}
	var b: BattagliaPotenziata = g.battle; var a := b.andatura_per(u, c); var f := Andatura.dopo(u, a, b.fatica_di(u)); var m := b.mira_arrivo(u, a); var righe := []
	righe.append(["mira %+d" % m if m != 0 else "mira ferma", CAUTO if m > 0 else (SFINITO if m < -15 else (CORSA if m < 0 else Color.WHITE))])
	if f > u.fiato: righe.append(["arrivi affannato" if f == Andatura.Fiato.AFFANNATO else "arrivi sfiancato", SFINITO if f == Andatura.Fiato.SFIANCATO else CORSA])
	elif u.fiato > Andatura.Fiato.FRESCO and a == Andatura.Passo_.CAUTO and u.sforzi < 1: righe.append(["riprendi un po' di fiato", CAUTO])
	if a == Andatura.Passo_.CORSA: righe.append(["niente guardia, e sei esposto", CORSA])
	return {andatura = a, titolo = TITOLI[a], tinta = tinta(a), mira = m, fiato = f, righe = righe, rumore = Passo.sentito(u, a, f, u.mosse)}


## Il fiato corto, e quanto dura (Luca: di ogni malus si vede per quanto tempo). Vuoto se e fresco.
static func fiatone(u: UnitaCarte) -> Array:
	if u == null or not Andatura.vale(u) or u.fiato == Andatura.Fiato.FRESCO: return []
	if u.fiato == Andatura.Fiato.AFFANNATO: return ["AFFANNATO: mira %d" % Andatura.MIRA_FIATO[1], "passa in 1 turno, fermo o cauto", CORSA]
	return ["SFIANCATO: mira %d, non corre" % Andatura.MIRA_FIATO[2], "passa in 1 turno fermo, o 2 cauti", SFINITO]
