class_name PreparazioneBottino
extends PreparazioneEstrazione
## IL COVO del Bottino (Luca, 29/12/2026): la casa dove si portano i soldi e si comprano i potenziamenti. Stessi comandi del Comando: si clicca una parte della stanza e ci si va davanti, sotto c'e la squadra.
## In piu: la bacheca coi colpi in fila, la cassa e il mercato nero (interfaccia/covo/mercato_nero.gd). Il 3D e covo_scena.gd, le regole e i prezzi carte/covo.gd.

var mercato := MercatoNero.new()


func _init() -> void:
	super(); VERDE = Color(1.0, 0.64, 0.26); STANZE = ["base", "ufficio", "armeria", "magazzino", "cassa", "mercato"]
	NOMI = {"base": "IL COVO", "ufficio": "I COLPI", "armeria": "RASTRELLIERA", "magazzino": "GIUBBOTTI E KIT", "cassa": "I SOLDI", "mercato": "MERCATO NERO"}
	_INIZIA = "VAI AL COLPO"; _MISSIONE = "COLPO"; _CONTI = "COLPI TENTATI %d, USCITI %d, PERSI %d"; _CON_SQUADRA = ["armeria", "magazzino", "mercato"]


func _ready() -> void:
	super(); mercato.visible = false; add_child(mercato); mercato.comprato.connect(_comprato); mercato.dice.connect(_dice)


func _covo() -> Covo: return armadio as Covo
func _missioni() -> Array: return Rapine.FILA
func _proposta() -> Dictionary: return Rapine.quale(_covo().prossimo())
func _nuova_scena() -> ComandoScena: return CovoScena.new()
func _doti_di(i: int) -> Dictionary: return _covo().doti(i)
func _vestiti_miei() -> Array:
	var out := super()
	for i in out.size(): out[i].doti = _covo().doti(i)
	return out


func apri(a: Armadio, torna := false, in_due := {}, missione := false) -> void:
	super(a, torna, in_due, missione); mercato.usa(_covo(), scelto)
	if torna and _covo().ultimo_incasso > 0: _dice(Lingua.t("In cassa sono entrati %s") % Covo.scritti(_covo().ultimo_incasso), 9.0)


func _disponi() -> void:
	super()
	if scena == null or armadio == null: return
	mercato.visible = scena.vista == "mercato" and not _in_viaggio(); mercato.position = Vector2(BORDO, 104); mercato.size = Vector2(size.x - BORDO * 2, size.y - SOTTO - ALTO - 104 - 56); riponi.visible = riponi.visible and scena.vista != "mercato"
	if mercato.visible: mercato.usa(_covo(), scelto)


func _process(dt: float) -> void: super(dt); if scena != null: mercato.modulate.a = 1.0 if scena.ferma() else 0.0


func _aggiorna() -> void:
	super(); (scena as CovoScena).chiudi_fogli(Rapine.FILA.map(func(r: Dictionary) -> bool: return _covo().aperto(r.id))); mercato.usa(_covo(), scelto)


func _comprato() -> void: _suona("equipaggiamento"); _aggiorna()


## Si sceglie solo un colpo aperto: gli altri dicono cosa manca.
func _storia(i: int) -> void:
	var r: Dictionary = Rapine.FILA[i]
	if not _online() and not _covo().aperto(r.id): _suona(); _dice(Lingua.t("Ancora chiuso: prima portate fuori almeno un sacco da %s.") % Lingua.t(Rapine.FILA[i - 1].titolo), 4.0); return
	super(i)


func _consiglio() -> void:
	var chi := _nome(scelto); var testo := ""
	match scena.vista:
		"base": testo = "Clicca una parte del covo per andarci davanti. I soldi restano qui: si spendono al mercato nero."
		"ufficio": testo = "Clicca un foglio per scegliere il colpo. Il prossimo si apre quando portate fuori almeno un sacco." if not _online() else "Il colpo l'ha scelto chi ha aperto la stanza."
		"armeria": testo = "La rastrelliera è vuota: le armi si comprano al mercato nero o si portano fuori dai colpi." if armadio.armi.is_empty() else "Si veste %s: clicca un'arma per dargliela, clicca quello che indossa per rimetterla a posto." % chi
		"magazzino": testo = "Gli scaffali sono vuoti: giubbotti e kit si comprano al mercato nero o si portano fuori dai colpi." if armadio.roba.is_empty() else "Si veste %s: clicca una cosa per dargliela, clicca quello che indossa per rimetterla a posto." % chi
		"cassa": testo = "Quello che è in cassa non si perde. Chi cade perde solo il sacco e la roba che ha addosso."
		"mercato": testo = "I potenziamenti sono per sempre, anche se poi cade. Armi e roba vanno sulla rastrelliera e sugli scaffali. Clicca in basso chi compra."
	if _online() and scena.vista == "base": testo = "Vesti i tuoi, poi premi SONO PRONTO. Quello che portano fuori torna nel tuo covo."
	_dice(testo)


