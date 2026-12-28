extends SceneTree
## Eseguire anche con rendering attivo per compilare le varianti GPU.
var errori := 0
var prove := 0

func verifica(ok: bool, msg: String) -> void:
	prove += 1
	if not ok:
		printerr(msg)
		errori += 1

func _init() -> void: call_deferred("_prova")

func _prova() -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	var dati := preload("res://mappe/minerali.png")
	verifica(dati.get_size() == Vector2(512,512), "dimensione texture")
	if DisplayServer.get_name() != "headless":
		verifica(dati.get_image().has_mipmaps(), "mipmap assenti")
	var usati := {}
	for classe in [Mappa,MappaSupermercato,MappaFavela,MappaUffici,MappaBanca,MappaAvamposto,MappaPresidio,MappaTrincee,MappaIncursione,MappaOspedale]:
		seed(6667)
		var m: Mappa = classe.new()
		m.build_rules()
		root.add_child(m)
		m.build_view()
		var centro := Vector2i(m.dimensione.x / 2,m.dimensione.y / 2)
		var p := Vector3(centro.x,0,centro.y)
		cam.position = p+Vector3(3.2,9,7)
		cam.look_at(p)
		m._fog_goal.fill(1.0)
		m._fog_now.fill(1.0)
		m.fog_tex.update(m._fog_image())
		m.set_marks({centro:1})
		var prima := m._cell_image({centro:1}).get_data()
		usati[m.floor_mat.shader.resource_path] = true
		for mat in [m.floor_mat,m.wall_mat]:
			verifica(mat.get_shader_parameter("minerali")==dati,m.nome+" dati")
			verifica(mat.get_shader_parameter("fog_map")==m.fog_tex,m.nome+" nebbia")
			verifica(mat.get_shader_parameter("cells")==m.cell_tex,m.nome+" caselle")
		for livello in [0.0,1.0]:
			for mat in [m.floor_mat,m.wall_mat]: mat.set_shader_parameter("usura_minerale",livello)
			await process_frame
			await process_frame
		verifica(prima==m._cell_image({centro:1}).get_data(),m.nome+" indicatori")
		m.free()
		await process_frame
	verifica(usati.size()==10,"copertura shader")
	cam.free()
	print("BE-066/067 controlli ",prove," errori ",errori)
	quit(1 if errori else 0)
