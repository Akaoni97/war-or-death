class_name Aggiornamento
extends RefCounted
## Logica pura del launcher: parsing release GitHub, confronto versioni,
## installazione sicura dello zip con backup. Niente UI qui dentro:
## tutto testabile headless (tests/verifica_launcher.gd).

const NOME_ZIP := "WarOrDeath-windows.zip"
const NOME_EXE := "WarOrDeath.exe"
const NOME_VERSIONE := "versione.json"
## Componenti delta: la build e' divisa in pezzi con hash in versione.json.
## Il launcher scarica solo i pezzi cambiati; se qualcosa non torna,
## ripiega sullo zip completo (installa_zip qui sotto).
const COMPONENTI: Array[String] = [
	"WarOrDeath.exe",
	"WarOrDeath.pck",
	"WarOrDeath-audio.pck",
	"WarOrDeath-modelli.pck",
	"WarOrDeath-texture.pck",
]


static func analizza_release(testo_json: String) -> Dictionary:
	var dati: Variant = JSON.parse_string(testo_json)
	if typeof(dati) != TYPE_DICTIONARY:
		return {"ok": false, "errore": "Risposta di GitHub non leggibile."}
	var tag := String(dati.get("tag_name", "")).strip_edges()
	if tag == "":
		return {"ok": false, "errore": "Nessuna release pubblicata su GitHub, per ora."}
	var zip_url := ""
	var zip_size := 0
	var versione_url := ""
	var asset_url: Dictionary = {}
	var asset_size: Dictionary = {}
	var assets: Variant = dati.get("assets", [])
	if typeof(assets) == TYPE_ARRAY:
		for a in assets:
			if typeof(a) != TYPE_DICTIONARY:
				continue
			var nome := String(a.get("name", ""))
			asset_url[nome] = String(a.get("browser_download_url", ""))
			asset_size[nome] = int(a.get("size", 0))
			if nome == NOME_ZIP:
				zip_url = String(a.get("browser_download_url", ""))
				zip_size = int(a.get("size", 0))
			elif nome == NOME_VERSIONE:
				versione_url = String(a.get("browser_download_url", ""))
		if zip_url == "":
			for a in assets:
				if typeof(a) == TYPE_DICTIONARY and String(a.get("name", "")).ends_with("-windows.zip"):
					zip_url = String(a.get("browser_download_url", ""))
					zip_size = int(a.get("size", 0))
					break
	if zip_url == "":
		return {"ok": false, "errore": "La release %s non contiene %s." % [tag, NOME_ZIP]}
	return {
		"ok": true,
		"tag": tag,
		"nome": String(dati.get("name", tag)),
		"note": String(dati.get("body", "")).strip_edges(),
		"data": String(dati.get("published_at", "")),
		"zip_url": zip_url,
		"zip_size": zip_size,
		"versione_url": versione_url,
		"asset_url": asset_url,
		"asset_size": asset_size,
	}


## Numero ordinabile dal tag build-YYYYMMDD-HHMM; -1 se formato diverso.
static func numero_tag(tag: String) -> int:
	var pulito := tag.strip_edges().to_lower()
	if not pulito.begins_with("build-"):
		return -1
	var cifre := pulito.substr(6).replace("-", "")
	if cifre.length() != 12 or not cifre.is_valid_int():
		return -1
	return int(cifre)


## true se la release remota e' piu' nuova di quella installata.
## Mai downgrade: se il locale e' uguale o piu' nuovo, niente download.
static func e_piu_nuova(tag_remoto: String, tag_locale: String) -> bool:
	if tag_remoto == "":
		return false
	if tag_locale == "":
		return true
	var nr := numero_tag(tag_remoto)
	var nl := numero_tag(tag_locale)
	if nr >= 0 and nl >= 0:
		return nr > nl
	return tag_remoto != tag_locale


static func leggi_versione_locale(cartella_gioco: String) -> Dictionary:
	var percorso := cartella_gioco.path_join(NOME_VERSIONE)
	if not FileAccess.file_exists(percorso):
		return {}
	var f := FileAccess.open(percorso, FileAccess.READ)
	if f == null:
		return {}
	var dati: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return dati if typeof(dati) == TYPE_DICTIONARY else {}


