class_name Armadio
extends RefCounted
## L'ARMADIO DI CASA dell'Estrazione: uno a persona, salvato sul suo computer. Dentro: le armi e la roba portate fuori, e cosa indossa ognuno degli operatori.
## Si parte con parte(): da quel momento cio che gli operatori hanno addosso e in spedizione, non piu in casa. Con rientra() torna solo quello di chi e uscito vivo.
## Le pistole di servizio (Estrazione.SERVIZIO) sono di tutti e non occupano posto: un posto arma vuoto vuol dire quella.
## Nel file ci sono i nomi, non i numeri: cosi una carta o un'arma nuova non rimescola gli armadi.

const VUOTO := {arma = "", altra = "", roba = []}
static var cartella := "user://"                 # le prove la cambiano

var proprietario := "casa"
var armi := {}                                   # nome -> quante
var roba := {}                                   # Carte.Id -> quante
var posti: Array[Dictionary] = []                # uno per operatore: {arma, altra, roba}
var fuori: Array[Dictionary] = []                # in spedizione adesso; vuoto = tutti a casa
var partiti: Array[int] = []                     # quali posti sono partiti da questo armadio: in due online ognuno veste i suoi, e solo quelli tornano qui
var partita := 0                                 # il seme dell'ultima partita online: chi rientra dopo un distacco non riparte due volte
var ultimi: Array[bool] = []                    # chi e tornato dall'ultima spedizione, uno per operatore: al Comando chi manca lascia la branda vuota
var soldi := 0                                   # sacchi presi quando la Banca stava nell'Estrazione: alla prima visita passano al Covo, in soldi
var ultimi_soldi := 0                            # quelli dell'ultima spedizione
var conti := {spedizioni = 0, usciti = 0, caduti = 0}


static func apri(di := "casa") -> Armadio:
	var a := Armadio.new(); a.proprietario = di; a._leggi(); return a


func _init() -> void: _svuota_posti()


func _svuota_posti() -> void:
	posti.clear()
	for i in Estrazione.ASPETTI.size(): posti.append(VUOTO.duplicate(true))   # sempre sei: il sesto si veste solo quando si gioca in tre


func percorso() -> String: return cartella + "armadio_%s.cfg" % proprietario.validate_filename()


static func si_tiene(arma: String) -> bool: return Armeria.ARMI.has(arma) and arma != Estrazione.SERVIZIO


# --- vestire gli operatori. Tutte rispondono se si e potuto fare

func dai_arma(i: int, nome: String) -> bool:
	if armi.get(nome, 0) < 1: return false
	var dove := "arma" if posti[i].arma == "" else "altra"
	if posti[i][dove] != "": _metti(armi, posti[i][dove])
	posti[i][dove] = nome; _leva(armi, nome); return true


func togli_arma(i: int, dove: String) -> bool:
	if posti[i][dove] == "": return false
	_metti(armi, posti[i][dove]); posti[i][dove] = ""
	if dove == "arma" and posti[i].altra != "": posti[i].arma = posti[i].altra; posti[i].altra = ""
	return true


func dai_roba(i: int, id: int) -> bool:
	if roba.get(id, 0) < 1 or posti[i].roba.size() >= Estrazione.TASCHE: return false
	posti[i].roba.append(id); _leva(roba, id); return true


func togli_roba(i: int, quale: int) -> bool:
	if quale < 0 or quale >= posti[i].roba.size(): return false
	_metti(roba, posti[i].roba.pop_at(quale)); return true


static func _metti(dove: Dictionary, cosa: Variant) -> void: dove[cosa] = dove.get(cosa, 0) + 1
static func _leva(dove: Dictionary, cosa: Variant) -> void:
	dove[cosa] -= 1
	if dove[cosa] < 1: dove.erase(cosa)


# --- la spedizione

func parte(quali: Array = range(Battle.IN_SQUADRA), quale_partita := 0) -> Array[Dictionary]:
	fuori.clear(); partiti.assign(quali); partita = quale_partita
	for i in posti.size():
		fuori.append(posti[i].duplicate(true) if i in quali else VUOTO.duplicate(true))
		if i in quali: posti[i] = VUOTO.duplicate(true)
	conti.spedizioni += 1; salva(); return fuori.duplicate(true)


## esiti: BattagliaEstrazione.esiti(). Chi e uscito resta vestito com'era; quello degli altri e perso.
func rientra(esiti: Array) -> void:
	if fuori.is_empty(): return
	ultimi.clear(); ultimi_soldi = esiti.filter(func(e: Dictionary) -> bool: return e.vivo and e.get("sacco", false)).size(); _incassa(ultimi_soldi)
	for i in mini(esiti.size(), posti.size()):
		var e: Dictionary = esiti[i]; ultimi.append(e.vivo)
		if i not in partiti: continue   # quello che ha addosso torna nell'armadio di chi l'ha vestito
		conti["usciti" if e.vivo else "caduti"] += 1
		if e.vivo:
			posti[i] = _pulito(e)
			for id: Variant in e.get("zaino", []): if id is int and Carte.ELENCO.has(id): _metti(roba, id)   # quello che porta nello zaino va sullo scaffale
	fuori.clear(); salva()


