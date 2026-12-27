class_name BattagliaDeathmatch
extends BattagliaVetri
## Il DeathMatch vero: tutte le regole di prima, col bottino contato (CasseDM). Incursione, Estrazione e zombie non passano di qui.
## Le casse normali danno la stessa cosa alle due squadre. Niente rifornimenti a tempo. La barra dell'allarme non porta piu due casse: chiama la prossima cassa speciale.
## Quello che cade dal cielo cade sempre all'inizio del turno di chi va secondo: chi ha cominciato e gia mezzo turno avanti, e se cade nel suo la prende quasi sempre lui (71 volte su 100 nelle partite di prova).

var cadute := 0                                # casse speciali arrivate finora
var chiamata := false                          # l'allarme e pieno: la prossima e in arrivo
var _aperta := 0                               # il round in cui hanno aperto l'ultima
var _strada: Dictionary[Vector2i, int] = {}    # caselle alla pari -> passi dalla partenza piu lontana
var _dentro_c: int = Carte.Id.PIASTRA          # cosa c'e nelle casse normali, deciso all'inizio e uguale per tutte
var _tiri := [100, 100, 0]                     # i dadi delle casse normali: un'arma, un ferro, quale
var _dado_m := RandomNumberGenerator.new()     # suo: tutto il resto esce come prima


func _init(b: TavolaCarte, us: Array[Unit], sd: int, first := 0, casse_mappa: Array = Carte.CASSE, punti_mappa := {}) -> void:
	_dado_m.seed = hash([sd, "deathmatch"])
	_dentro_c = CasseDM.DENTRO[_dado_m.randi_range(0, CasseDM.DENTRO.size() - 1)]; _tiri = [_dado_m.randi_range(1, 100), _dado_m.randi_range(1, 100), _dado_m.randi_range(0, 9999)]
	super(b, us, sd, first, casse_mappa, punti_mappa)


## Insieme ai posti alla pari ci si segna quanto sono lontani.
func _posti_equi() -> Dictionary[Vector2i, int]:
	var out := super(); var via: Array[Vector2i] = []
	for u in units: if u.team == 0: via.append(u.cell)
	var passi := Cpu.distances(board, via)
	for c in out: _strada[c] = maxi(passi[c], passi[c] - out[c])
	return out


# --- le due casse normali

func _dentro(u: UnitaCarte, to: Vector2i) -> Array[Dictionary]:
	if genere(to) != "": return super(u, to)
	var v := armi_per(u)
	if _tiri[0] <= TROVA and not v.is_empty(): return _da_arma(u, v[_tiri[2] % v.size()], to)
	if _tiri[1] <= ferri and not u is UnitaCane and ferro(u) < 0:
		var q: int = Arsenale.pesca(_tiri[2], Arsenale.di(true)); lame[u.id] = {quale = q, dura = Arsenale.IN_PARTITA[q].dura}
		return [{type = "ferro", unit = u.id, quale = q, to = to, seen_by = _chi_vede(u)}]
	return _trova_carta(u, _dentro_c if Scorte.ci_sta(u, _dentro_c) else Carte.Id.PIASTRA)


## La roba del mestiere c'e sempre: con due casse sole il caso peserebbe troppo.
func quanta_scorta(_to: Vector2i) -> int: return Scorte.RICCA


# --- la cassa speciale

## Il rumore serve solo a chiamare la prossima: prima che arrivi la prima, e mentre ce n'e gia una, non conta.
func conta_rumore() -> bool: return cadute > 0 and speciale == NESSUNA and not chiamata


## Il computer si gioca anche le due casse normali, non solo quelle che cadono.
func contese() -> Array: return casse.keys()
func _rifornisci_a_tempo() -> Array[Dictionary]: return []
func _rifornisci() -> Array[Dictionary]: chiamata = true; return []


## Di chi e il turno in cui cadono arma e cassa.
func tocca_a() -> int: return 1 - _first_team


func _ora_della_cassa() -> bool:
	if speciale != NESSUNA or current_team != tocca_a(): return false
	return round_number >= CasseDM.ROUND if cadute == 0 else chiamata and round_number >= _aperta + CasseDM.PAUSA


