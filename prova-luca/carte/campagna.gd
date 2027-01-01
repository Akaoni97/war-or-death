class_name Campagna
## I PACCHETTI DELLA SOPRAVVIVENZA ZOMBIE (Luca, 28/12/2026): tre mappe in fila, cinque ondate per mappa, il mercato in mezzo, una storia dietro. Dentro il pacchetto ci si porta dietro tutto, alla fine si riparte da zero.
## Un pacchetto nuovo e una voce in BLOCCHI: mappe, storia, ondate e boss stanno tutti li, le regole (battaglia_campagna.gd) non si toccano. I numeri sono da provare giocando.
## `viaggio` e quello che resta tra una mappa e l'altra: solo numeri, scritte ed elenchi, cosi si salva su file e si manda a chi gioca online.

const V := Zombie.Tipo.VAGANTE
const C := Zombie.Tipo.CORRIDORE
const U := Zombie.Tipo.URLATORE
const K := Zombie.Tipo.CANE
const G := Zombie.Tipo.GONFIO
const O := Zombie.Tipo.VOMITATORE
const Z := Zombie.Tipo.CORAZZATO
const B := Zombie.Tipo.BESTIONE
const F := Zombie.Tipo.FINTO
const R := Zombie.Tipo.CARRELLISTA
const X := Zombie.Tipo.BRUCIATO
const H := Zombie.Tipo.OSPITE
const E := Zombie.Tipo.CIECO
const S := Zombie.Tipo.SPOROSO
const M := Zombie.Tipo.MACELLAIO
const W := Zombie.Tipo.VEDOVA
const L := Zombie.Tipo.COLOSSO

const PER_MAPPA := 5
static var FILE := "user://campagna.cfg"      # le prove usano il loro
static var corrente := {}                     # il viaggio in corso, da una scena all'altra

## chi, mandate, lati: come Ondate.ORDE. boss: [chi, vita], entrano con l'ultima mandata. grado: 1 medio, 2 boss, 3 mega, 4 colosso (cosa scrive l'annuncio).
## storia: si legge prima di entrare in quella mappa (interfaccia/storia_pacchetto.gd). fine: si legge quando il pacchetto e vinto.
const BLOCCHI: Array[Dictionary] = [
	{id = "via_di_casa", nome = "LA VIA DI CASA", foto = "notte_via_di_casa", misura = "tre mappe, quindici ondate",
		desc = "Una voce alla radio, una casa fuori città con la luce accesa. Dal supermercato al Presidio, fino alla campagna. In mezzo il mercato, in fondo il Colosso.",
		tattica = "TRE MAPPE  ·  MERCATO  ·  SI TIENE TUTTO",
		fine = "All'alba la radio tace. La casa è mezza giù, il Colosso è concime, e per la prima volta da settimane qualcuno mette su il caffè.", tappe = [
		{mappa = "supermercato", nome = "IL SUPERMERCATO", dice = "Riempite gli zaini, poi fuori di qui", storia = "Tre giorni senza mangiare. Poi la radio gracchia una voce: una casa di campagna, fuori città, con la luce ancora accesa. Per arrivarci serve roba, e la roba è qui dentro. Non siete i soli ad avere fame.", ondate = [
			{chi = {V: 3}, mandate = 1, lati = 1},
			{chi = {V: 3, C: 1}, mandate = 1, lati = 1},
			{chi = {V: 4, C: 1}, mandate = 1, lati = 2, boss = [[B, 7]], grado = 1},
			{chi = {V: 4, C: 2, G: 1, U: 1}, mandate = 2, lati = 2},
			{chi = {V: 4, C: 2, K: 1}, mandate = 2, lati = 2, boss = [[M, 9]], grado = 2}]},
		{mappa = "presidio", nome = "IL PRESIDIO", dice = "Tenete la collina, poi giù in metropolitana", storia = "Le strade per uscire dalla città sono chiuse. Resta la metropolitana, e ci si scende dal Presidio. I militari l'hanno tenuto finché hanno potuto, poi hanno smesso di rispondere anche loro. La voce alla radio invece parla ancora.", ondate = [
			{chi = {V: 4, F: 1, C: 2, G: 1}, mandate = 1, lati = 2},
			{chi = {V: 4, X: 1, Z: 1, C: 2, U: 1}, mandate = 2, lati = 3},
			{chi = {V: 4, H: 1, K: 1, C: 2}, mandate = 2, lati = 3, boss = [[W, 10]], grado = 2},
			{chi = {V: 4, X: 1, O: 1, S: 1, C: 3}, mandate = 2, lati = 3},
			{chi = {V: 4, C: 2, Z: 1, U: 1, K: 1}, mandate = 2, lati = 4, boss = [[M, 13], [B, 8]], grado = 3}]},
		{mappa = "casa", nome = "LA CASA DI CAMPAGNA", dice = "La luce è accesa. E lui vi aspettava", storia = "La galleria sbuca tra i campi. La casa c'è, la luce è accesa e la radio parla. Ma ripete la stessa frase da giorni, e in casa non risponde nessuno. Qualcosa di enorme ha imparato che quella voce porta da mangiare.", ondate = [
			{chi = {V: 5, E: 1, C: 3, G: 1}, mandate = 2, lati = 3},
			{chi = {V: 5, H: 1, X: 1, Z: 2, O: 1}, mandate = 2, lati = 4},
			{chi = {V: 5, F: 1, C: 3, S: 1}, mandate = 2, lati = 4, boss = [[W, 12], [B, 9]], grado = 1},
			{chi = {V: 5, E: 1, U: 1, Z: 2, K: 2, C: 2}, mandate = 2, lati = 4},
			{chi = {V: 5, C: 3, G: 1, U: 1}, mandate = 2, lati = 4, boss = [[L, 16]], grado = 4}]}]}]
