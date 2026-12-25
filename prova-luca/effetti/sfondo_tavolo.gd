class_name SfondoTavolo
extends RefCounted
## Intorno alla mappa non c'e piu il nero: sotto sta una carta topografica militare, appena accennata, che sfuma lontano dal bordo.
## Il disegno lo fa strumenti/sfondo_tavolo.py. Solo grafica: niente luci e niente ombre, una texture sola.


static func materiale(misura: Vector2i) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = preload("res://effetti/sfondo_tavolo.gdshader")
	m.set_shader_parameter("carta", load("res://effetti/texture/sfondo_tavolo.png")); m.set_shader_parameter("misura", Vector2(misura))
	return m
