class_name CpuSuperstite
extends Cpu
## Un giocatore finto per la SOPRAVVIVENZA: serve alle prove e a misurare i numeri di Zombie, nel gioco non si usa.
## Gioca alla buona: fascia, accoltella, spara solo a chi e vicino, fruga, e quando si apre l'uscita corre.

var spara_a := 4.0             # entro quante caselle apre il fuoco. 99 = spara a tutto quello che vede
var poteri := true             # usa il mana
var pigro := false             # resta dov'e e non cerca niente


func _init() -> void: super(0, [] as Array[Vector2i])


func choose(battle: Battle) -> Dictionary:
	var b := battle as BattagliaZombie
	if b.is_over or b.current_team != team: return {type = "end_turn"}
	var su := CpuSoccorso.si_rialza(b, team)
	if su.is_empty(): su = CpuSoccorso.si_inginocchia(b, team)
	if not su.is_empty(): return su
	var fermi := CpuSoccorso.fermi(b, team)
	for u: UnitaCarte in b.living(team):
		if u.ap < 1 or b.in_soccorso(u) or u in fermi: continue
		var a := _pensa(b, u)
		if a.get("type", "") == "move" and u.ap > 1 and b.afferrato(u): return {type = "wrest", unit = u.id}   # vuole andarsene: prima si libera, poi si muove a passo intero
		if not a.is_empty(): return CpuVerso.scegli(b, a)
	return {type = "end_turn"}


func _pensa(b: BattagliaZombie, u: UnitaCarte) -> Dictionary:
	var kit := u.trova(Carte.Id.KIT); var corre := not b.uscita.is_empty(); var scansa := _si_scansa(b as BattagliaRazze, u)
	if not scansa.is_empty(): return scansa
	for x in b.rianimabili(u): return {type = "revive", unit = u.id, target = x.id}
	for x: UnitaCarte in b.fasciabili(u): if b.febbre(x) or b.rimedi(u, x)[0] != "antidoto": return {type = "bandage", unit = u.id, target = x.id}   # l'antidoto solo a febbre salita
	if u.sangue > 0 and kit >= 0 and u.cell in b.bersagli(u, Carte.Id.KIT): return {type = "card", unit = u.id, card = kit, to = u.cell}
	for x: UnitaCarte in b.curabili(u): if x.sangue > 0: return {type = "dart", unit = u.id, target = x.id}
	for i in u.posizioni():
		var a := _carta(b, u, i)
		if not a.is_empty(): return a
	var p := _potere(b as BattagliaMana, u)
	if not p.is_empty(): return p
	var g := _gadget(b as BattagliaOndate, u)
	if not g.is_empty(): return g
	var lame := b.accoltellabili(u)
	lame.sort_custom(func(x: Unit, y: Unit) -> bool: return x.hp < y.hp)
	if not lame.is_empty() and (not corre or u.ap < 2): return {type = "knife", unit = u.id, target = lame[0].id}
	if b.puo_cambiare(u) and not b.seconda[u.id] and not b.visible_enemies(team).is_empty(): return {type = "swap", unit = u.id}
	var bersaglio: Unit = null; var vicino := INF
	for f in b.visible_enemies(team):
		var d := (Vector2(f.cell - u.cell)).length() - (3.0 if (f as UnitaZombie).tipo == Zombie.Tipo.URLATORE else 0.0)
		if d <= (spara_a if not b is BattagliaOndate else 9.0) and d < vicino and not b.tiro_noto(u, f).is_empty(): vicino = d; bersaglio = f
	if bersaglio != null: return {type = "shoot", unit = u.id, target = bersaglio.id}
	if corre: return _va(b, u, b.uscita)
	for x: UnitaCarte in b.medicabili(u): if x.max_hp - x.hp > 1: return {type = "medica", unit = u.id, target = x.id}
	if pigro: return {type = "guard", unit = u.id} if u.ap < 2 and b.puo_guardia(u) and not b.visible_enemies(team).is_empty() else {}
	for c in b.borse_vicine(u): return {type = "borsa", unit = u.id, to = c}
	for c in b.casse_vicine(u): return {type = "search", unit = u.id, to = c}
	for c in b.frugabili(u): if b.corpi.has(c): return {type = "finish" if _sospetto(b as BattagliaRazze, u, c) else "loot", unit = u.id, to = c}
	for x in b.living(team): if Soccorso.rianima(u) and ((x as UnitaCarte).sangue > 0): return _va(b, u, [x.cell] as Array[Vector2i])
	for x in b.a_terra(team): if Soccorso.rianima(u): return _va(b, u, [x.cell] as Array[Vector2i])
	if u.ap < 2:   # il secondo movimento fa rumore: solo se ha addosso qualcuno
		if b.puo_guardia(u) and b.carica(u) > 1 and not b.visible_enemies(team).is_empty(): return {type = "guard", unit = u.id}
		return {}
	var pieni: Array[Vector2i] = []
	for c in b.casse:
		if not b.casse[c]: continue
		if b.board.is_walkable(c): pieni.append(c)
		else: for d in Board.DIRS: if b.board.is_walkable(c + d) and not b.board.has_wall(c, c + d): pieni.append(c + d)
	var mezzo := Vector2.ZERO; var vivi := b.living(team)
	for x in vivi: mezzo += Vector2(x.cell) / vivi.size()
	var uniti := pieni.filter(func(c: Vector2i) -> bool: return Vector2(c).distance_to(mezzo) <= 7.0)   # restano insieme
	return _va(b, u, uniti if not uniti.is_empty() else pieni) if not pieni.is_empty() else {}


