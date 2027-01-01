class_name MappaNegozietto
extends MappaCampagna
## IL NEGOZIETTO 20x16, il primo colpo del Bottino (Luca, 29/12/2026). Regole e posti: carte/negozietto.gd.
##   sud la strada, da dove si arriva. In mezzo l'alimentari: porta davanti, una di lato e una sul parcheggio. Dietro il bancone il retro, chiuso; accanto l'ufficio. A nord il vicolo.

const PIANTA: Array[String] = [
	"cccccccccccccccccccc",
	"cccccccccccccccccccc",
	"cccccccccccccccccccc",
	"cccclllllgggggggcccc",
	"cccclllllgggggggcccc",
	"cccclllllgggggggcccc",
	"ccccppppppppppppcccc",
	"ccccppppppppppppcccc",
	"ccccppppppppppppcccc",
	"ccccppppppppppppcccc",
	"ccccppppppppppppcccc",
	"mmmmmmmmmmmmmmmmmmmm",
	"ssssssssssssssssssss",
	"ssssssssssssssssssss",
	"ssssssssssssssssssss",
	"ssssssssssssssssssss"]
const NEGOZIO := Rect2i(4, 3, 12, 8)
var porta: PortaRapina
var sacchi: Dictionary[Vector2i, Node3D] = {}


func pianta() -> Array[String]: return PIANTA
func _init() -> void:
	super(); nome = "Negozietto"; dimensione = Vector2i(20, 16); corsia = Vector2(12, 16)
	partenze = [[Vector2i(1, 12), Vector2i(2, 13), Vector2i(1, 14), Vector2i(2, 11), Vector2i(3, 14), Vector2i(1, 13)], [Vector2i(18, 11), Vector2i(17, 14), Vector2i(18, 1), Vector2i(17, 7), Vector2i(16, 1), Vector2i(17, 1)]]
	casse_carte.assign(Negozietto.POSTI.keys())


func dove(c: Vector2i) -> String:
	if Negozietto.DENTRO.has_point(c): return "NEL RETRO"
	if NEGOZIO.has_point(c): return "IN UFFICIO" if c.y < 6 else ("DIETRO IL BANCONE" if c.x > 12 else "NEL NEGOZIO")
	if c.y < 3: return "NEL VICOLO"
	return "SUL MARCIAPIEDE" if c.y == 11 else ("IN STRADA" if c.y > 11 else ("ACCANTO AL NEGOZIO" if c.x < 4 else "AL PARCHEGGIO"))


static func all_aperto(p: Vector3) -> bool: return not NEGOZIO.has_point(Vector2i(floori(p.x), floori(p.z)))


func muri_() -> void:
	_riga(2, 4, "##PP#V###PP#", "negozio"); _riga(10, 4, "#VVPPVV##VV#", "negozio"); _colonna(3, 3, "#V##PP##", "negozio"); _colonna(15, 3, "####PP##", "negozio")
	_riga(5, 4, "###PP#", "interno"); _riga(5, 10, "##PP##", "interno"); _colonna(9, 3, "###", "interno")


func cose_() -> Array:
	return [
		# il negozio: scaffali, frutta, frigo. Il bancone e una fila: pistola sotto, cassa, chiavi
		["p_scaffale_m", [Vector2i(9, 8), Vector2i(10, 8)], 0], ["p_frutta_m", [Vector2i(6, 8)], 4], ["p_frigo_m", [Vector2i(4, 10), Vector2i(5, 10)], 0], ["p_scatoloni_m", [Vector2i(10, 10)], 10], ["p_scaffale_corto_m", [Vector2i(10, 6)], 0], ["p_distributore_m", [Vector2i(4, 6)], 90],
		["p_banconeA_m", [Vector2i(12, 8)], 90], ["p_banconeA_m", [Vector2i(12, 9)], 90], ["p_banconeA_m", [Vector2i(12, 10)], 90], ["p_scaffale_m", [Vector2i(14, 10), Vector2i(15, 10)], 180],
		# l'ufficio: pronto soccorso al muro e cassetta accanto
		["p_scrivania_m", [Vector2i(5, 4)], 90], ["p_tavolo_m", [Vector2i(5, 5)], 0], ["p_cassa_armi_m", [Vector2i(4, 5)], 90], ["p_schedario_m", [Vector2i(9, 3)], 0], ["p_divano_m", [Vector2i(9, 5)], -90],
		# il retro
		["p_scaffale_corto_m", [Vector2i(15, 4)], -90], ["p_cassa_armi_m", [Vector2i(15, 5)], -90], ["p_cassa_armi_m", [Vector2i(15, 3)], -80],
		# il vicolo
		["p_containerB_m", [Vector2i(11, 0), Vector2i(12, 0), Vector2i(13, 0)], 90], ["p_scatoloni_m", [Vector2i(7, 0)], 14], ["p_pallet_m", [Vector2i(5, 1)], 5], ["p_barile_m", [Vector2i(15, 1)], 0], ["p_gomme_m", [Vector2i(1, 1)], 0], ["p_cassa_m", [Vector2i(9, 2)], -6],
		# di lato e al parcheggio
		["p_furgone_m", [Vector2i(1, 5), Vector2i(1, 6), Vector2i(1, 7)], 0], ["p_cassa_m", [Vector2i(3, 5)], 8], ["p_carrelli_m", [Vector2i(3, 10)], 20], ["p_barile_m", [Vector2i(0, 9)], 0],
		["p_cassa_armi_m", [Vector2i(17, 3)], 12], ["p_pickup_m", [Vector2i(18, 6), Vector2i(18, 7), Vector2i(18, 8)], 180], ["p_moto_m", [Vector2i(16, 5)], 70], ["p_pallet_m", [Vector2i(16, 10)], 0],
		# la strada
		["p_fusca_m", [Vector2i(5, 13), Vector2i(6, 13)], 4], ["p_furgone_m", [Vector2i(10, 14), Vector2i(11, 14), Vector2i(12, 14)], 90], ["p_fusca_m", [Vector2i(15, 13), Vector2i(16, 13)], -5], ["p_lampione_m", [Vector2i(4, 11)], 180], ["p_lampione_m", [Vector2i(16, 11)], 180], ["p_jersey_m", [Vector2i(8, 15)], 90], ["p_vaso_m", [Vector2i(11, 11)], 0]]