## Le mappe che un pacchetto puo usare. La Strada e pronta e aspetta il suo.
static func mappe() -> Dictionary: return {"supermercato": MappaSupermercatoZombie, "presidio": MappaPresidio, "casa": MappaCasa, "strada": MappaStrada}

# --- quello che si incassa. Ognuno ha i soldi suoi (Luca, 28/12/2026): il morto paga chi lo ammazza, l'ondata pulita paga uguale tutti quelli in piedi
const PER_MORTO := 3
const PER_CAPO := 9                  # un boss, a chi gli da l'ultimo colpo
const PER_ONDATA := 3

# --- il mercato. Le carte forti sono POSTI_FORTI in tutto a ogni mercato, una a testa, e solo per chi sta sul podio delle uccisioni della mappa appena finita. A pari merito sono tutti sul podio, ma le carte restano quelle.
# La roba base la compra chiunque. I potenziamenti restano a quel soldato fino alla fine del pacchetto, uno per tipo
const POSTI_FORTI := 3
const DOTI := {
	"mira": {nome = "Mirino tarato", valore = 20, dice = "+20% a colpire, sempre", costo = 26, forte = true},
	"azione": {nome = "Sangue freddo", valore = 1, dice = "un'azione in più a ogni turno", costo = 32, forte = true},
	"danno": {nome = "Munizioni pesanti", valore = 1, dice = "+1 danno a ogni colpo", costo = 30, forte = true},
	"muto": {nome = "Silenziatore", valore = 1, dice = "i suoi spari non chiamano i morti", costo = 24, forte = true},
	"vita": {nome = "Pelle dura", valore = 2, dice = "+2 vita", costo = 12, forte = false},
	"passo": {nome = "Gambe buone", valore = 1, dice = "una casella in più a ogni mossa", costo = 12, forte = false}}
const ROBA_COSTO := {"scudo": 10, "benda": 3, "antidoto": 6, "colpi": 6, "carta": 8}
const SCUDO := Ondate.Giubbotto.LEGGERO
const COLPI_COMPRATI := 4
const CARTE_IN_VENDITA := 4          # diverse a ogni mercato
const RITORNO := 2                   # chi e caduto torna al mercato, con le mani vuote e la vita divisa per questo


