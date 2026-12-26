class_name Porte
## LE PORTE (idea di Luca, 26/12/2026), in prova nella sezione Sviluppatori: numeri, dove stanno e come si tirano a sorte.
## Una porta chiusa per la tavola e un muro sul bordo tra due caselle (TavolaCarte.porte). Dall'oblo e dal vetro si guarda e si spara; mani, passi e scoppi no.
## Regole: battaglia_porte.gd. Computer: cpu_porte.gd e CpuZombie. Modelli: effetti/porte_vista.gd. Scena: partita/partita_porte.gd.
## Senza porte in tavola nessuna regola cambia. Online non ci sono: l'altro computer potrebbe averle spente.

enum Tipo { LEGNO, OBLO, VETRO }
enum Stato { APERTA, ACCOSTATA, CHIAVE, GIU }     # GIU: sfondata o saltata, non si chiude piu

const VOCE := "porte"          # il nome in Sviluppatori
const COSTO := {Stato.ACCOSTATA: 1, Stato.CHIAVE: 2}   # azioni: la maniglia, o i calci (come nell'Incursione)
const SENTE := 9               # caselle: i morti sentono una porta che va giu
const ALLARME := 2             # quanto riempie la barra dell'allarme, nella Sopravvivenza
const PESO := {Stato.ACCOSTATA: 3, Stato.CHIAVE: 7}   # quanti passi in piu vale per il computer passare di li

# --- DeathMatch: una parte dei varchi da una casella, uguale per le due squadre. Nessuna a chiave.
const MAPPE := ["Uffici", "Ospedale", "Supermercato"]
const CI_SONO := 60            # percento dei varchi che ha una porta
const ALMENO := 2             # porte in tavola, sempre: con pochi varchi il caso potrebbe non metterne nessuna
const ACCOSTATE := 25          # percento di queste, chiuse ma non a chiave: le altre sono aperte
## Pesi di legno, oblo e vetro.
const TIPI := {"Uffici": [35, 15, 50], "Ospedale": [15, 70, 15], "Supermercato": [40, 35, 25]}

# --- Sopravvivenza zombie, Supermercato: quattro stanze vere, la porta e l'unico ingresso. Il disegno e in mappe/mappa_supermercato_zombie.gd
const STANZE := [
	{nome = "UFFICIO DEL DIRETTORE", dove = Rect2i(4, 0, 6, 3), porta = [Vector2i(6, 2), Vector2i(6, 3)], tipi = [30, 0, 70], morti = [Vector2i(8, 1), Vector2i(5, 1)]},
	{nome = "SPOGLIATOIO", dove = Rect2i(14, 0, 6, 3), porta = [Vector2i(17, 2), Vector2i(17, 3)], tipi = [55, 45, 0], morti = [Vector2i(15, 1), Vector2i(18, 1)]},
	{nome = "MAGAZZINO MERCI", dove = Rect2i(4, 15, 6, 3), porta = [Vector2i(6, 15), Vector2i(6, 14)], tipi = [70, 30, 0], morti = [Vector2i(5, 16), Vector2i(7, 16)]},
	{nome = "CELLA FRIGO", dove = Rect2i(14, 15, 6, 3), porta = [Vector2i(17, 15), Vector2i(17, 14)], tipi = [0, 100, 0], morti = [Vector2i(18, 16), Vector2i(15, 16)]}]
## Ogni notte una stanza e aperta, una accostata e una a chiave, e la quarta a caso: quale, lo dice il sorteggio.
const STANZE_SEMPRE := [Stato.APERTA, Stato.ACCOSTATA, Stato.CHIAVE]
const MORTI := 2               # quanti ne aspettano dietro
const MORTI_CHIAVE := 75       # percento, se e a chiave
const MORTI_ACCOSTATA := 35
## Le porte verso i piazzali. Le due grandi in mezzo restano libere: non si comincia mai murati dentro.
const PIAZZALI := [[Vector2i(3, 3), Vector2i(4, 3)], [Vector2i(3, 14), Vector2i(4, 14)], [Vector2i(20, 14), Vector2i(19, 14)], [Vector2i(20, 3), Vector2i(19, 3)]]
const PIAZZALI_CI_SONO := 75
const PIAZZALI_APERTE := 40
const PIAZZALI_CHIAVE := 20


static var spente := false     # online no: ognuno ha i suoi interruttori, e i due computer devono giocare la stessa mappa
static func attive() -> bool: return not spente and Sviluppatori.attiva(VOCE)
static func chiusa(s: int) -> bool: return s == Stato.ACCOSTATA or s == Stato.CHIAVE
static func trasparente(t: int) -> bool: return t != Tipo.LEGNO


## Il comando per aprirla: scritto qui perche online non passa.
static func mossa(u: Unit, to: Vector2i) -> Dictionary: return {type = "apre", unit = u.id, to = to}


