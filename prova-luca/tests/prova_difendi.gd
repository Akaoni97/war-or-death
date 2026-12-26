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
	ok("le barricate si piazzano intorno alla base", not dove.is_empty() and dove.all(func(c: Vector2i) -> bool: return (c - b.generatore).length() <= Difendi.RAGGIO_BASE))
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
	b.generatore_vita = 1; ev = []; b._trappole(ev)
	ok("generatore giu: avamposto caduto, partita persa", not b.generatore_vivo() and b.is_over and b.winner == 1 and di(ev, "generatore_giu").size() == 1)
	# premio orda e torretta che resta
	b = nuova(2); b.apply({type = "difesa", unit = 0, quale = Difendi.Difesa.TORRETTA, to = b.dove_difesa(Difendi.Difesa.TORRETTA)[0]})
	b.apply({type = "pronti"})
	var r1 := b.rottami; b.in_arrivo.clear(); b._capi_ora = 0
	for x in b.living(1): x.hp = 0
	ev = []; b._refresh_sight(); b._respinta(ev); b._conta_morti(0, ev)
	ok("orda respinta: premio rottami, preparazione, torretta resta", di(ev, "cleared").size() == 1 and b.preparazione() and b.rottami == r1 + Difendi.premio_orda(1) and b.torrette.size() == 1)
	ok("dieci orde come le altre", Difendi.ORDE == 10 and Ondate.QUANTE == 10)
	print("ERRORI: ", bad); quit(1 if bad else 0)
