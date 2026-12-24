class_name SchemaTattico
extends Control
## Lo schema animato di una squadra avversaria, visto dall'alto: loro del colore della scheda, noi in blu.
## Solo disegno. Punti in decimi di riquadro (0-1), un giro ogni DURATA secondi. Lampi piccoli e sfumati, niente schermo che lampeggia.

const DURATA := 6.0
const MURI := [Rect2(0.47, 0.0, 0.03, 0.26), Rect2(0.47, 0.74, 0.03, 0.26), Rect2(0.24, 0.40, 0.07, 0.20), Rect2(0.66, 0.40, 0.07, 0.20)]
const NOI := [Vector2(0.12, 0.34), Vector2(0.17, 0.52), Vector2(0.11, 0.70)]
## Per squadra: il percorso di ogni soldato come [istante 0-1, punto], e i tiri come [istante, chi, verso chi].
const MOSSE := {
	"swat": {giri = [
			[[0.0, Vector2(0.86, 0.42)], [0.22, Vector2(0.70, 0.30)], [0.40, Vector2(0.70, 0.30)], [0.62, Vector2(0.54, 0.42)]],
			[[0.0, Vector2(0.86, 0.60)], [0.22, Vector2(0.72, 0.70)], [0.40, Vector2(0.72, 0.70)], [0.62, Vector2(0.54, 0.60)]],
			[[0.0, Vector2(0.93, 0.36)], [0.26, Vector2(0.79, 0.34)], [0.42, Vector2(0.79, 0.34)], [0.66, Vector2(0.61, 0.36)]],
			[[0.0, Vector2(0.93, 0.52)], [0.26, Vector2(0.79, 0.50)], [0.42, Vector2(0.79, 0.50)], [0.66, Vector2(0.61, 0.52)]],
			[[0.0, Vector2(0.93, 0.68)], [0.26, Vector2(0.80, 0.68)], [0.42, Vector2(0.80, 0.68)], [0.66, Vector2(0.61, 0.68)]]],
		tiri = [[0.72, 0, 1], [0.80, 1, 1]]},
	"gis": {giri = [
			[[0.0, Vector2(0.90, 0.30)], [0.20, Vector2(0.55, 0.16)]], [[0.0, Vector2(0.90, 0.45)], [0.22, Vector2(0.76, 0.45)]], [[0.0, Vector2(0.95, 0.55)], [0.24, Vector2(0.76, 0.58)]],
			[[0.0, Vector2(0.90, 0.70)], [0.20, Vector2(0.55, 0.84)]], [[0.0, Vector2(0.95, 0.40)], [0.26, Vector2(0.88, 0.50)]]],
		noi = [[[0.0, Vector2(0.12, 0.34)]], [[0.0, Vector2(0.17, 0.52)], [0.40, Vector2(0.20, 0.33)], [0.62, Vector2(0.44, 0.50)]], [[0.0, Vector2(0.11, 0.70)]]],
		tiri = [[0.63, 0, 1], [0.67, 3, 1], [0.71, 1, 1]], cono = true},
	"spetsnaz": {giri = [
			[[0.0, Vector2(0.92, 0.22)], [0.42, Vector2(0.21, 0.26)]], [[0.0, Vector2(0.88, 0.38)], [0.40, Vector2(0.36, 0.34)], [0.52, Vector2(0.23, 0.44)]], [[0.0, Vector2(0.94, 0.50)], [0.24, Vector2(0.60, 0.50)], [0.46, Vector2(0.36, 0.50)]],
			[[0.0, Vector2(0.88, 0.64)], [0.42, Vector2(0.24, 0.66)]], [[0.0, Vector2(0.92, 0.80)], [0.46, Vector2(0.20, 0.82)]]],
		tiri = [[0.50, 0, 0], [0.55, 3, 1], [0.60, 4, 2]], scoppio = [0.30, Vector2(0.14, 0.52)]},
	"sas": {giri = [
			[[0.0, Vector2(0.90, 0.40)], [0.20, Vector2(0.58, 0.40)]], [[0.0, Vector2(0.94, 0.50)], [0.22, Vector2(0.62, 0.50)]], [[0.0, Vector2(0.90, 0.60)], [0.20, Vector2(0.58, 0.62)]],
			[[0.0, Vector2(0.90, 0.24)], [0.18, Vector2(0.62, 0.34)], [0.34, Vector2(0.44, 0.32)], [0.48, Vector2(0.32, 0.10)], [0.62, Vector2(0.15, 0.09)]],
			[[0.0, Vector2(0.90, 0.78)], [0.18, Vector2(0.62, 0.70)], [0.34, Vector2(0.44, 0.68)], [0.48, Vector2(0.32, 0.92)], [0.62, Vector2(0.15, 0.93)]]],
		tiri = [[0.30, 0, 1], [0.40, 2, 1], [0.50, 1, 1], [0.66, 3, 0], [0.70, 4, 2]], scia = [3, 4]},
	"delta": {giri = [
			[[0.0, Vector2(0.92, 0.30)], [0.18, Vector2(0.76, 0.44)], [0.40, Vector2(0.76, 0.44)], [0.48, Vector2(0.56, 0.30)], [0.70, Vector2(0.56, 0.30)], [0.80, Vector2(0.37, 0.40)]],
			[[0.0, Vector2(0.92, 0.70)], [0.18, Vector2(0.76, 0.57)], [0.40, Vector2(0.76, 0.57)], [0.48, Vector2(0.56, 0.70)], [0.70, Vector2(0.56, 0.70)], [0.80, Vector2(0.37, 0.60)]],
			[[0.0, Vector2(0.96, 0.42)], [0.20, Vector2(0.84, 0.36)], [0.44, Vector2(0.84, 0.36)], [0.54, Vector2(0.62, 0.42)]], [[0.0, Vector2(0.96, 0.58)], [0.20, Vector2(0.84, 0.64)], [0.44, Vector2(0.84, 0.64)], [0.54, Vector2(0.62, 0.58)]],
			[[0.0, Vector2(0.98, 0.50)], [0.24, Vector2(0.90, 0.50)], [0.46, Vector2(0.90, 0.50)], [0.58, Vector2(0.68, 0.32)]]],
		tiri = [[0.56, 0, 1], [0.59, 1, 1], [0.62, 2, 1], [0.65, 3, 1]], mirino = 1},
}

