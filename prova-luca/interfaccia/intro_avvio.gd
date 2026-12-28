class_name IntroAvvio
extends Control
## Intro di avvio saltabile prima del menu principale (Nicholas, 27/12/2026).
## Sequenza leggera disegnata in Godot (~5.8 s): segnale radio + battito ECG,
## lampo caldo con il titolo WAR OR DEATH e firma, poi dissolvenza diretta sul
## diorama 3D del menu. Qualsiasi tasto o clic la salta subito.

signal finita

const DURATA := 5.8
const FADE_INIZIO := 4.3
const DURATA_SALTO := 0.32

static var gia_vista := false

var _t := 0.0
var _saltata := false
var _t_salto := 0.0
var _chiusa := false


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
	var ag := get_node_or_null("/root/AudioGioco")
	if ag != null and ag.has_method("ui_hover"): ag.ui_hover()


## Vero finche lo sfondo nero copre del tutto il diorama dietro.
func opaca() -> bool:
	return _alpha_globale() >= 0.99


func salta() -> void:
	if _saltata or _chiusa: return
	_saltata = true
	_t_salto = 0.0
	var ag := get_node_or_null("/root/AudioGioco")
	if ag != null and ag.has_method("ui_click"): ag.ui_click()


## Al primo avvio c'e davanti la scelta della lingua: l'intro parte dopo.
func _aspetta_lingua() -> bool: return not Lingua.scelta_fatta


func _input(ev: InputEvent) -> void:
	if _chiusa or _saltata or _aspetta_lingua(): return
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
	_t += dt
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


func _alpha_globale() -> float:
	if _chiusa: return 0.0
	if _saltata:
		return clampf(1.0 - _t_salto / DURATA_SALTO, 0.0, 1.0)
	if _t >= FADE_INIZIO:
		return clampf(1.0 - (_t - FADE_INIZIO) / (DURATA - FADE_INIZIO), 0.0, 1.0)
	return 1.0


func _ecg_valore(u: float) -> float:
	# Impulso ECG stilizzato (P-QRS-T) ripetuto in modo pulito
	var x := fposmod(u, 1.0)
	if x > 0.14 and x < 0.22:
		return sin((x - 0.14) / 0.08 * PI) * 0.16
	if x > 0.26 and x < 0.30:
		return -sin((x - 0.26) / 0.04 * PI) * 0.22
	if x >= 0.30 and x < 0.36:
		return sin((x - 0.30) / 0.06 * PI) * 1.0
	if x >= 0.36 and x < 0.41:
		return -sin((x - 0.36) / 0.05 * PI) * 0.36
	if x > 0.48 and x < 0.62:
		return sin((x - 0.48) / 0.14 * PI) * 0.24
	return 0.0


