class_name Ondate
## SOPRAVVIVENZA A ORDE (scelte di Luca, 25/12/2026): dieci orde sempre piu dure, un round di pausa tra una e l'altra, tutti con la pistola all'inizio.
## Finita la decima si apre l'uscita. Nessun avviso su cosa arriva. Tutti i numeri sono qui; le regole in battaglia_ondate.gd.

const V := Zombie.Tipo.VAGANTE
const C := Zombie.Tipo.CORRIDORE
const U := Zombie.Tipo.URLATORE
const K := Zombie.Tipo.CANE          # ognuno conta per una coppia
const G := Zombie.Tipo.GONFIO
const O := Zombie.Tipo.VOMITATORE
const Z := Zombie.Tipo.CORAZZATO
const B := Zombie.Tipo.BESTIONE
const F := Zombie.Tipo.FINTO         # sembra un vagante finche non si alza
const R := Zombie.Tipo.CARRELLISTA
const X := Zombie.Tipo.BRUCIATO
const H := Zombie.Tipo.OSPITE        # ucciso, si rialza: ma nell'orda conta per uno
const E := Zombie.Tipo.CIECO
const S := Zombie.Tipo.SPOROSO

const QUANTE := 10
const PAUSA := 1               # round interi senza arrivi dopo ogni orda
## chi: quanti di ogni razza. mandate: in quanti round entrano. lati: da quanti bordi della mappa. capi: quanti boss, entrano con l'ultima mandata.
const ORDE: Array[Dictionary] = [
	{chi = {V: 3}, mandate = 1, lati = 1},
	{chi = {V: 3, C: 1}, mandate = 1, lati = 1},
	{chi = {V: 2, F: 1, C: 2, K: 1}, mandate = 1, lati = 2},
	{chi = {V: 2, S: 1, R: 1, C: 1, U: 1, G: 2}, mandate = 2, lati = 2},
	{chi = {V: 1, F: 1, H: 1, C: 1, K: 1}, mandate = 1, lati = 2, capi = 1},
	{chi = {V: 2, S: 1, X: 1, C: 2, Z: 1, O: 1}, mandate = 1, lati = 2},
	{chi = {V: 1, F: 1, E: 1, R: 1, C: 2, K: 1, G: 1, B: 1}, mandate = 2, lati = 2},
	{chi = {V: 1, F: 1, H: 1, E: 1, X: 1, C: 2, Z: 1, O: 1, U: 1, G: 1}, mandate = 2, lati = 3},
	{chi = {V: 1, F: 1, S: 1, E: 1, R: 1, X: 1, C: 1, K: 2, Z: 1, B: 1}, mandate = 2, lati = 4},
	{chi = {V: 1, F: 1, H: 1, S: 1, E: 1, R: 1, X: 1, C: 2, O: 1, G: 1}, mandate = 2, lati = 4, capi = 2}]

const VAGANTI_PIU := 2        # in piu in ogni orda della Sopravvivenza (Luca, 27/12/2026): con la presa (Presa) i morti infettano meno
const PIU_DA := 4             # da quale orda. In Difendi o Muori no: le orde li le decide Nicholas
const INGRESSO := 5            # passi in piu, rispetto all'ingresso piu vicino alla squadra, da cui possono ancora entrare
const FUGA := [2, 1]           # con l'uscita aperta: quanti ne entrano a ogni round, e quanti di questi sono vaganti (gli altri corrono)
const RINFORZI: Array[Zombie.Tipo] = [C, V]   # rumore al massimo: chi manca entra tutto insieme, e in piu questi
const RESPIRO := 1             # vita che ognuno riprende quando un'orda e respinta
const POCHI := 3               # rimasti in cosi pochi vengono dritti da voi: niente caccia all'ultimo

