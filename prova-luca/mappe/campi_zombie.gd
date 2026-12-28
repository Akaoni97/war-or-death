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


## I pacchetti di tre mappe (Campagna.BLOCCHI) sono la modalita: da soli o in due sullo stesso PC si sceglie quale (Luca, 28/12/2026).
## Online il viaggio non c'e ancora: li si gioca una notte sola, su una mappa di TUTTE. RIPRENDI c'e solo se ne e rimasto uno a meta.
static func pacchetti() -> Array:
	var out := []; for b in Campagna.BLOCCHI: out.append({"id": b.id, "nome": b.nome, "misura": b.misura, "desc": b.desc, "tattica": b.tattica})
	return out


static func elenco() -> Array:
	var out := TUTTE.duplicate(); out.append_array(pacchetti()); var v := Campagna.lasciato()
	if not v.is_empty(): var r: Dictionary = pacchetti()[0].duplicate(); r.id = "ripresa"; r.nome = "RIPRENDI"; r.misura = "%s, mappa %d di %d" % [Campagna.blocco(v.blocco).nome.to_lower(), v.tappa + (2 if v.has("al_mercato") else 1), Campagna.blocco(v.blocco).tappe.size()]; r.desc = Lingua.t("Riprendete da dove eravate rimasti: %s, con la vostra roba e i vostri soldi.") % Lingua.t("il mercato" if v.has("al_mercato") else Campagna.tappa(v).nome.to_lower()); out.append(r)
	return out


static func salvato() -> String: var cfg := ConfigFile.new(); cfg.load(Mappa.file); return str(cfg.get_value("partita", "campo_zombie", TUTTE[0].id))
static func in_campagna() -> bool: return salvato() == "ripresa" or Campagna.esiste(salvato())
## Quello che la schermata mostra per primo: l'ultimo pacchetto scelto, se c'e ancora.
static func pacchetto() -> String: var id := salvato(); return id if elenco().any(func(p: Dictionary) -> bool: return p.id == id and not esiste(id)) else str(Campagna.BLOCCHI[0].id)
static func scelto() -> String: var id := salvato(); return id if esiste(id) else TUTTE[0].id


static func imposta(id: String) -> void:
	if not esiste(id) and not Campagna.esiste(id) and id != "ripresa": return
	var cfg := ConfigFile.new(); cfg.load(Mappa.file); cfg.set_value("partita", "campo_zombie", id); cfg.save(Mappa.file)


static func esiste(id: String) -> bool: return TUTTE.any(func(m: Dictionary) -> bool: return m.id == id)
static func nome(id := scelto()) -> String: return Campagna.blocco(id).nome.capitalize() if Campagna.esiste(id) else ("Presidio" if id == "presidio" else "Supermercato di notte")
static func nuova(id := scelto()) -> Mappa:
	if Campagna.esiste(id): return Campagna.mappa({blocco = id, tappa = 0})
	if id == "ripresa" and not Campagna.lasciato().is_empty(): return Campagna.mappa(Campagna.lasciato())
	return MappaPresidio.new() if id == "presidio" else MappaSupermercatoZombie.new()
