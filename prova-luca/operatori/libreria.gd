class_name Libreria
## La libreria degli operatori e la squadra scelta (Luca, 23/12/2026). La schermata e interfaccia/selezione_squadra.gd.
##
## Operatore nuovo: ruolo in Unit.Role con MOVE e REACH (operatori/unit.gd), VITA (carte/unita_carte.gd),
## modello (operatori/pedina.gd, FILES) e ritratti (interfaccia/stile.gd, FILE), poi una riga qui: da quel momento si sceglie.
## Le specialita proprie del ruolo vanno in speciali().
## Per ritirarne uno basta togliere la sua riga.

## Uno per riga, nell'ordine della griglia.
const ELENCO := [
	{ruolo = Unit.Role.RESCUER, nome = "Soccorritore", fa = "Cura chi gli sta accanto meglio di tutti, e rialza chi è a terra.",
		esperto = "Esperto in pronto soccorso"},
	{ruolo = Unit.Role.MEDIC, nome = "Medico", fa = "Cura i compagni da lontano con i dardi e rialza chi è a terra.",
		esperto = "Esperto in cure sotto il fuoco"},
	{ruolo = Unit.Role.FIELD_MEDIC, nome = "Medico tattico", fa = "Si inginocchia e apre il kit: chi gli sta attaccato riprende vita, un po' per turno.",
		esperto = "Esperto in feriti da tenere in piedi"},
	{ruolo = Unit.Role.ASSAULT, nome = "Assalto", fa = "Fucile e buona vita. Il soldato per ogni situazione.",
		esperto = "Esperto in assalti frontali"},
	{ruolo = Unit.Role.ENGINEER, nome = "Genio", fa = "Disinnesca le trappole gratis. Il suo fumogeno dura il doppio.",
		esperto = "Esperto in trappole e fumo"},
	{ruolo = Unit.Role.HEAVY, nome = "Pesante", fa = "Lento e corazzato. Con SOPPRIMI blocca due nemici vicini.",
		esperto = "Esperto in fuoco di copertura"},
	{ruolo = Unit.Role.SNIPER, nome = "Cecchino", fa = "La gittata più lunga, ma poca vita.",
		esperto = "Esperto in tiri da distanza"},
	{ruolo = Unit.Role.SCOUT, nome = "Esploratore", fa = "Piazza una telecamera che guarda al posto suo.",
		esperto = "Esperto in ricognizione"},
	{ruolo = Unit.Role.HANDLER, nome = "Cinofilo", fa = "Mette a terra un cane robot che corre e morde da solo.",
		esperto = "Esperto in cani d'acciaio"},
	{ruolo = Unit.Role.GRENADIER, nome = "Granatiere", fa = "Al posto del tiro usa il lanciagranate: scoppio, fuoco o stordente.",
		esperto = "Esperto in colpi speciali"},
	{ruolo = Unit.Role.SHADOW, nome = "Ombra", fa = "Sparisce alla vista e col coltello fa più male di tutti.",
		esperto = "Esperto in lame e silenzio"},
	{ruolo = Unit.Role.COMMANDER, nome = "Comandante", fa = "Passa un'azione a un compagno vicino: quello può averne tre.",
		esperto = "Esperto in ordini"},
	{ruolo = Unit.Role.BREACHER, nome = "Guastatore", fa = "Attacca la C4 ai muri e apre un varco dove serve a lui.",
		esperto = "Esperto in muri di troppo"},
]
const NOMI := {Unit.Role.ASSAULT: "Assalto", Unit.Role.MEDIC: "Medico", Unit.Role.HEAVY: "Pesante", Unit.Role.SNIPER: "Cecchino", Unit.Role.ENGINEER: "Genio", Unit.Role.SCOUT: "Esploratore",
	Unit.Role.HANDLER: "Cinofilo", Unit.Role.GRENADIER: "Granatiere", Unit.Role.DOG: "Cane robot", Unit.Role.SHADOW: "Ombra", Unit.Role.COMMANDER: "Comandante", Unit.Role.BREACHER: "Guastatore", Unit.Role.FIELD_MEDIC: "Medico tattico", Unit.Role.RESCUER: "Soccorritore"}

## I RAMI col blocco (Luca, 28/12/2026): in squadra entra un operatore solo per ramo. Per ora i medici; gli altri rami stanno in docs/proposta-rami.md.
## Estendere il blocco: una riga qui, dal livello basso al piu alto. Attenti a Battle.SQUAD e alle squadre salvate.
const RAMI := {"Medico": [Unit.Role.RESCUER, Unit.Role.FIELD_MEDIC, Unit.Role.MEDIC]}