## I sacchi portati fuori: nell'Estrazione non ce ne sono piu, il Covo li conta in soldi.
func _incassa(sacchi: int) -> void: soldi += sacchi


## Si e chiuso il gioco a meta (o e andata via la corrente): quello che era partito da casa torna in casa, il bottino no.
func recupera() -> bool:
	if fuori.is_empty(): return false
	for i in partiti: posti[i] = fuori[i].duplicate(true)
	partita = 0; fuori.clear(); salva(); return true


## Solo cose che esistono, al loro posto, e mai la pistola di servizio.
static func _pulito(e: Dictionary) -> Dictionary:
	var v: Array = [e.get("arma", ""), e.get("altra", "")].filter(func(n: Variant) -> bool: return n is String and si_tiene(n)); var r := []
	for id: Variant in e.get("roba", []): if id is int and Carte.ELENCO.has(id) and r.size() < Estrazione.TASCHE: r.append(id)
	return {arma = v[0] if v.size() > 0 else "", altra = v[1] if v.size() > 1 else "", roba = r}


# --- il file

static func _nome(id: int) -> String: return Carte.Id.keys()[Carte.Id.values().find(id)]


func salva() -> bool:
	var c := ConfigFile.new(); var r := {}
	for id: int in roba: r[_nome(id)] = roba[id]
	c.set_value("armadio", "armi", armi); c.set_value("armadio", "roba", r); c.set_value("armadio", "conti", conti); c.set_value("armadio", "soldi", soldi)
	c.set_value("operatori", "posti", posti.map(_scrivi)); c.set_value("operatori", "fuori", fuori.map(_scrivi)); c.set_value("operatori", "ultimi", ultimi); c.set_value("operatori", "partiti", partiti); c.set_value("operatori", "partita", partita)
	_scrivi_altro(c)
	var prima := percorso() + ".nuovo"   # prima intero da parte, poi al posto del vecchio: se salta la corrente ne resta sempre uno buono
	if c.save(prima) != OK: push_warning("Armadio: non si riesce a salvare"); return false
	return DirAccess.rename_absolute(prima, percorso()) == OK


## Quello che ci aggiunge il Covo.
func _scrivi_altro(_c: ConfigFile) -> void: pass
func _leggi_altro(_c: ConfigFile) -> void: pass


static func _scrivi(p: Dictionary) -> Dictionary: return {arma = p.arma, altra = p.altra, roba = p.roba.map(_nome)}


static func _da_file(p: Variant) -> Dictionary:
	if not p is Dictionary: return VUOTO.duplicate(true)
	var r := []; var v: Variant = p.get("roba", [])
	if v is Array: for n: Variant in v: if n is String and Carte.Id.has(n): r.append(Carte.Id[n])
	return _pulito({arma = p.get("arma", ""), altra = p.get("altra", ""), roba = r})


func _leggi() -> void:
	var c := ConfigFile.new()
	if c.load(percorso()) != OK: return
	var a: Variant = c.get_value("armadio", "armi", {}); var r: Variant = c.get_value("armadio", "roba", {}); var k: Variant = c.get_value("armadio", "conti", {})
	if a is Dictionary: for n: Variant in a: if n is String and si_tiene(n) and a[n] is int and a[n] > 0: armi[n] = a[n]
	if r is Dictionary: for n: Variant in r: if n is String and Carte.Id.has(n) and r[n] is int and r[n] > 0: roba[Carte.Id[n]] = r[n]
	if k is Dictionary: for n: String in conti: if k.get(n) is int: conti[n] = k[n]
	var s: Variant = c.get_value("armadio", "soldi", 0); if s is int: soldi = maxi(s, 0)
	var p: Variant = c.get_value("operatori", "posti", []); var f: Variant = c.get_value("operatori", "fuori", [])
	if p is Array: for i in mini(p.size(), posti.size()): posti[i] = _da_file(p[i])
	if f is Array and f.size() in [5, 6]:   # cinque: un file di prima che si giocasse in tre
		for x: Variant in f: fuori.append(_da_file(x))
		while fuori.size() < posti.size(): fuori.append(VUOTO.duplicate(true))
	var q: Variant = c.get_value("operatori", "partiti", range(posti.size())); var n: Variant = c.get_value("operatori", "partita", 0)
	if q is Array: for x: Variant in q: if x is int and x >= 0 and x < posti.size() and x not in partiti: partiti.append(x)
	if n is int: partita = n
	var u: Variant = c.get_value("operatori", "ultimi", [])
	if u is Array and u.size() in [5, 6]: for x: Variant in u: ultimi.append(x is not bool or x)
	_leggi_altro(c)
