class_name Mercato
extends Control
## IL MERCATO dei pacchetti zombie (Luca, 28/12/2026): tra una mappa e l'altra ognuno spende i soldi dei morti suoi. A sinistra chi compra, in mezzo le carte forti (tre a mercato, per chi ha ucciso di piu) e sotto i potenziamenti base, a destra carte e roba.
## Le regole e i prezzi stanno in Campagna: qui si guarda e si clicca.

signal avanti
const T := preload("res://interfaccia/hud/tema_hud.gd")
const MISURA := Vector2(1600, 900)
const ICONE := {"mira": "cecchino", "azione": "energia", "danno": "colpo", "muto": "rumore", "vita": "benda", "passo": "piede", "scudo": "scudo", "benda": "benda", "antidoto": "disinf", "colpi": "colpo"}
const NOMI := {"scudo": "GIUBBOTTO", "benda": "BENDA", "antidoto": "ANTIDOTO", "colpi": "COLPI"}
const DICE := {"scudo": "assorbe 2 danni e ferma i morsi al busto", "benda": "ferma il sangue", "antidoto": "toglie la febbre di un morso", "colpi": "+%d per la sua prima arma" % Campagna.COLPI_COMPRATI}
const OSSO := Color("efe6d0"); const ROSSO := Color("e2452c"); const SOLDI := Color("f0c44c"); const VERDE := Color("cfe07c")

var viaggio := {}
var chi := 0
var detto := ""                 # cosa e successo con l'ultimo clic
var tema: Dictionary = T.TEMI.zombie
var _tutti: Array[Button] = []
var _carte: Array[CartaVista] = []
var _via: Button


func _ag() -> Node: return get_node_or_null("/root/AudioGioco")


func apri(v: Dictionary) -> void:
	viaggio = v; chi = 0; for c in get_children(): c.queue_free()
	_tutti.clear(); _carte.clear(); mouse_filter = Control.MOUSE_FILTER_STOP; texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in v.squadra.size(): _tasto(Rect2(48, 170 + i * 124, 440, 114), func() -> void: chi = i; detto = ""; _click(), _disegna_uomo.bind(i))
	var y := {true: 210, false: 696}
	for d: String in Campagna.DOTI: var f: bool = Campagna.DOTI[d].forte; _tasto(Rect2(536, y[f], 500, 98 if f else 80), _compra.bind(d), _disegna_dote.bind(d)); y[f] += 108 if f else 88
	for i in Campagna.CARTE_IN_VENDITA:
		var c := CartaVista.new(); c.posto = Rect2(1084 + i * 119, 210, 111, 157); c.ingrandibile = true; add_child(c); _carte.append(c); c.pressed.connect(func() -> void: _compra("carta_%d" % c.id))
	for i in NOMI.size(): var d: String = NOMI.keys()[i]; _tasto(Rect2(1084, 418 + i * 80, 468, 72), _compra.bind(d), _disegna_roba.bind(d))
	_via = _tasto(Rect2(1084, 790, 468, 74), func() -> void: _click(); avanti.emit(), _disegna_via)
	resized.connect(_disponi); visible = true; _disponi(); _aggiorna()


func _origine() -> Vector2: return ((size - MISURA) / 2).max(Vector2.ZERO)
func _disponi() -> void:
	var o := _origine(); for b in _tutti: b.position = o + b.get_meta("posto")
	for i in _carte.size(): _carte[i].posto.position = o + Vector2(1084 + i * 119, 210); _carte[i].disponi()
	queue_redraw()


func _tasto(r: Rect2, f: Callable, disegna: Callable) -> Button:
	var b := Button.new(); b.flat = true; b.size = r.size; b.set_meta("posto", r.position); for s in ["normal", "hover", "pressed", "disabled", "focus"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())
	b.pressed.connect(f); b.draw.connect(func() -> void: disegna.call(b)); b.mouse_entered.connect(func() -> void: b.queue_redraw(); if _ag() != null: _ag().ui_hover()); b.mouse_exited.connect(b.queue_redraw); b.focus_entered.connect(b.queue_redraw); b.focus_exited.connect(b.queue_redraw)
	add_child(b); _tutti.append(b); return b


func _click() -> void:
	if _ag() != null: _ag().ui_click()
	_aggiorna()


