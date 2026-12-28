class_name IconeMorti
## Lo stemma di ogni morto, accanto al nome: disegni di strumenti/icone_morti.py, uno per razza, viola; i boss con la corona.

const NOMI := {Zombie.Tipo.VAGANTE: "vagante", Zombie.Tipo.CORRIDORE: "corridore", Zombie.Tipo.URLATORE: "urlatore", Zombie.Tipo.CANE: "cane", Zombie.Tipo.STRISCIANTE: "strisciante", Zombie.Tipo.BESTIONE: "bestione",
	Zombie.Tipo.VOMITATORE: "vomitatore", Zombie.Tipo.GONFIO: "gonfio", Zombie.Tipo.CORAZZATO: "corazzato", Zombie.Tipo.MACELLAIO: "macellaio", Zombie.Tipo.VEDOVA: "vedova",
	Zombie.Tipo.CARRELLISTA: "carrellista", Zombie.Tipo.FINTO: "finto", Zombie.Tipo.BRUCIATO: "bruciato",
	Zombie.Tipo.OSPITE: "ospite", Zombie.Tipo.CIECO: "cieco", Zombie.Tipo.SPOROSO: "sporoso",
	Zombie.Tipo.COLOSSO: "colosso", Zombie.Tipo.BOZZO: "bozzo", Zombie.Tipo.MOZZATO: "mozzato"}
static var _fatte := {}


static func di(z: UnitaZombie) -> Texture2D: return _prendi("infetto" if z.era >= 0 else "ospite_aperto" if z.aperto else "mozzato" if z.maturo else NOMI[z.aspetto()])   # chi finge di essere un vagante ne ha anche lo stemma
static func colore(z: UnitaZombie) -> Color: return Color(0.76, 0.42, 1.0) if z.boss() else Color(0.82, 0.56, 1.0)


static func _prendi(n: String) -> Texture2D:
	if not _fatte.has(n): _fatte[n] = load("res://interfaccia/icone_morti/%s.png" % n)
	return _fatte[n]


static func disegna(su: CanvasItem, z: UnitaZombie, centro: Vector2, lato: float, velo := 1.0) -> void:
	su.draw_texture_rect(di(z), Rect2(centro - Vector2.ONE * lato / 2, Vector2.ONE * lato), false, Color(1, 1, 1, velo))


## I punti vita: tacche piene, e il posto vuoto di quelle perse.
static func vita(su: CanvasItem, a: Vector2, passo: float, alto: float, piene: int, tutte: int, c: Color) -> void:
	su.draw_rect(Rect2(a - Vector2.ONE, Vector2(tutte * passo + 1, alto + 2)), Color(0.04, 0.0, 0.07, 0.82))
	for k in tutte: su.draw_rect(Rect2(a + Vector2(k * passo, 0), Vector2(passo - 1, alto)), c if k < piene else Color(c, 0.16))
