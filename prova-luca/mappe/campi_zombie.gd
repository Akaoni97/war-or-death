class_name CampiZombie
extends RefCounted
## Le mappe della SOPRAVVIVENZA ZOMBIE (Nicholas, 26/12/2026) e quella scelta, salvata a parte dalle mappe del DeathMatch.
## Una mappa nuova: una voce qui, dove si fruga in Zombie.DOVE e Bottino.FISSI, la foto in interfaccia/anteprime/.

const TUTTE := [
	{"id": "supermercato", "nome": "SUPERMERCATO", "misura": "la prima notte",
		"desc": "Corsie, vetrine e quattro stanze sul retro. Si sta vicini, e i morti entrano da tutti i lati.",
		"tattica": "CORSIE STRETTE  ·  VETRINE  ·  MORTI DA OGNI LATO"},
	{"id": "presidio", "nome": "PRESIDIO", "misura": "la casa sulla collina",
		"desc": "In cima si sta al sicuro ma c'è poco. Farmaci a destra, ferri e taniche a sinistra, in mezzo la strada. Si scappa dalla metropolitana.",
		"tattica": "TETTI E PASSERELLE  ·  TRE SALITE  ·  SI SCENDE PER FRUGARE"},
]


static func scelto() -> String:
	var cfg := ConfigFile.new(); cfg.load(Mappa.file); var id := str(cfg.get_value("partita", "campo_zombie", TUTTE[0].id)); return id if esiste(id) else TUTTE[0].id


static func imposta(id: String) -> void:
	if not esiste(id): return
	var cfg := ConfigFile.new(); cfg.load(Mappa.file); cfg.set_value("partita", "campo_zombie", id); cfg.save(Mappa.file)


static func esiste(id: String) -> bool: return TUTTE.any(func(m: Dictionary) -> bool: return m.id == id)
static func nome(id := scelto()) -> String: return {"presidio": "Presidio"}.get(id, "Supermercato di notte")
static func nuova(id := scelto()) -> Mappa: return MappaPresidio.new() if id == "presidio" else MappaSupermercatoZombie.new()
