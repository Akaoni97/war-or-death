class_name AnteprimeMappa
extends RefCounted
## Anteprime delle mappe per la selezione da menu: schermate vere del gioco, JPG 720x402 in interfaccia/anteprime/.
## Rigenerare con strumenti/anteprime_mappa.py. Mai immagini o suoni come testo dentro uno script: con queste otto
## foto in base64 Godot usava 2 GB di memoria a ogni avvio (v0.83, tests/prova_blocchi.gd).


static func texture(id: String) -> Texture2D:
	var via := "res://interfaccia/anteprime/%s.jpg" % id
	if not ResourceLoader.exists(via):
		push_warning("Anteprima mappa mancante: " + id)
		return null
	return load(via)
