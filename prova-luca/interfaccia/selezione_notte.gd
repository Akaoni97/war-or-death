class_name SelezioneNotte
extends SelezioneMappa
## Dove si passa la notte: la stessa schermata di SelezioneMappa, con le mappe della SOPRAVVIVENZA ZOMBIE (CampiZombie).

func _elenco() -> Array: return CampiZombie.TUTTE
func _salvata() -> String: return CampiZombie.scelto()
func _salva(id: String) -> void: CampiZombie.imposta(id)
func _crea(id: String) -> Mappa: return CampiZombie.nuova(id)
func _foto(id: String) -> Texture2D: return super("notte_" + id)


func _vesti(m: Mappa, tutto: Node3D) -> void:
	if m is MappaPresidio: var a := AmbientePresidio.new(); tutto.add_child(a); a.prepara(m)
	else: super(m, tutto); var n := NotteZombie.new(); tutto.add_child(n); n.prepara(m)
