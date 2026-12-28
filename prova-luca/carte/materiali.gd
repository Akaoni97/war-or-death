class_name Materiali
## Di cosa sono fatte le cose sulla mappa, per le regole (docs/proposta-fisica.md). I nomi sono quelli dei modelli, vedi Board.cose.
## Tutto il resto, legno, cemento, sacchi, terra, ripara e ferma i colpi come sempre.

const MORBIDI := ["p_scatoloni_m", "p_divano_m", "p_vaso_m"]   # cartone, stoffa, piante: non riparano
const LAMIERA := ["p_containerA_m", "p_containerB_m", "p_containerC_m", "p_furgone_m", "p_pickup_m", "p_motrice_m", "p_rimorchio_m", "p_muletto_m", "p_cisterna_m", "p_generatore_m",
	"p_server_m", "p_frigo_m", "p_frigo_rotto_m", "p_lavatrice_m", "p_fusca_m", "p_moto_m", "p_ambulanza_m"]   # i colpi ci rimbalzano


static func morbido(nome: String) -> bool: return nome in MORBIDI
static func lamiera(nome: String) -> bool: return nome in LAMIERA
