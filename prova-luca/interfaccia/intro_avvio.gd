class_name IntroAvvio
extends Control
## Intro militare animata prima del menu principale (Nicholas, 28/12/2026).
## Sequenza leggera disegnata in Godot (~7.4 s) con audio tattico:
## 1) Visore da sala operativa con griglia, radar rotante, 5 bersagli e telemetria
## 2) Battito ECG che accelera + reticolo di puntamento che stringe con scatto
## 3) Impatto del titolo WAR OR DEATH con bagliore, scintille e PRODUCER NICHOLAS & LUCA
## 4) Apertura a otturatore cinema direttamente sul diorama 3D del menu.
## Qualsiasi tasto, clic o bottone del pad la salta in ~0.32 s.

signal finita

const DURATA := 7.4
const SHUTTER_INIZIO := 6.0
const DURATA_SALTO := 0.32
const TITOLO_T := 3.20

static var gia_vista := false

var _t := 0.0
var _saltata := false
var _t_salto := 0.0
var _chiusa := false
var _suono_fase := 0
var _scintille: Array[Dictionary] = []
var _bersagli: Array[Vector2] = [
	Vector2(0.38, -0.26),
	Vector2(-0.44, -0.18),
	Vector2(0.18, 0.42),
	Vector2(-0.28, 0.34),
	Vector2(0.56, 0.14),
]


## Dice se l'intro va mostrata all'apertura del menu. Si vede una sola volta per
## sessione di gioco e si salta in automatico nei test headless o negli scatti QA.
static func da_mostrare() -> bool:
	if gia_vista: return false
	if DisplayServer.get_name() == "headless": return false
	for a in OS.get_cmdline_user_args():
		if a == "--salta-intro" or a.begins_with("--screenshot=") or a.begins_with("--pannello=") or a == "--selezione-mappa" or a == "--stanza-online" or a.begins_with("--focus="):
			return false
	return true


func _ready() -> void:
	gia_vista = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 200
	_init_scintille()


func _init_scintille() -> void:
	_scintille.clear()
	for i in 28:
		var fi := float(i)
		_scintille.append({
			"x": fposmod(fi * 0.371 + 0.13, 1.0),
			"y": fposmod(fi * 0.619 + 0.27, 1.0),
			"vx": 0.018 + fposmod(fi * 0.17, 0.032),
			"vy": -(0.025 + fposmod(fi * 0.23, 0.045)),
			"r": 1.3 + fposmod(fi * 0.71, 2.4),
			"fase": fi * 1.37,
		})


func _suona_ui(metodo: String) -> void:
	var ag := get_node_or_null("/root/AudioGioco")
	if ag != null and ag.has_method(metodo): ag.call(metodo)


## Vero finche lo sfondo nero copre del tutto il diorama dietro.
func opaca() -> bool:
	if _chiusa or _saltata: return false
	return _t < SHUTTER_INIZIO


func salta() -> void:
	if _saltata or _chiusa: return
	_saltata = true
	_t_salto = 0.0
	_suona_ui("ui_click")


## Al primo avvio c'e davanti la scelta della lingua: l'intro parte dopo.
func _aspetta_lingua() -> bool: return not Lingua.scelta_fatta


func _input(ev: InputEvent) -> void:
	if _chiusa or _saltata or _t < 0.35: return   # subito dopo la lingua: un doppio clic non la salta
	if ev is InputEventKey and ev.pressed and not ev.echo:
		salta(); get_viewport().set_input_as_handled()
	elif ev is InputEventMouseButton and ev.pressed:
		salta(); get_viewport().set_input_as_handled()
	elif ev is InputEventJoypadButton and ev.pressed:
		salta(); get_viewport().set_input_as_handled()


func _process(dt: float) -> void:
	if not _aspetta_lingua(): _avanza(dt)