static func dado(sd: Variant) -> RandomNumberGenerator: var r := RandomNumberGenerator.new(); r.seed = hash([sd, VOCE]); return r   # suo: i dadi della partita non si spostano
static func _tipo(r: RandomNumberGenerator, pesi: Array) -> Tipo:
	var n := r.randi_range(1, pesi[0] + pesi[1] + pesi[2])
	for i in 3:
		n -= pesi[i]
		if n <= 0: return i as Tipo
	return Tipo.LEGNO


# --- DeathMatch

## I varchi da una casella sola, in piano: gli unici dove una porta ha senso.
static func varchi(m: Mappa, t: TavolaCarte) -> Array:
	return m.doors.filter(func(d: Array) -> bool: return t.quota(d[0]) == t.quota(d[1]) and t.is_walkable(d[0]) and t.is_walkable(d[1]) and t.varco(d[0], d[1], 1).size() == 1)


## Mette le porte di questa partita. La mappa girata di 180 gradi ha le stesse: stessa porta, stesso stato.
static func sorteggia(m: Mappa, t: TavolaCarte, sd: Variant) -> void:
	if m.nome not in MAPPE: return
	var r := dado(sd); var fatte := {}; var fuori: Array = []
	for d: Array in varchi(m, t):
		if fatte.has(t._edge(d[0], d[1])): continue
		var s: Array = d.map(func(c: Vector2i) -> Vector2i: return m.dimensione - Vector2i.ONE - c); fatte[t._edge(d[0], d[1])] = true; fatte[t._edge(s[0], s[1])] = true
		var c_e := r.randi_range(1, 100) <= CI_SONO; var stato := Stato.ACCOSTATA if r.randi_range(1, 100) <= ACCOSTATE else Stato.APERTA; var tipo := _tipo(r, TIPI[m.nome])
		if c_e: t.metti_porta(d[0], d[1], tipo, stato); t.metti_porta(s[0], s[1], tipo, stato)
		else: fuori.append([d, s, tipo, stato])
	while t.porte.size() < ALMENO and not fuori.is_empty():
		var p: Array = fuori.pop_at(r.randi_range(0, fuori.size() - 1)); for d: Array in p.slice(0, 2): t.metti_porta(d[0], d[1], p[2], p[3])
	# tra le due partenze c'e sempre una strada senza maniglie
	if not Cpu.distances(t, [m.partenze[0][0]] as Array[Vector2i]).has(m.partenze[1][0]): for p in t.porte.values(): t.apri_porta(p.a, p.b, Stato.APERTA)


# --- Sopravvivenza zombie

## La casella sta in una delle quattro stanze?
static func stanza(c: Vector2i) -> int:
	for i in STANZE.size(): if STANZE[i].dove.has_point(c): return i
	return -1


static func in_stanza(t: TavolaCarte, c: Vector2i) -> bool: return not t.porte.is_empty() and stanza(c) >= 0


## Prima che la notte cominci sono tutte accostate: cosi le casse sparse a caso (BattagliaBottino) non finiscono nelle stanze, che hanno le loro.
static func monta(t: TavolaCarte) -> void: for s in STANZE: t.metti_porta(s.porta[0], s.porta[1], Tipo.LEGNO, Stato.ACCOSTATA)


## Tira a sorte com'e ogni porta di stanotte, e chi c'e dietro.
static func abita(b: BattagliaZombie, sd: int) -> void:
	var t := b.board as TavolaCarte
	if t.porte.is_empty(): return
	var r := dado(sd)
	var stati: Array = STANZE_SEMPRE + [STANZE_SEMPRE[r.randi_range(0, 2)]]
	for s in STANZE:
		var stato: Stato = stati.pop_at(r.randi_range(0, stati.size() - 1))
		t.metti_porta(s.porta[0], s.porta[1], _tipo(r, s.tipi), stato)
		var pieno := r.randi_range(1, 100) <= (MORTI_CHIAVE if stato == Stato.CHIAVE else MORTI_ACCOSTATA)
		if chiusa(stato) and pieno: for c: Vector2i in s.morti.slice(0, MORTI): b.addormenta(c, t._edge(s.porta[0], s.porta[1]))
	for d in PIAZZALI:
		var c_e := r.randi_range(1, 100) <= PIAZZALI_CI_SONO; var n := r.randi_range(1, 100); var tipo := _tipo(r, TIPI["Supermercato"])
		if c_e: t.metti_porta(d[0], d[1], tipo, Stato.APERTA if n <= PIAZZALI_APERTE else (Stato.CHIAVE if n <= PIAZZALI_APERTE + PIAZZALI_CHIAVE else Stato.ACCOSTATA))
	b.porte_note = [{}, {}]; b._refresh_sight()
