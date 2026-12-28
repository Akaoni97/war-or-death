class_name Filmato
## Il montaggio della Modalita video. Una ripresa e una fila di fotogrammi gia compressi ([lunghezza][jpeg]...) piu il numero del primo;
## il suono sta nel file scritto da Godot (--write-movie), un pezzo per ogni fotogramma del gioco. Qui si mettono insieme in un AVI, senza ricomprimere niente.

const FPS := 60
const CAMPIONI := 48000
const MASSIMO := 1900 * 1024 * 1024     # oltre, molti programmi non aprono piu un AVI: si continua in un secondo file


## Dove stanno i pezzi di suono dentro il file di Godot: [posizione, byte], uno per fotogramma. Va bene anche un file rimasto a meta.
static func suono(percorso: String) -> Array[Vector2i]:
	var r: Array[Vector2i] = []; var f := FileAccess.open(percorso, FileAccess.READ)
	if f == null: return r
	var testa := f.get_buffer(4096); var p := -1
	for i in testa.size() - 4: if testa[i] == 0x6D and testa.slice(i, i + 4).get_string_from_ascii() == "movi": p = i + 4; break
	if p < 0: return r
	var fine := f.get_length()
	while p + 8 <= fine:
		f.seek(p); var nome := f.get_buffer(4).get_string_from_ascii(); var n := f.get_32()
		if nome not in ["00db", "00dc", "01wb"] or p + 8 + n > fine: break
		if nome == "01wb": r.append(Vector2i(p + 8, n))
		p += 8 + n
		if n % 2 == 1 and p < fine: f.seek(p); if f.get_8() == 0: p += 1      # il pareggio, se c'e
	return r


## Godot scrive le misure nell'intestazione solo alla fine: finche sono a zero sta ancora registrando.
static func chiuso(percorso: String) -> bool:
	var f := FileAccess.open(percorso, FileAccess.READ)
	if f == null or f.get_length() < 400: return false
	f.seek(4); return f.get_32() > 0


## Scrive il filmato e dice i file fatti. avanza(da 0 a 1) si chiama ogni tanto.
static func monta(grezzo: String, inizio: int, misura: Vector2i, audio: String, uscita: String, avanza := Callable()) -> PackedStringArray:
	var fatti := PackedStringArray(); var v := FileAccess.open(grezzo, FileAccess.READ)
	if v == null: return fatti
	var pezzi := suono(audio); var a := FileAccess.open(audio, FileAccess.READ); var tot := v.get_length(); var n := 0; var parte := 0
	while v.get_position() + 4 <= tot:
		parte += 1; var nome := uscita + ("" if parte == 1 else "_parte%d" % parte) + ".avi"; var f := FileAccess.open(nome, FileAccess.WRITE)
		if f == null: return fatti
		_testa(f, misura, 0, 0, 0); var indice: Array[Vector3i] = []; var qui := 0; var suonati := 0; var lungo := 0; var movi := f.get_position() - 4
		while v.get_position() + 4 <= tot and f.get_position() < MASSIMO:
			var m := v.get_32()
			if m <= 0 or v.get_position() + m > tot: v.seek(tot); break      # l'ultimo fotogramma non era finito
			indice.append(Vector3i(0, f.get_position() - movi, m)); f.store_buffer("00dc".to_ascii_buffer()); f.store_32(m); f.store_buffer(v.get_buffer(m)); lungo = maxi(lungo, m)
			if m % 2 == 1: f.store_8(0)
			var i := inizio + n; var s := PackedByteArray()
			if a != null and i < pezzi.size(): a.seek(pezzi[i].x); s = a.get_buffer(pezzi[i].y)
			else: s.resize(CAMPIONI / FPS * 4)
			indice.append(Vector3i(1, f.get_position() - movi, s.size())); f.store_buffer("01wb".to_ascii_buffer()); f.store_32(s.size()); f.store_buffer(s); suonati += s.size() / 4
			n += 1; qui += 1
			if n % 30 == 0 and avanza.is_valid(): await avanza.call(float(v.get_position()) / tot)
		var fine_movi := f.get_position(); f.store_buffer("idx1".to_ascii_buffer()); f.store_32(indice.size() * 16)
		for x in indice: f.store_buffer(("01wb" if x.x == 1 else "00dc").to_ascii_buffer()); f.store_32(16); f.store_32(x.y); f.store_32(x.z)
		var fine := f.get_position(); f.seek(0); _testa(f, misura, qui, suonati, lungo, fine - 8, fine_movi - movi); f.close()
		if qui == 0: DirAccess.remove_absolute(nome)
		else: fatti.append(nome)
	return fatti


static func _testa(f: FileAccess, m: Vector2i, quadri: int, campioni: int, lungo: int, riff := 0, movi := 0) -> void:
	var t := func(s: String) -> void: f.store_buffer(s.to_ascii_buffer())
	var n := func(l: Array) -> void: for x: int in l: f.store_32(x)
	t.call("RIFF"); n.call([riff]); t.call("AVI LIST"); n.call([4 + 64 + 8 + 4 + 64 + 48 + 8 + 4 + 64 + 24]); t.call("hdrlavih")
	n.call([56, 1000000 / FPS, lungo * FPS, 0, 0x110, quadri, 0, 2, lungo, m.x, m.y, 0, 0, 0, 0])      # 0x110: c'e l'indice, suono e video alternati
	t.call("LIST"); n.call([4 + 64 + 48]); t.call("strlstrh"); n.call([56]); t.call("vidsMJPG"); n.call([0, 0, 0, 1, FPS, 0, quadri, lungo, 0xFFFFFFFF, 0]); for x: int in [0, 0, m.x, m.y]: f.store_16(x)
	t.call("strf"); n.call([40, 40, m.x, m.y]); f.store_16(1); f.store_16(24); t.call("MJPG"); n.call([m.x * m.y * 3, 0, 0, 0, 0])
	t.call("LIST"); n.call([4 + 64 + 24]); t.call("strlstrh"); n.call([56]); t.call("auds"); n.call([0, 0, 0, 0, 4, CAMPIONI * 4, 0, campioni, CAMPIONI / FPS * 4, 0xFFFFFFFF, 4, 0, 0])
	t.call("strf"); n.call([16]); f.store_16(1); f.store_16(2); n.call([CAMPIONI, CAMPIONI * 4]); f.store_16(4); f.store_16(16)
	t.call("LIST"); n.call([movi]); t.call("movi")
