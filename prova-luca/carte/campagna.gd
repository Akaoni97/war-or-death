class_name Campagna
## LA CAMPAGNA ZOMBIE (specifica di Luca, 28/12/2026, in AVVISI.md): tre mappe in fila, cinque ondate per mappa, il mercato in mezzo. Dentro il blocco ci si porta dietro tutto, alla fine si riparte da zero.
## Un blocco nuovo e una voce in BLOCCHI: mappe, ondate e boss stanno tutti li, le regole (battaglia_campagna.gd) non si toccano. I numeri sono da provare giocando.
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

## chi, mandate, lati: come Ondate.ORDE. boss: [chi, vita], entrano con l'ultima mandata. grado: 1 medio, 2 boss, 3 mega, 4 colosso (cosa scrive l'annuncio, quanto si incassa).
const BLOCCHI: Array[Dictionary] = [
	{id = "citta", nome = "FUORI DALLA CITTÀ", tappe = [
		{mappa = "casa", nome = "LA CASA", dice = "Difendetevi in casa, poi uscite in strada", ondate = [
			{chi = {V: 3}, mandate = 1, lati = 1},
			{chi = {V: 3, C: 1}, mandate = 1, lati = 1},
			{chi = {V: 4, C: 1}, mandate = 1, lati = 2, boss = [[B, 7]], grado = 1},
			{chi = {V: 4, C: 2, G: 1, U: 1}, mandate = 2, lati = 2},
			{chi = {V: 4, C: 2, K: 1}, mandate = 2, lati = 2, boss = [[M, 9]], grado = 2}]},
		{mappa = "strada", nome = "LA STRADA", dice = "Tra le macchine ferme, fino al supermercato", ondate = [
			{chi = {V: 4, F: 1, C: 2, G: 1}, mandate = 1, lati = 2},
			{chi = {V: 4, X: 1, Z: 1, C: 2, U: 1}, mandate = 2, lati = 3},
			{chi = {V: 4, H: 1, K: 1, C: 2}, mandate = 2, lati = 3, boss = [[W, 10]], grado = 2},
			{chi = {V: 4, R: 1, O: 1, S: 1, C: 3}, mandate = 2, lati = 3},
			{chi = {V: 4, C: 2, Z: 1, U: 1, K: 1}, mandate = 2, lati = 4, boss = [[M, 13], [B, 8]], grado = 3}]},
		{mappa = "supermercato", nome = "IL SUPERMERCATO", dice = "Saccheggiate tutto. E poi arriva lui", ondate = [
			{chi = {V: 5, E: 1, C: 3, G: 1}, mandate = 2, lati = 3},
			{chi = {V: 5, H: 1, X: 1, Z: 2, O: 1}, mandate = 2, lati = 4},
			{chi = {V: 5, F: 1, C: 3, S: 1}, mandate = 2, lati = 4, boss = [[W, 12], [B, 9]], grado = 1},
			{chi = {V: 5, E: 1, R: 1, Z: 2, K: 2, C: 2}, mandate = 2, lati = 4},
			{chi = {V: 5, C: 3, G: 1, U: 1}, mandate = 2, lati = 4, boss = [[L, 16]], grado = 4}]}]}]

# --- quello che si incassa, tutto nella stessa borsa della squadra
const PER_MORTO := 1
const PER_ONDATA := 3
const PER_BOSS := [0, 5, 8, 12, 0]   # secondo il grado dell'ondata

# --- il mercato: potenziamenti che restano a quel soldato fino alla fine del blocco. Uno per tipo a testa; ogni volta che la squadra ne compra uno, quel tipo rincara
const DOTI := {
	"mira": {nome = "Mirino tarato", valore = 20, dice = "+20% a colpire, sempre", costo = 22},
	"azione": {nome = "Sangue freddo", valore = 1, dice = "un'azione in più a ogni turno", costo = 40},
	"danno": {nome = "Munizioni pesanti", valore = 1, dice = "+1 danno a ogni colpo", costo = 34},
	"vita": {nome = "Pelle dura", valore = 2, dice = "+2 vita", costo = 16},
	"passo": {nome = "Gambe buone", valore = 1, dice = "una casella in più a ogni mossa", costo = 14}}
