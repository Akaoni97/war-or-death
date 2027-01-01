class_name Eredita
## IL QUINTO PASSA A CHI PERDE UN UOMO (Luca, 26/12/2026). In due, il primo che perde davvero un operatore prende quello del computer.
## Succede una volta sola: poi ognuno va avanti con quelli che ha. Qui solo la scelta: la usa partita_coppia.gd, ed e uguale sui due computer.

## Perso davvero: non e in piedi, non si puo piu rianimare e non si e messo in salvo.
static func perso(b: Battle, id: int) -> bool:
	var u := b.get_unit(id) as UnitaCarte
	if u == null or u.is_alive() or u.a_terra > 0 or u.get("uscito") == true: return false   # Estrazione: chi e uscito e salvo
	return not (b is BattagliaZombie and id in (b as BattagliaZombie).salvi)


## Chi eredita e chi: {a, chi, posto}. Vuoto se nessuno ha perso qualcuno, o se il quinto non c'e (in tre, o quando e caduto).
## Se cadono insieme uno a testa, va a chi e rimasto con meno uomini; se sono pari, al primo giocatore. team: di quale squadra e quella divisione.
static func passa(b: Battle, divisi: Array, computer: int, team := 0) -> Dictionary:
	var quinto := divisi.find(computer)
	if quinto < 0: return {}
	var u := b.get_unit(Battle.numero(team, quinto)) as UnitaCarte
	if u == null or not u.is_alive() and u.a_terra < 1: return {}   # caduto, o gia in salvo
	var rimasti := {}; var persi := {}; var a := -1
	for i in divisi.size():
		if divisi[i] == computer: continue
		var conto := persi if perso(b, Battle.numero(team, i)) else rimasti; conto[divisi[i]] = conto.get(divisi[i], 0) + 1
	var chi := persi.keys(); chi.sort()
	for g: int in chi: if a < 0 or rimasti.get(g, 0) < rimasti.get(a, 0): a = g
	return {} if a < 0 else {a = a, chi = u.id, posto = quinto}
