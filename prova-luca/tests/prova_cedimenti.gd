extends SceneTree
const RiparoVisivo := preload("res://effetti/ripari.gd")
const Mezzi := preload("res://effetti/cedimenti.gd")
var errori := 0

func verifica(ok: bool, testo: String) -> void:
	if not ok: errori += 1
	print("OK " if ok else "ERRORE ", testo)

func _init() -> void:
	for tipo in ["sedie","tavolo","barella","letto","libreria","armadio","scaffale","scaffale_corto","scrivania","furgone","pickup","ambulanza"]:
		var nome: String = "p_" + tipo + "_m"
		var m: Mesh = load("res://mappe/modelli/" + nome + ".res")
		var base := m.surface_get_arrays(0)
		var varianti: Array[Mesh] = []
		if nome in Mezzi.MEZZI:
			var danni := Mezzi.new()
			for lato: float in [-1.0, 1.0]:
				var n := MeshInstance3D.new()
				n.mesh = m
				var r := {nome=nome, nodo=n, pos=m.get_aabb().get_center()+Vector3(lato,0,lato)}
				var cambi: Array[int] = []
				for i in 10:
					if danni.impatto(r, false):
						cambi.append(i+1)
						n.mesh = danni.forma(n)
						varianti.append(n.mesh)
				verifica(cambi == [3,8] and danni.forma(n) == n.mesh, tipo + " due cedimenti, lato " + str(lato))
				danni.stato.clear()
				n.mesh = m
				verifica(danni.impatto(r,true) and danni.forma(n) == varianti[-2], tipo + " esplosione e riuso")
				n.free()
			verifica(varianti[1].surface_get_arrays(0)[Mesh.ARRAY_VERTEX] != varianti[3].surface_get_arrays(0)[Mesh.ARRAY_VERTEX], tipo + " estremità distinte")
		else:
			for stadio in [1,2,3]:
				varianti.append(RiparoVisivo.mesh(nome,m,stadio))
			verifica(RiparoVisivo.mesh(nome,m,0) == m and varianti[1] == RiparoVisivo.mesh(nome,m,2), tipo + " ripristino e riuso")
		var valide := true
		for variante in varianti:
			var a := variante.surface_get_arrays(0)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			valide = valide and v != base[Mesh.ARRAY_VERTEX] and ix.size() > 0 and ix.size() % 3 == 0
			for i in ix:
				if i < 0 or i >= v.size() or not v[i].is_finite(): valide = false
			for campo in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_TEX_UV2]:
				if a[campo].size() != v.size(): valide = false
		verifica(valide and m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] == base[Mesh.ARRAY_VERTEX], tipo + " triangoli e canali validi, originale intatto")
	quit(errori)
