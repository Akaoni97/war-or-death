extends SceneTree
## godot --headless --path . -s res://tests/prova_rete_attesa.gd
## Se il computer del compagno e piu svelto, la sua mossa arriva mentre chi ospita sta ancora facendo vedere quella di prima: aspetta, non viene rifiutata.
var bad := 0
var tocca_a := 0
var impegnato := true
var fatte: Array = []

func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n); if not v: bad += 1

func _init() -> void: _run()

func _run() -> void:
	await process_frame; var r: Node = root.get_node("ReteOnline")
	r.host = true; r.avviata = true; r.connesso = true; r.valida = func(_a: Dictionary, chi: int) -> bool: return chi == tocca_a
	r.occupata = func() -> bool: return impegnato
	r.conferma.connect(func(_s: int, chi: int, a: Dictionary) -> void: fatte.append([chi, a.type]))
	r._processa_intento(1, {type = "move"}); ok("arriva presto: non passa e aspetta", fatte.is_empty() and not r._in_attesa.is_empty())
	tocca_a = 1; impegnato = false; r.riprendi_attesa(); ok("finita quella di prima, passa una volta sola", fatte == [[1, "move"]] and r._in_attesa.is_empty())
	r.riprendi_attesa(); ok("e non si ripete", fatte.size() == 1)
	tocca_a = 0; r._processa_intento(1, {type = "move"}); ok("se non tocca a lui e nessuno e impegnato, viene rifiutata", fatte.size() == 1 and r._in_attesa.is_empty())
	impegnato = true; r._processa_intento(1, {type = "move"}); impegnato = false; r.riprendi_attesa(); ok("se alla fine non tocca a lui, viene rifiutata lo stesso", fatte.size() == 1 and r._in_attesa.is_empty())
	r._processa_intento(0, {type = "guard"}); ok("chi ospita gioca come prima", fatte.size() == 2)
	r.valida = Callable(); r.occupata = Callable(); r.chiudi(); print("ERRORI ", bad); quit(bad)
