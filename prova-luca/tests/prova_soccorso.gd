extends SceneTree
## Il Medico tattico e il suo punto di stabilizzazione (carte/battaglia_soccorso.gd), in DeathMatch e contro i morti, e come lo usa il computer. Solo regole, senza scena.
var bad := 0
const R := Unit.Role
const BLU := [R.FIELD_MEDIC, R.ASSAULT, R.SNIPER, R.HANDLER, R.SCOUT]
const ROSSI := [R.GRENADIER, R.ASSAULT, R.HEAVY, R.MEDIC, R.SCOUT]
const QUI := Vector2i(10, 10)
const T := Zombie.Tipo


func _init() -> void: _run()
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func di(ev: Array[Dictionary], t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)
func un(b: Battle, i: int) -> UnitaCarte: return b.get_unit(i) as UnitaCarte


## I rossi stanno in fondo, dietro un muro che taglia la mappa.
func campo(posti := {}) -> BattagliaVetri:
	var tav := TavolaCarte.new(Vector2i(30, 24)); for x in 30: tav.add_wall(Vector2i(x, 19), Vector2i(x, 20))
	var us: Array[Unit] = []
	for i in 5: us.append(UnitaCarte.new(i, 0, BLU[i], Vector2i(2 + 5 * i, 2)))
	for i in 5: us.append(UnitaCarte.new(5 + i, 1, ROSSI[i], Vector2i(2 + 5 * i, 22)))
	us[0].cell = QUI
	for i: int in posti: us[i].cell = posti[i]
	var b := BattagliaVetri.new(tav, us, 3, 0, []); b.soglia = 0
	for u: UnitaCarte in b.units: u.mano.clear(); u.scudo = 0; u.verso = Vector2i.ZERO
	b.mazzi = [[], []] as Array[Array]; b._refresh_sight(); return b


func giro(b: Battle) -> Array[Dictionary]: b.apply({type = "end_turn"}); return b.apply({type = "end_turn"})
func giu(b: Battle) -> Array[Dictionary]: return b.apply({type = "inginocchia", unit = 0})


func _cura() -> void:
	var b := campo({1: Vector2i(11, 11), 2: Vector2i(10, 12), 4: Vector2i(9, 10)}); for i in [0, 1, 2, 4]: un(b, i).hp = 2
	un(b, 4).hp = un(b, 4).max_hp; var ev := giu(b)
	ok("inginocchiarsi costa un'azione e fa rumore", di(ev, "inginocchia").size() == 1 and un(b, 0).ap == 1 and di(ev, "noise").size() == 1 and un(b, 1).hp == 2)
	b.apply({type = "end_turn"}); ok("nel turno degli altri non cura", un(b, 1).hp == 2)
	ev = b.apply({type = "end_turn"}); ok("a inizio turno: 1 vita a chi e attaccato, anche in diagonale", un(b, 1).hp == 3 and di(ev, "stabilizza")[0].chi == [1])
	ok("non a chi e a due caselle, non oltre il massimo, non a se stesso", un(b, 2).hp == 2 and un(b, 4).hp == un(b, 4).max_hp and un(b, 0).hp == 2)
	giro(b); ok("e va avanti finche resta giu", un(b, 1).hp == 4)
	un(b, 1).hp = un(b, 1).max_hp; ev = giro(b); ok("se nessuno ne ha bisogno non succede niente", di(ev, "stabilizza").is_empty() and b.in_soccorso(un(b, 0)))
	b = campo({1: Vector2i(11, 10)}); un(b, 1).hp = 2; b.board.add_wall(QUI, Vector2i(11, 10)); giu(b); giro(b)
	ok("non attraverso un muro", un(b, 1).hp == 2 and Vector2i(11, 10) not in b.punto(QUI) and Vector2i(9, 10) in b.punto(QUI))
	b = campo({1: Vector2i(14, 10)}); un(b, 1).hp = 2; giu(b); b.apply({type = "move", unit = 1, to = Vector2i(11, 10)}); ok("chi arriva adesso aspetta il turno dopo", un(b, 1).cell == Vector2i(11, 10) and un(b, 1).hp == 2); giro(b); ok("e poi riprende", un(b, 1).hp == 3)
	b = campo(); ok("lo fa solo lui", b.apply({type = "inginocchia", unit = 1}).is_empty() and un(b, 0).dardi == 0 and b.rianimabili(un(b, 0)).is_empty())
	var k := b.cane(0); k.accendi(Vector2i(11, 10), Vector2i.RIGHT); k.hp = 1; giu(b); giro(b); ok("il cane robot non si cura", k.hp <= 1)
	b = campo({1: Vector2i(11, 10)}); un(b, 1).hp = 3; un(b, 1).sangue = 2; giu(b); giro(b); ok("chi sanguina va in pari, e sanguina ancora", un(b, 1).hp == 3 and un(b, 1).sangue == 1)