static func gioco_presente(cartella_gioco: String) -> bool:
	return FileAccess.file_exists(cartella_gioco.path_join(NOME_EXE))


static func _rimuovi_ricorsivo(percorso: String) -> void:
	if FileAccess.file_exists(percorso):
		DirAccess.remove_absolute(percorso)
		return
	var d := DirAccess.open(percorso)
	if d == null:
		return
	d.list_dir_begin()
	var nome := d.get_next()
	while nome != "":
		if nome != "." and nome != "..":
			_rimuovi_ricorsivo(percorso.path_join(nome))
		nome = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(percorso)


## Estrae lo zip in una cartella di staging, verifica l'exe, poi scambia
## con la build attuale tenendo un backup finche' tutto e' andato bene.
## Se qualcosa fallisce, la build precedente resta (o viene ripristinata).
static func installa_zip(percorso_zip: String, cartella_gioco: String, versione: Dictionary) -> Dictionary:
	var staging := cartella_gioco.path_join(".nuova-build")
	var backup := cartella_gioco.path_join(".build-precedente")
	DirAccess.make_dir_recursive_absolute(cartella_gioco)
	_rimuovi_ricorsivo(staging)
	DirAccess.make_dir_recursive_absolute(staging)

	var lettore := ZIPReader.new()
	if lettore.open(percorso_zip) != OK:
		_rimuovi_ricorsivo(staging)
		return {"ok": false, "errore": "Il file scaricato non e' uno zip valido. La build precedente e' intatta."}
	var estratti := 0
	for nome in lettore.get_files():
		var pulito := nome.replace("\\", "/")
		if pulito.ends_with("/") or pulito.contains("..") or pulito.begins_with("/"):
			continue
		var destinazione := staging.path_join(pulito)
		DirAccess.make_dir_recursive_absolute(destinazione.get_base_dir())
		var f := FileAccess.open(destinazione, FileAccess.WRITE)
		if f == null:
			lettore.close()
			_rimuovi_ricorsivo(staging)
			return {"ok": false, "errore": "Non riesco a scrivere in %s. Controlla spazio e permessi." % destinazione}
		f.store_buffer(lettore.read_file(nome))
		f.close()
		estratti += 1
	lettore.close()
	if estratti == 0 or not FileAccess.file_exists(staging.path_join(NOME_EXE)):
		_rimuovi_ricorsivo(staging)
		return {"ok": false, "errore": "Lo zip non contiene %s. La build precedente e' intatta." % NOME_EXE}

	# Backup della build attuale (solo i file che verranno sostituiti).
	_rimuovi_ricorsivo(backup)
	DirAccess.make_dir_recursive_absolute(backup)
	var salvati: Array[String] = []
	var d := DirAccess.open(staging)
	d.list_dir_begin()
	var nome_file := d.get_next()
	var nuovi: Array[String] = []
	while nome_file != "":
		if nome_file != "." and nome_file != ".." and not d.current_is_dir():
			nuovi.append(nome_file)
		nome_file = d.get_next()
	d.list_dir_end()
	for n in nuovi:
		var attuale := cartella_gioco.path_join(n)
		if FileAccess.file_exists(attuale):
			if DirAccess.rename_absolute(attuale, backup.path_join(n)) == OK:
				salvati.append(n)

	# Sposta la nuova build al suo posto; in caso di errore, ripristina.
	for n in nuovi:
		if DirAccess.rename_absolute(staging.path_join(n), cartella_gioco.path_join(n)) != OK:
			for s in salvati:
				_rimuovi_ricorsivo(cartella_gioco.path_join(s))
				DirAccess.rename_absolute(backup.path_join(s), cartella_gioco.path_join(s))
			_rimuovi_ricorsivo(staging)
			_rimuovi_ricorsivo(backup)
			return {"ok": false, "errore": "Installazione interrotta a meta': ho ripristinato la build precedente."}
	_rimuovi_ricorsivo(staging)
	_rimuovi_ricorsivo(backup)

	var fv := FileAccess.open(cartella_gioco.path_join(NOME_VERSIONE), FileAccess.WRITE)
	if fv != null:
		fv.store_string(JSON.stringify(versione, "\t"))
		fv.close()
	return {"ok": true, "errore": ""}