## Un carrellista ha preso la mira su di lui: si leva dalla corsia, col passo piu corto.
func _si_scansa(b: BattagliaRazze, u: UnitaCarte) -> Dictionary:
	if b == null: return {}
	var corsie := {}
	for z: UnitaZombie in b.visible_enemies(team): for c in b.corsia_di(z): corsie[c] = true
	if not corsie.has(u.cell): return {}
	var meglio := u.cell; var meno := 1 << 30
	for c: Vector2i in b.reachable(u): var d := (c - u.cell).length_squared(); if d < meno and not corsie.has(c): meno = d; meglio = c
	return {} if meglio == u.cell else {type = "move", unit = u.id, to = meglio}


## Chi guarda bene vede che respira. Lui se ne accorge una volta su due.
func _sospetto(b: BattagliaRazze, u: UnitaCarte, c: Vector2i) -> bool: return b != null and b.zombie(b.corpi[c][-1]).finge and b.corpi[c][-1] % 2 == 0 and c in b.finibili(u)


## Torretta e sveglia quando ne vede almeno tre, l'adrenalina quando ha gia finito le azioni buone.
func _gadget(b: BattagliaOndate, u: UnitaCarte) -> Dictionary:
	if b == null or b.gadget[u.id].is_empty(): return {}
	var visti := b.visible_enemies(team)
	if visti.size() < 3: return {}
	for q: int in b.gadget[u.id]:
		var dove := b.usabili(u, q)
		if dove.is_empty() or (q == Ondate.Gadget.ADRENALINA and u.has_shot): continue
		var c := dove[0]; var x := visti[0].cell
		for d in dove: if ((d - x).length_squared() < (c - x).length_squared()) == (q == Ondate.Gadget.TORRETTA): c = d   # la torretta verso di loro, la sveglia lontano
		return {type = "gadget", unit = u.id, quale = q, to = c}
	return {}


