extends SceneTree
## godot --headless --path . -s res://tests/prova_potenziamenti.gd
## Le carte che potenziano (BattagliaPotenziata): mira, danno, portata, silenziatore, tre cure, roba da indossare, da mangiare e nastro. DeathMatch e zombie.
const I := Carte.Id
const IO := Vector2i(3, 5)
var bad := 0
func ok(n: String, v: bool) -> void: bad += int(not v); print("OK      " if v else "ERRORE  ", n)
func s(b: Battle, i: int) -> UnitaCarte: return b.units[i] as UnitaCarte
func di(ev: Array, t: String) -> Array: return ev.filter(func(e: Dictionary) -> bool: return e.type == t)


## Campo aperto, 0 contro 5, gli altri in fondo dietro a un muro.
func campo(lui := Vector2i(6, 5), sd := 1, casse := [], cosa := "") -> BattagliaVetri:
	var t := TavolaCarte.new(Vector2i(26, 22)); var us: Array[Unit] = []
	for x in 26: t.add_wall(Vector2i(x, 15), Vector2i(x, 16))
	for y in range(16, 22): t.add_wall(Vector2i(12, y), Vector2i(13, y))
	for c in casse: t.add_crate(c)
	if cosa != "": t.add_crate(lui - Vector2i(1, 0))
	for i in 10: us.append(UnitaCarte.new(i, i / 5, Unit.Role.ASSAULT, IO if i == 0 else (lui if i == 5 else Vector2i(1 + i % 5 * 2 + i / 5 * 13, 19))))
	for u: UnitaCarte in us: u.verso = Vector2i.ZERO; u.scudo = 0
	var b := BattagliaVetri.new(t, us, sd, 0, casse, {})
	for u: UnitaCarte in b.units: u.mano.clear()
	b._refresh_sight(); return b


func gioca(b: BattagliaCarte, id: int, to := Vector2i(-1, -1)) -> Array[Dictionary]:
	var u := s(b, 0); u.mano.clear(); u.mano.append(id); return b.apply({type = "card", unit = 0, card = 0, to = u.cell if to.x < 0 else to})


func _init() -> void:
	_mazzo(); _inglese(); _mira(); _colpi(); _cure(); _addosso(); _nastro(); _casse(); _costi(); _computer(); _zombie()
	print("ERRORI: ", bad); quit(1 if bad else 0)


func _mazzo() -> void:
	var giusti := true; var rare := 0
	for sd in 30:
		var b := BattagliaVetri.new(TavolaCarte.new(Vector2i(20, 20)), _in_fila(), sd, 0, [], {})
		for t in 2:
			var tutte: Array = b.mazzi[t].duplicate(); for u: UnitaCarte in b.living(t): tutte.append_array(u.mano)
			for id: int in Carte.nuove(): giusti = giusti and tutte.count(id) == Carte.ELENCO[id].copie
			rare += tutte.count(I.MIRA_FINE)
	ok("nel mazzo le copie giuste: Occhio di falco una sola, cure e vestiti nessuna", giusti and rare == 60)
	ok("ogni carta ha la sua immagine", Carte.ELENCO.keys().all(func(id: int) -> bool: return CartaVista.ASPETTO.has(id) and ResourceLoader.exists("res://carte/immagini/%s.jpg" % CartaVista.ASPETTO[id][0])))


func _inglese() -> void:
	Lingua.codice = "en"; Lingua._cache.clear(); var manca := []
	for id: int in Carte.ELENCO:
		var v: Dictionary = Carte.ELENCO[id]
		for s: String in [v.nome, v.nome.to_upper(), v.unita, v.testo]: if Lingua.t(s) == s and s not in ["Drone", "DRONE", "Claymore", "CLAYMORE", "Molotov", "MOLOTOV"]: manca.append(s)
	Lingua.codice = "it"; Lingua._cache.clear(); ok("ogni carta ha il suo inglese %s" % [manca], manca.is_empty())