static func formatta_mb(byte: int) -> String:
	if byte <= 0:
		return "?"
	return "%.1f MB" % (float(byte) / 1048576.0)


## Manifest componenti da versione.json della release.
## Ritorna [] se assente o non valido: il launcher usa lo zip completo.
static func analizza_manifest(testo_json: String) -> Array:
	var dati: Variant = JSON.parse_string(testo_json)
	if typeof(dati) != TYPE_DICTIONARY:
		return []
	var componenti: Variant = dati.get("componenti", [])
	if typeof(componenti) != TYPE_ARRAY or componenti.is_empty():
		return []
	var esito: Array = []
	for c in componenti:
		if typeof(c) != TYPE_DICTIONARY:
			return []
		var nome := String(c.get("nome", ""))
		var sha := String(c.get("sha256", "")).to_lower()
		if nome not in COMPONENTI or sha.length() != 64:
			return []
		esito.append({
			"nome": nome,
			"sha256": sha,
			"dimensione": int(c.get("dimensione", 0)),
			"zip_offset": int(c.get("zip_offset", -1)),
			"zip_dimensione": int(c.get("zip_dimensione", 0)),
			"zip_metodo": int(c.get("zip_metodo", 8)),
		})
	# Servono tutti i componenti, nessuno escluso.
	if esito.size() != COMPONENTI.size():
		return []
	return esito


static func sha256_file(percorso: String) -> String:
	var f := FileAccess.open(percorso, FileAccess.READ)
	if f == null:
		return ""
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	while not f.eof_reached():
		ctx.update(f.get_buffer(1048576))
	f.close()
	return ctx.finish().hex_encode()


## Quali componenti scaricare: quelli assenti o con hash diverso dal manifest.
## Ritorna {da_scaricare: [...], byte: totale da scaricare, byte_totali: build intera}.
static func piano_delta(manifest: Array, cartella_gioco: String) -> Dictionary:
	var da_scaricare: Array = []
	var byte := 0
	var byte_totali := 0
	for c in manifest:
		var scarico := int(c.get("zip_dimensione", 0))
		if scarico <= 0:
			scarico = int(c["dimensione"])
		byte_totali += scarico
		var locale := cartella_gioco.path_join(String(c["nome"]))
		if sha256_file(locale) != String(c["sha256"]):
			da_scaricare.append(c)
			byte += scarico
	return {"da_scaricare": da_scaricare, "byte": byte, "byte_totali": byte_totali}


## Installa componenti gia' scaricati in staging e verificati (hash ok):
## backup dei file sostituiti, scambio, ripristino in caso di errore.
static func installa_componenti(staging: String, cartella_gioco: String,
		nomi: Array, versione: Dictionary) -> Dictionary:
	var backup := cartella_gioco.path_join(".build-precedente")
	DirAccess.make_dir_recursive_absolute(cartella_gioco)
	_rimuovi_ricorsivo(backup)
	DirAccess.make_dir_recursive_absolute(backup)
	var salvati: Array[String] = []
	for n in nomi:
		var attuale := cartella_gioco.path_join(String(n))
		if FileAccess.file_exists(attuale):
			if DirAccess.rename_absolute(attuale, backup.path_join(String(n))) == OK:
				salvati.append(String(n))
	for n in nomi:
		if DirAccess.rename_absolute(staging.path_join(String(n)),
				cartella_gioco.path_join(String(n))) != OK:
			for s in salvati:
				_rimuovi_ricorsivo(cartella_gioco.path_join(s))
				DirAccess.rename_absolute(backup.path_join(s), cartella_gioco.path_join(s))
			_rimuovi_ricorsivo(backup)
			return {"ok": false, "errore": "Installazione interrotta a meta': ho ripristinato la build precedente."}
	_rimuovi_ricorsivo(backup)
	var fv := FileAccess.open(cartella_gioco.path_join(NOME_VERSIONE), FileAccess.WRITE)
	if fv != null:
		fv.store_string(JSON.stringify(versione, "\t"))
		fv.close()
	return {"ok": true, "errore": ""}
