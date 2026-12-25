extends SceneTree
## I versi dei morti: ogni file c'e e si apre, mai due volte di fila lo stesso, ogni razza ha il suo, le urla non coprono tutto.
var male := 0


func ok(cosa: String, bene: bool) -> void:
	print("  ", "OK  " if bene else "NO  ", cosa); if not bene: male += 1


func _init() -> void:
	var mancano: Array[String] = []; var ripete := 0; var usati := {}
	for v: String in VersiMorti.QUANTI:
		var prima := ""
		for i in 60:
			var n := VersiMorti.scegli(v); usati[n] = true; if n == prima and VersiMorti.QUANTI[v] > 1: ripete += 1
			prima = n
	for n: String in usati: var s := load(VersiMorti.DIR + n + ".ogg") as AudioStream; if s == null or s.get_length() < 0.2 or s.get_length() > 9.0: mancano.append(n)
	var tutti := 0
	for v: String in VersiMorti.QUANTI: tutti += VersiMorti.QUANTI[v]
	ok("tutti i %d versi si aprono e durano il giusto %s" % [tutti, mancano], mancano.is_empty() and usati.size() == tutti)
	ok("mai due volte di fila lo stesso", ripete == 0)
	ok("i nomi degli altri suoni restano i loro", not VersiMorti.e_un_verso("morti_cane_1") and not VersiMorti.e_un_verso("scavalca") and VersiMorti.e_un_verso("passo"))
	var P: Script = load("res://partita/partita_orda.gd"); var l: Dictionary = P.get_script_constant_map().LAMENTI; var ci := true
	for t: int in l: ci = ci and (VersiMorti.e_un_verso(l[t]) or ResourceLoader.exists(VersiMorti.DIR + l[t] + ".ogg"))
	ok("ogni razza con una voce sua ce l'ha davvero", ci and l.has(Zombie.Tipo.BESTIONE) and l.has(Zombie.Tipo.CANE))
	print("TUTTO BENE" if male == 0 else "MALE: %d" % male); quit(1 if male > 0 else 0)
