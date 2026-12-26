class_name GiornoHud
extends RefCounted
## DIFENDI O MUORI, il quadro elettrico (scelto da Nicholas il 26/12/2026): in alto rottami, energia, il quadrante che va dal sole alla luna e il generatore.
## Di giorno, al posto di armi e azioni: il vassoio delle difese aperte, l'ALBERO e PRONTI. Comandi e regole restano di PreparazioneDifendi: qui si preme e si disegna.

const T := preload("res://interfaccia/hud/tema_hud.gd")
const IN_FILA := 10
const X := 548.0
const LARGO := 746.0
const COLORI := [Color("c9cfd0"), Color("ff4a36"), Color("3da0ff"), Color("6fce4a")]   # mura, trappole, corrente, squadra
const PUNTA := [Vector2(52, 36), Vector2(137, 36)]     # la lancetta sul sole e sulla luna
const PERNO := Vector2(95, 90)
var v: VestitoHud
var ago := 0.0                         # 0 giorno, 1 notte
var _vel := 0.0
var vassoio := Control.new()
var albero := Button.new()
var pronti := Button.new()
var tessere := {}                      # difesa -> tasto


func meta() -> float: return float(v._notte())


func vesti() -> void:
	var p: PreparazioneDifendi = v.g.pannello; p.fuori = true; p._posto(true)
	for c: Control in [vassoio, albero, pronti]:
		v.g.ui.add_child(c); v.g.ui.move_child(c, v.g.rastrelliera.get_index() + 1); c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; c.visible = false
	vassoio.draw.connect(_vassoio); vassoio.mouse_filter = Control.MOUSE_FILTER_STOP
	for x: Array in [[albero, _albero, p.albero, "ALBERO DELLE DIFESE: si aprono difese nuove coi progetti"], [pronti, _pronti, p.pronti, "PRONTI: viene notte e arriva l'orda"]]:
		var b: Button = x[0]; var s: Signal = x[2]; var d: String = x[3]; _nudo(b); b.draw.connect(x[1]); b.pressed.connect(func() -> void: s.emit()); b.mouse_entered.connect(func() -> void: v.g._dice_nota(d)); b.mouse_exited.connect(v.g._refresh)
	for q: int in AlberoDifese.NODI:
		var b := Button.new(); _nudo(b); tessere[q] = b; vassoio.add_child(b); b.draw.connect(_tessera.bind(b, q)); b.pressed.connect(func() -> void: p.scelta.emit(q)); b.mouse_entered.connect(func() -> void: _dice(q)); b.mouse_exited.connect(v.g._refresh)
	# di notte resta il pannello delle difese da usare, coi colori di qui
	var f := StyleBoxFlat.new(); f.bg_color = v.t.fondo; f.border_color = T.NOTTE; f.border_width_top = 3; f.set_corner_radius_all(4); f.set_content_margin_all(9); p.add_theme_stylebox_override("panel", f); p._testa.add_theme_font_override("font", v.t.nomi); p._testa.add_theme_color_override("font_color", v.t.testo)


static func _nudo(b: Button) -> void:
	b.focus_mode = Control.FOCUS_NONE; b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND; b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for s in ["normal", "hover", "focus", "pressed", "disabled"]: b.add_theme_stylebox_override(s, StyleBoxEmpty.new())


func _dice(q: int) -> void:
	var d := Difendi.voce(q); var m: String = v.g.pannello.manca(q); v.g._dice_nota("%s: %s.%s" % [Lingua.t(String(d.nome).to_upper()), Lingua.t(d.dice), "" if m == "" else "   " + Lingua.t(m.to_upper())])


func aperte() -> Array: return tessere.keys().filter(func(q: int) -> bool: return v.g._bd().aperte.has(q))
## Fino a dieci in una fila sola, poi in due.
func _righe() -> int: return 1 if aperte().size() <= IN_FILA else 2
func alto_vassoio() -> float: return 42 + _righe() * ((116.0 if _righe() == 1 else 88.0) + 6)


func mostra(si: bool) -> void:
	for c: Control in [vassoio, albero, pronti]: c.visible = si
	# la lancetta ci arriva con un'oscillazione, come quelle vere
	var dt := minf(v.get_process_delta_time(), 0.05); _vel += ((meta() - ago) * 38.0 - _vel * 5.5) * dt; ago += _vel * dt
	if absf(ago - meta()) < 0.004 and absf(_vel) < 0.02: ago = meta(); _vel = 0.0
	if not si: return
	pronti.disabled = v.g.pannello._pronti.disabled or v.g.busy or not v.g._my_turn(); albero.disabled = v.g.busy; var b: BattagliaFortezza = v.g._bd()
	for q: int in tessere: tessere[q].visible = b.aperte.has(q); v._se_cambia(tessere[q], [v.g.pannello.manca(q), v.g.in_mano == q, tessere[q].is_hovered(), b.rottami, b.energia, tessere[q].size, Lingua.codice])
	v._se_cambia(vassoio, [vassoio.size, Lingua.codice]); v._se_cambia(albero, [albero.is_hovered(), _nuovi(), b.progetti, Lingua.codice]); v._se_cambia(pronti, [pronti.is_hovered(), pronti.disabled, Lingua.codice])


