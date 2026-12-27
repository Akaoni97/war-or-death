class_name Munizioni
## I colpi contati (richiesta di Luca, 26/12/2026): la pistola non finisce mai in nessuna modalita, i fucili si. Regole: BattagliaMunizioni (DeathMatch e chi ci sta sopra), BattagliaBottino (zombie).
## I numeri sono IN PROVA (SOSPESI.md 46).

const FUCILE := 3              # DeathMatch: colpi con cui ognuno comincia, e quelli dentro a un fucile trovato
const MASSIMO := 6             # quanti ne porta uno, al massimo: valgono per tutti i suoi fucili
const CASSA := 2               # in ogni cassa armi, oltre a quello che c'e gia
const RICCA := 3               # nell'armeria e nei rifornimenti

## La pistola di servizio che ognuno ha nella fondina nel DeathMatch: sicura a due passi, scarsa da lontano. Se no i fucili non servirebbero.
## Quelle scelte nell'ARMERIA o trovate tengono i numeri del roster.
const PISTOLA := "grillo"
const SERVIZIO := {nome = "PISTOLA", mira = 65, gittata = 4}

## Sopravvivenza zombie: colpi dentro a un'arma trovata, secondo chi la prende.
const ZOMBIE := {Unit.Role.HEAVY: 6, Unit.Role.ASSAULT: 6, Unit.Role.COMMANDER: 6, Unit.Role.MEDIC: 5, Unit.Role.ENGINEER: 5, Unit.Role.SCOUT: 5, Unit.Role.HANDLER: 5, Unit.Role.SNIPER: 4, Unit.Role.GRENADIER: 4, Unit.Role.SHADOW: 4, Unit.Role.BREACHER: 5, Unit.Role.FIELD_MEDIC: 5, Unit.Role.RESCUER: 5}

static var _servizio := {}


static func lunga(quale: String) -> bool: return Armeria.ARMI.has(quale) and Armeria.ARMI[quale].classe != Armeria.Classe.PISTOLA

## Il modello di quella che sta nella fondina. Vuoto = quella di servizio.
static func modello(quale: String) -> String: return quale if quale != "" else PISTOLA


## I numeri di quella che sta nella fondina.
static func pistola(quale: String) -> Dictionary:
	if quale != "": return Armeria.ARMI[quale]
	if _servizio.is_empty(): _servizio = Armeria.ARMI[PISTOLA].duplicate(); _servizio.merge(SERVIZIO, true)
	return _servizio


static func in_zombie(ruolo: int) -> int: return ZOMBIE.get(ruolo, 5)
