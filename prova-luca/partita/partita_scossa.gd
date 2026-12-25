extends "res://partita/partita_bottino.gd"
## L'ONDA D'URTO nella SOPRAVVIVENZA ZOMBIE (Luca, 25/12/2026), la schermata. Regole: BattagliaScossa. Volo e frecce: UrtoVista, gli stessi del DeathMatch.

var spinte: Array[Dictionary] = []   # anteprima dello scoppio: {id, da, esito}


func _bs() -> BattagliaScossa: return battle as BattagliaScossa


func _dei_morti(e: Dictionary, seen: bool) -> void:
	if e.type != "push" or not e.has("esito"): await super(e, seen); return
	var g := game; await UrtoVista.vola(self, e, seen, _centro_scoppio)
	if g == game and seen and not _detto("scossa_spiegata"): _avvisa("Gli scoppi spingono via di una casella, vivi e morti. Chi sbatte perde 1 di vita in più")


## Dove scoppierebbe adesso, col mouse li, e quanto toglie. Vuoto = niente scoppio.
func _sta_per_scoppiare() -> Dictionary:
	var u := _scelto()
	if in_uso >= 0: return {centro = hover, danno = Carte.GRANATA_DANNO} if in_uso < u.mano.size() and u.mano[in_uso] == Carte.Id.GRANATA and hover in _bersagli() else {}
	return {centro = hover, danno = Carte.BARILE_DANNO} if _azione(hover).get("type", "") == "barrel" else {}


func _refresh() -> void:
	super(); spinte.clear(); var b := _bs()
	if b == null or not _pronto() or sopprime: return
	var s := _sta_per_scoppiare()
	if s.is_empty(): return
	var chi := b.posizioni(viewer)
	for c in b.area_granata(s.centro):
		if not chi.has(c): continue
		var x := b.units[chi[c]] as UnitaCarte; var e := b.spinta(x, s.centro, chi)
		if x.hp + x.scudo > s.danno and not e.is_empty() and e.esito != "fermo": spinte.append({id = x.id, da = c, esito = e})


func _draw_over() -> void:
	super()
	if battle == null or cover.visible or decisivo.attivo or scudi.size() < pieces.size() or not _my_turn(): return
	for s in spinte: UrtoVista.freccia(self, s)