static var file := "user://opzioni.cfg"
static var blu: Array = Battle.SQUAD.duplicate()   # la squadra di chi gioca, nell'ordine dei posti
static var quattro: Array = Battle.SQUAD.slice(0, 4)   # quella dell'Incursione, che si ricorda a parte
static var sei: Array = Battle.schiera(6)          # quella da tre giocatori, che si ricorda a parte
static var sorteggio := false                      # avversario a caso: lo accende la schermata
static var armi := {}                              # ruolo -> arma scelta da chi gioca (carte/armeria.gd). Chi non c'e ha quella di serie


static func voce(ruolo: int) -> Dictionary:
	for v in ELENCO: if v.ruolo == ruolo: return v
	return {}


## Quanto si scosta dal soldato comune (l'Assalto), letto dai numeri veri: [scritta, a favore]. La gittata e dell'arma (Armeria).
static func scarti(r: int) -> Array:
	var b := Unit.Role.ASSAULT; var out := []
	for q in [["Mobilità", Unit.MOVE[r] - Unit.MOVE[b]], ["Vita", UnitaCarte.VITA[r] - UnitaCarte.VITA[b]], ["Scudo", UnitaCarte.SCUDO.get(r, 0) - UnitaCarte.SCUDO.get(b, 0)]]:
		if q[1] != 0: out.append(["%s %+d" % q, q[1] > 0])
	return out


## Quello che sa fare solo lui, in poche parole: una riga l'una nel riquadro.
static func speciali(r: int) -> Array[String]:
	var out: Array[String] = []
	match r:
		Unit.Role.ASSAULT: out = ["Equilibrato: niente punti deboli"]
		Unit.Role.MEDIC: out = ["%d dardi curanti: +%d vita" % [Carte.DARDI, Carte.DARDO_VITA], "Ne porta fino a %d" % Scorte.DARDI_MASSIMI, "Cura chi è accanto, senza limite", "Rialza chi è a terra"]
		Unit.Role.FIELD_MEDIC: out = ["Punto di stabilizzazione: 3x3", "+%d vita a turno a chi ci sta dentro" % Soccorso.VITA, "In ginocchio non fa altro", "Niente dardi, non rianima"]
		Unit.Role.RESCUER: out = ["Cura chi è accanto: +%d vita" % Soccorso.MANI, "Una volta per turno", "Rialza chi è a terra", "Niente dardi, niente aura"]
		Unit.Role.ENGINEER: out = ["Disinnesca trappole gratis", "Fumogeno: %d round" % Carte.FUMO_ROUND_GENIO]
		Unit.Role.HEAVY: out = ["SOPPRIMI: due nemici vicini"]
		Unit.Role.SCOUT: out = ["Telecamera da piazzare"]
		Unit.Role.HANDLER: out = ["Cane robot: %d vita, morso da %d" % [UnitaCarte.VITA[Unit.Role.DOG], Cane.MORSO], "A fine turno corre e morde da solo"]
		Unit.Role.GRENADIER: out = ["Lanciagranate: 3 tipi, gittata %d" % Lanciagranate.GITTATA, "%d granate all'inizio, al massimo %d" % [Lanciagranate.INIZIO * 3, Lanciagranate.MASSIMO], "Altri colpi: carte e casse"]
		Unit.Role.SNIPER: out = ["Parte con un Perforante", "Ne porta fino a %d" % Scorte.carte(Carte.Id.PERFORANTE, r)]
		Unit.Role.SHADOW: out = ["Sparisce fino al turno dopo", "Coltello: %d danni" % (Coltello.DANNO + Ombra.LAMA)]
		Unit.Role.COMMANDER: out = ["Dà un'azione a un compagno", "Entro %d caselle, 1 volta per turno" % Comando.ENTRO]
		Unit.Role.BREACHER: out = ["%d cariche di C4: sfonda i muri" % Cariche.QUANTE, "Scoppio: %d danni a chi è attaccato" % Cariche.DANNO]
	if r in Passo.FELPATI: out.append("Passo felpato: %d mosse zitte" % Passo.FELPATO)
	if r in Passante.RUOLI: out.append("Colpo passante: %d a chi è dietro" % Passante.DANNO)
	return out


## Il ramo col blocco di quel ruolo, "" se non ne ha.
static func ramo(r: int) -> String:
	for n: String in RAMI: if r in RAMI[n]: return n
	return ""


