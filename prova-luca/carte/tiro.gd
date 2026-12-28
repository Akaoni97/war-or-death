class_name Tiro
## TIRO VARIABILE (Luca, 25/12/2026): quante probabilita ha un colpo di prendere. I numeri sono tutti qui, in prova (voce 44 di SOSPESI.md).
##
## Si parte dalla mira dell'arma (75 quelle di serie, carte/armeria.gd) e si somma:
##   IL RIPARO di chi viene colpito, sul lato del tiro: piu e grosso, meno lo si prende.
##   L'APPOGGIO di chi spara: chi ha un riparo davanti a se ci si appoggia e mira meglio. Per questo lo stesso scontro non vale uguale per tutti e due.
##   LA DISTANZA: a due passi e quasi certo, alla distanza giusta non cambia niente, al limite della gittata e quasi testa o croce.
##   BUIO, FUMO e ALTEZZA.
## Con l'arma di serie, alla distanza giusta: allo scoperto 90, dietro una cassetta 70, un riparo medio 55, uno grosso 40. Appoggiati, 10 in piu.
##
## OGGETTO NUOVO SULLA MAPPA? Va scritto in COSE con la sua taglia, se no prova_tiro.gd si ferma e dice quale manca.
## Per scegliere: un soldato e alto 1,2. Fino a 0,75, o largo meno di mezza casella: PICCOLO. Fino a 1,1: MEDIO. Piu alto e largo: GRANDE.

enum Riparo { NIENTE, NASCONDE, PICCOLO, MEDIO, GRANDE }

const SCOPERTO := 15           # bersaglio senza niente davanti
const RIPARI := {Riparo.NIENTE: SCOPERTO, Riparo.NASCONDE: 0, Riparo.PICCOLO: -5, Riparo.MEDIO: -20, Riparo.GRANDE: -35}
const NOMI := {Riparo.NIENTE: "ALLO SCOPERTO", Riparo.NASCONDE: "SI NASCONDE", Riparo.PICCOLO: "RIPARO PICCOLO", Riparo.MEDIO: "RIPARO MEDIO", Riparo.GRANDE: "RIPARO GRANDE"}
const APPOGGIO := 10           # chi spara ha un riparo davanti a se, verso il bersaglio
## La distanza (Luca, 25/12/2026: "a 1 o 2 caselle praticamente al 90, 95 con le armi da avvicinamento; al massimo della portata 50 o 60").
const VICINO_QUADRO := 5       # a due passi: fino a 2 caselle, anche a L (distanza al quadrato)
const A_DUE_PASSI := 90        # allo scoperto, con qualunque arma
const A_DUE_PASSI_CORTA := 95  # con le armi da avvicinamento
const CORTE := [Armeria.Classe.PISTOLA, Armeria.Classe.MITRA, Armeria.Classe.POMPA]
const RIPARI_VICINO := {Riparo.NIENTE: SCOPERTO, Riparo.NASCONDE: 5, Riparo.PICCOLO: 5, Riparo.MEDIO: -5, Riparo.GRANDE: -10}   # da cosi vicino il riparo si aggira
const GIUSTA := 2.0 / 3.0      # fino a due terzi della gittata la distanza non conta, poi si cala fino in fondo
const FONDO_TOGLIE := 30       # al limite della gittata, ma sempre fra questi due, allo scoperto:
const FONDO_MINIMO := 50
const FONDO_MASSIMO := 65
const AL_VOLO_VICINO := 20     # guardia, reazione e torrette: a due passi
const AL_VOLO_LONTANO := -15   # e al limite
const BUIO := -15              # il bersaglio sta in una zona a luci spente
const FUMO := -15              # uno dei due sta nel fumo
const ALTO := 5                # chi spara sta almeno un piano sopra
const MINIMO := 5
const MASSIMO := 96            # sicuro non e mai

