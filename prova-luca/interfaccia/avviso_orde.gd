class_name AvvisoOrde
extends Control
## In alto a destra: a che orda siamo, quante ne mancano, quanti morti restano. E la scritta grande quando un'orda entra o e respinta.
## Non dice mai cosa sta per arrivare, ne da dove (scelta di Luca, 25/12/2026).

const RIQUADRO := Vector2(286, 104)
const DURA := 2.6
const SCHEDA_DURA := 4.2
const OTTONE := Color(0.96, 0.76, 0.34)
const VIOLA := Color(0.82, 0.56, 1.0)
const VERDE := Color(0.45, 1.0, 0.60)
var vesti := Callable()          # chi lo disegna al posto suo (interfaccia/hud/vestito_hud.gd)
var ondata := 0
var pulite := 0
var quante := Ondate.QUANTE      # le orde di questa partita
var capi: Array[bool] = []       # in quali c'e un boss
var restano := 0
var fase := BattagliaOndate.Fase.PAUSA
var _mostrati := 0.0             # il numero che scende
var _botto := 0.0                # quando ne cade uno
var _t := DURA
var _titolo := ""
var _sotto := ""
var pausa := "PAUSA"            # come si chiama il tempo fra due orde, e cosa ci si fa ("" = le frasi di sempre)
var pausa_dice := ""
var _colore := VIOLA
var _arma := ""                  # appena trovata
var _scarti := []
var _chi := ""
var _colpi := 0                 # quanti ne ha dentro, secondo chi la prende
var _t_arma := 99.0


func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE; set_anchors_preset(Control.PRESET_FULL_RECT); texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func ricomincia() -> void: _t = DURA; _t_arma = 99.0; restano = 0; _mostrati = 0.0; queue_redraw()
func annuncia(titolo: String, sotto: String, c: Color) -> void: _titolo = titolo; _sotto = sotto; _colore = c; _t = 0.0


## La scheda di un'arma del roster appena trovata: com'e fatta e i suoi numeri.
func trovata(quale: String, ruolo: int) -> void: _arma = quale; _scarti = _righe(quale); _t_arma = 0.0; _chi = Libreria.NOMI[ruolo].to_upper(); _colpi = Munizioni.in_zombie(ruolo) if Munizioni.lunga(quale) else 0
func _righe(q: String) -> Array: var a: Dictionary = Armeria.ARMI[q]; return [["DANNO", str(a.danno)], ["AI RIPARI", str(a.coperto)], ["MIRA", "%d%%" % a.mira], ["CASELLE", str(a.gittata)]]


func aggiorna(b: BattagliaOndate) -> void:
	var n := b.rimasti() if b.fase == BattagliaOndate.Fase.ORDA else 0
	if n < restano: _botto = 1.0
	if n > restano: _mostrati = n
	if quante != b.quante_orde() or capi.is_empty(): quante = b.quante_orde(); capi.assign(range(quante).map(func(i: int) -> bool: return b.orda_di(i + 1).has("capi")))
	ondata = b.ondata; pulite = b.pulite; fase = b.fase; restano = n; queue_redraw()


func _process(dt: float) -> void:
	if not visible: return
	_t += dt; _t_arma += dt; _botto = move_toward(_botto, 0.0, dt * 2.5); _mostrati = move_toward(_mostrati, restano, dt * 12.0); queue_redraw()


func _draw() -> void:
	if vesti.is_valid(): vesti.call(self); return
	_conto()
	if _t_arma < SCHEDA_DURA: _scheda()
	if _t < DURA: _scritta()