func _nuovi() -> int: var b: BattagliaFortezza = v.g._bd(); return AlberoDifese.apribili(b.aperte, b.giorno(), b.progetti).size()


func disponi(schermo: Vector2) -> void:
	var giu := schermo.y - VestitoHud.GIU; var destra := schermo.x - VestitoHud.LATO; var righe := _righe(); var h := 116.0 if righe == 1 else 88.0; var alto := alto_vassoio(); var in_fila := maxi(IN_FILA, ceili(aperte().size() / float(righe))); var l := (LARGO - 24 - (in_fila - 1) * 6) / in_fila
	VestitoHud._posa(vassoio, Rect2(X, giu - alto, LARGO, alto)); var i := 0
	for q: int in aperte(): VestitoHud._posa(tessere[q], Rect2(12 + (i % in_fila) * (l + 6), 36 + (i / in_fila) * (h + 6), l, h)); i += 1
	VestitoHud._posa(pronti, Rect2(destra - 250, giu - 80, 250, 80)); VestitoHud._posa(albero, Rect2(destra - 250, giu - 152, 250, 62)); VestitoHud._posa(v.g.info, Rect2(X, giu - alto - 46, 0, 36))


func _vassoio() -> void:
	var r := Rect2(Vector2.ZERO, vassoio.size); T.piastra(vassoio, "dif_piastra", r); T.scrivi(vassoio, v.t.titoli, "COSA COSTRUIAMO?", Vector2(13, 26), 22, v.t.testo); var x := r.size.x - 12
	for k in [3, 2, 1, 0]: var s: String = AlberoDifese.RAMI[k].nome; x -= T.largo(T.TESTO, s, 16); T.scrivi(vassoio, T.TESTO, s, Vector2(x, 25), 16, v.t.testo); x -= 17; vassoio.draw_rect(Rect2(x, 13, 12, 12), COLORI[k]); x -= 15


func _tessera(b: Button, q: int) -> void:
	if v.g.battle == null: return
	var d := Difendi.voce(q); var si: bool = v.g.pannello.manca(q) == ""; var preso: bool = v.g.in_mano == q; var r := Rect2(Vector2.ZERO, b.size); var alta := r.size.y > 100; var a := 1.0 if si else 0.45; var c: Color = COLORI[AlberoDifese.NODI[q].ramo]; var su: bool = preso or b.is_hovered() and si
	b.draw_rect(r, Color(1, 1, 1, 0.16) if su else Color(0.043, 0.059, 0.063, 0.72)); FotoDifesa.disegna(b, q, Rect2(4, 5, r.size.x - 8, 52 if alta else 34), Color(1, 1, 1) if si else Color(0.42, 0.42, 0.42)); var nome := PreparazioneDifendi.breve(q); T.centro(b, T.FORTE, nome, Vector2(r.size.x / 2, 74 if alta else 53), T.adatta(T.FORTE, nome, 16, r.size.x - 4), Color(v.t.testo, a))
	var y := 88.0 if alta else 68.0; var s := str(d.rottami); var e := str(d.energia); var b_: BattagliaFortezza = v.g._bd(); var w := 17 + T.largo(T.FORTE, s, 16) + (20 + T.largo(T.FORTE, e, 16) if d.energia > 0 else 0.0); var x := (r.size.x - w) / 2; var cr: Color = v.t.vita if b_.rottami >= d.rottami else v.t.poca
	T.icona(b, "rottami", Vector2(x + 8, y), 15, cr); T.scrivi(b, T.FORTE, s, Vector2(x + 17, y + 6), 16, cr)
	if d.energia > 0: x += 21 + T.largo(T.FORTE, s, 16); var ce := T.AZZURRO if b_.energia >= d.energia else v.t.poca as Color; T.icona(b, "energia", Vector2(x + 7, y), 15, ce); T.scrivi(b, T.FORTE, e, Vector2(x + 15, y + 6), 16, ce)
	b.draw_rect(Rect2(0, r.size.y - 5, r.size.x, 5), Color(c, a))
	if preso: b.draw_rect(r.grow(1), v.t.vita, false, 3.0)


