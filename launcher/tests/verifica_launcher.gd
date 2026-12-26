extends SceneTree
## Verifica headless logica launcher: parsing release, confronto versioni,
## installazione zip con backup/ripristino. Esegui:
## godot --headless --path launcher --script tests/verifica_launcher.gd

const Agg := preload("res://scripts/aggiornamento.gd")

var _falliti := 0


func _check(nome: String, cond: bool) -> void:
	print(("OK   " if cond else "FAIL ") + nome)
	if not cond:
		_falliti += 1


func _scrivi(percorso: String, contenuto: String) -> void:
	DirAccess.make_dir_recursive_absolute(percorso.get_base_dir())
	var f := FileAccess.open(percorso, FileAccess.WRITE)
	f.store_string(contenuto)
	f.close()


func _leggi(percorso: String) -> String:
	var f := FileAccess.open(percorso, FileAccess.READ)
	if f == null:
		return ""
	var t := f.get_as_text()
	f.close()
	return t


func _zip_di_prova(percorso: String, exe_contenuto: String) -> void:
	var p := ZIPPacker.new()
	p.open(percorso)
	p.start_file("WarOrDeath.exe")
	p.write_file(exe_contenuto.to_utf8_buffer())
	p.close_file()
	p.start_file("WarOrDeath.pck")
	p.write_file("pck-di-prova".to_utf8_buffer())
	p.close_file()
	p.close()


