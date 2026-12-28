class_name CpuScorta
extends CpuTattica
## Il quinto operatore dell'ESTRAZIONE in due (Nicholas, 28/12/2026), guidato dal computer. Segue i due giocatori, non decide per loro. In ordine:
##   1. con le uscite aperte, se e su un'uscita se ne va, ma non lascia sacchi nel caveau se puo prenderne uno
##   2. si cura, si ripara, e spara a chi vede: non accetta tiri che fanno solo rumore
##   3. fruga quello che ha accanto, o a pochi passi. Mai il primo sacco: farebbe suonare l'allarme prima che siate pronti
##   4. uscite aperte: va all'uscita, o prima al sacco. Se no resta a pochi passi dal compagno piu vicino, senza tappare porte e corridoi, e sta di guardia
## Porte, caveau, breccia e chiave li decidono i giocatori: la chiave la prende solo se ci passa accanto.

const TIRO_MINIMO := 30        # su cento
const ROBA_PASSI := 4          # fin dove si sposta per frugare
const LONTANO_DA := 6          # e quanto si allontana dal compagno per farlo, o combattendo
const VICINO := 2              # a quanti passi dal compagno sta volentieri
const TAPPO := 1.6             # quanto gli pesa fermarsi in una strettoia


func _init() -> void: super(0, [Vector2i(12, 7)] as Array[Vector2i])


func choose(battle: Battle) -> Dictionary:
	var b := battle as BattagliaEstrazione
	if b.is_over or b.current_team != team: return {type = "end_turn"}
	for u: UnitaEstrazione in b.living(team): if u.ap > 0: return _pensa(b, u)
	return {type = "end_turn"}


func _pensa(b: BattagliaEstrazione, u: UnitaEstrazione) -> Dictionary:
	var nemici := b.visible_enemies(team); var sacco := _vuole_sacco(b, u)
	if b.puo_estrarre(u) and (sacco.is_empty() or u.hp <= 2): return {type = "estrai", unit = u.id}
	var kit := u.trova(Carte.Id.KIT)
	if kit >= 0 and u.max_hp - u.hp >= 2: return {type = "card", unit = u.id, card = kit, to = u.cell}
	if u.sangue > 0 and (nemici.is_empty() or u.hp <= 3): return {type = "bandage", unit = u.id}
	for x: UnitaCarte in b.accoltellabili(u): if u.has_shot or Coltello.danno(u, x) >= x.hp: return {type = "knife", unit = u.id, target = x.id}
	if not nemici.is_empty():
		for id: int in [Carte.Id.PIASTRA, Carte.Id.GIUBBOTTO]: if u.mano.has(id) and not b.bersagli(u, id).is_empty(): return {type = "card", unit = u.id, card = u.mano.find(id), to = u.cell}
		return _combatte(b, u, nemici)
	for c in b.borse_vicine(u): return {type = "borsa", unit = u.id, to = c}
	for c in b.casse_vicine(u): if _da_frugare(b, u, c): return {type = "search", unit = u.id, to = c}
	var mete := sacco
	if mete.is_empty() and b.aperte(): for e in Estrazione.USCITE: for c in e.celle: if not b._is_occupied(c): mete.append(c)
	if mete.is_empty(): mete = _roba(b, u)
	if not mete.is_empty():
		var via := _verso(b, u, mete)
		if not via.is_empty(): return via
	return _accanto(b, u)


# --- combattere: spara se il tiro e buono, se no cerca un posto migliore senza lasciare i compagni

func _combatte(b: BattagliaEstrazione, u: UnitaEstrazione, nemici: Array[Unit]) -> Dictionary:
	var voto := 0.05; var out := {}
	if not u.has_shot:
		for f in nemici:
			var p := _tiro(b, u, f)
			if not p.is_empty() and p.chance >= TIRO_MINIMO and _shot(p.damage, f, p.chance) + 0.4 > voto: voto = _shot(p.damage, f, p.chance) + 0.4; out = {type = "shoot", unit = u.id, target = f.id}
	var goals: Array[Vector2i] = []; for f in nemici: goals.append(f.cell)
	var passi := _passi(b, goals); var qui := _value(b, u, u.cell, nemici, passi, u.ap); var amici := _dagli_amici(b, u)
	for c: Vector2i in b.vie_calme(u):
		if c == u.cell or amici.get(c, 99) > LONTANO_DA and amici.get(u.cell, 99) <= LONTANO_DA: continue
		var v := _value(b, u, c, nemici, passi, u.ap - 1) - qui
		if v > voto: voto = v; out = {type = "move", unit = u.id, to = c}
	if out.is_empty() and b.puo_guardia(u) and not u.guardia: return {type = "guard", unit = u.id}
	return out


