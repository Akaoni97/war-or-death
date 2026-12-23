class_name Libreria
## La libreria degli operatori e la squadra scelta (Luca, 23/12/2026). La schermata e interfaccia/selezione_squadra.gd.
##
## Operatore nuovo: ruolo in Unit.Role con MOVE e REACH (operatori/unit.gd), VITA (carte/unita_carte.gd),
## modello (operatori/pedina.gd, FILES) e ritratti (interfaccia/stile.gd, FILE), poi una riga qui: da quel momento si sceglie.
## Per ritirarne uno basta togliere la sua riga.

## Uno per riga, nell'ordine della griglia.
const ELENCO := [
	{ruolo = Unit.Role.MEDIC, nome = "Medico", fa = "Cura i compagni da lontano con i dardi e rialza chi è a terra."},
	{ruolo = Unit.Role.ASSAULT, nome = "Assalto", fa = "Fucile e buona vita. Il soldato per ogni situazione."},
	{ruolo = Unit.Role.ENGINEER, nome = "Genio", fa = "Disinnesca le trappole gratis. Il suo fumogeno dura il doppio."},
	{ruolo = Unit.Role.HEAVY, nome = "Pesante", fa = "Lento e corazzato. Con SOPPRIMI blocca due nemici vicini."},
	{ruolo = Unit.Role.SNIPER, nome = "Cecchino", fa = "La gittata più lunga, ma poca vita."},
	{ruolo = Unit.Role.SCOUT, nome = "Esploratore", fa = "Piazza una telecamera che guarda al posto suo."},
]
const NOMI := {Unit.Role.ASSAULT: "Assalto", Unit.Role.MEDIC: "Medico", Unit.Role.HEAVY: "Pesante", Unit.Role.SNIPER: "Cecchino", Unit.Role.ENGINEER: "Genio", Unit.Role.SCOUT: "Esploratore"}

static var file := "user://opzioni.cfg"
static var blu: Array = Battle.SQUAD.duplicate()   # la squadra di chi gioca, nell'ordine dei posti
static var sorteggio := false                      # avversario a caso: lo accende la schermata


static func voce(ruolo: int) -> Dictionary:
	for v in ELENCO: if v.ruolo == ruolo: return v
	return {}


## Giusta: tutti i posti pieni, solo operatori della libreria, nessun doppione.
static func valida(s: Array) -> bool:
	return s.size() == Battle.IN_SQUADRA and range(s.size()).all(func(i: int) -> bool: return not voce(s[i]).is_empty() and s.find(s[i]) == i)


## L'ultima squadra usata, o quella di serie. Nel file ci sono i nomi: i numeri dei ruoli possono cambiare.
static func ricorda() -> Array:
	var c := ConfigFile.new(); c.load(file); var s := []
	for n in Array(c.get_value("squadra", "operatori", [])):
		for v in ELENCO: if v.nome == n: s.append(v.ruolo)
	return s if valida(s) else Battle.SQUAD.duplicate()


static func scegli(s: Array) -> void:
	if not valida(s): return
	blu = s.duplicate(); sorteggio = true
	var c := ConfigFile.new(); c.load(file); c.set_value("squadra", "operatori", s.map(func(r: int) -> String: return voce(r).nome)); c.save(file)   # carica-modifica-salva: il file e di tutti


static func a_caso() -> Array:
	var s := ELENCO.map(func(v: Dictionary) -> int: return v.ruolo); s.shuffle(); return s.slice(0, Battle.IN_SQUADRA)


## Le due squadre di una partita nuova.
static func squadre() -> Array: return [blu, a_caso() if sorteggio else Battle.SQUAD]
