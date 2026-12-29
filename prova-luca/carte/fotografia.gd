class_name Fotografia
## Una partita intera in un pacchetto di dati, e ritorno: tutto quello che sanno le regole, dadi compresi. La usa la campagna zombie per salvare a ogni ondata.
## Copia da sola ogni variabile di battaglia, tavola, unita, computer e cronaca: una variabile nuova nelle regole entra nel salvataggio senza toccare questo file, e una che manca in un salvataggio vecchio resta com'e a inizio mappa.
## Due voci che erano lo stesso elenco restano lo stesso elenco (l'arma in mano e quella nello zaino): per questo gli elenchi stanno in `nodi` e il resto li cita per numero.
##
## Come si scrive un valore: numeri, scritte e caselle cosi come sono; [N, i] elenco o dizionario; [U, id] unita; [D, seme, stato] dado; [X] non si salva.

const FORMATO := 1
enum {N, U, D, X}

var nodi: Array = []
var saltati: Array[String] = []                # cose che non si possono salvare: la prova vuole che resti vuoto
var _gia := {}                                 # impronta -> [[elenco, numero]]
var _fatti: Array = []                         # rileggendo: numero -> elenco vero
var _unita: Array[Unit] = []


static func scatta(b: Battle, altri: Array = []) -> Dictionary:
	var f := Fotografia.new(); var unita := []
	for u in b.units: unita.append([u.get_script().resource_path, u.id, u.team, int(u.role), u.cell, f._campi(u)])
	var tavola := f._campi(b.board); var regole := f._campi(b, ["board", "units"]); var resto := altri.map(func(o: Object) -> Dictionary: return f._campi(o) if o != null else {})
	return {formato = FORMATO, unita = unita, tavola = tavola, regole = regole, altri = resto, nodi = f.nodi, saltati = f.saltati}


## Si puo rimettere su questa partita? Stessa mappa, stesso formato, e la squadra c'e.
static func buona(b: Battle, foto: Dictionary) -> bool:
	if foto.get("formato") != FORMATO or not foto.get("unita") is Array or not foto.get("nodi") is Array or not foto.get("tavola") is Dictionary or not foto.get("regole") is Dictionary: return false
	return foto.tavola.get("size") == b.board.size and foto.unita.size() >= Battle.IN_SQUADRA and foto.unita.all(func(u: Array) -> bool: return u.size() == 6 and ResourceLoader.exists(u[0]))


## b e una partita appena cominciata sulla stessa mappa: da qui in poi e quella della foto.
static func rimetti(b: Battle, foto: Dictionary, altri: Array = []) -> bool:
	if not buona(b, foto): return false
	var f := Fotografia.new(); f.nodi = foto.nodi; f._fatti.resize(f.nodi.size())
	for q: Array in foto.unita:
		var i := f._unita.size(); var u: Unit = b.units[i] if i < b.units.size() and b.units[i].get_script().resource_path == q[0] else null
		if u == null: u = load(q[0]).new(q[1], 0, q[4]) if q[0] == "res://carte/unita_zombie.gd" else load(q[0]).new(q[1], q[2], q[3], q[4])
		f._unita.append(u)
	b.units.assign(f._unita)
	for i in f._unita.size(): f._rimette(f._unita[i], foto.unita[i][5])
	f._rimette(b.board, foto.tavola); f._rimette(b, foto.regole)
	for i in mini(altri.size(), foto.get("altri", []).size()): if altri[i] != null: f._rimette(altri[i], foto.altri[i])
	return true


# --- scrivere

func _campi(o: Object, senza: Array = []) -> Dictionary:
	var out := {}
	for p in o.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.name not in senza:
			out[p.name] = _scrive(o.get(p.name), "%s.%s" % [o.get_script().resource_path.get_file(), p.name])
	return out


func _scrive(v: Variant, dove: String) -> Variant:
	if v is Array or v is Dictionary:
		var h: int = v.hash()
		for g: Array in _gia.get(h, []): if is_same(g[0], v): return [N, g[1]]
		var i := nodi.size(); nodi.append(null)
		if not v.is_read_only():               # le tabelle delle regole non cambiano mai: chi le condivide non importa
			if not _gia.has(h): _gia[h] = []
			_gia[h].append([v, i])
		if v is Array: nodi[i] = [_tipo(v.get_typed_builtin(), v.get_typed_class_name(), v.get_typed_script()), v.map(func(x: Variant) -> Variant: return _scrive(x, dove))]
		else: nodi[i] = [_tipo(v.get_typed_key_builtin(), v.get_typed_key_class_name(), v.get_typed_key_script()), _tipo(v.get_typed_value_builtin(), v.get_typed_value_class_name(), v.get_typed_value_script()), v.keys().map(func(x: Variant) -> Variant: return _scrive(x, dove)), v.values().map(func(x: Variant) -> Variant: return _scrive(x, dove))]
		return [N, i]
	if v is Unit: return [U, v.id]
	if v is RandomNumberGenerator: return [D, v.seed, v.state]
	if v is Object or v is Callable or v is Signal or v is RID: saltati.append(dove); return [X]
	return v


static func _tipo(t: int, classe: StringName, copione: Variant) -> Array: return [t, str(classe), copione.resource_path if copione != null else ""]


# --- rileggere

func _rimette(o: Object, campi: Dictionary) -> void:
	for nome: String in campi:
		var c: Variant = campi[nome]
		if not nome in o or c is Array and c[0] == X: continue
		var v: Variant = _legge(c); var ora: Variant = o.get(nome)
		if v is Array and ora is Array and not ora.is_same_typed(v) or v is Dictionary and ora is Dictionary and not ora.is_same_typed(v): var n: Variant = ora.duplicate(); n.clear(); n.assign(v); v = n   # in questa versione l'elenco e di un altro tipo
		o.set(nome, v)


func _legge(c: Variant) -> Variant:
	if not c is Array: return c
	match int(c[0]):
		U: return _unita[c[1]]
		D: var r := RandomNumberGenerator.new(); r.seed = c[1]; r.state = c[2]; return r
		N: return _elenco(c[1])
	return null


func _elenco(i: int) -> Variant:
	if _fatti[i] != null: return _fatti[i]
	var n: Array = nodi[i]
	if n.size() == 2:
		var a := Array([], n[0][0], StringName(n[0][1]), _copione(n[0][2])); _fatti[i] = a
		for x: Variant in n[1]: a.append(_legge(x))
		return a
	var d := Dictionary({}, n[0][0], StringName(n[0][1]), _copione(n[0][2]), n[1][0], StringName(n[1][1]), _copione(n[1][2])); _fatti[i] = d
	for k in n[2].size(): d[_legge(n[2][k])] = _legge(n[3][k])
	return d


static func _copione(p: String) -> Variant: return load(p) if p != "" else null