func _fiato() -> void:
	var b := campo({1: Vector2i(11, 10)}); un(b, 1).hp = 2; un(b, 0).andatura = Andatura.Passo_.CORSA
	ok("arrivato di corsa parte in ritardo", giu(b)[0].ritardo == 1 and b.ritardo_di(un(b, 0)) == 1)
	var ev := giro(b); ok("il primo turno prepara", un(b, 1).hp == 2 and di(ev, "stabilizza")[0].chi.is_empty() and b.ritardo_di(un(b, 0)) == 0)
	giro(b); ok("dal secondo cura", un(b, 1).hp == 3)
	b = campo(); un(b, 0).fiato = Andatura.Fiato.AFFANNATO; ok("anche col fiato corto", giu(b)[0].ritardo == 1)
	b = campo(); un(b, 0).andatura = Andatura.Passo_.CAUTO; ok("arrivato cauto no", giu(b)[0].ritardo == 0)


func _mani() -> void:
	var b := campo({5: Vector2i(14, 10), 6: Vector2i(11, 10)}); var u := un(b, 0); u.mano.assign([Carte.Id.GRANATA]); b._refresh_sight()
	ok("in piedi spara come tutti", not b.preview_shot(u, un(b, 5)).is_empty() and b.puo_guardia(u) and not b.accoltellabili(u).is_empty())
	giu(b); ok("in ginocchio: niente tiro, guardia, coltello, carte, movimento", b.preview_shot(u, un(b, 5)).is_empty() and not b.puo_guardia(u) and b.accoltellabili(u).is_empty() and b.bersagli(u, Carte.Id.GRANATA).is_empty() and b.reachable(u).size() == 1 and not b.puo_guardarsi(u) and not b.puo_girarsi(u) and not b.puo_scambiare(u))
	var fatte := 0
	for a: Dictionary in [{type = "move", to = Vector2i(10, 11)}, {type = "shoot", target = 5}, {type = "guard"}, {type = "knife", target = 6}, {type = "card", card = 0, to = Vector2i(14, 10)}, {type = "react", modo = Reazione.RISPONDI}, {type = "look"}, {type = "gira", verso = Vector2i.UP}, {type = "bandage"}, {type = "inginocchia"}]:
		a.unit = 0; fatte += b.apply(a).size()
	ok("e nemmeno chiedendolo", fatte == 0 and u.ap == 1 and u.mano.size() == 1)
	ok("si rialza con un'azione", di(b.apply({type = "rialza", unit = 0}), "rialza").size() == 1 and u.ap == 0 and not b.in_soccorso(u))
	ok("e senza azioni non fa altro", b.apply({type = "inginocchia", unit = 0}).is_empty())
	giro(b); ok("al turno dopo spara di nuovo", not b.preview_shot(u, un(b, 5)).is_empty())


func _interrotto() -> void:
	var b := campo({1: Vector2i(11, 10), 5: Vector2i(15, 10)}); un(b, 1).hp = 5; giu(b); b.apply({type = "end_turn"}); b._refresh_sight()
	var x := un(b, 0); var vita := x.hp; var ev := b.apply({type = "lancia", unit = 5, to = Vector2i(10, 11), tipo = Lanciagranate.Colpo.STORDENTE})
	ok("uno stordente lo interrompe", di(ev, "interrotto").size() == 1 and not b.in_soccorso(x) and x.hp == vita)
	b = campo({5: Vector2i(15, 10)}); giu(b); b.apply({type = "end_turn"}); ev = b.apply({type = "lancia", unit = 5, to = Vector2i(10, 11), tipo = Lanciagranate.Colpo.ESPLOSIVO})
	ok("uno scoppio anche", di(ev, "interrotto").size() == 1 and not b.in_soccorso(un(b, 0)))
	b = campo({1: Vector2i(11, 10)}); un(b, 1).hp = 2; giu(b); b._tav().fuoco[QUI] = 4; ev = giro(b); ok("chi brucia non cura nessuno", un(b, 1).hp == 2 and di(ev, "interrotto").size() == 1)
	b = campo(); giu(b); un(b, 0).cell = Vector2i(10, 11); ok("spinto via: finita", di(b.apply({type = "end_turn"}), "interrotto").size() == 1)
	b = campo({6: Vector2i(14, 10)}); un(b, 0).hp = 7; giu(b); b.apply({type = "end_turn"}); b._refresh_sight(); ev = b.apply({type = "shoot", unit = 6, target = 0}); ok("un proiettile no", not ev.is_empty() and b.in_soccorso(un(b, 0)))
	un(b, 0).hp = 0; b.apply({type = "end_turn"}); ok("a terra non cura piu", not b.in_soccorso(un(b, 0)) and b.soccorsi.is_empty())


