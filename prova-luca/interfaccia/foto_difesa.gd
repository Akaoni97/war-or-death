class_name FotoDifesa
## Le foto delle difese (interfaccia/difese, fatte da strumenti/difese_foto.gd): una per tipo, per l'albero e per il pannello.

const FILE := {
	Difendi.Difesa.BARRICATA: "barricata", Difendi.Difesa.SACCHI: "sacchi", Difendi.Difesa.FILO: "filo_spinato", Difendi.Difesa.MINA: "mina_pressione", Difendi.Difesa.TORRETTA: "torretta",
	Difendi.Difesa.FARO: "faro", Difendi.Difesa.RECINZIONE: "recinzione", Difendi.Difesa.RIPETITORE: "ripetitore", Difendi.Difesa.SIRENA: "sirena", Difendi.Difesa.CHIODI: "chiodi",
	Difendi.Difesa.FOSSA: "fossa_pali", Difendi.Difesa.CAVALLO: "cavallo_frisia", Difendi.Difesa.RICCIO: "riccio_anticarro", Difendi.Difesa.CANCELLO: "cancello", Difendi.Difesa.LANCIAFIAMME: "lanciafiamme",
	Difendi.Difesa.MORTAIO: "mortaio", Difendi.Difesa.BARILE: "barile_esplosivo", Difendi.Difesa.CARICA: "carica_distanza", Difendi.Difesa.TORRE: "torre_guardia", Difendi.Difesa.MUNIZIONI: "cassa_munizioni", Difendi.Difesa.BANCO: "banco_riparazioni"}
static var _foto := {}


static func di(q: int) -> Texture2D:
	if not _foto.has(q): _foto[q] = load("res://interfaccia/difese/%s.webp" % FILE[q])
	return _foto[q]


## Tutta dentro il riquadro, appoggiata in basso, con la sua ombra a terra.
static func disegna(su: CanvasItem, q: int, r: Rect2, col := Color.WHITE) -> void:
	var t := di(q); var k := minf(r.size.x / t.get_width(), r.size.y / t.get_height()); var g := t.get_size() * k; var p := Vector2(r.position.x + (r.size.x - g.x) / 2.0, r.end.y - g.y)
	for i in 4: su.draw_set_transform(Vector2(p.x + g.x / 2.0, r.end.y - g.y * 0.07), 0, Vector2(1.0, 0.16)); su.draw_circle(Vector2.ZERO, g.x * (0.56 - i * 0.05), Color(0, 0, 0, 0.16 * col.a), true, -1, true)
	su.draw_set_transform(Vector2.ZERO); su.draw_texture_rect(t, Rect2(p, g), false, col)
