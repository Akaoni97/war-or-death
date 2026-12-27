class_name CpuTattica
extends CpuCarte
## La CPU con trappole, guardia, barili, barricate, fuoco, zaini e arma speciale. Sa solo quello che sa la sua squadra.

const LONTANO := 99
const CERCA_ENTRO := 8         # entro quante caselle da una traccia vale la pena guardarsi attorno
const AGGIRA := 0.5            # in quante partite ci prova; in circa 3 su 10 ci arriva prima di incontrare qualcuno

## Tappe della strada larga, date dalla mappa. Vuoto = la squadra va sempre tutta insieme.
var giro: Array[Vector2i] = []
var _tappa := {}               # chi aggira -> a che tappa e
var _deciso := false


func choose(battle: Battle) -> Dictionary:
	if battle.is_over or battle.current_team != team: return super(battle)
	var b := battle as BattagliaTattica
	for id: int in b.avvistati[team]: _last_seen[id] = b.avvistati[team][id]
	b.avvistati[team].clear()
	for c: Vector2i in b.rumori[team]: _last_seen[b.rumori[team][c]] = c
	var su := CpuSoccorso.si_rialza(b, team)
	if su.is_empty(): su = CpuSoccorso.si_inginocchia(b, team)
	if not su.is_empty(): return su
	var lama := _coltello(b)
	if not lama.is_empty(): return lama
	var fermi := {}
	for u in CpuSoccorso.fermi(b, team): fermi[u] = u.ap; u.ap = 0
	var a := super(battle); var meglio := {}
	for u: Unit in fermi: u.ap = fermi[u]
	match a.type:
		"shoot": meglio = _invece_di_sparare(b, a)
		"end_turn": meglio = _prima_di_finire(b)
	return CpuVerso.scegli(b, a if meglio.is_empty() else meglio)


func _idee() -> Array: return [_cambia, _medico, _medica, _benda, _genio, _crollo, _barile, _vetri, _carta, _carta_tattica, _riaccendi, _attorno, _arma, _zaino, _aggira, _casse]


func _cambia(b: BattagliaTattica) -> Dictionary: return CpuArmi.idea(self, b)
func _vetri(b: BattagliaTattica) -> Dictionary: return CpuVetri.idea(self, b)


## In certe partite la squadra non passa dal centro ma dalla strada larga. Tutta insieme: provato a mandarne uno, due o tre, divisa perde 6 volte su 10.
## Chi ha un tiro o un nemico vicino smette e combatte come sempre.
func _aggira(b: BattagliaTattica) -> Dictionary:
	if giro.is_empty(): return {}
	if not _deciso:
		_deciso = true
		if randf() < AGGIRA: for u in b.living(team): _tappa[u.id] = 0
	for id: int in _tappa.keys():
		var u := b.get_unit(id)
		if not u.is_alive() or _ha_tiro(b, u) or b.visible_enemies(team).any(func(f: Unit) -> bool: return (f.cell - u.cell).length_squared() <= 36): _tappa.erase(id); continue
		if (u.cell - giro[_tappa[id]]).length_squared() <= 1: _tappa[id] += 1
		if _tappa[id] >= giro.size(): _tappa.erase(id); continue
		if u.ap < 1: continue
		var passi := Cpu.distances(b.board, [giro[_tappa[id]]] as Array[Vector2i]); var dove := u.cell
		for c: Vector2i in b.vie_calme(u): if passi.get(c, LONTANO) < passi.get(dove, LONTANO) and not _fuoco(b, c): dove = c
		if dove != u.cell: return {type = "move", unit = id, to = dove}
	return {}


## Le barricate si possono sfondare: contano come passi in piu, non come muri.
func _passi(battle: Battle, goals: Array[Vector2i]) -> Dictionary:
	var out := super(battle, goals); var tav := battle.board as TavolaCarte
	if tav.barricate.is_empty(): return out
	var aperta := TavolaCarte.da(tav)
	for k in tav.barricate: aperta._walls.erase(k)
	var senza := Cpu.distances(aperta, goals)
	for c: Vector2i in senza: out[c] = mini(out.get(c, LONTANO), senza[c] + 6)
	return out