func _props() -> Array:
	var out := super()
	for c: Vector2i in Negozietto.POSTI: if Negozietto.POSTI[c] == Estrazione.Genere.SACCO and not board.is_crate(c): board.add_crate(c, "banca_sacco")
	return out


func lampade() -> Array:
	return [[Vector3(6.4, G + 1.5, 8.2), CALDA, 2.3, 4.6], [Vector3(10.8, G + 1.5, 7.4), CALDA, 2.2, 4.4], [Vector3(14.2, G + 1.5, 8.4), CALDA, 2.4, 3.8], [Vector3(6.8, G + 1.4, 4.2), CALDA, 1.9, 3.8], [Vector3(12.8, G + 1.4, 4.3), FREDDA, 2.2, 4.2],
		[Vector3(4.4, G + 1.9, 11.9), CALDA, 2.4, 4.6], [Vector3(16.4, G + 1.9, 11.9), CALDA, 2.4, 4.6], [Vector3(13.6, G + 1.4, 1.8), ROSSA, 1.4, 3.2], [Vector3(8.0, G + 1.4, 11.6), VERDE, 1.6, 3.4], [Vector3(2.6, G + 1.5, 2.4), FREDDA, 1.6, 4.2]]


# --- vista

func _altri_oggetti(_m: Material) -> void:
	porta = PortaRapina.nuova(Negozietto.CAVEAU, G, false); add_child(porta); sacchi = PortaRapina.sacchi(self, Negozietto.POSTI, G, {Vector2i(12, 9): 0.95})
	# la cassetta del pronto soccorso sul tavolo dell'ufficio, con la croce verde
	put("p_pronto_soccorso_m", Vector3(5.5, G + 0.64, 5.5), 20, make_material(BLUE)) if ResourceLoader.exists("res://mappe/modelli/p_pronto_soccorso_m.res") else null
	# l'insegna accesa sopra la porta, e il tendone a strisce
	_insegna("ALIMENTARI", Vector3(8.0, G + WALL_H + 0.24, 11.02), 0.0046, Color(1.0, 0.62, 0.22)); _insegna("RETRO", Vector3(13.0, G + WALL_H + 0.10, 6.09), 0.0020, Color(1.0, 0.30, 0.18))
	var telo := [PortaRapina._tinta(Color(0.52, 0.10, 0.08), 0.0, 0.95), PortaRapina._tinta(Color(0.72, 0.68, 0.58), 0.0, 0.95)]
	for i in 16: var n := PortaRapina._pezzo(self, Vector3(0.25, 0.02, 0.62), telo[i % 2], Vector3(6.12 + i * 0.25, G + WALL_H + 0.0, 11.34)); n.rotation.x = 0.42


func _insegna(testo: String, p: Vector3, grana: float, c: Color) -> void:
	var t := TextMesh.new(); t.text = testo; t.font = Stile.TITOLI; t.font_size = 64; t.pixel_size = grana; t.depth = 0.04; var n := MeshInstance3D.new(); n.mesh = t; n.material_override = Pedina.glow(c, 1.8); n.position = p; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n)


# --- quello che chiede un colpo: come MappaBanca

func centro_porta() -> Vector3: return porta.centro + Vector3(0, 0.6, 0)
func apre_in() -> float: return PortaRapina.APRE_IN
func spalanca(subito := false) -> void: porta.apri(subito)
func richiudi() -> void: porta.chiudi(); for c in sacchi: sacchi[c].visible = true
func vista_inizio() -> Array: return [Vector3(6.0, 0, 10.5), 27.0]
func rosse() -> Array: return [Vector3(8.0, G + 1.5, 8.6), Vector3(13.2, G + 1.5, 4.6), Vector3(14.0, G + 1.4, 1.9)]