const P := Riparo.PICCOLO
const M := Riparo.MEDIO
const G := Riparo.GRANDE
## Quanto ripara ogni oggetto. I nomi sono quelli dei modelli (Board.cose).
## Cartone, stoffa e piante stanno in Materiali.MORBIDI: li i colpi passano, ma chi c'e dietro si vede peggio (NASCONDE).
const COSE := {
	p_cassa_armi_m = P, p_stufa_m = P, p_cucina_m = P, p_tavola_m = P, p_riflettore_m = P, p_taniche_m = P, p_pallet_m = P, p_sacchi_m = P, p_barile_m = P, p_bombole_m = P, p_gomme_m = P, p_tronco_m = P, p_ribaltata_m = P, p_letto_giu_m = P, p_sedie_m = P,
	p_macerie_m = P, p_tavolo_m = P, p_munizioni_m = P, p_frutta_m = P, p_mattoni_m = P, p_faro_m = P, p_lampione_m = P, p_monitor_m = P, p_moto_m = P, p_barella_m = P, p_divano_m = P, p_scatoloni_m = P, p_vaso_m = P,
	p_cassa_m = M, p_fieno_m = M, p_letto_legno_m = M, p_cassapanca_m = M, p_antenna_m = M, p_albero_spoglio_m = M, p_spaventapasseri_m = M, p_officina_m = M, p_frigo_m = M, p_militare_m = M, p_jersey_m = M, p_bancone_m = M, p_fotocopiatrice_m = M, p_scrivania_m = M, p_cubicolo_m = M, p_masso_m = M, p_carrelli_m = M, p_carretto_m = M,
	p_generatore_m = M, p_cannone_m = M, p_cisterna_m = M, p_frisia_m = M, p_accettazione_m = M, p_banconeA_m = M, p_banco_farmacia_m = M, p_fusca_m = M, p_letto_m = M, p_pilastro_m = M, p_albero_m = M, p_caldaia_m = M, p_deposito_m = M,
	p_serbatoio_m = G, p_corsiaA_m = G, p_corsiaB_m = G, p_corsiaC_m = G, p_frigo_rotto_m = G, p_lavatrice_m = G, p_bancarella_m = G, p_distributore_m = G, p_ups_m = G, p_armadio_m = G, p_armadietti_m = G, p_tenda_m = G, p_server_m = G,
	p_schedario_m = G, p_libreria_m = G, p_farmaci_m = G, p_operatorio_m = G, p_ambulanza_m = G, p_scale_m = G, p_banco_m = G, p_muletto_m = G, p_scaffale_m = G, p_scaffale_corto_m = G, p_furgone_m = G, p_pickup_m = G,
	p_containerA_m = G, p_containerB_m = G, p_containerC_m = G, p_motrice_m = G, p_rimorchio_m = G, p_ascensore_m = G,
	basso = P,   # pezzi piccoli che la mappa disegna da se (Presidio: pompe, falo, pannelli) e casse militari
	banca_sacco = P, banca_lampadario = P, banca_sportello = M, banca_colonna = G, banca_furgone = G,   # Banca: li disegna la mappa
	terra = G}   # le caselle chiuse dal terreno, senza modello (Trincee, Ospedale)
## Quello che non e un oggetto.
const MURO := G
const FERITOIA := G
const FINESTRA := M            # si vede dal petto in su
const BARRICATA := M           # assi
const CIGLIO := M              # il bordo di un tetto, visto da sotto
const TRINCEA := G             # chi sta sotto terra, visto da chi sta sopra
const CASSETTA := P            # senza nome: casse da aprire, torrette e tutto quello che si posa in partita


## Quanto e riparato chi sta in `bersaglio` da un colpo che parte da `da`. Sulla diagonale esatta conta il lato che copre meglio.
static func riparo(b: Board, bersaglio: Vector2i, da: Vector2i) -> Riparo:
	var meglio := Riparo.NIENTE
	for d in b.lati_del_tiro(bersaglio, da):
		if b.copre(bersaglio, d, da): meglio = maxi(meglio, _taglia(b, bersaglio, d)) as Riparo
		elif meglio == Riparo.NIENTE and b.is_crate(bersaglio + d) and not b.ripara(bersaglio + d) and absi(b.quota(bersaglio + d) - b.quota(bersaglio)) <= 1: meglio = Riparo.NASCONDE
	return meglio


## La taglia di quello che copre quel lato: prima quello che sta sul bordo, poi quello che sta sulla casella accanto.
static func _taglia(b: Board, c: Vector2i, d: Vector2i) -> Riparo:
	var k := b._edge(c, c + d); var n := c + d
	if b._walls.has(k):
		if b.corsie.has(k): return COSE.get(b.corsie[k].nome, G)
		if b is TavolaCarte and (b as TavolaCarte).barricate.has(k): return BARRICATA
		if b.finestre.has(k): return FINESTRA
		if b.feritoie.has(k): return FERITOIA
		if not b._salti.has(k): return MURO
		if not b.is_crate(n) or b.quota(n) < b.quota(c): return TRINCEA if b.quota(n) > b.quota(c) else CIGLIO
	if b.rompibili.has(n) and b.rompibili[n].has("mucchio"): return P   # quello che resta di uno scaffale caduto
	if b.barili.has(n): return P
	return COSE.get(b.cose.get(n, ""), CASSETTA)


