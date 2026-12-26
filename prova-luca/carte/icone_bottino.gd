class_name IconeBottino
## I simboli dei posti che Punti non aveva (richiesta di Luca, 26/12/2026): cibo, attrezzi e bottino misto. Poligoni in un quadrato da -1 a 1, y verso il basso, come quelli di Punti.

static func forme(genere: String) -> Array[PackedVector2Array]:
	match genere:
		Punti.CIBO: return _mela()
		Punti.ATTREZZI: return _chiave()
		Punti.MISTO: return _cassa()
	return []


## Una mela con la foglia.
static func _mela() -> Array[PackedVector2Array]:
	var q := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32.0; var r := 0.74 - 0.16 * pow(maxf(0.0, -sin(a)), 10.0) - 0.05 * pow(maxf(0.0, sin(a)), 10.0)
		q.append(Vector2(cos(a) * r * 1.06, sin(a) * r + 0.20))
	return [q, PackedVector2Array([Vector2(0.02, -0.42), Vector2(0.10, -0.76), Vector2(0.36, -0.95), Vector2(0.62, -0.94), Vector2(0.54, -0.66), Vector2(0.32, -0.48)])]


## Una chiave inglese di traverso, aperta da tutte e due le parti.
static func _chiave() -> Array[PackedVector2Array]:
	var q := PackedVector2Array([Vector2(-0.17, -0.40), Vector2(-0.46, -0.58), Vector2(-0.46, -0.98), Vector2(-0.20, -1.08), Vector2(-0.20, -0.74), Vector2(0.20, -0.74), Vector2(0.20, -1.08), Vector2(0.46, -0.98), Vector2(0.46, -0.58), Vector2(0.17, -0.40)])
	for i in range(9, -1, -1): q.append(Vector2(q[i].x, -q[i].y))
	return [Transform2D(PI / 4, Vector2.ZERO) * q]


## Una cassa chiusa: coperchio, due meta e il gancio.
static func _cassa() -> Array[PackedVector2Array]:
	return [Punti._quadro(-0.92, -0.70, 0.92, -0.22), Punti._quadro(-0.80, -0.08, -0.22, 0.74), Punti._quadro(0.22, -0.08, 0.80, 0.74), Punti._quadro(-0.22, 0.26, 0.22, 0.74), Punti._quadro(-0.10, -0.08, 0.10, 0.14)]
