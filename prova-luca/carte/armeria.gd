class_name Armeria
## Il roster delle armi (richiesta di Nicholas, 25/12/2026): prima della partita ogni operatore sceglie con cosa combatte.
## Nomi e forme sono nostri: animali dei boschi, nessun marchio, nessuna copia di un'arma vera. I modelli li fa strumenti/armi.py, i suoni strumenti/suoni_armi.py.
##
## Chi non sceglie tiene l'arma di serie del suo ruolo, che vale come prima del roster: precisione 75, danno 2, dietro un riparo 1.
## I numeri sono IN PROVA: li decidono Nicholas e Luca (SOSPESI.md).
## Arma nuova: una riga qui, il modello a_<nome>_m in operatori/armi/, i suoni in audio/armi/ e l'immagine in interfaccia/armi/.

enum Classe { PISTOLA, MITRA, ASSALTO, POMPA, PRECISIONE, MITRAGLIATRICE }
const CLASSI := {Classe.PISTOLA: "PISTOLE", Classe.MITRA: "MITRA", Classe.ASSALTO: "FUCILI D'ASSALTO", Classe.POMPA: "A POMPA", Classe.PRECISIONE: "DI PRECISIONE", Classe.MITRAGLIATRICE: "MITRAGLIATRICI"}
const CLASSE_DI := {Classe.PISTOLA: "Pistola", Classe.MITRA: "Mitra", Classe.ASSALTO: "Fucile d'assalto", Classe.POMPA: "Fucile a pompa", Classe.PRECISIONE: "Fucile di precisione", Classe.MITRAGLIATRICE: "Mitragliatrice"}
const DI_SERIE := {Unit.Role.ASSAULT: "mastino", Unit.Role.MEDIC: "furetto", Unit.Role.HEAVY: "orso", Unit.Role.SNIPER: "airone", Unit.Role.ENGINEER: "mulo", Unit.Role.SCOUT: "levriero", Unit.Role.HANDLER: "levriero", Unit.Role.GRENADIER: "mulo", Unit.Role.SHADOW: "levriero", Unit.Role.COMMANDER: "mulo", Unit.Role.BREACHER: "mulo", Unit.Role.DOG: "levriero", Unit.Role.FIELD_MEDIC: "levriero", Unit.Role.RESCUER: "furetto"}
const A := Unit.Role.ASSAULT
const M := Unit.Role.MEDIC
const P := Unit.Role.HEAVY
const C := Unit.Role.SNIPER
const G := Unit.Role.ENGINEER
const E := Unit.Role.SCOUT
const K := Unit.Role.HANDLER
const L := Unit.Role.GRENADIER
const O := Unit.Role.SHADOW
const D := Unit.Role.COMMANDER
const B := Unit.Role.BREACHER
const T := Unit.Role.FIELD_MEDIC
const S := Unit.Role.RESCUER   # come il Medico

