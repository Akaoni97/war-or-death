class_name Legno
## L'ASCIA CONTRO I MOBILI (idea di Luca, 26/12/2026): chi ha l'ascia fa a pezzi quello che e di legno, e da li si passa. Il riparo non c'e piu per nessuno.
## Regole: battaglia_varchi.gd. Scelti da Luca: 1 azione, fa rumore, e contro il legno l'ascia non si consuma.
## Un mobile nuovo di legno: il suo modello in COSE.

const COSTO := 1
const ALLARME := 1             # quanto riempie la barra dell'allarme
const SENTE := 6               # caselle: da quanto lontano la sentono i morti
const COSE := ["p_cassa_m", "p_pallet_m", "p_scrivania_m", "p_frutta_m", "p_cubicolo_m", "p_ribaltata_m", "p_bancone_m", "p_banconeA_m", "p_tavolo_m", "p_libreria_m", "p_bancarella_m", "p_munizioni_m",
	"p_carretto_m", "p_tavola_m", "p_officina_m", "p_letto_legno_m", "p_cassapanca_m", "p_banco_farmacia_m", "p_accettazione_m"]


static func di_legno(nome: String) -> bool: return nome in COSE