func _in_fila() -> Array[Unit]:
	var us: Array[Unit] = []; for i in 10: us.append(UnitaCarte.new(i, i / 5, i % 5 as Unit.Role, Vector2i(i, 0 if i < 5 else 19)))
	return us


func _mira() -> void:
	for q in [[I.MIRA, 15], [I.MIRA_FINE, 30]]:
		var b := campo(); var u := s(b, 0); var t := s(b, 5); var prima: int = b.tiro_noto(u, t).chance; gioca(b, q[0])
		var dopo: int = b.tiro_noto(u, t).chance
		ok("%s: da %d a %d, anche sopra 100, e si legge tra i motivi" % [Carte.ELENCO[q[0]].nome, prima, dopo], dopo == prima + q[1] and dopo > 100 and ["CARTA MIRA", q[1]] in b.motivi_tiro(u, t))
		ok("anche da un'altra casella", b.percento_da(u, u.cell, t) == dopo); ok("due mire insieme no", b.bersagli(u, I.MIRA).is_empty() and b.bersagli(u, I.MIRA_FINE).is_empty())
		b.apply({type = "end_turn"}); b.apply({type = "end_turn"}); ok("resta per il turno dopo", u.mira == q[1])
		b._refresh_sight(); b.apply({type = "shoot", unit = 0, target = 5}); ok("vale un tiro solo", u.has_shot and u.mira == 0)
	var b := campo(Vector2i(8, 5), 1, [], "cassa"); var u := s(b, 0); var t := s(b, 5); var prima: int = b.tiro_noto(u, t).chance; gioca(b, I.MIRA); ok("dietro un riparo: da %d a %d, il riparo conta ancora" % [prima, b.tiro_noto(u, t).chance], prima < 80 and b.tiro_noto(u, t).chance == prima + 15)
	var tutti := true
	for sd in 60: b = campo(Vector2i(6, 5), sd); gioca(b, I.MIRA_FINE); tutti = tutti and di(b.apply({type = "shoot", unit = 0, target = 5}), "shot")[0].hit
	ok("sopra 100 non sbaglia mai", tutti)


func _colpi() -> void:
	var b := campo(); var u := s(b, 0); var t := s(b, 5); t.hp = 20; t.max_hp = 20; var prima: int = b.tiro_noto(u, t).damage; gioca(b, I.COLPO_FORTE); u.mira = 100
	ok("Colpo pesante: un danno in piu nell'anteprima", b.tiro_noto(u, t).damage == prima + 1); b.apply({type = "shoot", unit = 0, target = 5}); ok("e quando va a segno", t.hp == 20 - prima - 1 and u.danno_piu == 0)
	b = campo(Vector2i(8, 5), 1, [], "cassa"); u = s(b, 0); t = s(b, 5); prima = b.tiro_noto(u, t).damage; gioca(b, I.COLPO_FORTE); ok("anche contro chi e al riparo", b.tiro_noto(u, t).damage == prima + 1)
	var g := s(campo(), 0).gittata(); b = campo(IO + Vector2i(g + 3, 0)); u = s(b, 0); t = s(b, 5); b._visible[0][5] = true; ok("a %d caselle non ci arriva" % (g + 3), b.tiro_noto(u, t).is_empty())
	var ap := u.ap; gioca(b, I.CANNA_LUNGA); b._visible[0][5] = true; ok("con la Canna lunga si, ed e gratis", not b.tiro_noto(u, t).is_empty() and u.ap == ap)
	b.apply({type = "shoot", unit = 0, target = 5}); ok("un tiro solo", u.has_shot and u.gittata() == g)
	b = campo(); u = s(b, 0); gioca(b, I.SILENZIATORE); ok("Silenziatore: muto", b._muto(u)); var ev := b.apply({type = "shoot", unit = 0, target = 5}); ok("lo sparo non si sente, il prossimo si", di(ev, "shot")[0].get("muto", false) and not b._muto(u))
	b = campo(); u = s(b, 0); gioca(b, I.MIRA); b.apply({type = "guard", unit = 0}); ok("mettersi in guardia non consuma la mira", u.mira == 15)


