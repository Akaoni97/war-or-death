class_name Eredita
## IL QUINTO PASSA A CHI PERDE UN UOMO (Luca, 26/12/2026). In due, il primo che perde davvero un operatore prende quello del computer.
## Succede una volta sola: poi ognuno va avanti con quelli che ha. Qui solo la scelta: la usa partita_coppia.gd, ed e uguale sui due computer.

## Perso davvero: non e in piedi, non si puo piu rianimare e non si e messo in salvo.
static func perso(b: Battle, id: int) -> bool:
	var u := b.get_unit(id) as UnitaCarte
	if u == null or u.is_alive() or u.a_terra > 0 or u.get("uscito") == true: return false   # Estrazione: chi e uscito e salvo
	return not (b is BattagliaZombie and id in (b as BattagliaZombie).salvi)


## Chi eredita e chi: {a, chi}. Vuoto se nessuno dei due ha perso qualcuno, o se il quinto non c'e piu.
## Se cadono insieme uno a testa, va a chi e rimasto con meno uomini; se sono pari, al primo giocatore.
static func passa(b: Battle, divisi: Array, computer: int) -> Dictionary:
	var quinto := divisi.find(computer)
	var u := b.get_unit(quinto) as UnitaCarte
	if u == null or not u.is_alive() and u.a_terra < 1: return {}   # caduto, o gia in salvo
	var rimasti := [0, 0]; var persi := [0, 0]
	for id in divisi.size():
		if id == quinto: continue
		if perso(b, id): persi[divisi[id]] += 1
		else: rimasti[divisi[id]] += 1
	if persi == [0, 0]: return {}
	var a := 0 if persi[1] == 0 or persi[0] > 0 and rimasti[0] <= rimasti[1] else 1
	return {a = a, chi = quinto}
