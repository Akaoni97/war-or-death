extends SceneTree
const Rete = preload("res://effetti/rete_be076.gd")
var attiva := true
var vista := true
var muro := false
var prove := 0
var errori := 0

func verifica(ok: bool, motivo: String) -> void:
	prove+=1
	if not ok:
		push_error(motivo)
		errori+=1

func tra(da: Vector3, fine: Vector3) -> Dictionary:
	return {pos=da.lerp(fine,.5)} if muro else {}

func _initialize() -> void: call_deferred("prova")

func prova() -> void:
	for m in [MappaSupermercato.new(),MappaUffici.new(),Mappa.new()]:
		root.add_child(m)
		m._lights()
		var rete := Rete.new()
		m.add_child(rete)
		var originali := {}
		for l in m.get_children():
			if l is Light3D: originali[l]=[l.light_color,l.light_energy,l.light_cull_mask]
		rete.prepara(m,func(): return attiva,func(_p): return vista,tra)
		var gruppi := Rete.circuiti(m.nome)
		verifica(rete.settori.size()==gruppi.size(),m.nome)
		for j in gruppi.size():
			var s: Dictionary = rete.settori[j]
			verifica(s.luci.size()==gruppi[j].size(),"lampade "+m.nome)
			var p: Vector3 = gruppi[j][0]*Vector3(1,0,1)
			vista=false
			rete.scoppio(p)
			vista=true
			muro=true
			rete.scoppio(p)
			muro=false
			attiva=false
			rete.quadro(p)
			attiva=true
			verifica(s.colpi==0,"evento escluso")
			rete.scoppio(p)
			rete._process(.115)
			verifica(s.colpi==1 and s.luci[0].n.light_color!=s.luci[0].base,"prima lampada")
			for i in range(1,s.luci.size()):
				verifica(s.luci[i].n.light_color==s.luci[i].base,"ritardo")
			rete._process(1.9)
			if m.nome=="Magazzino":
				verifica(not s.guasto,"priorità quadro")
				rete._process(1.)
				verifica(s.luci[0].n.light_color==s.luci[0].base,"recupero")
			else:
				var riserva: Color = s.luci[0].n.light_color
				verifica(s.guasto and riserva.r>riserva.g*2.,"emergenza")
				verifica(s.luci[1].n.light_color.v<.20,"neon spento")
				rete.scoppio(p)
				verifica(s.colpi==1,"niente riavvio")
			for altro in rete.settori:
				if altro!=s: verifica(altro.colpi==0,"isolamento")
			attiva=false
			rete._process(.1)
			verifica(s.luci[0].n.light_color==s.luci[0].base,"atmosfera")
			attiva=true
			rete._process(.1)
			verifica(not s.guasto or s.luci[0].n.light_color!=s.luci[0].base,"ripresa")
			rete.ripristina()
			for l in originali:
				verifica(originali[l]==[l.light_color,l.light_energy,l.light_cull_mask],"ripristino")
			s.luci[0].n.light_cull_mask=0
			rete.quadro(p)
			rete._process(1.)
			rete.ripristina()
			verifica(s.luci[0].n.light_cull_mask==0,"maschera interruttore")
			s.luci[0].n.light_cull_mask=originali[s.luci[0].n][2]
		if m.nome=="Supermercato":
			var laterale := Vector3(12,0,6)
			rete.scoppio(laterale)
			rete._process(3.)
			verifica(rete.settori[0].colpi==1 and not rete.settori[0].guasto,"corto transitorio")
			rete.scoppio(laterale)
			verifica(rete.settori[0].guasto,"secondo danno")
			rete.ripristina()
			rete.cedimento("p_frigo_m",Vector3(18,0,6.5),false)
			verifica(not rete.settori[2].guasto,"frigo integro")
			rete.cedimento("p_frigo_m",Vector3(18,0,6.5),true)
			verifica(rete.settori[2].guasto,"frigo caduto")
		print(m.nome," ",gruppi.size()," settori")
		m.free()
	verifica(Rete.circuiti("Presidio").is_empty(),"presidio")
	print("BE076/077 ",prove," verifiche, ",errori," errori")
	quit(1 if errori else 0)
