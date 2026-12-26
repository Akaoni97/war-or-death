extends Node
## Coda acustica distinta dal colpo di partenza. Non occupa il pool di armi e voci.
const APERTO := [preload("res://audio/pressione/aperto_0.mp3"),preload("res://audio/pressione/aperto_1.mp3"),preload("res://audio/pressione/aperto_2.mp3")]
const CHIUSO := [preload("res://audio/pressione/chiuso_0.mp3"),preload("res://audio/pressione/chiuso_1.mp3"),preload("res://audio/pressione/chiuso_2.mp3")]
var canali: Array[AudioStreamPlayer]=[]
var ultimo := -1
var caso := RandomNumberGenerator.new()
var attesa := 0.0

func _ready() -> void:
	caso.randomize()
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.bus = &"Effetti"
		add_child(p)
		canali.append(p)
	set_process(false)

func pulisci() -> void:
	for p in canali: p.stop()
	attesa=0.0
	set_process(false)

func _process(dt: float) -> void:
	attesa-=dt
	if attesa<=0.0: set_process(false)

func emetti(chiusura: float, distanza: float) -> bool:
	var bus := AudioServer.get_bus_index(&"Effetti")
	if attesa>0.0 or bus<0 or AudioServer.is_bus_mute(bus) or AudioServer.get_bus_volume_db(bus)< -60.0: return false
	for p in canali:
		if p.playing: continue
		var i:=caso.randi_range(0,2)
		if i==ultimo: i=(i+1)%3
		ultimo=i
		p.stream=CHIUSO[i] if chiusura>=0.50 else APERTO[i]
		p.volume_db= -5.0-clampf(distanza*0.65,0,18)
		p.play()
		attesa=0.19
		set_process(true)
		return true
	return false
