extends SceneTree
## Prop Blender Incursione/Magazzino: i .gltf si importano, hanno mesh vere,
## stanno a terra (base y=0) e hanno la scala di una casella del gioco.
## Uso: godot --headless --path . -s res://tests/prova_prop_incursione.gd

var errori := 0

# nome -> [larghezza max, altezza max] in caselle
const PROP := {
	"cassa_munizioni": [1.0, 0.7],
	"cesta_frutta": [1.0, 0.8],
	"scaffale": [2.0, 1.7],
	"armadietto": [1.1, 1.8],
	"porta_sfondare": [1.2, 2.3],
}


func ok(nome: String, cond: bool) -> void:
	if not cond: errori += 1
	print("OK   " if cond else "ERRORE ", nome)


func _init() -> void:
	await process_frame
	for nome: String in PROP:
		var percorso := "res://mappe/modelli/prop_incursione/%s.gltf" % nome
		var scena: PackedScene = load(percorso)
		ok("%s si carica" % nome, scena != null)
		if scena == null: continue
		var nodo: Node3D = scena.instantiate()
		root.add_child(nodo)
		await process_frame
		var mesh: Array[MeshInstance3D] = []
		_raccogli(nodo, mesh)
		ok("%s ha mesh (%d)" % [nome, mesh.size()], mesh.size() >= 10)
		var box := AABB()
		var prima := true
		for m in mesh:
			var b: AABB = m.global_transform * m.get_aabb()
			box = b if prima else box.merge(b)
			prima = false
		var limiti: Array = PROP[nome]
		ok("%s a terra (base %.3f)" % [nome, box.position.y], absf(box.position.y) < 0.03)
		ok("%s scala casella (%.2f x %.2f x %.2f)" % [nome, box.size.x, box.size.y, box.size.z],
			box.size.x <= limiti[0] and box.size.y <= limiti[1] and box.size.x > 0.5 and box.size.y > 0.3)
		nodo.queue_free()
		await process_frame
	print("VERIFICA PROP INCURSIONE OK" if errori == 0 else "PROP INCURSIONE: %d errori" % errori)
	quit(0 if errori == 0 else 1)


func _raccogli(nodo: Node, fuori: Array[MeshInstance3D]) -> void:
	if nodo is MeshInstance3D: fuori.append(nodo)
	for figlio in nodo.get_children(): _raccogli(figlio, fuori)