func _value(b: Battle, u: Unit, c: Vector2i, foes: Array[Unit], walk: Dictionary, ap_left: int) -> float:
	var v := super(b, u, c, foes, walk, ap_left)
	if CpuFisica.in_bilico(b, c, foes): v -= 1.5
	v -= CpuFisica.scomodo(b, c, foes)
	if _fuoco(b as BattagliaTattica, c): v -= 2.0 if (u as UnitaCarte).hp > 1 else 6.0
	if (b as BattagliaTattica).sotto_filo(team, c): v -= 2.0   # se lo strappano, salta anche lui
	return v


## Il fuoco lo conosce solo se qualcuno dei suoi lo vede. L'acqua sotto tensione la vedono tutti.
func _fuoco(b: BattagliaTattica, c: Vector2i) -> bool: var t := b.board as TavolaCarte; return t.corrente.has(c) or (t.fuoco.has(c) and b._vede(team, c))


func _vicino(b: BattagliaTattica, c: Vector2i) -> int:
	var d := LONTANO
	for f in b.visible_enemies(team): d = mini(d, maxi(absi(f.cell.x - c.x), absi(f.cell.y - c.y)))
	for x: Vector2i in _last_seen.values(): d = mini(d, maxi(absi(x.x - c.x), absi(x.y - c.y)))
	return d


func _ha_tiro(b: BattagliaTattica, u: Unit) -> bool: return b.visible_enemies(team).any(func(f: Unit) -> bool: return not _tiro(b, u, f).is_empty())


# --- idee

## Nessuno in vista ma ce n'e uno nei paraggi, visto o sentito: chi gli e piu vicino si guarda attorno.
func _attorno(b: BattagliaTattica) -> Dictionary:
	if not b.visible_enemies(team).is_empty(): return {}
	var chi: UnitaCarte = null; var meno := CERCA_ENTRO + 1
	for u: UnitaCarte in b.living(team):
		if u.attorno: return {}   # uno per volta basta
		if b.puo_guardarsi(u) and _vicino(b, u.cell) < meno: meno = _vicino(b, u.cell); chi = u
	return {} if chi == null else {type = "look", unit = chi.id}


## Accanto a un compagno messo male: chi perde sangue o e quasi a terra viene prima di sparare, gli altri quando non c'e un tiro.
func _medica(b: BattagliaTattica) -> Dictionary:
	for u: UnitaCarte in b.living(team):
		var chi: UnitaCarte = null
		for x: UnitaCarte in b.medicabili(u):
			if not (x.sangue > 0 or x.hp <= 2 or not _ha_tiro(b, u)): continue
			if chi == null or x.hp - x.sangue < chi.hp - chi.sangue: chi = x
		if chi != null: return {type = "medica", unit = u.id, target = chi.id}
	return {}


func _benda(b: BattagliaTattica) -> Dictionary:
	for u: UnitaCarte in b.living(team):
		if u.ap > 0 and u.sangue > 0 and (u.hp <= u.sangue or (u.sangue >= 2 and not _ha_tiro(b, u))): return {type = "bandage", unit = u.id}
	return {}


func _genio(b: BattagliaTattica) -> Dictionary:
	for u: UnitaCarte in b.living(team): if u.role == Unit.Role.ENGINEER: for c in b.disinnescabili(u): return {type = "disarm", unit = u.id, to = c}
	return {}


## Quanto vale colpire quelle caselle: nemici in vista meno amici.
## centro: da dove spinge, se e uno scoppio.
func _punti(b: BattagliaTattica, zona: Array[Vector2i], danno: int, centro := BattagliaTattica.NESSUNA) -> int:
	var p := CpuFisica.spinta(b, team, centro, danno) if centro != BattagliaTattica.NESSUNA else 0
	for f: UnitaCarte in b.visible_enemies(team): if f.cell in zona: p += 5 if f.hp + f.scudo <= danno else 2
	for x in b.living(team): if x.cell in zona: p -= 4
	return p