func _avanza(dt: float) -> void:
	if _chiusa: return
	if _t == 0.0: _suona_ui("ui_hover")
	_t += dt
	if not _saltata:
		if _suono_fase == 0 and _t >= 1.05:
			_suono_fase = 1; _suona_ui("ui_click")
		elif _suono_fase == 1 and _t >= 2.45:
			_suono_fase = 2; _suona_ui("ui_click")
		elif _suono_fase == 2 and _t >= TITOLO_T:
			_suono_fase = 3; _suona_ui("colpo_grosso")
	if _saltata:
		_t_salto += dt
		if _t_salto >= DURATA_SALTO:
			_chiudi()
			return
	elif _t >= DURATA:
		_chiudi()
		return
	queue_redraw()


func _chiudi() -> void:
	if _chiusa: return
	_chiusa = true
	visible = false
	set_process(false)
	set_process_input(false)
	finita.emit()
	queue_free()


## Una luce tonda che sfuma a zero: sotto al titolo niente bordi netti.
static var _luce: GradientTexture2D
static func _sfumata() -> Texture2D:
	if _luce == null:
		var g := Gradient.new(); g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)])
		_luce = GradientTexture2D.new(); _luce.gradient = g; _luce.width = 256; _luce.height = 256
		_luce.fill = GradientTexture2D.FILL_RADIAL; _luce.fill_from = Vector2(0.5, 0.5); _luce.fill_to = Vector2(1.0, 0.5)
	return _luce


func _alpha_globale() -> float:
	if _chiusa: return 0.0
	if _saltata:
		return clampf(1.0 - _t_salto / DURATA_SALTO, 0.0, 1.0)
	return 1.0