const RINCARO := 50                  # per cento, ogni volta
const ROBA_COSTO := {"benda": 3, "antidoto": 6, "colpi": 6, "carta": 8}
const COLPI_COMPRATI := 4
const CARTE_IN_VENDITA := 4          # diverse a ogni mercato
const RITORNO := 2                   # chi e caduto torna al mercato, con le mani vuote e la vita divisa per questo


static func blocco(id: String) -> Dictionary:
	for b in BLOCCHI: if b.id == id: return b
	return BLOCCHI[0]
static func tappa(v: Dictionary) -> Dictionary: return blocco(v.blocco).tappe[clampi(v.tappa, 0, blocco(v.blocco).tappe.size() - 1)]
static func mappa(v: Dictionary) -> Mappa: return {"casa": MappaCasa, "strada": MappaStrada}.get(tappa(v).mappa, MappaSupermercatoZombie).new()
static func ultima(v: Dictionary) -> bool: return v.tappa >= blocco(v.blocco).tappe.size() - 1
## L'ondata contata su tutto il blocco: 1-15.
static func contata(v: Dictionary, n: int) -> int: return v.tappa * PER_MAPPA + n


static func nuovo(id: String, ruoli: Array, seme: int) -> Dictionary:
	var v := {blocco = id, tappa = 0, seme = seme, soldi = 0, comprate = {}, squadra = []}
	for r in ruoli: v.squadra.append({ruolo = int(r), doti = {}})
	return v


# --- il mercato

static func costo(v: Dictionary, dote: String) -> int: return ceili(DOTI[dote].costo * pow(1.0 + RINCARO / 100.0, v.comprate.get(dote, 0)))


## "" se quel soldato puo comprarlo, se no perche no.
static func perche_no(v: Dictionary, chi: int, cosa: String) -> String:
	if chi < 0 or chi >= v.squadra.size(): return "scegli un soldato"
	var s: Dictionary = v.squadra[chi]
	if DOTI.has(cosa):
		if s.doti.has(cosa): return "ce l'ha già"
		return "" if v.soldi >= costo(v, cosa) else "non bastano i soldi"
	var id := int(cosa.trim_prefix("carta_")) if cosa.begins_with("carta_") else -1
	if id >= 0:
		if id not in in_vendita(v): return "già presa"
		if s.get("mano", []).size() >= Carte.MANO_MASSIMA: return "ha le mani piene"
		if s.get("mano", []).count(id) >= Scorte.carte(id, s.ruolo): return "ne ha già abbastanza"
	elif not ROBA_COSTO.has(cosa) or cosa == "carta": return "non c'è"
	elif cosa == "benda" and s.get("bende", 0) >= Scorte.medicine(s.ruolo): return "ne ha già abbastanza"
	elif cosa == "antidoto" and s.get("antidoti", 0) >= Scorte.medicine(s.ruolo): return "ne ha già abbastanza"
	elif cosa == "colpi" and s.get("armi", []).is_empty(): return "non ha armi da caricare"
	return "" if v.soldi >= prezzo(v, cosa) else "non bastano i soldi"


static func prezzo(v: Dictionary, cosa: String) -> int: return costo(v, cosa) if DOTI.has(cosa) else ROBA_COSTO["carta" if cosa.begins_with("carta_") else cosa]


static func compra(v: Dictionary, chi: int, cosa: String) -> bool:
	if perche_no(v, chi, cosa) != "": return false
	var s: Dictionary = v.squadra[chi]; v.soldi -= prezzo(v, cosa)
	if DOTI.has(cosa): s.doti[cosa] = DOTI[cosa].valore; v.comprate[cosa] = v.comprate.get(cosa, 0) + 1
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
static func avanti(v: Dictionary) -> void: v.tappa += 1; v.vendute = []; v.erase("al_mercato")


# --- il viaggio su file: si puo smettere al mercato e riprendere un altro giorno

static func salva(v: Dictionary) -> void: var c := ConfigFile.new(); c.set_value("viaggio", "v", v); c.save(FILE)
static func butta() -> void: if FileAccess.file_exists(FILE): DirAccess.remove_absolute(FILE)
static func lasciato() -> Dictionary:
	var c := ConfigFile.new(); return c.get_value("viaggio", "v", {}) if c.load(FILE) == OK else {}
