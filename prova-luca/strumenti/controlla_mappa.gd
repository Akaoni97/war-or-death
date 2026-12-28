extends SceneTree
## Disegna la pianta di una mappa e cerca gli sbagli tipici, in pochi secondi e senza grafica. Come si costruisce una mappa: docs/guida-mappe.md.
##   godot --headless --path prova-luca -s res://strumenti/controlla_mappa.gd -- ospedale        il nome del file senza "mappa_"; magazzino = mappa.gd; "tutte" = tutte
## ERRORE: da sistemare. GUARDA: puo essere voluto, decidi tu. Non sostituisce le prove ne una partita vera.
const RITIRATE := ["citta", "tavola"]
const GIRO := 8      # da qui in su aggirare un compagno fermo e una scocciatura


func _init() -> void: _tutto.call_deferred()


func _tutto() -> void:
	var a := OS.get_cmdline_user_args(); var nomi: Array[String] = []; nomi.assign(a); var male := 0
	if nomi.is_empty(): print("Quale mappa? ", " ".join(_mappe())); quit(1); return
	if nomi == ["tutte"]: nomi = _mappe()
	for n in nomi:
		var f := "res://mappe/mappa.gd" if n == "magazzino" else "res://mappe/mappa_%s.gd" % n
		if not ResourceLoader.exists(f): print("Non c'e: ", f); male += 1; continue
		var m: Mappa = load(f).new(); m.build_rules(); male += _controlla(m); m.free()
	quit(mini(male, 100))


func _mappe() -> Array[String]:
	var r: Array[String] = ["magazzino"]
	for f in DirAccess.get_files_at("res://mappe"):
		var n := f.trim_prefix("mappa_").trim_suffix(".gd")
		if f.begins_with("mappa_") and f.ends_with(".gd") and n != "costruita" and n not in RITIRATE: r.append(n)
	return r


## Una lettera per casella. Muri: | e --. Porte: niente. Finestre e feritoie: : e ..
static func pianta(m: Mappa, strette: Dictionary = {}) -> String:
	var b := m.board; var t := "    "
	for x in b.size.x: t += "%-3d" % x
	t += "\n"
	for y in b.size.y:
		var riga := "%3d " % y; var sotto := "    "
		for x in b.size.x:
			var c := Vector2i(x, y); var s := "·"
			if b.is_crate(c): s = "#"
			elif c in m.casse_carte: s = "C"
			elif strette.has(c): s = "!"
			elif b.quota(c) != b.suolo: s = str(b.quota(c))
			for q in m.partenze.size(): if c in m.partenze[q]: s = "BR"[mini(q, 1)]
			riga += s + _bordo(b, c, c + Vector2i.RIGHT, "|", ":") + " "; sotto += _bordo(b, c, c + Vector2i.DOWN, "--", "..") + " "
		t += riga.rstrip(" ") + "\n"; if sotto.strip_edges() != "": t += sotto.rstrip(" ") + "\n"
	return t


static func _bordo(b: Board, a: Vector2i, z: Vector2i, muro: String, vetro: String) -> String:
	var k := b._edge(a, z)
	if not b.in_bounds(z) or not b.has_wall(a, z) or b._salti.has(k): return " ".repeat(muro.length())
	return vetro if b.finestre.has(k) or b.feritoie.has(k) else muro


func _di(ok: bool, grave: bool, testo: String) -> int:
	print(("  OK      " if ok else "  ERRORE  " if grave else "  GUARDA  ") + testo); return 1 if grave and not ok else 0