func _crollo(b: BattagliaTattica) -> Dictionary: return CpuFisica.fai_cadere(b, team, _tiro)


func _barile(b: BattagliaTattica) -> Dictionary:
	if b.visible_enemies(team).is_empty(): return {}
	for u: UnitaCarte in b.living(team):
		for c: Vector2i in b.board.barili: if not b.tiro_barile(u, c).is_empty() and _punti(b, b.area_granata(c), Carte.BARILE_DANNO, c) >= (4 if _ha_tiro(b, u) else 2): return {type = "barrel", unit = u.id, to = c}
	return CpuFisica.benzina(b, team, _punti, _ha_tiro)


func _carta_tattica(b: BattagliaTattica) -> Dictionary:
	for u: UnitaCarte in b.living(team):
		for pos in u.mano.size():
			var id: int = u.mano[pos]; var dove := Vector2i(-1, -1)
			if id not in [Carte.Id.CLAYMORE, Carte.Id.FILO, Carte.Id.MOLOTOV, Carte.Id.BARRICATA]: continue
			var ok := b.bersagli(u, id)
			if ok.is_empty(): continue
			match id:
				Carte.Id.MOLOTOV:
					var migliore := 1
					for c in ok:
						var p := _punti(b, b.caselle_fuoco(c), Carte.MOLOTOV_DANNO)
						if p > migliore: migliore = p; dove = c
				Carte.Id.CLAYMORE, Carte.Id.FILO:
					# finito di sparare, sul lato da cui arriva il nemico
					if _ha_tiro(b, u) or _vicino(b, u.cell) > 9 or (id == Carte.Id.FILO and u.ap < 2): continue   # il filo esplode: gli serve un'azione per togliersi
					var meno := _vicino(b, u.cell)
					for c in ok: if _vicino(b, c) < meno: meno = _vicino(b, c); dove = c
				Carte.Id.BARRICATA:
					if u.hp > 3 or _ha_tiro(b, u) or b.visible_enemies(team).is_empty(): continue
					for c in ok: if _vicino(b, c) < _vicino(b, u.cell): dove = c
			if dove in ok: return {type = "card", unit = u.id, card = pos, to = dove}
	return {}


## Il piu vicino va a prendere l'arma speciale.
func _arma(b: BattagliaTattica) -> Dictionary:
	if b.arma_cella == BattagliaTattica.NESSUNA: return {}
	var meta: Array[Vector2i] = [b.arma_cella]; var passi := Cpu.distances(b.board, meta); var chi: UnitaCarte = null
	for u: UnitaCarte in b.living(team): if passi.get(u.cell, LONTANO) <= 14 and (chi == null or passi[u.cell] < passi[chi.cell]): chi = u
	if chi == null or chi.ap < 1 or (_ha_tiro(b, chi) and passi[chi.cell] > chi.passo()): return {}
	var dove := chi.cell
	for v: Vector2i in b.vie_calme(chi): if not _fuoco(b, v) and passi.get(v, LONTANO) < passi[dove]: dove = v
	return {type = "move", unit = chi.id, to = dove} if dove != chi.cell else {}


func _zaino(b: BattagliaTattica) -> Dictionary:
	for u: UnitaCarte in b.living(team): if not _ha_tiro(b, u): for c in b.frugabili(u): return {type = "loot", unit = u.id, to = c}
	return {}


# --- al posto di quello che avrebbe fatto

## Tiro solo in copertura su un bersaglio ancora sano, e nessun compagno messo meglio: gli toglie un'azione.
## Coltello se ha gia sparato, se resta una sola azione, se il nemico e girato o se basta a metterlo a terra. Altrimenti prima spara.
func _coltello(b: BattagliaTattica) -> Dictionary:
	for u: UnitaCarte in b.living(team): for x: UnitaCarte in b.accoltellabili(u):
		if u.has_shot or u.ap == 1 or Coltello.di_sorpresa(u, x) or (Battle.DAMAGE_COVERED if x.giubbotto > 0 else b.lama_piena(u, x)) >= x.hp + x.scudo: return {type = "knife", unit = u.id, target = x.id}
	return {}


