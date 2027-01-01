class_name SchedeHud
extends RefCounted
## Le schede della squadra, in basso a sinistra: piccole, e grande quella dell'operatore scelto. Il ritratto resta quello di sempre, attorno cambia con la modalita.

const T := preload("res://interfaccia/hud/tema_hud.gd")
const PICCOLA := Vector2(104, 152)
const GRANDE := Vector2(206, 194)
const STACCO := 9.0
const INCHIOSTRO := Color("1d1710")      # si scrive cosi sulla carta della SOPRAVVIVENZA ZOMBIE
## Dove sta la foto dentro la scheda (sinistra, alto, destra, basso), e la striscia sotto. Piccola e grande.
const FOTO := {zombie = [Vector4(7, 7, 7, 56), Vector4(9, 9, 9, 80)], dm = [Vector4.ZERO, Vector4.ZERO], inc = [Vector4(26, 0, 0, 46), Vector4(40, 0, 0, 72)], dif = [Vector4(6, 6, 6, 56), Vector4(7, 7, 7, 80)], est = [Vector4(7, 18, 7, 58), Vector4(9, 20, 9, 82)]}
var v: VestitoHud
var _penna := [-0.012, 0.010, 0.014, -0.011, 0.008]   # le foto appese non sono mai dritte


func _unita(i: int) -> UnitaCarte: return v.g.battle.get_unit(Battle.numero(v.g.viewer, i)) as UnitaCarte
func _larga(i: int) -> bool: return not v._di_giorno() and _unita(i).id == v.g.selected and _unita(i).is_alive()


func disponi(giu: float) -> void:
	var x := VestitoHud.LATO; var stretta := v._di_giorno(); var sei: bool = v.g.cards.size() > 5 and v.g.cards[5].visible   # in sei si stringono: i comandi cominciano sempre allo stesso punto
	for i in v.g.cards.size():
		var c: Control = v.g.cards[i]
		if not c.visible: continue
		var m := Vector2(184 if sei else GRANDE.x, GRANDE.y) if _larga(i) else Vector2(98 if stretta else (89 if sei else (106 if v.tema == "zombie" else 104)), PICCOLA.y); VestitoHud._posa(c, Rect2(Vector2(x, giu - m.y), m)); x += m.x + (6.0 if stretta or sei else STACCO)
		if v.tema == "zombie": c.pivot_offset = m / 2; c.rotation = _penna[i % 5] * (0.4 if _larga(i) else 1.0)


## Tutto quello che la scheda fa vedere.
func firma(i: int) -> Array:
	var d: Dictionary = v.g._scheda(_unita(i)); d.erase("ecg_picco"); return [d.hash(), _larga(i), snappedf(v.g._ecg_picco.get(_unita(i).id, 0.0), 0.05), _di_chi(i), v.accento(), Lingua.codice, _morso(i)]


## In due: di chi e.
func _di_chi(i: int) -> Array:
	if not v.g.in_due or i >= Battle.IN_SQUADRA or v.g.viewer != 0 and not v.g.a_squadre: return []
	var chi: int = v.g._di(_unita(i).id); return [(v.g._nome_di(chi) if chi != Giocatori.COMPUTER else "CPU").to_upper(), v.g._colore_di(chi)]


func _morso(i: int) -> bool:
	if not v._morti() or v.g._z() == null: return false
	return (v.g._z().ferite.get(_unita(i).id, {}) as Dictionary).values().any(func(q: Dictionary) -> bool: return q.tipo == Ferite.Tipo.MORSO)