func _draw() -> void:
	var s := size
	if s.x <= 1.0 or s.y <= 1.0: return
	var a := _alpha_globale()
	if a <= 0.001: return
	var k := minf(s.x / 1920.0, s.y / 1080.0)
	var cx := s.x * 0.5
	var cy := s.y * 0.5

	# Sfondo nero tattico
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.018, 0.020, 0.022, a))

	# Leggere righe orizzontali stile monitor da campo
	var passo := maxf(6.0, 8.0 * k)
	var y := 0.0
	var col_riga := Color(1.0, 0.72, 0.35, 0.025 * a)
	while y < s.y:
		draw_line(Vector2(0, y), Vector2(s.x, y), col_riga, 1.0)
		y += passo

	# Cornici agli angoli
	var m := 48.0 * k
	var L := 36.0 * k
	var col_ang := Color(Stile.OTTONE.r, Stile.OTTONE.g, Stile.OTTONE.b, 0.55 * a)
	var w_ang := maxf(2.0, 2.5 * k)
	draw_line(Vector2(m, m), Vector2(m + L, m), col_ang, w_ang)
	draw_line(Vector2(m, m), Vector2(m, m + L), col_ang, w_ang)
	draw_line(Vector2(s.x - m, m), Vector2(s.x - m - L, m), col_ang, w_ang)
	draw_line(Vector2(s.x - m, m), Vector2(s.x - m, m + L), col_ang, w_ang)
	draw_line(Vector2(m, s.y - m), Vector2(m + L, s.y - m), col_ang, w_ang)
	draw_line(Vector2(m, s.y - m), Vector2(m, s.y - m - L), col_ang, w_ang)
	draw_line(Vector2(s.x - m, s.y - m), Vector2(s.x - m - L, s.y - m), col_ang, w_ang)
	draw_line(Vector2(s.x - m, s.y - m), Vector2(s.x - m, s.y - m - L), col_ang, w_ang)

	# Fase 1: segnale radio + tracciato ECG (0.0 -> 2.1 s, poi si attenua dietro il titolo)
	var ecg_a := clampf(_t / 0.35, 0.0, 1.0) * (1.0 - clampf((_t - 1.25) / 0.45, 0.0, 1.0)) * a
	if ecg_a > 0.01:
		var ecg_w := s.x * 0.52
		var x0 := cx - ecg_w * 0.5
		var ecg_y := cy + 12.0 * k
		var amp := 58.0 * k
		var prog := clampf(_t / 1.45, 0.0, 1.0)
		var passi := 110
		var punti := PackedVector2Array()
		var n_vis := maxi(2, int(passi * prog))
		for i in n_vis:
			var f := float(i) / float(passi - 1)
			var val := _ecg_valore(f * 2.2 - _t * 0.35)
			punti.append(Vector2(x0 + f * ecg_w, ecg_y - val * amp))
		var col_ecg := Stile.VITA.lerp(Stile.AMBRA, clampf((_t - 1.1) / 0.6, 0.0, 1.0))
		col_ecg.a = 0.85 * ecg_a
		draw_polyline(punti, col_ecg, maxf(2.0, 2.8 * k), true)
		if punti.size() > 0:
			var punta := punti[punti.size() - 1]
			draw_circle(punta, 5.0 * k, Color(1.0, 0.95, 0.8, ecg_a))

		var radio_a := clampf(_t / 0.4, 0.0, 1.0) * (1.0 - clampf((_t - 1.55) / 0.45, 0.0, 1.0)) * a
		if radio_a > 0.01:
			Stile.centro(self, Stile.PIANO, "FREQUENZA 47.9 MHz  ·  SEGNALE ATTIVO", Vector2(cx, cy - 84.0 * k), int(maxf(14.0, 20.0 * k)), Color(Stile.KAKI.r, Stile.KAKI.g, Stile.KAKI.b, 0.9 * radio_a), 3)

	# Lampo caldo all'entrata del titolo (~1.45 s)
	if _t >= 1.35 and _t <= 2.05:
		var lf := 1.0 - absf((_t - 1.50) / 0.55)
		if lf > 0.0:
			draw_rect(Rect2(Vector2.ZERO, s), Color(1.0, 0.70, 0.28, 0.16 * lf * lf * a))

	# Fase 2: titolo WAR OR DEATH + firma (da 1.45 s in poi)
	if _t >= 1.40:
		var ta := clampf((_t - 1.40) / 0.55, 0.0, 1.0) * a
		var scorr := (1.0 - clampf((_t - 1.40) / 0.65, 0.0, 1.0)) * 18.0 * k
		var corpo_titolo := int(maxf(38.0, 108.0 * k))
		Stile.centro(self, Stile.TITOLI, "WAR OR DEATH", Vector2(cx, cy + 16.0 * k + scorr), corpo_titolo, Color(Stile.CHIARO.r, Stile.CHIARO.g, Stile.CHIARO.b, ta), int(maxf(4.0, 8.0 * k)))

		# Linea divisoria ambra che si apre dal centro
		var lw := 290.0 * k * clampf((_t - 1.65) / 0.55, 0.0, 1.0)
		if lw > 1.0:
			draw_line(Vector2(cx - lw, cy + 44.0 * k), Vector2(cx + lw, cy + 44.0 * k), Color(Stile.AMBRA.r, Stile.AMBRA.g, Stile.AMBRA.b, 0.85 * ta), maxf(2.0, 3.0 * k))

		# Sottotitolo firma
		if _t >= 1.95:
			var sa := clampf((_t - 1.95) / 0.55, 0.0, 1.0) * a
			Stile.centro(self, Stile.PIANO, "UN GIOCO DI NICHOLAS & LUCA", Vector2(cx, cy + 88.0 * k), int(maxf(15.0, 24.0 * k)), Color(Stile.ORO.r, Stile.ORO.g, Stile.ORO.b, 0.95 * sa), 3)

	# Avviso discreto per saltare (in basso a destra)
	var hint_a := clampf((_t - 0.35) / 0.45, 0.0, 1.0) * 0.72 * a
	if hint_a > 0.01:
		var testo_salto := "Premi un tasto per saltare"
		var c_hint := int(maxf(13.0, 17.0 * k))
		var tw := Stile.largo(Stile.PIANO, testo_salto, c_hint)
		Stile.scrivi(self, Stile.PIANO, testo_salto, Vector2(s.x - m - tw - 26.0 * k, s.y - m - 24.0 * k), c_hint, Color(Stile.KAKI.r, Stile.KAKI.g, Stile.KAKI.b, hint_a), 2)
