class_name FoglioRegole
extends LastraHud
## Le regole che si leggono la prima volta: in alto la partita in tre passi, sotto una casella per cosa, ognuna con la sua icona e il suo tasto. In fondo HO CAPITO.
## I testi li danno i partita_*.gd (_regole): {titolo, sotto, passi = [[icona, grande, piccolo]], voci = [[icona, nome, tasti, testo, colore]]}.

signal letto
const COLONNE := 4
var d := {}
var capito: Button


func prepara(quale: String, dati: Dictionary) -> void:
	veste(quale); d = dati
	if capito == null: capito = tasto(Rect2(MISURA.x / 2 - 170, MISURA.y - 88, 340, 66), {nome = "HO CAPITO"}, func() -> void: letto.emit(), true); capito.focus_mode = Control.FOCUS_NONE


func _scrivi() -> void:
	if d.is_empty(): return
	titolo(d.titolo, d.sotto); var n: int = d.passi.size(); var x0 := 44.0; var largo := MISURA.x - 2 * x0; var y := TESTA + 112
	# i tre passi, con la freccia in mezzo
	var stacco := 34.0; var lp := (largo - stacco * (n - 1)) / n
	for i in n:
		var p: Array = d.passi[i]; var r := Rect2(x0 + i * (lp + stacco), y, lp, 82); var carta := tema == "zombie"; var c: Color = INCHIOSTRO if carta else t.testo
		pezzo(foglio, {"coop": "dm"}.get(tema, tema) + "_passo", r)
		T.icona(foglio, p[0], r.position + Vector2(42, 41), 46, c if carta else t.accento)
		var cp := T.adatta(t.titoli, p[1], 31, lp - 92); T.scrivi(foglio, t.titoli, p[1], r.position + Vector2(78, 39), cp, c); T.scrivi(foglio, T.FORTE, p[2], r.position + Vector2(78, 65), T.adatta(T.FORTE, p[2], 20, lp - 92), Color(c, 0.86))
		if i < n - 1: var m := Vector2(r.end.x + stacco / 2, r.get_center().y); foglio.draw_colored_polygon(PackedVector2Array([m + Vector2(-8, -13), m + Vector2(10, 0), m + Vector2(-8, 13)]), t.accento)
	# le caselle
	y += 98; var s := 12.0; var m2 := casella()
	for i in d.voci.size():
		var v: Array = d.voci[i]; var r := Rect2(Vector2(x0 + (i % COLONNE) * (m2.x + s), y + (i / COLONNE) * (m2.y + s)), m2); var c: Color = v[4]
		foglio.draw_rect(r, Color(0, 0, 0, 0.42)); foglio.draw_rect(Rect2(r.position, Vector2(r.size.x, 3)), c); foglio.draw_rect(r.grow(-0.5), Color(1, 1, 1, 0.07), false, 1.0)
		T.icona(foglio, v[0], r.position + Vector2(29, 30), 34, c); var kx := r.end.x - 10
		for k: String in (v[2] as String).split(" ", false):   # il tasto, disegnato come un tasto
			var q := Rect2(kx - 27, r.position.y + 15, 27, 28); foglio.draw_rect(q, t.testo); T.centro(foglio, T.FORTE, k, Vector2(q.get_center().x, q.position.y + 21), 21, INCHIOSTRO); kx -= 32
		T.scrivi(foglio, t.nomi, v[1], r.position + Vector2(54, 39), T.adatta(t.nomi, v[1], 25, kx - r.position.x - 60), c)
		var dentro := Rect2(r.position + Vector2(13, 53), r.size - Vector2(24, 58)); var corpo := entra(v[3], dentro.size)
		paragrafo(v[3], dentro, corpo, Color("efe9da"))


func casella() -> Vector2: var righe := ceili(d.voci.size() / float(COLONNE)); return Vector2((MISURA.x - 88 - 12.0 * (COLONNE - 1)) / COLONNE, (MISURA.y - 310 - TESTA - 12.0 * (righe - 1)) / righe)
## Il corpo piu grande con cui il testo sta tutto nella casella.
static func entra(testo: String, spazio: Vector2) -> int:
	var corpo := 20
	while corpo > 14 and T.TESTO.get_multiline_string_size(Lingua.t(testo), HORIZONTAL_ALIGNMENT_LEFT, spazio.x, corpo).y > spazio.y: corpo -= 1
	return corpo