## Le caselle alla pari dove puo cadere qualcosa, le migliori: stessa distanza dalle due partenze, comode, non addosso a nessuno, lontane dalle altre cose cadute.
func _alla_pari(va_bene: Callable, altre: Array[Vector2i]) -> Array:
	var buone: Array = _strada.keys().filter(func(c: Vector2i) -> bool: return va_bene.call(c) and c != arma_cella and not _tav().fuoco.has(c) and not trappole.has(c) and not units.any(func(u: UnitaCarte) -> bool: return u.cell == c and (u.is_alive() or u.a_terra > 0)))
	for regola: Callable in [
			func(c: Vector2i) -> bool: return absi(_posti[c]) <= 1,
			func(c: Vector2i) -> bool: return _strada[c] <= buone.map(func(x: Vector2i) -> int: return _strada[x]).min() + CasseDM.GIRO,
			func(c: Vector2i) -> bool: return altre.all(func(x: Vector2i) -> bool: return (x - c).length() >= CasseDM.LONTANE),
			func(c: Vector2i) -> bool: return not units.any(func(u: Unit) -> bool: return u.is_alive() and (u.cell - c).length() < CasseDM.VICINO),
			func(c: Vector2i) -> bool: return _posti[c] == 0,
			func(c: Vector2i) -> bool: return _posti[c] * (1 if _first_team == 1 else -1) >= 0]:   # se proprio alla pari non ce n'e (Trincee), i passi in meno sono di chi deve aspettare il suo turno
		var strette := buone.filter(regola)
		if not strette.is_empty(): buone = strette   # se non ce n'e, quella regola si salta
	return buone


func _posa_speciale() -> Array[Dictionary]:
	var altre: Array[Vector2i] = []
	if arma_cella != NESSUNA: altre.append(arma_cella)
	if not speciali_vuote.is_empty(): altre.append(speciali_vuote[-1])
	var buone := _alla_pari(_non_chiude, altre)
	if buone.is_empty(): return []
	speciale = buone[_dado_m.randi_range(0, buone.size() - 1)]; cadute += 1; chiamata = false; allarme = 0; board.add_crate(speciale)
	var ev: Array[Dictionary] = [{type = "cassa_speciale", to = speciale, seen_by = [0, 1]}]; ev.append_array(_refresh_sight()); return ev


## Serve sempre: colpi e carta forte ci sono per tutti.
func vale_ricarica(_t: int) -> bool: return true


func _ricarica(u: UnitaCarte, to: Variant) -> Array[Dictionary]:
	var ev := super(u, to)
	if ev.is_empty(): return ev
	_aperta = round_number; var muti: Array[Dictionary] = []
	for x: UnitaCarte in living(u.team):
		var prima := x.caricatore; _ricarica_fucile(x, CasseDM.COLPI, to, muti)
		if x.caricatore > prima: ev[0].chi.append([x.id, "+%d COLPI" % (x.caricatore - prima)])
	var chi := living(u.team).filter(func(x: UnitaCarte) -> bool: return not x is UnitaCane and x.mano.size() < Carte.MANO_MASSIMA)
	if chi.is_empty(): return ev
	chi.sort_custom(func(a: Unit, b: Unit) -> bool: return Vector2i((a.cell - u.cell).length_squared(), a.id) < Vector2i((b.cell - u.cell).length_squared(), b.id))   # chi la apre, o il piu vicino con la mano libera
	var id := CasseDM.FORTI[_dado_m.randi_range(0, CasseDM.FORTI.size() - 1)]
	ev.append_array(_trova_carta(chi[0], id if Scorte.ci_sta(chi[0], id) else Carte.Id.PIASTRA)); return ev


# --- l'arma speciale

## Una sola, in mezzo e alla pari, mai addosso a qualcuno.
func _ora_dell_arma() -> bool: return current_team == tocca_a() and round_number == Carte.ARMA_ROUND


func _posa_arma() -> Array[Dictionary]:
	var buone := _alla_pari(func(c: Vector2i) -> bool: return board.is_walkable(c) and not _is_occupied(c), [])
	if buone.is_empty(): return []
	var mezzo := Vector2(board.size - Vector2i.ONE) / 2; var lontano := func(c: Vector2i) -> float: return (Vector2(c) - mezzo).length()
	var minimo: float = buone.map(lontano).min(); buone = buone.filter(func(c: Vector2i) -> bool: return lontano.call(c) <= minimo + 1.5)
	arma_cella = buone[_rng.randi_range(0, buone.size() - 1)]; arma_colpi = Carte.ARMA_COLPI
	return [{type = "weapon", cell = arma_cella, seen_by = [0, 1]}]