## chi: i ruoli che la possono portare. gittata: caselle. passo: caselle in piu o in meno per ogni movimento. mira: per cento. danno, coperto: vita tolta allo scoperto e dietro un riparo.
## muta: non sveglia i nemici lontani. raffica: [colpi, secondi fra l'uno e l'altro], solo scena. grosso: vampa e rinculo. ferita: come colpisce chi la prende (Corpo.MODI, Sangue).
## nascosta: non si sceglie e non si sblocca, sta in un posto strano della mappa (Punti). Resta l'ultima della lista: il posto nella lista e il suo numero.
## gesto: come si ricarica (operatori/ricarica.gd). lento: quanto ci mette rispetto a quel gesto. suono: i file di audio/armi/.
const ARMI := {
	grillo = {nome = "GRILLO", classe = Classe.PISTOLA, chi = [A, M, P, C, G, E, K, L, O, D, B, T, S], gittata = 5, passo = 1, mira = 80, danno = 2, coperto = 1, muta = false,
		raffica = [2, 0.15], grosso = 0.75, ferita = "carabina", gesto = "pistola", suono = "grillo", dice = "Leggera e svelta: chi la porta fa più strada."},
	civetta = {nome = "CIVETTA", classe = Classe.PISTOLA, chi = [A, M, P, C, G, E, K, L, O, D, B, T, S], gittata = 5, passo = 1, mira = 70, danno = 2, coperto = 1, muta = true,
		raffica = [2, 0.18], grosso = 0.3, ferita = "carabina", gesto = "pistola", lento = 1.05, suono = "civetta", dice = "Silenziata: da lontano nessuno la sente."},
	tasso = {nome = "TASSO", classe = Classe.PISTOLA, chi = [A, M, P, C, G, E, K, L, O, D, B, T, S], gittata = 4, passo = 1, mira = 80, danno = 2, coperto = 2, muta = false,
		raffica = [2, 0.24], grosso = 1.1, ferita = "leggera", gesto = "pistola", lento = 1.1, suono = "tasso", dice = "Palla grossa e lenta: i ripari non la fermano."},
	cinghiale = {nome = "CINGHIALE", classe = Classe.PISTOLA, chi = [A, M, P, C, G, E, K, L, O, D, B, T, S], gittata = 5, passo = 0, mira = 60, danno = 3, coperto = 2, muta = false,
		raffica = [1, 0.12], grosso = 1.7, ferita = "precisa", gesto = "tamburo", suono = "cinghiale", dice = "Un colpo solo, che fa malissimo. Se va a segno."},
	raganella = {nome = "RAGANELLA", classe = Classe.PISTOLA, chi = [A, M, P, C, G, E, K, L, O, D, B, T, S], gittata = 4, passo = 1, mira = 90, danno = 2, coperto = 1, muta = false,
		raffica = [7, 0.058], grosso = 0.8, ferita = "leggera", gesto = "pistola", lento = 0.95, suono = "raganella", dice = "Vuota il caricatore in un fiato. Ma da vicino."},
	furetto = {nome = "FURETTO", classe = Classe.MITRA, chi = [M, S], gittata = 6, passo = 0, mira = 75, danno = 2, coperto = 1, muta = false,
		raffica = [2, 0.12], grosso = 1.0, ferita = "carabina", gesto = "medico", suono = "medico", dice = "La carabina del Medico: corta, sincera, fa tutto."},
	calabrone = {nome = "CALABRONE", classe = Classe.MITRA, chi = [A, M, E, K, O, D, B, T, S], gittata = 6, passo = 1, mira = 70, danno = 2, coperto = 1, muta = false,
		raffica = [5, 0.095], grosso = 0.9, ferita = "leggera", gesto = "caricatore", suono = "calabrone", dice = "Lamiera e molle: pesa poco e corre con te."},
	locusta = {nome = "LOCUSTA", classe = Classe.MITRA, chi = [A, G, K, O, B], gittata = 5, passo = 0, mira = 95, danno = 2, coperto = 1, muta = false,
		raffica = [8, 0.066], grosso = 1.0, ferita = "pesante", gesto = "caricatore", lento = 1.2, suono = "locusta", dice = "Un tamburo pieno: da vicino è difficile mancarli."},
	falena = {nome = "FALENA", classe = Classe.MITRA, chi = [M, E, K, O, D, T, S], gittata = 6, passo = 0, mira = 70, danno = 2, coperto = 1, muta = true,
		raffica = [4, 0.08], grosso = 0.3, ferita = "leggera", gesto = "caricatore", lento = 1.05, suono = "falena", dice = "La canna è tutta silenziatore: colpisce e nessuno sente."},
	mastino = {nome = "MASTINO", classe = Classe.ASSALTO, chi = [A], gittata = 6, passo = 0, mira = 75, danno = 2, coperto = 1, muta = false,
		raffica = [3, 0.09], grosso = 1.0, ferita = "leggera", gesto = "assalto", suono = "assalto", dice = "Il fucile dell'Assalto: non eccelle in niente e non tradisce mai."},
	levriero = {nome = "LEVRIERO", classe = Classe.ASSALTO, chi = [E, K, O, T], gittata = 6, passo = 0, mira = 75, danno = 2, coperto = 1, muta = false,
		raffica = [2, 0.11], grosso = 1.0, ferita = "carabina", gesto = "esploratore", suono = "esploratore", dice = "La carabina dell'Esploratore, magra come lui."},
	mulo = {nome = "MULO", classe = Classe.ASSALTO, chi = [G, L, D, B], gittata = 6, passo = 0, mira = 75, danno = 2, coperto = 1, muta = false,
		raffica = [3, 0.1], grosso = 1.0, ferita = "leggera", gesto = "genio", suono = "genio", dice = "Lamiera, legno e nastro adesivo: non si rompe mai."},
	volpe = {nome = "VOLPE", classe = Classe.ASSALTO, chi = [A, E, K, O, D, B], gittata = 5, passo = 0, mira = 85, danno = 2, coperto = 1, muta = false,
		raffica = [3, 0.078], grosso = 1.0, ferita = "leggera", gesto = "caricatore", lento = 1.1, suono = "volpe", dice = "Corto e furbo: il peso sta dietro, la mira sta ferma."},
	muflone = {nome = "MUFLONE", classe = Classe.ASSALTO, chi = [A], gittata = 8, passo = 0, mira = 65, danno = 2, coperto = 1, muta = false,
		raffica = [2, 0.20], grosso = 1.4, ferita = "pesante", gesto = "caricatore", lento = 1.15, suono = "muflone", dice = "Calibro grosso e canna lunga: arriva lontano, ma scalcia."},
	istrice = {nome = "ISTRICE", classe = Classe.POMPA, chi = [A, G, L, D, B], gittata = 4, passo = 0, mira = 85, danno = 3, coperto = 1, muta = false,
		raffica = [1, 0.12], grosso = 1.9, ferita = "rosa", gesto = "pompa", suono = "istrice", dice = "Da vicino li alza da terra. I ripari però la fermano."},
	talpa = {nome = "TALPA", classe = Classe.POMPA, chi = [G, L, B], gittata = 3, passo = 1, mira = 90, danno = 4, coperto = 2, muta = false,
		raffica = [2, 0.05], grosso = 2.1, ferita = "rosa", gesto = "doppietta", suono = "talpa", dice = "Due canne mozze insieme. Bisogna essergli addosso."},
	bufalo = {nome = "BUFALO", classe = Classe.POMPA, chi = [G, P, L, D, B], gittata = 5, passo = 0, mira = 75, danno = 3, coperto = 1, muta = false,
		raffica = [2, 0.26], grosso = 1.8, ferita = "rosa", gesto = "caricatore", lento = 1.25, suono = "bufalo", dice = "Un tamburo di cartucce: a mezza distanza spazza via tutto."},
	airone = {nome = "AIRONE", classe = Classe.PRECISIONE, chi = [C], gittata = 10, passo = 0, mira = 75, danno = 2, coperto = 1, muta = false,
		raffica = [1, 0.12], grosso = 1.7, ferita = "precisa", gesto = "cecchino", suono = "cecchino", dice = "Il fucile del Cecchino: un colpo, dieci caselle."},
	gheppio = {nome = "GHEPPIO", classe = Classe.PRECISIONE, chi = [C], gittata = 8, passo = 1, mira = 85, danno = 2, coperto = 1, muta = false,
		raffica = [2, 0.24], grosso = 1.3, ferita = "precisa", gesto = "caricatore", lento = 1.05, suono = "gheppio", dice = "Semiautomatico e leggero: meno lontano, ma più sicuro."},
	nibbio = {nome = "NIBBIO", classe = Classe.PRECISIONE, chi = [C], gittata = 10, passo = -1, mira = 55, danno = 2, coperto = 2, muta = false,
		raffica = [1, 0.12], grosso = 2.3, ferita = "precisa", gesto = "cecchino", lento = 1.35, suono = "nibbio", dice = "Calibro da blindati: passa i ripari. Ma pesa, e tenerlo fermo è un'impresa."},
	orso = {nome = "ORSO", classe = Classe.MITRAGLIATRICE, chi = [P], gittata = 7, passo = 0, mira = 75, danno = 2, coperto = 1, muta = false,
		raffica = [6, 0.08], grosso = 1.35, ferita = "pesante", gesto = "pesante", suono = "pesante", dice = "La mitragliatrice del Pesante, col nastro dallo zaino."},
	molosso = {nome = "MOLOSSO", classe = Classe.MITRAGLIATRICE, chi = [P], gittata = 6, passo = 1, mira = 75, danno = 2, coperto = 1, muta = false,
		raffica = [5, 0.095], grosso = 1.25, ferita = "pesante", gesto = "caricatore", lento = 1.25, suono = "molosso", dice = "Mitragliatrice a caricatore: il Pesante torna a muoversi."},
	gazza = {nome = "GAZZA", classe = Classe.PISTOLA, chi = [A, M, P, C, G, E, K, L, O, D, B, T, S], gittata = 5, passo = 1, mira = 85, danno = 3, coperto = 2, muta = false, nascosta = true,
		raffica = [1, 0.12], grosso = 1.5, ferita = "precisa", gesto = "pistola", lento = 1.1, suono = "gazza", dice = "Tutta d'oro, col rubino nel calcio. Qualcuno l'aveva imboscata bene."},
}