## Dove cade il tiro nella gittata: -1 a due passi, 0 alla distanza giusta, da li a 1 man mano che si arriva in fondo. Dall'alto l'arma arriva piu lontano.
static func tratto(b: Board, da: Vector2i, a: Vector2i, gittata: int) -> float:
	var d := (a - da).length_squared()
	if d <= VICINO_QUADRO: return -1.0
	if b.dall_alto(da, a): gittata += Quota.GITTATA
	return clampf((sqrt(d) / gittata - GIUSTA) / (1.0 - GIUSTA), 0.0, 1.0)


## Quanto cambia la distanza. `base`: quanto prenderebbe quest'arma alla distanza giusta, allo scoperto.
## A due passi porta tutte le armi al 90, quelle corte al 95, e il riparo conta meta. In fondo porta tutte fra il 50 e il 65; dietro un riparo pesa meta, se no non si prenderebbe piu niente.
static func distanza(base: int, corta: bool, r: Riparo, t: float) -> int:
	if t < 0.0: return maxi(0, (A_DUE_PASSI_CORTA if corta else A_DUE_PASSI) - base) + RIPARI_VICINO[r] - RIPARI[r]
	if t <= 0.0: return 0
	return snappedi(roundi(mini(0, clampi(base - FONDO_TOGLIE, FONDO_MINIMO, FONDO_MASSIMO) - base) * t * (0.5 if r >= Riparo.PICCOLO else 1.0)), 5)


static func corta(arma: Dictionary) -> bool: return arma.get("classe", Armeria.Classe.ASSALTO) in CORTE


## Appoggio, altezza, luce e fumo.
static func contorno(b: Board, da: Vector2i, a: Vector2i) -> int:
	var n := 0
	if b.is_covered(da, a): n += APPOGGIO
	if b.dall_alto(da, a): n += ALTO
	if b is TavolaCarte:
		var t := b as TavolaCarte
		if t.al_buio(a): n += BUIO
		if t.fumo.has(a) or t.fumo.has(da): n += FUMO
	return n


## Il tiro mirato, nel proprio turno. `arma`: una voce di Armeria (servono mira e classe).
static func percento(b: Board, da: Vector2i, a: Vector2i, arma: Dictionary, gittata: int, senza_riparo := false) -> int:
	var r := Riparo.NIENTE if senza_riparo else riparo(b, a, da); var m: int = arma.mira
	return clampi(m + RIPARI[r] + distanza(m + SCOPERTO, corta(arma), r, tratto(b, da, a, gittata)) + contorno(b, da, a), MINIMO, MASSIMO)


## Il colpo fatto nel turno dell'altro, o da una macchina: chi corre allo scoperto non regala niente, e la distanza sposta di meno.
static func al_volo(b: Board, da: Vector2i, a: Vector2i, mira: int, gittata: int) -> int:
	var r := riparo(b, a, da); var t := tratto(b, da, a, gittata); var n: int = 0 if r == Riparo.NIENTE else RIPARI[r]
	return clampi(mira + n + (AL_VOLO_VICINO if t < 0.0 else snappedi(roundi(AL_VOLO_LONTANO * t), 5)) + contorno(b, da, a), MINIMO, MASSIMO)


## A una cosa che sta ferma li (barili, telecamere, torrette).
static func cosa(b: Board, u: Unit, a: Vector2i) -> int:
	var m: int = u.imbracciata().mira; return clampi(m + distanza(m, corta(u.imbracciata()), Riparo.NIENTE, tratto(b, u.cell, a, u.gittata())) + contorno(b, u.cell, a), MINIMO, MASSIMO)


## I motivi, dal piu importante, per scriverli accanto al bersaglio: [testo, quanto]. Sommati alla mira danno la percentuale.
static func motivi(b: Board, da: Vector2i, a: Vector2i, arma: Dictionary, gittata: int, senza_riparo := false) -> Array:
	var r := Riparo.NIENTE if senza_riparo else riparo(b, a, da); var out := [["LATO SCOPERTO" if senza_riparo and b.is_covered(a, da) else NOMI[r], RIPARI[r]]]
	var t := tratto(b, da, a, gittata); out.append(["A DUE PASSI" if t < 0.0 else ("AL LIMITE DELL'ARMA" if t >= 1.0 else "LONTANO"), distanza(int(arma.mira) + SCOPERTO, corta(arma), r, t)])
	if b.is_covered(da, a): out.append(["SEI APPOGGIATO", APPOGGIO])
	if b.dall_alto(da, a): out.append(["DALL'ALTO", ALTO])
	if b is TavolaCarte:
		if (b as TavolaCarte).al_buio(a): out.append(["AL BUIO", BUIO])
		if (b as TavolaCarte).fumo.has(a) or (b as TavolaCarte).fumo.has(da): out.append(["NEL FUMO", FUMO])
	return out.filter(func(m: Array) -> bool: return m[1] != 0 or m[0] == NOMI[Riparo.NASCONDE])