func _sotto(s: String) -> String:
	match s:
		"ufficio": var n := Rapine.FILA.filter(func(r: Dictionary) -> bool: return _covo().aperto(r.id)).size(); return "un colpo aperto" if n == 1 else "%d colpi aperti" % n
		"armeria": var n := _somma(armadio.armi); return "ancora vuota" if n == 0 else ("1 arma" if n == 1 else "%d armi" % n)
		"magazzino": var n := _somma(armadio.roba); return "ancora vuoti" if n == 0 else ("1 cosa" if n == 1 else "%d cose" % n)
		"cassa": return Covo.scritti(_covo().dollari)
		"mercato": return "potenziamenti, armi, roba"
	return ""


func _scrivi_soldi() -> void:
	var s := Covo.scritti(_covo().dollari); Stile.scrivi(_carta, Stile.TITOLI, s, Vector2(size.x - BORDO - 6 - Stile.largo(Stile.TITOLI, s, 30), 76), 30, MercatoNero.SOLDI, 5)
	if scena.vista == "cassa": _disegna_cassa()


## Davanti ai soldi: quanto c'e, e come sono andati i colpi.
func _disegna_cassa() -> void:
	var c := _carta; var r := Rect2(BORDO + 6, 150, 470, 118 + 62 * Rapine.FILA.size()); c.draw_rect(r, Color(Stile.FONDO, 0.92)); c.draw_rect(Rect2(r.position, Vector2(5, r.size.y)), VERDE)
	Stile.scrivi(c, Stile.PIANO, "IN CASSA", r.position + Vector2(24, 34), 17, Stile.GRIGIO, 3); Stile.scrivi(c, Stile.TITOLI, Covo.scritti(_covo().dollari), r.position + Vector2(24, 84), 46, MercatoNero.SOLDI, 5)
	for i in Rapine.FILA.size():
		var x: Dictionary = Rapine.FILA[i]; var y := r.position.y + 132 + i * 62; var n: int = _covo().colpi.get(x.id, 0); var si := _covo().aperto(x.id)
		Stile.scrivi(c, Stile.TITOLI, x.titolo, Vector2(r.position.x + 24, y), 16, Stile.CHIARO if si else Stile.GRIGIO, 3)
		Stile.scrivi(c, Stile.PIANO, "ancora chiuso" if not si else ("mai riuscito" if n == 0 else ("riuscito una volta" if n == 1 else "riuscito %d volte" % n)), Vector2(r.position.x + 24, y + 22), 15, MercatoNero.SOLDI if n > 0 else Stile.GRIGIO, 3)


func _disegna_foglio(i: int) -> void:
	super(i); var b := fogli[i]; var r: Dictionary = Rapine.FILA[i]
	if _covo().aperto(r.id): return
	b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(0.01, 0.012, 0.014, 0.72)); Stile.lucchetto(b, b.size / 2, clampf(b.size.x / 90.0, 0.8, 2.2), Color(0.72, 0.70, 0.64))


func _disegna_missione() -> void:
	super(); var c := _carta; var w := minf(1180.0, size.x - 80); var r := Rect2((size.x - w) / 2, size.y - SOTTO - 138, w, 128); var x := r.end.x - 20
	for t: Array in [[Lingua.t(storia.grado), VERDE], [Lingua.t(storia.guardie), Stile.CHIARO], [Lingua.t("%d sacchi da %s") % [storia.sacchi, Covo.scritti(storia.valore)], MercatoNero.SOLDI]]:
		var l := Stile.largo(Stile.TITOLI, t[0], 15) + 22; x -= l; c.draw_rect(Rect2(x, r.position.y + 16, l, 28), Color(0.0, 0.0, 0.0, 0.55)); c.draw_rect(Rect2(x, r.position.y + 16, l, 28), Color(t[1], 0.55), false, 1.0); Stile.scrivi(c, Stile.TITOLI, t[0], Vector2(x + 11, r.position.y + 36), 15, t[1], 3); x -= 10