func _conto() -> void:
	var p := Vector2(size.x - RIQUADRO.x - 14, 14); var orda := fase == BattagliaOndate.Fase.ORDA; var c := VIOLA if orda else VERDE
	Stile.fascia(self, Rect2(p, RIQUADRO), c, 14.0, Color(0.07, 0.05, 0.09, 0.95))
	var testa := "USCITA APERTA" if fase == BattagliaOndate.Fase.FUGA else ("ORDA %d" % ondata if orda else pausa); Stile.scrivi(self, Stile.TITOLI, testa, p + Vector2(16, 36), 27 if fase != BattagliaOndate.Fase.FUGA else 22, c, 4)
	if orda:
		Stile.scrivi(self, Stile.PIANO, "di %d" % quante, p + Vector2(22 + Stile.largo(Stile.TITOLI, testa, 27), 35), 16, Stile.KAKI, 3)
		var n := str(ceili(_mostrati)); var g := 40 + roundi(10 * _botto); var x := p.x + RIQUADRO.x - 16 - Stile.largo(Stile.TITOLI, n, g)
		Stile.scrivi(self, Stile.TITOLI, n, Vector2(x, p.y + 47), g, Color.WHITE.lerp(VIOLA, 1.0 - _botto), 4); Stile.scrivi(self, Stile.PIANO, "MORTI RIMASTI", Vector2(p.x + RIQUADRO.x - 16 - Stile.largo(Stile.PIANO, "MORTI RIMASTI", 12), p.y + 64), 12, Stile.KAKI, 3)
		Stile.scrivi(self, Stile.PIANO, "%d respinte" % pulite, p + Vector2(16, 60), 14, Color(Stile.CHIARO, 0.75), 3)
	else: Stile.scrivi(self, Stile.PIANO, "arrivateci vivi: basta che ne esca uno" if fase == BattagliaOndate.Fase.FUGA else pausa_dice if pausa_dice != "" else ("frugate, curatevi, piazzatevi" if pulite > 0 else "avete un round per sistemarvi"), p + Vector2(16, 60), 14, Color(Stile.CHIARO, 0.85), 3)
	var l := (RIQUADRO.x - 32) / quante; var batte := 0.55 + 0.45 * sin(Time.get_ticks_msec() * 0.006)
	for i in quante:
		var r := Rect2(p + Vector2(16 + i * l, 78), Vector2(l - 4, 11)); var boss: bool = (i < capi.size() and capi[i]) and i < ondata   # chi non l'ha ancora vista non lo sa
		Stile.tacca(self, r, VERDE if i < pulite else (Color(VIOLA, batte) if i == ondata - 1 and orda else Color(1, 1, 1, 0.13)))
		if boss: draw_circle(r.get_center() - Vector2(0, 11), 2.5, PedinaMorto.CAPO, true, -1, true)


func _scheda() -> void:
	var k := smoothstep(0.0, 0.22, _t_arma) * (1.0 - smoothstep(SCHEDA_DURA - 0.3, SCHEDA_DURA, _t_arma)); var m := Vector2(276, 140); var p := Vector2(size.x - (m.x + 14) * k, 354)   # sotto le schede dei mostri, sopra le carte
	var a: Dictionary = Armeria.ARMI[_arma]
	Stile.fascia(self, Rect2(p, m), OTTONE, 14.0, Color(0.075, 0.065, 0.045, 0.97)); draw_texture_rect(SceltaArma.immagine(_arma), Rect2(p + Vector2(48, 22), Vector2(180, 63)), false)
	Stile.scrivi(self, Stile.PIANO, "%s HA TROVATO" % _chi, p + Vector2(16, 21), 12, Stile.KAKI, 3); var c: String = Armeria.CLASSE_DI[a.classe] + (", silenziata" if a.muta else ""); Stile.scrivi(self, Stile.PIANO, c, p + Vector2(m.x - 16 - Stile.largo(Stile.PIANO, c, 12), 21), 12, Stile.KAKI, 3)
	Stile.scrivi(self, Stile.TITOLI, a.nome, p + Vector2(16, 98), 21, OTTONE, 4); var t := "colpi senza fine" if _colpi < 1 else "%d colpi" % _colpi; Stile.scrivi(self, Stile.PIANO, t, p + Vector2(m.x - 16 - Stile.largo(Stile.PIANO, t, 14), 96), 14, Stile.CHIARO, 3)
	for i in 4: var x := p.x + 16 + i * 63; Stile.scrivi(self, Stile.PIANO, _scarti[i][0], Vector2(x, p.y + 112), 10, Stile.KAKI, 3); Stile.scrivi(self, Stile.TITOLI, _scarti[i][1], Vector2(x, p.y + 130), 16, Stile.CHIARO, 3)


func _scritta() -> void:
	var k := smoothstep(0.0, 0.16, _t) * (1.0 - smoothstep(DURA - 0.5, DURA, _t)); var y := size.y * 0.36; var g := 1.0 + 0.45 * pow(1.0 - smoothstep(0.0, 0.22, _t), 2); var corpo := roundi(78 * g)
	draw_rect(Rect2(0, y - 78, size.x, 156), Color(0.04, 0.02, 0.06, 0.78 * k)); var largo := size.x * smoothstep(0.0, 0.35, _t)
	for s in [-80.0, 78.0]: draw_rect(Rect2((size.x - largo) / 2, y + s, largo, 2), Color(_colore, 0.85 * k))
	Stile.centro(self, Stile.TITOLI, _titolo, Vector2(size.x / 2, y + 22 + (corpo - 78) * 0.35), corpo, Color(_colore, k), 8); Stile.centro(self, Stile.PIANO, _sotto, Vector2(size.x / 2, y + 56), 21, Color(Stile.CHIARO, k), 4)