func _compra(cosa: String) -> void:
	var no := Campagna.perche_no(viaggio, chi, cosa)
	if no != "": detto = no.capitalize(); _click(); return
	Campagna.compra(viaggio, chi, cosa); var n: String = Libreria.NOMI[int(viaggio.squadra[chi].ruolo)]
	detto = "%s: %s" % [n, Carte.ELENCO[int(cosa.trim_prefix("carta_"))].nome if cosa.begins_with("carta_") else (Campagna.DOTI[cosa].nome if Campagna.DOTI.has(cosa) else NOMI[cosa].capitalize())]
	if _ag() != null: _ag().suona("equipaggiamento")
	_aggiorna()


func _aggiorna() -> void:
	var banco := Campagna.in_vendita(viaggio)
	for i in _carte.size(): _carte[i].visible = i < banco.size(); if i < banco.size(): _carte[i].mostra(banco[i]); _carte[i].disabled = Campagna.perche_no(viaggio, chi, "carta_%d" % banco[i]) != ""; _carte[i].disabled = false; _carte[i].modulate = Color.WHITE if Campagna.perche_no(viaggio, chi, "carta_%d" % banco[i]) == "" else Color(0.55, 0.55, 0.58)
	for b in _tutti: b.queue_redraw()
	queue_redraw()


# --- disegno

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.022, 0.026, 0.024, 0.93)); draw_set_transform(_origine())
	var dopo := viaggio.duplicate(); dopo.tappa = viaggio.tappa + 1; var t: Dictionary = Campagna.tappa(dopo)
	T.scrivi(self, tema.titoli, "MERCATO", Vector2(48, 96), 72, OSSO); T.scrivi(self, T.MANO, "si paga in contanti", Vector2(330, 92), 34, ROSSO)
	var s: Dictionary = viaggio.squadra[chi]; var n := str(int(s.get("soldi", 0))); T.destra(self, tema.titoli, n, Vector2(1552, 98), 72, SOLDI); T.destra(self, T.FORTE, Lingua.t("SOLDI DI %s") % Lingua.t(Libreria.NOMI[int(s.ruolo)]).to_upper(), Vector2(1536 - T.largo(tema.titoli, n, 72), 90), 22, OSSO)
	var restano := Campagna.forti_rimaste(viaggio)
	draw_line(Vector2(48, 122), Vector2(1552, 122), Color(OSSO, 0.25), 2.0)
	T.scrivi(self, T.FORTE, "CHI COMPRA", Vector2(48, 156), 22, Color(OSSO, 0.75)); T.scrivi(self, T.FORTE, "CARTE FORTI", Vector2(536, 156), 22, SOLDI); T.destra(self, T.FORTE, Lingua.t("ne restano %d su %d") % [restano, Campagna.POSTI_FORTI], Vector2(1036, 156), 22, SOLDI if restano > 0 else ROSSO); T.scrivi(self, T.TESTO, "una a testa, solo per chi ha ucciso di più. Restano addosso", Vector2(536, 186), 20, Color(OSSO, 0.6))
	T.scrivi(self, T.FORTE, "BASE, PER TUTTI", Vector2(536, 676), 22, Color(OSSO, 0.75))
	T.scrivi(self, T.FORTE, "CARTE", Vector2(1084, 156), 22, Color(OSSO, 0.75)); T.scrivi(self, T.TESTO, "%d l'una, vanno in mano a chi compra" % Campagna.ROBA_COSTO.carta, Vector2(1084, 186), 20, Color(OSSO, 0.6))
	if Campagna.in_vendita(viaggio).is_empty(): T.scrivi(self, T.MANO, "le avete prese tutte", Vector2(1190, 300), 34, Color(OSSO, 0.6))
	T.scrivi(self, T.FORTE, "ROBA", Vector2(1084, 406), 22, Color(OSSO, 0.75))
	if detto != "": T.scrivi(self, T.MANO, detto, Vector2(48, 838), T.adatta(T.MANO, detto, 34, 440, 20), VERDE)
	T.destra(self, T.FORTE, Lingua.t("PROSSIMA: %s") % Lingua.t(t.nome), Vector2(1552, 772), 24, OSSO)


func _fondo(b: Button, scelto := false, spento := false) -> void:
	var r := Rect2(Vector2.ZERO, b.size); T.piastra(b, "zombie_piastra", r, Color(0.62, 0.62, 0.62) if spento else Color.WHITE)
	if b.is_hovered() or b.has_focus(): b.draw_rect(r.grow(-2), Color(1, 1, 1, 0.07))
	if scelto: b.draw_rect(r.grow(1), SOLDI, false, 3.0)