func _cure() -> void:
	for q in [[I.PASTIGLIE, 1, 1], [I.KIT, 2, 1], [I.CHIRURGICO, 3, 1]]:
		var b := campo(); var u := s(b, 0); u.hp = 2; u.sangue = 2; var ap := u.ap; gioca(b, q[0]); ok("%s: +%d vita, %d azioni" % [Carte.ELENCO[q[0]].nome, q[1], q[2]], u.hp == 2 + q[1] and u.ap == ap - q[2] and (u.sangue == 0) == (q[0] != I.PASTIGLIE))
		u.hp = u.max_hp; u.ap = 2; ok("a chi sta bene niente", b.bersagli(u, q[0]).is_empty())
	var b := campo(); s(b, 1).cell = IO + Vector2i(0, 1); s(b, 1).hp = 1; gioca(b, I.PASTIGLIE, s(b, 1).cell); ok("gli antidolorifici anche al compagno accanto", s(b, 1).hp == 2)
	b = campo(); var u := s(b, 0); u.hp = 3; var ap := u.ap; gioca(b, I.RAZIONE); ok("la Razione: +1, un'azione", u.hp == 4 and u.ap == ap - 1)
	u.mano.clear(); b._trova_carta(u, I.RAZIONE); ok("trovata da ferito: mangiata subito", u.hp == 5 and u.mano.is_empty())
	u.hp = u.max_hp; b._trova_carta(u, I.RAZIONE); b._trova_carta(u, I.RAZIONE); ok("da sano va in tasca, due al massimo", u.mano.size() == 2 and not Scorte.ci_sta(u, I.RAZIONE) and b.bersagli(u, I.RAZIONE).is_empty())


func _addosso() -> void:
	var b := campo(); var u := s(b, 0); var ap := u.ap; gioca(b, I.ELMETTO); ok("Elmetto: +1 scudo, 1 azione", u.scudo == 1 and u.ap == ap - 1); u.ap = ap
	var passo := u.passo(); gioca(b, I.SCARPONI); ok("Scarponi: una casella in piu", u.passo() == passo + 1 and u.ap == ap - 1); u.ap = 2; ok("un paio basta", b.bersagli(u, I.SCARPONI).is_empty())
	b.apply({type = "end_turn"}); b.apply({type = "end_turn"}); ok("e restano ai piedi", u.passo() == passo + 1)
	var prima := b.reachable(u).size(); gioca(b, I.BIBITA); ok("Bibita: +2 al prossimo movimento", u.scatto == 2 and b.reachable(u).size() > prima)


func _nastro() -> void:
	var b := campo(); var u := s(b, 0); b.lame[0] = {quale = Arsenale.Arma.ASCIA, dura = 1}; var ev := gioca(b, I.NASTRO); ok("il nastro rimette a nuovo l'ascia", b.lame[0].dura == Arsenale.IN_PARTITA[Arsenale.Arma.ASCIA].dura and u.scudo == 0 and di(ev, "ripara")[0].cosa == "ferro")
	gioca(b, I.NASTRO); ok("niente da riparare: +1 scudo", u.scudo == 1)


func _casse() -> void:
	var c := IO + Vector2i(1, 0); var n := 0; var buone := true; var tante := 600
	for sd in tante:
		var b := campo(Vector2i(9, 9), sd, [c]); b.ferri = 0; b.trovabili.clear(); b.apply({type = "search", unit = 0, to = c}); var m := s(b, 0).mano
		buone = buone and m.size() == 1; n += int(m[0] in Carte.SPARSA)
	ok("casse miste: una carta sempre, e %d%% di roba sparsa" % (100 * n / tante), buone and absi(100 * n / tante - Carte.SPARSA_PERCENTO) < 7)


