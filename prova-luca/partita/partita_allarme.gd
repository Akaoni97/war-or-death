extends "res://partita/partita_ricordi.gd"
## IL GIOCO, con la barra dell'allarme sotto al titolo. Regole: carte/allarme.gd.

const SIRENA := Color(1, 0.36, 0.22)
var barra := Control.new()
var _rumore := 0               # quello che si vede: cambia ad azione finita


func start(vs_cpu: bool) -> void: _rumore = 0; super(vs_cpu); barra.queue_redraw()


func _play(events: Array[Dictionary]) -> void:
	var g := game; await super(events)
	if g == game and _b() != null: _rumore = _b().allarme; barra.queue_redraw()


func _nuovo(e: Dictionary, seen: bool) -> void:
	if e.type != "alarm": await super(e, seen); return
	_rumore = Allarme.SOGLIA; barra.queue_redraw(); _ag().suona("radio_statica"); _ag().suona("radio_click")
	_avvisa("ALLARME: due casse in arrivo a fine turno"); await _aspetta(0.8)


func _build_ui() -> void:
	super()
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE; barra.draw.connect(_disegna_barra); _place(barra, 0.5, 0, Rect2(-194, 61, 388, 18)); ui.move_child(cover, -1)
	barra.visible = Allarme.SOGLIA > 0


func _process(dt: float) -> void:
	super(dt)
	if _rumore >= Allarme.SOGLIA and battle != null: barra.queue_redraw()


func _disegna_barra() -> void:
	if battle == null: return
	var piena := _rumore >= Allarme.SOGLIA; var batte := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.008); var q := float(_rumore) / Allarme.SOGLIA
	var c := Stile.VITA.lerp(Stile.ORO, minf(q * 2, 1)).lerp(SIRENA, maxf(q * 2 - 1, 0)); var testo := "CASSE IN ARRIVO" if piena else "ALLARME"
	Stile.fascia(barra, Rect2(Vector2.ZERO, barra.size), Color(c, 0.0), 8.0)
	Stile.scrivi(barra, Stile.TITOLI, testo, Vector2(16, 13), 11, Color(c, batte if piena else 1.0), 3)
	var x := 20 + Stile.largo(Stile.TITOLI, "CASSE IN ARRIVO" if piena else "ALLARME", 11); var largo := (barra.size.x - x - 16) / Allarme.SOGLIA
	for i in Allarme.SOGLIA: Stile.tacca(barra, Rect2(x + i * largo, 4, largo - 3, 10), Color(c, batte if piena else 1.0) if i < _rumore else Stile.SPENTO)