var squadra := "swat"
var colore := Color.WHITE
var tempo := 0.0


func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; clip_contents = true


func _process(dt: float) -> void: if is_visible_in_tree(): tempo = fmod(tempo + dt, DURATA); queue_redraw()


static func dove(giro: Array, t: float) -> Vector2:
	for i in range(1, giro.size()): if t < giro[i][0]: return giro[i - 1][1].lerp(giro[i][1], smoothstep(giro[i - 1][0], giro[i][0], t))
	return giro[-1][1]


func _draw() -> void:
	var d: Dictionary = MOSSE[squadra]; var t := tempo / DURATA; var vela := smoothstep(0.0, 0.05, t) * (1.0 - smoothstep(0.93, 1.0, t))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.055, 0.065, 0.075))
	for k in range(1, 13): draw_line(Vector2(k * size.x / 13, 0), Vector2(k * size.x / 13, size.y), Color(1, 1, 1, 0.035))
	for k in range(1, 7): draw_line(Vector2(0, k * size.y / 7), Vector2(size.x, k * size.y / 7), Color(1, 1, 1, 0.035))
	for m: Rect2 in MURI: draw_rect(Rect2(m.position * size, m.size * size), Color(0.34, 0.37, 0.41))
	var noi: Array = []; var loro: Array = d.giri.map(func(g: Array) -> Vector2: return dove(g, t) * size)
	for i in NOI.size(): noi.append((dove(d.noi[i], t) if d.has("noi") else NOI[i]) * size)
	var colpiti := {}
	for i in loro.size():
		if i in d.get("scia", []): for k in range(1, 9): draw_circle(dove(d.giri[i], maxf(0, t - k * 0.022)) * size, 2.0, Color(colore, vela * (0.5 - k * 0.055)))
		if d.get("cono", false) and t > 0.28: var verso: float = (Vector2(0.40, 0.50) * size - loro[i]).angle(); draw_colored_polygon(PackedVector2Array([loro[i], loro[i] + Vector2.from_angle(verso - 0.3) * 62, loro[i] + Vector2.from_angle(verso + 0.3) * 62]), Color(colore, 0.10 * vela))
	if d.has("scoppio"):
		var e: float = (t - d.scoppio[0]) / 0.12
		if e > 0 and e < 1: draw_circle(d.scoppio[1] * size, 8 + 24 * e, Color(1.0, 0.62, 0.25, 0.45 * (1 - e)), true, -1, true)
	for x in d.tiri:
		var e: float = (t - x[0]) / 0.05
		if e > 0: colpiti[x[2]] = maxf(colpiti.get(x[2], 0.0), minf(e, 1))
		if e > 0 and e < 1: draw_line(loro[x[1]], noi[x[2]], Color(1.0, 0.85, 0.55, 0.8 * (1 - e)), 2.0, true)
	for i in noi.size():
		draw_circle(noi[i], 6.0, Color(Stile.SQUADRA[0], vela * (1.0 - 0.7 * colpiti.get(i, 0.0))), true, -1, true)
		if d.get("mirino", -1) == i and t > 0.44: draw_arc(noi[i], 11.0, 0, TAU, 24, Color(colore, 0.8 * vela), 1.5, true)
	for p: Vector2 in loro: draw_circle(p, 7.5, Color(0, 0, 0, 0.6 * vela), true, -1, true); draw_circle(p, 6.0, Color(colore, vela), true, -1, true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.42, 0.45, 0.48, 0.5), false, 1.0)
