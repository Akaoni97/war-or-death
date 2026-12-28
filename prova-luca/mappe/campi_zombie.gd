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


## La campagna (carte/campagna.gd): si sceglie nella stessa schermata. Per ora non online. RIPRENDI c'e solo se ne e rimasta una a meta.
const CAMPAGNA := {"id": "campagna", "prova": true, "nome": "CAMPAGNA", "misura": "tre mappe, quindici ondate",
	"desc": "Dalla casa alla strada, fino al supermercato. Tra una mappa e l'altra c'è il mercato: potenziamenti, carte, colpi. Quello che trovate resta con voi fino all'ultimo boss.",
	"tattica": "TRE MAPPE  ·  MERCATO  ·  SI TIENE TUTTO"}


static func elenco() -> Array:
	var out := TUTTE.duplicate(); out.append(CAMPAGNA); var v := Campagna.lasciato()
	if not v.is_empty(): var r := CAMPAGNA.duplicate(); r.id = "ripresa"; r.nome = "RIPRENDI"; r.misura = "la campagna, mappa %d di 3" % (v.tappa + (2 if v.has("al_mercato") else 1)); r.desc = Lingua.t("Riprendete da dove eravate rimasti: %s, con %d soldi e la vostra roba.") % [Lingua.t("il mercato" if v.has("al_mercato") else Campagna.tappa(v).nome.to_lower()), int(v.soldi)]; out.append(r)
	return out


static func salvato() -> String: var cfg := ConfigFile.new(); cfg.load(Mappa.file); return str(cfg.get_value("partita", "campo_zombie", TUTTE[0].id))
static func in_campagna() -> bool: return salvato() in ["campagna", "ripresa"]
static func scelto() -> String: var id := salvato(); return id if esiste(id) else TUTTE[0].id


static func imposta(id: String) -> void:
	if not esiste(id) and id not in ["campagna", "ripresa"]: return
	var cfg := ConfigFile.new(); cfg.load(Mappa.file); cfg.set_value("partita", "campo_zombie", id); cfg.save(Mappa.file)


static func esiste(id: String) -> bool: return TUTTE.any(func(m: Dictionary) -> bool: return m.id == id)
static func nome(id := scelto()) -> String: return {"presidio": "Presidio", "campagna": "Campagna", "ripresa": "Campagna"}.get(id, "Supermercato di notte")
static func nuova(id := scelto()) -> Mappa:
	if id == "campagna": return MappaCasa.new()
	if id == "ripresa" and not Campagna.lasciato().is_empty(): return Campagna.mappa(Campagna.lasciato())
	return MappaPresidio.new() if id == "presidio" else MappaSupermercatoZombie.new()
