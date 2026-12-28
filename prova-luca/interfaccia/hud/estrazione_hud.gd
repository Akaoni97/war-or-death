class_name EstrazioneHud
extends RefCounted
## Quello che ha solo l'Estrazione di Luca: l'insegna delle uscite, spenta finche non si trova la chiave, chi e gia fuori, la barra ESCI e le targhette sulla mappa. Approvato da Luca il 26/12/2026.
## Legge tutto dalla partita (g._es()) senza nominare i suoi file: cosi il gioco si apre anche dove l'Estrazione non c'e.

const T := preload("res://interfaccia/hud/tema_hud.gd")
const LUCE := Color("3df08e")
const LARGO := 900.0
var v: VestitoHud
var _usciti := -1
var _aperte := false
var tasche := 3
var _uscite: Array = []                 # {nome, celle}: le quattro uscite, da carte/estrazione.gd


func vesti() -> void:
	var e: GDScript = load("res://carte/estrazione.gd"); _uscite = e.USCITE; tasche = e.TASCHE
	v._ridisegna(v.g.esci, _esci)


func _b() -> Battle: return v.g._es()
func aperte() -> bool: return _b() != null and _b().aperte()
func fuori(i: int) -> bool: return _b() != null and v.g.battle.get_unit(i).get("uscito") == true
func stato() -> Array: return [_b().aperte(), _b().usciti().size(), v._di_turno(), _b().passo_hud(), _b().coda_hud()]
func si_esce() -> bool: return v.g.esci.visible and not v.g.esci.disabled


## Quando si aprono le uscite e quando qualcuno se ne va, lo si dice in grande.
func segui() -> void:
	var b := _b(); var n: int = b.usciti().size()
	if _usciti < 0: _usciti = n; _aperte = b.aperte()
	if b.aperte() and not _aperte: v.striscione(b.annuncio_hud(), "arrivateci e uscite: 1 azione a testa")
	if n > _usciti:
		var chi: int = v.g._uscito.keys()[-1] if not v.g._uscito.is_empty() else -1
		if chi >= 0: v.striscione("%s È FUORI" % (v.g.NAMES[v.g.battle.get_unit(chi).role] as String).to_upper(), "si tiene quello che ha addosso")
	_usciti = n; _aperte = b.aperte()
	v.g._avviso.modulate.a = 0.0 if not v._s.is_empty() else 1.0   # la stessa cosa non si dice due volte


# --- in alto

func alto() -> void:
	var su: Control = v.g.title; var b := _b()
	if b == null: return
	var si: bool = b.aperte(); var passo: Array = b.passo_hud(); var n: int = b.usciti().size(); var chiaro := Color("dfe8dc"); var cenere := Color("b9c6bd"); var ot: Color = v.t.accento
	T.pezzo(su, "est_lato", Rect2(0, 0, 268, 64)); T.pezzo(su, "est_lato", Rect2(LARGO - 268, 0, 268, 64)); T.pezzo(su, "est_insegna_su" if si else "est_insegna", Rect2(262, 0, 376, 88))
	T.icona(su, "chiave", Vector2(34, 33), 36, ot); T.scrivi(su, T.TESTO, passo[0], Vector2(64, 25), 15, cenere)
	T.scrivi(su, T.FORTE, passo[1], Vector2(64, 50), T.adatta(T.FORTE, passo[1], 25, 190), ot)
	var s := "USCITE APERTE" if si else "USCITE CHIUSE"
	if si: T.centro(su, T.FORTE, s, Vector2(450, 42), 39, Color(0.65, 1.0, 0.8, 0.35), 0)
	T.centro(su, T.FORTE, s, Vector2(450, 41), 38, Color("f2fff7") if si else Color("d8604f"))
	var x := 450 - _uscite.size() * 87.0 / 2 + 2
	for u: Dictionary in _uscite: _porta(su, Rect2(x, 52, 83, 27), u, si); x += 87
	T.scrivi(su, T.TESTO, "FUORI", Vector2(656, 25), 15, cenere); T.scrivi(su, T.FORTE, "%d DI %d" % [n, Battle.IN_SQUADRA], Vector2(656, 50), 25, LUCE if n > 0 else chiaro)
	for i in Battle.IN_SQUADRA: _omino(su, Vector2(774 + i * 23, 13), i < n)
	var a := "TURNO %d" % v.g.battle.round_number; var chi := v._di_turno(); var la := T.largo(T.FORTE, a, 19); var coda: String = b.coda_hud(); var lc := T.largo(T.FORTE, chi[0], 19); var tutto := la + 14 + lc + 32 + (T.largo(T.FORTE, coda, 19) + 18 if coda != "" else 0.0); x = 450 - tutto / 2
	su.draw_rect(Rect2(x, 95, tutto, 28), v.t.fondo); T.scrivi(su, T.FORTE, a, Vector2(x + 16, 116), 19, v.t.testo); T.scrivi(su, T.FORTE, chi[0], Vector2(x + 30 + la, 116), 19, chi[1])
	if coda != "": T.scrivi(su, T.FORTE, coda, Vector2(x + 48 + la + lc, 116), 19, Color("ff6a55"))