# --- roba e sacchi

func _da_frugare(b: BattagliaEstrazione, u: UnitaEstrazione, c: Vector2i) -> bool:
	return b.genere_di(c) != Estrazione.Genere.SACCO or c == b.storia.cella or (b as BattagliaBanca).sirena


## I posti accanto ai mobili pieni e utili a pochi passi, senza porte chiuse in mezzo.
func _roba(b: BattagliaEstrazione, u: UnitaEstrazione) -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var passi := Cpu.distances(b.board, [u.cell] as Array[Vector2i]); var amici := _dagli_amici(b, u)
	for c in b.casse:
		if not b.casse[c] or c == b.storia.cella or not _da_frugare(b, u, c) or b.perche_no(u, c) != "": continue
		for d in _attorno_a(b, c): if passi.get(d, 99) <= ROBA_PASSI and amici.get(d, 0) <= LONTANO_DA: out.append(d)
	return out


## Allarme gia suonato e sacchi ancora la: ne vuole uno anche lui. Vuoto = no.
func _vuole_sacco(b: BattagliaEstrazione, u: UnitaEstrazione) -> Array[Vector2i]:
	var out: Array[Vector2i] = []; var k := b as BattagliaBanca
	if k == null or not k.sirena or not k._ci_sta_sacco(u): return out
	for c in k.a_terra_sacchi: out.append(c)
	if not k.caveau_chiuso() or not k.breccia_chiusa(): for c in b.casse: if b.casse[c] and b.genere_di(c) == Estrazione.Genere.SACCO: out.append_array(_attorno_a(b, c))
	var passi := Cpu.distances(b.board, [u.cell] as Array[Vector2i]); return out.filter(func(c: Vector2i) -> bool: return passi.has(c))


func _attorno_a(b: BattagliaEstrazione, c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for d in Board.DIRS: if b.board.is_walkable(c + d) and not b.board.has_wall(c, c + d) and not b._is_occupied(c + d): out.append(c + d)
	return out


# --- muoversi

func _verso(b: BattagliaEstrazione, u: UnitaEstrazione, mete: Array[Vector2i]) -> Dictionary:
	var passi := Cpu.distances(b.board, mete); var dove := u.cell
	for c: Vector2i in b.reachable(u): if passi.get(c, 99) < passi.get(dove, 99) and not _fuoco(b, c): dove = c
	return {} if dove == u.cell else {type = "move", unit = u.id, to = dove}


## Passi dal compagno piu vicino. Vuoto se dentro non c'e piu nessun altro.
func _dagli_amici(b: BattagliaEstrazione, u: UnitaEstrazione) -> Dictionary:
	var dove: Array[Vector2i] = []
	for x in b.living(team): if x != u: dove.append(x.cell)
	return {} if dove.is_empty() else Cpu.distances(b.board, dove)


func _accanto(b: BattagliaEstrazione, u: UnitaEstrazione) -> Dictionary:
	var amici := _dagli_amici(b, u); var dove := u.cell
	if not amici.is_empty():
		var meglio := _posto(b, amici, u.cell) + 0.5   # per mezzo passo non si muove
		for c: Vector2i in b.reachable(u):
			if c == u.cell or _fuoco(b, c): continue
			var v := _posto(b, amici, c)
			if v > meglio: meglio = v; dove = c
	if dove != u.cell: return {type = "move", unit = u.id, to = dove}
	return {type = "guard", unit = u.id} if b.puo_guardia(u) and not u.guardia else {}


func _posto(b: BattagliaEstrazione, amici: Dictionary, c: Vector2i) -> float:
	return -absf(amici.get(c, 99) - VICINO) - (TAPPO if CpuCompagno._tappa(b.board, c) else 0.0)