func _apertura_otturatore() -> float:
	if _t < SHUTTER_INIZIO or _saltata: return 0.0
	var u := clampf((_t - SHUTTER_INIZIO) / (DURATA - SHUTTER_INIZIO), 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


func _ecg_valore(u: float) -> float:
	var x := fposmod(u, 1.0)
	if x > 0.14 and x < 0.22: return sin((x - 0.14) / 0.08 * PI) * 0.16
	if x > 0.26 and x < 0.30: return -sin((x - 0.26) / 0.04 * PI) * 0.24
	if x >= 0.30 and x < 0.36: return sin((x - 0.30) / 0.06 * PI) * 1.0
	if x >= 0.36 and x < 0.41: return -sin((x - 0.36) / 0.05 * PI) * 0.38
	if x > 0.48 and x < 0.62: return sin((x - 0.48) / 0.14 * PI) * 0.24
	return 0.0


func _draw() -> void:
	var s := size
	if s.x <= 1.0 or s.y <= 1.0: return
	var a := _alpha_globale()
	if a <= 0.001: return
	var k := minf(s.x / 1920.0, s.y / 1080.0)
	var apri := _apertura_otturatore()
	var contenuto_a := a * clampf(1.0 - apri * 2.1, 0.0, 1.0)

	# Micro-scossa breve all'impatto del titolo
	var scossa := Vector2.ZERO
	if _t >= TITOLO_T and _t < TITOLO_T + 0.32 and not _saltata:
		var decad := 1.0 - (_t - TITOLO_T) / 0.32
		scossa = Vector2(sin(_t * 95.0), cos(_t * 117.0)) * (9.0 * k * decad * decad)

	var cx := s.x * 0.5 + scossa.x
	var cy := s.y * 0.5 + scossa.y

	# 1. Sfondo scuro o porte dell'otturatore cinema
	if apri <= 0.001:
		draw_rect(Rect2(Vector2.ZERO, s), Color(0.015, 0.018, 0.016, a))
	else:
		var h_porta := s.y * 0.5 * (1.0 - apri)
		if h_porta > 1.0:
			draw_rect(Rect2(Vector2.ZERO, Vector2(s.x, h_porta)), Color(0.015, 0.018, 0.016, a))
			draw_rect(Rect2(Vector2(0.0, s.y - h_porta), Vector2(s.x, h_porta)), Color(0.015, 0.018, 0.016, a))
			var col_bordo := Color(Stile.AMBRA.r, Stile.AMBRA.g, Stile.AMBRA.b, 0.75 * a * (1.0 - apri))
			draw_line(Vector2(0.0, h_porta), Vector2(s.x, h_porta), col_bordo, maxf(2.0, 2.5 * k))
			draw_line(Vector2(0.0, s.y - h_porta), Vector2(s.x, s.y - h_porta), col_bordo, maxf(2.0, 2.5 * k))

	if contenuto_a <= 0.005 or _t == 0.0: return

	# 2. Griglia topografica tattica
	var griglia_a := clampf(_t / 0.85, 0.0, 1.0) * 0.075 * contenuto_a
	var cella := maxf(48.0, 86.0 * k)
	var col_griglia := Color(0.55, 0.72, 0.52, griglia_a)
	var gx := fposmod(cx, cella)
	while gx < s.x:
		draw_line(Vector2(gx, 0.0), Vector2(gx, s.y), col_griglia, 1.0)
		gx += cella
	var gy := fposmod(cy, cella)
	while gy < s.y:
		draw_line(Vector2(0.0, gy), Vector2(s.x, gy), col_griglia, 1.0)
		gy += cella

	# Scanline stile monitor militare
	var passo := maxf(6.0, 8.0 * k)
	var sy := 0.0
	var col_scan := Color(1.0, 0.75, 0.35, 0.022 * contenuto_a)
	while sy < s.y:
		draw_line(Vector2(0.0, sy), Vector2(s.x, sy), col_scan, 1.0)
		sy += passo

	# 3. Scintille / cenere calda in movimento
	var boost_sc := 1.0 + clampf((_t - TITOLO_T) / 0.5, 0.0, 1.0) * 0.9
	for p in _scintille:
		var px := fposmod(p.x + p.vx * _t * boost_sc, 1.0) * s.x
		var py := fposmod(p.y + p.vy * _t * boost_sc, 1.0) * s.y
		var brilla := 0.35 + 0.65 * (0.5 + 0.5 * sin(_t * 4.5 + p.fase))
		var sa := brilla * (0.28 if _t < TITOLO_T else 0.62) * contenuto_a
		var col_sc := Stile.AMBRA.lerp(Stile.ORO, 0.5)
		col_sc.a = sa
		draw_circle(Vector2(px, py), p.r * k, col_sc)

	# 4. Cornice visore + telemetria agli angoli
	var m := 46.0 * k
	var L := 42.0 * k
	var col_ang := Color(Stile.OTTONE.r, Stile.OTTONE.g, Stile.OTTONE.b, 0.70 * contenuto_a)
	var w_ang := maxf(2.0, 2.8 * k)
	draw_line(Vector2(m, m), Vector2(m + L, m), col_ang, w_ang)
	draw_line(Vector2(m, m), Vector2(m, m + L), col_ang, w_ang)
	draw_line(Vector2(s.x - m, m), Vector2(s.x - m - L, m), col_ang, w_ang)
	draw_line(Vector2(s.x - m, m), Vector2(s.x - m, m + L), col_ang, w_ang)
	draw_line(Vector2(m, s.y - m), Vector2(m + L, s.y - m), col_ang, w_ang)
	draw_line(Vector2(m, s.y - m), Vector2(m, s.y - m - L), col_ang, w_ang)
	draw_line(Vector2(s.x - m, s.y - m), Vector2(s.x - m - L, s.y - m), col_ang, w_ang)
	draw_line(Vector2(s.x - m, s.y - m), Vector2(s.x - m, s.y - m - L), col_ang, w_ang)

	var c_log := int(maxf(12.0, 16.0 * k))
	var righe := [
		"CANALE TATTICO 47.9 MHz",
		"SETTORE 04 // MAGAZZINO",
		"SQUADRA: 5 OPERATORI ATTIVI",
		"CONTATTO CONFERMATO",
	]
	for i in righe.size():
		var t_riga := 0.20 + float(i) * 0.42
		if _t >= t_riga:
			var ra := clampf((_t - t_riga) / 0.25, 0.0, 1.0) * 0.85 * contenuto_a
			var col_r := Stile.AMBRA if i == 3 else Stile.KAKI
			Stile.scrivi(self, Stile.PIANO, "> " + Lingua.t(righe[i]), Vector2(m + 18.0 * k, m + 36.0 * k + float(i) * 24.0 * k), c_log, Color(col_r.r, col_r.g, col_r.b, ra), 2)

	var stato_str := "STATO: ALLERTA" if _t >= 2.2 else "STATO: SCANSIONE"
	var stato_col := Stile.POCA if _t >= 2.2 else Stile.VITA
	var sw := Stile.largo(Stile.PIANO, stato_str, c_log)
	Stile.scrivi(self, Stile.PIANO, stato_str, Vector2(s.x - m - 18.0 * k - sw, m + 36.0 * k), c_log, Color(stato_col.r, stato_col.g, stato_col.b, 0.9 * contenuto_a), 2)

	# 5. Radar tattico rotante (0.0 -> 3.1 s, poi si spegne all'impatto del titolo)
	var radar_a := clampf(_t / 0.45, 0.0, 1.0) * (1.0 - clampf((_t - 2.75) / 0.48, 0.0, 1.0)) * contenuto_a
	if radar_a > 0.01:
		var rc := Vector2(cx, cy - 32.0 * k)
		var raggio := 195.0 * k
		var col_cerchio := Color(Stile.VITA.r, Stile.VITA.g, Stile.VITA.b, 0.42 * radar_a)
		draw_arc(rc, raggio, 0.0, TAU, 64, col_cerchio, maxf(1.5, 2.0 * k), true)
		draw_arc(rc, raggio * 0.66, 0.0, TAU, 48, Color(col_cerchio.r, col_cerchio.g, col_cerchio.b, 0.28 * radar_a), 1.4, true)
		draw_arc(rc, raggio * 0.33, 0.0, TAU, 36, Color(col_cerchio.r, col_cerchio.g, col_cerchio.b, 0.22 * radar_a), 1.2, true)
		draw_line(rc - Vector2(raggio, 0.0), rc + Vector2(raggio, 0.0), Color(col_cerchio.r, col_cerchio.g, col_cerchio.b, 0.22 * radar_a), 1.2)
		draw_line(rc - Vector2(0.0, raggio), rc + Vector2(0.0, raggio), Color(col_cerchio.r, col_cerchio.g, col_cerchio.b, 0.22 * radar_a), 1.2)

		# Fascio radar rotante
		var ang := _t * 2.8 - PI * 0.5
		var cono := PackedVector2Array([rc])
		for step in 12:
			var a_step := ang - float(step) * 0.075
			cono.append(rc + Vector2(cos(a_step), sin(a_step)) * raggio)
		draw_colored_polygon(cono, Color(Stile.VITA.r, Stile.VITA.g, Stile.VITA.b, 0.14 * radar_a))
		draw_line(rc, rc + Vector2(cos(ang), sin(ang)) * raggio, Color(Stile.VITA.r, Stile.VITA.g, Stile.VITA.b, 0.9 * radar_a), maxf(2.0, 2.4 * k))

		# 5 punti squadra sul radar
		for b in _bersagli:
			var bp := rc + b * raggio
			var ang_b := atan2(b.y, b.x)
			var diff := fposmod(ang - ang_b, TAU)
			var eco := clampf(1.0 - diff / 2.2, 0.18, 1.0)
			var col_b := Stile.AMBRA if _t >= 2.2 else Stile.VITA
			draw_circle(bp, (4.0 + 3.0 * eco) * k, Color(col_b.r, col_b.g, col_b.b, 0.9 * eco * radar_a))
			draw_arc(bp, (10.0 + 8.0 * (1.0 - eco)) * k, 0.0, TAU, 16, Color(col_b.r, col_b.g, col_b.b, 0.45 * eco * radar_a), 1.4, true)

	# 6. Tracciato ECG in basso (0.0 -> 3.4 s)
	var ecg_a := clampf(_t / 0.35, 0.0, 1.0) * (1.0 - clampf((_t - 2.95) / 0.55, 0.0, 1.0)) * contenuto_a
	if ecg_a > 0.01:
		var ecg_w := s.x * 0.48
		var x0 := cx - ecg_w * 0.5
		var ecg_y := cy + 218.0 * k
		var amp := 44.0 * k
		var prog := clampf(_t / 1.35, 0.0, 1.0)
		var passi := 110
		var punti := PackedVector2Array()
		var n_vis := maxi(2, int(passi * prog))
		var vel := 0.45 + clampf((_t - 1.5) / 1.4, 0.0, 1.0) * 0.55
		for i in n_vis:
			var f := float(i) / float(passi - 1)
			var val := _ecg_valore(f * 2.4 - _t * vel)
			punti.append(Vector2(x0 + f * ecg_w, ecg_y - val * amp))
		var col_ecg := Stile.VITA.lerp(Stile.AMBRA, clampf((_t - 1.7) / 0.8, 0.0, 1.0))
		col_ecg.a = 0.85 * ecg_a
		draw_polyline(punti, col_ecg, maxf(2.0, 2.6 * k), true)
		if punti.size() > 0:
			draw_circle(punti[punti.size() - 1], 4.5 * k, Color(1.0, 0.95, 0.8, ecg_a))

	# 7. Reticolo di puntamento che stringe al centro (2.05 -> 3.35 s)
	if _t >= 2.05 and _t <= 3.45:
		var prog_m := clampf((_t - 2.05) / 1.05, 0.0, 1.0)
		var ease_m := 1.0 - pow(1.0 - prog_m, 3.0)
		var ma := clampf((_t - 2.05) / 0.2, 0.0, 1.0) * (1.0 - clampf((_t - 3.18) / 0.27, 0.0, 1.0)) * contenuto_a
		var dx := lerpf(460.0 * k, 250.0 * k, ease_m)
		var dy := lerpf(240.0 * k, 88.0 * k, ease_m)
		var br := 34.0 * k
		var col_m := Color(Stile.AMBRA.r, Stile.AMBRA.g, Stile.AMBRA.b, 0.9 * ma)
		var wm := maxf(2.0, 3.0 * k)
		draw_line(Vector2(cx - dx, cy - dy), Vector2(cx - dx + br, cy - dy), col_m, wm)
		draw_line(Vector2(cx - dx, cy - dy), Vector2(cx - dx, cy - dy + br), col_m, wm)
		draw_line(Vector2(cx + dx, cy - dy), Vector2(cx + dx - br, cy - dy), col_m, wm)
		draw_line(Vector2(cx + dx, cy - dy), Vector2(cx + dx, cy - dy + br), col_m, wm)
		draw_line(Vector2(cx - dx, cy + dy), Vector2(cx - dx + br, cy + dy), col_m, wm)
		draw_line(Vector2(cx - dx, cy + dy), Vector2(cx - dx, cy + dy - br), col_m, wm)
		draw_line(Vector2(cx + dx, cy + dy), Vector2(cx + dx - br, cy + dy), col_m, wm)
		draw_line(Vector2(cx + dx, cy + dy), Vector2(cx + dx, cy + dy - br), col_m, wm)

	# 8. Lampo caldo all'impatto del titolo
	if _t >= TITOLO_T - 0.06 and _t <= TITOLO_T + 0.55:
		var lf := 1.0 - clampf(absf(_t - (TITOLO_T + 0.04)) / 0.48, 0.0, 1.0)
		if lf > 0.0:
			draw_rect(Rect2(Vector2.ZERO, s), Color(1.0, 0.68, 0.24, 0.24 * lf * lf * contenuto_a))

	# 9. Titolo WAR OR DEATH + PRODUCER NICHOLAS & LUCA
	if _t >= TITOLO_T:
		var dt_tit := _t - TITOLO_T
		var ta := clampf(dt_tit / 0.22, 0.0, 1.0) * contenuto_a
		var punch := 1.0 + 0.14 * exp(-dt_tit * 9.0)
		var corpo_titolo := int(maxf(40.0, 114.0 * k * punch))

		# Alone caldo dietro al titolo
		draw_texture_rect(_sfumata(), Rect2(Vector2(cx - 760.0 * k, cy - 250.0 * k), Vector2(1520.0 * k, 460.0 * k)), false, Color(Stile.AMBRA, 0.20 * ta))

		# Riflesso metallico che scorre una volta sul titolo
		if dt_tit >= 0.25 and dt_tit <= 1.35:
			var sh_u := (dt_tit - 0.25) / 1.10
			var sh_x := lerpf(cx - 420.0 * k, cx + 420.0 * k, sh_u)
			draw_texture_rect(_sfumata(), Rect2(Vector2(sh_x - 110.0 * k, cy - 130.0 * k), Vector2(220.0 * k, 222.0 * k)), false, Color(1.0, 0.92, 0.70, 0.26 * sin(sh_u * PI) * ta))

		Stile.centro(self, Stile.TITOLI, "WAR OR DEATH", Vector2(cx, cy + 16.0 * k), corpo_titolo, Color(Stile.CHIARO.r, Stile.CHIARO.g, Stile.CHIARO.b, ta), int(maxf(4.0, 9.0 * k)))

		# Linea divisoria militare con tacche laterali
		var lw := 340.0 * k * clampf((dt_tit - 0.15) / 0.45, 0.0, 1.0)
		if lw > 2.0:
			var col_l := Color(Stile.AMBRA.r, Stile.AMBRA.g, Stile.AMBRA.b, 0.9 * ta)
			draw_line(Vector2(cx - lw, cy + 48.0 * k), Vector2(cx + lw, cy + 48.0 * k), col_l, maxf(2.0, 3.0 * k))
			draw_rect(Rect2(Vector2(cx - lw - 10.0 * k, cy + 44.0 * k), Vector2(8.0 * k, 8.0 * k)), col_l)
			draw_rect(Rect2(Vector2(cx + lw + 2.0 * k, cy + 44.0 * k), Vector2(8.0 * k, 8.0 * k)), col_l)

		# Firma PRODUCER NICHOLAS & LUCA a battitura
		if dt_tit >= 0.45:
			var firma := "PRODUCER NICHOLAS & LUCA"
			var n_car := clampi(int((dt_tit - 0.45) * 34.0), 1, firma.length())
			var testo_vis := firma.substr(0, n_car)
			var sa := clampf((dt_tit - 0.45) / 0.25, 0.0, 1.0) * contenuto_a
			Stile.centro(self, Stile.TITOLI, testo_vis, Vector2(cx, cy + 98.0 * k), int(maxf(16.0, 26.0 * k)), Color(Stile.ORO.r, Stile.ORO.g, Stile.ORO.b, 0.95 * sa), 3)

	# 10. Avviso discreto per saltare (in basso a destra)
	var hint_a := clampf((_t - 0.35) / 0.45, 0.0, 1.0) * 0.72 * contenuto_a
	if hint_a > 0.01:
		var testo_salto := "Premi un tasto per saltare"
		var c_hint := int(maxf(13.0, 17.0 * k))
		var tw := Stile.largo(Stile.PIANO, testo_salto, c_hint)
		Stile.scrivi(self, Stile.PIANO, testo_salto, Vector2(s.x - m - 18.0 * k - tw, s.y - m - 18.0 * k), c_hint, Color(Stile.KAKI.r, Stile.KAKI.g, Stile.KAKI.b, hint_a), 2)
