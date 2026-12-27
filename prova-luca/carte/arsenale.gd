class_name Arsenale
## Quello che si trova e si tiene addosso nella SOPRAVVIVENZA ZOMBIE (idea di Luca, 24/12/2026). I numeri sono tutti qui.
## Un posto per l'arma da vicino, uno per una seconda arma da fuoco, e un pezzo di equipaggiamento per ogni parte del corpo (Ferite.Parte).
## Chi trova una cosa la prende per se. Le armi finiscono: quelle da vicino si rompono, le altre restano senza colpi.

enum Arma { PIEDE, MAZZA, ASCIA, POMPA, SILENZIATA }

## vicino: si usa al posto del coltello, muta come lui. danno, dura = colpi prima di rompersi (0 = mai). pesi: quanto spesso si trova.
const ARMI := {
	Arma.PIEDE: {nome = "Piede di porco", vicino = true, danno = 3, dura = 0, peso = 24, dice = "danno 3, non si rompe. Porte a chiave, barricate e vetri con un'azione sola"},
	Arma.MAZZA: {nome = "Mazza chiodata", vicino = true, danno = 3, dura = 8, peso = 24, dice = "danno 3 e lo stordisce: un'azione in meno"},
	Arma.ASCIA: {nome = "Ascia antincendio", vicino = true, danno = 5, dura = 6, peso = 18, dice = "danno 5: ne resta poco. Spacca i mobili di legno, e contro il legno non si rovina"},
	Arma.POMPA: {nome = "Fucile a pompa", vicino = false, danno = 4, coperto = 2, gittata = 3, mira = 75, classe = Armeria.Classe.POMPA, colpi = 4, rosa = 2, peso = 18, dice = "danno 4 entro 3 caselle, e 2 a chi gli sta attaccato. Si sente fino in periferia"},
	Arma.SILENZIATA: {nome = "Mitraglietta silenziata", vicino = false, danno = 2, coperto = 1, gittata = 5, mira = 75, classe = Armeria.Classe.MITRA, colpi = 6, rosa = 0, peso = 16, dice = "danno 2 entro 5 caselle, non la sente nessuno"}}

## Le stesse da vicino nel DeathMatch (BattagliaVetri): li davanti c'e un operatore, non un morto. IN PROVA (SOSPESI.md 41)
const IN_PARTITA := {
	Arma.PIEDE: {danno = 3, dura = 0, dice = "danno 3, non si rompe. Porte a chiave, barricate e vetri con un'azione sola"},
	Arma.MAZZA: {danno = 2, dura = 4, dice = "danno 2 e lo stordisce: un'azione in meno al suo turno. Regge 4 colpi"},
	Arma.ASCIA: {danno = 3, dura = 2, dice = "danno 3. Regge 2 colpi. Spacca i mobili di legno, e contro il legno non si rovina"}}

## Il ferro del mestiere: chi ce l'ha comincia con quello al posto del coltello (Luca, 26/12/2026). Chi non e in lista ha il coltello. Nell'Estrazione no: li si entra senza niente.
## Attrezzo nuovo: una voce in Arma, ARMI e IN_PARTITA, e qui chi lo porta. Non deve uscire dalle casse? peso = 0. IN PROVA (SOSPESI.md 53)
const DI_SERIE := {Unit.Role.HEAVY: Arma.ASCIA, Unit.Role.ASSAULT: Arma.ASCIA, Unit.Role.BREACHER: Arma.PIEDE, Unit.Role.SCOUT: Arma.PIEDE}
const FORZA := 1               # azioni per sfondare una porta a chiave o una barricata col piede di porco, invece di 2

const COLPI_IN_PIU := 2        # chi ha gia tutto e due le armi e ne trova un'altra: colpi per la sua

## Un pezzo per parte del corpo. Il morso che ci finisce sopra fa DIFESA danni in meno e non apre ferite. Dopo TIENE volte e da buttare.
const VESTI := ["Elmetto", "Guanti da lavoro", "Giacca di pelle", "Stivali"]
const VESTI_DICE := ["para i morsi alla testa", "para i morsi alle braccia, e i vetri", "para i morsi al busto", "para i morsi alle gambe, e chi corre non fa rumore"]
const TIENE := 3
const DIFESA := 1


## Le armi del roster di Nicholas (carte/armeria.gd) quando si trovano per terra: un numero da qui in su, stessi danni, gittata, mira e passo di la. Quanti colpi hanno dentro dipende da chi le prende: Munizioni.ZOMBIE.
const ROSTER := 100
const ROSA := 2                # i pallini che arrivano a chi sta attaccato al bersaglio, con quelle a pompa
static var _voci := {}


static func dal_roster(nome: String) -> int: return ROSTER + Armeria.ARMI.keys().find(nome)
static func nome_roster(q: int) -> String: return Armeria.ARMI.keys()[q - ROSTER] if q >= ROSTER else ""


## Tutto di un'arma trovata, da dovunque venga.
static func voce(q: int) -> Dictionary:
	if q < ROSTER: return ARMI[q]
	if not _voci.has(q):
		var a: Dictionary = Armeria.ARMI[nome_roster(q)]; var pompa: bool = a.classe == Armeria.Classe.POMPA; var d := "danno %d%s, %d caselle" % [a.danno, " (%d dietro un riparo)" % a.coperto if a.coperto != a.danno else "", a.gittata]
		if pompa: d += ", e %d a chi gli sta attaccato" % ROSA
		_voci[q] = {quale = q, nome = a.nome.capitalize(), vicino = false, danno = a.danno, coperto = a.coperto, gittata = a.gittata, mira = a.mira, classe = a.classe, rosa = ROSA if pompa else 0, muta = a.muta, dice = d + (". Non la sente nessuno" if a.muta else "")}
	return _voci[q]

static func quale_di(a: Dictionary) -> int: return a.get("quale", ARMI.find_key(a) if not a.is_empty() else -1)


## vicino: true o false per cercare solo tra quelle; altrimenti tutte.
static func pesca(dado: int, solo: Array) -> Arma:
	var tot := 0
	for a in solo: tot += ARMI[a].peso
	dado = dado % maxi(1, tot)
	for a in solo:
		dado -= ARMI[a].peso
		if dado < 0: return a
	return solo[0]


## Quello con cui comincia: {quale, dura}, o vuoto se ha il coltello.
static func di_serie(ruolo: int, zombie := false) -> Dictionary:
	if not DI_SERIE.has(ruolo): return {}
	var q: int = DI_SERIE[ruolo]; return {quale = q, dura = (ARMI if zombie else IN_PARTITA)[q].dura}


static func di(vicino: bool) -> Array: return ARMI.keys().filter(func(a: int) -> bool: return ARMI[a].vicino == vicino)