## La voce di quell'arma; con un nome che non c'e, quella di serie del ruolo.
static func arma(quale: String, ruolo := Unit.Role.ASSAULT) -> Dictionary: return ARMI[quale] if ARMI.has(quale) else ARMI[DI_SERIE[ruolo]]

## Il nome vero nel roster: vuoto o sconosciuto = quella di serie.
static func nome_di(quale: String, ruolo: int) -> String: return quale if ARMI.has(quale) else DI_SERIE[ruolo]

static func puo(ruolo: int, quale: String) -> bool: return ARMI.has(quale) and ruolo in ARMI[quale].chi

static func nascosta(quale: String) -> bool: return ARMI[quale].get("nascosta", false)

## Le armi che quel ruolo puo scegliere: prima la sua, poi le altre nell'ordine del roster.
static func di(ruolo: int) -> Array[String]:
	var out: Array[String] = [DI_SERIE[ruolo]]
	for n: String in ARMI: if n != out[0] and ruolo in ARMI[n].chi and not nascosta(n): out.append(n)
	return out

## Chi ha raccolto l'ARMA SPECIALE: il danno e sempre il suo, con qualunque arma (scelta di Luca, 26/12/2026: con la Talpa arrivava a 4). Mira e gittata sono le migliori fra quelle di serie del ruolo e quelle dell'arma scelta.
static var _speciali := {}
static func speciale(quale: String, ruolo: int) -> Dictionary:
	var k := "%s%d" % [quale, ruolo]
	if not _speciali.has(k):
		var a: Dictionary = arma(quale, ruolo).duplicate(); var b: Dictionary = ARMI[DI_SERIE[ruolo]]
		a.merge({nome = "ARMA SPECIALE", gittata = maxi(a.gittata, b.gittata), mira = maxi(a.mira, b.mira), danno = Carte.ARMA_DANNO, coperto = Carte.ARMA_DANNO_COPERTO, muta = false}, true); _speciali[k] = a
	return _speciali[k]

## Una a caso, fra quelle permesse: per le squadre del computer. La sua di serie esce piu spesso. senza: quelle che non puo usare ancora (Carriera.chiuse).
static func a_caso(ruolo: int, dado: int, senza := {}) -> String:
	var v := di(ruolo).filter(func(n: String) -> bool: return not senza.has(n)); v.append(DI_SERIE[ruolo]); v.append(DI_SERIE[ruolo]); return v[dado % v.size()]

## In cosa cambia rispetto a quella di serie di chi la porta: [scritta, a favore].
static func scarti(quale: String, ruolo: int) -> Array:
	var a: Dictionary = ARMI[quale]; var b: Dictionary = ARMI[DI_SERIE[ruolo]]; var out := []
	for q in [["Danno %+d", a.danno - b.danno], ["Ai ripari %+d", a.coperto - b.coperto], ["Mira %+d%%", a.mira - b.mira], ["Gittata %+d", a.gittata - b.gittata], ["Mobilità %+d", a.passo - b.passo]]:
		if q[1] != 0: out.append([q[0] % q[1], q[1] > 0])
	if a.muta: out.append(["Silenziata", true])
	return out