func disegna(i: int) -> void:
	if v.g.battle == null: return
	var c: Control = v.g.cards[i]; var d: Dictionary = v.g._scheda(_unita(i)); var g := _larga(i); var tema := v.tema; var t := v.t; var ac := v.accento(); var r := Rect2(Vector2.ZERO, c.size); var k := int(g)
	var uscito := v.uscite != null and v.uscite.fuori(_unita(i).id); var morto: bool = d.vita <= 0 and not uscito; var fatto: bool = not morto and not g and (d.finito or d.get("velo", false)); var carta := tema == "zombie"; var chiara := carta or tema == "est"; var o: Vector4 = FOTO[tema][k]; var f := Rect2(o.x, o.y, r.size.x - o.x - o.z, r.size.y - o.y - o.w); var base := tema + ("_carta_g" if g else ("_carta_f" if uscito else "_carta"))
	if tema != "dm": T.pezzo(c, base, r)
	if tema == "dif" and g: c.draw_rect(r.grow(1.5), ac, false, 3.0)
	T.foto(c, T.ritratto(d.ruolo, d.squadra, morto or fatto), f, 24.0 if g and tema == "dm" else (14.0 if g else 0.0), Color(0.5, 0.5, 0.5) if morto else Color.WHITE, 14.0 if tema == "dm" else 0.0)
	if tema == "dm": T.pezzo(c, base, r)
	if tema == "inc": c.draw_rect(Rect2(0, f.end.y, r.size.x, r.size.y - f.end.y), Color(0.098, 0.106, 0.110, 0.96))
	if carta: T.pezzo(c, "zombie_vetro_g" if g else "zombie_vetro", r)
	var picco: float = v.g._ecg_picco.get(_unita(i).id, 0.0)
	if picco > 0.0: c.draw_rect(f, Color(t.poca, 0.45 * minf(picco, 1.0)))
	if d.sopra and not g: c.draw_rect(f, Color(1, 1, 1, 0.10))
	# numero e ruolo
	var nr := Rect2(f.position if tema != "inc" else Vector2.ZERO, ([Vector2(24, 24), Vector2(32, 30)] if tema != "inc" else [Vector2(26, 32), Vector2(40, 44)])[k]); var spento := fatto or morto; var nc := Color("04101f")
	match tema:
		"zombie": c.draw_rect(nr, Color("d8351f") if g else INCHIOSTRO); nc = Color("efe6d0")
		"dm": c.draw_rect(nr, ac if g else (Color("53606c") if spento else Color("3f94ff")))
		"inc":
			if g: c.draw_rect(nr, Color("141516"))
			nc = ac if g else t.testo
		"est": c.draw_rect(nr, ac if g else Color("1d2b26")); nc = Color("1a1408") if g else Color.WHITE
		"dif": c.draw_rect(nr, ac.darkened(0.45) if spento else ac)
	T.centro(c, t.nomi, str(d.numero), nr.get_center() + Vector2(0, nr.size.y * (0.30 if tema != "dm" else 0.34)), {zombie = [16, 21], dm = [22, 28], inc = [25, 36], dif = [17, 22], est = [18, 23]}[tema][k], nc)
	var lato := 26.0 if g else 19.0; var rm := Vector2(f.end.x - lato / 2 - 5, f.position.y + lato / 2 + 5) if tema != "inc" else Vector2(nr.size.x / 2, nr.end.y + lato / 2 + (8 if g else 4)); T.ruolo(c, d.ruolo, rm + Vector2(0, 1), lato + 1, Color(0, 0, 0, 0.6)); T.ruolo(c, d.ruolo, rm, lato, Color("f1efe6"))
	if tema != "est": for q in d.carte.size(): c.draw_rect(Rect2(f.end.x - 13, f.position.y + lato + 13 + q * 13, 7, 10).grow(1), Color(0, 0, 0, 0.7)); c.draw_rect(Rect2(f.end.x - 13, f.position.y + lato + 13 + q * 13, 7, 10), d.carte[q])   # le carte che ha in mano
	if morto: T.icona(c, "teschio", f.get_center() - Vector2(0, 10 if tema == "dm" else 0), 38, Color("efe6d0"))
	elif _morso(i): T.icona(c, "morso", f.get_center() + Vector2(0, 2), 34, Color(0, 0, 0, 0.7)); T.icona(c, "morso", f.get_center(), 30, Color("e8331c"))
	# nome, vita, azioni
	var a := 0.62 if spento else 1.0; var x := {zombie = 9.0, dm = 8.0, inc = 9.0, dif = 9.0, est = 9.0}[tema] as float; var w := r.size.x - x * 2; var y := r.size.y; var c1 := Color(INCHIOSTRO if chiara else t.testo, a); var nome: String = d.nome.to_upper(); var corpo: int = {zombie = [17, 29], dm = [21, 36], inc = [19, 33], dif = [15, 27], est = [18, 33]}[tema][k]
	if tema == "inc" and g: x = 13; w = r.size.x - 22
	T.scrivi(c, t.nomi, nome, Vector2(x, y - (47 if g else 36)), T.adatta(t.nomi, nome, corpo, w), c1 if not uscito else Color("0a5230"))
	if uscito: T.icona(c, "esci", Vector2(x + 8, y - 17), 16, Color("0a5230")); T.scrivi(c, T.FORTE, "È FUORI", Vector2(x + 21, y - 11), 17, Color("0a5230")); return
	var poca: bool = d.vita <= 2 and not morto; var pieno: Color = Color("c02815" if poca else ("4d6a24" if carta else "2f8a55")) if chiara else (t.poca if poca else t.vita); T.tacche(c, Rect2(x, y - (40 if g else 31), w, 10 if g else 7), maxi(d.vita, 0), d.vita_max, Color(pieno, a), Color(0, 0, 0, 0.22 if chiara else 0.6), 3 if g else 2)
	var yb := y - (18 if g else 13); var tutte := maxi(Unit.MAX_AP, d.azioni); var ca: Color = INCHIOSTRO if chiara else t.colpi; var la := 13.0 if g else 9.0
	if g:
		T.icona(c, "medico", Vector2(x + 7, yb), 14, c1); T.scrivi(c, T.FORTE, "%d/%d" % [maxi(d.vita, 0), d.vita_max], Vector2(x + 17, yb + 6), 17, c1); var xa := x + w - tutte * (la + 4) + 4; T.azioni(c, Vector2(xa, yb), d.azioni, tutte, la, ca, carta, Color(INCHIOSTRO, 0.6) if chiara else Color(1, 1, 1, 0.33)); T.destra(c, T.FORTE, "AZIONI", Vector2(xa - 5, yb + 6), 16, c1)
		if d.scudo > 0 or d.get("giubbotto", 0) > 0: _scudo(c, Vector2(x + 58, yb) if tema != "est" else Vector2(f.position.x + 6, f.end.y - 12), d, carta, 16)
	else:
		T.azioni(c, Vector2(x, yb), d.azioni, tutte, la, Color(ca, a), carta, Color(INCHIOSTRO, 0.6) if chiara else Color(1, 1, 1, 0.33))
		if d.scudo > 0 or d.get("giubbotto", 0) > 0: _scudo(c, Vector2(x + w - 24, yb) if tema != "est" else Vector2(f.position.x + 4, f.end.y - 11), d, carta, 15)
	if tema == "est": _tasche(c, Vector2(x + 58 if g else x + w, yb), d, g)
	_nota(c, d, g, f, carta)
	if not g and carta and (poca or _morso(i)): c.draw_rect(r.grow(1), Color("d8351f"), false, 2.0)
	var chi := _di_chi(i)
	if not chi.is_empty():
		var s: String = chi[0]; var cs := T.adatta(T.FORTE, s, 16, r.size.x - 14); var l := T.largo(T.FORTE, s, cs) + 16; var q := Rect2((r.size.x - l) / 2, -29 if carta else -25, l, 20); c.draw_rect(q, Color(0, 0, 0, 0.82)); c.draw_rect(Rect2(q.position.x, q.end.y, l, 2), chi[1]); T.centro(c, T.FORTE, s, Vector2(r.size.x / 2, q.end.y - 4), cs, chi[1])