## Luca: mira e danno non mangiano l'azione; granate, vita e protezioni si.
func _costi() -> void:
	for id: int in [I.MIRA, I.MIRA_FINE, I.PERFORANTE, I.COLPO_FORTE]:
		var b := campo(); var u := s(b, 0); u.ap = 1; gioca(b, id); ok("%s con l'ultima azione: resta per sparare" % Carte.ELENCO[id].nome, u.ap == 1 and u.mano.is_empty() and not b.apply({type = "shoot", unit = 0, target = 5}).is_empty())
	ok("granate, vita e protezioni costano 1 azione", [I.GRANATA, I.MOLOTOV, I.FUMOGENO, I.KIT, I.CHIRURGICO, I.PASTIGLIE, I.RAZIONE, I.PIASTRA, I.GIUBBOTTO, I.ELMETTO].all(func(id: int) -> bool: return Carte.ELENCO[id].costo == 1))
	var b := campo(Vector2i(8, 5), 3, [], "cassa"); s(b, 0).mano.assign([I.MIRA] as Array[int]); s(b, 0).ap = 1; ok("anche il computer la gioca con l'ultima azione", CpuCarte.new(0, [] as Array[Vector2i])._carta(b).get("type") == "card")


func _computer() -> void:
	var b := campo(Vector2i(8, 5), 3, [], "cassa"); s(b, 0).mano.assign([I.MIRA] as Array[int]); s(b, 0).ap = 2; var c := CpuCarte.new(0, [] as Array[Vector2i]); var a := c._carta(b)
	ok("il computer gioca la mira prima di sparare a chi e coperto %s" % a, a.get("type") == "card")
	b = campo(); s(b, 0).mano.assign([I.PASTIGLIE] as Array[int]); s(b, 0).hp = 2; ok("e prende gli antidolorifici", c._carta(b).get("type") == "card")


func _zombie() -> void:
	var m := MappaSupermercatoZombie.new(); m.build_rules(); var b := BattagliaMana.crea(m, m.tavola(m.board), 4, Battle.SQUAD); var u := s(b, 0); u.mano.clear(); u.ap = 2
	ok("ogni posto ha il suo simbolo", b.posti.values().all(func(p: String) -> bool: return not IconeBottino.forme(Bottino.GENERI.get(p, "")).is_empty() or Bottino.GENERI.get(p, "") in [Punti.INFERMERIA, Punti.ARMERIA, Punti.VESTIARIO]))
	ok("anche quelli delle altre mappe", Zombie.POSTI.keys().all(func(p: String) -> bool: return Bottino.GENERI.has(p) or p in [Ondate.CASSA, "corpo"]))
	b.giubbotti[0] = Ondate.Giubbotto.PESANTE; u.scudo = 1; b.lame[0] = {}; gioca(b, I.NASTRO); ok("il nastro rattoppa il giubbotto: %d" % u.scudo, u.scudo == 4)
	b.lame[0] = {quale = Arsenale.Arma.MAZZA, dura = 2}; u.ap = 2; gioca(b, I.NASTRO); ok("e il ferro", b.lame[0].dura == 8)
	b.ferite[0] = {Ferite.Parte.BUSTO: {tipo = Ferite.Tipo.MORSO, da = 1, chiusa = false, febbre = false}}
	u.hp = 2; u.ap = 2; gioca(b, I.PASTIGLIE); u.ap = 2; ok("gli antidolorifici non chiudono un morso", u.hp == 3 and not b.ferite[0].is_empty()); gioca(b, I.CHIRURGICO); ok("il kit chirurgico si", u.hp == mini(u.max_hp, 6) and not b.ferite[0].values().any(func(f: Dictionary) -> bool: return f.tipo == Ferite.Tipo.MORSO and not f.get("chiusa", false)))
	var fuoco := Arsenale.dal_roster("volpe"); b.armi[0] = [{quale = fuoco, colpi = 5}]; b.fianco[0] = b.armi[0][0]; b.seconda[0] = true; b._impugna(u); var g := b.gittata(u); u.ap = 2; gioca(b, I.CANNA_LUNGA); ok("la Canna lunga vale anche con un'arma trovata: %d, %d" % [g, b.gittata(u)], b.gittata(u) == g + 3 and b.in_uso(u).gittata == g + 3)
	m.free()
