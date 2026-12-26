extends Node
## Pacchi del gioco per gli aggiornamenti delta del launcher (26/12/2026).
## La build esportata e' divisa in componenti: WarOrDeath.pck (base:
## codice e scene, caricato dall'exe) piu' audio/modelli/texture in pacchi
## separati accanto all'exe. Questo autoload e' il PRIMO: li carica prima
## di Musica e della scena menu, cosi' ogni risorsa si trova come prima.
## In editor o con pck unico non ci sono pacchi: non succede niente.

const PACCHI: Array[String] = [
	"WarOrDeath-audio.pck",
	"WarOrDeath-modelli.pck",
	"WarOrDeath-texture.pck",
]


func _init() -> void:
	if OS.has_feature("editor"):
		return
	var cartella := OS.get_executable_path().get_base_dir()
	for nome in PACCHI:
		var percorso := cartella.path_join(nome)
		if FileAccess.file_exists(percorso):
			ProjectSettings.load_resource_pack(percorso)
