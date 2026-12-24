class_name ZainoZombie
extends Control
## Il riquadro a sinistra della SOPRAVVIVENZA ZOMBIE: dove e ferito il soldato scelto, cosa ha addosso e cosa ha nello zaino.
## Solo disegno: i dati sono di BattagliaZombie. Si chiude e si riapre con I (partita/partita_superstiti.gd).

const MISURA := Vector2(248, 288)
const SANO := Color(0.30, 0.36, 0.30)
const APERTA := Color(0.93, 0.20, 0.14)
const SPORCA := Color(0.86, 0.72, 0.26)
const ROTTA := Color(0.74, 0.55, 0.95)
const FERRO := Color(0.70, 0.76, 0.84)
const RIGA := [40.0, 82.0, 124.0, 166.0]     # una per parte del corpo
var _b: BattagliaZombie
var _id := -1
var _chiuso := false
var _lampi := {}              # [soldato, parte] -> quanto manca


func _init() -> void: custom_minimum_size = MISURA; mouse_filter = Control.MOUSE_FILTER_IGNORE; visible = false


func mostra(b: BattagliaZombie, id: int) -> void:
	if id >= 0: _id = id
	_b = b; visible = b != null and _id >= 0 and _id < b.ferite.size() and not _chiuso; queue_redraw()


func chiudi() -> void: _chiuso = not _chiuso; mostra(_b, _id)
func lampo(id: int, parte: int) -> void: if parte >= 0: _lampi[Vector2i(id, parte)] = 1.0; if _b != null and id < Battle.IN_SQUADRA: mostra(_b, id)


func _process(dt: float) -> void:
	if not visible: return
	for k in _lampi.keys(): _lampi[k] -= dt * 0.8; if _lampi[k] <= 0: _lampi.erase(k)
	queue_redraw()


## Il colore di una parte: verde spento se sta bene, rosso che batte se sanguina.
func _tinta(parte: int) -> Color:
	var f: Dictionary = _b.ferite[_id].get(parte, {}); var c := SANO
	if not f.is_empty(): c = ROTTA if f.tipo == Ferite.Tipo.FRATTURA else (SPORCA if f.chiusa else APERTA.darkened(0.25 + 0.25 * sin(Time.get_ticks_msec() * 0.006)))
	return c.lerp(Color.WHITE, 0.7 * _lampi.get(Vector2i(_id, parte), 0.0))


func _draw() -> void:
	if _b == null or _id < 0: return
	var u := _b.get_unit(_id) as UnitaCarte; draw_rect(Rect2(Vector2.ZERO, MISURA), Color(0.045, 0.05, 0.042, 0.88)); draw_rect(Rect2(Vector2.ZERO, MISURA), Color(Stile.KAKI, 0.45), false, 1.0); draw_rect(Rect2(0, 0, MISURA.x, 4), Stile.AMBRA)
	Stile.scrivi(self, Stile.TITOLI, Libreria.NOMI[u.role].to_upper(), Vector2(12, 26), 16, Stile.CHIARO, 3)
	if _b.febbre(u): var t := "FEBBRE"; Stile.scrivi(self, Stile.TITOLI, t, Vector2(MISURA.x - 12 - Stile.largo(Stile.TITOLI, t, 13), 25), 13, SPORCA, 3)
	_corpo(Vector2(52, 38)); for p in 4: _riga(p, u)
	draw_line(Vector2(10, 206), Vector2(MISURA.x - 10, 206), Color(Stile.KAKI, 0.35), 1.0); _armi(u)


# --- il corpo, visto di fronte. o = in alto al centro, alto 156

func _corpo(o: Vector2) -> void:
	var v: Dictionary = _b.vesti[_id]; const P := Ferite.Parte; var buio := Color(0, 0, 0, 0.75)
	# braccia, poi gambe, busto e testa: quello che viene dopo copre
	for s in [-1.0, 1.0]:
		var braccio := _spec([Vector2(15, 33), Vector2(23, 36), Vector2(30, 60), Vector2(33, 84), Vector2(27, 86), Vector2(22, 62), Vector2(15, 46)], s, o); _pezzo(braccio, _tinta(P.BRACCIA), buio); draw_circle(o + Vector2(30.5 * s, 90), 4.6, _tinta(P.BRACCIA), true, -1, true)
		if v.has(P.BRACCIA): _pezzo(_spec([Vector2(24, 72), Vector2(34, 70), Vector2(36, 93), Vector2(31, 98), Vector2(25, 94)], s, o), FERRO.darkened(0.15), buio)
		_pezzo(_spec([Vector2(1, 88), Vector2(16, 86), Vector2(16, 118), Vector2(13, 148), Vector2(5, 148), Vector2(3, 118)], s, o), _tinta(P.GAMBE), buio)
		_pezzo(_spec([Vector2(4, 146), Vector2(14, 146), Vector2(18, 155), Vector2(4, 155)], s, o), _tinta(P.GAMBE).darkened(0.2), buio)
		if v.has(P.GAMBE): _pezzo(_spec([Vector2(3, 128), Vector2(16, 128), Vector2(15, 146), Vector2(20, 156), Vector2(3, 156)], s, o), FERRO.darkened(0.15), buio)
	var busto := PackedVector2Array(); for q: Vector2 in [Vector2(-7, 27), Vector2(7, 27), Vector2(18, 33), Vector2(16, 60), Vector2(17, 90), Vector2(-17, 90), Vector2(-16, 60), Vector2(-18, 33)]: busto.append(o + q)
	_pezzo(busto, _tinta(P.BUSTO), buio)
	if v.has(P.BUSTO):
		for s in [-1.0, 1.0]: _pezzo(_spec([Vector2(1.5, 34), Vector2(8, 27), Vector2(20, 32), Vector2(18, 60), Vector2(19, 84), Vector2(2, 84)], s, o), Color(FERRO.darkened(0.15), 0.85), buio)
	draw_rect(Rect2(o + Vector2(-4, 21), Vector2(8, 8)), _tinta(P.TESTA).darkened(0.2)); draw_circle(o + Vector2(0, 13), 11.5, buio, true, -1, true); draw_circle(o + Vector2(0, 13), 10.5, _tinta(P.TESTA), true, -1, true)
	if v.has(P.TESTA):
		var casco := PackedVector2Array(); for i in 13: casco.append(o + Vector2(0, 13) + Vector2(cos(PI + i * PI / 12), sin(PI + i * PI / 12)) * 13.5)
		casco.append(o + Vector2(15, 15)); casco.append(o + Vector2(-15, 15)); _pezzo(casco, FERRO.darkened(0.15), buio)


