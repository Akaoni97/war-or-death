class_name NumeriArma
## I cinque numeri di un'arma in fila, uno dopo l'altro: in verde e in rosso dove cambia rispetto a un'altra.
## Li usano la finestra dell'arma sbloccata (sblocco.gd) e l'arma trovata in una cassa (effetti/apertura_cassa.gd).

const RIQUADRO := Vector2(196, 78)
const VOCI := ["DANNO", "AI RIPARI", "MIRA", "GITTATA", "MOVIMENTO"]


## x: il centro della fila; y: il suo bordo alto. contro: l'arma con cui si confronta, vuoto = la pistola di servizio. su: da un ritardo in secondi a quanto e gia comparso, da 0 a 1.
static func disegna(c: CanvasItem, x: float, y: float, quale: String, contro: String, ruolo: int, su: Callable, g := 1.0) -> void:
	var a: Dictionary = Armeria.ARMI[quale]; var s: Dictionary = Armeria.ARMI[contro] if contro != "" else Munizioni.pistola(""); var passo: int = Unit.MOVE[ruolo]; var r := RIQUADRO * g
	var dati := [[a.danno, s.danno, "%d"], [a.coperto, s.coperto, "%d"], [a.mira, s.mira, "%d%%"], [a.gittata, s.gittata, "%d"], [passo + a.passo, passo + s.passo, "%d"]]; var px := x - (r.x * 5 + 12 * g * 4) / 2
	for i in 5:
		var k: float = su.call(i * 0.09); var q := Rect2(Vector2(px + i * (r.x + 12 * g), y + 10 * (1.0 - k)), r); var di: int = dati[i][0] - dati[i][1]; var col := Color(Stile.CHIARO if di == 0 else (Stile.VITA if di > 0 else Stile.POCA), k)
		c.draw_rect(q, Color(0.085, 0.10, 0.12, k)); c.draw_rect(q, Color(0.34, 0.37, 0.41, 0.8 * k), false, 1.0); c.draw_rect(Rect2(q.position.x, q.end.y - 3, q.size.x, 3), Color(col, 0.9 * k))
		var m := q.position + Vector2(q.size.x / 2, 0); var val: String = dati[i][2] % dati[i][0]; var corpo := roundi(32 * g)
		Stile.centro(c, Stile.PIANO, VOCI[i], m + Vector2(0, 21 * g), maxi(12, roundi(13 * g)), Color(Stile.GRIGIO, k), 3); Stile.centro(c, Stile.TITOLI, val, m + Vector2(0, 60 * g), corpo, col, 4)
		if di != 0: Stile.scrivi(c, Stile.PIANO, "%+d" % di, m + Vector2(Stile.largo(Stile.TITOLI, val, corpo) / 2 + 10 * g, 58 * g), maxi(13, roundi(16 * g)), col, 3)
