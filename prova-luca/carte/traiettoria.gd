class_name Traiettoria
## COLPI VERI (idea di Luca, 25/12/2026): un tiro mancato non sparisce, prosegue dritto oltre il bersaglio.
## Qui c'e solo la strada che fa: chi prende e cosa rompe lo decide BattagliaFisica. Conti in soli interi: online i due PC trovano la stessa strada.
##
## Resta all'altezza del bersaglio. Muri, cemento, sacchi e terra lo fermano. Sulla lamiera rimbalza una volta sola, ad angolo uguale.

const OLTRE := 4               # caselle oltre il bersaglio, contate come si contano quelle di una granata: in diagonale valgono uno. 0 = regola spenta
const RIMBALZO := 3            # caselle dopo il rimbalzo. 0 = la lamiera lo ferma
const PERCENTO := 50           # di prendere un soldato che sta sulla linea, chiunque sia
const DANNO := 1


## La strada di un colpo sparato da `da`, che ha mancato chi sta in `a`.
## passi: in ordine, {tipo, cella}. passa = casella attraversata, sopra = ci vola sopra, rimbalzo = lamiera, barile, riparo = si rompe, solido, muro (con `verso`), vuoto = esce dalla mappa.
## punti: la linea da disegnare, in caselle (il centro della casella c e c + 0.5).
static func segui(b: Board, da: Vector2i, a: Vector2i) -> Dictionary:
	var passi: Array[Dictionary] = []; var punti: Array[Vector2] = [Vector2(a) + Vector2(0.5, 0.5)]
	var v := (a - da).abs(); var verso := (a - da).sign(); var c := a; var fatti := v; var da_qui := v; var restano := OLTRE; var rimbalzato := false
	var qui := punti[0]; var t := 1.0; var h := b.quota(a) + 1
	while v != Vector2i.ZERO:
		var lato := (1 + 2 * fatti.x) * v.y - (1 + 2 * fatti.y) * v.x; var in_x := lato <= 0; var in_y := lato >= 0
		var fino := (2 * (fatti.x if in_x else fatti.y) + 1) / (2.0 * (v.x if in_x else v.y))   # quando arriva al bordo della casella
		qui += Vector2(verso * v) * (fino - t); t = fino
		var x := c + Vector2i(verso.x, 0); var y := c + Vector2i(0, verso.y); var n := c + Vector2i(verso.x if in_x else 0, verso.y if in_y else 0)
		fatti += Vector2i(int(in_x), int(in_y)); var fatte := fatti - da_qui
		if maxi(fatte.x, fatte.y) > restano: break
		if not b.in_bounds(n): passi.append({tipo = "vuoto", cella = c}); break
		var libero := b._passa(c, n, h, 1) if in_x != in_y else ((b._passa(c, x, h, 1) and b._passa(x, n, h, 1)) or (b._passa(c, y, h, 1) and b._passa(y, n, h, 1)))
		if not libero: passi.append({tipo = "muro", cella = c, verso = n - c}); break
		# su cosa batte, e da che parte
		var cosa := n; var gira_x := in_x; var gira_y := in_y; var batte := _pieno(b, n, h)
		if in_x and in_y:
			var px := _pieno(b, x, h); var py := _pieno(b, y, h)
			if px and py: batte = true; cosa = x
			elif batte and px: gira_y = false
			elif batte and py: gira_x = false
		if batte:
			var nome: String = b.cose.get(cosa, "")
			if b.barili.has(cosa): passi.append({tipo = "barile", cella = cosa}); break
			if rimbalzato or RIMBALZO < 1 or not Materiali.lamiera(nome): passi.append({tipo = "riparo" if b.rompibili.has(cosa) else "solido", cella = cosa}); break
			passi.append({tipo = "rimbalzo", cella = cosa}); punti.append(qui); rimbalzato = true; restano = RIMBALZO; da_qui = fatti
			if in_x and in_y and gira_x != gira_y:   # di striscio su una parete, giusto sullo spigolo: passa nella casella di fianco
				n = y if gira_x else x
				if not b._passa(c, n, h, 1): passi.append({tipo = "muro", cella = c, verso = n - c}); break
				c = n; passi.append({tipo = _dove(b, c, h), cella = c})
			if gira_x: verso.x = -verso.x
			if gira_y: verso.y = -verso.y
			continue
		c = n; passi.append({tipo = _dove(b, c, h), cella = c})
	punti.append(qui); return {passi = passi, punti = punti}


## Un oggetto all'altezza del colpo.
static func _pieno(b: Board, c: Vector2i, h: int) -> bool: return b.is_crate(c) and absi(b.quota(c) + 1 - h) <= 1


static func _dove(b: Board, c: Vector2i, h: int) -> String: return "passa" if absi(b.quota(c) + 1 - h) <= 1 else "sopra"
