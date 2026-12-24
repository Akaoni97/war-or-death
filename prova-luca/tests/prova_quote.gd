extends SceneTree
## godot --headless --path . -s res://tests/prova_quote.gd
## I piani alti: si sale solo dalle scale, si vede con l'altezza vera, dall'alto si tira meglio. Le mappe in piano restano identiche.
var bad := 0

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1

func _init() -> void:
	_banco(); _feritoia(); _trincea(); _simmetria(MappaFavela.new()); _simmetria(MappaTrincee.new()); _simmetria(MappaOspedale.new()); _in_piano(); print("ERRORI ", bad); quit(bad)

func _v(x: int, y: int) -> Vector2i: return Vector2i(x, y)

## Una strada lunga 14 con un tetto (caselle 4-6), la sua scala (3) e una passerella (7-8) su un secondo tetto (9-10).
func _prova() -> TavolaCarte:
	var b := Board.new(_v(14, 3))
	for y in 3: for x in [4, 5, 6, 9, 10]: b.quote[_v(x, y)] = 2
	b.quote[_v(3, 1)] = 1; for x in [7, 8]: b.quote[_v(x, 1)] = 2; b.ponti[_v(x, 1)] = true
	b.chiudi_salti(); return TavolaCarte.da(b)

func _banco() -> void:
	var b := _prova(); var vie := b.reachable(_v(2, 0), 9, {} as Dictionary[Vector2i, bool])
	ok("sul tetto si sale solo dalla scala", b.has_wall(_v(3, 0), _v(4, 0)) and not b.has_wall(_v(3, 1), _v(4, 1)) and not b.has_wall(_v(2, 1), _v(3, 1)) and vie.has(_v(4, 0)))
	ok("la passerella collega i tetti e non si sale da sotto", vie.has(_v(9, 1)) and b.has_wall(_v(7, 0), _v(7, 1)))
	ok("il tetto copre la vista tra le due strade", not b.has_line_of_sight(_v(1, 0), _v(12, 0)) and not b.has_line_of_sight(_v(2, 0), _v(7, 0)))
	ok("sotto la passerella si vede", b.has_line_of_sight(_v(7, 0), _v(7, 2)) and b.has_line_of_sight(_v(8, 2), _v(8, 0)))
	ok("dal bordo del tetto si vede giu, anche sotto", b.has_line_of_sight(_v(6, 0), _v(12, 0)) == false and b.has_line_of_sight(_v(4, 0), _v(3, 0)) and b.has_line_of_sight(_v(4, 0), _v(0, 0)))
	ok("dal fondo del tetto non si vede sotto la grondaia", not b.has_line_of_sight(_v(6, 0), _v(3, 0)) and b.has_line_of_sight(_v(6, 0), _v(0, 0)))
	ok("dall'alto un passo in piu", b.a_gittata(_v(4, 0), _v(0, 0), 3) and not b.a_gittata(_v(0, 0), _v(4, 0), 3))
	ok("chi sta sul bordo e coperto da sotto, e non copre chi sta sotto", b.is_covered(_v(4, 0), _v(0, 0)) and not b.is_covered(_v(1, 0), _v(4, 0)))
	b._crates[_v(2, 0)] = true
	ok("una cassa ripara dalla strada ma non dal tetto", b.is_covered(_v(1, 0), _v(3, 0)) and not b.is_covered(_v(1, 0), _v(4, 0)) and b.ripari(_v(1, 0), _v(4, 0)).is_empty())
	ok("niente mani tra un piano e l'altro, ma dalle scale si", not b.muri_liberi(_v(3, 0), _v(4, 0)) and b.muri_liberi(_v(3, 1), _v(4, 1)))
	b.add_wall(_v(0, 2), _v(1, 2)); ok("dal tetto si guarda oltre un muro lontano, dalla strada no", b.has_line_of_sight(_v(4, 2), _v(0, 2)) == b.has_line_of_sight(_v(0, 2), _v(4, 2)) and not b.has_line_of_sight(_v(2, 2), _v(0, 2)))

## Muro con la feritoia: si vede e si spara, ripara tutti e due, ma non si passa e le mani non ci arrivano.
func _feritoia() -> void:
	var b := Board.new(_v(8, 3)); b.quote[_v(7, 0)] = 0; b.add_feritoia(_v(3, 1), _v(4, 1)); b.add_wall(_v(3, 0), _v(4, 0)); b.add_wall(_v(3, 2), _v(4, 2)); var t := TavolaCarte.da(b)
	ok("dalla feritoia si vede e non si passa", t.has_line_of_sight(_v(1, 1), _v(6, 1)) and t.has_wall(_v(3, 1), _v(4, 1)) and not t.has_line_of_sight(_v(1, 0), _v(6, 0)))
	ok("ripara chi ci sta dietro", t.is_covered(_v(3, 1), _v(6, 1)) and t.is_covered(_v(4, 1), _v(1, 1)) and not t.is_covered(_v(1, 1), _v(6, 1)))
	ok("niente mani attraverso la feritoia", not t.muri_liberi(_v(3, 1), _v(4, 1)) and t.has_line_of_sight(_v(3, 1), _v(4, 1)))

## Terreno a 2 con una trincea a 1 in mezzo (x 4), una collina a 4 (x 9-10).
func _trincea() -> void:
	var b := Board.new(_v(12, 3))
	for y in 3: for x in 12: b.quote[_v(x, y)] = 1 if x == 4 else (4 if x >= 9 else 2)
	for y in 3: for x in [3, 5]: b.add_salto(_v(4, y), _v(x, y))
	b.chiudi_salti(); var t := TavolaCarte.da(b)
	ok("dalla trincea si vede e si spara", t.has_line_of_sight(_v(4, 1), _v(7, 1)) and t.has_line_of_sight(_v(7, 1), _v(4, 1)))
	ok("la trincea copre da chi sta sul terreno, non da chi sta in cima", t.is_covered(_v(4, 1), _v(7, 1)) and not t.is_covered(_v(4, 1), _v(9, 1)))
	ok("dal terreno alla trincea non e tiro dall'alto, dalla cima si", not t.dall_alto(_v(7, 1), _v(4, 1)) and t.dall_alto(_v(9, 1), _v(4, 1)))

func _simmetria(m: Mappa) -> void:
	m.build_rules(); var b := m.board; var ok2 := true; var uguale := true; var n := 0
	for i in b.size.x * b.size.y: for j in i:
		var p := _v(i % b.size.x, i / b.size.x); var q := _v(j % b.size.x, j / b.size.x); var v := b.has_line_of_sight(p, q); n += int(v)
		ok2 = ok2 and v == b.has_line_of_sight(q, p); uguale = uguale and v == b.has_line_of_sight(m._specchio(p), m._specchio(q))
	ok("se io vedo te, tu vedi me (%s, %d coppie)" % [m.nome, n], ok2); ok("la vista e uguale per le due squadre: " + m.nome, uguale); m.free()

func _in_piano() -> void:
	for id in ["magazzino", "supermercato", "uffici"]:
		var m := SelezioneMappa.nuova(id); m.build_rules(); ok("%s resta in piano" % id, m.board.quote.is_empty() and m.board._salti.is_empty() and Mappa.at(_v(3, 3)).y == 0.0); m.free()