static func blocco(id: String) -> Dictionary:
	for b in BLOCCHI: if b.id == id: return b
	return BLOCCHI[0]
static func esiste(id: String) -> bool: return BLOCCHI.any(func(b: Dictionary) -> bool: return b.id == id)
static func tappa(v: Dictionary) -> Dictionary: return blocco(v.blocco).tappe[clampi(v.tappa, 0, blocco(v.blocco).tappe.size() - 1)]
static func mappa(v: Dictionary) -> Mappa: return mappe()[tappa(v).mappa].new()
static func ultima(v: Dictionary) -> bool: return v.tappa >= blocco(v.blocco).tappe.size() - 1
## L'ondata contata su tutto il blocco: 1-15.
static func contata(v: Dictionary, n: int) -> int: return v.tappa * PER_MAPPA + n


static func nuovo(id: String, ruoli: Array, seme: int) -> Dictionary:
	var v := {blocco = id, tappa = 0, seme = seme, forti = [], squadra = []}
	for r in ruoli: v.squadra.append({ruolo = int(r), doti = {}, soldi = 0, morti = 0})
	return v


# --- il mercato

## Chi puo prendere una carta forte: quelli che hanno ucciso almeno quanto il terzo. A pari merito ci stanno tutti.
static func podio(v: Dictionary) -> Array[int]:
	var quanti: Array = v.squadra.map(func(s: Dictionary) -> int: return s.get("morti", 0)); var fila := quanti.duplicate(); fila.sort(); fila.reverse()
	var soglia: int = fila[mini(POSTI_FORTI, fila.size()) - 1]; var out: Array[int] = []
	for i in quanti.size(): if quanti[i] >= soglia: out.append(i)
	return out


static func forti_rimaste(v: Dictionary) -> int: return POSTI_FORTI - v.get("forti", []).size()
static func prezzo(cosa: String) -> int: return DOTI[cosa].costo if DOTI.has(cosa) else ROBA_COSTO["carta" if cosa.begins_with("carta_") else cosa]


## "" se quel soldato puo comprarlo, se no perche no.
static func perche_no(v: Dictionary, chi: int, cosa: String) -> String:
	if chi < 0 or chi >= v.squadra.size(): return "scegli un soldato"
	var s: Dictionary = v.squadra[chi]; var id := int(cosa.trim_prefix("carta_")) if cosa.begins_with("carta_") else -1
	if DOTI.has(cosa):
		if s.doti.has(cosa): return "ce l'ha già"
		if DOTI[cosa].forte:
			if chi in v.get("forti", []): return "una a mercato"
			if forti_rimaste(v) < 1: return "finite"
			if chi not in podio(v): return "poche uccisioni"
	elif id >= 0:
		if id not in in_vendita(v): return "già presa"
		if s.get("mano", []).size() >= Carte.MANO_MASSIMA: return "ha le mani piene"
		if s.get("mano", []).count(id) >= Scorte.carte(id, s.ruolo): return "ne ha già abbastanza"
	elif not ROBA_COSTO.has(cosa) or cosa == "carta": return "non c'è"
	elif cosa == "scudo" and s.get("scudo", 0) >= Ondate.GIUBBOTTI[SCUDO].punti: return "ce l'ha già"
	elif cosa == "benda" and s.get("bende", 0) >= Scorte.medicine(s.ruolo): return "ne ha già abbastanza"
	elif cosa == "antidoto" and s.get("antidoti", 0) >= Scorte.medicine(s.ruolo): return "ne ha già abbastanza"
	elif cosa == "colpi" and s.get("armi", []).is_empty(): return "non ha armi da caricare"
	return "" if s.get("soldi", 0) >= prezzo(cosa) else "non bastano i soldi"