func _init() -> void:
	# Parsing release GitHub (fixture).
	var fixture := JSON.stringify({
		"tag_name": "build-20261222-0108",
		"name": "WAR OR DEATH build-20261222-0108",
		"body": "Menu e musica.",
		"published_at": "2026-12-22T00:08:00Z",
		"assets": [
			{"name": "versione.json", "browser_download_url": "https://example.invalid/versione.json", "size": 200},
			{"name": "WarOrDeath-windows.zip", "browser_download_url": "https://example.invalid/WarOrDeath-windows.zip", "size": 39600000},
		],
	})
	var r: Dictionary = Agg.analizza_release(fixture)
	_check("parsing release ok", r.get("ok", false))
	_check("tag letto", r.get("tag", "") == "build-20261222-0108")
	_check("asset zip scelto", String(r.get("zip_url", "")).ends_with("WarOrDeath-windows.zip"))
	_check("dimensione zip", int(r.get("zip_size", 0)) == 39600000)
	_check("release senza zip rifiutata",
		not Agg.analizza_release('{"tag_name":"build-20261222-0108","assets":[]}').get("ok", true))
	_check("json rotto rifiutato", not Agg.analizza_release("non json").get("ok", true))

	# Confronto versioni: mai downgrade.
	_check("piu nuova scarica", Agg.e_piu_nuova("build-20261222-0108", "build-20261221-2330"))
	_check("uguale non scarica", not Agg.e_piu_nuova("build-20261222-0108", "build-20261222-0108"))
	_check("vecchia non scarica (no downgrade)", not Agg.e_piu_nuova("build-20261221-2330", "build-20261222-0108"))
	_check("prima installazione scarica", Agg.e_piu_nuova("build-20261222-0108", ""))

	# Installazione zip con sostituzione e backup.
	var base := OS.get_cache_dir().path_join("wod-launcher-verifica")
	var gioco := base.path_join("gioco")
	Agg._rimuovi_ricorsivo(base)
	DirAccess.make_dir_recursive_absolute(gioco)
	_scrivi(gioco.path_join("WarOrDeath.exe"), "EXE-VECCHIO")
	_scrivi(gioco.path_join("versione.json"), '{"tag":"build-20261221-2330"}')
	var zip := base.path_join("build.zip")
	_zip_di_prova(zip, "EXE-NUOVO")
	var esito: Dictionary = Agg.installa_zip(zip, gioco,
		{"tag": "build-20261222-0108", "nome": "prova", "data": "", "note": ""})
	_check("installazione ok", esito.get("ok", false))
	_check("exe sostituito", _leggi(gioco.path_join("WarOrDeath.exe")) == "EXE-NUOVO")
	_check("pck installato", FileAccess.file_exists(gioco.path_join("WarOrDeath.pck")))
	_check("versione aggiornata",
		String(Agg.leggi_versione_locale(gioco).get("tag", "")) == "build-20261222-0108")
	_check("niente cartelle temporanee",
		not DirAccess.dir_exists_absolute(gioco.path_join(".nuova-build"))
		and not DirAccess.dir_exists_absolute(gioco.path_join(".build-precedente")))

	# Zip senza exe: build precedente intatta.
	var zip_rotto := base.path_join("rotto.zip")
	var p := ZIPPacker.new()
	p.open(zip_rotto)
	p.start_file("leggimi.txt")
	p.write_file("ciao".to_utf8_buffer())
	p.close_file()
	p.close()
	var esito2: Dictionary = Agg.installa_zip(zip_rotto, gioco, {"tag": "build-20261223-0000"})
	_check("zip senza exe rifiutato", not esito2.get("ok", true))
	_check("build precedente intatta", _leggi(gioco.path_join("WarOrDeath.exe")) == "EXE-NUOVO")
	_check("versione non toccata",
		String(Agg.leggi_versione_locale(gioco).get("tag", "")) == "build-20261222-0108")
	Agg._rimuovi_ricorsivo(base)

	# Delta: manifest, piano (solo cambiati), installazione componenti.
	var base2 := OS.get_cache_dir().path_join("wod-launcher-delta")
	var gioco2 := base2.path_join("gioco")
	var staging := gioco2.path_join(".staging-delta")
	Agg._rimuovi_ricorsivo(base2)
	DirAccess.make_dir_recursive_absolute(staging)
	var contenuti := {}
	for nome in Agg.COMPONENTI:
		contenuti[nome] = "contenuto-" + nome
		_scrivi(gioco2.path_join(nome), contenuti[nome])
	# Solo la base cambia nella nuova build.
	_scrivi(staging.path_join("WarOrDeath.pck"), "base-nuova")
	var componenti: Array = []
	for nome in Agg.COMPONENTI:
		var percorso := staging.path_join(nome) if nome == "WarOrDeath.pck" else gioco2.path_join(nome)
		componenti.append({"nome": nome, "sha256": Agg.sha256_file(percorso),
			"dimensione": 1000})
	var manifest: Array = Agg.analizza_manifest(JSON.stringify({"componenti": componenti}))
	_check("manifest delta letto", manifest.size() == Agg.COMPONENTI.size())
	_check("manifest incompleto rifiutato",
		Agg.analizza_manifest(JSON.stringify({"componenti": [componenti[0]]})).is_empty())
	var piano: Dictionary = Agg.piano_delta(manifest, gioco2)
	_check("piano: solo base da scaricare", piano["da_scaricare"].size() == 1
		and String(piano["da_scaricare"][0]["nome"]) == "WarOrDeath.pck")
	_check("piano: byte delta < totale", int(piano["byte"]) < int(piano["byte_totali"]))
	var esito3: Dictionary = Agg.installa_componenti(staging, gioco2,
		["WarOrDeath.pck"], {"tag": "build-20261226-0300", "componenti": manifest})
	_check("installazione delta ok", esito3.get("ok", false))
	_check("base sostituita", _leggi(gioco2.path_join("WarOrDeath.pck")) == "base-nuova")
	_check("audio intatto", _leggi(gioco2.path_join("WarOrDeath-audio.pck")) == contenuti["WarOrDeath-audio.pck"])
	_check("hash file giusto", Agg.sha256_file(gioco2.path_join("WarOrDeath.pck")).length() == 64)
	Agg._rimuovi_ricorsivo(base2)

	print("VERIFICA LAUNCHER: ", "OK" if _falliti == 0 else "%d FALLITI" % _falliti)
	quit(1 if _falliti > 0 else 0)