# --- armi: quelle del roster di Nicholas (carte/armeria.gd), con i loro numeri. Le pistole non finiscono mai i colpi, le altre si: Munizioni.ZOMBIE
const PISTOLA := "grillo"      # con cosa si comincia, tutti
## Da quale orda si trova ognuna. Ognuno trova solo quelle che il suo ruolo sa usare. Una piu tarda prende il posto di una di prima, e tiene i colpi.
const DA_ORDA := {
	raganella = 1, civetta = 2, tasso = 3, cinghiale = 4,
	furetto = 2, calabrone = 2, mulo = 2, falena = 3, levriero = 3, mastino = 3, gheppio = 3, molosso = 3, istrice = 3,
	volpe = 4, locusta = 4, talpa = 5, airone = 5, muflone = 5, orso = 5, bufalo = 6, nibbio = 7}
const DA_VICINO := 25          # su cento armi trovate da chi ha solo il coltello, quante sono ferri a due mani
const COLPI_DOPPIONE := 4      # niente di meglio da trovare: colpi per quella che ha

# --- la cassa della pausa
const CASSA := "rifornimento"
const CASSA_DISTA := [3, 9]    # passi dal soldato piu vicino
const CASSA_COLPI := 4
const CASSA_BENDE := 1

# --- giubbotti antiproiettile: punti che si consumano prima della vita. Finche ne resta, un morso al busto non apre ferite
enum Giubbotto { NESSUNO, LEGGERO, PESANTE }
const GIUBBOTTI := {
	Giubbotto.LEGGERO: {nome = "Giubbotto leggero", punti = 2, passo = 0, dice = "assorbe 2 danni e ferma i morsi al busto"},
	Giubbotto.PESANTE: {nome = "Giubbotto pesante", punti = 4, passo = 1, dice = "assorbe 4 danni e ferma i morsi al busto, ma fai una casella in meno"}}
const PESANTE_DA := 5          # da quale orda

# --- gadget. Quelli che nel DeathMatch sono carte restano carte; questi tre sono solo qui
enum Gadget { SVEGLIA, TORRETTA, ADRENALINA }
const GADGET := {
	Gadget.SVEGLIA: {nome = "Radiosveglia", dice = "lanciala: per 2 turni i morti vanno da lei"},
	Gadget.TORRETTA: {nome = "Torretta", dice = "mettila accanto: spara da sola a chi si avvicina, finché ha colpi"},
	Gadget.ADRENALINA: {nome = "Adrenalina", dice = "gratis: un'azione in più, subito"}}
const GADGET_MASSIMI := 2      # a testa
const CARTE_UTILI: Array[int] = [Carte.Id.CLAYMORE, Carte.Id.FILO, Carte.Id.MOLOTOV, Carte.Id.BARRICATA, Carte.Id.GRANATA]
const SVEGLIA_TURNI := 2
const SVEGLIA_SENTE := 12
const TORRETTA_GITTATA := 5
const TORRETTA_COLPI := 8
const TORRETTA_RAFFICA := 2    # colpi a round
const TORRETTA_MIRA := 70
const TORRETTA_DANNO := 2

## Su cento cose trovate nei mobili e addosso ai morti, quante diventano roba di questa modalita.
const TROVA_GIUBBOTTO := 6
const TROVA_GADGET := 10


## Cosa puo trovare adesso quel ruolo, meglio di quello che ha. pistole: true o false.
static func trovabili(ruolo: int, n: int, ha: String, pistole: bool) -> Array[String]:
	var out: Array[String] = []; var grado: int = DA_ORDA.get(ha, 0)
	for a: String in DA_ORDA: if Armeria.puo(ruolo, a) and DA_ORDA[a] <= n and DA_ORDA[a] > grado and (Armeria.ARMI[a].classe == Armeria.Classe.PISTOLA) == pistole: out.append(a)
	return out


static func orda(n: int, piu := VAGANTI_PIU) -> Dictionary:
	var o := ORDE[clampi(n, 1, QUANTE) - 1]
	if n >= PIU_DA and piu > 0: o = o.duplicate(true); o.chi[V] = o.chi.get(V, 0) + piu
	return o


## Quanti ne arrivano in tutto. I cani valgono doppio.
static func quanti(n: int) -> int:
	var o := orda(n); var tot: int = o.get("capi", 0)
	for t in o.chi: tot += peso(t) * o.chi[t]
	return tot

static func peso(t: Zombie.Tipo) -> int: return Bestiario.MUTA if t == Zombie.Tipo.CANE else 1
