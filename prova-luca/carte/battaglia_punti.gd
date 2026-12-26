class_name BattagliaPunti
extends BattagliaMunizioni
## I punti strategici (idea di Luca, 25/12/2026), sopra a tutte le altre regole. Dove stanno e cosa danno: Punti.
## Alcune casse della mappa hanno un genere e danno sempre quella roba. Fuori dalle casse ci sono le cassette del PRONTO SOCCORSO e un nascondiglio per parte.
## Senza punti (la tabella vuota) non cambia niente, nemmeno i dadi. Tutto si apre con l'azione di sempre: {type = "search", unit, to}, 1 azione, una volta sola.
## Il nascondiglio lo si scopre passandoci accanto; da li in poi la squadra sa dov'e.
## Evento nuovo:
##   bende {unit, amount, seen_by}     il pronto soccorso: vita ripresa, e il sangue si ferma

var punti := {}                                            # Punti.di(mappa)
var sparsi: Dictionary[Vector2i, String] = {}              # cassette e nascondigli di questa partita -> genere
var pieni: Dictionary[Vector2i, bool] = {}                 # di quelli: ancora da aprire
var svelati: Array[Dictionary] = [{}, {}]                 # nascondigli che ogni squadra ha trovato
var _dado_p := RandomNumberGenerator.new()                 # suo: carte, colpi e armi escono come prima


func _init(b: TavolaCarte, us: Array[Unit], sd: int, first := 0, casse_mappa: Array = Carte.CASSE, punti_mappa := {}) -> void:
	punti = punti_mappa; _dado_p.seed = hash([sd, "punti"])
	if not punti.is_empty():
		for c: Vector2i in punti.bende: sparsi[c] = Punti.BENDE
		if not punti.nascosti.is_empty(): for c: Vector2i in punti.nascosti[_dado_p.randi_range(0, punti.nascosti.size() - 1)]: sparsi[c] = Punti.NASCOSTO
		for c in sparsi: pieni[c] = true
	super(b, us, sd, first, casse_mappa)


## Di che genere e quella cassa o quel mobile. "" = una cassa mista, o niente. I rifornimenti non ne hanno.
func genere(c: Vector2i) -> String: return sparsi[c] if sparsi.has(c) else ("" if punti.is_empty() or rifornimenti.has(c) else punti.casse.get(c, ""))


## La squadra sa che li c'e qualcosa: le cassette le vedono tutti, i nascondigli no.
func noto(t: int, c: Vector2i) -> bool: return sparsi.has(c) and (sparsi[c] != Punti.NASCOSTO or svelati[t].has(c))


func casse_vicine(u: UnitaCarte) -> Array[Vector2i]:
	var out := super(u)
	if punti.is_empty() or not _puo(u) or u is UnitaCane: return out
	for c in casse: if casse[c] and c not in out and genere(c) == Punti.ARMERIA and not lunghe_per(u).is_empty() and _ci_arriva(u, c): out.append(c)   # a mano piena un'arma ci sta lo stesso
	for c in sparsi: if pieni[c] and serve(u, c) and _ci_arriva(u, c): out.append(c)
	return out


func _ci_arriva(u: UnitaCarte, c: Vector2i) -> bool: return (c == u.cell or _accanto(u.cell, c)) and not units.any(func(x: Unit) -> bool: return x != u and x.is_alive() and x.cell == c)


## Le bende a chi sta bene non servono; nel nascondiglio c'e una pistola: a chi ha gia quella non serve.
func serve(u: UnitaCarte, c: Vector2i) -> bool: return (u.hp < u.max_hp or u.sangue > 0) if sparsi.get(c, "") == Punti.BENDE else u.pistola != Punti.ORO and Armeria.puo(u.role, Punti.ORO) and (ha_fucile(u) or u.altra == "")


## Nell'armeria niente pistole.
func lunghe_per(u: UnitaCarte) -> Array[String]: return armi_per(u).filter(func(n: String) -> bool: return Armeria.ARMI[n].classe != Armeria.Classe.PISTOLA)


func _cerca(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	if u == null or not to is Vector2i or not sparsi.has(to): return super(u, to)
	if to not in casse_vicine(u): return []
	u.ap -= 1; pieni[to] = false
	var ev: Array[Dictionary] = [{type = "search", unit = u.id, to = to, seen_by = _chi_vede(u)}]
	if sparsi[to] == Punti.NASCOSTO: ev.append_array(_da_arma(u, Punti.ORO, to))
	else:
		var cura := mini(Punti.BENDE_VITA, u.max_hp - u.hp); u.hp += cura; u.sangue = 0
		ev.append({type = "bende", unit = u.id, amount = cura, seen_by = _chi_vede(u)})
	ev.append_array(_refresh_sight()); return ev


func _dentro(u: UnitaCarte, to: Vector2i) -> Array[Dictionary]:
	match genere(to):
		Punti.INFERMERIA: var c := Punti.CURE.filter(func(k: int) -> bool: return Scorte.ci_sta(u, k)); return _in_mano(u, c[_dado_p.randi_range(0, c.size() - 1)])
		Punti.VESTIARIO: return _in_mano(u, Punti.VESTI[_dado_p.randi_range(0, Punti.VESTI.size() - 1)])
		Punti.ARMERIA:
			var v := lunghe_per(u)
			var a := Punti.ATTACCO.filter(func(k: int) -> bool: return Scorte.ci_sta(u, k)); return _in_mano(u, a[_dado_p.randi_range(0, a.size() - 1)]) if v.is_empty() else _da_arma(u, v[_dado_p.randi_range(0, v.size() - 1)], to)
	return super(u, to)


## L'armeria: a mano piena un'arma ci sta lo stesso.
func _ci_sta_lo_stesso(u: UnitaCarte, to: Vector2i) -> bool: return genere(to) == Punti.ARMERIA and not lunghe_per(u).is_empty()
func quanti_colpi(to: Vector2i) -> int: return Munizioni.RICCA if genere(to) == Punti.ARMERIA else super(to)
func quanta_scorta(to: Vector2i) -> int: return Scorte.RICCA if genere(to) == Punti.ARMERIA else super(to)


func _in_mano(u: UnitaCarte, id: int) -> Array[Dictionary]:
	u.mano.append(id); return [{type = "drew", team = u.team, unit = u.id, id = id, seen_by = [u.team]}]


func _refresh_sight() -> Array[Dictionary]:
	var ev := super()
	for c in sparsi:
		for t in 2:
			if pieni[c]:
				if sparsi[c] == Punti.NASCOSTO and not svelati[t].has(c) and living(t).any(func(u: Unit) -> bool: return not u is UnitaCane and _accanto(u.cell, c)): svelati[t][c] = true
			elif _vede(t, c): vuote_note[t][c] = true
	return ev