func _spec(p: Array, s: float, o: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for q: Vector2 in p: out.append(o + Vector2(q.x * s, q.y))
	return out


func _pezzo(p: PackedVector2Array, c: Color, bordo: Color) -> void: draw_colored_polygon(p, c); var g := p.duplicate(); g.append(p[0]); draw_polyline(g, bordo, 1.4, true)


func _riga(parte: int, u: UnitaCarte) -> void:
	var y: float = RIGA[parte]; var f: Dictionary = _b.ferite[_id].get(parte, {}); const X := 104.0
	Stile.scrivi(self, Stile.PIANO, Ferite.PARTI[parte], Vector2(X, y + 10), 11, Color(Stile.KAKI, 0.9), 3)
	if f.is_empty(): Stile.scrivi(self, Stile.PIANO, "a posto", Vector2(X, y + 25), 13, Color(Stile.CHIARO, 0.45), 3)
	else:
		var osso: bool = f.tipo == Ferite.Tipo.FRATTURA; var c := ROTTA if osso else (SPORCA if f.chiusa else APERTA); var nome: String = "MORSO SPORCO" if f.chiusa else Ferite.TIPI[f.tipo]
		if f.chiusa and not f.febbre: nome += ", %d" % maxi(1, Ferite.FEBBRE_DOPO - f.da)
		Stile.scrivi(self, Stile.TITOLI, nome, Vector2(X, y + 24), 12, c, 3)
		Stile.scrivi(self, Stile.PIANO, Ferite.effetto(parte, f.tipo), Vector2(X, y + 37), 11, Color(Stile.CHIARO, 0.75), 3)
	var tiene: int = _b.vesti[_id].get(parte, 0)   # quante volte il pezzo addosso para ancora
	for i in tiene: Stile.tacca(self, Rect2(MISURA.x - 14 - i * 8, y + 2, 6, 9), FERRO)


# --- armi e zaino

func _armi(u: UnitaCarte) -> void:
	var l: Dictionary = _b.lame[_id]; var s: Dictionary = _b.fianco[_id]; var usa := not _b.in_uso(u).is_empty()
	_voce(224, "Coltello" if l.is_empty() else Arsenale.ARMI[l.quale].nome, "" if l.is_empty() or l.dura < 1 else "%d colpi" % l.dura, not l.is_empty(), false)
	_voce(243, "Nessuna seconda arma" if s.is_empty() else Arsenale.ARMI[s.quale].nome, "" if s.is_empty() else "%d colpi" % s.colpi, not s.is_empty(), usa)
	var x := 14.0
	for r in [["benda", _b.bende], ["disinfettante", _b.disinfettanti], ["stecca", _b.stecche]]:
		var n: int = r[1].get(_id, 0); var a := 1.0 if n > 0 else 0.28; _icona(r[0], Vector2(x + 10, 269), a); Stile.scrivi(self, Stile.TITOLI, "x%d" % n, Vector2(x + 25, 275), 15, Color(Stile.CHIARO, a), 3); x += 78


func _voce(y: float, nome: String, conta: String, vera: bool, in_mano: bool) -> void:
	if in_mano: draw_rect(Rect2(4, y - 13, MISURA.x - 8, 18), Color(Stile.AMBRA, 0.20))
	var c := Stile.AMBRA if in_mano else (Stile.CHIARO if vera else Color(Stile.CHIARO, 0.45)); Stile.scrivi(self, Stile.PIANO, nome, Vector2(12, y), 13, c, 3)
	if conta != "": Stile.scrivi(self, Stile.PIANO, conta, Vector2(MISURA.x - 12 - Stile.largo(Stile.PIANO, conta, 12), y), 12, Color(c, 0.85), 3)


func _icona(cosa: String, p: Vector2, a: float) -> void:
	match cosa:
		"benda": draw_circle(p, 9, Color(0.93, 0.92, 0.88, a), true, -1, true); draw_rect(Rect2(p - Vector2(5.5, 2), Vector2(11, 4)), Color(0.82, 0.14, 0.12, a)); draw_rect(Rect2(p - Vector2(2, 5.5), Vector2(4, 11)), Color(0.82, 0.14, 0.12, a))
		"disinfettante": draw_rect(Rect2(p + Vector2(-6, -4), Vector2(12, 14)), Color(0.45, 0.80, 0.90, a)); draw_rect(Rect2(p + Vector2(-3, -9), Vector2(6, 5)), Color(0.92, 0.94, 0.95, a)); draw_rect(Rect2(p + Vector2(-6, 0), Vector2(12, 5)), Color(0.95, 0.96, 0.96, a))
		_: for i in 2: draw_set_transform(p, 0.5 - i * 1.0); draw_rect(Rect2(-2.5, -10, 5, 20), Color(0.78, 0.58, 0.34, a)); draw_set_transform(Vector2.ZERO)
