class_name Carte
extends RefCounted
## BOZZA. Elenco delle carte: nomi, testi e numeri si cambiano qui.
## Bersaglio: SE = l'operatore scelto, ALLEATO = lui o un compagno vicino, ZONA = una casella della mappa.

enum Id { MIRA, PERFORANTE, GRANATA, FUMOGENO, SCATTO, PIASTRA, KIT, DRONE, GIUBBOTTO }
enum Bersaglio { SE, ALLEATO, ZONA }

## Uguale alla prima voce di VERSIONI.md
const VERSIONE := "v0.07"

const MANO_INIZIALE := 1      # ogni operatore ha la sua mano
const MANO_MASSIMA := 3
const COPIE := 2              # copie di ogni carta nel mazzo di squadra

const MIRA_PERCENTO := 95
const GRANATA_DANNO := 2
const LANCIO := 5             # gittata di granata e fumogeno, in caselle
const RAGGIO_AREA := 1        # 1 = area 3x3
const FUMO_ROUND := 2
const FUMO_ROUND_GENIO := 4   # il fumogeno lanciato dal Genio dura di piu
const SCATTO_CASELLE := 3
const PIASTRA_SCUDO := 2
const KIT_VITA := 2
const DRONE_RAGGIO := 2       # 2 = area 5x5
const GIUBBOTTO_ROUND := 6

## Casse da cercare: oggetti gia presenti sulla mappa. Una carta ciascuna, una volta sola.
## Scelte a distanze simili: 7-10 passi dalla propria partenza, due in mezzo.
const CASSE: Array[Vector2i] = [
	Vector2i(9, 1), Vector2i(9, 4), Vector2i(9, 12), Vector2i(8, 15),
	Vector2i(12, 9), Vector2i(12, 12),
	Vector2i(16, 8), Vector2i(16, 16), Vector2i(14, 3), Vector2i(14, 12)]

## Rifornimenti: casse nuove che arrivano durante la partita, solo equipaggiamento forte.
const RIFORNIMENTO_OGNI := 5      # round; ogni volta 2 casse
const RIFORNIMENTO_SCARTO := 3    # differenza massima di passi dalle due partenze
const RIFORNIMENTO_LONTANE := 5   # caselle tra una cassa e l'altra
const RIFORNIMENTO_CARTE: Array[int] = [Id.PIASTRA, Id.GIUBBOTTO, Id.PERFORANTE, Id.GRANATA]

## Medico
const DARDI := 3              # per tutta la partita
const DARDO_VITA := 2
const DARDO_GITTATA := 5
const A_TERRA_TURNI := 2      # turni della squadra per arrivare a rianimare
const RIANIMA_VITA := 3

## costo = azioni dell'operatore che la gioca
const ELENCO := {
	Id.MIRA: {nome = "Mira stabile", testo = "Prossimo tiro al 95%", costo = 1, su = Bersaglio.SE},
	Id.PERFORANTE: {nome = "Perforante", testo = "Prossimo tiro ignora coperture e giubbotto", costo = 1, su = Bersaglio.SE},
	Id.GRANATA: {nome = "Granata", testo = "2 danni in 3x3, amici compresi", costo = 1, su = Bersaglio.ZONA},
	Id.FUMOGENO: {nome = "Fumogeno", testo = "Blocca la vista in 3x3 per 2 round", costo = 1, su = Bersaglio.ZONA},
	Id.SCATTO: {nome = "Scatto", testo = "Prossimo movimento +3 caselle", costo = 0, su = Bersaglio.SE},
	Id.PIASTRA: {nome = "Piastra", testo = "+2 scudo", costo = 1, su = Bersaglio.SE},
	Id.KIT: {nome = "Kit medico", testo = "+2 vita a lui o a un vicino", costo = 1, su = Bersaglio.ALLEATO},
	Id.DRONE: {nome = "Drone", testo = "Scopre i nemici in 5x5 per questo turno", costo = 1, su = Bersaglio.ZONA},
	Id.GIUBBOTTO: {nome = "Giubbotto", testo = "Per 6 round i tiri fanno 1 danno", costo = 1, su = Bersaglio.SE},
}


static func testo(id: int, ruolo: int) -> String:
	if id == Id.FUMOGENO and ruolo == Unit.Role.ENGINEER: return "Blocca la vista in 3x3 per %d round" % FUMO_ROUND_GENIO
	return ELENCO[id].testo


static func area(centro: Vector2i, raggio: int, board: Board) -> Array[Vector2i]:
	var celle: Array[Vector2i] = []
	for y in range(-raggio, raggio + 1):
		for x in range(-raggio, raggio + 1):
			var c := centro + Vector2i(x, y)
			if board.in_bounds(c): celle.append(c)
	return celle
