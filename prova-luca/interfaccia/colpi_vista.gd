class_name ColpiVista
## I colpi rimasti, uno per uno: accesi quelli che ci sono, spenti quelli sparati (richiesta di Luca, 26/12/2026). In tutte le modalita: sopra ai riquadri degli operatori, nella targa delle armi, nella rastrelliera degli zombie.

const OTTONE := Color(1.0, 0.80, 0.36)
const TANTI := 8               # oltre, un proiettile e il numero
const PASSO := 11.0


## p: il centro. k: quanto grande. luce: 1 = l'arma che ha in mano, meno = quella che non sta usando.
static func colpo(su: CanvasItem, p: Vector2, k := 1.0, acceso := true, luce := 1.0) -> void:
	var punta := PackedVector2Array([p + Vector2(-3, -2) * k, p + Vector2(-2, -6) * k, p + Vector2(0, -8) * k, p + Vector2(2, -6) * k, p + Vector2(3, -2) * k])
	var bossolo := Rect2(p + Vector2(-3, -2) * k, Vector2(6, 9) * k)
	if acceso:
		su.draw_rect(bossolo, Color(Color(0.83, 0.62, 0.24) * luce, 1)); su.draw_rect(Rect2(p + Vector2(-3, 5) * k, Vector2(6, 2) * k), Color(Color(0.55, 0.39, 0.14) * luce, 1)); su.draw_colored_polygon(punta, Color(Color(0.86, 0.45, 0.27) * luce, 1))
		su.draw_rect(Rect2(p + Vector2(-2, -1) * k, Vector2(1.3, 6) * k), Color(1, 0.93, 0.70, 0.55 * luce)); return
	var giro := PackedVector2Array([p + Vector2(-3, 7) * k]); giro.append_array(punta); giro.append(p + Vector2(3, 7) * k)
	su.draw_colored_polygon(giro, Color(0.10, 0.105, 0.10)); giro.append(giro[0]); su.draw_polyline(giro, Color(0.40, 0.39, 0.35, 0.9), 1.0, true)


## Quanti ne ha su quanti ne comincia. p: a sinistra, a meta altezza. Restituisce quanto e lunga.
static func fila(su: CanvasItem, p: Vector2, n: int, posti: int, k := 1.0, luce := 1.0) -> float:
	var passo := PASSO * k; var m := PASSO * k * 0.5
	if n > TANTI: colpo(su, p + Vector2(m, 0), k, true, luce); var t := "x%d" % n; var c := roundi(15 * k); Stile.scrivi(su, Stile.TITOLI, t, p + Vector2(passo + 2, c * 0.42), c, Color(OTTONE * luce, 1), 3); return passo + 2 + Stile.largo(Stile.TITOLI, t, c)
	var tutti := maxi(n, posti)
	for i in tutti: colpo(su, p + Vector2(m + i * passo, 0), k, i < n, luce)
	return tutti * passo


static func lunga(n: int, posti: int, k := 1.0) -> float: return maxi(n, posti) * PASSO * k


## Il segno di "non finisce mai". p: il centro.
static func infinito(su: CanvasItem, p: Vector2, k := 1.0, c := OTTONE) -> void:
	var v := PackedVector2Array()
	for i in 33: var a := TAU * i / 32.0; var d := 1.0 + sin(a) * sin(a); v.append(p + Vector2(9.0 * cos(a) / d, 10.0 * sin(a) * cos(a) / d) * k)
	su.draw_polyline(v, c, 2.0 * k, true)


## La striscia sopra al riquadro di un operatore, uguale in tutte le modalita.
static func striscia(su: CanvasItem, largo: float, finiti := false) -> void:
	var r := Rect2(0, -27, largo, 23); su.draw_rect(r, Color(0.05, 0.055, 0.045, 0.92)); su.draw_rect(r, Color(Color(1.0, 0.42, 0.32) if finiti else OTTONE, 0.65), false, 1.0)
