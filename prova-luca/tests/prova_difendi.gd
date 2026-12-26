extends SceneTree
## DIFENDI O MUORI, le regole: preparazione, difese, trappole, generatore, premi.
var m := MappaAvamposto.new(); var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func nuova(s := 1) -> BattagliaDifendi: return BattagliaDifendi.crea(m, m.tavola(m.board), s, Battle.SQUAD)
func di(ev: Array, tipo: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == tipo)


func _init() -> void:
	m.build_rules()
	var b := nuova()
	ok("si comincia in preparazione, generatore vivo e risorse piene", b.preparazione() and b.generatore == MappaAvamposto.GENERATORE and b.generatore_vivo() and b.rottami == Difendi.ROTTAMI_INIZIO and b.energia == Difendi.ENERGIA_INIZIO)
	ok("in preparazione si puo chiudere col PRONTI", b.puo_chiudere())
	var dove := b.dove_difesa(Difendi.Difesa.BARRICATA)
	ok("le barricate si piazzano ovunque, anche alla breccia ovest", dove.size() > 200 and dove.any(func(c: Vector2i) -> bool: return (c - b.generatore).length() > 12))
	var r0 := b.rottami
	var ev := b.apply({type = "difesa", unit = 0, quale = Difendi.Difesa.BARRICATA, to = dove[0]})
	ok("piazzare costa rottami e chiude la casella", di(ev, "difesa").size() == 1 and b.rottami == r0 - Difendi.voce(Difendi.Difesa.BARRICATA).rottami and b.board.is_crate(dove[0]))
	ok("sulla stessa casella non ci va altro", b.apply({type = "difesa", unit = 0, quale = Difendi.Difesa.SACCHI, to = dove[0]}).is_empty())
	var torri := b.dove_difesa(Difendi.Difesa.TORRETTA)
	ev = b.apply({type = "difesa", unit = 0, quale = Difendi.Difesa.TORRETTA, to = torri[0]})
	ok("la torretta costa rottami ed energia e resta armata", di(ev, "difesa").size() == 1 and b.torrette.get(torri[0], 0) == Difendi.TORRETTA_COLPI)
	b.rottami = 0
	ok("senza rottami non si piazza niente", b.dove_difesa(Difendi.Difesa.FILO).is_empty())
	b.rottami = 200
	ev = b.apply({type = "pronti"})
	ok("PRONTI fa entrare la prima orda", b.fase == b.Fase.ORDA and b.ondata == 1 and di(ev, "wave").size() == 1)
	ok("in orda non si piazzano difese", b.dove_difesa(Difendi.Difesa.FILO).is_empty())
	# trappole e generatore
	b.fase = b.Fase.PAUSA; b.current_team = 0
	var filo := b.dove_difesa(Difendi.Difesa.FILO)[0]
	b.apply({type = "difesa", unit = 0, quale = Difendi.Difesa.FILO, to = filo})
	var mina: Vector2i = b.dove_difesa(Difendi.Difesa.MINA).filter(func(c: Vector2i) -> bool: return (c - filo).length() > 3)[0]
	b.apply({type = "difesa", unit = 0, quale = Difendi.Difesa.MINA, to = mina})
	b.fase = b.Fase.ORDA; b.current_team = 1
	var z := b._nuovo(Zombie.Tipo.VAGANTE, filo); z.hp = 20; z.max_hp = 20; z.ap = 2
	var vita0 := z.hp
	ev = []; b._trappole(ev)
	ok("il filo ferisce e rallenta", z.hp == vita0 - Difendi.FILO_DANNO and z.ap == 1 and di(ev, "trappola").size() >= 1)
	z.cell = mina; vita0 = z.hp; ev = []; b._trappole(ev)
	ok("la mina esplode e si consuma", z.hp <= vita0 - Difendi.MINA_DANNO and not b.difese.has(mina))
	# generatore sotto attacco
	var g0 := b.generatore_vita
	z.cell = b.generatore + Vector2i(1, 0); ev = []; b._trappole(ev)
	ok("il morto addosso morde il generatore", b.generatore_vita == g0 - Difendi.GENERATORE_DANNO and di(ev, "generatore").size() == 1)
	ev = []; b._trappole(ev); ok("e una volta sola a turno, non a ogni mossa", di(ev, "generatore").is_empty())
	b.round_number += 1; b.generatore_vita = 1; ev = []; b._trappole(ev)
	ok("generatore giu: avamposto caduto, partita persa", not b.generatore_vivo() and b.is_over and b.winner == 1 and di(ev, "generatore_giu").size() == 1)
	# premio orda e torretta che resta
	b = nuova(2); b.apply({type = "difesa", unit = 0, quale = Difendi.Difesa.TORRETTA, to = b.dove_difesa(Difendi.Difesa.TORRETTA)[0]})
	b.apply({type = "pronti"})
	var r1 := b.rottami; b.in_arrivo.clear(); b._capi_ora = 0
	for x in b.living(1): x.hp = 0
	ev = []; b._refresh_sight(); b._respinta(ev); b._conta_morti(0, ev)
	ok("orda respinta: premio rottami, preparazione, torretta resta", di(ev, "cleared").size() == 1 and b.preparazione() and b.rottami == r1 + Difendi.premio_orda(1) and b.torrette.size() == 1)
	ok("dieci orde come le altre", Difendi.ORDE == 10 and Ondate.QUANTE == 10)
	# corrente
	b = nuova(3); b.rottami = 500; b.energia = 30; var g := b.generatore
	var lontane := b.dove_difesa(Difendi.Difesa.TORRETTA).filter(func(c: Vector2i) -> bool: return (c - g).length() > ReteCorrente.PORTATA + 1 and (c - g).length() < ReteCorrente.PORTATA * 2 - 2)
	var t: Vector2i = lontane[0]; b.apply({type = "difesa", unit = 0, quale = Difendi.Difesa.TORRETTA, to = t})
	ok("la torretta lontana si piazza ma e senza corrente", b.torrette.has(t) and not b.rete().has(t))
	var w := b._nuovo(Zombie.Tipo.VAGANTE, t); w.hp = 90; w.max_hp = 90
	for d in Board.DIRS: if b.board.is_walkable(t + d) and not b.board.has_wall(t, t + d): w.cell = t + d
	ev = []; b._sparano_le_torrette(ev); ok("senza corrente non spara e non perde colpi", di(ev, "turret").is_empty() and b.torrette[t] == Difendi.TORRETTA_COLPI)
	var ponte: Array = b.dove_difesa(Difendi.Difesa.RIPETITORE).filter(func(c: Vector2i) -> bool: return ReteCorrente.arriva(g, c) and ReteCorrente.arriva(c, t))
	b.apply({type = "difesa", unit = 0, quale = Difendi.Difesa.RIPETITORE, to = ponte[0]}); ok("il ripetitore la accende", b.rete().get(t) == ponte[0])
	ev = []; b._sparano_le_torrette(ev); ok("con la corrente spara", not di(ev, "turret").is_empty())
	# assedio: le difese si rompono
	for x in b.living(1): x.hp = 0
	b.fase = b.Fase.ORDA; b.current_team = 1; var r: Vector2i = ponte[0]; var cpu := CpuDifendi.new(1)
	var v := b._nuovo(Zombie.Tipo.VAGANTE, r); for d in Board.DIRS: if b.board.is_walkable(r + d) and not b.board.has_wall(r, r + d): v.cell = r + d
	v.hp = 90; v.ap = 2; v.meta = g; var mossa := cpu._pensa(b, v)
	ok("chi passa accanto a un ripetitore lo prende a manate", mossa.get("type") == "abbatte" and mossa.to == r)
	ev = b._applica(mossa); ok("una manata toglie 1 e costa un'azione", b.difese[r].vita == Difendi.voce(Difendi.Difesa.RIPETITORE).vita - 1 and v.ap == 1 and di(ev, "colpo_difesa").size() == 1)
	b.difese[r].vita = 1; ev = b._applica(mossa); var giu := di(ev, "difesa_giu")
	ok("ripetitore giu: casella libera e torretta senza corrente", not b.difese.has(r) and b.board.is_walkable(r) and giu.size() == 1 and giu[0].spente == 1 and not b.rete().has(t) and b.torrette.has(t))
	v.ap = 0; ok("senza azioni non colpisce", b._applica({type = "abbatte", unit = v.id, to = t}).is_empty())
	var grosso := b._nuovo(Zombie.Tipo.BESTIONE, r); ok("i grossi fanno piu male", Assedio.manata(grosso) > Assedio.manata(v))
	var p := Board.new(Vector2i(5, 3)); var tz := TavolaZombie.nuova(p, []); for y in 3: tz.add_crate(Vector2i(2, y))
	var muro := {Vector2i(2, 0): 6, Vector2i(2, 1): 2, Vector2i(2, 2): 6}; var mete: Array[Vector2i] = [Vector2i(4, 1)]; var strada := Assedio.strada(tz, mete, muro)
	ok("strada chiusa: passano dalla difesa piu debole", Assedio.davanti(tz, Vector2i(1, 1), muro, strada) == Vector2i(2, 1) and Assedio.davanti(tz, Vector2i(1, 0), muro, strada) == Vector2i(1, 0))
	tz._crates.erase(Vector2i(2, 0)); muro.erase(Vector2i(2, 0)); muro[Vector2i(2, 1)] = 8; strada = Assedio.strada(tz, mete, muro)
	ok("col varco accanto le girano intorno", Assedio.davanti(tz, Vector2i(1, 1), muro, strada) == Vector2i(1, 1))
	print("ERRORI: ", bad); quit(1 if bad else 0)