func _controlla(m: Mappa) -> int:
	var b := m.board; var male := 0; var nessuno: Dictionary[Vector2i, bool] = {}; var libere: Array[Vector2i] = []; var chiuse := 0
	for y in b.size.y: for x in b.size.x: if b.is_walkable(Vector2i(x, y)): libere.append(Vector2i(x, y))
	chiuse = b.size.x * b.size.y - libere.size()
	var strette := {}
	for c in libere: if _stretta(b, c): strette[c] = true
	print("\n=== %s, %dx%d ===\n" % [m.nome, b.size.x, b.size.y], pianta(m, strette))
	print("  · libera   # oggetto o roccia   B R partenze   C cassa   ! strozzatura   numero: quota in mezzi piani   | -- muro   : .. finestra o feritoia")
	male += _di(m.dimensione.x % m.lastra == 0 and m.dimensione.y % m.lastra == 0, true, "i quadri di pavimento (lastra %d) riempiono la mappa" % m.lastra)
	# partenze
	var tutte: Array = []; for p: Array in m.partenze: tutte.append_array(p)
	var brutte := tutte.filter(func(c: Vector2i) -> bool: return not b.is_walkable(c)); var doppie := tutte.filter(func(c: Vector2i) -> bool: return tutte.count(c) > 1)
	male += _di(brutte.is_empty() and doppie.is_empty(), true, "partenze libere e tutte diverse" + _elenco(brutte + doppie))
	if tutte.is_empty() or not b.is_walkable(tutte[0]): return male + 1
	# si arriva dappertutto
	var via := b.reachable(tutte[0], 999, nessuno); var fuori := libere.filter(func(c: Vector2i) -> bool: return not via.has(c))
	male += _di(tutte.all(func(c: Vector2i) -> bool: return via.has(c)), true, "da una partenza si arriva a tutte le altre")
	_di(fuori.is_empty(), false, "caselle libere dove non si arriva: %d%s" % [fuori.size(), _elenco(fuori)])
	var tappe: Array = []; for p: Array in m.pattuglia: tappe.append_array(p)
	for squadra: Array in m.giri: for g: Array in squadra: tappe.append_array(g)
	for l in [["accanto a ogni cassa si arriva", m.casse_carte], ["il computer arriva alle sue tappe, o accanto (pattuglia, giri)", tappe]]:
		var perse: Array = l[1].filter(func(c: Vector2i) -> bool: return not via.has(c) and not Board.DIRS.any(func(d: Vector2i) -> bool: return via.has(c + d) and not b.has_wall(c, c + d)))
		male += _di(perse.is_empty(), true, l[0] + _elenco(perse))
	# passaggi
	_di(strette.is_empty(), false, "strozzature: larghe uno, e se uno ci si ferma tocca un giro di oltre %d passi: %d" % [GIRO, strette.size()])
	_di(chiuse * 100 / (b.size.x * b.size.y) in range(8, 36), false, "caselle chiuse %d%% (di solito tra 8 e 35)" % (chiuse * 100 / (b.size.x * b.size.y)))
	# oggetti
	var ignoti := {}; for c in b.cose: if b.cose[c] != "terra" and not Tiro.COSE.has(b.cose[c]): ignoti[b.cose[c]] = true
	male += _di(ignoti.is_empty(), true, "ogni oggetto ha la sua taglia in Tiro.COSE " + " ".join(ignoti.keys()))
	# in parita
	if m.partenze.size() > 1 and not m.partenze[1].is_empty():
		var storte: Array = []
		for y in b.size.y: for x in b.size.x:
			var c := Vector2i(x, y); var s := b.size - Vector2i.ONE - c; var uguale := b.is_walkable(c) == b.is_walkable(s) and b.quota(c) == b.quota(s)
			for d in Board.DIRS: uguale = uguale and b.has_wall(c, c + d) == b.has_wall(s, s - d)
			if not uguale: storte.append(c)
		_di(storte.is_empty(), false, "girata di 180 gradi e uguale (alla pari per le due squadre)" + _elenco(storte))
		var visti := 0; for u: Vector2i in m.partenze[0]: for n: Vector2i in m.partenze[1]: if b.has_line_of_sight(u, n): visti += 1
		_di(visti == 0, false, "all'inizio nessuno vede un avversario (coppie che si vedono: %d)" % visti)
		var blu: Array = m.casse_carte.map(func(c: Vector2i) -> int: return _passi(b, m.partenze[0], c)); var rossi: Array = m.casse_carte.map(func(c: Vector2i) -> int: return _passi(b, m.partenze[1], c)); blu.sort(); rossi.sort()
		if not blu.is_empty(): _di(blu == rossi, false, "casse alla stessa distanza dalle due squadre: blu %s, rossi %s" % [blu, rossi])
	return male


## Libera, chiusa da due parti opposte, e senza un'altra strada vicina: chi ci si ferma blocca gli altri.
func _stretta(b: Board, c: Vector2i) -> bool:
	for d: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
		var n := Vector2i(d.y, d.x); if _chiuso(b, c, d) and _chiuso(b, c, -d) and not _chiuso(b, c, n) and not _chiuso(b, c, -n):
			var fermo: Dictionary[Vector2i, bool] = {c: true}; if not b.reachable(c + n, GIRO, fermo).has(c - n): return true
	return false


func _chiuso(b: Board, c: Vector2i, d: Vector2i) -> bool: return not b.is_walkable(c + d) or b.has_wall(c, c + d)


func _passi(b: Board, da: Array, a: Vector2i) -> int:
	var nessuno: Dictionary[Vector2i, bool] = {}; var r := b.reachable(a, 999, nessuno); var meglio := 999
	for d: Vector2i in Board.DIRS: if not b.is_walkable(a) and b.is_walkable(a + d) and not b.has_wall(a, a + d): meglio = mini(meglio, _passi(b, da, a + d) + 1)
	if b.is_walkable(a): for c: Vector2i in da: if r.has(c): meglio = mini(meglio, Board.path_to(c, r).size())
	return meglio


func _elenco(l: Array) -> String: return "" if l.is_empty() else ": " + " ".join(l.slice(0, 12).map(func(c: Vector2i) -> String: return "(%d,%d)" % [c.x, c.y])) + (" ..." if l.size() > 12 else "")