func _invece_di_sparare(b: BattagliaTattica, a: Dictionary) -> Dictionary:
	var u := b.units[a.unit] as UnitaCarte; var f := b.units[a.target] as UnitaCarte
	# se non lo abbatte, meglio un colpo che ne prende due
	if _tiro(b, u, f).damage < f.hp + f.scudo and b.trapassato(u, f) == null:
		for x: UnitaCarte in b.visible_enemies(team): if b.trapassato(u, x) != null and _tiro(b, u, x).damage >= _tiro(b, u, f).damage: return {type = "shoot", unit = u.id, target = x.id}
	if _tiro(b, u, f).damage > 1 or f.hp + f.scudo < 4 or f not in b.sopprimibili(u): return {}
	if b.living(team).any(func(x: Unit) -> bool: var p := _tiro(b, x, f); return not p.is_empty() and p.damage > 1): return {}
	return {type = "suppress", unit = u.id, target = f.id}


## Luci spente e nessuno in vista: chi arriva a un quadro staccato con un movimento ci va e lo riattacca.
func _riaccendi(b: BattagliaTattica) -> Dictionary:
	var spenti := (b.board as TavolaCarte).spenti
	if spenti.is_empty() or not b.visible_enemies(team).is_empty(): return {}
	for u: UnitaCarte in b.living(team):
		for i in b.quadri_vicini(u): if spenti.has(i): return {type = "quadro", unit = u.id, to = b.board.quadri[i].cella}
	for u: UnitaCarte in b.living(team):
		if u.ap < 1 + Quadri.COSTO: continue
		for v: Vector2i in b.vie_calme(u): for i: int in spenti: if v != u.cell and b._vicina(v, b.board.quadri[i].cella) and not _fuoco(b, v): return {type = "move", unit = u.id, to = v}
	return {}


## Con un'azione d'avanzo accanto a un quadro: malconcio e sotto gli occhi del nemico spegne, sano e senza nessuno in vista riaccende.
func _luce(b: BattagliaTattica, u: UnitaCarte) -> Dictionary:
	for i in b.quadri_vicini(u):
		var q: Dictionary = b.board.quadri[i]; var spento := (b.board as TavolaCarte).spenti.has(i); var visti := not b.visible_enemies(team).is_empty()
		if (not spento and visti and u.hp <= 3 and u.cell in Quadri.caselle(q)) or (spento and not visti and u.hp > 3): return {type = "quadro", unit = u.id, to = q.cella}
	return {}


func _prima_di_finire(b: BattagliaTattica) -> Dictionary:
	var v := CpuVetri.prima_di_finire(self, b)
	if not v.is_empty(): return v
	for u: UnitaCarte in b.living(team):
		if u.ap < 1: continue
		if u.sangue > 0: return {type = "bandage", unit = u.id}
		var luce := _luce(b, u)
		if not luce.is_empty(): return luce
		if u.ap >= b.costo_sfonda(u):
			var mete: Array[Vector2i] = []; mete.assign(b.visible_enemies(team).map(func(f: Unit) -> Vector2i: return f.cell) + _last_seen.values())
			if mete.is_empty(): mete.append(patrol[_leg])
			var passi := _passi(b, mete)
			for c in b.sfondabili(u): if passi.get(c, LONTANO) < passi.get(u.cell, LONTANO): return {type = "force", unit = u.id, to = c}
		if b.visible_enemies(team).is_empty() and b.puo_guardarsi(u) and not b.living(team).any(func(x: UnitaCarte) -> bool: return x.attorno and (x.cell - u.cell).length_squared() <= 16): return {type = "look", unit = u.id}
		var pronto := Reazione.consiglio(b, u)
		if pronto != Reazione.NIENTE: return {type = "react", unit = u.id, modo = pronto}
		if b.puo_guardia(u) and not u.guardia and _vicino(b, u.cell) <= u.gittata() + 4: return {type = "guard", unit = u.id}
	return {}
