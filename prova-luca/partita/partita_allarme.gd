extends "res://partita/partita_ricordi.gd"
## IL GIOCO, con la barra dell'allarme sotto al titolo. Regole: carte/allarme.gd.
## Nel DeathMatch dice anche quando arriva la cassa speciale e quando ce n'e gia una in campo (BattagliaDeathmatch).

const SIRENA := Color(1, 0.36, 0.22)
var barra := Control.new()
var _attesa_vista := ""             # l'ultima _attesa() disegnata
var _rumore := 0               # quello che si vede: cambia ad azione finita


func start(vs_cpu: bool) -> void: _rumore = 0; super(vs_cpu); barra.queue_redraw()


func _play(events: Array[Dictionary]) -> void:
	var g := game; await super(events)
	if g == game and _b() != null: _rumore = _b().allarme; barra.queue_redraw()


func _nuovo(e: Dictionary, seen: bool) -> void:
	if e.type != "alarm": await super(e, seen); return
	_rumore = Allarme.SOGLIA; barra.queue_redraw(); _ag().suona("radio_statica"); _ag().suona("radio_click")
	_avvisa("ALLARME: sta per cadere un'altra cassa speciale" if battle is BattagliaDeathmatch else "ALLARME: due casse in arrivo a fine turno"); await _aspetta(0.8)


func _build_ui() -> void:
	super()
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE; barra.draw.connect(_disegna_barra); _place(barra, 0.5, 0, Rect2(-194, 61, 388, 18)); ui.move_child(cover, -1)
	barra.visible = Allarme.SOGLIA > 0


func _process(dt: float) -> void:
	super(dt)
	if battle == null: return
	var a := _attesa()
	if _rumore >= Allarme.SOGLIA or a != _attesa_vista: _attesa_vista = a; barra.queue_redraw()


## Quando il rumore non conta: cosa si aspetta. Vuoto = la barra si riempie come sempre. La disegna anche interfaccia/hud/vestito_hud.gd.
func _attesa() -> String:
	var d := battle as BattagliaDeathmatch
	if d == null: return ""
	if d.chiamata: return "CASSA IN ARRIVO"
	return "CASSA AL ROUND %d" % CasseDM.ROUND if d.cadute == 0 else ("CASSA IN CAMPO" if d.speciale != BattagliaTattica.NESSUNA else "")


func _disegna_barra() -> void:
	if battle == null: return
	var attesa := _attesa()
	if attesa != "":
		var luce := OperatoriVista.LUCE if battle.round_number >= CasseDM.ROUND else Stile.ORO
		Stile.fascia(barra, Rect2(Vector2.ZERO, barra.size), Color(luce, 0.0), 8.0); Stile.scrivi(barra, Stile.TITOLI, attesa, Vector2((barra.size.x - Stile.largo(Stile.TITOLI, attesa, 11)) / 2, 13), 11, luce, 3); return
	var piena := _rumore >= Allarme.SOGLIA; var batte := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.008); var q := float(_rumore) / Allarme.SOGLIA
	var arrivo := "CASSA IN ARRIVO" if battle is BattagliaDeathmatch else "CASSE IN ARRIVO"
	var c := Stile.VITA.lerp(Stile.ORO, minf(q * 2, 1)).lerp(SIRENA, maxf(q * 2 - 1, 0)); var testo := arrivo if piena else "ALLARME"
	Stile.fascia(barra, Rect2(Vector2.ZERO, barra.size), Color(c, 0.0), 8.0)
	Stile.scrivi(barra, Stile.TITOLI, testo, Vector2(16, 13), 11, Color(c, batte if piena else 1.0), 3)
	var x := 20 + Stile.largo(Stile.TITOLI, arrivo if piena else "ALLARME", 11); var largo := (barra.size.x - x - 16) / Allarme.SOGLIA
	for i in Allarme.SOGLIA: Stile.tacca(barra, Rect2(x + i * largo, 4, largo - 3, 10), Color(c, batte if piena else 1.0) if i < _rumore else Stile.SPENTO)
