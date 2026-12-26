extends SceneTree
## Tiro variabile (carte/tiro.gd): riparo, appoggio, distanza, buio, fumo, altezza, e che ogni oggetto delle mappe abbia la sua taglia.
const R := Unit.Role
const SERIE := {mira = 75, classe = Armeria.Classe.ASSALTO}
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func campo(io: Vector2i, lui: Vector2i, cose := {}, ruolo := R.ASSAULT) -> BattagliaVetri:
	var t := TavolaCarte.new(Vector2i(30, 24)); for c: Vector2i in cose: t.add_crate(c, cose[c])
	for x in 30: t.add_wall(Vector2i(x, 14), Vector2i(x, 15))
	var us: Array[Unit] = []
	for s in 2: for i in 5: us.append(UnitaCarte.new(s * 5 + i, s, ruolo, Vector2i(2 + i * 2 + s * 14, 20)))
	us[0].cell = io; us[5].cell = lui
	var b := BattagliaVetri.new(t, us, 7, 0, []); for u: UnitaCarte in b.units: u.mano.clear(); u.attorno = true
	b._refresh_sight(); return b
func quanto(b: BattagliaTattica) -> int: return b.tiro_noto(b.units[0], b.units[5]).get("chance", -1)

func _init() -> void:
	var io := Vector2i(5, 5); var lui := Vector2i(9, 5); var suo := Vector2i(8, 5); var mio := Vector2i(6, 5)
	# i numeri chiesti da Luca, con l'arma di serie (mira 75) a distanza normale
	ok("allo scoperto 90", quanto(campo(io, lui)) == 90)
	ok("dietro una cassetta 70", quanto(campo(io, lui, {suo: "p_cassa_armi_m"})) == 70)
	ok("dietro un riparo medio 55", quanto(campo(io, lui, {suo: "p_cassa_m"})) == 55)
	ok("dietro uno grosso 40", quanto(campo(io, lui, {suo: "p_scaffale_m"})) == 40)
	ok("dietro il cartone 75: nasconde ma non ripara", Tiro.riparo(fisico({suo: "p_scatoloni_m"}), lui, io) == Tiro.Riparo.NASCONDE and Tiro.percento(fisico({suo: "p_scatoloni_m"}), io, lui, SERIE, 6) == 75)
	# non vale uguale per tutti e due
	var b := campo(io, lui, {mio: "p_cassa_m"}); b.units[5].ap = 2
	ok("io al riparo e lui no: lui mi prende al 55, io lui al 96", Tiro.percento(b.board, lui, io, SERIE, 6) == 55 and quanto(b) == 96)
	b = campo(io, lui, {mio: "p_cassa_m", suo: "p_scaffale_m"}); ok("al riparo tutti e due: chi sta dietro quello grosso ci guadagna (50 contro 65)", quanto(b) == 50 and Tiro.percento(b.board, lui, io, SERIE, 6) == 65)
	b = campo(io, lui, {suo: "p_cassa_m"}); var senza := quanto(b); b = campo(io, lui, {suo: "p_cassa_m", mio: "p_pallet_m"}); ok("appoggiarsi vale 10", quanto(b) - senza == Tiro.APPOGGIO)
	# arma, distanza
	b = campo(io, Vector2i(7, 5)); b.units[0].armamento = "locusta"; ok("tutto libero e un'arma buona: 96, mai di piu", quanto(b) == 96 and Tiro.MASSIMO == 96)
	_distanza(io)
	# buio e fumo
	b = campo(io, Vector2i(7, 5)); var t := b.board as TavolaCarte; t._senza_luce[Vector2i(7, 5)] = true; ok("al buio 75", quanto(b) == 75); t._senza_luce.clear(); t._senza_luce[io] = true; ok("chi spara dal buio non ci perde", quanto(b) == 90)
	b = campo(io, Vector2i(6, 5)); (b.board as TavolaCarte).fumo[io] = 2; ok("nel fumo 75", quanto(b) == 75)
	# carte e fianchi
	b = campo(io, lui, {suo: "p_scaffale_m"}); var secco := quanto(b); (b.units[0] as UnitaCarte).mira = Carte.MIRA_PIU; ok("Mira stabile: +15 anche contro un riparo grosso", quanto(b) == secco + 15)
	b = campo(io, lui, {suo: "p_scaffale_m"}); (b.units[5] as UnitaCarte).tiri_da = [[1, Vector2i(12, 5)]]; var p := b.tiro_noto(b.units[0], b.units[5]); ok("fuoco incrociato: il riparo grosso non conta", p.incrociato and p.chance == 90)
	b = campo(io, lui, {suo: "p_scaffale_m"}); b.units[0].cell = Vector2i(9, 9); b._refresh_sight(); ok("di fianco lo scaffale non lo copre", quanto(b) == 90)
	# il dado segue la percentuale scritta
	for caso: Array in [[{}, 90], [{suo: "p_cassa_armi_m"}, 70], [{suo: "p_scaffale_m"}, 40]]:
		var presi := 0
		for s in 600: b = campo(io, lui, caso[0]); b._rng.seed = s * 7919; presi += int(b.apply({type = "shoot", unit = 0, target = 5}).filter(func(e: Dictionary) -> bool: return e.type == "shot")[0].hit)
		ok("scritto %d%%, presi %d su 600" % [caso[1], presi], absf(presi / 6.0 - caso[1]) < 7.0)
	# guardia: chi corre allo scoperto non regala niente, il riparo e l'appoggio contano
	var v := campo(io, lui).board; ok("guardia: 50 allo scoperto, 30 al riparo medio, 60 appoggiati", Tiro.al_volo(v, io, lui, 50, 6) == 50 and Tiro.al_volo(campo(io, lui, {suo: "p_cassa_m"}).board, io, lui, 50, 6) == 30 and Tiro.al_volo(campo(io, lui, {mio: "p_cassa_m"}).board, io, lui, 50, 6) == 60)
	ok("guardia: a due passi 70, in fondo 35", Tiro.al_volo(v, io, Vector2i(7, 5), 50, 6) == 70 and Tiro.al_volo(v, io, Vector2i(11, 5), 50, 6) == 35)
	# reazione RIPARO: tra due caselle coperte sceglie la piu coperta
	b = campo(Vector2i(5, 5), Vector2i(9, 6), {Vector2i(8, 5): "p_pallet_m", Vector2i(8, 7): "p_scaffale_m"}); ok("si butta dietro quello grosso", Reazione.casella(b, b.units[0], b.units[5]) == Vector2i(9, 7))
	_mappe(); _motivi(); print("ERRORI ", bad); quit(bad)