func _disegna_uomo(b: Button, i: int) -> void:
	var s: Dictionary = viaggio.squadra[i]; var ruolo := int(s.ruolo); _fondo(b, i == chi)
	T.foto(b, T.ritratto(ruolo, 0, false), Rect2(8, 8, 98, 98), 30.0)
	T.scrivi(b, tema.nomi, Libreria.NOMI[ruolo].to_upper(), Vector2(120, 38), 27, OSSO); T.destra(b, tema.titoli, str(int(s.get("soldi", 0))), Vector2(428, 42), 32, SOLDI); var su := i in Campagna.podio(viaggio); T.destra(b, T.FORTE, Lingua.t("uccisioni %d") % int(s.get("morti", 0)), Vector2(428, 68), 18, SOLDI if su else Color(OSSO, 0.6)); var tutta: int = UnitaCarte.VITA[ruolo] + int(s.doti.get("vita", 0)); var ora: int = mini(int(s.get("vita", tutta)) + int(s.doti.get("vita", 0)) - int(s.get("vita_dote", 0)), tutta)
	T.tacche(b, Rect2(120, 48, 140, 9), ora, tutta, tema.vita, Color(1, 1, 1, 0.16)); T.scrivi(b, T.FORTE, "%d/%d" % [ora, tutta], Vector2(268, 60), 18, OSSO)
	var x := 132.0
	for d: String in Campagna.DOTI: T.icona(b, ICONE[d], Vector2(x, 84), 22, SOLDI if s.doti.has(d) else Color(1, 1, 1, 0.14)); x += 28
	var a: Array = s.get("armi", []); var t := "caduto: ha perso tutto" if s.get("caduto", false) else (Lingua.t("%s, %d colpi") % [Arsenale.voce(a[0].quale).nome, a[0].colpi] if not a.is_empty() else "solo la pistola")
	T.destra(b, T.TESTO, t, Vector2(428, 100), T.adatta(T.TESTO, t, 18, 136, 12), ROSSO if s.get("caduto", false) else Color(OSSO, 0.75))


func _prezzo(b: Button, cosa: String, no: String, y: float) -> void:
	if no in ["", "non bastano i soldi"]: T.destra(b, tema.titoli, str(Campagna.prezzo(cosa)), Vector2(b.size.x - 22, y), 38, SOLDI if no == "" else Color(ROSSO, 0.9))
	else: T.destra(b, T.MANO, no, Vector2(b.size.x - 20, y - 6), 25, VERDE if no == "ce l'ha già" else Color(OSSO, 0.6))


func _disegna_dote(b: Button, d: String) -> void:
	var no := Campagna.perche_no(viaggio, chi, d); _fondo(b, no == "ce l'ha già", no != ""); var m := b.size.y / 2; T.icona(b, ICONE[d], Vector2(52, m), m, SOLDI if no in ["", "ce l'ha già"] else Color(OSSO, 0.5))
	T.scrivi(b, tema.nomi, Campagna.DOTI[d].nome.to_upper(), Vector2(98, m - 5), 28, OSSO); T.scrivi(b, T.TESTO, Campagna.DOTI[d].dice, Vector2(98, m + 25), 21, Color(OSSO, 0.8)); _prezzo(b, d, no, m + 14)


func _disegna_roba(b: Button, d: String) -> void:
	var no := Campagna.perche_no(viaggio, chi, d); _fondo(b, false, no != ""); T.icona(b, ICONE[d], Vector2(42, 37), 38, SOLDI if no == "" else Color(OSSO, 0.5)); var s: Dictionary = viaggio.squadra[chi]
	var n: int = {"scudo": int(s.get("scudo", 0)), "benda": int(s.get("bende", 0)), "antidoto": int(s.get("antidoti", 0)), "colpi": int(s.armi[0].colpi) if not s.get("armi", []).is_empty() else 0}[d]
	T.scrivi(b, tema.nomi, NOMI[d], Vector2(80, 34), 24, OSSO); T.scrivi(b, T.FORTE, "ne ha %d" % n, Vector2(94 + T.largo(tema.nomi, NOMI[d], 24), 33), 18, Color(OSSO, 0.6)); T.scrivi(b, T.TESTO, DICE[d], Vector2(80, 60), 19, Color(OSSO, 0.75)); _prezzo(b, d, no, 50)


func _disegna_via(b: Button) -> void:
	T.pezzo(b, "zombie_fine", Rect2(Vector2.ZERO, b.size), Color(1.15, 1.15, 1.15) if b.is_hovered() or b.has_focus() else Color.WHITE); T.centro(b, tema.titoli, "SI PARTE", Vector2(b.size.x / 2, 52), 38, OSSO, 4)