## Chi in quella squadra occupa gia il ramo di r, che non sia r stesso. -1: nessuno, il posto c'e.
static func rivale(s: Array, r: int) -> int:
	var n := ramo(r)
	if n != "": for x: int in s: if x != r and ramo(x) == n: return x
	return -1


## Giusta: tutti i posti pieni, solo operatori della libreria, nessun doppione, uno solo per ramo.
static func valida(s: Array, quanti := Battle.IN_SQUADRA) -> bool:
	return s.size() == quanti and range(s.size()).all(func(i: int) -> bool: return not voce(s[i]).is_empty() and s.find(s[i]) == i and rivale(s, s[i]) < 0)


## L'ultima squadra usata, o quella di serie. Nel file ci sono i nomi: i numeri dei ruoli possono cambiare.
## Con quattro posti e la squadra dell'Incursione.
static func ricorda(quanti := Battle.IN_SQUADRA) -> Array:
	var c := ConfigFile.new(); c.load(file); var s := []
	for n in Array(c.get_value("squadra", _chiave(quanti), [])):
		for v in ELENCO: if v.nome == n: s.append(v.ruolo)
	return s if valida(s, quanti) else _aggiusta(s, quanti)


## Squadra salvata prima del blocco, con due medici: resta il primo, l'altro lascia il posto a uno di serie. Rovinata in altro modo: quella di serie.
static func _aggiusta(s: Array, quanti: int) -> Array:
	var out := s.duplicate()
	for i in out.size():
		if rivale(out.slice(0, i), out[i]) < 0: continue
		var liberi := Battle.schiera(6).filter(func(r: int) -> bool: return r not in out and rivale(out, r) < 0)
		if not liberi.is_empty(): out[i] = liberi[0]
	return out if valida(out, quanti) else Battle.schiera(quanti)


static func _chiave(quanti: int) -> String: return {4: "incursione", 6: "sei"}.get(quanti, "operatori")
## La squadra scelta, da quattro, da cinque o da sei.
static func mia(quanti := Battle.IN_SQUADRA) -> Array: return {4: quattro, 6: sei}.get(quanti, blu)


static func scegli(s: Array) -> void:
	if s.size() not in [4, 5, 6] or not valida(s, s.size()): return
	match s.size():
		4: quattro = s.duplicate()
		5: blu = s.duplicate()
		6: sei = s.duplicate()
	sorteggio = true
	var c := ConfigFile.new(); c.load(file); c.set_value("squadra", _chiave(s.size()), s.map(func(r: int) -> String: return voce(r).nome)); c.save(file)   # carica-modifica-salva: il file e di tutti


static func a_caso() -> Array:
	var s := ELENCO.map(func(v: Dictionary) -> int: return v.ruolo); s.shuffle(); var out := []
	for r: int in s: if out.size() < Battle.IN_SQUADRA and rivale(out, r) < 0: out.append(r)
	return out


## Le due squadre di una partita nuova.
static func squadre() -> Array: return [mia(), a_caso() if sorteggio else Battle.schiera()]

## Con che arma arriva ognuno: chi gioca con le sue, l'avversario con quelle che gli capitano, ma solo fra quelle gia sbloccate da chi gioca. s: come squadre().
static func armamenti(s: Array) -> Array:
	var chiuse := Carriera.chiuse()
	return [s[0].map(func(r: int) -> String: return armi.get(r, "")), s[1].map(func(r: int) -> String: return Armeria.a_caso(r, randi(), chiuse) if sorteggio else "")]


static func impugna(ruolo: int, quale: String) -> void:
	if not Armeria.puo(ruolo, quale) or not Carriera.aperta(quale): return
	armi[ruolo] = quale
	var c := ConfigFile.new(); c.load(file); var v := {}; for r: int in armi: v[NOMI[r]] = armi[r]
	c.set_value("squadra", "armi", v); c.save(file)


## Le armi dell'ultima volta. Quelle che non esistono piu, che quel ruolo non porta o che sono ancora da sbloccare tornano di serie.
static func ricorda_armi() -> void:
	var c := ConfigFile.new(); c.load(file)
	var v: Variant = c.get_value("squadra", "armi", {}); armi = {}; var chiuse := Carriera.chiuse()
	if v is Dictionary: for r: int in NOMI: var n := str(v.get(NOMI[r], "")); if Armeria.puo(r, n) and not chiuse.has(n): armi[r] = n
