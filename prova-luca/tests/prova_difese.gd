extends SceneTree
## Modelli delle difese (Difendi o Muori): si caricano, stanno in una casella, poggiano a terra. E l'arredo dell'Incursione sta tutto fuori dalle stanze: nessuna casella cambia.
## Uso: godot --headless --path . -s res://tests/prova_difese.gd

var errori := 0
const INTERE := ["mina_pressione", "mina_pressione_esplosa", "mina_uomo", "mina_uomo_esplosa", "filo_spinato", "filo_spinato_rotto", "barricata", "barricata_rovinata", "barricata_giu", "torretta_base", "torretta_giu", "ripetitore", "ripetitore_giu", "mitragliatrice_base", "mitragliatrice_giu",
	"sacchi", "sacchi_rovinati", "sacchi_giu", "faro_base", "faro_giu", "recinzione", "recinzione_giu", "carica_distanza", "carica_distanza_esplosa", "chiodi", "chiodi_rotti", "fossa_pali", "fossa_pali_usata", "barile_esplosivo", "barile_esplosivo_esploso", "cavallo_frisia", "cavallo_frisia_giu", "riccio_anticarro", "riccio_anticarro_giu", "cancello", "cancello_aperto", "cancello_giu",
	"lanciafiamme_base", "lanciafiamme_giu", "mortaio", "mortaio_giu", "torre_guardia", "torre_guardia_giu", "sirena", "sirena_giu", "cassa_munizioni", "cassa_munizioni_vuota", "banco_riparazioni", "banco_riparazioni_giu", "generatore_giu"]
const ALTE := {ripetitore = 1.62, faro_base = 1.45, sirena = 1.35, torre_guardia = 1.75}      # le altre restano sotto il metro
const GIREVOLI := {torretta_testa = 0.60, mitragliatrice_arma = 0.56, faro_testa = 1.40, lanciafiamme_testa = 0.60}      # altezza del perno


func ok(nome: String, cond: bool) -> void:
	if not cond: errori += 1
	print("OK   " if cond else "ERRORE ", nome)


func _init() -> void:
	await process_frame
	for n: String in INTERE + GIREVOLI.keys():
		var m: Mesh = load("res://mappe/modelli/d_%s_m.res" % n); ok("%s si carica" % n, m != null)
		if m == null: continue
		var a := m.get_aabb()
		if GIREVOLI.has(n): ok("%s: la bocca guarda +Z e la testa resta sopra i sacchi" % n, a.end.z > -a.position.z and a.position.y + GIREVOLI[n] > 0.3)
		else: ok("%s sta in una casella %s" % [n, a.size.snappedf(0.01)], maxf(maxf(-a.position.x, a.end.x), maxf(-a.position.z, a.end.z)) <= 0.62 and a.position.y > -0.16 and a.position.y < 0.03 and a.end.y < ALTE.get(n, 1.0))
	var stanze := Rect2(0, 0, 18, 9)
	for d in DettagliIncursione.ARREDO:
		var g := (load("res://mappe/modelli/%s.res" % d[0]) as Mesh).get_aabb(); var giro := Transform3D(Basis(Vector3.UP, deg_to_rad(d[2])), d[1]); var q := giro * g
		ok("%s a %s sta fuori dalle stanze" % [d[0], d[1]], not stanze.intersects(Rect2(q.position.x, q.position.z, q.size.x, q.size.z)))
	print("FINITO, errori: ", errori); quit(1 if errori > 0 else 0)
