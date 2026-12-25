class_name FotoArma
## Le immagini delle armi (interfaccia/armi/) da disegnare in poco posto: senza il vuoto intorno, cosi una pistola non resta minuscola. Carte che girano nelle casse e targa delle due armi.

static var _pieno := {}        # arma -> dove sta nella sua immagine


## Solo per chi le usera fra poco: ritagliarle la prima volta costa qualche millesimo.
static func prepara(quali: Array) -> void: for n: String in quali: pieno(n)


static func pieno(quale: String) -> Rect2:
	if not _pieno.has(quale): _pieno[quale] = Rect2(SceltaArma.immagine(quale).get_image().get_used_rect())
	return _pieno[quale]


## Grande quanto ci sta in `spazio`, col centro in m, girata di `giro`. Le corte si vedono un po' piu corte delle lunghe.
static func disegna(su: CanvasItem, quale: String, m: Vector2, spazio: Vector2, giro := 0.0, luce := Color.WHITE) -> void:
	var r := pieno(quale); var c := absf(cos(giro)); var s := absf(sin(giro))
	var k := minf(spazio.x / (r.size.x * c + r.size.y * s), spazio.y / (r.size.x * s + r.size.y * c)) * lerpf(0.80, 1.0, smoothstep(250.0, 480.0, r.size.x))
	su.draw_set_transform(m, giro); su.draw_texture_rect_region(SceltaArma.immagine(quale), Rect2(-r.size * k / 2, r.size * k), r, luce); su.draw_set_transform(Vector2.ZERO)