func _albero() -> void:
	var r := Rect2(Vector2.ZERO, albero.size); var n: int = v.g._bd().progetti if v.g._bd() != null else 0; var nuovi := _nuovi() if v.g._bd() != null else 0; T.piastra(albero, "dif_piastra", r, Color(1.25, 1.25, 1.25) if albero.is_hovered() else Color.WHITE)
	T.icona(albero, "albero", Vector2(30, 31), 34, v.t.testo); T.scrivi(albero, v.t.titoli, "ALBERO", Vector2(59, 30), 24, v.t.testo); T.scrivi(albero, T.TESTO, ("1 progetto da spendere" if n == 1 else "%d progetti da spendere" % n) if n > 0 else "nessun progetto", Vector2(59, 50), 16, v.t.vita if nuovi > 0 else Color(v.t.testo, 0.6)); T.destra(albero, T.FORTE, "U", Vector2(r.size.x - 9, 19), 15, v.t.vita)


func _pronti() -> void:
	var r := Rect2(Vector2.ZERO, pronti.size); var luce := 1.12 if pronti.is_hovered() else 1.0; T.pezzo(pronti, "dif_fine_g", r, Color(luce, luce, luce) if not pronti.disabled else Color(0.45, 0.45, 0.45)); T.centro(pronti, v.t.titoli, "PRONTI", Vector2(125, 43), 32, Color("04180c")); T.centro(pronti, T.TESTO, "P · si fa notte", Vector2(125, 66), 17, Color("04180c"))


# --- in alto

func alto() -> void:
	var su: Control = v.g.title; var b: BattagliaFortezza = v.g._bd()
	if b == null: return
	var t := v.t; var ac := v.accento(); var notte := v._notte(); T.pezzo(su, "dif_alto", Rect2(0, 0, 760, 100)); _voce(su, 74, "rottami", str(b.rottami), "", "rottami", ac); _voce(su, 186, "energia", str(b.energia), "", "energia", ac)
	_voce(su, 630, "generatore", str(maxi(0, b.generatore_vita)), "/%d" % Difendi.GENERATORE_VITA, "generatore", t.poca if b.generatore_vita <= Difendi.GENERATORE_VITA / 3 else ac)
	var q := Vector2(285, 0); T.pezzo(su, "dif_quadrante_n" if ago > 0.5 else "dif_quadrante_g", Rect2(q, Vector2(190, 104))); var da := (PUNTA[0] - PERNO as Vector2).angle(); var fine := (PUNTA[1] - PERNO as Vector2).angle(); var c := Color.WHITE if ago > 0.5 else Color("d0301a"); su.draw_line(q + PERNO, q + PERNO + Vector2.from_angle(lerpf(da, fine, ago)) * 69, c, 4.0, true); su.draw_circle(q + PERNO, 8, Color.WHITE if ago > 0.5 else Color("222222"), true, -1, true)
	var titolo: String = Lingua.t("NOTTE %d" if notte else "GIORNO %d") % (b.giorno() if not notte else maxi(1, b.ondata)); var sotto: String = Lingua.t("orda %d di %d in arrivo") % [mini(b.ondata + 1, Difendi.ORDE), Difendi.ORDE] if not notte else ("USCITA APERTA" if b.fase == BattagliaOndate.Fase.FUGA else Lingua.t("ne restano %d" if v.g.orde.restano != 1 else "ne resta %d") % v.g.orde.restano)
	var tocca := v._di_turno(); var chi: String = tocca[0] if v.g._a_ruota() or b.current_team != v.g.viewer else ""; var lt := T.largo(t.titoli, titolo, 23); var ls := T.largo(T.TESTO, sotto, 19); var lc := T.largo(T.FORTE, chi, 19) + 18 if chi != "" else 0.0; var tot := lt + ls + lc + 48; var x := 380 - tot / 2
	su.draw_rect(Rect2(x, 106, tot, 34), t.fondo); T.scrivi(su, t.titoli, titolo, Vector2(x + 18, 131), 23, ac); T.scrivi(su, T.TESTO, sotto, Vector2(x + 30 + lt, 130), 19, t.testo)
	if chi != "": T.scrivi(su, T.FORTE, chi, Vector2(x + 48 + lt + ls, 130), 19, tocca[1])


## Un'icona, il numero grande e il nome sotto. x: il centro.
func _voce(su: Control, x: float, icona: String, n: String, dopo: String, nome: String, c: Color) -> void:
	var l := T.largo(v.t.titoli, n, 34); var ld := T.largo(v.t.titoli, dopo, 22) if dopo != "" else 0.0; var da := x - (l + ld + 32) / 2; T.icona(su, icona, Vector2(da + 13, 44), 26, c); T.scrivi(su, v.t.titoli, n, Vector2(da + 32, 56), 34, v.t.testo)
	if dopo != "": T.scrivi(su, v.t.titoli, dopo, Vector2(da + 32 + l, 56), 22, Color(v.t.testo, 0.65))
	T.centro(su, T.TESTO, nome, Vector2(x, 77), 17, v.t.testo)