## Luca: "a 1 o 2 caselle praticamente al 90, 95 con le armi da avvicinamento; al massimo della portata 50 o 60".
func _distanza(io: Vector2i) -> void:
	ok("con l'arma di serie: 90 a due passi e alla distanza giusta, 75 piu in la, 60 in fondo", [1, 2, 3, 4, 5, 6].map(func(d: int) -> int: return quanto(campo(io, io + Vector2i(d, 0)))) == [90, 90, 90, 90, 75, 60])
	var male: Array[String] = []
	for n: String in Armeria.ARMI:
		var a: Dictionary = Armeria.ARMI[n]; var v := campo(io, Vector2i(25, 5)).board; var corta: bool = a.classe in [Armeria.Classe.PISTOLA, Armeria.Classe.MITRA, Armeria.Classe.POMPA]
		for d: Vector2i in [Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 0), Vector2i(2, 1)]: if Tiro.percento(v, io, io + d, a, a.gittata) < (95 if corta else 90): male.append("%s a due passi" % n)
		var f := Tiro.percento(v, io, io + Vector2i(a.gittata, 0), a, a.gittata); if f < 50 or f > 65: male.append("%s in fondo %d" % [n, f])
	ok("tutte le armi: a due passi almeno 90 (95 quelle corte), in fondo fra 50 e 65 " + str(male), male.is_empty())
	var scaffale := func(d: int) -> int: return quanto(campo(io, io + Vector2i(d, 0), {io + Vector2i(d - 1, 0): "p_scaffale_m"}))
	ok("anche vicino il riparo si sente, ma meno: 75 a due passi (chi spara e appoggiato allo stesso scaffale), 40 alla distanza giusta, 25 in fondo", scaffale.call(2) == 75 and scaffale.call(4) == 40 and scaffale.call(6) == 25)