static func compra(v: Dictionary, chi: int, cosa: String) -> bool:
	if perche_no(v, chi, cosa) != "": return false
	var s: Dictionary = v.squadra[chi]; s.soldi -= prezzo(cosa)
	if DOTI.has(cosa):
		s.doti[cosa] = DOTI[cosa].valore
		if DOTI[cosa].forte: v.forti = v.get("forti", []) + [chi]
	elif cosa == "scudo": s.giubbotto = SCUDO; s.scudo = Ondate.GIUBBOTTI[SCUDO].punti
	elif cosa == "benda": s.bende = s.get("bende", 0) + 1
	elif cosa == "antidoto": s.antidoti = s.get("antidoti", 0) + 1
	elif cosa == "colpi": s.armi[0].colpi += COLPI_COMPRATI
	else: var id := int(cosa.trim_prefix("carta_")); s.mano = s.get("mano", []) + [id]; v.vendute = v.get("vendute", []) + [id]
	return true


## Le carte sul banco di questo mercato, tolte quelle gia prese. Le stesse per tutti e due, anche online: le decide il seme.
static func in_vendita(v: Dictionary) -> Array[int]:
	var dado := RandomNumberGenerator.new(); dado.seed = v.seme * 31 + v.tappa; var tutte := Ondate.CARTE_UTILI.duplicate(); var out: Array[int] = []
	while out.size() < CARTE_IN_VENDITA and not tutte.is_empty(): out.append(tutte.pop_at(dado.randi_range(0, tutte.size() - 1)))
	return out.filter(func(id: int) -> bool: return id not in v.get("vendute", []))


## Finito il mercato: la mappa dopo.
static func avanti(v: Dictionary) -> void: v.tappa += 1; v.vendute = []; v.forti = []; v.erase("al_mercato")


# --- il viaggio su file: si riprende un altro giorno dal mercato, dall'inizio della mappa o dall'ultima ondata cominciata (Luca, 29/12/2026)
# `in_corso`, se c'e, e la partita a meta: {ondata, fuga, foto (Fotografia, compressa), scena}. Sta solo nel file: chi riprende la toglie dal viaggio

## Prima si scrive accanto, poi si cambia nome: se il gioco si chiude proprio adesso resta il salvataggio di prima.
static func salva(v: Dictionary) -> void:
	var c := ConfigFile.new(); c.set_value("viaggio", "v", v)
	if c.save(FILE + ".nuovo") == OK: DirAccess.rename_absolute(FILE + ".nuovo", FILE)
static func stringi(foto: Dictionary) -> Dictionary: var b := var_to_bytes(foto); return {quanti = b.size(), dati = b.compress(FileAccess.COMPRESSION_ZSTD)}
static func allarga(p: Dictionary) -> Dictionary:
	if not p.get("dati") is PackedByteArray or not p.get("quanti") is int: return {}
	var b: PackedByteArray = p.dati.decompress(p.quanti, FileAccess.COMPRESSION_ZSTD); if b.size() != p.quanti: return {}
	var v: Variant = bytes_to_var(b); return v if v is Dictionary else {}
## A che punto e, per il menu.
static func punto(v: Dictionary) -> String:
	if v.has("al_mercato"): return Lingua.t("il mercato")
	var q := Lingua.t(tappa(v).nome.to_lower()); var k: Dictionary = v.get("in_corso", {})
	return q if k.is_empty() else (Lingua.t("%s, l'uscita è aperta") % q if k.get("fuga", false) else Lingua.t("%s, ondata %d di %d") % [q, k.get("ondata", 1), PER_MAPPA])
static func butta() -> void: if FileAccess.file_exists(FILE): DirAccess.remove_absolute(FILE)
static func lasciato() -> Dictionary:
	var c := ConfigFile.new(); var v: Dictionary = c.get_value("viaggio", "v", {}) if c.load(FILE) == OK else {}
	return v if esiste(v.get("blocco", "")) and v.get("squadra", []).size() == Battle.IN_SQUADRA else {}   # un viaggio di prima dei pacchetti aveva altre mappe: non si riprende. E quello in tre, coi suoi sei, si riprende solo in tre
