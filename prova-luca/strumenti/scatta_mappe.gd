extends SceneTree
## Le schermate per le immagini della scelta mappa: ogni mappa intera dalla camera del gioco, senza scritte e senza soldati. Poi strumenti/anteprime_mappa.py le ritaglia.
## Da rifare quando una mappa cambia aspetto. Uso, con uno schermo vero o finto (xvfb):
##   godot --path . --resolution 1600x900 -s strumenti/scatta_mappe.gd -- CARTELLA [favela uffici ...]      senza nomi: tutte
const MAPPE := {   # file della mappa, distanza della camera, quanto spostarla per averla in mezzo
	magazzino = ["mappa", 35.0, Vector2(-0.8, 1.5)], supermercato = ["mappa_supermercato", 35.0, Vector2(-0.8, 1.5)], uffici = ["mappa_uffici", 34.0, Vector2(-0.7, 1.3)],
	favela = ["mappa_favela", 33.0, Vector2(-0.8, 1.5)], trincee = ["mappa_trincee", 34.0, Vector2(-0.6, 1.2)], ospedale = ["mappa_ospedale", 36.0, Vector2(-1.1, 2.0)],
	negozietto = ["mappa_negozietto", 27.0, Vector2(-0.6, 1.2)], supercolpo = ["mappa_supercolpo", 33.0, Vector2(-0.8, 1.5)]}   # le ultime due sono i colpi del Bottino


func _init() -> void: _run()


func _run() -> void:
	var a := OS.get_cmdline_user_args(); await process_frame; Impostazioni.percorso = "user://scatta_mappe.cfg"; AudioServer.set_bus_mute(0, true)
	var ls := root.get_node("LinguaScelta"); if ls._velo != null: ls._velo.visible = false   # al primo avvio la finestra della lingua starebbe davanti alla foto
	for nome: String in MAPPE:
		if a.size() > 1 and nome not in a: continue
		var d: Array = MAPPE[nome]; var g: Node = load("res://partita/partita.tscn").instantiate(); g.map = load("res://mappe/%s.gd" % d[0]).new(); root.add_child(g); await process_frame; g.start(false)
		for c in g.find_children("*", "CanvasItem", true, false): c.visible = false
		for c in g.find_children("*", "CanvasLayer", true, false): c.visible = false      # la targa dell'arma si riaccende da sola: si spegne il suo piano
		for p in g.pieces: p.visible = false
		g.select_ring.visible = false; g.map.set_marks({}); g.map.set_process(false)
		var luce := Image.create(g.map.board.size.x, g.map.board.size.y, false, Image.FORMAT_R8); luce.fill(Color.WHITE)   # niente nebbia
		g.rig.goal = (Mappa.at(Vector2i.ZERO) + Mappa.at(g.map.dimensione - Vector2i.ONE)) / 2.0 + Vector3(d[2].x, 0, d[2].y); g.rig.dist = d[1]
		await create_timer(1.6).timeout; g.map.fog_tex.update(luce); for k in 3: await process_frame
		await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png("%s/%s.png" % [a[0], nome]); print("scritto ", nome); g.queue_free(); await process_frame
	quit()