func fisico(cose: Dictionary) -> TavolaCarte:
	var t := TavolaCarte.new(Vector2i(20, 12)); t.fisica = true; for c: Vector2i in cose: t.add_crate(c, cose[c])
	return t

## Chi aggiunge un oggetto a una mappa deve dirne la taglia in Tiro.COSE. Le mappe si trovano da sole.
func _mappe() -> void:
	var manca := {}; var conta := [0, 0, 0, 0, 0]; var diverso := 0
	for f in DirAccess.get_files_at("res://mappe"):
		f = f.trim_suffix(".remap")
		if not f.begins_with("mappa") or not f.ends_with(".gd") or f in ["mappa_citta.gd", "mappa_tavola.gd"]: continue   # ritirate
		var m = load("res://mappe/" + f).new()
		if not m is Mappa: continue
		m.build_rules(); var b := TavolaCarte.da(m.board); b.fisica = true; var nomi := {}
		for c in b._crates:
			if b.cose.has(c): nomi[b.cose[c]] = c
			else: manca["una casella senza nome in " + f] = c
		for k in b.corsie: nomi[b.corsie[k].nome] = k
		for n: String in nomi: if not Tiro.COSE.has(n): manca["%s (%s)" % [n, f]] = nomi[n]
		for x in b.size.x: for y in b.size.y:
			var c := Vector2i(x, y); if not b.is_walkable(c): continue
			for d: Vector2i in [Vector2i(4, 1), Vector2i(-4, 1), Vector2i(1, 4), Vector2i(-1, -4), Vector2i(3, 3), Vector2i(-3, -3)]:
				if not b.in_bounds(c + d) or not b.has_line_of_sight(c, c + d): continue
				var r := Tiro.riparo(b, c, c + d); conta[r] += 1; if (r >= Tiro.Riparo.PICCOLO) != b.is_covered(c, c + d): diverso += 1
		m.free()
	ok("ogni oggetto delle mappe ha la sua taglia in Tiro.COSE" + ("" if manca.is_empty() else ": MANCA " + str(manca)), manca.is_empty())
	ok("taglia e copertura dicono la stessa cosa (scoperto %d, nascosto %d, piccolo %d, medio %d, grande %d)" % conta, diverso == 0 and conta.min() > 0)

func _motivi() -> void:
	var io := Vector2i(5, 5); var lui := Vector2i(9, 5)
	for arma: String in ["mastino", "calabrone", "nibbio"]:
		var w: Dictionary = Armeria.ARMI[arma]
		for cose: Dictionary in [{}, {Vector2i(8, 5): "p_cassa_m"}, {Vector2i(6, 5): "p_cassa_m"}, {Vector2i(6, 5): "p_cassa_m", Vector2i(8, 5): "p_furgone_m"}]:
			for a: Vector2i in [Vector2i(7, 5), lui, Vector2i(9, 3), Vector2i(10, 5), Vector2i(11, 5), Vector2i(7, 6)]:
				var b := campo(io, a, cose).board; var n: int = w.mira
				for m: Array in Tiro.motivi(b, io, a, w, w.gittata): n += m[1]
				if clampi(n, Tiro.MINIMO, Tiro.MASSIMO) != Tiro.percento(b, io, a, w, w.gittata): ok("i motivi fanno la somma giusta: %s %s" % [arma, a], false); return
	ok("i motivi scritti fanno la somma giusta", true)
