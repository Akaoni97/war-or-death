extends SceneTree
## La Modalita video: il montaggio (immagini, suono allineato, indice), le riprese lasciate a meta e il pannello in Impostazioni.
var bad := 0
func ok(n: String, v: bool) -> void:
	print("OK      " if v else "ERRORE  ", n)
	if not v: bad += 1
func _init() -> void: _tutte.call_deferred()


## Un file come lo scrive Godot: n fotogrammi, e nel pezzo di suono numero i tutti i campioni valgono i.
func _suono(p: String, n: int, chiuso := true) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE); f.store_buffer("RIFF".to_ascii_buffer()); f.store_32(1000 if chiuso else 0); f.store_buffer("AVI LISTxxxxmovi".to_ascii_buffer())
	for i in n:
		f.store_buffer("00db".to_ascii_buffer()); f.store_32(6); f.store_buffer(PackedByteArray([1, 2, 3, 4, 5, 6])); f.store_buffer("01wb".to_ascii_buffer()); f.store_32(3200)
		var s := PackedByteArray(); s.resize(3200); for k in 1600: s.encode_s16(k * 2, i)
		f.store_buffer(s)
	f.store_buffer("idx1".to_ascii_buffer()); f.store_32(0); f.close()


func _presa(c: String, n: int, quanti: int, inizio: int, tronca := false) -> void:
	var f := FileAccess.open(c.path_join("presa_%d.grz" % n), FileAccess.WRITE)
	for i in quanti: var img := Image.create(64, 96, false, Image.FORMAT_RGB8); img.fill(Color(i / 20.0, 0.2, 0.4)); var j := img.save_jpg_to_buffer(0.9); f.store_32(j.size()); f.store_buffer(j)
	if tronca: f.store_32(5000); f.store_8(1)
	f.close(); f = FileAccess.open(c.path_join("presa_%d.json" % n), FileAccess.WRITE); f.store_string(JSON.stringify({inizio = inizio, l = 64, a = 96})); f.close()


func _tutte() -> void:
	Impostazioni.percorso = "user://prova_video_imp.cfg"; await process_frame; var c := "user://prova_video"; DirAccess.make_dir_recursive_absolute(c)
	_suono(c + "/suono.avi", 40); _presa(c, 1, 12, 7, true); _presa(c, 2, 5, 38)
	ok("trova un pezzo di suono per fotogramma", Filmato.suono(c + "/suono.avi").size() == 40); ok("capisce se Godot ha finito di scrivere", Filmato.chiuso(c + "/suono.avi"))
	_suono(c + "/meta.avi", 3, false); ok("e se invece sta ancora scrivendo", not Filmato.chiuso(c + "/meta.avi") and Filmato.suono(c + "/meta.avi").size() == 3)
	var l := Montaggio.riprese(c); ok("trova le due riprese in ordine", l.size() == 2 and l[0][0] == 1 and l[1][1] == 38 and l[0][2] == Vector2i(64, 96))
	var fatti: PackedStringArray = await Filmato.monta(c + "/presa_1.grz", 7, Vector2i(64, 96), c + "/suono.avi", c + "/uno"); ok("fa un file solo", fatti.size() == 1)
	var b := FileAccess.get_file_as_bytes(fatti[0]); ok("la misura scritta nel file e giusta", b.decode_u32(4) == b.size() - 8 and b.decode_u32(48) == 12)
	var movi := -1; for i in 1000: if b.slice(i, i + 4).get_string_from_ascii() == "movi": movi = i; break
	var idx := movi - 4 + 4 + b.decode_u32(movi - 4); ok("l'indice sta dove dice il file", b.slice(idx, idx + 4).get_string_from_ascii() == "idx1" and b.decode_u32(idx + 4) == 24 * 16)
	var bene := true; var suona := true
	for i in 12:
		var v := idx + 8 + i * 32; var p := movi + b.decode_u32(v + 8) + 8; var img := Image.new(); bene = bene and img.load_jpg_from_buffer(b.slice(p, p + b.decode_u32(v + 12))) == OK and img.get_size() == Vector2i(64, 96) and absf(img.get_pixel(30, 40).r - i / 20.0) < 0.03
		p = movi + b.decode_u32(v + 24) + 8; suona = suona and b.decode_u32(v + 28) == 3200 and b.decode_s16(p + 100) == 7 + i
	ok("ogni fotogramma e al suo posto", bene); ok("ogni pezzo di suono e quello del suo fotogramma", suona)
	fatti = await Filmato.monta(c + "/presa_2.grz", 38, Vector2i(64, 96), c + "/suono.avi", c + "/due"); ok("se il suono finisce prima il filmato c'e lo stesso, muto", fatti.size() == 1 and FileAccess.get_file_as_bytes(fatti[0]).decode_u32(48) == 5)
	Montaggio.butta(c); ok("dopo il montaggio via i pezzi, non i filmati", not FileAccess.file_exists(c + "/suono.avi") and not FileAccess.file_exists(c + "/presa_1.grz") and FileAccess.file_exists(c + "/uno.avi"))
	for f in DirAccess.get_files_at(c): DirAccess.remove_absolute(c.path_join(f))
	DirAccess.remove_absolute(c)
	ok("in una partita normale e spenta", not ModoVideo.attivo() and ModoVideo.uscita().is_absolute_path())
	var imp := Impostazioni.new(); root.add_child(imp); imp.apri(); await process_frame; imp._voci.video.pressed.emit(); await process_frame
	ok("si apre da Impostazioni", imp.video.visible and imp.video.formati[0].button_pressed and imp.video.qualita[0].button_pressed and not imp.video.via.disabled)
	imp.video.formati[2].pressed.emit(); imp.video.qualita[1].pressed.emit(); ok("si sceglie formato e qualita", imp.video.formato == 2 and not imp.video.alta and imp.video.formati[2].button_pressed and not imp.video.formati[0].button_pressed)
	imp.video.chiudi(); ok("e si torna indietro", imp.visible and not imp.video.visible); imp.free()
	DirAccess.remove_absolute(Impostazioni.percorso); print("Errori: %d" % bad); quit(1 if bad > 0 else 0)