## OVEST, NORD, EST, SUD: col lucchetto finche sono chiuse, con la freccia dopo.
func _porta(su: Control, r: Rect2, u: Dictionary, si: bool) -> void:
	var c := Color("d6ffe6") if si else Color("93a09a"); su.draw_rect(r, Color("043d22d9") if si else Color(1, 1, 1, 0.055)); var m := Vector2(r.position.x + 15, r.get_center().y); var lato := _lato(u)
	if si:
		var verso: Vector2 = {OVEST = Vector2.LEFT, NORD = Vector2.UP, EST = Vector2.RIGHT, SUD = Vector2.DOWN}[lato]; var l := verso.orthogonal()
		su.draw_colored_polygon(PackedVector2Array([m + verso * 7, m + l * 6.5, m + l * 2.5, m - verso * 7 + l * 2.5, m - verso * 7 - l * 2.5, m - l * 2.5, m - l * 6.5]), c)
	else: T.icona(su, "blocco", m, 15, c)
	T.scrivi(su, T.FORTE, lato, Vector2(r.position.x + 27, r.position.y + 20), T.adatta(T.FORTE, lato, 17, r.size.x - 31), c)


## Da che parte della mappa sta: lo dice il nome, e se un giorno cambia lo dice il posto.
func _lato(u: Dictionary) -> String:
	for q: String in ["OVEST", "NORD", "EST", "SUD"]: if (" " + str(u.nome)).ends_with(" " + q): return q
	var m := (Vector2(u.celle[0]) + Vector2(u.celle[1])) / 2 + Vector2(0.5, 0.5); var d := m / Vector2(v.g.map.dimensione) - Vector2(0.5, 0.5)
	return ("EST" if d.x > 0 else "OVEST") if absf(d.x) > absf(d.y) else ("SUD" if d.y > 0 else "NORD")


func _omino(su: Control, o: Vector2, si: bool) -> void:
	var c := LUCE if si else Color(1, 1, 1, 0.20)
	if si: su.draw_circle(o + Vector2(8.5, 19), 17, Color(LUCE, 0.10), true, -1, true)
	su.draw_circle(o + Vector2(8.5, 5), 4.5, c, true, -1, true)
	su.draw_colored_polygon(PackedVector2Array([o + Vector2(2, 11), o + Vector2(15, 11), o + Vector2(15, 24), o + Vector2(12.5, 24), o + Vector2(12.5, 38), o + Vector2(9.2, 38), o + Vector2(9.2, 26), o + Vector2(7.8, 26), o + Vector2(7.8, 38), o + Vector2(4.5, 38), o + Vector2(4.5, 24), o + Vector2(2, 24)]), c)


# --- uscire

func _esci() -> void:
	var b: Button = v.g.esci; var r := Rect2(Vector2.ZERO, b.size)
	if b.disabled: return
	var luce := 1.12 if b.is_hovered() else 1.0; T.pezzo(b, "est_esci", r, Color(luce, luce, luce)); var c := Color("f4fff8"); var y := r.size.y / 2
	T.icona(b, "esci", Vector2(34, y), 30, c); T.scrivi(b, T.FORTE, "ESCI", Vector2(62, y + 12), 34, c); T.scrivi(b, T.TESTO, "1 azione, da qui", Vector2(74 + T.largo(T.FORTE, "ESCI", 34), y + 7), 19, c); T.destra(b, T.FORTE, "X", Vector2(r.size.x - 12, 21), 18, c)


# --- sulla mappa

## La chiave e le uscite hanno una targhetta, il resto resta una parola. Torna false se non e roba sua.
func parola(s: String, m: Vector2) -> bool:
	var b := _b()
	if b == null: return false
	if s == b.storia.cosa: _targhetta(m, "chiave", s, v.t.accento, Color("1a1205"), 20); return true
	var chiusa := s.trim_suffix(" · CHIUSO")
	if not _uscite.any(func(u: Dictionary) -> bool: return u.nome == chiusa): return false
	if b.aperte(): _targhetta(m, "esci", chiusa, Color("0a7a43"), Color.WHITE, 18)
	else: _targhetta(m, "blocco", chiusa, Color(0.055, 0.078, 0.07, 0.86), Color("c0cbc4"), 16)
	return true


func _targhetta(m: Vector2, icona: String, s: String, fondo: Color, c: Color, corpo: int) -> void:
	var su: Control = v.g.over; var l := T.largo(T.FORTE, s, corpo); var r := Rect2(roundf(m.x - (l + corpo + 26) / 2), roundf(m.y - corpo), l + corpo + 26, corpo + 11)
	su.draw_rect(r.grow(1), Color(0, 0, 0, 0.35)); su.draw_rect(r, fondo); T.icona(su, icona, Vector2(r.position.x + 10 + corpo / 2.0, r.get_center().y), corpo, c); T.scrivi(su, T.FORTE, s, Vector2(r.position.x + corpo + 16, r.get_center().y + corpo * 0.35), corpo, c)