## Le tasche dell'Estrazione: un segno per posto, del colore di quello che c'e dentro. Piccola: attaccate a destra.
func _tasche(c: Control, p: Vector2, d: Dictionary, g: bool) -> void:
	var m := Vector2(12, 16) if g else Vector2(9, 13); var n: int = maxi(v.uscite.tasche, d.carte.size()); var x := p.x if g else p.x - n * (m.x + 3) + 3
	for i in n:
		var q := Rect2(x + i * (m.x + 3), p.y - m.y / 2, m.x, m.y)
		if i < d.carte.size(): c.draw_rect(q, (d.carte[i] as Color).darkened(0.15))
		c.draw_rect(q.grow(-0.5), Color(INCHIOSTRO, 0.55), false, 1.0)


func _scudo(c: Control, p: Vector2, d: Dictionary, carta: bool, corpo: int) -> void:
	var col := Color("1f4f8f") if carta else T.AZZURRO; var n: int = d.scudo if d.scudo > 0 else d.giubbotto; T.icona(c, "scudo", p + Vector2(7, 0), 14, col); T.scrivi(c, T.FORTE, str(n), p + Vector2(16, 5), corpo, col)


## La nota del momento: a mano sulla foto nella SOPRAVVIVENZA ZOMBIE, in una fascetta altrove. Scudo e giubbotto hanno gia il loro simbolo.
func _nota(c: Control, d: Dictionary, g: bool, f: Rect2, carta: bool) -> void:
	var s: String = d.nota
	if s == "" or s.begins_with("SCUDO") or s.begins_with("GIUBBOTTO") or "×" in s or (not g and s.begins_with("DARDI")): return
	var y := f.end.y - 6 if v.tema != "dm" else c.size.y - (86 if g else 62)
	if carta: var m := Lingua.t(s).to_lower(); var k := T.adatta(T.MANO, m, 27 if g else 21, f.size.x - 6); T.scrivi(c, T.MANO, m, Vector2(f.position.x + 5, y), k, Color("ff5a3c") if d.nota_colore == Stile.POCA else (d.nota_colore as Color).lightened(0.25), 6); return
	var k := T.adatta(T.FORTE, s, 16 if g else 14, f.size.x - 14); var l := T.largo(T.FORTE, s, k); c.draw_rect(Rect2(f.position.x + 4, y - k, l + 10, k + 4), Color(0, 0, 0, 0.8)); T.scrivi(c, T.FORTE, s, Vector2(f.position.x + 9, y - 1), k, d.nota_colore)
