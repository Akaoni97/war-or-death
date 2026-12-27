extends SceneTree

func _initialize() -> void:
	call_deferred("prova")

func prova() -> void:
	var m := preload("res://audio/macerie.gd").new()
	root.add_child(m)
	m.set_process(false)
	var c := {}
	var p := Vector3.ZERO
	var n := 0
	for tipo in m.BANCA:
		for clip in m.BANCA[tipo]:
			assert(clip.get_length() > 0.1)
			n += 1
	assert(n == 19)
	m.urto("pietra","muro",p,0.65,0.2,p,"lieve",c)
	m.urto("vetro","muro",p,1.0,0.04,Vector3.ONE*40,"lontano",c)
	assert(m._coda.is_empty())
	for i in 100:
		m.urto("pietra","legno",p,7.0 if i==42 else 1.7,0.2,p,str(i),c)
	assert(m._coda.size()==1)
	m._process(0.016)
	assert(c=={"42":1})
	assert(m.lettori[0].stream==m.BANCA.pietra[2])
	assert(m.lettori[1].stream==m.BANCA.legno[0])
	m.urto("pietra","muro",p,8.0,0.2,p,"doppio",c)
	assert(m._coda.is_empty())
	m.pulisci()
	m.urto("ceramica","muro",p,6.0,0.16,p,"lastra",c)
	m._process(0.016)
	assert(m.lettori[1].stream==m.BANCA.vetro[0])
	m.pulisci()
	c.clear()
	for k in ["pietra","vetro","metallo","legno","ceramica"]:
		m.urto(k,"muro",p,5.0,0.20,p,k,c)
	m._process(0.016)
	assert(c.size()==3 and m.lettori.size()==6)
	m.pulisci()
	for voce in m.lettori: assert(not voce.playing)
	m.queue_free()
	await create_timer(.2).timeout
	print("BE-052/053 OK - 19 clip, soglie, priorita, materiali, limite voci e reset")
	quit()
