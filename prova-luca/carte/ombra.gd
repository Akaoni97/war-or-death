class_name Ombra
## L'Ombra: sparisce alla vista e ha le lame lunghe. I numeri sono tutti qui, in prova (SOSPESI.md).
## Sparito, il nemico non lo vede fino all'inizio del suo prossimo turno. Lo tradiscono: un attacco, una ferita, un nemico accanto, il drone.

const COSTO := 1               # azioni
const LAMA := 1                # danno in piu col coltello
const ATTACCHI := ["shot", "knife", "suppress", "barrel", "camera_shot"]            # eventi che dicono dov'e
const CARTE := [Carte.Id.GRANATA, Carte.Id.MOLOTOV]                                 # e carte


static func si_tradisce(e: Dictionary, id: int) -> bool: return e.get("unit", Battle.NONE) == id and (e.type in ATTACCHI or e.type == "card" and e.id in CARTE)