func _morti() -> void:
	var us: Array[Unit] = []; for i in 5: us.append(UnitaCarte.new(i, 0, BLU[i], Vector2i(2 + 4 * i, 2)))
	us[0].cell = QUI; us[1].cell = Vector2i(11, 10)
	var b := BattagliaMana.new(TavolaZombie.new(Vector2i(24, 18)), us, 1, [], {}); b.units.resize(5); b._visible = [{}, {}]; b.ricordi = [{}, {}]; b.current_team = 0
	for u: UnitaCarte in b.units: u.mano.clear(); u.max_hp = 30; u.hp = 20; u.ap = 2; u.verso = Vector2i.ZERO
	ok("contro i morti: niente super mossa, ma il kit si", Mana.di(R.FIELD_MEDIC) < 0 and b.cariche.get(0, 0) == 0 and b.puo_soccorrere(un(b, 0)))
	var z := b._nuovo(T.VAGANTE, Vector2i(10, 14)); b._refresh_sight(); z.meta = Vector2i(-9, -9); giu(b); ok("il rumore del kit li chiama", z.meta == QUI)
	b.ferite[1] = {Ferite.Parte.BRACCIA: {tipo = Ferite.Tipo.MORSO, chiusa = false, da = 0, febbre = false}}
	var prima := b.ferite[1].duplicate(true); b.current_team = 1; b._start_team_turn(); z.hp = 0; var ev := b.apply({type = "end_turn"})
	ok("a inizio turno cura", di(ev, "stabilizza").size() == 1 and di(ev, "stabilizza")[0].chi == [1]); ok("ma il morso resta", b.ferite[1].size() == prima.size())
	z = b._nuovo(T.VAGANTE, Vector2i(10, 11)); b.presa[0] = 1; b.apply({type = "look", unit = 4}); ok("toccato una volta tiene duro", b.in_soccorso(un(b, 0)))
	b.presa[0] = Presa.TIENE; un(b, 3).attorno = false; ev = b.apply({type = "look", unit = 3}); ok("afferrato: cura interrotta", not b.in_soccorso(un(b, 0)))
	un(b, 0).ap = 2; ok("e non si rimette giu finche non si libera", giu(b).is_empty()); b.apply({type = "wrest", unit = 0}); ok("liberato si", not giu(b).is_empty())


func _computer() -> void:
	var b := campo({1: Vector2i(11, 10)}); un(b, 1).hp = 1
	ok("il computer lo mette giu accanto a un ferito", CpuSoccorso.si_inginocchia(b, 0).get("type", "") == "inginocchia"); giu(b)
	ok("e ce lo lascia finche serve", CpuSoccorso.si_rialza(b, 0).is_empty()); ok("il ferito aspetta li", CpuSoccorso.fermi(b, 0) .has(un(b, 1)))
	un(b, 1).hp = un(b, 1).max_hp; ok("poi si rialza", CpuSoccorso.si_rialza(b, 0).get("type", "") == "rialza")
	un(b, 1).hp = 1; un(b, 5).cell = Vector2i(15, 10); b._refresh_sight(); ok("col nemico in vista si rialza subito", CpuSoccorso.si_rialza(b, 0).get("type", "") == "rialza" and CpuSoccorso.fermi(b, 0).is_empty())
	b.apply({type = "rialza", unit = 0}); giro(b); ok("e non ci torna", CpuSoccorso.si_inginocchia(b, 0).is_empty())
	b = campo({1: Vector2i(13, 10)}); un(b, 1).hp = 1; var a := CpuSoccorso.si_inginocchia(b, 0); ok("va da chi sta male", a.get("type", "") == "move" and b._accanto(a.to, Vector2i(13, 10)))
	b.apply(a); ok("e apre il kit", CpuSoccorso.si_inginocchia(b, 0).get("type", "") == "inginocchia")


func _ruolo() -> void:
	ok("si sceglie, e si chiama Medico tattico", Libreria.voce(R.FIELD_MEDIC).nome == "Medico tattico" and Libreria.NOMI[R.MEDIC] == "Medico" and Libreria.voce(R.FIELD_MEDIC).nome == Libreria.NOMI[R.FIELD_MEDIC])
	var sue := Armeria.di(R.FIELD_MEDIC); ok("arma da operatore, non da Assalto o Pesante", Armeria.DI_SERIE[R.FIELD_MEDIC] in sue and not sue.any(func(n: String) -> bool: return Armeria.ARMI[n].classe in [Armeria.Classe.MITRAGLIATRICE, Armeria.Classe.PRECISIONE, Armeria.Classe.POMPA]))


func _run() -> void:
	await process_frame
	_ruolo(); _cura(); _fiato(); _mani(); _interrotto(); _morti(); _computer()
	print("--- ", "TUTTO OK" if bad == 0 else "%d ERRORI" % bad); quit(bad)
