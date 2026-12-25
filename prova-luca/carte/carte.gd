class_name Carte
extends RefCounted
## Elenco delle carte: nomi, testi e numeri si cambiano qui.
## Bersaglio: SE = l'operatore scelto, ALLEATO = lui o un compagno vicino, ZONA = una casella della mappa.

enum Id { MIRA, PERFORANTE, GRANATA, FUMOGENO, SCATTO, PIASTRA, KIT, DRONE, GIUBBOTTO, CLAYMORE, FILO, MOLOTOV, BARRICATA, COLPO }
enum Bersaglio { SE, ALLEATO, ZONA }

## Uguale alla prima voce di VERSIONI.md
const VERSIONE := "v0.86"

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
	Vector2i(16, 8), Vector2i(12, 17), Vector2i(14, 3), Vector2i(14, 12)]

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
const MEDICA_VITA := 1        # a mano, a un compagno accanto: 1 azione, senza dardi e senza limite

## Trappole, fuoco e barricate (scelte di Luca, 22/12/2026). Regole: BattagliaTattica
const CLAYMORE_DANNO := 2
const FILO_DANNO := 1
const FILO_LARGO := 3         # caselle
const MOLOTOV_DANNO := 1      # a chi entra nel fuoco o ci comincia il turno
const MOLOTOV_ROUND := 2
const BARRICATA_LARGA := 2    # passaggi piu larghi non si sbarrano
const SFONDA_COSTO := 2
const BARILE_DANNO := GRANATA_DANNO
const RIPARO_REGGE := 3        # attacchi contro chi ci sta dietro prima che il riparo sia distrutto; con un'esplosione subito

## Guardia, rumore, ferite, arma speciale
const GUARDIA_PERCENTO := 50
const RUMORE_RAGGIO := 6
const SANGUE_PERCENTO := 25   # per ogni colpo da 2 danni o piu
const SANGUE_TURNI := 3
const ARMA_ROUND := 3
const ARMA_COLPI := 3
const ARMA_DANNO := 3
const ARMA_DANNO_COPERTO := 2

## costo = azioni dell'operatore che la gioca; valore e unita = il numero grande sulla carta
## solo = sta nel mazzo soltanto se in squadra c'e quel ruolo (BattagliaOperatori)
const ELENCO := {
	Id.MIRA: {nome = "Mira stabile", valore = "%d%%" % MIRA_PERCENTO, unita = "DI COLPIRE", testo = "Vale per il prossimo tiro", costo = 1, su = Bersaglio.SE},
	Id.PERFORANTE: {nome = "Perforante", valore = "%d+" % Battle.DAMAGE, unita = "DANNI PIENI", testo = "Il prossimo tiro ignora coperture e giubbotto", costo = 1, su = Bersaglio.SE},
	Id.GRANATA: {nome = "Granata", valore = "%d" % GRANATA_DANNO, unita = "DANNI IN AREA", testo = "Esplode in 3x3 e colpisce anche gli amici", costo = 1, su = Bersaglio.ZONA},
	Id.FUMOGENO: {nome = "Fumogeno", valore = "%d" % FUMO_ROUND, unita = "ROUND DI FUMO", testo = "Blocca la vista in un'area 3x3", costo = 1, su = Bersaglio.ZONA},
	Id.SCATTO: {nome = "Scatto", valore = "+%d" % SCATTO_CASELLE, unita = "CASELLE", testo = "Si aggiungono al prossimo movimento", costo = 0, su = Bersaglio.SE},
	Id.PIASTRA: {nome = "Piastra", valore = "+%d" % PIASTRA_SCUDO, unita = "SCUDO", testo = "Assorbe i danni prima della vita", costo = 1, su = Bersaglio.SE},
	Id.KIT: {nome = "Kit medico", valore = "+%d" % KIT_VITA, unita = "VITA", testo = "Per sé o per un compagno accanto", costo = 1, su = Bersaglio.ALLEATO},
	Id.DRONE: {nome = "Drone", valore = "5x5", unita = "CASELLE VISTE", testo = "Scopre i nemici nell'area per questo turno", costo = 1, su = Bersaglio.ZONA},
	Id.GIUBBOTTO: {nome = "Giubbotto", valore = "%d" % GIUBBOTTO_ROUND, unita = "ROUND PROTETTO", testo = "Ogni tiro subìto fa solo 1 danno", costo = 1, su = Bersaglio.SE},
	Id.CLAYMORE: {nome = "Claymore", valore = "%d" % CLAYMORE_DANNO, unita = "DANNI A CHI PASSA", testo = "Nascosta su una casella accanto: ferisce e ferma il nemico", costo = 1, su = Bersaglio.ZONA},
	Id.FILO: {nome = "Filo a strappo", valore = "%d" % FILO_DANNO, unita = "DANNO A CHI PASSA", testo = "Nascosto, largo fino a %d caselle: ferisce e ferma il nemico" % FILO_LARGO, costo = 1, su = Bersaglio.ZONA},
	Id.MOLOTOV: {nome = "Molotov", valore = "%d" % MOLOTOV_ROUND, unita = "ROUND DI FUOCO", testo = "3x3: %d danno a chi ci entra o ci comincia il turno" % MOLOTOV_DANNO, costo = 1, su = Bersaglio.ZONA},
	Id.BARRICATA: {nome = "Barricata", valore = "%d" % SFONDA_COSTO, unita = "AZIONI PER SFONDARLA", testo = "Sbarra una porta o una strettoia: né passo né vista", costo = 1, su = Bersaglio.ZONA},
	Id.COLPO: {nome = "Colpo speciale", valore = "+1", unita = "PER IL GRANATIERE", testo = "Un colpo a caso per il lanciagranate, ovunque sia", costo = 0, su = Bersaglio.SE, solo = Unit.Role.GRENADIER},
}


static func valore(id: int, ruolo: int) -> String:
	return str(FUMO_ROUND_GENIO) if id == Id.FUMOGENO and ruolo == Unit.Role.ENGINEER else ELENCO[id].valore


## Le carte che trovano tutti: quelle legate a un ruolo restano fuori.
static func comuni() -> Array: return ELENCO.keys().filter(func(id: int) -> bool: return not ELENCO[id].has("solo"))


static func area(centro: Vector2i, raggio: int, board: Board) -> Array[Vector2i]:
	var celle: Array[Vector2i] = []
	for y in range(-raggio, raggio + 1):
		for x in range(-raggio, raggio + 1):
			var c := centro + Vector2i(x, y)
			if board.in_bounds(c): celle.append(c)
	return celle
