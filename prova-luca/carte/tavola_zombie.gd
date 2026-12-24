class_name TavolaZombie
extends TavolaCarte
## La mappa della SOPRAVVIVENZA ZOMBIE: come TavolaCarte, piu le finestre (vedi Finestre).
## Un bordo con la finestra resta tra i muri: ferma i passi e copre. Lo sguardo e i colpi ci passano; le mani, i morsi e gli scoppi solo se e rotta.

var finestre: Dictionary[Vector3i, int] = {}   # bordo -> Finestre.Stato
var _sguardo := false


## bordi: coppie di caselle, dalla mappa.
static func nuova(b: Board, bordi: Array) -> TavolaZombie:
	var t := TavolaZombie.new(b.size); var d := TavolaCarte.da(b)
	for campo in ["_crates", "_walls", "barili", "quadri", "quote", "ponti", "_salti", "feritoie", "rompibili"]: t.set(campo, d.get(campo))
	for x in bordi: t.metti_finestra(x[0], x[1])
	return t


func metti_finestra(a: Vector2i, b: Vector2i, stato := Finestre.Stato.INTERA) -> void: add_wall(a, b); finestre[_edge(a, b)] = stato


## -1 se tra le due caselle non c'e una finestra.
func finestra(a: Vector2i, b: Vector2i) -> int: return finestre.get(_edge(a, b), -1) if (a - b).length_squared() == 1 else -1


func has_wall(a: Vector2i, b: Vector2i) -> bool:
	var k := _edge(a, b)
	if not _walls.has(k): return false
	if not (_sguardo or _mani) or not finestre.has(k) or barricate.has(k): return true
	return _mani and not Finestre.aperta(finestre[k])


func has_line_of_sight(from: Vector2i, to: Vector2i) -> bool:
	_sguardo = true; var ok := super(from, to); _sguardo = false; return ok


## I due lati di un bordo.
static func lati(k: Vector3i) -> Array[Vector2i]: var a := Vector2i(k.x, k.y); return [a, a + (Vector2i.RIGHT if k.z == 0 else Vector2i.DOWN)]


## Le finestre che la linea da qui a li attraversa. Per uno spigolo passa dal lato che ne ha meno.
func finestre_tra(from: Vector2i, to: Vector2i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []; var delta := (to - from).abs(); var passo := (to - from).sign(); var c := from; var fatti := Vector2i.ZERO
	while c != to:
		var lato := (1 + 2 * fatti.x) * delta.y - (1 + 2 * fatti.y) * delta.x
		var strade := []
		if lato <= 0: strade.append([c, c + Vector2i(passo.x, 0)])
		if lato >= 0: strade.append([c, c + Vector2i(0, passo.y)])
		if lato == 0: for s in strade: s.append(c + passo)
		var meglio: Array[Vector3i] = []; var trovata := false
		for s: Array in strade:
			var vetri: Array[Vector3i] = []; var libera_ := true
			for i in s.size() - 1:
				var k := _edge(s[i], s[i + 1])
				if finestre.has(k): vetri.append(k)
				elif _walls.has(k): libera_ = false
			if libera_ and (not trovata or vetri.size() < meglio.size()): meglio = vetri; trovata = true
		out.append_array(meglio); var n: Vector2i = strade[0][-1]; fatti += (n - c).abs(); c = n
	return out


# --- inchiodare le assi su una finestra: la carta Barricata, come su una porta

func varco(a: Vector2i, b: Vector2i, largo: int) -> Array:
	if finestra(a, b) < 0: return super(a, b, largo)
	return [[a, b]] if is_walkable(a) and is_walkable(b) and barricata(a, b).is_empty() else []


## Tolte le assi, sotto c'e ancora la finestra.
func libera(bordi: Array) -> void:
	super(bordi)
	for b in bordi: if finestra(b[0], b[1]) >= 0: add_wall(b[0], b[1])


# --- la strada dei morti: porte o finestre, per loro e uguale

## Quanto e lontana ogni casella dalla piu vicina delle mete, per chi le finestre le rompe. Una finestra vale piu passi (Finestre.PESO).
func passi_dei_morti(mete: Array[Vector2i]) -> Dictionary[Vector2i, int]:
	var out: Dictionary[Vector2i, int] = {}; var file: Dictionary[int, Array] = {0: []}; var giro := 0; var ultimo := 0
	for m in mete: out[m] = 0; file[0].append(m)
	while giro <= ultimo:
		for c: Vector2i in file.get(giro, []):
			if out[c] < giro: continue
			for d in DIRS:
				var n := c + d
				if not is_walkable(n): continue
				var k := _edge(c, n); var v := giro + 1
				if _walls.has(k):
					if not finestre.has(k) or barricate.has(k): continue
					v += Finestre.PESO[finestre[k]]
				if out.get(n, 9999) <= v: continue
				out[n] = v; ultimo = maxi(ultimo, v)
				if not file.has(v): file[v] = []
				file[v].append(n)
		giro += 1
	return out
