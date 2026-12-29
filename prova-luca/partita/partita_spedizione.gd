extends "res://partita/partita_vetri.gd"
## L'ESTRAZIONE IN DUE (Nicholas, 28/12/2026): due operatori a testa e il quinto al computer, sullo stesso PC o online. I turni sono quelli di partita_coppia.gd, le regole di battaglia_estrazione.gd. Da soli e come se questo file non ci fosse.
## Sullo stesso PC l'armadio e uno, quello di casa. Online ognuno ha il suo: si apre il Comando a tutti e due, ognuno veste i suoi e dice SONO PRONTO; chi ospita veste anche quello del computer.
## Quello che un operatore ha addosso quando esce torna nell'armadio di chi l'ha vestito, anche se il quinto e passato a un altro. I sacchi di soldi valgono per tutti e due.

var _in_campo := false                       # la battaglia c'e. Online prima bisogna essersi vestiti in due
var _vestiti: Array = [null, null]           # online: per giocatore, l'equipaggiamento dei cinque posti (contano solo i suoi)
var _vestito_da: Array = []                  # posto -> 0 o 1: a chi torna la roba


# --- quello che sa fare partita_estrazione.gd

func _da_capo_tutto() -> void: pass
func _schiera(_seme: int, _equip: Array) -> void: pass
func _si_entra() -> void: pass
func _armadio_di_casa() -> Armadio: return null
func _comando() -> PreparazioneEstrazione: return null
func _pulisci(e: Dictionary) -> Dictionary: return Armadio._pulito(e)


func _prepara_da_se() -> bool: return true
func _my_turn() -> bool: return _in_campo and super()
func _si_parte() -> void: if _in_campo: super()   # al Comando nessuno parla
func _crea_bot() -> Cpu: return CpuScorta.new()


## Per il Comando: chi comanda chi, e online quali posso vestire io. Vuoto da soli.
func _due() -> Dictionary:
	if not in_due: return {}
	var d := {divisi = _divisi_prima(), nomi = nomi}
	if _online(): d.miei = _miei(); d.altro = nomi[1 - _rete().giocatore]
	return d


## Come si era deciso nel menu: in partita il quinto puo passare a un altro.
func _divisi_prima() -> Array:
	var m := get_node_or_null("/root/Musica")
	if _online(): return _online_config().get("divisi", divisione_solita)
	return m.divisi if m != null and m.divisi.size() >= Battle.IN_SQUADRA else divisione_solita


static func _padroni(d: Array) -> Array: return d.map(func(chi: int) -> int: return chi if chi < 2 else 0)
func _miei() -> Array: var p := _padroni(_divisi_prima()); return range(p.size()).filter(func(i: int) -> bool: return p[i] == _rete().giocatore)


# --- online: ci si veste, poi si parte insieme

func _vestizione() -> void:
	_in_campo = false; _vestiti = [null, null]; _vestito_da = _padroni(_divisi_prima()); var g := game
	await _online_replay_registro()
	if g != game or battle.is_over and _in_campo: return
	if _in_campo: _si_entra(); return
	busy = true; for c in cover_box.get_children(): c.queue_free()
	cover.modulate.a = 1.0; cover.color.a = 1.0; cover.visible = true; _comando().apri(_armadio_di_casa(), false, _due_online())
	if _vestiti[_rete().giocatore] != null: _comando().aspetta()   # rientro: avevo gia detto che ero pronto
	elif _vestiti[1 - _rete().giocatore] != null: _comando().dice_altro()


func _due_online() -> Dictionary: var d := _due(); d.storia = str(_online_config().get("storia", "")); return d
func _sono_pronto(posti: Array) -> void: _rete().invia_intento({type = "vestito", chi = _rete().giocatore, equip = posti})


func _vesti(a: Dictionary) -> bool:
	_vestiti[a.chi] = (a.equip as Array).map(_pulisci); return _vestiti[0] != null and _vestiti[1] != null
func _equip_insieme() -> Array: return range(Battle.IN_SQUADRA).map(func(i: int) -> Dictionary: return _vestiti[_vestito_da[i]][i])


## Tutti e due pronti: la stessa battaglia sui due computer, e la roba lascia l'armadio di ognuno. Chi rientra non la fa partire due volte.
func _parte_online() -> void:
	var a := _armadio_di_casa(); var seme := _online_seme()
	if a.partita != seme: a.parte(_miei(), seme)
	_schiera(seme, _equip_insieme())


func _online_azioni() -> Array: return super() + ["estrai"]
func _online_valida(a: Dictionary, chi: int) -> bool:
	if a.get("type") == "vestito":
		return _online() and not _in_campo and chi in [0, 1] and a.get("chi") is int and a.chi == chi and _vestiti[chi] == null and a.get("equip") is Array and a.equip.size() == Battle.IN_SQUADRA and a.equip.all(func(e: Variant) -> bool: return e is Dictionary and e.get("roba", []) is Array)
	return _in_campo and super(a, chi)


func _online_esegui_azione(a: Dictionary) -> void:
	if a.get("type") != "vestito": await super(a); return
	if not _vesti(a):
		if a.chi != _rete().giocatore: _comando().dice_altro()
		return
	var g := game; await _comando().partono()
	if g != game: return
	_parte_online(); _si_entra()


func _online_rigioca(a: Dictionary) -> void:
	if a.get("type") != "vestito": super(a)
	elif _vesti(a): _parte_online()


func _online_hash() -> int:
	if not _in_campo: return _vestiti.hash()
	var b := battle as BattagliaEstrazione; var k := b as BattagliaBanca
	return [super(), b.chiave, b.svegli.size(), b.units.map(func(u: UnitaEstrazione) -> Array: return [u.uscito, u.arrivato, u.sacco]), [k.sirena, k.suona_da, k.a_terra_sacchi] if k != null else []].hash()


func _online_connessione(connesso: bool) -> void:
	super(connesso)
	if not _in_campo: busy = true; _comando().dice("" if connesso else ("Chi ospitava ha chiuso la stanza: premi ESCI." if _rete().chiusa else "Connessione persa: aspetto che torni..."))
func _online_rifiuto(motivo: String) -> void:
	super(motivo)
	if not _in_campo: busy = true


func _online_sincronizza_pedine() -> void:
	super()
	if _in_campo: _segna_tutto()
## A che punto e tutto, per chi rientra: uscite, sacchi, allarme.
func _segna_tutto() -> void: pass