## Il potere quando rende: aree e file da due morti in su, la cura quando manca vita a piu d'uno, gli altri con tre morti in vista.
func _potere(b: BattagliaMana, u: UnitaCarte) -> Dictionary:
	if b == null or not poteri: return {}
	var visti := b.visible_enemies(team); var q := Mana.di(u.role); var meglio := {}; var quanti := 0
	for c in b.bersagli_potere(u):
		var n := 0
		match q:
			Mana.Potere.GRANATA, Mana.Potere.LANCIA:
				var zona := b.area_granata(c); for x in visti: n += int(x.cell in zona)
				for x in b.living(team): n -= 3 * int(x.cell in zona)
				n -= 1
			Mana.Potere.TRAPASSO: var fila := b.linea(u.cell, c); for x in visti: n += int(x.cell in fila)
			Mana.Potere.SPALLATA: n = b.davanti(u, c).size() - 1
			Mana.Potere.CURA: for x: UnitaCarte in b.curati(u): n += mini(Mana.CURA_VITA, x.max_hp - x.hp)
			Mana.Potere.TORRETTA, Mana.Potere.CANE: n = 1 if visti.size() > 2 else 0
			Mana.Potere.RICHIAMO: n = roundi((c - visti[0].cell).length()) if visti.size() > 2 else 0
			Mana.Potere.SPARISCI: n = int(b.living(1).any(func(z: Unit) -> bool: return b._accanto(z.cell, u.cell)) and u.hp < 4)
			Mana.Potere.ORDINE: for x in b.living(team): if x.cell == c and x.has_shot and visti.size() > 1: n = 1
		if n > quanti: quanti = n; meglio = {type = "potere", unit = u.id, to = c}
	if q == Mana.Potere.CURA and quanti < 4 or q == Mana.Potere.TRAPASSO and quanti < 2: return {}
	return meglio


## Le carte facili: si protegge appena puo, e butta granate e molotov sui mucchi.
func _carta(b: BattagliaZombie, u: UnitaCarte, i: int) -> Dictionary:
	var id := u.carta(i)
	if id in [Carte.Id.PIASTRA, Carte.Id.GIUBBOTTO] and u.cell in b.bersagli(u, id): return {type = "card", unit = u.id, card = i, to = u.cell}
	if id == Carte.Id.MIRA or id >= Carte.Id.MIRA_FINE:
		var visti := b.visible_enemies(team); var tiri := visti.map(func(f: Unit) -> Dictionary: return b.tiro_noto(u, f)).filter(func(p: Dictionary) -> bool: return not p.is_empty())
		var dove := Potenziamenti.dove(b, u, id, tiri, visti); return {type = "card", unit = u.id, card = i, to = dove} if dove.x >= 0 else {}
	if id not in [Carte.Id.GRANATA, Carte.Id.MOLOTOV]: return {}
	var meglio := {}; var quanti := 2
	for c in b.bersagli(u, id):
		var zona := b.area_granata(c); var n := 0
		for x in b.visible_enemies(team): n += int(x.cell in zona)
		for x in b.living(team): n -= 3 * int(x.cell in zona)
		if n >= quanti: quanti = n + 1; meglio = {type = "card", unit = u.id, card = i, to = c}
	return meglio


func _va(b: BattagliaZombie, u: UnitaCarte, mete: Array[Vector2i]) -> Dictionary:
	var tz := b._tz(); var rotta: bool = b.ferite[u.id].get(Ferite.Parte.GAMBE, {}).get("tipo", -1) == Ferite.Tipo.FRATTURA
	var passi := distances(b.board, mete) if tz == null or rotta else tz.passi_dei_morti(mete)
	if tz != null and not rotta:
		var a := CpuZombie.finestra(b, u, passi)
		if a.get("type") == "climb" and a.to in b.ripulibili(u) and not b.vesti[u.id].has(Ferite.Parte.BRACCIA) and not b.living(1).any(func(z: Unit) -> bool: return b._accanto(z.cell, u.cell)): a.type = "clear"   # i vetri si tolgono, se c'e il tempo
		if not a.is_empty(): return a
	var meglio := u.cell; var meno: int = passi.get(u.cell, 999)
	for c: Vector2i in (b.reachable(u) if not b.uscita.is_empty() else b.vie_calme(u)): if passi.get(c, 999) < meno: meno = passi[c]; meglio = c
	return {} if meglio == u.cell else {type = "move", unit = u.id, to = meglio}
